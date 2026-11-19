function tests=test_week12_kernel_preview
    tests=functiontests(localfunctions);
end

% Checks experiments/week12KernelPreview.m against the precommitted W12-3
% expectations. Kernel level only; this does not score fixed versus adaptive.

function setupOnce(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    tc.TestData.root=root;
    addpath(fullfile(root,'experiments'));
    [tc.TestData.truth,tc.TestData.probes,tc.TestData.decisions]=week12KernelPreview;
    tc.TestData.cfg=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
end

function testSchemaAndRowCounts(tc)
    s=jsondecode(fileread(fullfile(tc.TestData.root,'config','week12_kernel_preview_schema.json')));
    verifyEqual(tc,tc.TestData.truth.Properties.VariableNames,s.truth');
    verifyEqual(tc,tc.TestData.probes.Properties.VariableNames,s.probes');
    verifyEqual(tc,tc.TestData.decisions.Properties.VariableNames,s.decisions');
    % 8 cases x 20 probes; stale loses 5 probes (metric 8..12 s), so 155 calls.
    verifyEqual(tc,[height(tc.TestData.truth) height(tc.TestData.probes) height(tc.TestData.decisions)],[23 160 155]);
end

function testOneDecisionPerArrivedProbe(tc)
    p=tc.TestData.probes;d=tc.TestData.decisions;
    a=p(p.arrived==1,:);
    verifyEqual(tc,d.caseID,a.caseID);
    verifyEqual(tc,d.probeIndex,a.probeIndex);
    verifyEqual(tc,d.arrivalTime_s,a.arrivalTime_s);
end

function testGoldenEventsMatchPrecommit(tc)
    % Same table as testKernelLevelGoldenEvents in test_week12_benchmark_design.
    expected=struct('bottleneck',[8.25 2;9.25 1;15.25 2;18.25 3], ...
        'outage',[8.25 1;9.25 0],'recovery',[1.25 1;11.25 2;14.25 3], ...
        'oscillatory_threshold',[5.25 2;7.25 1;19.25 2]);
    d=tc.TestData.decisions;names=fieldnames(expected);
    for k=1:numel(names)
        r=d(d.caseID==names{k}&d.bitrate_bps~=d.previous_bps,:);
        verifyEqual(tc,r.arrivalTime_s,expected.(names{k})(:,1),'AbsTol',1e-12,names{k});
        verifyEqual(tc,r.bitrate_bps,expected.(names{k})(:,2)*1e6,names{k});
    end
    for id=["healthy","stale"]
        r=d(d.caseID==id,:);
        verifyTrue(tc,all(r.bitrate_bps==3e6),id);
    end
end

function testRateInForceAtHorizon(tc)
    c=tc.TestData.cfg;d=tc.TestData.decisions;
    expected=struct('healthy',3,'bottleneck',3,'outage',0,'recovery',3, ...
        'missing',1,'stale',3,'unsaturated',1,'oscillatory_threshold',2);
    names=fieldnames(expected);
    for k=1:numel(names)
        r=d(d.caseID==names{k}&d.arrivalTime_s<=c.scoringHorizon.end_s,:);
        verifyEqual(tc,r.bitrate_bps(end),expected.(names{k})*1e6,names{k});
    end
    late=d(d.afterHorizon==1,:);
    verifyTrue(tc,all(late.arrivalTime_s>c.scoringHorizon.end_s));
    verifyEqual(tc,unique(late.arrivalTime_s),20.25);
end

function testUnknownRowsHaveNoBudget(tc)
    d=tc.TestData.decisions;u=d(d.status=="UNKNOWN",:);
    verifyEqual(tc,height(u),8); % missing and unsaturated: metric 8..11 s
    verifyTrue(tc,all(isnan(u.capacity_bps)&isnan(u.payloadBudget_bps)));
    verifyTrue(tc,all(u.budgetStatus=="UNKNOWN"&u.bitrate_bps==0&u.recoveryCount==0));
    k=d(d.status~="UNKNOWN",:);
    verifyFalse(tc,any(isnan(k.payloadBudget_bps)));
end

function testBudgetArithmetic(tc)
    % payload budget = capacity * utilization / wireExpansion (Week 11).
    p=tc.TestData.cfg.inherited;d=tc.TestData.decisions;k=d(~isnan(d.capacity_bps),:);
    verifyEqual(tc,k.payloadBudget_bps,k.capacity_bps*p.utilization/p.wireExpansion,'RelTol',1e-12);
end
