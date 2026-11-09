function tests=test_shared_tracker_links
%TEST_SHARED_TRACKER_LINKS Deterministic synthetic dual-link tests.
    tests=functiontests(localfunctions);
end

function testLatencyAndHold(tc)
    tracker=trackerFixture();
    tracker.commandLatency_s=1;
    [tele,video]=linkFixtures();
    r=simulateCommonTrackerLinks((0:3)',90*ones(4,1),zeros(4,1), ...
        1000*ones(4,1),tracker,tele,video);
    % Source t=0 arrives at t=1; finite rate starts moving only after
    % its arrival. At t=2 old t=0 source has moved the mount 30 degrees.
    verifyEqual(tc,r.pan_deg,[0;0;30;60],'AbsTol',1e-12);
    verifyTrue(tc,isnan(r.commandAge_s(1)));
    verifyEqual(tc,r.commandAge_s(2),1,'AbsTol',1e-12);
    verifyEqual(tc,r.commandAge_s(3:4),[1;1],'AbsTol',1e-12);
end

function testSharedPoseDistinctBoresights(tc)
    tracker=trackerFixture();tracker.mode='IDEAL';
    [tele,video]=linkFixtures();
    video.pattern.azOffset_deg=15;
    r=simulateCommonTrackerLinks([0;1],[20;20],[0;0],[1000;1000], ...
        tracker,tele,video);
    verifyEqual(tc,r.pan_deg,[20;20],'AbsTol',1e-12);
    verifyEqual(tc,r.telemetry.attenuation_dB,zeros(2,1),'AbsTol',1e-12);
    verifyGreaterThan(tc,r.video.attenuation_dB(1),0);
    verifyFalse(tc,r.telemetry.marginAvailable);
    verifyFalse(tc,r.video.marginAvailable);
    verifyTrue(tc,all(isnan(r.telemetry.margin_dB)));
    verifyEqual(tc,r.video.pathLoss_dB(1)-r.telemetry.pathLoss_dB(1), ...
        20*log10(5.735/0.9),'AbsTol',1e-10);
end

function testFiniteSlewVsIdeal(tc)
    tracker=trackerFixture();
    [tele,video]=linkFixtures();
    t=(0:4)';az=90*ones(5,1);el=zeros(5,1);d=1000*ones(5,1);
    slew=simulateCommonTrackerLinks(t,az,el,d,tracker,tele,video);
    tracker.mode='IDEAL';
    ideal=simulateCommonTrackerLinks(t,az,el,d,tracker,tele,video);
    verifyEqual(tc,slew.pan_deg,[0;30;60;90;90],'AbsTol',1e-12);
    verifyGreaterThanOrEqual(tc,ideal.telemetry.gain_dBi(1), ...
        slew.telemetry.gain_dBi(1));
    verifyEqual(tc,slew.telemetry.gain_dBi(4), ...
        ideal.telemetry.gain_dBi(4),'AbsTol',1e-10);
end

function testInvalidGeometryNeverProducesRF(tc)
    tracker=trackerFixture();tracker.mode='IDEAL';
    [tele,video]=linkFixtures();
    r=simulateCommonTrackerLinks([0;1;2],[0;NaN;0], ...
        [0;NaN;0],[1000;1000;0],tracker,tele,video);
    verifyEqual(tc,r.geometryValid,[true;false;false]);
    verifyTrue(tc,isnan(r.telemetry.rxPower_dBm(2)));
    verifyTrue(tc,isnan(r.telemetry.rxPower_dBm(3)));
    verifyTrue(tc,isnan(r.video.pathLoss_dB(2)));
end

function testMissingLossRejected(tc)
    tracker=trackerFixture();
    [tele,video]=linkFixtures();
    tele.rf=rmfield(tele.rf,'otherLoss_dB');
    verifyError(tc,@()simulateCommonTrackerLinks([0;1],[0;10], ...
        [0;0],[1000;1000],tracker,tele,video),'tracker:MissingLinkField');
end


function testExactZenithAndKeyholeHold(tc)
    tracker=trackerFixture(); tracker.mode='IDEAL';
    tracker.tiltMax_deg=90; % Full-zenith analytical case only.
    [tele,video]=linkFixtures();
    az=[0;NaN;180]; el=[80;90;89.99]; d=1000*ones(3,1);
    r=simulateCommonTrackerLinks([0;1;2],az,el,d,tracker,tele,video);
    verifyTrue(tc,all(r.geometryValid));
    verifyEqual(tc,r.keyholeActive,[false;true;true]);
    verifyEqual(tc,r.pan_deg,[0;0;0],'AbsTol',1e-10);
    verifyTrue(tc,all(isfinite(r.telemetry.rxPower_dBm)));
    verifyTrue(tc,all(isfinite(r.video.rxPower_dBm)));
    verifyLessThan(tc,abs(r.telemetry.attenuation_dB(2)),1e-8);
