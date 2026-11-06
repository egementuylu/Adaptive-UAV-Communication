function tests=test_shared_tracker
%TEST_SHARED_TRACKER Synthetic actuator and pattern checks (ASSUMED).
    tests=functiontests(localfunctions);
end

function testWrap359To1(tc)
    s=struct('pan_deg',359,'tilt_deg',0);
    next=advanceCommonTracker(s,struct('pan_deg',1,'tilt_deg',0),trackerFixture(),0.5);
    verifyEqual(tc,next.pan_deg,1,'AbsTol',1e-10);
end

function testSlewAndLimits(tc)
    s=struct('pan_deg',0,'tilt_deg',0);
    p=trackerFixture();
    next=advanceCommonTracker(s,struct('pan_deg',90,'tilt_deg',90),p,0.5);
    verifyEqual(tc,next.pan_deg,15,'AbsTol',1e-10);
    verifyEqual(tc,next.tilt_deg,10,'AbsTol',1e-10);
    next=advanceCommonTracker(next,struct('pan_deg',90,'tilt_deg',90),p,10);
    verifyEqual(tc,next.pan_deg,90,'AbsTol',1e-10);
    verifyEqual(tc,next.tilt_deg,60,'AbsTol',1e-10);
end

function testZeroRateRejected(tc)
    p=trackerFixture();p.panRate_deg_s=0;
    s=struct('pan_deg',0,'tilt_deg',0);
    verifyError(tc,@()advanceCommonTracker(s,s,p,1),'tracker:InvalidRate');
end

function testPatternBoresightAndHalfWidth(tc)
    p=patternFixture();
    [g,a,ae,ee]=assumedDirectionalGain(0,0,0,0,p);
    verifyEqual(tc,[g,a,ae,ee],[10,0,0,0],'AbsTol',1e-12);
    [g,a]=assumedDirectionalGain(0,0,15,0,p);
    verifyEqual(tc,[g,a],[7,3],'AbsTol',1e-12);
end

function testPatternOffsetWrap(tc)
    p=patternFixture();p.azOffset_deg=3;
    [~,~,err]=assumedDirectionalGain(359,0,1,0,p);
    verifyEqual(tc,err,-1,'AbsTol',1e-12);
    [~,loss]=assumedDirectionalGain(359,0,2,0,p);
    verifyEqual(tc,loss,0,'AbsTol',1e-12);
end

function testPatternCapsAndInvalid(tc)
    p=patternFixture();
    [~,loss]=assumedDirectionalGain(0,0,180,0,p);
    verifyEqual(tc,loss,30,'AbsTol',1e-12);
    p.beamwidthAz_deg=0;
    verifyError(tc,@()assumedDirectionalGain(0,0,0,0,p),'antenna:InvalidPattern');
end


function testHighElevationThreeDimensionalPointing(tc)
    % F-01 regression: el=60°, delta az=20° is only ~9.96° in 3D.
    p=patternFixture();
    p.beamwidthAz_deg=20;
    p.beamwidthEl_deg=20;
    [~,loss,~,~,sep]=assumedDirectionalGain(0,60,20,60,p);
    verifyEqual(tc,sep,acosd(0.75+0.25*cosd(20)),'AbsTol',1e-8);
    verifyLessThan(tc,loss,3.2);
    verifyGreaterThan(tc,loss,2.8);
    [~,nearZenith]=assumedDirectionalGain(0,85,20,85,p);
    verifyLessThan(tc,nearZenith,0.2);
end

function testZenithGainIndependenceOfPan(tc)
    % F-03: azimuth is undefined at exact zenith but range/link are valid.
    p=patternFixture();
    [g1,loss1]=assumedDirectionalGain(0,90,NaN,90,p);
    [g2,loss2]=assumedDirectionalGain(180,90,NaN,90,p);
    verifyEqual(tc,g1,g2,'AbsTol',1e-10);
    verifyLessThan(tc,max(abs([loss1,loss2])),1e-10);
end

function testRigidbodyMountOffsetAtHighTilt(tc)
    % F-06: a local 5-degree yaw offset on a tilting mount is not
    % equivalent to global azimuth+5 degrees at high elevation.
    p=patternFixture();
    p.azOffset_deg=5;
    [~,lossAtBore]=assumedDirectionalGain(0,80, ...
        atan2d(sind(5),cosd(5)*cosd(80)), ...
        asind(cosd(5)*sind(80)),p);
    verifyLessThan(tc,lossAtBore,1e-8);
end

function testPan180TieAndLowerTiltBound(tc)
    p=trackerFixture();
    s=struct('pan_deg',0,'tilt_deg',0);
    next=advanceCommonTracker(s,struct('pan_deg',180,'tilt_deg',-90),p,1);
    verifyEqual(tc,next.pan_deg,330,'AbsTol',1e-12);
    verifyEqual(tc,next.tilt_deg,-20,'AbsTol',1e-12);
end

function testIdealRateLimit(tc)
    p=trackerFixture();
    p.panRate_deg_s=Inf;
    p.tiltRate_deg_s=Inf;
    s=struct('pan_deg',0,'tilt_deg',0);
    next=advanceCommonTracker(s,struct('pan_deg',90,'tilt_deg',30),p,0);
    verifyEqual(tc,next.pan_deg,90,'AbsTol',1e-12);
    verifyEqual(tc,next.tilt_deg,30,'AbsTol',1e-12);
end

function p=trackerFixture()
    p=struct('mode','SLEW','initialPan_deg',0,'initialTilt_deg',0, ...
        'panRate_deg_s',30,'tiltRate_deg_s',20, ...
        'tiltMin_deg',-20,'tiltMax_deg',60,'commandLatency_s',0,'keyholeElevation_deg',85);
end

function p=patternFixture()
    p=struct('peakGain_dBi',10,'beamwidthAz_deg',30, ...
        'beamwidthEl_deg',30,'maxAtten_dB',30, ...
        'azOffset_deg',0,'elOffset_deg',0);
end
