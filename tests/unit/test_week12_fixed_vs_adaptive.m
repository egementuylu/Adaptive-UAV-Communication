function tests=test_week12_fixed_vs_adaptive
% Structural and physical checks of the W12-4 run (week12FixedVsAdaptive).
% Numbers are checked independently by scripts/week12_benchmark_audit.py.
    tests=functiontests(localfunctions);
end

function setupOnce(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(fullfile(root,'experiments'));
    tc.TestData.R=week12FixedVsAdaptive();
end

function testShapes(tc)
    R=tc.TestData.R;
    verifyEqual(tc,height(R.summary),16);            % 8 cases x 2 policies
    verifyEqual(tc,height(R.convergenceVerdict),16);
    verifyEqual(tc,height(R.convergence),64);        % x 4 steps
    verifyEqual(tc,unique(R.summary.policy)',["adaptive" "fixed"]);
end

function testConservationEverySegment(tc)
    S=tc.TestData.R.segments;
    lhs=S.arrived_bits; rhs=S.dropped_bits+S.served_bits+S.queueEnd_bits-S.queueStart_bits;
    verifyLessThanOrEqual(tc,max(abs(lhs-rhs)-1e-10*abs(lhs)),1e-6);
    verifyTrue(tc,all(S.queueEnd_bits<=7.2e6+1e-6 & S.queueEnd_bits>=-1e-6));
end

function testSegmentsCoverHorizonContiguously(tc)
    S=tc.TestData.R.segments;
    K=unique(S(:,{'caseID','policy'}),'rows');
    for r=1:height(K)
        x=S(S.caseID==K.caseID(r) & S.policy==K.policy(r),:);
        verifyEqual(tc,x.start_s(1),0); verifyEqual(tc,x.end_s(end),20);
        verifyEqual(tc,x.start_s(2:end),x.end_s(1:end-1));
        verifyEqual(tc,x.queueStart_bits(2:end),x.queueEnd_bits(1:end-1));
    end
end

function testFixedPolicyNeverChanges(tc)
    Y=tc.TestData.R.summary; f=Y(Y.policy=="fixed",:);
    verifyEqual(tc,f.offeredPayload_bits,repmat(60e6,8,1),'AbsTol',1e-6);
    verifyEqual(tc,f.bitrateSwitchCount,zeros(8,1));
    verifyEqual(tc,f.suspendedDuration_s+f.unknownDuration_s,zeros(8,1));
end

function testAdaptiveRatesFollowAdapterEvents(tc)
    % the rate on each adaptive segment equals the latest event at its start
    R=tc.TestData.R; S=R.segments; E=R.events;
    for id=unique(S.caseID)'
        x=S(S.caseID==id & S.policy=="adaptive",:); e=E(E.caseID==id,:);
        for k=1:height(x)
            j=find(e.time_s<=x.start_s(k),1,'last');
            if isempty(j), want=3e6; else, want=e.rate_bps(j); end
            verifyEqual(tc,x.payload_bps(k),want,char(id));
        end
    end
end

function testHealthyHasNoLossForEitherPolicy(tc)
    Y=tc.TestData.R.summary; h=Y(Y.caseID=="healthy",:);
    verifyEqual(tc,h.dropped_bits,[0;0]); verifyEqual(tc,h.residualQueue_bits,[0;0]);
end

function testReferenceMatchesFinestGridWithinPrecommittedTolerance(tc)
    % the finest discrete run lands near the exact reference for dropped bits
    C=tc.TestData.R.convergence; f=C(C.step_s==0.001,:);
    verifyLessThanOrEqual(tc,abs(f.dropped_bits-f.refDropped_bits),1e-3*f.offered_bits);
    verifyLessThanOrEqual(tc,abs(f.served_bits-f.refServed_bits),1e-3*f.offered_bits);
end
