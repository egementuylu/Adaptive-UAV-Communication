function tests=test_week07_orientation
    tests=functiontests(localfunctions);
end
function testDesignAndOracles(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(fullfile(root,'experiments'));
    t=week07StaticOrientation();
    verifyEqual(tc,height(t),94);
    z=t.pan_deg==0 & t.tilt_deg==0 & t.losAz_deg==0;
    verifyEqual(tc,t.gain_dBi(z),[10;11.25],'AbsTol',1e-9);
    h=t.link=="telemetry" & t.tilt_deg==0 & abs(t.losAz_deg-t.pan_deg)==15;
    verifyEqual(tc,t.attenuation_dB(h),3*ones(sum(h),1),'AbsTol',1e-9);
    v=t.link=="telemetry" & abs(t.tilt_deg)==90;
    verifyEqual(tc,t.attenuation_dB(v),[0;0],'AbsTol',1e-9);
    verifyEqual(tc,t.poseID(1:2:end),t.poseID(2:2:end));
    verifyEqual(tc,t.pan_deg(1:2:end),t.pan_deg(2:2:end));
end
function testExistingDestination(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(fullfile(root,'scripts'));
    verifyError(tc,@()export_week07_orientation(tempdir),'week07:ExistingOutput');
    verifyError(tc,@()export_week07_orientation(root),'week07:InsideCheckout');
end
