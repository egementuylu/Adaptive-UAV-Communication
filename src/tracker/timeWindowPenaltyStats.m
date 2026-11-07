function out = timeWindowPenaltyStats(t_s, attenuation_dB, ...
    separation_deg, start_s, end_s, cap_dB, threshold_dB)
%TIMEWINDOWPENALTYSTATS Synthetic left-hold RF pointing diagnostics.
% All time series are Nx1 double columns, t strictly increasing [s].
% Valid on [start_s,end_s) by overlap of [t(k),t(k+1)) intervals.
% The last sample has zero time support and is not included in the
% percentile sample set. Off-grid window boundaries are CLIPPED exactly.
%
% "sampleP95_dB" uses MATLAB prctile on LEFT-ENDPOINT samples; it is
% sample-weighted. "timeWeightedP95_dB" is the weighted empirical inverse
% CDF (first loss value with cumulative time >= 95%). These definitions
% are NOT interchangeable, especially on irregular output grids.
% Attenuation saturation at cap_dB is explicit; uncapped 3D angular
% separation is a different quantity and is not a physical pattern.
    arguments
        t_s (:,1) double {mustBeReal,mustBeFinite}
        attenuation_dB (:,1) double {mustBeReal,mustBeFinite}
        separation_deg (:,1) double {mustBeReal,mustBeFinite}
        start_s (1,1) double {mustBeReal,mustBeFinite}
        end_s (1,1) double {mustBeReal,mustBeFinite}
        cap_dB (1,1) double {mustBeReal,mustBeFinite,mustBeNonnegative}
        threshold_dB (1,1) double {mustBeReal,mustBeFinite,mustBeNonnegative}
    end
    n=numel(t_s);
    if n<2 || numel(attenuation_dB)~=n || ...
            numel(separation_deg)~=n || any(diff(t_s)<=0) || ...
            start_s>=end_s || start_s<t_s(1) || end_s>t_s(end)
        error('metrics:InvalidWindow','Invalid series alignment/time window.');
    end
    if any(attenuation_dB<0) || ...
            any(attenuation_dB>cap_dB+1e-8) || ...
            any(separation_deg<0) || any(separation_deg>180+1e-8)
        error('metrics:InvalidValues','Loss or angular separation out of range.');
    end
    w=max(0,min(t_s(2:end),end_s)-max(t_s(1:end-1),start_s));
    include=w>0;
    duration=sum(w);
    if duration<=0
        error('metrics:EmptyWindow','Time window has no finite support.');
    end
    v=attenuation_dB(1:end-1);
    theta=separation_deg(1:end-1);
    capTol=1e-9;
    capped=v>=cap_dB-capTol;
    resultSample=v(include);
    out=struct('start_s',start_s,'end_s',end_s, ...
        'duration_s',duration, ...
        'supportIntervals',sum(include), ...
        'sampleP50_dB',prctile(resultSample,50), ...
        'sampleP95_dB',prctile(resultSample,95), ...
        'timeWeightedP50_dB',weightedEmpiricalPercentile(v,w,0.50), ...
        'timeWeightedP95_dB',weightedEmpiricalPercentile(v,w,0.95), ...
        'timeWeightedSeparationP95_deg', ...
            weightedEmpiricalPercentile(theta,w,0.95), ...
        'sampleFractionAtCap',mean(capped(include)), ...
        'timeFractionAtCap',sum(w(capped))/duration, ...
        'timeFractionPenaltyAboveThreshold', ...
            sum(w(v>threshold_dB))/duration, ...
        'cap_dB',cap_dB,'threshold_dB',threshold_dB, ...
        'samplePercentileDefinition','MATLAB_PRCTILE_LEFT_ENDPOINT', ...
        'timePercentileDefinition','WEIGHTED_EMPIRICAL_INVERSE_CDF', ...
        'integrationDefinition','LEFT_HOLD_WITH_CLIPPED_INTERVALS', ...
        'scientificComparisonApproved',false);
end

function q=weightedEmpiricalPercentile(values,weights,p)
    active=weights>0;
    [sorted,index]=sort(values(active));
    w=weights(active);
    w=w(index);
    target=p*sum(w);
    idx=find(cumsum(w)>=target-1e-12*sum(w),1,'first');
    q=sorted(idx);
end
