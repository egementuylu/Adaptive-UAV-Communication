function tests=test_synthetic_holdout
    tests=functiontests(localfunctions);
end
function testHandComputedPartitions(tc)
    s=fixture(); before=s; r=evaluateSyntheticHoldout(s);
    verifyEqual(tc,r.calibration.count,2);
    verifyEqual(tc,r.calibration.rmse_dB,sqrt(12.5),'AbsTol',1e-12);
    verifyEqual(tc,r.calibration.mae_dB,3.5);
    verifyEqual(tc,r.calibration.bias_dB,0.5);
    verifyEqual(tc,r.holdout.rmse_dB,sqrt(10),'AbsTol',1e-12);
    verifyEqual(tc,r.holdout.mae_dB,3);
    verifyEqual(tc,r.holdout.bias_dB,-1);
    verifyEqual(tc,s,before); % caller data stays unchanged
    verifyEqual(tc,r.status,'SYNTHETIC_UNCALIBRATED');
    verifyFalse(tc,r.fittingAuthorized);
    verifyEqual(tc,r.independence,'NOT_ESTABLISHED');
end
function testHoldoutPerturbationDoesNotChangeCalibration(tc)
    s=fixture(); a=evaluateSyntheticHoldout(s);
    s.observed_dB(3:4)=s.observed_dB(3:4)+100;
    b=evaluateSyntheticHoldout(s);
    verifyEqual(tc,a.calibration,b.calibration);
    verifyNotEqual(tc,a.holdout,b.holdout);
end
function testIgnoredRowsDoNotAffectScores(tc)
    s=fixture(); s.sampleId(end+1:end+2)=["s5","s6"];
    s.blockId(end+1:end+2)=["guard","excluded"];
    s.role(end+1:end+2)=["GUARD","EXCLUDED"];
    s.observed_dB(end+1:end+2)=[1e6,-1e6];
    s.predicted_dB(end+1:end+2)=[0,0];
    r=evaluateSyntheticHoldout(s); base=evaluateSyntheticHoldout(fixture());
    verifyEqual(tc,r.holdout,base.holdout);
    verifyEqual(tc,r.calibration,base.calibration);
    verifyEqual(tc,[r.guardCount r.excludedCount],[1 1]);
end
function testDuplicateAndSharedBlocksRejected(tc)
    s=fixture(); s.sampleId(3)=s.sampleId(1);
    verifyError(tc,@()evaluateSyntheticHoldout(s),'holdout:DuplicateSample');
    s=fixture(); s.blockId(3)=s.blockId(1);
    verifyError(tc,@()evaluateSyntheticHoldout(s),'holdout:BlockLeakage');
end
function testNoMissingHoldoutOrRandomRole(tc)
    s=fixture(); s.role(:)="CALIBRATION";
    verifyError(tc,@()evaluateSyntheticHoldout(s),'holdout:EmptyPartition');
    s=fixture(); s.role(1)="TRAIN";
    verifyError(tc,@()evaluateSyntheticHoldout(s),'holdout:Role');
end
function testMeasuredRawAndMixedLinkInputsRejected(tc)
    s=fixture(); s.provenance='MEASURED';
    verifyError(tc,@()evaluateSyntheticHoldout(s),'holdout:SyntheticOnly');
    s=fixture(); s.responseUnit='raw RSSI';
    verifyError(tc,@()evaluateSyntheticHoldout(s),'holdout:SyntheticOnly');
    s=fixture(); s.linkId='B0+B1';
    verifyError(tc,@()evaluateSyntheticHoldout(s),'holdout:Link');
end
function testMalformedAndNonfiniteRejected(tc)
    s=fixture(); s.predicted_dB(end)=[];
    verifyError(tc,@()evaluateSyntheticHoldout(s),'holdout:Length');
    s=fixture(); s.blockId(1)=missing;
    verifyError(tc,@()evaluateSyntheticHoldout(s),'holdout:Labels');
    s=fixture(); s.predictionRef=' ';
    verifyError(tc,@()evaluateSyntheticHoldout(s),'holdout:Reference');
    s=rmfield(fixture(),'partitionRef');
    verifyError(tc,@()evaluateSyntheticHoldout(s),'holdout:MissingInput');
    for x=[NaN Inf]
        s=fixture(); s.observed_dB(1)=x;
        verifyTrue(tc,throws(@()evaluateSyntheticHoldout(s)));
    end
end
function testZeroAndLargeResiduals(tc)
    s=fixture(); s.predicted_dB=s.observed_dB;
    r=evaluateSyntheticHoldout(s); verifyEqual(tc,r.holdout.rmse_dB,0);
    s.observed_dB(:)=0; s.predicted_dB(:)=1e200;
    r=evaluateSyntheticHoldout(s); verifyEqual(tc,r.holdout.rmse_dB,1e200,'RelTol',1e-14);
    s.observed_dB(1)=-realmax; s.predicted_dB(1)=realmax;
    verifyError(tc,@()evaluateSyntheticHoldout(s),'holdout:NumericRange');
end
function testWeek05PredictionIntegration(tc)
    s=fixture(); s.linkId='video5735';
    scenario=struct('linkId',s.linkId,'frequency_Hz',5735e6, ...
        'frequency_provenance','ASSUMED','distance_m',[100 200 400 800], ...
        'txHeight_m',50,'rxHeight_m',2,'environment','ideal-unobstructed', ...
        'los',true,'provenance','ASSUMED');
    p=comparePropagationCandidates(scenario,struct('model','fspl'));
    s.observed_dB=p.pathLoss_dB; s.predicted_dB=p.pathLoss_dB;
    r=evaluateSyntheticHoldout(s);
    verifyEqual(tc,r.holdout.rmse_dB,0);
    verifyEqual(tc,r.linkId,'video5735');
end
function s=fixture()
% ASSUMED arithmetic oracle: residuals +4,-3 / +2,-4 dB.
    s=struct('datasetId','synthetic-hand-oracle-v1','linkId','telemetry900', ...
        'provenance','ASSUMED','responseUnit','dB', ...
        'predictionRef','fixed-oracle-v1','partitionRef','predeclared-two-block-v1', ...
        'sampleId',["s1","s2","s3","s4"], ...
        'blockId',["c1","c1","h1","h1"], ...
        'role',["CALIBRATION","CALIBRATION","HOLDOUT","HOLDOUT"], ...
        'observed_dB',[70 80 90 100],'predicted_dB',[74 77 92 96]);
end
function tf=throws(fn)
    try,fn();tf=false;catch,tf=true;end
end
