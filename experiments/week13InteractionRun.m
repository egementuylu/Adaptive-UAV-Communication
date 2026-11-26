function R=week13InteractionRun(track,cfg,opt)
%WEEK13INTERACTIONRUN One run of the telemetry -> tracker -> video chain (W13-3).
%
% Purpose
%   The project's central cross-layer chain (D-012, CP W13 001) in one call:
%   telemetry outage -> position age -> prediction -> common tracker ->
%   pointing loss on BOTH antennas -> 5 GHz received power -> capacity ->
%   fixed 3 Mbit/s and Week12 adaptive video through the exact fluid queue.
%
% Inputs
%   track  struct of columns, station-relative truth at GPS samples:
%          t_s (window-relative, starts at 0), E_m, N_m, U_m
%   cfg    decoded config/week13_interaction_design.json, plus field
%          cfg.week12 = decoded config/week12_benchmark_design.json
%   opt    struct: predictor ("hold"|"cv"|"kalman"), outageStart_s,
%          outageDuration_s, beamwidth_deg, mountOffsetAz_deg,
%          mountOffsetEl_deg, noiseSigma_m, observationLatency_s,
%          commandLatency_s, macEfficiency, sensitivityTolerance_dB, seed
%          optional opt.operator (CP W14 003, old system only): the dish is
%          aimed by hand; see manualOperatorObservations / gaussMarkovWobble.
%          Without it the function is unchanged (Week13/14 V1-V2 results).
%          optional cfg.channel (twin V5+, CP TWIN 004 2a/2b) and
%          cfg.telemetryLoop (twin V6+, item 2d: enabled, receiverThreshold_dBm,
%          perWidth_dB, seedOffset, maxIterations). A fix then reaches the
%          GCS with probability 1/(1+exp(-margin/perWidth)) at its send time.
%
% Output R: struct with time series (t_s, positionAge_s, video/telemetry
%   attenuation, rxPower, capacity, adaptive rate) and summary metrics.
%
% Assumptions: everything SIMULATED; truth between GPS fixes is linear
%   interpolation; the ground station is the arming point; video probes are
%   saturated probes of the modelled capacity. See the config for classes.
% Validation: tests/unit/test_week13_interaction.m.
    T=cfg.timing; w=cfg.timing.windowDuration_s;
    tOut=(0:T.outputPeriod_s:w)'; tDec=(0:T.decisionPeriod_s:w)';

    % ---- 1. Truth on the output grid (linear between 5 Hz fixes) ----------
    P=[track.E_m track.N_m track.U_m];
    truth=interp1(track.t_s,P,tOut,'linear');
    [az,el,rng]=losOf(truth);

    % ---- 2. Telemetry observations: noisy fixes, none during the outage ---
    rs=RandStream('mt19937ar','Seed',opt.seed);
    keep=~(track.t_s>=opt.outageStart_s & track.t_s<opt.outageStart_s+opt.outageDuration_s);
    mt=track.t_s(keep); z=P(keep,:)+opt.noiseSigma_m*randn(rs,numel(mt),3);
    at=mt+opt.observationLatency_s;
    telReceived_s=mt; telArrival_s=at; zTel=z;      % telemetry packets at the GCS
    hasOperator=isfield(opt,'operator') && ~isempty(opt.operator);
    if hasOperator
        % CP W14 003: a person aims the dish (by eye while the UAV is
        % visible, on spoken GCS directions when it is not); the pointing
        % source replaces the telemetry fixes, the telemetry link does not
        op=opt.operator; op.reactionLatency_s=opt.observationLatency_s;
        if isfield(op,'confusionSeedOffset'), op.confusionSeed=opt.seed+op.confusionSeedOffset; end
        Mop=manualOperatorObservations(track,op);
        mt=Mop.measurementTime_s; at=Mop.arrivalTime_s; z=Mop.positionEnu_m;
    end

    % ---- 3-4b. Pointing chain (estimate -> tracker -> links -> channel) ---
    % Wrapped in pointingChain so that the closed telemetry loop (CP TWIN 004
    % item 2d, twin V6) can re-run it with the fixes that actually arrived.
    if ~hasOperator, op=struct(); end
    [S,age,telCh,vidCh,telSpec,vidSpec,hasChannel]=pointingChain(cfg,opt,tOut,tDec,truth,az,el,rng,mt,at,z,hasOperator,op);

    % ---- 4c. Closed telemetry loop (twin V6+): a fix reaches the GCS only
    % if the telemetry link closes at its send time. The decision depends
    % on the pointing, which depends on earlier fixes; it is solved by
    % fixed-point iteration, which reproduces the causal (step-by-step)
    % solution because every decision depends only on fixes sent at least
    % observationLatency + commandLatency - outputPeriod earlier (so the
    % correct prefix grows each pass). Without cfg.telemetryLoop nothing
    % changes (V1-V5).
    loopIterations=0; lostToMargin=0;
    if isfield(cfg,'telemetryLoop') && ~isempty(cfg.telemetryLoop) && cfg.telemetryLoop.enabled
        Lp=cfg.telemetryLoop;
        mt0=telReceived_s; at0=telArrival_s; z0=zTel;       % fixes that survived the imposed outage
        us=RandStream('mt19937ar','Seed',opt.seed+Lp.seedOffset);
        u=rand(us,numel(mt0),1);                            % one fixed draw per fix
        d=true(numel(mt0),1);
        % the received power exists only on the output window [0, w]; a fix
        % sent outside it (a real track can run past the window) is not
        % decided by the loop and keeps its open-loop state (delivered).
        % Extrapolating P_rx past the window would turn the last fading
        % slope into an arbitrary margin.
        inWindow=mt0>=tOut(1) & mt0<=tOut(end);
        for it=1:Lp.maxIterations
            pOk=ones(numel(mt0),1);
            margin=interp1(tOut,S.telemetry.rxPower_dBm-Lp.receiverThreshold_dBm,mt0(inWindow),'linear');
            pOk(inWindow)=telemetryDeliveryProbability(margin,Lp.perWidth_dB);
            dNew=u<pOk; loopIterations=it;
            if isequal(dNew,d), break; end
            assert(it<Lp.maxIterations,'week13:LoopNotConverged','Telemetry loop did not converge.');
            d=dNew;
            % a person aiming by eye (V2 ideal operator, V3 hand operator)
            % does not use telemetry: only the telemetry reception changes
            byEye=hasOperator || (isfield(opt,'pointingSource') && string(opt.pointingSource)=="EYE");
            if byEye, continue; end
            [S,age,telCh,vidCh,telSpec,vidSpec,hasChannel]=pointingChain(cfg,opt,tOut,tDec,truth,az,el,rng, ...
                mt0(d),at0(d),z0(d,:),hasOperator,op);
        end
        lostToMargin=nnz(~d);
        telReceived_s=mt0(d); telArrival_s=at0(d);
    end

    % ---- 5. Received power -> modulation -> capacity (option A) -----------
    v=cfg.video; m=v.modulation;
    cap=modulationCapacity(S.video.rxPower_dBm,struct('sensitivity_dBm',m.sensitivity_dBm(:), ...
        'phyRate_bps',m.phyRate_bps(:),'sensitivityOffset_dB',m.sensitivityOffset_dB+opt.sensitivityTolerance_dB, ...
        'macEfficiency',opt.macEfficiency));
    mu=cap.capacity_bps(1:end-1);                     % piecewise constant per output step
    mu(isnan(mu))=0;                                  % no valid geometry: nothing carried

    % ---- 6. Video: fixed 3 Mbit/s and Week12 adaptive, exact fluid queue --
    q=cfg.week12; X=q.inherited.wireExpansion; B=q.inherited.buffer_bits;
    fixed=fluidVideoQueue(tOut,repmat(q.policies.fixed.payload_bps*X,numel(mu),1),mu,B,0);
    hasController=isfield(cfg,'videoController') && ~isempty(cfg.videoController) && cfg.videoController.enabled;
    if hasController     % twin V7 (CP TWIN 004 item 2e): radio reports + LQE drive the adapter
        lowest=m.sensitivity_dBm(1)+m.sensitivityOffset_dB+opt.sensitivityTolerance_dB;
        [events,edges,rate,ctl]=controllerSchedule(tOut,mu,S.video.rxPower_dBm-lowest,q,cfg.videoController,opt.seed);
    else
        [events,edges,rate]=adaptiveSchedule(tOut,mu,q,v.policy.probeFactor);
    end
    muA=mu(discretize((edges(1:end-1)+edges(2:end))/2,tOut));
    adapt=fluidVideoQueue(edges,rate*X,muA,B,0);

    % ---- 7. Summary --------------------------------------------------------
    att=S.video.attenuation_dB; top=numel(m.sensitivity_dBm);
    dt=diff(tOut); inner=@(x)x(1:end-1);
    R=struct();
    R.series=struct('t_s',tOut,'positionAge_s',age,'videoAttenuation_dB',att, ...
        'telemetryAttenuation_dB',S.telemetry.attenuation_dB,'videoRxPower_dBm',S.video.rxPower_dBm, ...
        'capacity_bps',cap.capacity_bps,'modulationIndex',cap.modulationIndex);
    R.events=events;
    R.summary=struct( ...
        'videoPointingLossMean_dB',mean(att,'omitnan'), ...
        'videoPointingLossP95_dB',p95(att), ...
        'timeBelowTopModulation_s',sum(dt(inner(cap.modulationIndex)<top)), ...
        'timeVideoOut_s',sum(dt(inner(cap.capacity_bps)==0 | isnan(inner(cap.capacity_bps)))), ...
        'capacityMean_bps',sum(mu.*dt)/sum(dt), ...
        'deliveredFixed_bits',sum(fixed.served_bits)/X,'droppedFixed_bits',sum(fixed.dropped_bits), ...
        'deliveredAdaptive_bits',sum(adapt.served_bits)/X,'droppedAdaptive_bits',sum(adapt.dropped_bits), ...
        'telemetryPointingLossP95_dB',p95(S.telemetry.attenuation_dB), ...
        'maxPositionAge_s',max(age));
    % ---- 8. Intermediate chain state for the Week14 twin (additive only;
    %         no value above depends on it) --------------------------------
    R.chain=struct('trueAz_deg',az,'trueEl_deg',el,'range_m',rng,'tracker',S, ...
        'loggedTime_s',track.t_s,'receivedTime_s',telReceived_s,'arrivalTime_s',telArrival_s, ...
        'fixedQueue',fixed,'adaptiveQueue',adapt,'adaptiveEdges_s',edges, ...
        'adaptiveRate_bps',rate,'videoPattern',vidSpec.pattern, ...
        'lowestThreshold_dBm',m.sensitivity_dBm(1)+m.sensitivityOffset_dB+opt.sensitivityTolerance_dB);
    if hasChannel    % channel loss per link, total and parts (CP TWIN 004)
        R.series.telemetryChannelLoss_dB=telCh.total_dB;
        R.series.videoChannelLoss_dB=vidCh.total_dB;
        R.chain.channel=struct('telemetry',telCh,'video',vidCh);
        R.summary.telemetryChannelLossP95_dB=p95(telCh.total_dB);
        R.summary.videoChannelLossP95_dB=p95(vidCh.total_dB);
    end
    if hasController
        R.chain.videoController=ctl;                          % CP TWIN 004 item 2e
        R.summary.adaptiveRateChanges=nnz(ctl.decisions.action~="HOLD");
    end
    if isfield(cfg,'telemetryLoop') && ~isempty(cfg.telemetryLoop) && cfg.telemetryLoop.enabled
        R.summary.telemetryFixesLostToMargin=lostToMargin;   % CP TWIN 004 item 2d
        R.summary.telemetryLoopIterations=loopIterations;
    end
    if hasOperator   % who aims the dish at each output instant (CP W14 003)
        R.chain.operatorVisible=rng<=op.visualRange_m;
        % V7.3: is the dish being turned toward the wrong aircraft? (the
        % latest observation the operator has acted on is a confused one)
        j=arrayfun(@(x)find(Mop.arrivalTime_s<=x+1e-9,1,'last'),tOut,'UniformOutput',false);
        R.chain.operatorConfused=cellfun(@(k)~isempty(k) && Mop.source(k)==3,j);
        R.summary.operatorWrongTargetEvents=size(Mop.confusion,1);
        R.chain.operatorObservations=Mop;
    end
