function out=telemetryContinuity(receiveTime_s,decisionTime_s,maxAge_s)
%TELEMETRYCONTINUITY Causal single-stream receipt freshness, not packet loss/LQE.
% Local monotonic seconds, threshold is an explicit application assumption.
    clockColumn(receiveTime_s); clockColumn(decisionTime_s);
    if ~isa(maxAge_s,'double') || ~isreal(maxAge_s) || ~isscalar(maxAge_s) || ...
            ~isfinite(maxAge_s) || maxAge_s<=0
        error('week10:InvalidThreshold','Positive finite double maxAge required.');
    end
    n=numel(decisionTime_s);
    out=struct('decisionTime_s',decisionTime_s,'hasReception',false(n,1), ...
        'latestReceptionIndex',zeros(n,1),'latestReceiveTime_s',nan(n,1), ...
        'receiveAge_s',nan(n,1),'isFresh',false(n,1),'state',repmat("UNAVAILABLE",n,1));
    j=0;
    for k=1:n
        while j<numel(receiveTime_s) && receiveTime_s(j+1)<=decisionTime_s(k), j=j+1; end
        if j==0, continue; end
        age=decisionTime_s(k)-receiveTime_s(j);
        fresh=age<=maxAge_s;
        out.hasReception(k)=true; out.latestReceptionIndex(k)=j;
        out.latestReceiveTime_s(k)=receiveTime_s(j); out.receiveAge_s(k)=age;
        out.isFresh(k)=fresh;
        if fresh, out.state(k)="FRESH"; else, out.state(k)="STALE"; end
    end
end
function clockColumn(t)
    if ~isa(t,'double') || ~isreal(t) || ~ismatrix(t) || size(t,2)~=1 || ...
            any(~isfinite(t)) || any(t<0) || any(diff(t)<=0)
        error('week10:InvalidTime','Times must be nonnegative finite increasing double columns.');
    end
end
