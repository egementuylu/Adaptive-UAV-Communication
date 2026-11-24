function tests=test_causal_bitrate_adapter
% Tests for causalBitrateAdapter (W12-ADAPTER-V1). Expected values were frozen
% in docs/weekly/WEEK12_ADAPTER_DESIGN.md before execution.
    tests=functiontests(localfunctions);
end

function setupOnce(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(fullfile(root,'experiments'));
    tc.TestData.cases=week12BenchmarkInputs();
    c=tc.TestData.cases(1).config;
    tc.TestData.p=params(c);
end

function p=params(c)
    % Adapter parameters straight from the frozen W12-3 JSON (no new values).
    q=c.inherited;
    p=struct('maxMetricAge_s',q.maxMetricAge_s,'maxReceiveAge_s',q.maxReceiveAge_s, ...
        'wireExpansion',q.wireExpansion,'utilization',q.utilization, ...
        'target_bps',q.target_bps,'ladder_bps',c.ladder_bps(:), ...
        'requiredRecoveryEvents',c.requiredRecoveryEvents, ...
        'initial_bps',c.policies.adaptive.initialPayload_bps, ...
        'initialRecoveryCount',c.policies.adaptive.initialRecoveryCount);
end

function z=caseByID(tc,id)
    ids=[tc.TestData.cases.caseID]; z=tc.TestData.cases(ids==id);
end

function [t,r]=changes(o,tmax)
    % times and new rates of every event up to tmax that changed the rate
    k=o.rate_bps~=o.rateBefore_bps & o.time_s<=tmax; t=o.time_s(k); r=o.rate_bps(k);
end

function rate=rateAt(o,p,t)
    % recommendation in force at time t (actuation at the event time)
    k=find(o.time_s<=t,1,'last');
    if isempty(k), rate=p.initial_bps; else, rate=o.rate_bps(k); end
end

function testHandExampleExpiryAfterLastProbe(tc)
    % Two healthy probes, then silence. Hand calculation:
    % capacity = 5.4e6 bit / 1 s; budget = 5.4e6*0.8/1.2 = 3.6e6 -> stays 3e6.
    % Probe 2: metric 2 s, arrival 2.25 s -> expiry min(2.25+1.5, 2+2) = 3.75 s.
    p=tc.TestData.p;
    s=struct('intervalStart_s',[0;1],'metricTime_s',[1;2],'arrivalTime_s',[1.25;2.25], ...
        'served_bits',[5.4e6;5.4e6],'saturated',[true;true]);
    o=causalBitrateAdapter(s,p);
    verifyEqual(tc,o.kind,["PROBE";"PROBE";"EXPIRY"]);
    verifyEqual(tc,o.time_s,[1.25;2.25;3.75]);
    verifyEqual(tc,o.payloadBudget_bps(1:2),[3.6e6;3.6e6],'AbsTol',1e-6);
    verifyEqual(tc,o.rate_bps,[3e6;3e6;0]);
    verifyEqual(tc,o.status(3),"UNKNOWN");
    verifyEqual(tc,o.probeIndex(3),2);
    verifyEqual(tc,[o.metricAge_s(3) o.receiveAge_s(3)],[1.75 1.5],'AbsTol',1e-12);
end

function testExpiryBoundaryUsesEarlierLimit(tc)
    % Metric age limit binds when the delivery delay is large:
    % metric 1, arrival 1.9 -> min(1.9+1.5, 1+2) = 3.0 s.
    p=tc.TestData.p;
    s=struct('intervalStart_s',0,'metricTime_s',1,'arrivalTime_s',1.9, ...
        'served_bits',5.4e6,'saturated',true);
    o=causalBitrateAdapter(s,p);
    verifyEqual(tc,o.time_s,[1.9;3.0],'AbsTol',1e-12);
    % A next probe arriving exactly at the boundary prevents the expiry.
    s2=struct('intervalStart_s',[0;1],'metricTime_s',[1;2],'arrivalTime_s',[1.9;3.0], ...
        'served_bits',[5.4e6;5.4e6],'saturated',[true;true]);
    o2=causalBitrateAdapter(s2,p);
    verifyEqual(tc,o2.kind(1:2),["PROBE";"PROBE"]);
end

function testNoExpiryAfterUnknownProbe(tc)
    % An unsaturated last probe is already unknown: no second, repeated event.
    p=tc.TestData.p;
    s=struct('intervalStart_s',[0;1],'metricTime_s',[1;2],'arrivalTime_s',[1.25;2.25], ...
        'served_bits',[5.4e6;5.4e6],'saturated',[true;false]);
    o=causalBitrateAdapter(s,p);
    verifyEqual(tc,o.kind,["PROBE";"PROBE"]);
    verifyEqual(tc,o.status(2),"UNKNOWN");
end

function testPrecommittedGoldenEvents(tc)
    % WEEK12_ADAPTER_DESIGN.md table: change times [s] and new rates [Mbit/s].
    p=tc.TestData.p; M=1e6;
    exp=struct( ...
        'healthy',{{zeros(0,1),zeros(0,1),3}}, ...
        'bottleneck',{{[8.25;9.25;15.25;18.25],[2;1;2;3],3}}, ...
        'outage',{{[8.25;9.25],[1;0],0}}, ...
        'recovery',{{[1.25;11.25;14.25],[1;2;3],3}}, ...
        'missing',{{[8.25;14.25;17.25;20.25],[0;0.5;1;2],1}}, ...
        'stale',{{[8.75;15.25;18.25],[0;0.5;1],1}}, ...
        'unsaturated',{{[8.25;14.25;17.25;20.25],[0;0.5;1;2],1}}, ...
        'oscillatory_threshold',{{[5.25;7.25;19.25],[2;1;2],2}});
    for z=tc.TestData.cases
        e=exp.(char(z.caseID));
        o=causalBitrateAdapter(z.arrived,p);
        % up to the last arrival (20.25 s), as in the precommitted table; the
        % expiry after the final supplied probe (21.75 s) is outside the run
        [t,r]=changes(o,z.arrived.arrivalTime_s(end));
        verifyEqual(tc,t,e{1},'AbsTol',1e-12,char(z.caseID));
        verifyEqual(tc,r/M,e{2},'AbsTol',1e-12,char(z.caseID));
        verifyEqual(tc,rateAt(o,p,20)/M,e{3},char(z.caseID));
    end
end

function testStaleExpiryComesFromProbeSeven(tc)
    p=tc.TestData.p; z=caseByID(tc,"stale");
    o=causalBitrateAdapter(z.arrived,p);
    k=find(o.kind=="EXPIRY" & o.time_s<=z.arrived.arrivalTime_s(end));
    verifyNumElements(tc,k,1);
    original=find(z.all.arrived);           % map arrived index -> probe number
    verifyEqual(tc,original(o.probeIndex(k)),7);
    verifyEqual(tc,o.time_s(k),8.75,'AbsTol',1e-12);
end

function testMatchesKernelReplayWhenNoExpiry(tc)
    % Where every probe arrives, adapter PROBE rows equal the kernel replay.
    p=tc.TestData.p;
    [~,~,d]=week12KernelPreview();
    for z=tc.TestData.cases
        if z.caseID=="stale", continue; end
        o=causalBitrateAdapter(z.arrived,p);
        % the only expiry is the one after the final supplied probe
        e=o.kind=="EXPIRY";
        verifyTrue(tc,all(o.time_s(e)>z.arrived.arrivalTime_s(end)),char(z.caseID));
        k=d.caseID==z.caseID; pr=o.kind=="PROBE";
        verifyEqual(tc,o.rate_bps(pr),d.bitrate_bps(k),char(z.caseID));
        verifyEqual(tc,o.recoveryCount(pr),d.recoveryCount(k),char(z.caseID));
        verifyEqual(tc,o.status(pr),d.status(k),char(z.caseID));
    end
end

function testCausalPrefixInvariance(tc)
    % Removing future probes never changes events before the next arrival.
    p=tc.TestData.p;
    for z=tc.TestData.cases
        S=z.arrived; full=causalBitrateAdapter(S,p); n=numel(S.arrivalTime_s);
        for m=1:n-1
            T=structfun(@(x)x(1:m),S,'UniformOutput',false);
            part=causalBitrateAdapter(T,p);
            cut=S.arrivalTime_s(m+1);
            a=full.time_s<cut; b=part.time_s<cut;
            verifyEqual(tc,part.rate_bps(b),full.rate_bps(a),char(z.caseID));
            verifyEqual(tc,part.kind(b),full.kind(a),char(z.caseID));
        end
    end
end

function testInvariantsAllCases(tc)
    % Every known-budget recommendation is a ladder member <= budget;
    % unknown always gives 0; times are nondecreasing; inputs unchanged.
    p=tc.TestData.p;
    for z=tc.TestData.cases
        S=z.arrived; o=causalBitrateAdapter(S,p);
        verifyEqual(tc,S,z.arrived);
        verifyTrue(tc,all(diff(o.time_s)>0));
        verifyTrue(tc,all(ismember(o.rate_bps,p.ladder_bps)));
        known=~isnan(o.payloadBudget_bps);
        verifyTrue(tc,all(o.rate_bps(known)<=o.payloadBudget_bps(known)));
        verifyTrue(tc,all(o.rate_bps(~known)==0 & o.status(~known)=="UNKNOWN"));
        up=o.rate_bps>o.rateBefore_bps;   % at most one ladder step up
        for k=find(up)'
            verifyEqual(tc,find(p.ladder_bps==o.rate_bps(k)), ...
                find(p.ladder_bps==o.rateBefore_bps(k))+1);
        end
    end
end

function testNoArrivalsGivesNoEvents(tc)
    p=tc.TestData.p;
    s=struct('intervalStart_s',zeros(0,1),'metricTime_s',zeros(0,1), ...
        'arrivalTime_s',zeros(0,1),'served_bits',zeros(0,1),'saturated',false(0,1));
    o=causalBitrateAdapter(s,p);
    verifyEmpty(tc,o.time_s); verifyEqual(tc,size(o.kind),[0 1]);
end

function testInvalidInputsRejected(tc)
    p=tc.TestData.p; s=caseByID(tc,"healthy").arrived;
    q=rmfield(p,'maxReceiveAge_s');
    verifyError(tc,@()causalBitrateAdapter(s,q),'week12:InvalidInput');
    verifyError(tc,@()causalBitrateAdapter(s,[p p]),'week12:InvalidInput');
    bad=s; bad.arrivalTime_s(3)=bad.arrivalTime_s(2);   % not increasing
    verifyError(tc,@()causalBitrateAdapter(bad,p),'week11:InvalidInput');
    q=p; q.initial_bps=2.5e6;                          % not a ladder member
    verifyError(tc,@()causalBitrateAdapter(s,q),'week12:InvalidInput');
end
