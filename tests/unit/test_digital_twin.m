function tests=test_digital_twin
% Tests for the Week14 integrated twin on synthetic tracks only (no
% coordinates needed): consistency with the Week13 chain, the L0 link
% budget, a hand value of the telemetry margin and the LQE in an outage.
    tests=functiontests(localfunctions);
end

function setupOnce(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(fullfile(root,'experiments'));
    cfg=jsondecode(fileread(fullfile(root,'config','week13_interaction_design.json')));
    cfg.week12=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
    twin=jsondecode(fileread(fullfile(root,'config','week14_twin_design.json')));
    twin.lqe=jsondecode(fileread(fullfile(root,'config','week10_lqe_design.json')));
    tc.TestData.cfg=cfg; tc.TestData.twin=twin;
    tc.TestData.orbit=twinTrack(twin,"SYN_orbit","",120);
    tc.TestData.far=twinTrack(twin,"SYN_far","",120);
    tc.TestData.overhead=twinTrack(twin,"SYN_overhead","",120);
end

function o=opts(tc,varargin)
    o=rmfield(tc.TestData.twin.nominal,'class');
    o.predictor="hold"; o.outageStart_s=40; o.outageDuration_s=10;
    for k=1:2:numel(varargin), o.(varargin{k})=varargin{k+1}; end
end

function testSameVideoChainAsWeek13(tc)
    % the twin only changes the telemetry RF values: every video metric must
    % equal the Week13 run with the same options
    T=digitalTwinRun(tc.TestData.orbit,tc.TestData.cfg,tc.TestData.twin,opts(tc));
    R=week13InteractionRun(tc.TestData.orbit,tc.TestData.cfg,opts(tc));
    for f=["videoPointingLossMean_dB","videoPointingLossP95_dB","timeBelowTopModulation_s", ...
            "capacityMean_bps","deliveredFixed_bits","deliveredAdaptive_bits","droppedAdaptive_bits", ...
            "telemetryPointingLossP95_dB","maxPositionAge_s"]
        verifyEqual(tc,T.summary.(f),R.summary.(f),'AbsTol',1e-9,char(f));
    end
    verifyEqual(tc,T.timeline.videoAttenuation_dB,R.series.videoAttenuation_dB,'AbsTol',1e-12);
end

function testL0BudgetConsistency(tc)
    % rx power + pointing attenuation must equal the closed-form free-space
    % budget with the peak antenna gain at the same range (Week04 L0)
    for name=["orbit","far","overhead"]
        T=digitalTwinRun(tc.TestData.(name),tc.TestData.cfg,tc.TestData.twin,opts(tc));
        verifyLessThan(tc,T.summary.l0MaxError_dB,1e-9,char(name));
    end
end

function testTelemetryMarginHandValue(tc)
    % SYN_far at t = 50 s: E = -200, N = 2000, U = 120 -> d = 2013.6 m
    % FSPL(915 MHz) = 20 log10(4 pi d f / c) = 97.75 dB
    % margin = 30 + 2 + 6 - 97.75 + 96 = 36.25 dB minus a small Yagi loss
    T=digitalTwinRun(tc.TestData.far,tc.TestData.cfg,tc.TestData.twin,opts(tc,'outageStart_s',55));
    m=T.timeline.telemetryMargin_dB(abs(T.timeline.t_s-50)<1e-9);
    verifyGreaterThan(tc,m,35.5); verifyLessThanOrEqual(tc,m,36.26);
end

function testLqeLosesTelemetryInOutage(tc)
    % outage 40-50 s: no telemetry report -> after the 1.5 s receive age the
    % LQE is not VALID (state UNKNOWN); GOOD before and again after recovery
    T=digitalTwinRun(tc.TestData.orbit,tc.TestData.cfg,tc.TestData.twin,opts(tc));
    st=T.timeline.telemetryLqeState; t=T.timeline.t_s;
    verifyEqual(tc,st(abs(t-35)<1e-9),"GOOD");
    verifyTrue(tc,all(st(t>=43 & t<=50)=="UNKNOWN"));
    verifyEqual(tc,st(abs(t-60)<1e-9),"GOOD");
    % no report carries a time inside the outage
    r=T.telemetryReports;
    verifyFalse(tc,any(r.intervalStart_s>=40 & r.intervalStart_s<50));
end

function testTimelineShapeAndReproducibility(tc)
    T1=digitalTwinRun(tc.TestData.overhead,tc.TestData.cfg,tc.TestData.twin,opts(tc,'predictor',"kalman",'outageDuration_s',0));
    T2=digitalTwinRun(tc.TestData.overhead,tc.TestData.cfg,tc.TestData.twin,opts(tc,'predictor',"kalman",'outageDuration_s',0));
    verifyEqual(tc,T1.timeline.Properties.VariableNames,tc.TestData.twin.timeline');
    verifyEqual(tc,height(T1.timeline),1201);
    verifyTrue(tc,isequaln(T1.timeline,T2.timeline));
    % the overhead pass reaches the keyhole (elevation ~90 deg at t = 60 s)
    verifyGreaterThan(tc,max(T1.timeline.trueEl_deg),89);
end
