function out=fixedVideoQueue(edges,arrival,service,buffer,initial)
%FIXEDVIDEOQUEUE Frozen discrete arrival-before-service fluid tail-drop queue.
% Rates at one accounting layer;clearanceTime is not measured packet latency.
    col(edges);col(arrival);col(service);
    require(numel(edges)==numel(arrival)+1 && numel(service)==numel(arrival));
    require(~isempty(edges)&&all(edges>=0)&&all(diff(edges)>0));
    require(all(arrival>=0)&&all(service>=0));
    for x={buffer,initial}
        require(isa(x{1},'double')&&isreal(x{1})&&isscalar(x{1})&&isfinite(x{1})&&x{1}>=0);
    end
    require(initial<=buffer); n=numel(arrival);
    out=struct('queueStart_bits',zeros(n,1),'arrived_bits',zeros(n,1), ...
        'admitted_bits',zeros(n,1),'dropped_bits',zeros(n,1), ...
        'served_bits',zeros(n,1),'queueEnd_bits',zeros(n,1),'clearanceTime_s',zeros(n,1));
    q=initial;
    for k=1:n
        dt=edges(k+1)-edges(k);a=arrival(k)*dt;capacity=service(k)*dt;
        require(isfinite(a)&&isfinite(capacity));
        admit=min(a,buffer-q);drop=a-admit;total=q+admit;require(isfinite(total));
        served=min(total,capacity);last=total-served;clearance=0;
        if last>0,clearance=last/service(k);end % Inf explicitly when positive/zero
        require(isfinite(clearance)||(last>0&&service(k)==0));
        out.queueStart_bits(k)=q;out.arrived_bits(k)=a;out.admitted_bits(k)=admit;
        out.dropped_bits(k)=drop;out.served_bits(k)=served;
        out.queueEnd_bits(k)=last;out.clearanceTime_s(k)=clearance;q=last;
    end
end
function col(x)
    require(isa(x,'double')&&isreal(x)&&ismatrix(x)&&size(x,2)==1&&all(isfinite(x)));
end
function require(ok)
    if ~ok,error('week11:InvalidInput','Invalid finite queue input or overflow.');end
end
