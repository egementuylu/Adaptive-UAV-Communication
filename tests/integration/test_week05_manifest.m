function tests=test_week05_manifest
    tests=functiontests(localfunctions);
end
function testManifestLinksCandidatesAndUnknowns(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    m=jsondecode(fileread(fullfile(root,'config','week05_propagation_candidates.json')));
    verifyEqual(tc,m.schemaVersion,1);
    verifyFalse(tc,m.measuredFitAllowed);
    verifyEqual(tc,m.receiverThresholdStatus,'UNKNOWN');
    verifyEqual(tc,numel(m.scenarios),2);
    for k=1:2
        s=m.scenarios(k);
        for j=1:numel(m.candidates)
            c=m.candidates{j}; % heterogeneous JSON objects decode as cell
            r=comparePropagationCandidates(s,c);
            verifyEqual(tc,r.status,'SYNTHETIC_UNCALIBRATED');
            verifyEqual(tc,r.outputProvenance,'DERIVED');
            verifyFalse(tc,r.marginAvailable);
            verifyTrue(tc,isnan(r.receiverThreshold_dBm));
        end
    end
    a=comparePropagationCandidates(m.scenarios(1),struct('model','fspl'));
    b=comparePropagationCandidates(m.scenarios(2),struct('model','fspl'));
    % Independent frequency-ratio reference at both ranges (~16.09dB).
    verifyEqual(tc,b.pathLoss_dB-a.pathLoss_dB,repmat(16.085818255959232,3,1),'AbsTol',1e-9);
end

