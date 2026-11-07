function a=auditMeasurementClock(t)
%AUDITMEASUREMENTCLOCK Audit one decoded message type in original record order.
% TimeUS microseconds, one log/type only. No sorting, repair, masking or approval.
% Duplicate/regressing clocks invalidate alignment; gaps have no outage meaning.
    if ~isnumeric(t) || ~isreal(t) || ~isvector(t) || isempty(t) || ...
            any(~isfinite(t(:))) || any(t(:)<0) || any(t(:)~=fix(t(:))) || ...
            any(t(:)>flintmax)
        error('qa:Clock','Expected nonempty finite nonnegative exact integer TimeUS vector.');
    end
    t=double(t(:));d=diff(t);
    a=struct('count',numel(t),'regressionIndices',find(d<0)+1, ...
        'duplicateIndices',find(d==0)+1,'strictlyIncreasing',all(d>0), ...
        'alignmentEligible',numel(t)>=2 && all(d>0), ...
        'fittingAuthorized',false,'indexConvention','MATLAB one-based later record');
    if isempty(d),a.minDeltaUS=[];a.maxDeltaUS=[];
    else,a.minDeltaUS=min(d);a.maxDeltaUS=max(d);end
end