end

function v=p95(x)
    % nearest-rank 95th percentile, NaN ignored (no toolbox needed)
    x=sort(x(~isnan(x))); if isempty(x), v=NaN; return; end
    v=x(max(1,ceil(0.95*numel(x))));
end

function [az,el,rng]=losOf(P)
    n=size(P,1); az=zeros(n,1); el=az; rng=az;
    for k=1:n, [az(k),el(k),~,rng(k)]=enuToAzEl(P(k,1),P(k,2),P(k,3)); end
end

function [S,age,telCh,vidCh,telSpec,vidSpec,hasChannel]=pointingChain(cfg,opt,tOut,tDec,truth,az,el,rng,mt,at,z,hasOperator,op)
    % Steps 3-4b of the chain for one set of pointing observations.
    telCh=[]; vidCh=[];
    % ---- 3. Causal position estimate at every decision time (Week09) ------
    switch opt.predictor
        case "kalman"
            o=causalKalmanPosition(mt,at,z,tDec,kalmanSpec(cfg)); est=o.positionEnu_m;
        case "cv"
            o=causalPositionBaseline(mt,at,z,tDec); est=o.cvEnu_m;
        case "hold"
            o=causalPositionBaseline(mt,at,z,tDec); est=o.heldEnu_m;
        otherwise, error('week13:InvalidInput','Unknown predictor.');
    end
    ok=o.available; [cAz,cEl]=losOf(est(ok,:));
    if hasOperator && op.wobbleSigma_deg>0
        % hand wobble on the aimed direction (own stream: other draws unchanged)
        ws=RandStream('mt19937ar','Seed',opt.seed+op.wobbleSeedOffset);
        td=tDec(ok);
        cAz=mod(cAz+gaussMarkovWobble(td,op.wobbleSigma_deg,op.wobbleTau_s,ws),360);
        cEl=cEl+gaussMarkovWobble(td,op.wobbleSigma_deg,op.wobbleTau_s,ws);
    end
    age=interp1(tDec,o.positionAge_s,tOut,'previous','extrap');

    % ---- 4. Common tracker carrying both antennas (Week08 SLEW) -----------
    tr=cfg.tracker;
    trk=struct('mode',tr.mode,'initialPan_deg',az(1),'initialTilt_deg',el(1), ...
        'panRate_deg_s',tr.panRate_deg_s,'tiltRate_deg_s',tr.tiltRate_deg_s, ...
        'tiltMin_deg',tr.tiltMin_deg,'tiltMax_deg',tr.tiltMax_deg, ...
        'commandLatency_s',opt.commandLatency_s,'keyholeElevation_deg',tr.keyholeElevation_deg, ...
        'backlash',struct('panHalfWidth_deg',tr.backlash.panHalfWidth_deg, ...
            'tiltHalfWidth_deg',tr.backlash.tiltHalfWidth_deg, ...
            'initialOutputPanUnwrapped_deg',az(1),'initialOutputTilt_deg',el(1)), ...
        'commandTime_s',tDec(ok),'commandAz_deg',cAz,'commandEl_deg',cEl);
    v=cfg.video; g=v.groundPattern;
    vidSpec=struct('pattern',struct('peakGain_dBi',g.peakGain_dBi, ...
            'beamwidthAz_deg',opt.beamwidth_deg,'beamwidthEl_deg',opt.beamwidth_deg, ...
            'maxAtten_dB',g.maxAtten_dB,'azOffset_deg',opt.mountOffsetAz_deg, ...
            'elOffset_deg',opt.mountOffsetEl_deg), ...
        'rf',rfSpec(v.rf));
    t=cfg.telemetry; tg=t.groundPattern;
    telSpec=struct('pattern',struct('peakGain_dBi',tg.peakGain_dBi,'beamwidthAz_deg',tg.beamwidthAz_deg, ...
            'beamwidthEl_deg',tg.beamwidthEl_deg,'maxAtten_dB',tg.maxAtten_dB, ...
            'azOffset_deg',0,'elOffset_deg',0),'rf',rfSpec(t.rf));
    S=simulateCommonTrackerLinks(tOut,az,el,rng,trk,telSpec,vidSpec);

    % ---- 4b. Channel beyond free space (CP TWIN 004 Stage 2, twin V5+) ----
    % Optional cfg.channel (set by digitalTwinRun from the twin design):
    % flat-ground two-ray excess loss and Rician fading on BOTH links. The
    % received powers are lowered by the channel loss before the capacity;
    % without cfg.channel nothing changes (V1-V4 and every Week13 result).
    hasChannel=isfield(cfg,'channel') && ~isempty(cfg.channel);
    if hasChannel
        [telCh,vidCh]=channelLoss(cfg.channel,tOut,truth,az,S,telSpec,vidSpec,opt.seed);
        S.telemetry.rxPower_dBm=S.telemetry.rxPower_dBm-telCh.total_dB;
        S.video.rxPower_dBm=S.video.rxPower_dBm-vidCh.total_dB;
    end

