function r=fitSyntheticFloatingIntercept(s,a,d0)
%FITSYNTHETICFLOATINGINTERCEPT Synthetic PL = alpha + n*10log10(d/d0).
% Calibration-only centered least squares. No model selection or measured fit.
    arguments
        s (1,1) struct
        a (1,1) struct
        d0 (1,1) double {mustBePositive,mustBeFinite}
    end
    checked=s; checked.predicted_dB=zeros(size(s.observed_dB));
    evaluateSyntheticHoldout(checked);
    validateattributes(s.distance_m,{'double'},{'vector','real','finite','positive'});
    if numel(s.distance_m)~=numel(s.observed_dB) || any(s.distance_m<d0) || ...
            ~isequal(s.distance_m(:),a.distance_m(:)) || ~isequal(s.linkId,a.linkId)
        error('floating:Scenario','Aligned same-link ranges at or above d0 required.');
    end
    baseline=comparePropagationCandidates(a,struct('model','fspl'));
    x=10*(log10(s.distance_m(:))-log10(d0)); y=s.observed_dB(:);
    cal=s.role(:)=="CALIBRATION"; xc=x(cal); yc=y(cal);
    mx=mean(xc); my=mean(yc); centered=xc-mx;
    scale=max(abs(centered));
    if nnz(cal)<3 || scale<=sqrt(eps)*max(1,max(abs(xc)))
        error('floating:Identifiability','Three samples and numerically distinct calibration ranges required.');
    end
    z=centered/scale; n=(z\(yc-my))/scale; alpha=my-n*mx;
    if ~isfinite(n) || ~isfinite(alpha) || n<=0
        error('floating:Exponent','Finite positive slope and finite intercept required; no clipping.');
    end
    prediction=alpha+n*x;
    checked.predicted_dB=prediction; checked.predictionRef=[s.predictionRef ':floating-calibration-only'];
    metrics=evaluateSyntheticHoldout(checked);
    r=struct('exponent',n,'intercept_dB',alpha, ...
        'interceptOffsetFromFSPL_dB',alpha-freeSpacePathLoss(d0,a.frequency_Hz), ...
        'predicted_dB',prediction,'metrics',metrics,'fspl_dB',baseline.pathLoss_dB, ...
        'calibrationLogRangeSpan',max(xc)-min(xc), ...
        'slopeSensitivity_per_dB',1/norm(centered), ...
        'predictionSensitivity',sqrt(1/nnz(cal)+(x-mx).^2/sum(centered.^2)), ...
        'status','SYNTHETIC_FITTED_REVIEW_PENDING','parameterProvenance','FITTED', ...
        'inputProvenance','ASSUMED','outputProvenance','DERIVED', ...
        'fittingAuthorized',false,'approvedMeasurements',0,'modelApproval','PENDING');
end
