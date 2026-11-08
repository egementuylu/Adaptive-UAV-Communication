function tests=test_week06_experiment
    tests=functiontests(localfunctions);
end
function setupOnce(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    tc.TestData.oldPath=path; addpath(fullfile(root,'experiments'));
end
function teardownOnce(tc)
    path(tc.TestData.oldPath);
end
function testDeterministicAndComplete(tc)
    [a,b]=week06SyntheticExperiment(); [c,d]=week06SyntheticExperiment();
    verifyEqual(tc,a,c); verifyEqual(tc,b,d);
    verifyEqual(tc,height(a),120); verifyEqual(tc,height(b),24);
    verifyEqual(tc,numel(unique(a.datasetId)),6);
end
function testFrozenBlocksAndIndependentMetricOracle(tc)
    [s,m]=week06SyntheticExperiment();
    for id=unique(s.datasetId)'
        rows=s(s.datasetId==id,:);
        verifyEqual(tc,rows.role(rows.time_s<=5),repmat("CALIBRATION",6,1));
        verifyEqual(tc,rows.role(rows.time_s>=8 & rows.time_s<=17),repmat("HOLDOUT",10,1));
        h=rows(rows.role=="HOLDOUT",:); e=h.fittedPrediction_dB-h.observed_dB;
        r=m(m.datasetId==id & m.model=="fitted" & m.partition=="holdout",:);
        verifyEqual(tc,r.rmse_dB,sqrt(sum(e.^2)/numel(e)),'AbsTol',1e-12);
        verifyEqual(tc,r.mae_dB,sum(abs(e))/numel(e),'AbsTol',1e-12);
    end
end
function testDeclaredShiftAndBaseline(tc)
    [~,m]=week06SyntheticExperiment();
    shift=m(contains(m.datasetId,'holdout-shift') & m.model=="fitted" & m.partition=="holdout",:);
    verifyEqual(tc,shift.fittedExponent,[3;3],'AbsTol',1e-12);
    verifyEqual(tc,shift.rmse_dB,[6;6],'AbsTol',1e-12);
    verifyEqual(tc,shift.bias_dB,[-6;-6],'AbsTol',1e-12);
    baseline=m(contains(m.datasetId,'fspl-truth') & m.model=="fspl",:);
    verifyLessThan(tc,max(baseline.rmse_dB),1e-12);
end
