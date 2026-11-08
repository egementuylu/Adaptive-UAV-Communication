function tests=test_week06_robustness
    tests=functiontests(localfunctions);
end
function setupOnce(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    tc.TestData.oldPath=path; addpath(fullfile(root,'experiments'));
    d=jsondecode(fileread(fullfile(root,'config','week06_robustness_design.json')));
    d.seeds=[1 2]; tc.TestData.design=d;
end
function teardownOnce(tc), path(tc.TestData.oldPath); end
function testReproducibleWithoutGlobalRandomSideEffects(tc)
    before=rng; [a,b]=week06RobustnessStudy(tc.TestData.design); after=rng;
    [c,d]=week06RobustnessStudy(tc.TestData.design);
    verifyEqual(tc,before,after); verifyEqual(tc,a,c); verifyEqual(tc,b,d);
    verifyEqual(tc,height(b),28); verifyEqual(tc,height(a),28*48);
end
function testCleanAndHoldoutShiftOracle(tc)
    [~,r]=week06RobustnessStudy(tc.TestData.design);
    clean=r(r.caseId=="clean",:);
    verifyEqual(tc,clean.exponent,repmat(3,4,1),'AbsTol',1e-12);
    verifyLessThan(tc,max(clean.holdoutRMSE_dB),1e-12);
    iid=r(r.caseId=="iid-noise",:); shifted=r(r.caseId=="holdout-shift",:);
    verifyEqual(tc,iid.exponent,shifted.exponent);
    verifyEqual(tc,shifted.holdoutBias_dB,iid.holdoutBias_dB-6,'AbsTol',1e-12);
end
function testGeometrySensitivityAndFailureRetention(tc)
    [s,r]=week06RobustnessStudy(tc.TestData.design);
    narrow=r(r.caseId=="narrow-calibration",:); wide=r(r.caseId=="iid-noise",:);
    verifyGreaterThan(tc,min(narrow.slopeSensitivity_per_dB),100*max(wide.slopeSensitivity_per_dB));
    for i=1:height(r)
        rows=s(s.datasetId==r.datasetId(i),:); cal=rows.role=="CALIBRATION";
        x=10*log10(rows.distance_m(cal)/10); y=rows.observed_dB(cal);
        f=900e6; if r.linkId(i)=="video5735", f=5735e6; end
        n=sum(x.*(y-freeSpacePathLoss(10,f)))/sum(x.^2);
        if n<=0
            verifyEqual(tc,r.status(i),"REJECTED_NONPOSITIVE_EXPONENT");
            verifyTrue(tc,isnan(r.exponent(i)));
        else
            verifyEqual(tc,r.exponent(i),n,'RelTol',1e-10);
        end
    end
end
