function tests=test_telemetry_loop
% CP TWIN 004 item 2d (W14-TWIN-V6): closed telemetry loop. A fix reaches
% the ground station with p = 1/(1+exp(-margin/w)) at its send time; the
% tracker then uses only the fixes that arrived.
    tests=functiontests(localfunctions);
end

function setupOnce(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(fullfile(root,'experiments'));
    cfg=jsondecode(fileread(fullfile(root,'config','week13_interaction_design.json')));
    cfg.week12=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
    lqe=jsondecode(fileread(fullfile(root,'config','week10_lqe_design.json')));
    v5=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v5.json'))); v5.lqe=lqe;
    v6=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v6.json'))); v6.lqe=lqe;
    tc.TestData.cfg=twinDesignOverrides(cfg,v6); tc.TestData.v5=v5; tc.TestData.v6=v6;
    o=rmfield(v6.nominal,'class'); o.predictor="hold"; o.outageStart_s=30; o.outageDuration_s=10;
    tc.TestData.opt=o;
    tc.TestData.orbit=twinTrack(v6,"SYN_orbit","",120);
end

function testDeliveryProbabilityHandValues(tc)
    p=telemetryDeliveryProbability([0;3;-3;30;-30;NaN],1);
    verifyEqual(tc,p(1),0.5,'AbsTol',1e-15);
    verifyEqual(tc,p(2),1/(1+exp(-3)),'AbsTol',1e-15);        % 0.9526
    verifyEqual(tc,p(2)+p(3),1,'AbsTol',1e-15);                % symmetric
    verifyGreaterThan(tc,p(4),1-1e-12); verifyLessThan(tc,p(5),1e-12);
    verifyEqual(tc,p(6),0);                                    % no geometry: no packet
    verifyTrue(tc,all(diff(telemetryDeliveryProbability((-10:10)',2))>0));
    verifyError(tc,@()telemetryDeliveryProbability(1,0),'MATLAB:validators:mustBePositive');
end

function testV6KeepsV5(tc)
    d=tc.TestData;
    for f=["scenarios","configurations","nominal","telemetryLink","overrides","channel","timeline","windows","synthetic"]
        verifyEqual(tc,d.v6.(f),d.v5.(f),f);
    end
end

function testHealthyLinkReproducesV5(tc)
    % 45 dB of margin: every fix arrives, the loop converges at once and the
    % timeline equals the open-loop V5 timeline exactly
    d=tc.TestData;
    A=digitalTwinRun(d.orbit,d.cfg,d.v5,d.opt);
    B=digitalTwinRun(d.orbit,d.cfg,d.v6,d.opt);
    verifyEqual(tc,B.timeline,A.timeline);
    verifyEqual(tc,B.summary.telemetryFixesLostToMargin,0);
    verifyEqual(tc,B.summary.telemetryLoopIterations,1);
end

function testFixesOutsideTheWindowAreNotDecided(tc)
    % a real track runs past the 120 s window; P_rx is not defined there,
    % so those fixes must not be judged from an extrapolated margin
    d=tc.TestData; tr=d.orbit; dt=tr.t_s(2)-tr.t_s(1);
    k=(1:50)'; n=numel(tr.t_s);
    tr.t_s=[tr.t_s; tr.t_s(n)+k*dt];
    for f=["E_m","N_m","U_m"], tr.(f)=[tr.(f); repmat(tr.(f)(n),50,1)]; end
    tw=d.v6; tw.channel.telemetry.extraLoss_dB=20;          % margin still > 20 dB in the window
    A=digitalTwinRun(d.orbit,d.cfg,tw,d.opt);
    B=digitalTwinRun(tr,d.cfg,tw,d.opt);
    verifyEqual(tc,A.summary.telemetryFixesLostToMargin,0);
    verifyEqual(tc,B.summary.telemetryFixesLostToMargin,0);  % the 50 late fixes are not judged
end

function testOperatorPointingIgnoresTheLoop(tc)
    % the old system's operator aims by eye: losing telemetry fixes must
    % not move the dish (only the telemetry reception changes)
    d=tc.TestData;
    for conf=["legacy","legacy_manual"]
        tw=d.v6; [c,t,o]=twinConfiguration(d.cfg,tw,conf,d.opt);
        A=digitalTwinRun(d.orbit,c,t,o);
        t.channel.telemetry.extraLoss_dB=60;                   % far below the threshold
        B=digitalTwinRun(d.orbit,c,t,o);
        verifyEqual(tc,B.timeline.trackerPan_deg,A.timeline.trackerPan_deg,conf);
        verifyEqual(tc,B.timeline.videoAttenuation_dB,A.timeline.videoAttenuation_dB,conf);
        verifyGreaterThan(tc,B.summary.telemetryFixesLostToMargin,0,conf);
    end
end

function testWeakLinkIsAFixedPointOfTheCausalRule(tc)
    % 45 dB extra loss on the telemetry link: fixes are lost; the delivered
    % set must equal the rule applied to the FINAL margins (fixed point)
    d=tc.TestData; tw=d.v6; tw.channel.telemetry.extraLoss_dB=45;
    B=digitalTwinRun(d.orbit,d.cfg,tw,d.opt);
    verifyGreaterThan(tc,B.summary.telemetryFixesLostToMargin,0);
    % recompute the decision for every fix outside the imposed outage
    tr=d.orbit; keep=~(tr.t_s>=d.opt.outageStart_s & tr.t_s<d.opt.outageStart_s+d.opt.outageDuration_s);
    mt=tr.t_s(keep);
    u=rand(RandStream('mt19937ar','Seed',d.opt.seed+tw.telemetryLoop.seedOffset),numel(mt),1);
    t=B.timeline.t_s; in=mt>=t(1) & mt<=t(end);          % outside the window: not judged
    p=ones(numel(mt),1);
    p(in)=telemetryDeliveryProbability(interp1(t,B.timeline.telemetryMargin_dB,mt(in),'linear'),tw.telemetryLoop.perWidth_dB);
    want=u<p;
    verifyEqual(tc,B.telemetryReceivedTime_s,mt(want));
    verifyEqual(tc,nnz(want),numel(mt)-B.summary.telemetryFixesLostToMargin);
    rt=B.telemetryReports;   % reports exist only for seconds with a received fix
    verifyGreaterThanOrEqual(tc,B.summary.maxPositionAge_s,10);   % at least the imposed outage
    verifyNotEmpty(tc,rt);
end
