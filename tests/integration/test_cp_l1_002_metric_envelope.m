function tests=test_cp_l1_002_metric_envelope
%TEST_CP_L1_002_METRIC_ENVELOPE Golden values, no actual hardware model.
    tests=functiontests(localfunctions);
end

function testClippedIrregularWindowAndCap(tc)
    t=[0;1;3;4];
    a=[0;10;30;30];
    sep=[0;15;75;75];
    r=timeWindowPenaltyStats(t,a,sep,0.5,3.5,30,5);
    verifyEqual(tc,r.duration_s,3,'AbsTol',1e-12);
    verifyEqual(tc,r.supportIntervals,3);
    verifyEqual(tc,r.timeWeightedP50_dB,10);
    verifyEqual(tc,r.timeWeightedP95_dB,30);
    verifyEqual(tc,r.timeWeightedSeparationP95_deg,75);
    verifyEqual(tc,r.timeFractionAtCap,1/6,'AbsTol',1e-12);
    verifyEqual(tc,r.sampleFractionAtCap,1/3,'AbsTol',1e-12);
    verifyEqual(tc,r.timeFractionPenaltyAboveThreshold,5/6,'AbsTol',1e-12);
    verifyFalse(tc,r.scientificComparisonApproved);
end

function testNeverAcceptsWrongShapeOrCap(tc)
    t=(0:3)';
    verifyError(tc,@()timeWindowPenaltyStats(t,[0;1;2;99], ...
        [0;1;2;3],0,3,30,3),'metrics:InvalidValues');
    verifyError(tc,@()timeWindowPenaltyStats(t,[0;1;2;3], ...
        [0;1;2;3],2,2,30,3),'metrics:InvalidWindow');
end

function testUnwrappedAndCableEstimate(tc)
    t=[0;1;2;3];p=[350;10;30;50];tilt=zeros(4,1);
    az=[0;90;180;270];
    r=analyzeSampledPanEnvelope(t,p,tilt,az, ...
        100*ones(4,1),envelope(350));
    verifyEqual(tc,r.panUnwrappedEstimate_deg, ...
        [350;370;390;410],'AbsTol',1e-12);
    verifyEqual(tc,r.totalAbsoluteTravelEstimate_deg,60);
    verifyEqual(tc,r.netPanTravelEstimate_deg,60);
    verifyEqual(tc,r.maxAbsCableTwistEstimate_deg,60);
    verifyTrue(tc,r.panHardStopEstimateViolated);
    verifyTrue(tc,r.cableBudgetEstimateViolated);
    verifyFalse(tc,r.panRateSampleViolated);
    verifyTrue(tc,r.maxFiniteLosRateDemand_deg_s>60);
    verifyFalse(tc,r.actualCableTwistObservable);
end

function testHalfTurnAmbiguity(tc)
    env=envelope(0);
    r=analyzeSampledPanEnvelope([0;1;2],[0;180;0], ...
        [0;0;0],[0;0;0],[1;1;1],env);
    verifyEqual(tc,numel(r.halfTurnAmbiguousIntervals),2);
    verifyEqual(tc,r.panUnwrappedEstimate_deg,[0;-180;-360]);
    verifyFalse(tc,r.physicalSafetyApproved);
end

function testInvalidStartUnwrap(tc)
    env=envelope(2);
    verifyError(tc,@()analyzeSampledPanEnvelope([0;1;2], ...
        [0;0;0],[0;0;0],[0;0;0],[100;100;100],env), ...
        'envelope:InitialMismatch');
end

