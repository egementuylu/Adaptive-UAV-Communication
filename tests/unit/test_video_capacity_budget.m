function tests=test_video_capacity_budget
    tests=functiontests(localfunctions);
end
function testHandBudgetEqualityAndOverload(tc)
    a=videoCapacityBudget(4.5e6,1.2,.8,3e6);
    verifyTrue(tc,a.available);verifyEqual(tc,a.status,"FEASIBLE");
    verifyEqual(tc,a.usableService_bps,3.6e6,'AbsTol',1e-8);
    verifyEqual(tc,a.requiredService_bps,3.6e6,'AbsTol',1e-8);
    verifyEqual(tc,a.payloadBudget_bps,3e6,'AbsTol',1e-8);
    verifyEqual(tc,a.headroom_bps,0,'AbsTol',1e-8);
    a=videoCapacityBudget(3e6,1.2,.8,3e6);
    verifyEqual(tc,a.status,"OVER_BUDGET");
    verifyEqual(tc,a.payloadBudget_bps,2e6,'AbsTol',1e-8);
    verifyEqual(tc,a.headroom_bps,-1.2e6,'AbsTol',1e-8);
    verifyEqual(tc,videoCapacityBudget(8,2,.5,2).headroom_bps,0);
    verifyEqual(tc,videoCapacityBudget(8-eps(8),2,.5,2).status,"OVER_BUDGET");
end
function testUnknownAndKnownZero(tc)
    for x={[NaN 1.2],[4e6 NaN],[NaN NaN]}
        a=videoCapacityBudget(x{1}(1),x{1}(2),.8,3e6);
        verifyFalse(tc,a.available);verifyEqual(tc,a.status,"UNKNOWN");
        for f={'usableService_bps','requiredService_bps','payloadBudget_bps','headroom_bps'}
            verifyTrue(tc,isnan(a.(f{1})));
        end
    end
    a=videoCapacityBudget(0,1,.8,3e6);
    verifyTrue(tc,a.available);verifyEqual(tc,a.status,"OVER_BUDGET");
    verifyEqual(tc,a.payloadBudget_bps,0);
    verifyEqual(tc,videoCapacityBudget(0,1,1,0).status,"FEASIBLE");
end
function testRateScaleAndMonotonicity(tc)
    % Positive scaling preserves status; more capacity cannot reduce budget.
    for c=[0 1 10 100]
        a=videoCapacityBudget(c,2,.5,3);
        for k=[.125 8 1000]
            z=videoCapacityBudget(k*c,2,.5,k*3);
            verifyEqual(tc,z.status,a.status);
            verifyEqual(tc,z.headroom_bps,k*a.headroom_bps);
            verifyEqual(tc,z.payloadBudget_bps,k*a.payloadBudget_bps);
        end
        z=videoCapacityBudget(c+1,2,.5,3);
        verifyGreaterThan(tc,z.payloadBudget_bps,a.payloadBudget_bps);
    end
end
function testInvalidAndOverflow(tc)
    base={4e6,1.2,.8,3e6};
    invalid={Inf,-Inf,1i,[],[1 2],single(1),true,"1"};
    for j=1:4
        for k=1:numel(invalid)
            x=base;x{j}=invalid{k};
            verifyError(tc,@()videoCapacityBudget(x{:}),'week11:InvalidInput');
        end
    end
    for x={ {-1,1,.8,3e6},{1,.9,.8,3e6},{1,1,0,3e6}, ...
            {1,1,1.01,3e6},{1,1,.8,-1},{NaN,1,NaN,3e6}, ...
            {NaN,.5,.8,3e6},{1,NaN,.8,NaN} }
        verifyError(tc,@()videoCapacityBudget(x{1}{:}),'week11:InvalidInput');
    end
    verifyError(tc,@()videoCapacityBudget(1,2,1,realmax),'week11:Overflow');
end
