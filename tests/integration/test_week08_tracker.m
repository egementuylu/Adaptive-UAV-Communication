function tests=test_week08_tracker
    tests=functiontests(localfunctions);
end
function testZeroWidthMatchesEntireBaseline(tc)
    [s,a,b]=fixture(); t=(0:0.1:8)';
    base=run(t,s,a,b); s.backlash=playSpec(0,0); z=run(t,s,a,b);
    extras={'motorPanUnwrapped_deg','motorTilt_deg','outputPanUnwrapped_deg'};
    verifyEqual(tc,rmfield(z,extras),base,'AbsTol',1e-9);
end
function testUnwrappedMotorAndPersistentReversal(tc)
    [s,a,b]=fixture(); s.panRate_deg_s=Inf; s.tiltRate_deg_s=Inf;
    s.commandLatency_s=0; s.commandTime_s=(0:4)';
    s.commandAz_deg=[350;355;354;351;350]; s.commandEl_deg=10*ones(5,1);
    s.backlash=playSpec(2,1); r=run((0:4)',s,a,b);
    verifyEqual(tc,r.motorPanUnwrapped_deg,[350;355;354;351;350]);
    verifyEqual(tc,r.outputPanUnwrapped_deg,[350;353;353;353;352]);
    s.commandAz_deg=[350;370;390;360;340]; r=run((0:4)',s,a,b);
    verifyEqual(tc,r.motorPanUnwrapped_deg,s.commandAz_deg);
    verifyEqual(tc,r.pan_deg,mod(r.outputPanUnwrapped_deg,360));
end
function testGridAndArrivalInvarianceFiniteAndInfiniteRates(tc)
    [s,a,b]=fixture(); s.backlash=playSpec(2,1);
    for rate=[20 Inf]
        s.panRate_deg_s=rate; s.tiltRate_deg_s=rate;
        x=run((0:0.1:8)',s,a,b); y=run((0:0.05:8)',s,a,b);
        fields={'pan_deg','tilt_deg','motorPanUnwrapped_deg','motorTilt_deg','outputPanUnwrapped_deg'};
        for i=1:numel(fields)
            verifyEqual(tc,x.(fields{i}),y.(fields{i})(1:2:end),'AbsTol',1e-9);
        end
        verifyEqual(tc,x.video.rxPower_dBm,y.video.rxPower_dBm(1:2:end),'AbsTol',1e-9);
        verifyEqual(tc,x.commandAge_s,y.commandAge_s(1:2:end),'AbsTol',1e-9);
    end
end
function testStopsKeyholeAndLinkIsolation(tc)
    [s,a,b]=fixture(); s.backlash=playSpec(2,1);
    s.commandEl_deg=[10;90;-90;90;-90;0];
    r=run((0:0.1:8)',s,a,b);
    verifyLessThanOrEqual(tc,max(r.motorTilt_deg),80);
    verifyGreaterThanOrEqual(tc,min(r.motorTilt_deg),-80);
    verifyLessThanOrEqual(tc,max(r.tilt_deg),80);
    verifyGreaterThanOrEqual(tc,min(r.tilt_deg),-80);
    s.commandEl_deg=86*ones(6,1); r=run((0:0.1:8)',s,a,b);
    verifyEqual(tc,r.motorPanUnwrapped_deg,350*ones(81,1));
    b.pattern.azOffset_deg=20; b.pattern.peakGain_dBi=17;
    q=run((0:0.1:8)',s,a,b);
    verifyEqual(tc,r.telemetry,q.telemetry); verifyEqual(tc,r.pan_deg,q.pan_deg);
    verifyNotEqual(tc,r.video.gain_dBi,q.video.gain_dBi);
end
function testInvalidPlaySpecAndTiltInitialState(tc)
    [s,a,b]=fixture(); s.backlash=playSpec(2,1);
    s.mode='IDEAL'; verifyError(tc,@()run([0;1],s,a,b),'tracker:InvalidPlay');
    s.mode='SLEW'; s.backlash=rmfield(s.backlash,'panHalfWidth_deg');
    verifyError(tc,@()run([0;1],s,a,b),'tracker:InvalidPlay');
    s.backlash=playSpec(2,1); s.backlash.initialOutputPanUnwrapped_deg=0;
    verifyError(tc,@()run([0;1],s,a,b),'tracker:InvalidPlay');
    s.backlash=playSpec(2,100); s.backlash.initialOutputTilt_deg=81;
    verifyError(tc,@()run([0;1],s,a,b),'tracker:InvalidPlay');
end
function r=run(t,s,a,b)
    % Independent LOS common to both output grids; command stream explicit.
    az=350+2*t; el=10+0*t;
    r=simulateCommonTrackerLinks(t,az,el,1000+0*t,s,a,b);
end
function p=playSpec(pan,tilt)
    p=struct('panHalfWidth_deg',pan,'tiltHalfWidth_deg',tilt, ...
        'initialOutputPanUnwrapped_deg',350,'initialOutputTilt_deg',10);
end
function [s,a,b]=fixture()
    s=struct('mode','SLEW','initialPan_deg',350,'initialTilt_deg',10, ...
        'panRate_deg_s',20,'tiltRate_deg_s',15,'tiltMin_deg',-80,'tiltMax_deg',80, ...
        'commandLatency_s',0.25,'keyholeElevation_deg',85, ...
        'commandTime_s',[0;1;2;3;4;6],'commandAz_deg',[350;370;390;360;340;380], ...
        'commandEl_deg',[10;20;30;10;-10;20]);
    p=struct('peakGain_dBi',10,'beamwidthAz_deg',30,'beamwidthEl_deg',30, ...
        'maxAtten_dB',30,'azOffset_deg',0,'elOffset_deg',0);
    rf=struct('frequency_Hz',900e6,'txPower_dBm',20,'txFeedLoss_dB',0, ...
        'txGain_dBi',0,'rxFeedLoss_dB',0,'otherLoss_dB',0);
    a=struct('pattern',p,'rf',rf); p.peakGain_dBi=12; p.beamwidthAz_deg=20;
    p.beamwidthEl_deg=20; p.azOffset_deg=5; rf.frequency_Hz=5.735e9;
    b=struct('pattern',p,'rf',rf);
end
