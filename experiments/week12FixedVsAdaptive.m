function R=week12FixedVsAdaptive()
%WEEK12FIXEDVSADAPTIVE W12-4: fixed 3 Mbit/s vs causal adaptive, identical inputs.
%
% Purpose
%   Run the eight precommitted W12-3 cases for both policies through the exact
%   fluid queue (fluidVideoQueue), report every precommitted metric separately
%   (no composite score, adaptive need not win) and measure how the Week11
%   discrete queue converges to the reference (WEEK12_PLAN criterion 4).
%
% Pipeline per case
%   week12BenchmarkInputs -> causalBitrateAdapter (ARRIVED probes only)
%   -> piecewise-constant payload rate (actuation at event time)
%   -> segments between ALL event boundaries (0, 1 s probe edges, truth
%      changes, actuation times, 20 s) -> wire arrival = payload*wireExpansion,
%      service = true capacity -> fluidVideoQueue (reference) and
%      fixedVideoQueue at 1, 0.1, 0.01, 0.001 s (convergence).
%
% Output R (tables): events, segments, summary, convergence, ladder.
% Definitions frozen in docs/weekly/WEEK12_W4_RESULT.md before scoring:
%   discrete backlog = batch-then-drain integral of the Week11 step model;
%   restoration time = end of the last degraded truth segment if followed by
%   healthy truth, else the end of the last observation-fault window;
%   relative backlog criterion is NOT APPLICABLE when the reference is 0.
% Assumptions: inputs ASSUMED; truth feeds service and scoring only.
% Validation: tests/unit/test_week12_fixed_vs_adaptive.m and the independent
%   Python audit scripts/week12_benchmark_audit.py.
    cases=week12BenchmarkInputs(); c=cases(1).config; q=c.inherited;
    T=c.scoringHorizon.end_s; ladder=c.ladder_bps(:); B=q.buffer_bits; X=q.wireExpansion;
    p=struct('maxMetricAge_s',q.maxMetricAge_s,'maxReceiveAge_s',q.maxReceiveAge_s, ...
        'wireExpansion',X,'utilization',q.utilization,'target_bps',q.target_bps, ...
        'ladder_bps',ladder,'requiredRecoveryEvents',c.requiredRecoveryEvents, ...
        'initial_bps',c.policies.adaptive.initialPayload_bps, ...
        'initialRecoveryCount',c.policies.adaptive.initialRecoveryCount);
    steps=c.queueReference.refinementSteps_s(:)';
    E={};S={};Y={};V={};
    for z=1:numel(cases)
        id=cases(z).caseID; seg=cases(z).truth;
        o=causalBitrateAdapter(cases(z).arrived,p);
        arrivedNumber=find(cases(z).all.arrived);     % arrived index -> probe number
        for k=1:numel(o.time_s)
            E(end+1,:)={id,k,o.time_s(k),o.kind(k),arrivedNumber(o.probeIndex(k)), ...
                o.available(k),o.capacity_bps(k),o.payloadBudget_bps(k), ...
                o.rateBefore_bps(k),o.rate_bps(k),o.recoveryCount(k),o.status(k), ...
                double(o.time_s(k)>T)}; %#ok<AGROW>
        end
        act=o.time_s(o.time_s<T);                    % actuations inside [0,T)
        edges=unique([0;(1:T-1)';seg(seg(:,1)>0 & seg(:,1)<T,1);act;T]);
        for policy=["fixed","adaptive"]
            % payload rate and adapter status in force on each segment
            [rate,status]=policyRate(policy,o,edges,c);
            mid=(edges(1:end-1)+edges(2:end))/2;
            mu=truthAt(seg,mid); lam=rate*X;
            r=fluidVideoQueue(edges,lam,mu,B,q.initialQueue_bits);
            dt=diff(edges);
            for k=1:numel(dt)
                S(end+1,:)={id,policy,k,edges(k),edges(k+1),rate(k),status(k),lam(k),mu(k), ...
                    r.queueStart_bits(k),r.arrived_bits(k),r.dropped_bits(k),r.served_bits(k), ...
                    r.queueEnd_bits(k),r.backlog_bit_s(k),r.peak_bits(k),r.overload_s(k)}; %#ok<AGROW>
            end
            m=metrics(id,policy,cases(z),rate,status,edges,r,X,ladder,c);
            Y(end+1,:)=m; %#ok<AGROW>
            % ---- convergence of the Week11 discrete queue (criterion 4) ----
            refTot=[sum(r.dropped_bits) sum(r.served_bits) r.queueEnd_bits(end) sum(r.backlog_bit_s)];
            offered=sum(r.arrived_bits); prev=[];
            for h=steps
                e=unique([round((0:h:T)'/h)*h;edges]);  % grid + all event edges
                e=e([true;diff(e)>1e-12]);              % drop float near-duplicates
                mm=(e(1:end-1)+e(2:end))/2;
                L=interp1(edges,[rate;rate(end)],mm,'previous')*X; M=truthAt(seg,mm);
                d=fixedVideoQueue(e,L,M,B,q.initialQueue_bits);
                tot=[sum(d.dropped_bits) sum(d.served_bits) d.queueEnd_bits(end) ...
                    batchDrainBacklog(d,diff(e),M)];
                pairDiff=NaN(1,3); if ~isempty(prev), pairDiff=abs(tot(1:3)-prev(1:3)); end
                V(end+1,:)={id,policy,h,numel(e)-1,tot(1),tot(2),tot(3),tot(4), ...
                    refTot(1),refTot(2),refTot(3),refTot(4),offered, ...
                    pairDiff(1),pairDiff(2),pairDiff(3)}; %#ok<AGROW>
                prev=tot;
            end
        end
    end
    R.events=cell2table(E,'VariableNames',{'caseID','eventIndex','time_s','kind', ...
        'probeNumber','available','capacity_bps','payloadBudget_bps','rateBefore_bps', ...
        'rate_bps','recoveryCount','status','afterHorizon'});
    R.segments=cell2table(S,'VariableNames',{'caseID','policy','segment','start_s','end_s', ...
        'payload_bps','adapterStatus','arrival_bps','service_bps','queueStart_bits', ...
        'arrived_bits','dropped_bits','served_bits','queueEnd_bits','backlog_bit_s', ...
        'peak_bits','overload_s'});
    R.summary=cell2table(Y,'VariableNames',summaryNames(ladder));
    R.convergence=cell2table(V,'VariableNames',{'caseID','policy','step_s','segments', ...
        'dropped_bits','served_bits','residual_bits','backlog_bit_s','refDropped_bits', ...
        'refServed_bits','refResidual_bits','refBacklog_bit_s','offered_bits', ...
        'pairDiffDropped_bits','pairDiffServed_bits','pairDiffResidual_bits'});
    for f=["events","segments","summary","convergence"]
        R.(f)=textColumns(R.(f));
    end
    R.convergenceVerdict=textColumns(verdicts(R.convergence,c.queueReference.convergence));
end

function t=textColumns(t)
    % store every text column as a string array (independent of cell2table rules)
    for v=string(t.Properties.VariableNames)
        if iscell(t.(v)), t.(v)=string(t.(v)); end
    end
end

function [rate,status]=policyRate(policy,o,edges,c)
    % Rate in force on each segment: fixed = 3 Mbit/s; adaptive = latest event.
    n=numel(edges)-1; mid=(edges(1:end-1)+edges(2:end))/2;
    if policy=="fixed"
        rate=repmat(c.policies.fixed.payload_bps,n,1); status=repmat("FIXED",n,1); return
    end
    rate=repmat(c.policies.adaptive.initialPayload_bps,n,1); status=repmat("INITIAL",n,1);
    for k=1:n
        j=find(o.time_s<=mid(k),1,'last');
        if ~isempty(j), rate(k)=o.rate_bps(j); status(k)=o.status(j); end
    end
end

function mu=truthAt(seg,t)
    % true capacity [bit/s] at times t (segments are [start,end))
    mu=zeros(size(t));
    for k=1:numel(t)
        j=find(seg(:,1)<=t(k) & t(k)<seg(:,2),1); mu(k)=seg(j,3);
    end
end

function b=batchDrainBacklog(d,dt,M)
    % Week11 step model: the step's admitted bits join the queue at the step
    % start, then the server drains linearly at M for the step.
    top=d.queueStart_bits+d.admitted_bits; b=0;
    for k=1:numel(dt)
        if M(k)>0 && top(k)<=M(k)*dt(k), b=b+top(k)^2/(2*M(k));
        else, b=b+(top(k)+d.queueEnd_bits(k))/2*dt(k);
        end
    end
end

function m=metrics(id,policy,cz,rate,status,edges,r,X,ladder,c)
    dt=diff(edges); T=edges(end);
    offered=sum(rate.*dt); delivered=sum(r.served_bits)/X;
    ch=find(diff(rate)~=0); up=sum(diff(rate)>0); down=sum(diff(rate)<0);
    atLevel=arrayfun(@(v)sum(dt(rate==v)),ladder)';
    suspended=sum(dt(rate==0 & status~="UNKNOWN")); unknown=sum(dt(status=="UNKNOWN"));
    [restore,hasRestore]=restorationTime(cz,c);
    pre=c.policies.adaptive.initialPayload_bps; delay=NaN; censored=false;
    if hasRestore
        k=find(edges(1:end-1)>=restore-1e-12 & rate==pre,1);
        before=find(edges(1:end-1)<restore & edges(2:end)>restore,1);  % segment spanning restore
        if ~isempty(before) && rate(before)==pre, delay=0;
        elseif ~isempty(k), delay=edges(k)-restore;
        else, censored=true;
        end
    elseif ~isempty(restore), censored=true;  % degradation never ended
    end
    m=[{id,policy,offered,delivered,sum(r.dropped_bits),r.queueEnd_bits(end), ...
        sum(r.backlog_bit_s),max(r.peak_bits),sum(r.overload_s),numel(ch),down,up}, ...
        num2cell(atLevel),{suspended,unknown,restore_or_nan(restore),delay,double(censored),T}];
end

function v=restore_or_nan(x), if isempty(x), v=NaN; else, v=x; end, end

function [t,ok]=restorationTime(cz,c)
    % Frozen definition: end of the last degraded truth segment when healthy
    % truth follows; otherwise end of the last observation-fault window.
    % Empty t = no degradation at all; ok=false with t set = never restored.
    seg=cz.truth; healthy=c.inherited.healthyCapacity_bps; t=[]; ok=false;
    bad=find(seg(:,3)<healthy);
    if ~isempty(bad)
        if bad(end)<size(seg,1), t=seg(bad(end),2); ok=true; else, t=seg(bad(end),1); end
        return
    end
    k=find(strcmp({c.cases.caseID},char(cz.caseID)));
    f=c.cases(k).observationFaults;
    if ~isempty(f), t=max([f.metricTimeAtOrBefore_s]); ok=true; end
end

function n=summaryNames(ladder)
    lv=arrayfun(@(v)sprintf('timeAt_%d_bps_s',v),ladder,'UniformOutput',false)';
    n=[{'caseID','policy','offeredPayload_bits','deliveredPayload_bits','dropped_bits', ...
        'residualQueue_bits','integratedBacklog_bit_s','peakQueue_bits','overloadDuration_s', ...
        'bitrateSwitchCount','decreaseCount','increaseCount'},lv, ...
        {'suspendedDuration_s','unknownDuration_s','restoration_s','recoveryDelay_s', ...
        'censored','horizon_s'}];
end

function V=verdicts(C,rule)
    % Criterion 4 per case and policy, exactly as precommitted.
    keys=unique(C(:,{'caseID','policy'}),'stable'); out={};
    for k=1:height(keys)
        x=C(C.caseID==keys.caseID(k) & C.policy==keys.policy(k),:);
        f=x(end,:);                                   % finest step row
        pairOK=all([f.pairDiffDropped_bits f.pairDiffServed_bits f.pairDiffResidual_bits] ...
            <=rule.finestPairRelativeToOffered*f.offered_bits);
        if f.refBacklog_bit_s>0
            backlogOK=abs(f.backlog_bit_s-f.refBacklog_bit_s)<=rule.integratedBacklogRelativeToReference*f.refBacklog_bit_s;
            backlogNote="CHECKED";
        else
            backlogOK=true; backlogNote="NOT_APPLICABLE_REFERENCE_ZERO";
        end
        verdict="CONVERGED"; if ~(pairOK && backlogOK), verdict="NOT_CONVERGED"; end
        coarse=x(1,:);
        out(end+1,:)={keys.caseID(k),keys.policy(k),f.step_s,pairOK,backlogNote,backlogOK, ...
            verdict,coarse.dropped_bits,f.dropped_bits,f.refDropped_bits}; %#ok<AGROW>
    end
    V=cell2table(out,'VariableNames',{'caseID','policy','finestStep_s','finestPairOK', ...
        'backlogCheck','backlogOK','verdict','dropped1s_bits','droppedFinest_bits','droppedReference_bits'});
end
