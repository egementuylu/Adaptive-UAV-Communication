function result = fitSyntheticCloseIn(s, scenario, referenceDistance_m)
%FITSYNTHETICCLOSEIN Calibration-only fixed-intercept synthetic experiment.
% PL(d) = FSPL(d0,f) + 10*n*log10(d/d0), d [m], f [Hz], PL [dB].
% s follows evaluateSyntheticHoldout plus distance_m. No measured admission.
    arguments
        s (1,1) struct
        scenario (1,1) struct
        referenceDistance_m (1,1) double {mustBeFinite,mustBePositive}
    end
    if ~isfield(s,'distance_m')
        error('fit:Distance','Explicit aligned distances required.');
    end
    validateattributes(s.distance_m,{'double'},{'vector','nonempty','real','finite','positive'});
    if numel(s.distance_m)~=numel(s.observed_dB) || any(s.distance_m<referenceDistance_m)
        error('fit:Distance','Aligned ranges at or above d0 required.');
    end
    % Validate all partition/provenance contracts before estimation. Caller
    % predictions are intentionally ignored; this experiment creates its own.
    checked=s; checked.predicted_dB=zeros(size(s.observed_dB));
    evaluateSyntheticHoldout(checked);
    if ~isfield(scenario,'linkId') || ~isequal(s.linkId,scenario.linkId) || ...
            ~isfield(scenario,'distance_m') || ~isequal(s.distance_m(:),scenario.distance_m(:))
        error('fit:Scenario','Scenario link and distances must match the dataset.');
    end
    baseline=comparePropagationCandidates(scenario,struct('model','fspl'));
    d=s.distance_m(:); x=10*(log10(d)-log10(referenceDistance_m));
    cal=s.role(:)=="CALIBRATION";
    % Two distinct calibration ranges are required by this experiment, even
    % though one nonzero regressor could algebraically identify the slope.
    % One-column fit: guard a near-zero regressor, not relative column rank.
    if numel(unique(d(cal)))<2 || max(abs(x(cal)))<=sqrt(eps)
        error('fit:Identifiability','Two distinct informative calibration ranges required.');
    end
    intercept=freeSpacePathLoss(referenceDistance_m,scenario.frequency_Hz);
    y=s.observed_dB(:)-intercept;
    xc=x(cal); yc=y(cal); scale=max(abs(xc)); z=xc/scale;
    exponent=(z\yc)/scale;
    if ~isfinite(exponent) || exponent<=0
        error('fit:Exponent','Finite positive fitted exponent required; no clipping.');
    end
    checked.predicted_dB=intercept+exponent*x;
    checked.predictionRef=[s.predictionRef ':close-in-calibration-only'];
    fitted=evaluateSyntheticHoldout(checked);
    checked.predicted_dB=baseline.pathLoss_dB;
    checked.predictionRef=[s.predictionRef ':fixed-fspl'];
    fspl=evaluateSyntheticHoldout(checked);
    result=struct('schemaVersion',1,'status','SYNTHETIC_FITTED_REVIEW_PENDING', ...
        'linkId',s.linkId,'frequency_Hz',scenario.frequency_Hz, ...
        'referenceDistance_m',referenceDistance_m,'exponent',exponent, ...
        'parameterProvenance','FITTED','inputProvenance','ASSUMED', ...
        'outputProvenance','DERIVED','modelApproval','PENDING', ...
        'fittingAuthorized',false,'approvedMeasurements',0, ...
        'fittedMetrics',fitted,'fsplMetrics',fspl, ...
        'predicted_dB',intercept+exponent*x,'fspl_dB',baseline.pathLoss_dB);
end
