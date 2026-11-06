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
    % Commands are eligible only at the START of each interval.
    % k=2 no command; k=3 uses t=0; k=4 uses t=1.
    verifyEqual(tc,r.pan_deg,[0;0;30;60],'AbsTol',1e-12);
    verifyTrue(tc,isnan(r.commandAge_s(1)));
    verifyTrue(tc,isnan(r.commandAge_s(2)));
    verifyEqual(tc,r.commandAge_s(3:4),[2;2],'AbsTol',1e-12);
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
        'tiltMin_deg',-20,'tiltMax_deg',60,'commandLatency_s',0);
end
