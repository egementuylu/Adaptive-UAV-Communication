function out=transparentLinkQuality(samples,decisionTime_s,s)
%TRANSPARENTLINKQUALITY Frozen W10 synthetic transparent two-metric LQE.
% No hardware calibration,raw RSSI conversion,capacity,video or actuation.
    samples=validateSamples(samples); clockColumn(decisionTime_s);
    s=validateSpec(s); n=numel(decisionTime_s);
    out=struct('decisionTime_s',decisionTime_s,'hasReception',false(n,1), ...
        'latestObservationIndex',zeros(n,1),'signalValid',false(n,1),'deliveryValid',false(n,1), ...
        'coverage',zeros(n,1),'filterUpdateCount',zeros(n,1));
    fields={'latestArrivalTime_s','receiveAge_s','signalMetricTime_s','deliveryMetricTime_s', ...
        'signalAge_s','deliveryAge_s','rawSignalProxy_dB','rawDeliveryFraction', ...
        'filteredSignalProxy_dB','filteredDeliveryFraction','rawSignalNorm','rawDeliveryNorm', ...
        'filteredSignalNorm','filteredDeliveryNorm','instantCompositeLowerBound', ...
        'filteredCompositeLowerBound','instantScore','filteredScore','candidateSince_s'};
    for f=fields, out.(f{1})=nan(n,1); end
    for f={'instantState','filteredState','hysteresisState'}, out.(f{1})=repmat("UNKNOWN",n,1); end
    out.availability=repmat("UNAVAILABLE",n,1); out.candidateState=repmat("NONE",n,1);
    raw=[NaN NaN]; filtered=raw; epochs=raw; updates=0;
    memory=emptyMemory; deadline=-Inf; lastArrival=NaN; j=0;
    for k=1:n
        d=decisionTime_s(k);
        while j<numel(samples.metricTime_s) && samples.arrivalTime_s(j+1)<=d
            j=j+1; a=samples.arrivalTime_s(j); t=samples.metricTime_s(j);
            if a>deadline, memory=emptyMemory; end
            delivery=NaN;
            if isfinite(samples.sentCount(j)) && samples.sentCount(j)>0
                delivery=samples.deliveredCount(j)/samples.sentCount(j);
            end
            value=[samples.signalProxy_dB(j),delivery];
            for metric=1:2
                if isnan(value(metric)), continue; end
                delta=t-epochs(metric);
                if isnan(epochs(metric)) || delta>s.filterResetGap_s
                    filtered(metric)=value(metric);
                else
                    exponent=delta/s.filterTau_s(metric);
                    filtered(metric)=exp(-exponent)*filtered(metric)-expm1(-exponent)*value(metric);
                end
                if ~isfinite(filtered(metric)), error('week10:NumericalFailure','Filter overflow.'); end
                raw(metric)=value(metric); epochs(metric)=t; updates=updates+1;
            end
            valid=isfinite(epochs) & a-epochs<=s.maxMetricAge_s;
            if all(valid)
                norms=normalize(filtered,s);
                memory=advanceLqeHysteresis(memory,sum(s.weights.*norms),a,s);
                deadline=min([a+s.maxReceiveAge_s,epochs+s.maxMetricAge_s]);
            else
                memory=emptyMemory; deadline=-Inf;
            end
            lastArrival=a;
        end
        if j==0, continue; end
        ages=d-epochs; valid=isfinite(epochs) & ages<=s.maxMetricAge_s;
        receiveAge=d-lastArrival; coverage=sum(s.weights(valid));
        rn=normalize(raw,s); fn=normalize(filtered,s);
        rawShown=raw; filteredShown=filtered;
        rn(~valid)=NaN; fn(~valid)=NaN; rawShown(~valid)=NaN; filteredShown(~valid)=NaN;
        rb=NaN; fb=NaN;
        if any(valid), rb=sum(s.weights(valid).*rn(valid)); fb=sum(s.weights(valid).*fn(valid)); end
        availability="VALID";
        if receiveAge>s.maxReceiveAge_s, availability="STALE";
        elseif ~all(valid), availability="PARTIAL"; end
        out.hasReception(k)=true; out.latestObservationIndex(k)=j;
        out.latestArrivalTime_s(k)=lastArrival; out.receiveAge_s(k)=receiveAge;
        out.signalMetricTime_s(k)=epochs(1); out.deliveryMetricTime_s(k)=epochs(2);
        out.signalAge_s(k)=ages(1); out.deliveryAge_s(k)=ages(2);
        out.signalValid(k)=valid(1); out.deliveryValid(k)=valid(2);
        out.rawSignalProxy_dB(k)=rawShown(1); out.rawDeliveryFraction(k)=rawShown(2);
        out.filteredSignalProxy_dB(k)=filteredShown(1); out.filteredDeliveryFraction(k)=filteredShown(2);
        out.rawSignalNorm(k)=rn(1); out.rawDeliveryNorm(k)=rn(2);
        out.filteredSignalNorm(k)=fn(1); out.filteredDeliveryNorm(k)=fn(2);
        out.coverage(k)=coverage; out.availability(k)=availability; out.filterUpdateCount(k)=updates;
        out.instantCompositeLowerBound(k)=rb; out.filteredCompositeLowerBound(k)=fb;
        if availability=="VALID"
            out.instantScore(k)=rb; out.filteredScore(k)=fb;
            out.instantState(k)=classify(rb,s); out.filteredState(k)=classify(fb,s);
            out.hysteresisState(k)=memory.state; out.candidateState(k)=memory.candidate;
            out.candidateSince_s(k)=memory.since;
        end
    end
