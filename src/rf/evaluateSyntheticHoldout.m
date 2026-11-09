function result = evaluateSyntheticHoldout(s)
%EVALUATESYNTHETICHOLDOUT Read-only metrics for predeclared synthetic blocks.
% No fitting, partition generation, raw RSSI decoding or measurement admission.
% See WEEK06_IMPLEMENTATION.md for the input/output contract and equations.
    arguments
        s (1,1) struct
    end
    required = {'datasetId','linkId','provenance','responseUnit', ...
        'predictionRef','partitionRef','sampleId','blockId','role', ...
        'observed_dB','predicted_dB'};
    if ~all(isfield(s,required))
        error('holdout:MissingInput','Explicit data, prediction and partition references required.');
    end
    if ~isequal(s.provenance,'ASSUMED') || ~isequal(s.responseUnit,'dB')
        error('holdout:SyntheticOnly','Only ASSUMED synthetic path-loss dB inputs are supported.');
    end
    if ~any(strcmp(s.linkId,{'telemetry900','video5735'}))
        error('holdout:Link','One synthetic link role is required per call.');
    end
    for field = {'datasetId','predictionRef','partitionRef'}
        value = s.(field{1});
        if ~(ischar(value) && isrow(value) && ~isempty(strtrim(value)))
            error('holdout:Reference','Nonempty character references required.');
        end
    end
    validateattributes(s.observed_dB,{'double'},{'vector','nonempty','real','finite'});
    validateattributes(s.predicted_dB,{'double'},{'vector','nonempty','real','finite'});
    n = numel(s.observed_dB);
    for field = {'sampleId','blockId','role'}
        value = s.(field{1});
        if ~(isstring(value) && isvector(value) && numel(value)==n) || ...
                any(ismissing(value(:))) || any(strlength(strtrim(value(:)))==0)
            error('holdout:Labels','Aligned nonempty string labels required.');
        end
    end
    if numel(s.predicted_dB)~=n
        error('holdout:Length','Prediction and observation lengths must agree.');
    end
    ids=s.sampleId(:); blocks=s.blockId(:); roles=s.role(:);
    if any(ids~=strtrim(ids)) || any(blocks~=lower(strtrim(blocks)))
        error('holdout:CanonicalLabels','Sample IDs must be trimmed; block IDs trimmed lowercase.');
    end
    if numel(unique(ids))~=n
        error('holdout:DuplicateSample','A sample may appear only once.');
    end
    if ~all(ismember(roles,["CALIBRATION","HOLDOUT","GUARD","EXCLUDED"]))
        error('holdout:Role','Unknown partition role.');
    end
    cal=roles=="CALIBRATION"; hold=roles=="HOLDOUT";
    if ~any(cal) || ~any(hold)
        error('holdout:EmptyPartition','Both calibration and holdout candidates required.');
    end
    if ~isempty(intersect(blocks(cal),blocks(hold)))
        error('holdout:BlockLeakage','A block cannot contribute to both scored partitions.');
    end
    residual=s.predicted_dB(:)-s.observed_dB(:);
    if any(~isfinite(residual))
        error('holdout:NumericRange','Residual is not representable.');
    end
    result=struct('schemaVersion',1,'datasetId',s.datasetId,'linkId',s.linkId, ...
        'predictionRef',s.predictionRef,'partitionRef',s.partitionRef, ...
        'responseUnit','dB','inputProvenance','ASSUMED','outputProvenance','DERIVED', ...
        'status','SYNTHETIC_UNCALIBRATED','fittingAuthorized',false, ...
        'measurementAcceptance','NOT_EVALUATED','independence','NOT_ESTABLISHED', ...
        'calibration',metrics(residual(cal)),'holdout',metrics(residual(hold)), ...
        'guardCount',nnz(roles=="GUARD"),'excludedCount',nnz(roles=="EXCLUDED"));
end

function m=metrics(e)
% Scale before squaring to avoid overflow for finite, large residuals.
    scale=max(abs(e));
    if scale==0
        rmse=0; mae=0; bias=0;
    else
        scaled=e/scale;
        rmse=scale*sqrt(mean(scaled.^2));
        mae=scale*mean(abs(scaled)); bias=scale*mean(scaled);
    end
    m=struct('count',numel(e),'rmse_dB',rmse, ...
        'mae_dB',mae,'bias_dB',bias);
end
