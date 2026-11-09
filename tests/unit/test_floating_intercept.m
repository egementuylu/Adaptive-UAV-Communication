function tests=test_floating_intercept, tests=functiontests(localfunctions); end
function testOffsetAndSlopeOracle(tc)
    [s,a]=fixture(); r=fitSyntheticFloatingIntercept(s,a,10);
    verifyEqual(tc,r.exponent,3,'AbsTol',1e-12);
    verifyEqual(tc,r.interceptOffsetFromFSPL_dB,6,'AbsTol',1e-12);
    verifyLessThan(tc,r.metrics.holdout.rmse_dB,1e-12);
    verifyFalse(tc,r.fittingAuthorized);
end
function testHoldoutCannotTuneFit(tc)
    [s,a]=fixture(); r=fitSyntheticFloatingIntercept(s,a,10);
    s.observed_dB(4:5)=s.observed_dB(4:5)+30;
    q=fitSyntheticFloatingIntercept(s,a,10);
    verifyEqual(tc,q.exponent,r.exponent); verifyEqual(tc,q.intercept_dB,r.intercept_dB);
    verifyEqual(tc,q.predictionSensitivity,r.predictionSensitivity);
end
function testUnscoredOutliersAndOrientation(tc)
    [s,a]=fixture(); r=fitSyntheticFloatingIntercept(s,a,10);
    s.sampleId(end+1)="guard"; s.blockId(end+1)="g"; s.role(end+1)="GUARD";
    s.distance_m(end+1)=300; s.observed_dB(end+1)=1e9; a.distance_m=s.distance_m;
    q=fitSyntheticFloatingIntercept(s,a,10); verifyEqual(tc,q.exponent,r.exponent);
    s.observed_dB=s.observed_dB'; q=fitSyntheticFloatingIntercept(s,a,10);
    verifyEqual(tc,q.exponent,r.exponent);
end
function testRankAndLeakageRejected(tc)
    [s,a]=fixture(); s.distance_m(1:3)=100; a.distance_m=s.distance_m;
    verifyError(tc,@()fitSyntheticFloatingIntercept(s,a,10),'floating:Identifiability');
    [s,a]=fixture(); s.blockId(4)="cal";
    verifyError(tc,@()fitSyntheticFloatingIntercept(s,a,10),'holdout:BlockLeakage');
    [s,a]=fixture(); s.provenance='MEASURED';
    verifyError(tc,@()fitSyntheticFloatingIntercept(s,a,10),'holdout:SyntheticOnly');
end
function [s,a]=fixture()
    distance=[100 200 400 800 1600]; f=900e6;
    s=struct('datasetId','floating-hand-oracle','linkId','telemetry900', ...
        'provenance','ASSUMED','responseUnit','dB','predictionRef','fixed-before-test', ...
        'partitionRef','two-blocks','sampleId',["a" "b" "c" "d" "e"], ...
        'blockId',["cal" "cal" "cal" "hold" "hold"], ...
        'role',["CALIBRATION" "CALIBRATION" "CALIBRATION" "HOLDOUT" "HOLDOUT"], ...
        'distance_m',distance,'observed_dB',freeSpacePathLoss(10,f)+6+30*log10(distance/10));
    a=struct('linkId','telemetry900','frequency_Hz',f,'frequency_provenance','ASSUMED', ...
        'distance_m',distance,'txHeight_m',2,'rxHeight_m',2,'environment','ideal-unobstructed', ...
        'los',true,'provenance','ASSUMED');
end
