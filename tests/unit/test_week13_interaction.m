function tests=test_week13_interaction
% Tests for the Week13 single-run chain on a synthetic orbit (no coordinates):
% 300 m radius, 60 m above the station, 15 m/s (2.86 deg/s azimuth rate).
    tests=functiontests(localfunctions);
end

function setupOnce(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(fullfile(root,'experiments'));
    cfg=jsondecode(fileread(fullfile(root,'config','week13_interaction_design.json')));
    cfg.week12=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
    tc.TestData.cfg=cfg;
    t=(0:0.2:125)'; w=15/300;
    tc.TestData.track=struct('t_s',t,'E_m',300*sin(w*t),'N_m',300*cos(w*t),'U_m',60+0*t);
end

function o=opts(varargin)
    o=struct('predictor',"kalman",'outageStart_s',40,'outageDuration_s',0, ...
        'beamwidth_deg',12,'mountOffsetAz_deg',0,'mountOffsetEl_deg',0,'noiseSigma_m',1.5, ...
        'observationLatency_s',0.1,'commandLatency_s',0.25,'macEfficiency',0.6, ...
        'sensitivityTolerance_dB',0,'seed',7);
    for k=1:2:numel(varargin), o.(varargin{k})=varargin{k+1}; end
end

function testHealthyOrbitKeepsTopModulation(tc)
    % 307 m, 5735 MHz: FSPL ~97.4 dB -> Prx ~ 21-2+3+23-97.4 = -52.4 dBm,
    % 20 dB above the top threshold (-72 dBm): pointing loss must stay small.
    R=week13InteractionRun(tc.TestData.track,tc.TestData.cfg,opts());
    verifyLessThan(tc,R.summary.videoPointingLossP95_dB,3);
    verifyEqual(tc,R.summary.timeVideoOut_s,0);
    verifyEqual(tc,R.summary.droppedFixed_bits,0);
    verifyEqual(tc,R.summary.deliveredFixed_bits,3e6*120,'RelTol',1e-9);
    verifyGreaterThan(tc,R.summary.capacityMean_bps,40e6);
end

function testOutageAgesPosition(tc)
    % with a 10 s outage the decision-time position age exceeds 10 s
    R=week13InteractionRun(tc.TestData.track,tc.TestData.cfg,opts('outageDuration_s',10,'predictor',"hold"));
    verifyGreaterThan(tc,R.summary.maxPositionAge_s,10);
    verifyLessThan(tc,R.summary.maxPositionAge_s,10.6);
    R0=week13InteractionRun(tc.TestData.track,tc.TestData.cfg,opts('predictor',"hold"));
    verifyLessThan(tc,R0.summary.maxPositionAge_s,0.6);
end

function testHoldLosesMoreThanKalmanDuringOutage(tc)
    % during a 10 s outage the held position falls 150 m behind (~28 deg):
    % the narrow video beam loses far more than the wide telemetry beam.
    % (the peak lasts ~4.6 s < 5 % of 120 s, so compare maxima, not p95)
    H=week13InteractionRun(tc.TestData.track,tc.TestData.cfg,opts('outageDuration_s',10,'predictor',"hold"));
    hv=max(H.series.videoAttenuation_dB); ht=max(H.series.telemetryAttenuation_dB);
    verifyGreaterThan(tc,hv,20);       % 12*(28.6/12)^2 capped at 30 dB
    verifyLessThan(tc,ht,5);           % 12*(28.6/60)^2 = 2.7 dB on the Yagi
    % Kalman filters velocity and extrapolates along the tangent (~2 deg off
    % after 10 s). Naive CV is NOT expected to help: its velocity is the
    % difference of the last two noisy fixes (1.5 m at 0.2 s -> ~10.6 m/s
    % noise), which over 10 s is ~100 m (finding recorded in the report).
    K=week13InteractionRun(tc.TestData.track,tc.TestData.cfg,opts('outageDuration_s',10,'predictor',"kalman"));
    verifyLessThan(tc,max(K.series.videoAttenuation_dB),hv);
end

function testReproducibleWithSeed(tc)
    a=week13InteractionRun(tc.TestData.track,tc.TestData.cfg,opts('seed',3));
    b=week13InteractionRun(tc.TestData.track,tc.TestData.cfg,opts('seed',3));
    verifyEqual(tc,a.summary,b.summary);
end

function testConservationOfDeliveredBits(tc)
    % adaptive never offers more than the fixed policy and never drops more
    R=week13InteractionRun(tc.TestData.track,tc.TestData.cfg,opts('outageDuration_s',10,'predictor',"hold"));
    verifyLessThanOrEqual(tc,R.summary.droppedAdaptive_bits,R.summary.droppedFixed_bits+1e-6);
    verifyTrue(tc,all(ismember(R.events.rate_bps,tc.TestData.cfg.week12.ladder_bps)));
end
