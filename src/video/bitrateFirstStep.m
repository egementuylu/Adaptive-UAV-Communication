function out=bitrateFirstStep(previous_bps,recoveryCount,payloadBudget_bps,ladder_bps,requiredRecoveryEvents)
%BITRATEFIRSTSTEP Pure synthetic bitrate recommendation; no encoder action.
% Units: payload bit/s. One call per distinct qualified observation.
% Contract, assumptions and validation: docs/weekly/WEEK12_BITRATE_DESIGN.md.
    scalar(previous_bps,false);scalar(recoveryCount,false);
    scalar(payloadBudget_bps,true);scalar(requiredRecoveryEvents,false);
    if ~isa(ladder_bps,'double') || ~isreal(ladder_bps) || ...
            ~iscolumn(ladder_bps) || numel(ladder_bps)<2 || ...
            any(~isfinite(ladder_bps)) || ladder_bps(1)~=0 || ...
            any(diff(ladder_bps)<=0) || ~ismember(previous_bps,ladder_bps) || ...
            payloadBudget_bps<0 || requiredRecoveryEvents<2 || ...
            requiredRecoveryEvents>flintmax || ...
            fix(requiredRecoveryEvents)~=requiredRecoveryEvents || ...
            recoveryCount<0 || recoveryCount>=requiredRecoveryEvents || ...
            fix(recoveryCount)~=recoveryCount
        error('week12:InvalidInput','Invalid ladder, budget or recovery state.');
    end
    out=struct('bitrate_bps',0,'recoveryCount',0,'status',"UNKNOWN");
    if isnan(payloadBudget_bps),return;end
    current=find(ladder_bps==previous_bps,1);
    target=find(ladder_bps<=payloadBudget_bps,1,'last');
    out.bitrate_bps=previous_bps;out.status="HOLD";
    if target<current
        out.bitrate_bps=ladder_bps(target);out.status="DECREASE";
    elseif target>current
        out.recoveryCount=recoveryCount+1;
        if out.recoveryCount==requiredRecoveryEvents
            out.bitrate_bps=ladder_bps(current+1);
            out.recoveryCount=0;out.status="INCREASE";
        end
    end
    if out.bitrate_bps==0,out.status="SUSPEND";end
end
function scalar(x,allowNaN)
    if ~isa(x,'double') || ~isreal(x) || ~isscalar(x) || ...
            isinf(x) || (~allowNaN && isnan(x))
        error('week12:InvalidInput','Expected real double scalar.');
    end
end
