function tests=test_week12_benchmark_design
    tests=functiontests(localfunctions);
end

% W12-3 precommit checks. These tests validate the FROZEN benchmark design
% only; they do not score fixed versus adaptive (that is W12-4).

function c=cfg()
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    c=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
end

function w=week11()
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    w=jsondecode(fileread(fullfile(root,'config','week11_capacity_design.json')));
end

function testProvenanceAndPrecommitStatus(tc)
    c=cfg();
    verifyEqual(tc,c.designID,'W12-BENCHMARK-PRECOMMIT-V1');
    verifyEqual(tc,c.status,'PRECOMMITTED_BEFORE_SCORING');
    verifyEqual(tc,c.inputProvenance,'ASSUMED');
    verifyEqual(tc,c.approvedMeasurements,0);
    verifyFalse(tc,c.fittingAuthorized);
    verifyFalse(tc,c.adaptiveMustWin);
    verifyEqual(tc,c.hardwareApplicability,'NOT_ESTABLISHED');
end

function testInheritedValuesMatchWeek11(tc)
    % Shared parameters must not silently drift from the Week11 frozen design.
    c=cfg();w=week11();
    names=fieldnames(c.inherited);
    for k=1:numel(names)
        verifyEqual(tc,c.inherited.(names{k}),w.(names{k}),names{k});
    end
end

function testLadderAndRecoveryMatchWeek12Fixture(tc)
    c=cfg();
    verifyEqual(tc,c.ladder_bps,[0;0.5;1;2;3]*1e6);
    verifyEqual(tc,c.requiredRecoveryEvents,3);
    verifyEqual(tc,c.policies.fixed.payload_bps,c.inherited.target_bps);
    verifyTrue(tc,ismember(c.policies.adaptive.initialPayload_bps,c.ladder_bps));
    verifyEqual(tc,c.policies.adaptive.initialRecoveryCount,0);
end

function testRequiredCasesPresent(tc)
    c=cfg();ids=string({c.cases.caseID});
    required=["healthy","bottleneck","outage","recovery","missing","stale", ...
        "unsaturated","oscillatory_threshold"];
    verifyGreaterThanOrEqual(tc,numel(ids),8);
    verifyTrue(tc,all(ismember(required,ids)));
    verifyEqual(tc,numel(unique(ids)),numel(ids));
end

function testTruthSegmentsCoverRunContiguously(tc)
    c=cfg();T=c.inherited.duration_s;
    for k=1:numel(c.cases)
        s=c.cases(k).truthSegments;
        id=c.cases(k).caseID;
        verifyEqual(tc,size(s,2),3,id);
        verifyEqual(tc,s(1,1),0,id);
        verifyEqual(tc,s(end,2),T,id);
        verifyEqual(tc,s(2:end,1),s(1:end-1,2),'AbsTol',1e-12,id);
        verifyTrue(tc,all(s(:,2)>s(:,1)),id);
        verifyTrue(tc,all(isfinite(s(:,3))&s(:,3)>=0),id);
    end
end

function testOffGridEventsIncluded(tc)
    % Plan item 3: include events that do not fall on the 1 s interval grid.
    c=cfg();dt=c.inherited.interval_s;offGrid=0;
    for k=1:numel(c.cases)
        b=c.cases(k).truthSegments(2:end,1);
        offGrid=offGrid+sum(abs(b/dt-round(b/dt))>1e-9);
        f=c.cases(k).observationFaults;
        for j=1:numel(f)
            x=[f(j).metricTimeAfter_s f(j).metricTimeAtOrBefore_s];
            offGrid=offGrid+sum(abs(x/dt-round(x/dt))>1e-9);
        end
    end
    verifyGreaterThan(tc,offGrid,0);
end

function testFaultWindowsAreValid(tc)
    c=cfg();T=c.inherited.duration_s;
    types=["served_bits_NaN","not_arrived","saturated_false"];
    for k=1:numel(c.cases)
        f=c.cases(k).observationFaults;
        for j=1:numel(f)
            verifyTrue(tc,ismember(string(f(j).type),types));
            verifyGreaterThanOrEqual(tc,f(j).metricTimeAfter_s,0);
            verifyLessThanOrEqual(tc,f(j).metricTimeAtOrBefore_s,T);
            verifyGreaterThan(tc,f(j).metricTimeAtOrBefore_s,f(j).metricTimeAfter_s);
        end
    end
end

function testQueueReferenceAndTolerancesFrozen(tc)
    c=cfg();q=c.queueReference;
    verifyEqual(tc,q.refinementSteps_s,[1;0.1;0.01;0.001]);
    verifyTrue(tc,q.eventBoundariesAlwaysInserted);
    verifyEqual(tc,q.convergence.finestPairRelativeToOffered,1e-3);
    verifyEqual(tc,q.convergence.integratedBacklogRelativeToReference,1e-2);
    verifyEqual(tc,c.conservation.absolute_bits,1e-6);
    verifyEqual(tc,c.conservation.relative,1e-10);
end

function testRequiredMetricsDeclared(tc)
    % Plan item 5 metrics must be declared before scoring.
    c=cfg();m=string(c.metrics);
    required=["deliveredPayload_bits","dropped_bits","residualQueue_bits", ...
        "integratedBacklog_bit_s","overloadDuration_s","bitrateSwitchCount", ...
        "suspendedDuration_s","unknownDuration_s","recoveryDelay_s","censored"];
    verifyTrue(tc,all(ismember(required,m)));
end