end

function [tel,vid]=channelLoss(ch,t,truth,az,S,telSpec,vidSpec,seed)
    % Two-ray excess (with the ground antenna's gain toward the reflected
    % ray) plus Rician fading, per link. NaN where the geometry is invalid.
    n=numel(t); d=hypot(truth(:,1),truth(:,2)); hu=truth(:,3);
    tel=onePath(telSpec,S.telemetry.attenuation_dB,ch.telemetry,0);
    vid=onePath(vidSpec,S.video.attenuation_dB,ch.video,1);
    function o=onePath(spec,attDirect,c,streamOffset)
        g=zeros(n,1); f=zeros(n,1); rhoAll=nan(n,1);
        if ch.groundReflection.enabled
            G=ch.groundReflection;
            psi=atan2(max(hu,1e-3)+G.stationAntennaHeight_m,d);   % reflected ray arrives at -psi
            for k=find(S.geometryValid)'
                a=az(k); if isnan(a), a=S.pan_deg(k); end          % zenith: azimuth undefined
                [~,attR]=assumedDirectionalGain(S.pan_deg(k),S.tilt_deg(k),a,-rad2deg(psi(k)),spec.pattern);
                rhoAll(k)=10^(-(attR-attDirect(k))/20);
            end
            ok=~isnan(rhoAll);
            r=twoRayExcessLoss(d(ok),hu(ok),G.stationAntennaHeight_m,spec.rf.frequency_Hz, ...
                struct('epsR',G.epsR,'sigma_S_m',G.sigma_S_m,'polarization',c.polarization),rhoAll(ok));
            g(ok)=r.excess_dB; g(~ok)=NaN;
        end
        if ch.fading.enabled
            rs=RandStream('mt19937ar','Seed',seed+ch.fading.seedOffset+streamOffset);
            f=ricianFadeLoss(t,c.ricianK_dB,ch.fading.coherenceTime_s,rs).fade_dB;
        end
        o=struct('groundExcess_dB',g,'fade_dB',f,'reflectedRho',rhoAll, ...
            'total_dB',g+f+c.extraLoss_dB);
    end