function testPhaseSeparationWithRealRFInterface(tc)
    t=(0:1:20)';
    los=syntheticOverheadLos(t,10,0,100,10);
    [tracker,tele,video]=fixtures();
    tracker.commandTime_s=t;
    tracker.commandAz_deg=los.azimuth_deg;
    tracker.commandEl_deg=los.elevation_deg;
    s=simulateCommonTrackerLinks(t,los.azimuth_deg, ...
        los.elevation_deg,los.slantRange_m,tracker,tele,video);
    phaseSpec=struct('acquisitionEnd_s',4, ...
        'overheadHalfWidth_s',2,'penaltyThreshold_dB',3);
    p=phaseSeparatedOverheadMetrics(los,s,tele,video,phaseSpec);
    verifyEqual(tc,p.phaseBoundaries_s,[0 4 8 12 20]);
    verifyEqual(tc,p.overhead.video.duration_s,4);
    verifyGreaterThanOrEqual(tc,p.overhead.video.timeFractionAtCap,0);
    verifyTrue(tc,isfinite(p.overhead.telemetry.timeWeightedP95_dB));
    verifyFalse(tc,p.policyApproved);
    e=envelope(90);
    d=analyzeSampledPanEnvelope(t,s.pan_deg,s.tilt_deg, ...
        los.azimuth_deg,los.horizontalRange_m,e);
    verifyEqual(tc,d.maxFiniteLosRateDemand_deg_s,0);
    verifyEqual(tc,d.losAzRateUndefinedIntervalCount,2);
    verifyFalse(tc,d.losSampledRateHeuristicPassed);
end

function r=envelope(start)
    r=struct('panMin_deg',0,'panMax_deg',400, ...
        'tiltMin_deg',0,'tiltMax_deg',90, ...
        'panRate_deg_s',60,'tiltRate_deg_s',30, ...
        'panAcceleration_deg_s2',100, ...
        'tiltAcceleration_deg_s2',100, ...
        'panStartUnwrapped_deg',start,'allowedCableTwist_deg',50, ...
        'losResolutionRadius_m',1,'losMaxInterval_deg',20);
end

function [tr,tele,video]=fixtures()
    tr=struct('mode','SLEW','initialPan_deg',90, ...
        'initialTilt_deg',0,'panRate_deg_s',60, ...
        'tiltRate_deg_s',30,'tiltMin_deg',0,'tiltMax_deg',90, ...
        'commandLatency_s',0.1,'keyholeElevation_deg',85);
    rf=struct('frequency_Hz',900e6,'txPower_dBm',20, ...
        'txFeedLoss_dB',0,'txGain_dBi',0, ...
        'rxFeedLoss_dB',0,'otherLoss_dB',0);
    pattern=struct('peakGain_dBi',6,'beamwidthAz_deg',60, ...
        'beamwidthEl_deg',60,'maxAtten_dB',25, ...
        'azOffset_deg',0,'elOffset_deg',0);
    tele=struct('rf',rf,'pattern',pattern);
    rf.frequency_Hz=5.735e9;
    pattern.peakGain_dBi=12;
    pattern.beamwidthAz_deg=20;
    pattern.beamwidthEl_deg=20;
    pattern.maxAtten_dB=30;
    video=struct('rf',rf,'pattern',pattern);
end

function testOffGridZenithAndNearMiss(tc)
    t=(0:0.1:20)';
    for miss=[0,0.01,-0.01]
        los=syntheticOverheadLos(t,10,miss,100,10.05);
        e=envelope(0);e.losResolutionRadius_m=1;
        r=analyzeSampledPanEnvelope(t,zeros(size(t)),zeros(size(t)), ...
            los.azimuth_deg,los.horizontalRange_m,e);
        verifyFalse(tc,r.losSampledRateHeuristicPassed);
        verifyNotEmpty(tc,r.losNearOriginIntervals);
        verifyFalse(tc,r.continuousLosRateObservable);
        if miss==0
            verifyEqual(tc,numel(r.losHalfTurnAmbiguousIntervals),1);
            verifyEqual(tc,r.losAzRateUndefinedIntervalCount,0);
        end
    end
end

function testIrregularAccelerationAndInterpretation(tc)
    r=analyzeSampledPanEnvelope([0;1;3],[0;10;50],[0;0;0], ...
        [0;0;0],[100;100;100],envelope(0));
    verifyEqual(tc,r.sampledPanAcceleration_deg_s2,20/3,'AbsTol',1e-12);
    verifyEqual(tc,r.accelerationModel,'UNBOUNDED_IN_MODEL');
    verifyEqual(tc,r.panConstraintInterpretation, ...
        'DIRECTION_CONVENTION_DEPENDENT_ESTIMATE');
end

