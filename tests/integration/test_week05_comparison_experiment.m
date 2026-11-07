function tests=test_week05_comparison_experiment
    tests=functiontests(localfunctions);
end
function testAllScenariosAndCandidateIdentities(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(fullfile(root,'experiments'));
    t=runWeek05Comparison(fullfile(root,'config','week05_propagation_candidates.json'));
    verifyEqual(tc,height(t),18);
    verifyEqual(tc,numel(unique(t.linkId)),2);
    verifyEqual(tc,unique(t.candidateIndex),[1;2;3]);
    verifyTrue(tc,all(t.status=="SYNTHETIC_UNCALIBRATED"));
    verifyEqual(tc,t.deltaFromFSPL_dB(t.candidateIndex==2),zeros(6,1),'AbsTol',1e-10);
    verifyEqual(tc,t.deltaFromFSPL_dB(t.candidateIndex==3),[0;10;20;0;10;20],'AbsTol',1e-10);
end
