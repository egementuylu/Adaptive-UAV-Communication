function tests=test_week06_model_comparison, tests=functiontests(localfunctions); end
function setupOnce(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath')))); tc.TestData.root=root;
    tc.TestData.oldPath=path; addpath(fullfile(root,'experiments'),fullfile(root,'scripts'));
    d=week06StudyDesign(); d.seeds=[1 2]; d.designId='review-test';
    d.referenceDistance_m=20; d.frequencies_Hz=[915e6 5600e6];
    d.partitionCounts=[8 2 10 2]; tc.TestData.design=d;
end
function teardownOnce(tc), path(tc.TestData.oldPath); end
function testChangedDesignAndDeterminism(tc)
    d=tc.TestData.design; [s,r]=week06ModelComparison(d); [a,b]=week06ModelComparison(d);
    verifyEqual(tc,s,a); verifyEqual(tc,r,b); verifyEqual(tc,height(s),28*22);
    clean=r(r.caseId=="clean",:);
    verifyEqual(tc,clean.fixedUnconstrainedExponent,repmat(3,height(clean),1),'AbsTol',1e-11);
    verifyEqual(tc,clean.floatingUnconstrainedExponent,repmat(3,height(clean),1),'AbsTol',1e-11);
    verifyEqual(tc,clean.floatingUnconstrainedOffset_dB,zeros(height(clean),1),'AbsTol',1e-10);
end
function testRejectedEstimatesRemainDiagnosticOnly(tc)
    d=tc.TestData.design; d.seeds=1; d.cases={'clean'}; d.generatingExponent=-3;
    [s,r]=week06ModelComparison(d);
    verifyTrue(tc,all(r.fixedStatus~="FIT_OK" & r.floatingStatus~="FIT_OK"));
    verifyTrue(tc,all(isnan(r.fixedExponent) & isnan(r.floatingExponent)));
    verifyEqual(tc,r.fixedUnconstrainedExponent,[-3;-3],'AbsTol',1e-10);
    verifyEqual(tc,r.floatingUnconstrainedExponent,[-3;-3],'AbsTol',1e-10);
    verifyTrue(tc,all(isnan(s.fittedPrediction_dB) & isnan(s.floatingPrediction_dB)));
    verifyTrue(tc,all(isfinite(s.fixedDiagnosticPrediction_dB) & isfinite(s.floatingDiagnosticPrediction_dB)));
end
function testExclusiveOutputRefusesExistingDirectory(tc)
    out=tempname; week06ExclusiveDirectory(out); cleanup=onCleanup(@()rmdir(out)); %#ok<NASGU>
    verifyError(tc,@()week06ExclusiveDirectory(out),'week06:ExclusiveOutput');
end
function testStartupAndPropagationShadowingRejected(tc)
    for name={'startupProject','comparePropagationCandidates'}
        out=tempname; mkdir(out); old=path;
        cleanup=onCleanup(@()removeShadow(out,old)); %#ok<NASGU>
        fid=fopen(fullfile(out,[name{1} '.m']),'w');
        fprintf(fid,'function x=%s(varargin)\nx=[];\nend\n',name{1}); fclose(fid);
        addpath(out); verifyTrue(tc,throws(@()week06SourceGuard(tc.TestData.root)));
        clear cleanup
    end
end
function removeShadow(out,old)
    path(old); files=dir(fullfile(out,'*.m'));
    for i=1:numel(files), delete(fullfile(out,files(i).name)); end
    rmdir(out);
end
function testCanonicalLabelsAndStrictUnscoredContract(tc)
    [s,a]=fixture(); s.blockId(4)="cal ";
    verifyError(tc,@()fitSyntheticFloatingIntercept(s,a,10),'holdout:CanonicalLabels');
    [s,a]=fixture(); s.blockId(4)="Cal";
    verifyError(tc,@()fitSyntheticFloatingIntercept(s,a,10),'holdout:CanonicalLabels');
    [s,a]=fixture(); s.role(5)="EXCLUDED"; s.observed_dB(5)=NaN;
    verifyTrue(tc,throws(@()fitSyntheticFloatingIntercept(s,a,10)));
end
function testFloatingLimitsAndSensitivityOracle(tc)
    [s,a]=fixture(); r=fitSyntheticFloatingIntercept(s,a,10);
    verifyEqual(tc,r.slopeSensitivity_per_dB,1/sqrt(200),'AbsTol',1e-12);
    verifyEqual(tc,r.predictionSensitivity(4),sqrt(1/3+400/200),'AbsTol',1e-12);
    s.observed_dB=-s.observed_dB;
    verifyError(tc,@()fitSyntheticFloatingIntercept(s,a,10),'floating:Exponent');
    [s,a]=fixture(); s.distance_m(1)=1; a.distance_m=s.distance_m;
    verifyError(tc,@()fitSyntheticFloatingIntercept(s,a,10),'floating:Scenario');
    [s,a]=fixture(); a.linkId='video5735';
    verifyError(tc,@()fitSyntheticFloatingIntercept(s,a,10),'floating:Scenario');
    [s,a]=fixture(); s.distance_m(1:3)=10*(1+(0:2)*eps); a.distance_m=s.distance_m;
    verifyError(tc,@()fitSyntheticFloatingIntercept(s,a,10),'floating:Identifiability');
end
function [s,a]=fixture()
    distance=10*10.^[1 2 3 4 5]; f=900e6;
    s=struct('datasetId','review-oracle','linkId','telemetry900','provenance','ASSUMED', ...
        'responseUnit','dB','predictionRef','oracle','partitionRef','cal-hold', ...
        'sampleId',["a" "b" "c" "d" "e"],'blockId',["cal" "cal" "cal" "hold" "hold"], ...
        'role',["CALIBRATION" "CALIBRATION" "CALIBRATION" "HOLDOUT" "HOLDOUT"], ...
        'distance_m',distance,'observed_dB',freeSpacePathLoss(10,f)+30*log10(distance/10));
    a=struct('linkId','telemetry900','frequency_Hz',f,'frequency_provenance','ASSUMED', ...
        'distance_m',distance,'txHeight_m',2,'rxHeight_m',2,'environment','ideal-unobstructed', ...
        'los',true,'provenance','ASSUMED');
end
function tf=throws(fn), try, fn(); tf=false; catch, tf=true; end, end