function testSampleVersusTimeWeightedP95(tc)
    r=timeWindowPenaltyStats([0;0.2;0.4;10],[30;0;0;0], ...
        zeros(4,1),0,10,30,3);
    verifyEqual(tc,r.sampleP95_dB,30);
    verifyEqual(tc,r.timeWeightedP95_dB,0);
end

function testFastCloseMissesFailHeuristic(tc)
    t=(0:0.1:20)';
    for vMiss=[30 15;1.01 1.5]
        los=syntheticOverheadLos(t,vMiss(1),vMiss(2),100,10);
        r=analyzeSampledPanEnvelope(t,zeros(size(t)),zeros(size(t)), ...
            los.azimuth_deg,los.horizontalRange_m,envelope(0));
        verifyFalse(tc,r.losSampledRateHeuristicPassed);
        verifyNotEmpty(tc,r.losUnderresolvedIntervals);
        verifyFalse(tc,r.continuousLosRateObservable);
        analyticPeak=rad2deg(vMiss(1)/vMiss(2));
        verifyLessThan(tc,r.maxFiniteLosRateDemand_deg_s/analyticPeak,0.8);
    end
end

function testFiveMetreMissPassesHeuristic(tc)
    t=(0:0.1:20)';
    for crossing=[10 10.05]
        los=syntheticOverheadLos(t,15,5,100,crossing);
        r=analyzeSampledPanEnvelope(t,zeros(size(t)),zeros(size(t)), ...
            los.azimuth_deg,los.horizontalRange_m,envelope(0));
        verifyTrue(tc,r.losSampledRateHeuristicPassed);
        verifyEmpty(tc,r.losUnderresolvedIntervals);
        verifyFalse(tc,r.continuousLosRateObservable);
        verifyGreaterThan(tc,r.maxFiniteLosRateDemand_deg_s/rad2deg(15/5),0.95);
    end
end

function testWindowGuards(tc)
    t=[0;1;2]; a=zeros(3,1);
    verifyError(tc,@()timeWindowPenaltyStats(t,a,a,-1,2,30,3),'metrics:InvalidWindow');
    verifyError(tc,@()timeWindowPenaltyStats(t,a,a,0,3,30,3),'metrics:InvalidWindow');
    verifyError(tc,@()timeWindowPenaltyStats([0;2;1],a,a,0,1,30,3),'metrics:InvalidWindow');
    verifyError(tc,@()timeWindowPenaltyStats(t,a,[0;181;0],0,2,30,3),'metrics:InvalidValues');
end

function testEnvelopeGuards(tc)
    t=[0;1;2];a=zeros(3,1);h=100*ones(3,1);e=envelope(0);
    verifyError(tc,@()analyzeSampledPanEnvelope(t,a,a,a,h, ...
        rmfield(e,'losResolutionRadius_m')),'envelope:MissingField');
    e.losResolutionRadius_m=-1;
    verifyError(tc,@()analyzeSampledPanEnvelope(t,a,a,a,h,e),'envelope:InvalidSpec');
    e=envelope(0);e.losMaxInterval_deg=90;
    verifyError(tc,@()analyzeSampledPanEnvelope(t,a,a,a,h,e),'envelope:InvalidSpec');
    e=envelope(0);e.panRate_deg_s=0;
    verifyError(tc,@()analyzeSampledPanEnvelope(t,a,a,a,h,e),'envelope:InvalidSpec');
    e=envelope(0);
    verifyError(tc,@()analyzeSampledPanEnvelope(t,[0;NaN;0],a,a,h,e), ...
        'MATLAB:validators:mustBeFinite');
end

function testPhaseGuards(tc)
    verifyError(tc,@()phaseSeparatedOverheadMetrics(struct(),struct(), ...
        struct(),struct(),struct()),'metrics:MissingPhaseField');
    los=struct('time_s',[0;1;2],'crossingTime_s',1);
    sim=struct('time_s',[0;1;2],'geometryValid',true(3,1));
    spec=struct('acquisitionEnd_s',1,'overheadHalfWidth_s',0.5,'penaltyThreshold_dB',3);
    verifyError(tc,@()phaseSeparatedOverheadMetrics(los,sim,struct(), ...
        struct(),spec),'metrics:InvalidPhases');
end
