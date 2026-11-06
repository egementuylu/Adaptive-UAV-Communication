function tests = test_cp_l1_002_overhead
%TEST_CP_L1_002_OVERHEAD Synthetic overhead LOS and diagnostic invariants.
%  startupProject
%  r = runtests('tests/integration/test_cp_l1_002_overhead.m');
%  assertSuccess(r);
    tests=functiontests(localfunctions);
end

function testVerticalAtCrossing(tc)
    t=(0:0.1:20)';
    l=syntheticOverheadLos(t,15,0,100,10);
    i=find(abs(t-10)<1e-9,1);
    verifyEqual(tc,l.horizontalRange_m(i),0,'AbsTol',1e-10);
    verifyTrue(tc,isnan(l.azimuth_deg(i)));
    verifyEqual(tc,l.elevation_deg(i),90,'AbsTol',1e-10);
    verifyEqual(tc,l.slantRange_m(i),100,'AbsTol',1e-10);
end

function testFiveAndTwentyMetreMiss(tc)
    t=(0:0.1:20)';
    a=syntheticOverheadLos(t,15,5,100,10);
    b=syntheticOverheadLos(t,15,20,100,10);
    verifyEqual(tc,min(a.horizontalRange_m),5,'AbsTol',1e-8);
    verifyEqual(tc,min(b.horizontalRange_m),20,'AbsTol',1e-8);
    verifyGreaterThan(tc,max(a.elevation_deg),max(b.elevation_deg));
    verifyTrue(tc,all(isfinite(a.azimuth_deg)));
end

function testInvalidTimeAndHeight(tc)
    verifyError(tc,@()syntheticOverheadLos([0;0],15,0,100,0), ...
        'overhead:InvalidTimes');
    verifyError(tc,@()syntheticOverheadLos([0;1],15,0,100,2), ...
        'overhead:InvalidTimes');
end

function testTwoLinkDiagnosticAndNoApproval(tc)
    t=(0:0.1:20)';
    l=syntheticOverheadLos(t,15,5,100,10);
    [tracker,tele,video]=fixtures();
    tracker.commandTime_s=t;
    tracker.commandAz_deg=l.azimuth_deg;
    tracker.commandEl_deg=l.elevation_deg;
    r=simulateCommonTrackerLinks(t,l.azimuth_deg,l.elevation_deg, ...
        l.slantRange_m,tracker,tele,video);
    metrics=overheadDiagnosticMetrics(l,r,tracker,3);
    verifyTrue(tc,all(r.geometryValid));
    verifyTrue(tc,all(isfinite(r.video.rxPower_dBm)));
    verifyFalse(tc,metrics.policyApproved);
    verifyFalse(tc,metrics.eligibleForScientificComparison);
    verifyFalse(tc,metrics.mechanicalCableWrapAssessed);
    verifyGreaterThanOrEqual(tc,metrics.video.penaltyP95_dB,0);
    verifyGreaterThanOrEqual(tc,metrics.keyholeSampleCount,1);
end

function testDiagnosticRateLimit(tc)
    t=(0:0.2:20)';
    l=syntheticOverheadLos(t,15,20,100,10);
    [tracker,tele,video]=fixtures();
    tracker.commandTime_s=t;
    tracker.commandAz_deg=l.azimuth_deg;
    tracker.commandEl_deg=l.elevation_deg;
    r=simulateCommonTrackerLinks(t,l.azimuth_deg,l.elevation_deg, ...
        l.slantRange_m,tracker,tele,video);
    m=overheadDiagnosticMetrics(l,r,tracker,3);
    verifyEqual(tc,m.sampledPanRateExceededCount,0);
    verifyEqual(tc,m.sampledTiltRateExceededCount,0);
    verifyGreaterThanOrEqual(tc,m.video.fractionTimePenaltyAboveThreshold,0);
    verifyLessThanOrEqual(tc,m.video.fractionTimePenaltyAboveThreshold,1);
end

function [tracker,tele,video]=fixtures()
    tracker=struct('mode','SLEW','initialPan_deg',90, ...
        'initialTilt_deg',0,'panRate_deg_s',60, ...
        'tiltRate_deg_s',30,'tiltMin_deg',0, ...
        'tiltMax_deg',90,'commandLatency_s',0.1, ...
        'keyholeElevation_deg',85);
    rf=struct('frequency_Hz',900e6,'txPower_dBm',20, ...
        'txFeedLoss_dB',0,'txGain_dBi',0, ...
        'rxFeedLoss_dB',0,'otherLoss_dB',0);
    p=struct('peakGain_dBi',6,'beamwidthAz_deg',60, ...
        'beamwidthEl_deg',60,'maxAtten_dB',25, ...
        'azOffset_deg',0,'elOffset_deg',0);
    tele=struct('rf',rf,'pattern',p);
    rf.frequency_Hz=5.735e9;
    p.peakGain_dBi=12;
    p.beamwidthAz_deg=20;
    p.beamwidthEl_deg=20;
    p.maxAtten_dB=30;
    video=struct('rf',rf,'pattern',p);
end

