function T=digitalTwinRun(track,cfg,twin,opt)
%DIGITALTWINRUN One scenario of the integrated digital twin (W14-TWIN-V1).
%
% Purpose
%   The whole core research chain of the project in one call, on one
%   120 s scenario:
%     UAV motion -> GPS fixes -> telemetry (outage, latency, noise)
%     -> position prediction -> common pan/tilt tracker -> pointing error on
%     BOTH antennas -> 900 MHz telemetry margin and 5 GHz received power
%     -> modulation and capacity -> fixed and adaptive video through the
%     exact queue -> link-quality estimate (LQE) of both links.
%   No new physics: it reuses week13InteractionRun (Weeks 8, 9, 12, 13) and
%   adds the 900 MHz telemetry margin and the frozen Week10 LQE.
%
% Inputs
%   track  struct of columns t_s (from 0), E_m, N_m, U_m: station-relative
%          truth at the GPS fix times (see twinTrack)
%   cfg    decoded week13_interaction_design.json with cfg.week12 (bitrate)
%   twin   decoded week14_twin_design.json with twin.lqe (week10 design)
%   opt    week13InteractionRun options (predictor, outage, nominal values)
%
% Output T: struct
%   timeline   table on the 0.1 s grid, columns = twin.timeline
%   summary    struct: the Week13 metrics plus LQE time shares and the
%              L0 (closed-form link budget) consistency error
%   telemetryReports, videoReports  the LQE input samples (W10 format)
%   outage     [start duration] of the imposed telemetry outage [s]
%
% Theory (each step is a frozen model; see the Week reports)
%   telemetry margin [dB] = Prx_915MHz - receiver threshold (-96 dBm),
%   Prx = Ptx + Gair + Gyagi(pointing) - FSPL(d)             (Week04/07/08)
%   LQE: score = 0.6*norm(signal proxy) + 0.4*norm(delivery) with
%   first-order filters and hysteresis                       (Week10)
%
% Assumptions: everything SIMULATED; LQE input mappings are ASSUMED (see
%   config lqeInputs); up to V6 the LQE only observes; from V7 the video LQE
%   (radio-level inputs) gates the bitrate controller (CP TWIN 004 item 2e).
% Validation: tests/unit/test_digital_twin.m (synthetic tracks): equality
%   with week13InteractionRun, L0 consistency, LQE behaviour in an outage.

    % ---- 1. Week13 chain with the twin's telemetry RF values ---------------
    L=twin.telemetryLink;
    cfg.telemetry.rf=struct('frequency_Hz',L.frequency_Hz,'txPower_dBm',L.txPower_dBm, ...
        'txFeedLoss_dB',L.txFeedLoss_dB,'txGain_dBi',L.txGain_dBi, ...
        'rxFeedLoss_dB',L.rxFeedLoss_dB,'otherLoss_dB',L.otherLoss_dB);
    if isfield(twin,'channel'), cfg.channel=twin.channel; end   % V5+: two-ray, fading, stress
    if isfield(twin,'telemetryLoop')                            % V6+: closed telemetry loop
        cfg.telemetryLoop=twin.telemetryLoop;
        cfg.telemetryLoop.receiverThreshold_dBm=L.receiverThreshold_dBm;
    end
    if isfield(twin,'videoController')                          % V7+: LQE drives the adapter
        cfg.videoController=twin.videoController;
        cfg.videoController.lqe=videoLqeSpec(twin,cfg);
    end
    R=week13InteractionRun(track,cfg,opt);
    C=R.chain; S=C.tracker; t=R.series.t_s; n=numel(t);

    % ---- 2. Telemetry margin over the receiver threshold -------------------
    telRx=S.telemetry.rxPower_dBm;
    telMargin=telRx-L.receiverThreshold_dBm;

    % ---- 3. Video pointing error (same 3D antenna-frame model) -------------
    err=nan(n,1);
    for k=1:n
        if ~S.geometryValid(k), continue; end
        [~,~,~,~,err(k)]=assumedDirectionalGain(S.pan_deg(k),S.tilt_deg(k), ...
            C.trueAz_deg(k),C.trueEl_deg(k),C.videoPattern);
    end

    % ---- 4. Adaptive rate and queue contents on the output grid ------------
    % (rates are piecewise constant; take the value holding at each instant)
    e=C.adaptiveEdges_s; seg=discretize(min(t,e(end)-1e-9),e);
    adaptiveRate=C.adaptiveRate_bps(seg);
    fixedQ=[C.fixedQueue.queueStart_bits;C.fixedQueue.queueEnd_bits(end)];
    adaptQ=[C.adaptiveQueue.queueStart_bits;C.adaptiveQueue.queueEnd_bits(end)];
    adaptQ=adaptQ(min(seg+(t>=e(end)-1e-9),numel(adaptQ)));
    fixedQ=fixedQ(1:n);

    % ---- 5. LQE input reports (ASSUMED mappings, config lqeInputs) ---------
    P=twin.lqeInputs.reportPeriod_s; w=t(end); K=floor(w/P);
    lt=C.loggedTime_s; rt=C.receivedTime_s;
    telReports=emptyReports();
    for k=0:K-1
        a=k*P; b=a+P;
        sent=sum(lt>=a & lt<b); got=rt(rt>=a & rt<b);
        if isempty(got), continue; end                 % nothing received: no report
        sig=mean(interp1(t,telMargin,got,'linear','extrap'));
        telReports=addReport(telReports,a,b,b+opt.observationLatency_s,sig,numel(got),sent);
    end
    vidReports=emptyReports(); probeDelay=cfg.week12.inherited.probeDelay_s;
    vidMargin=R.series.videoRxPower_dBm-C.lowestThreshold_dBm;
    Q=C.adaptiveQueue;
    for k=0:K-1
        a=k*P; b=a+P;
        inWin=t>=a & t<b; sig=mean(vidMargin(inWin),'omitnan');
        if isnan(sig), sig=-Inf; end                   % no valid geometry: worst
        ov=max(0,min(e(2:end),b)-max(e(1:end-1),a))./diff(e);   % overlap share
        arrived=sum(ov.*Q.arrived_bits); dropped=sum(ov.*Q.dropped_bits);
        frac=1; if arrived>0, frac=1-dropped/arrived; end
        % counts must be integers: express the fraction in 1e-6 units
        vidReports=addReport(vidReports,a,b,b+probeDelay,max(sig,-1e6),round(1e6*frac),1e6);
    end
    spec=week10LqeSpec(twin.lqe);
    telQ=transparentLinkQuality(telReports,t,spec);
    if isfield(C,'videoController')
        % V7: the video LQE is the one the controller used (radio-level
        % inputs, rescaled signal range), shown on the 0.1 s grid
        vidReports=C.videoController.reports;
        vidQ=transparentLinkQuality(vidReports,t,cfg.videoController.lqe);
    else
        vidQ=transparentLinkQuality(vidReports,t,spec);
    end

    % ---- 6. L0 cross-check: rx power + attenuation (+ channel loss, V5+)
    %         = closed-form free-space budget -------------------------------
    v=cfg.video; l0=nan(n,2);
    chTel=zeros(n,1); chVid=zeros(n,1);
    if isfield(R.series,'videoChannelLoss_dB')
        chTel=R.series.telemetryChannelLoss_dB; chVid=R.series.videoChannelLoss_dB;
    end
    for k=find(S.geometryValid)'
        bt=freeSpaceLinkBudget(struct('distance_m',C.range_m(k),'frequency_Hz',L.frequency_Hz, ...
            'txPower_dBm',L.txPower_dBm,'txFeedLoss_dB',L.txFeedLoss_dB,'txGain_dBi',L.txGain_dBi, ...
            'rxGain_dBi',cfg.telemetry.groundPattern.peakGain_dBi,'rxFeedLoss_dB',L.rxFeedLoss_dB, ...
            'otherLoss_dB',L.otherLoss_dB));
        bv=freeSpaceLinkBudget(struct('distance_m',C.range_m(k),'frequency_Hz',v.rf.frequency_Hz, ...
            'txPower_dBm',v.rf.txPower_dBm,'txFeedLoss_dB',v.rf.txFeedLoss_dB,'txGain_dBi',v.rf.txGain_dBi, ...
            'rxGain_dBi',v.groundPattern.peakGain_dBi,'rxFeedLoss_dB',v.rf.rxFeedLoss_dB, ...
            'otherLoss_dB',v.rf.otherLoss_dB));
        l0(k,:)=[telRx(k)+S.telemetry.attenuation_dB(k)+chTel(k)-bt.rxPower_dBm, ...
                 R.series.videoRxPower_dBm(k)+R.series.videoAttenuation_dB(k)+chVid(k)-bv.rxPower_dBm];
    end

    % ---- 7. Timeline table (one row per 0.1 s) -----------------------------
    T=struct();
    hasMode=any(strcmp(twin.timeline,'operatorMode'));     % V3 column (CP W14 003)
    optional={'operatorMode','telemetryChannelLoss_dB','videoChannelLoss_dB'};
    names=twin.timeline(~ismember(twin.timeline,optional));
    T.timeline=table(t,C.trueAz_deg,C.trueEl_deg,C.range_m,R.series.positionAge_s, ...
        S.pan_deg,S.tilt_deg,err,R.series.videoAttenuation_dB,R.series.telemetryAttenuation_dB, ...
        telRx,telMargin,telQ.filteredScore,telQ.hysteresisState,R.series.videoRxPower_dBm, ...
        R.series.modulationIndex,R.series.capacity_bps,adaptiveRate,fixedQ,adaptQ, ...
        vidQ.filteredScore,vidQ.hysteresisState,'VariableNames',names);
    dt=[diff(t);0];
    if hasMode
        % who aims the dish: TRACKER (proposed), EYE (operator sees the UAV),
        % CALLOUT (out of sight: spoken directions from the ground station)
        mode=repmat("TRACKER",n,1);
        if isfield(opt,'pointingSource'), mode(:)=string(opt.pointingSource); end
        if isfield(C,'operatorVisible'), mode(:)="EYE"; mode(~C.operatorVisible)="CALLOUT"; end
        if isfield(C,'operatorConfused'), mode(C.operatorConfused & C.operatorVisible)="WRONG_TARGET"; end
        T.timeline.operatorMode=mode;
    end
    if any(strcmp(twin.timeline,'videoChannelLoss_dB'))     % V5 columns (CP TWIN 004)
        T.timeline.telemetryChannelLoss_dB=chTel;
        T.timeline.videoChannelLoss_dB=chVid;
    end
    T.timeline=T.timeline(:,twin.timeline);                 % column order of the design
    share=@(st,s) sum(dt(st==s))/w;
    T.summary=R.summary;
    T.summary.telemetryMarginMin_dB=min(telMargin);
    T.summary.telemetryLqeGoodShare=share(telQ.hysteresisState,"GOOD");
    T.summary.telemetryLqeBadShare=share(telQ.hysteresisState,"BAD");
    T.summary.telemetryLqeUnknownShare=share(telQ.hysteresisState,"UNKNOWN");
    T.summary.videoLqeGoodShare=share(vidQ.hysteresisState,"GOOD");
    T.summary.videoLqeBadShare=share(vidQ.hysteresisState,"BAD");
    T.summary.l0MaxError_dB=max(abs(l0(:)),[],'omitnan');
    % queueing delay of the video bits at the radio buffer (V7.2, additive:
    % no other value depends on it)
    F=C.fixedQueue; A=C.adaptiveQueue;
    dF=fluidQueueDelay(t,F.arrived_bits-F.dropped_bits,F.served_bits);
    dA=fluidQueueDelay(C.adaptiveEdges_s,A.arrived_bits-A.dropped_bits,A.served_bits);
    T.summary.videoDelayFixedMax_s=dF.max_s; T.summary.videoDelayFixedP95_s=dF.p95_s;
    T.summary.videoDelayAdaptiveMax_s=dA.max_s; T.summary.videoDelayAdaptiveP95_s=dA.p95_s;
    if hasMode
        T.summary.timeOperatorOutOfSight_s=sum(dt(mode=="CALLOUT"));
        % V7.3: wrong-aircraft spells (same columns for every scenario of a
        % design that has them; older designs keep their exact columns)
        if isfield(twin,'configurations') && isfield(twin.configurations,'legacy_manual') && ...
                isfield(twin.configurations.legacy_manual.operator,'confusionRate_per_s')
            T.summary.operatorWrongTargetEvents=0;
            if isfield(C,'operatorWrongTargetEvents'), T.summary.operatorWrongTargetEvents=C.operatorWrongTargetEvents; end
            T.summary.timeOperatorWrongTarget_s=sum(dt(mode=="WRONG_TARGET"));
        end
    end
    T.telemetryReports=telReports; T.videoReports=vidReports;
    T.telemetryReceivedTime_s=C.receivedTime_s;   % log times of the fixes that reached the GCS
    T.outage=[opt.outageStart_s opt.outageDuration_s];
end

function s=videoLqeSpec(twin,cfg)
    % W10 LQE with the video signal range rescaled to the modulation ladder
    % (V7, CP TWIN 004 item 2e): 0 at the lowest threshold, 1 at the top one,
    % so the score moves where the capacity moves instead of saturating.
    s=week10LqeSpec(twin.lqe);
    m=cfg.video.modulation;
    s.signalProxyRange_dB=[0 m.sensitivity_dBm(end)-m.sensitivity_dBm(1)];
end

function r=emptyReports()
    z=zeros(0,1);
    r=struct('intervalStart_s',z,'metricTime_s',z,'arrivalTime_s',z, ...
        'signalProxy_dB',z,'deliveredCount',z,'sentCount',z);
end

function r=addReport(r,a,b,arrival,sig,got,sent)
    r.intervalStart_s(end+1,1)=a; r.metricTime_s(end+1,1)=b; r.arrivalTime_s(end+1,1)=arrival;
    r.signalProxy_dB(end+1,1)=sig; r.deliveredCount(end+1,1)=got; r.sentCount(end+1,1)=sent;
end