end
function m=emptyMemory
    m=struct('state',"UNKNOWN",'candidate',"NONE",'since',NaN);
end
function state=classify(q,s)
    state="MARGINAL"; if q<=s.badEnter, state="BAD"; elseif q>=s.goodEnter, state="GOOD"; end
end
function y=normalize(x,s)
    limits=[s.signalProxyRange_dB;s.deliveryFractionRange]; y=nan(1,2);
    for j=1:2
        if isnan(x(j)), continue; end
        if x(j)<=limits(j,1), y(j)=0;
        elseif x(j)>=limits(j,2), y(j)=1;
        else, y(j)=(x(j)-limits(j,1))/(limits(j,2)-limits(j,1)); end
    end
end
function x=validateSamples(x)
    keys={'intervalStart_s','metricTime_s','arrivalTime_s','signalProxy_dB','deliveredCount','sentCount'};
    exactFields(x,keys); n=numel(x.metricTime_s);
    for k=keys
        v=x.(k{1});
        if ~isa(v,'double') || ~isreal(v) || ~isequal(size(v),[n 1]) || any(isinf(v))
            error('week10:InvalidSamples','Invalid column metric field.');
        end
    end
    clockColumn(x.metricTime_s); clockColumn(x.arrivalTime_s);
    starts=x.intervalStart_s;
    if any(~isfinite(starts)) || any(starts<0) || any(starts>=x.metricTime_s) || ...
            any(x.arrivalTime_s<x.metricTime_s) || any(starts(2:end)<x.metricTime_s(1:end-1))
        error('week10:InvalidSamples','Intervals/clock relation invalid.');
    end
    a=x.deliveredCount; b=x.sentCount; missing=isnan(a)&isnan(b);
    if any(xor(isnan(a),isnan(b))) || any(a(~missing)<0 | b(~missing)<0 | ...
            a(~missing)>b(~missing) | b(~missing)>2^53-1 | ...
            fix(a(~missing))~=a(~missing) | fix(b(~missing))~=b(~missing))
        error('week10:InvalidSamples','Invalid interval delivery counts.');
    end
end
function clockColumn(t)
    if ~isa(t,'double') || ~isreal(t) || ~ismatrix(t) || size(t,2)~=1 || ...
            any(~isfinite(t)) || any(t<0) || any(diff(t)<=0)
        error('week10:InvalidTime','Finite increasing nonnegative clock column required.');
    end
end
function exactFields(x,keys)
    if ~isstruct(x) || ~isscalar(x) || ~isequal(sort(fieldnames(x)),sort(keys'))
        error('week10:InvalidFields','Exact declared fields required.');
    end
end
function s=validateSpec(s)
    keys={'signalProxyRange_dB','deliveryFractionRange','weights','filterTau_s','filterResetGap_s', ...
        'maxMetricAge_s','maxReceiveAge_s','requireBothMetrics','badEnter','badExit','goodExit','goodEnter', ...
        'recoveryDwell_s','degradationDwell_s','hysteresisClock'};
    exactFields(s,keys);
    for k={'signalProxyRange_dB','deliveryFractionRange','weights','filterTau_s'}
        v=s.(k{1});
        if ~isa(v,'double') || ~isreal(v) || numel(v)~=2 || ~isvector(v) || any(~isfinite(v))
            error('week10:InvalidSpec','Finite double pair required.');
        end
        s.(k{1})=reshape(v,1,2);
    end
    for k={'filterResetGap_s','maxMetricAge_s','maxReceiveAge_s','badEnter','badExit', ...
            'goodExit','goodEnter','recoveryDwell_s','degradationDwell_s'}
        v=s.(k{1});
        if ~isa(v,'double') || ~isreal(v) || ~isscalar(v) || ~isfinite(v)
            error('week10:InvalidSpec','Finite scalar required.');
        end
    end
    ranges=[s.signalProxyRange_dB;s.deliveryFractionRange]; widths=diff(ranges,1,2);
    if any(~isfinite(widths)) || any(widths<=0) || any(s.deliveryFractionRange<0 | s.deliveryFractionRange>1) || ...
            any(s.weights<=0) || abs(sum(s.weights)-1)>1e-12 || any(s.filterTau_s<=0) || ...
            s.filterResetGap_s<=0 || s.maxMetricAge_s<=0 || s.maxReceiveAge_s<=0 || ...
            ~(0<=s.badEnter && s.badEnter<s.badExit && s.badExit<s.goodExit && s.goodExit<s.goodEnter && s.goodEnter<=1) || ...
            s.recoveryDwell_s<=0 || s.degradationDwell_s~=0 || ...
            ~isequal(s.requireBothMetrics,true) || ...
            ~isequal(string(s.hysteresisClock),"arrival events only; later valid event must confirm dwell")
        error('week10:InvalidSpec','Invalid frozen pipeline contract.');
    end
end
