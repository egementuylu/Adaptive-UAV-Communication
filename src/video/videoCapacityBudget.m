function out=videoCapacityBudget(capacity_bps,wireExpansion,utilization,target_bps)
%VIDEOCAPACITYBUDGET Explicit service-layer arithmetic,not an RF estimator.
% See docs/weekly/WEEK11_BUDGET_DESIGN.md. All inputs are required.
    checkScalar(capacity_bps,true); checkScalar(wireExpansion,true);
    checkScalar(utilization,false); checkScalar(target_bps,false);
    if capacity_bps<0 || wireExpansion<1 || utilization<=0 || ...
            utilization>1 || target_bps<0
        error('week11:InvalidInput','Invalid rate,expansion or utilization.');
    end
    out=struct('available',false,'status',"UNKNOWN", ...
        'usableService_bps',NaN,'requiredService_bps',NaN, ...
        'payloadBudget_bps',NaN,'headroom_bps',NaN);
    if isnan(capacity_bps) || isnan(wireExpansion),return;end
    usable=capacity_bps*utilization; required=target_bps*wireExpansion;
    budget=usable/wireExpansion; headroom=usable-required;
    if any(~isfinite([usable required budget headroom]))
        error('week11:Overflow','Derived rates must remain finite.');
    end
    out.available=true;out.status="OVER_BUDGET";
    if headroom>=0,out.status="FEASIBLE";end
    out.usableService_bps=usable;out.requiredService_bps=required;
    out.payloadBudget_bps=budget;out.headroom_bps=headroom;
end
function checkScalar(x,allowNaN)
    if ~isa(x,'double') || ~isreal(x) || ~isscalar(x) || ...
            isinf(x) || (~allowNaN && isnan(x))
        error('week11:InvalidInput','Expected real double scalar in domain.');
    end
end
