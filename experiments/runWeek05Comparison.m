function rows=runWeek05Comparison(manifestPath)
%RUNWEEK05COMPARISON Reproducible synthetic candidate comparison, no fitting.
% Explicit input JSON; returns table, writes nothing and does not alter inputs.
% All numerical scenario inputs ASSUMED. No equipment/field accuracy ranking.
    m=jsondecode(fileread(manifestPath));
    assert(m.schemaVersion==1 && ~m.measuredFitAllowed,'week05:Manifest','Synthetic schema v1 required');
    rows=table;
    for k=1:numel(m.scenarios)
        for j=1:numel(m.candidates)
            if iscell(m.candidates),c=m.candidates{j};else,c=m.candidates(j);end
            r=comparePropagationCandidates(m.scenarios(k),c);
            n=numel(r.distance_m);
            exponent=NaN;d0=NaN;
            if strcmp(c.model,'log-distance'),exponent=c.exponent;d0=c.referenceDistance_m;end
            part=table(repmat(string(r.linkId),n,1),repmat(j,n,1), ...
                repmat(string(r.model),n,1),r.distance_m,r.pathLoss_dB, ...
                r.deltaFromFSPL_dB,repmat(string(r.status),n,1), ...
                repmat(exponent,n,1),repmat(d0,n,1),repmat(m.scenarios(k).frequency_Hz,n,1), ...
                repmat(string(m.scenarios(k).frequency_provenance),n,1), ...
                repmat(string(r.inputProvenance),n,1),repmat(string(r.outputProvenance),n,1), ...
                'VariableNames',{'linkId','candidateIndex','model','distance_m','pathLoss_dB','deltaFromFSPL_dB','status','exponent','d0_m','frequency_Hz','frequency_provenance','input_provenance','output_provenance'});
            rows=[rows;part]; %#ok<AGROW>
        end
    end
end