function testKernelLevelGoldenEvents(tc)
    % Independent challenge: the precommitted event table in
    % docs/weekly/WEEK12_BENCHMARK_PRECOMMIT.md was computed by
    % scripts/week12_benchmark_expectations.py WITHOUT MATLAB code. Here the
    % same kernel-level replay (one call per arrived probe, no adapter
    % freshness logic) is run with the real bitrateFirstStep and must agree.
    c=cfg();
    expected=struct( ...
        'bottleneck',[8.25 2;9.25 1;15.25 2;18.25 3], ...
        'outage',[8.25 1;9.25 0], ...
        'recovery',[1.25 1;11.25 2;14.25 3], ...
        'oscillatory_threshold',[5.25 2;7.25 1;19.25 2]);
    names=fieldnames(expected);
    for k=1:numel(names)
        got=replayChanges(c,names{k});
        verifyEqual(tc,got(:,1),expected.(names{k})(:,1),'AbsTol',1e-12,names{k});
        verifyEqual(tc,got(:,2),expected.(names{k})(:,2)*1e6,names{k});
    end
end

function testKernelLevelUnknownSuspendsVideo(tc)
    % Precommitted finding: a 4-probe gap of missing or unsaturated probes
    % makes the kernel report UNKNOWN (rate 0) from 8.25 s; recovery is one
    % ladder step per 3 qualifying probes, so only 1 Mbps is in force at the
    % 20 s horizon although the true capacity was healthy throughout.
    c=cfg();
    for id=["missing","unsaturated"]
        [rates,times,status]=replay(c,id);
        firstUnknown=times(find(status=="UNKNOWN",1));
        verifyEqual(tc,firstUnknown,8.25,'AbsTol',1e-12,id);
        verifyEqual(tc,rateAt(c,rates,times,c.scoringHorizon.end_s),1e6,id);
    end
end

function testScoringHorizonMatchesRun(tc)
    % Metrics are scored on [0, duration_s]. The last probe arrives after the
    % horizon (metric 20 s + 0.25 s delay), so it cannot affect any metric.
    c=cfg();p=c.inherited;
    verifyEqual(tc,c.scoringHorizon.end_s,p.duration_s);
    verifyGreaterThan(tc,p.duration_s+p.probeDelay_s,c.scoringHorizon.end_s);
end

function testRateInForceAtHorizon(tc)
    % Precommitted: the recommendation actually serving at the 20 s horizon.
    c=cfg();
    expected=struct('healthy',3,'bottleneck',3,'outage',0,'recovery',3, ...
        'missing',1,'stale',3,'unsaturated',1,'oscillatory_threshold',2);
    names=fieldnames(expected);
    for k=1:numel(names)
        [rates,times]=replay(c,names{k});
        verifyEqual(tc,rateAt(c,rates,times,c.scoringHorizon.end_s), ...
            expected.(names{k})*1e6,names{k});
    end
end

function testKernelLevelStaleIsInvisibleWithoutAdapter(tc)
    % Precommitted finding: probes that never arrive produce no kernel call,
    % so the kernel alone holds 3 Mbps. The W12-2 causal adapter must turn
    % expired freshness into UNKNOWN; W12-4 must not score "stale" with the
    % kernel alone.
    c=cfg();
    [rates,~,status]=replay(c,"stale");
    verifyTrue(tc,all(rates==3e6));
    verifyFalse(tc,any(status=="UNKNOWN"));
end

% ---------- helpers (kernel-level replay; not the W12-2 adapter) ----------

function out=replayChanges(c,id)
    [rates,times]=replay(c,id);
    prev=[c.policies.adaptive.initialPayload_bps;rates(1:end-1)];
    changed=rates~=prev;
    out=[times(changed) rates(changed)];
end

function r=rateAt(c,rates,times,t)
    % Recommendation in force at time t: the last change with arrival <= t,
    % or the initial adaptive rate if none has arrived yet.
    r=c.policies.adaptive.initialPayload_bps;
    k=find(times<=t,1,'last');
    if ~isempty(k),r=rates(k);end
end

function [rates,times,status]=replay(c,id)
    k=find(strcmp({c.cases.caseID},char(id)),1);
    s=c.cases(k).truthSegments;f=c.cases(k).observationFaults;
    p=c.inherited;dt=p.interval_s;n=round(p.duration_s/dt);
    rate=c.policies.adaptive.initialPayload_bps;count=c.policies.adaptive.initialRecoveryCount;
    rates=[];times=[];status=strings(0,1);
    for i=1:n
        a=(i-1)*dt;b=i*dt;
        served=p.probeFactors(mod(i-1,3)+1)*sum(max(0,min(b,s(:,2))-max(a,s(:,1))).*s(:,3));
        saturated=true;arrived=true;
        for j=1:numel(f)
            if b>f(j).metricTimeAfter_s && b<=f(j).metricTimeAtOrBefore_s
                switch f(j).type
                    case 'served_bits_NaN',served=NaN;
                    case 'saturated_false',saturated=false;
                    case 'not_arrived',arrived=false;
                end
            end
        end
        if ~arrived,continue;end
        capacity=NaN;
        if saturated && ~isnan(served),capacity=served/dt;end
        v=videoCapacityBudget(capacity,p.wireExpansion,p.utilization,p.target_bps);
        o=bitrateFirstStep(rate,count,v.payloadBudget_bps,c.ladder_bps,c.requiredRecoveryEvents);
        rate=o.bitrate_bps;count=o.recoveryCount;
        rates(end+1,1)=rate; %#ok<AGROW>
        times(end+1,1)=b+p.probeDelay_s; %#ok<AGROW>
        status(end+1,1)=o.status; %#ok<AGROW>
    end
end
