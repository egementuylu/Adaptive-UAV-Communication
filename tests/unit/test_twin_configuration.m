function tests=test_twin_configuration
% Tests for W14-TWIN-V2 (CP W14 002): the legacy configuration replaces only
% the listed inputs, "proposed" is V1 unchanged, and the 3 km stress pass
% behaves as the hand calculation in the CP predicts.
    tests=functiontests(localfunctions);
end

function setupOnce(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(fullfile(root,'experiments'));
    cfg=jsondecode(fileread(fullfile(root,'config','week13_interaction_design.json')));
    cfg.week12=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
    twin=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v2.json')));
    twin.lqe=jsondecode(fileread(fullfile(root,'config','week10_lqe_design.json')));
    tc.TestData.cfg=cfg; tc.TestData.twin=twin;
    o=rmfield(twin.nominal,'class'); o.predictor="hold"; o.outageStart_s=30; o.outageDuration_s=60;
    tc.TestData.opt=o;
    tc.TestData.far3=twinTrack(twin,"SYN_far3km","",120);
end

function testProposedIsUnchanged(tc)
    [c,t,o]=twinConfiguration(tc.TestData.cfg,tc.TestData.twin,"proposed",tc.TestData.opt);
    verifyEqual(tc,c,tc.TestData.cfg); verifyEqual(tc,t,tc.TestData.twin); verifyEqual(tc,o,tc.TestData.opt);
end

function testLegacyReplacesListedInputsOnly(tc)
    [c,t,o]=twinConfiguration(tc.TestData.cfg,tc.TestData.twin,"legacy",tc.TestData.opt);
    verifyEqual(tc,t.telemetryLink.frequency_Hz,868e6);
    verifyEqual(tc,t.telemetryLink.txGain_dBi,2);
    verifyEqual(tc,t.telemetryLink.txPower_dBm,tc.TestData.twin.telemetryLink.txPower_dBm);  % kept
    verifyEqual(tc,c.telemetry.groundPattern.peakGain_dBi,2);
    verifyEqual(tc,c.telemetry.groundPattern.maxAtten_dB,0);            % omni
    verifyEqual(tc,c.video.rf.txGain_dBi,2.6);                         % Lollipop
    verifyEqual(tc,c.video.groundPattern,tc.TestData.cfg.video.groundPattern);   % same LiteBeam
    verifyEqual(tc,[c.tracker.panRate_deg_s c.tracker.tiltRate_deg_s],[30 10]);
    verifyEqual(tc,[o.noiseSigma_m o.observationLatency_s o.outageDuration_s],[0 1 0]);
    verifyEqual(tc,o.predictor,"hold");
    verifyError(tc,@() twinConfiguration(tc.TestData.cfg,tc.TestData.twin,"nosuch",tc.TestData.opt), ...
        'week14:InvalidInput');
end

function testLegacyTelemetryHasNoPointingLoss(tc)
    [c,t,o]=twinConfiguration(tc.TestData.cfg,tc.TestData.twin,"legacy",tc.TestData.opt);
    T=digitalTwinRun(tc.TestData.far3,c,t,o);
    verifyEqual(tc,max(T.timeline.telemetryAttenuation_dB),0);
    verifyLessThan(tc,T.summary.l0MaxError_dB,1e-9);
end

function testFar3kmHoldLosesVideoKalmanKeepsIt(tc)
    % CP W14 002 hand value: a 60 s hold at 3 km sweeps up to ~23 deg, the
    % dish reaches the 30 dB cap and Prx ~ -102 dBm < -99 dBm: video out for
    % roughly 13 s. A straight line is predicted well by Kalman: no outage.
    o=tc.TestData.opt;
    H=digitalTwinRun(tc.TestData.far3,tc.TestData.cfg,tc.TestData.twin,o);
    o.predictor="kalman";
    K=digitalTwinRun(tc.TestData.far3,tc.TestData.cfg,tc.TestData.twin,o);
    verifyGreaterThan(tc,H.summary.timeVideoOut_s,5);
    verifyLessThan(tc,H.summary.timeVideoOut_s,25);
    verifyEqual(tc,K.summary.timeVideoOut_s,0);
    verifyLessThan(tc,H.summary.deliveredAdaptive_bits+H.summary.droppedAdaptive_bits, ...
        H.summary.deliveredFixed_bits+H.summary.droppedFixed_bits);    % adapter stepped down
end
