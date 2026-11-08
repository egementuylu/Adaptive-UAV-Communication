function tests=test_synthetic_fit
    tests=functiontests(localfunctions);
end
function testKnownExponentAndMetrics(tc)
    [s,a]=fixture(); r=fitSyntheticCloseIn(s,a,10);
    verifyEqual(tc,r.exponent,3,'AbsTol',1e-12);
    verifyLessThan(tc,r.fittedMetrics.holdout.rmse_dB,1e-12);
    verifyGreaterThan(tc,r.fsplMetrics.holdout.rmse_dB,1);
    verifyFalse(tc,r.fittingAuthorized);
    verifyEqual(tc,r.parameterProvenance,'FITTED');
end
function testHoldoutCannotTuneFit(tc)
    [s,a]=fixture(); r=fitSyntheticCloseIn(s,a,10);
    s.observed_dB(3:4)=s.observed_dB(3:4)+50;
    q=fitSyntheticCloseIn(s,a,10);
    verifyEqual(tc,q.exponent,r.exponent);
    verifyEqual(tc,q.predicted_dB,r.predicted_dB);
    verifyNotEqual(tc,q.fittedMetrics.holdout,r.fittedMetrics.holdout);
end
function testGuardExcludedIgnored(tc)
    [s,a]=fixture(); r=fitSyntheticCloseIn(s,a,10);
    s.sampleId=[s.sampleId "e" "f"]; s.blockId=[s.blockId "g" "e"];
    s.role=[s.role "GUARD" "EXCLUDED"];
    s.distance_m=[s.distance_m 200 300]; a.distance_m=s.distance_m;
    s.observed_dB=[s.observed_dB 1e6 -1e6];
    q=fitSyntheticCloseIn(s,a,10); verifyEqual(tc,q.exponent,r.exponent);
end
function testLeakageAndMeasuredRejected(tc)
    [s,a]=fixture(); s.blockId(3)="c";
    verifyError(tc,@()fitSyntheticCloseIn(s,a,10),'holdout:BlockLeakage');
    [s,a]=fixture(); s.provenance='MEASURED';
    verifyError(tc,@()fitSyntheticCloseIn(s,a,10),'holdout:SyntheticOnly');
end
function testDegenerateAndInvalidRejected(tc)
    [s,a]=fixture(); s.distance_m(2)=s.distance_m(1); a.distance_m=s.distance_m;
    verifyError(tc,@()fitSyntheticCloseIn(s,a,10),'fit:Identifiability');
    [s,a]=fixture(); verifyError(tc,@()fitSyntheticCloseIn(s,a,300),'fit:Distance');
    a.linkId='video5735'; verifyError(tc,@()fitSyntheticCloseIn(s,a,10),'fit:Scenario');
end
function testBadNumericInputs(tc)
    [s,a]=fixture(); s.distance_m(1)=0; a.distance_m=s.distance_m;
    verifyTrue(tc,rejected(@()fitSyntheticCloseIn(s,a,10)));
    [s,a]=fixture(); a.frequency_Hz=0;
    verifyTrue(tc,rejected(@()fitSyntheticCloseIn(s,a,10)));
    [s,a]=fixture(); s.observed_dB(1)=NaN;
    verifyTrue(tc,rejected(@()fitSyntheticCloseIn(s,a,10)));
    [s,a]=fixture(); s.sampleId(3)=s.sampleId(1);
    verifyError(tc,@()fitSyntheticCloseIn(s,a,10),'holdout:DuplicateSample');
    [s,a]=fixture(); s.observed_dB(:)=0;
    verifyError(tc,@()fitSyntheticCloseIn(s,a,10),'fit:Exponent');
end
function tf=rejected(fn)
    try, fn(); tf=false; catch, tf=true; end
end
function testIndependentSlopeOracle(tc)
    [s,a]=fixture(); b=freeSpacePathLoss(10,a.frequency_Hz);
    % x = [10,20], y = [25,65] => n = (250+1300)/500 = 3.1.
    s.observed_dB(1:2)=b+[25 65];
    r=fitSyntheticCloseIn(s,a,10); verifyEqual(tc,r.exponent,3.1,'AbsTol',1e-12);
end
function [s,a]=fixture()
    d=[100 1000 2000 4000]; f=900e6;
    s=struct('datasetId','assumed-close-in-v1','linkId','telemetry900', ...
        'provenance','ASSUMED','responseUnit','dB','predictionRef','experiment-v1', ...
        'partitionRef','frozen-two-block-v1','sampleId',["a" "b" "c" "d"], ...
        'blockId',["c" "c" "h" "h"],'role',["CALIBRATION" "CALIBRATION" "HOLDOUT" "HOLDOUT"], ...
        'distance_m',d,'observed_dB',freeSpacePathLoss(10,f)+30*log10(d/10));
    a=struct('linkId','telemetry900','frequency_Hz',f,'frequency_provenance','ASSUMED', ...
        'distance_m',d,'txHeight_m',2,'rxHeight_m',2,'environment','ideal-unobstructed', ...
        'los',true,'provenance','ASSUMED');
end
