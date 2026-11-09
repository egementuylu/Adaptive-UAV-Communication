function [d,roles,blocks,t]=week06StudyDesign(d)
% Canonical resolved study design, serialized into every new stress export.
    if nargin==0
        root=fileparts(fileparts(mfilename('fullpath')));
        d=jsondecode(fileread(fullfile(root,'config','week06_robustness_design.json')));
    end
    assert(d.schemaVersion==2,'Current resolved design requires config schema 2.');
    counts=d.partitionCounts(:)';
    validateattributes(counts,{'double'},{'numel',4,'integer','nonnegative','finite'});
    assert(counts(1)>=3 && counts(3)>=1,'Study needs calibration and holdout.');
    assert(numel(d.linkIds)==numel(d.frequencies_Hz),'Aligned links/frequencies required');
    roles=repelem(["CALIBRATION";"GUARD";"HOLDOUT";"EXCLUDED"],counts(:));
    blocks=repelem(["cal";"guard";"hold";"excluded"],counts(:));
    t=(0:sum(counts)-1)';
end
