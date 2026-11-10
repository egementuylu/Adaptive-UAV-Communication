function out=estimateVideoService(s,d,maxMetricAge_s,maxReceiveAge_s)
%ESTIMATEVIDEOSERVICE Last-arrived qualified saturated service probe only.
% W11-PROBE-FIXED-QUEUE-V1;no RF/LQE calibration or measurement admission.
    fields={'intervalStart_s','metricTime_s','arrivalTime_s','served_bits','saturated'};
    require(isstruct(s)&&isscalar(s)&&isequal(sort(fieldnames(s)),sort(fields')));
    for f=fields(1:4),column(s.(f{1}),strcmp(f{1},'served_bits'));end
    column(d,false); n=numel(s.metricTime_s);
    require(islogical(s.saturated)&&ismatrix(s.saturated)&&size(s.saturated,2)==1);
    for f=fields,require(numel(s.(f{1}))==n);end
    for x={maxMetricAge_s,maxReceiveAge_s}
        require(isa(x{1},'double')&&isreal(x{1})&&isscalar(x{1})&&isfinite(x{1})&&x{1}>0);
    end
    require(all(s.intervalStart_s>=0)&all(s.metricTime_s>s.intervalStart_s));
    require(all(diff(s.metricTime_s)>0)&all(diff(s.arrivalTime_s)>0));
    require(all(s.arrivalTime_s>=s.metricTime_s));
    require(all(s.intervalStart_s(2:end)>=s.metricTime_s(1:end-1)));
    require(all(isnan(s.served_bits)|s.served_bits>=0)&all(d>=0)&all(diff(d)>0));
    rates=s.served_bits./(s.metricTime_s-s.intervalStart_s);
    require(all(isnan(rates)|isfinite(rates))); % finite bits must not overflow
    m=numel(d); out=struct('available',false(m,1),'latestIndex',zeros(m,1), ...
        'metricAge_s',NaN(m,1),'receiveAge_s',NaN(m,1),'capacity_bps',NaN(m,1));
    j=0;
    for k=1:m
        while j<n && s.arrivalTime_s(j+1)<=d(k),j=j+1;end
        out.latestIndex(k)=j;
        if j==0,continue;end
        out.metricAge_s(k)=d(k)-s.metricTime_s(j);
        out.receiveAge_s(k)=d(k)-s.arrivalTime_s(j);
        good=s.saturated(j)&&isfinite(rates(j))&& ...
            out.metricAge_s(k)<=maxMetricAge_s&&out.receiveAge_s(k)<=maxReceiveAge_s;
        if good,out.available(k)=true;out.capacity_bps(k)=rates(j);end
    end
end
function column(x,missing)
    require(isa(x,'double')&&isreal(x)&&ismatrix(x)&&size(x,2)==1);
    require(all(isfinite(x)|(missing & isnan(x))));
end
function require(ok)
    if ~ok,error('week11:InvalidInput','Invalid service probe,clock or age limit.');end
end