end

function s=rfSpec(r)
    s=struct('frequency_Hz',r.frequency_Hz,'txPower_dBm',r.txPower_dBm,'txFeedLoss_dB',r.txFeedLoss_dB, ...
        'txGain_dBi',r.txGain_dBi,'rxFeedLoss_dB',r.rxFeedLoss_dB,'otherLoss_dB',r.otherLoss_dB);
end

function k=kalmanSpec(cfg)
    k=rmfield(cfg.position.kalman,'class');
end

function [events,edges,rate,ctl]=controllerSchedule(tOut,mu,margin,q,c,seed)
    % Twin V7: what the ground station can read once per report period
    %   capacity  the radio's capacity at the metric time (snapshot of the
    %             piecewise-constant capacity), x 10^(n/10), n ~ N(0, sigma) dB
    %   LQE       W10 LQE of the video link with radio-level inputs only:
    %             signal = mean margin over the lowest modulation threshold,
    %             normalised over the lowest-to-top threshold span;
    %             delivery = share of the 0.1 s steps with capacity > 0
    %             (independent of the adapter: no feedback loop)
    % then lqeBitrateController; a decision takes effect after the encoder lag.
    p=q.inherited; P=c.reportPeriod_s; w=tOut(end); K=floor(w/P);
    metric=(1:K)'*P; arrival=metric+p.probeDelay_s;
    k=discretize(min(metric,w-1e-9),tOut); snap=mu(k);
    rs=RandStream('mt19937ar','Seed',seed+c.noiseSeedOffset);
    reported=snap.*10.^(c.capacityNoise_dB*randn(rs,K,1)/10);
    z=zeros(K,1); rep=struct('intervalStart_s',metric-P,'metricTime_s',metric,'arrivalTime_s',arrival, ...
        'signalProxy_dB',z,'deliveredCount',z,'sentCount',z);
    bin=floor(tOut(1:end-1)/P+1e-9)+1;              % report second of each 0.1 s step
    for i=1:K
        in=bin==i;
        sig=mean(margin(in),'omitnan'); if isnan(sig), sig=-1e6; end   % no valid geometry: worst
        rep.signalProxy_dB(i)=sig; rep.deliveredCount(i)=nnz(mu(in)>0); rep.sentCount(i)=nnz(in);
    end
    lqe=transparentLinkQuality(rep,arrival,c.lqe);
    a=struct('ladder_bps',q.ladder_bps(:),'utilization',p.utilization,'wireExpansion',p.wireExpansion, ...
        'target_bps',p.target_bps,'initial_bps',q.policies.adaptive.initialPayload_bps, ...
        'upMargin',c.upMargin,'upHold_s',c.upHold_s,'holdDown_s',c.holdDown_s, ...
        'staleAsBad_s',c.staleAsBad_s,'encoderLag_s',c.encoderLag_s);
    if isfield(c,'upGate'), a.upGate=c.upGate; end            % V7.1: BAD-only gate
    st=lqe.hysteresisState; valid=lqe.availability=="VALID";
    if isfield(c,'lqeGateOff') && c.lqeGateOff       % study variant only: no LQE gate
        st(:)="GOOD"; valid(:)=true;
    end
    d=lqeBitrateController(struct('arrival_s',arrival,'capacity_bps',reported, ...
        'lqeState',st,'lqeValid',valid),a);
    ch=d.rate_bps~=d.rateBefore_bps & d.effectiveTime_s<w;
    events=struct('time_s',d.effectiveTime_s(ch),'rate_bps',d.rate_bps(ch));
    edges=unique([tOut;events.time_s]); edges=edges([true;diff(edges)>1e-9]);
    mid=(edges(1:end-1)+edges(2:end))/2; rate=repmat(a.initial_bps,numel(mid),1);
    for i=1:numel(mid)
        j=find(events.time_s<=mid(i),1,'last'); if ~isempty(j), rate(i)=events.rate_bps(j); end
    end
    ctl=struct('reports',rep,'reportedCapacity_bps',reported,'lqe',lqe,'decisions',d);
