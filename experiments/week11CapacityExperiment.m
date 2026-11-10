function [observations,decisions,queues,summary]=week11CapacityExperiment
% Frozen synthetic service capacity/constant3Mbps network experiment,not RF.
    root=fileparts(fileparts(mfilename('fullpath')));
    c=jsondecode(fileread(fullfile(root,'config/week11_capacity_design.json')));
    schema=jsondecode(fileread(fullfile(root,'config/week11_capacity_schema.json')));
    observations=table;decisions=table;queues=table;summary=table;
    edges=(0:c.interval_s:c.duration_s)';t=edges(2:end);n=numel(t);
    d=(0:c.decisionStep_s:c.decisionEnd_s)';
    for z=1:numel(c.cases)
        name=string(c.cases{z});truth=c.healthyCapacity_bps+zeros(n,1);
        bad=edges(1:end-1)>=7&edges(1:end-1)<12;
        if name=="bottleneck",truth(bad)=c.bottleneckCapacity_bps;
        elseif name=="outage_recovery",truth(bad)=0;end
        i=(1:n)';mask=true(n,1);bits=truth.*c.probeFactors(mod(i-1,3)+1)*c.interval_s;
        saturated=true(n,1);
        if name=="missing",bits(i>=7&i<=10)=NaN;
        elseif name=="unsaturated",saturated(i>=7&i<=10)=false;
        elseif name=="stale",mask(i>=7&i<=11)=false;end
        s=struct('intervalStart_s',t(mask)-c.interval_s,'metricTime_s',t(mask), ...
            'arrivalTime_s',t(mask)+c.probeDelay_s,'served_bits',bits(mask),'saturated',saturated(mask));
        obs=table(repmat(name,sum(mask),1),i(mask),s.intervalStart_s,s.metricTime_s, ...
            s.arrivalTime_s,s.served_bits,double(s.saturated),'VariableNames',schema.observations');
        o=estimateVideoService(s,d,c.maxMetricAge_s,c.maxReceiveAge_s);
        budgets=NaN(numel(d),1);status=repmat("UNKNOWN",numel(d),1);
        for k=1:numel(d)
            v=videoCapacityBudget(o.capacity_bps(k),c.wireExpansion,c.utilization,c.target_bps);
            budgets(k)=v.payloadBudget_bps;status(k)=v.status;
        end
        heldout=truth(min(floor(d/c.interval_s)+1,n));
        dec=table(repmat(name,numel(d),1),d,heldout,double(o.available),o.latestIndex, ...
            o.metricAge_s,o.receiveAge_s,o.capacity_bps,budgets,status,'VariableNames',schema.decisions');
        service=truth*c.utilization;
        q=fixedVideoQueue(edges,repmat(c.target_bps*c.wireExpansion,n,1),service,c.buffer_bits,c.initialQueue_bits);
        que=table(repmat(name,n,1),edges(1:end-1),edges(2:end),truth,service,'VariableNames',schema.queue(1:5)');
        for f=fieldnames(q)',que.(f{1})=q.(f{1});end
        rmse=sqrt(mean((o.capacity_bps(o.available)-heldout(o.available)).^2));
        total=table(name,mean(o.available),rmse,sum(q.arrived_bits),sum(q.served_bits), ...
            sum(q.dropped_bits),q.queueEnd_bits(end),max(q.queueEnd_bits),mean(q.queueEnd_bits), ...
            sum((c.target_bps*c.wireExpansion>service).*diff(edges)),'VariableNames',schema.summary');
        observations=[observations;obs];decisions=[decisions;dec];queues=[queues;que];summary=[summary;total]; %#ok<AGROW>
    end
end
