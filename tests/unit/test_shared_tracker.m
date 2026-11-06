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

function p=trackerFixture()
    p=struct('mode','SLEW','initialPan_deg',0,'initialTilt_deg',0, ...
        'panRate_deg_s',30,'tiltRate_deg_s',20, ...
        'tiltMin_deg',-20,'tiltMax_deg',60,'commandLatency_s',0);
end

function p=patternFixture()
    p=struct('peakGain_dBi',10,'beamwidthAz_deg',30, ...
        'beamwidthEl_deg',30,'maxAtten_dB',30, ...
        'azOffset_deg',0,'elOffset_deg',0);
end