end

function testIndependentArrivalTimesDoNotDependOnOutputStep(tc)
    % F-02: commands arrive at 0.5, 1.5, 2.5 s regardless of
    % the output/integration sampling grid.
    tracker=trackerFixture();
    tracker.panRate_deg_s=Inf;
    tracker.tiltRate_deg_s=Inf;
    tracker.commandLatency_s=0.5;
    tracker.commandTime_s=[0;1;2];
    tracker.commandAz_deg=[0;40;80];
    tracker.commandEl_deg=[0;0;0];
    [tele,video]=linkFixtures();

    ta=(0:0.1:2)';
    tb=(0:0.05:2)';
    a=simulateCommonTrackerLinks(ta,20*ta,zeros(size(ta)), ...
        1000*ones(size(ta)),tracker,tele,video);
    b=simulateCommonTrackerLinks(tb,20*tb,zeros(size(tb)), ...
        1000*ones(size(tb)),tracker,tele,video);
    ia=find(abs(ta-1.5)<1e-10,1);
    ib=find(abs(tb-1.5)<1e-10,1);
    verifyEqual(tc,a.pan_deg(ia),40,'AbsTol',1e-10);
    verifyEqual(tc,b.pan_deg(ib),40,'AbsTol',1e-10);
    verifyEqual(tc,a.commandAge_s(ia),0.5,'AbsTol',1e-9);
    verifyEqual(tc,b.commandAge_s(ib),0.5,'AbsTol',1e-9);
end

function testZeroLatencyInfiniteRateMatchesIdeal(tc)
    tracker=trackerFixture();
    tracker.panRate_deg_s=Inf;
    tracker.tiltRate_deg_s=Inf;
    tracker.commandLatency_s=0;
    [tele,video]=linkFixtures();
    t=(0:0.2:2)';
    az=10+25*t;
    el=10+5*t;
    d=1000*ones(size(t));
    s=simulateCommonTrackerLinks(t,az,el,d,tracker,tele,video);
    tracker.mode='IDEAL';
    ideal=simulateCommonTrackerLinks(t,az,el,d,tracker,tele,video);
    verifyEqual(tc,s.pan_deg,ideal.pan_deg,'AbsTol',1e-9);
    verifyEqual(tc,s.tilt_deg,ideal.tilt_deg,'AbsTol',1e-9);
    verifyEqual(tc,s.video.rxPower_dBm,ideal.video.rxPower_dBm, ...
        'AbsTol',1e-9);
end

function testReceiverThresholdOptionalMargin(tc)
    tracker=trackerFixture(); tracker.mode='IDEAL';
    [tele,video]=linkFixtures();
    tele.rf.receiverThreshold_dBm=-110;
    r=simulateCommonTrackerLinks([0;1],[0;0],[0;0], ...
        [1000;1000],tracker,tele,video);
    verifyTrue(tc,r.telemetry.marginAvailable);
    verifyTrue(tc,all(isfinite(r.telemetry.margin_dB)));
    verifyFalse(tc,r.video.marginAvailable);
    verifyTrue(tc,all(isnan(r.video.margin_dB)));
end

function testInvalidInputShapeAndTime(tc)
    tracker=trackerFixture();
    [tele,video]=linkFixtures();
    verifyError(tc,@()simulateCommonTrackerLinks([0,1],[0,0], ...
        [0,0],[1000,1000],tracker,tele,video), ...
        'tracker:InvalidSeries');
    verifyError(tc,@()simulateCommonTrackerLinks([0;0],[0;0], ...
        [0;0],[1000;1000],tracker,tele,video), ...
        'tracker:InvalidTime');
end


function testZenithWithPhysicalTiltLimit(tc)
    % R-01: a mount capped at 60deg really is 30deg away from zenith.
    tr=trackerFixture(); tr.mode='IDEAL'; tr.tiltMax_deg=60;
    [tele,video]=linkFixtures();
    r=simulateCommonTrackerLinks(0,NaN,90,1000,tr,tele,video);
    verifyTrue(tc,r.geometryValid);
    verifyEqual(tc,r.tilt_deg,60,'AbsTol',1e-12);
    verifyEqual(tc,r.telemetry.attenuation_dB,12,'AbsTol',1e-8);
    verifyTrue(tc,isfinite(r.video.rxPower_dBm));