end

function [events,edges,rate]=adaptiveSchedule(tOut,mu,q,factor)
    % Saturated 1 s probes of the modelled capacity -> Week12 causal adapter.
    p=q.inherited; w=tOut(end); n=floor(w/p.interval_s);
    t0=((0:n-1)*p.interval_s)'; t1=t0+p.interval_s;
    served=zeros(n,1);
    for i=1:n   % exact integral of the piecewise-constant capacity over [t0,t1)
        k=tOut(1:end-1)<t1(i) & tOut(2:end)>t0(i);
        overlap=min(tOut(2:end),t1(i))-max(tOut(1:end-1),t0(i));
        served(i)=factor*sum(mu(k).*overlap(k));
    end
    s=struct('intervalStart_s',t0,'metricTime_s',t1,'arrivalTime_s',t1+p.probeDelay_s, ...
        'served_bits',served,'saturated',true(n,1));
    a=struct('maxMetricAge_s',p.maxMetricAge_s,'maxReceiveAge_s',p.maxReceiveAge_s, ...
        'wireExpansion',p.wireExpansion,'utilization',p.utilization,'target_bps',p.target_bps, ...
        'ladder_bps',q.ladder_bps(:),'requiredRecoveryEvents',q.requiredRecoveryEvents, ...
        'initial_bps',q.policies.adaptive.initialPayload_bps, ...
        'initialRecoveryCount',q.policies.adaptive.initialRecoveryCount);
    events=causalBitrateAdapter(s,a);
    act=events.time_s(events.time_s<w);
    edges=unique([tOut;act]); edges=edges([true;diff(edges)>1e-9]);
    mid=(edges(1:end-1)+edges(2:end))/2; rate=repmat(a.initial_bps,numel(mid),1);
    for k=1:numel(mid)
        j=find(events.time_s<=mid(k),1,'last'); if ~isempty(j), rate(k)=events.rate_bps(j); end
    end
end