end

function testFiniteRateBetweenArrivalGridPoints(tc)
    % R-05: source arrivals are 0.37, 1.20, 1.98 seconds,
    % which do NOT coincide with both output grids. Finite slew must
    % integrate the exact event sub-intervals consistently.
    tracker=trackerFixture();
    tracker.commandLatency_s=0.37;
    tracker.commandTime_s=[0;0.83;1.61];
    tracker.commandAz_deg=[50;120;10];
    tracker.commandEl_deg=[20;45;5];
    [tele,video]=linkFixtures();
    coarse=(0:0.5:3)';
    fine=(0:0.01:3)';
    a=simulateCommonTrackerLinks(coarse,zeros(size(coarse)), ...
        zeros(size(coarse)),1000*ones(size(coarse)),tracker,tele,video);
    b=simulateCommonTrackerLinks(fine,zeros(size(fine)), ...
        zeros(size(fine)),1000*ones(size(fine)),tracker,tele,video);
    expectedPan=[18.9;47.7;17.7];
    expectedTilt=[12.6;31.8;11.8];
    for j=1:3
        ia=find(abs(coarse-j)<1e-10,1);
        ib=find(abs(fine-j)<1e-10,1);
        verifyEqual(tc,a.pan_deg(ia),expectedPan(j),'AbsTol',1e-8);
        verifyEqual(tc,b.pan_deg(ib),expectedPan(j),'AbsTol',1e-8);
        verifyEqual(tc,a.tilt_deg(ia),expectedTilt(j),'AbsTol',1e-8);
        verifyEqual(tc,b.tilt_deg(ib),expectedTilt(j),'AbsTol',1e-8);
        verifyEqual(tc,a.pan_deg(ia),b.pan_deg(ib),'AbsTol',1e-9);
        verifyEqual(tc,a.tilt_deg(ia),b.tilt_deg(ib),'AbsTol',1e-9);
    end
end

function testKeyhole90ThresholdRejected(tc)
    % R-03: exact 90deg threshold fails to filter numerically
    % ill-conditioned but finite near-zenith bearings.
    tracker=trackerFixture(); tracker.keyholeElevation_deg=90;
    [tele,video]=linkFixtures();
    verifyError(tc,@()simulateCommonTrackerLinks([0;1],[0;86.25], ...
        [80;89.9999999999],[1000;1000],tracker,tele,video), ...
        'tracker:InvalidSpec');
end

function [tele,video]=linkFixtures()
    p=struct('peakGain_dBi',10,'beamwidthAz_deg',30, ...
        'beamwidthEl_deg',30,'maxAtten_dB',30, ...
        'azOffset_deg',0,'elOffset_deg',0);
    rf=struct('frequency_Hz',900e6,'txPower_dBm',20, ...
        'txFeedLoss_dB',0,'txGain_dBi',0, ...
        'rxFeedLoss_dB',0,'otherLoss_dB',0);
    tele=struct('pattern',p,'rf',rf);
    rf.frequency_Hz=5.735e9;
    video=struct('pattern',p,'rf',rf);
end

function p=trackerFixture()
    p=struct('mode','SLEW','initialPan_deg',0,'initialTilt_deg',0, ...
        'panRate_deg_s',30,'tiltRate_deg_s',20, ...
        'tiltMin_deg',-20,'tiltMax_deg',60,'commandLatency_s',0,'keyholeElevation_deg',85);
end

function testVideoPatternChangeLeavesTelemetryUnchanged(tc)
    s=trackerFixture(); s.mode='IDEAL'; [tele,video]=linkFixtures();
    a=simulateCommonTrackerLinks([0;1],[20;35],[10;20],[1000;1100],s,tele,video);
    video.pattern.azOffset_deg=15; video.pattern.peakGain_dBi=15;
    b=simulateCommonTrackerLinks([0;1],[20;35],[10;20],[1000;1100],s,tele,video);
    verifyEqual(tc,a.telemetry,b.telemetry);
    verifyEqual(tc,a.pan_deg,b.pan_deg); verifyEqual(tc,a.tilt_deg,b.tilt_deg);
    verifyGreaterThan(tc,max(abs(a.video.gain_dBi-b.video.gain_dBi)),1);
end
