function tests=test_bitrate_first
    tests=functiontests(localfunctions);
end
function testPredeclaredGoldenSequence(tc)
    ladder=[0;.5;1;2;3]*1e6;b=3e6;c=0;
    budgets=[1.2 3 3 3 NaN 0 .4]*1e6;
    expected=[1 1 1 2 0 0 0]*1e6;counts=[0 1 2 0 0 0 0];
    for i=1:numel(budgets)
        o=bitrateFirstStep(b,c,budgets(i),ladder,3);
        verifyEqual(tc,o.bitrate_bps,expected(i));
        verifyEqual(tc,o.recoveryCount,counts(i));
        if i==5,verifyEqual(tc,o.status,"UNKNOWN");end
        b=o.bitrate_bps;c=o.recoveryCount;
    end
end
function testEqualityAndInterruption(tc)
    l=[0;1;2;3];
    o=bitrateFirstStep(1,2,1,l,3);
    verifyEqual(tc,o.bitrate_bps,1);verifyEqual(tc,o.recoveryCount,0);
    o=bitrateFirstStep(1,2,3,l,3);
    verifyEqual(tc,o.bitrate_bps,2);verifyEqual(tc,o.recoveryCount,0);
    o=bitrateFirstStep(3,2,2-eps(2),l,3);
    verifyEqual(tc,o.bitrate_bps,1);verifyEqual(tc,o.recoveryCount,0);
    verifyEqual(tc,bitrateFirstStep(1,2,NaN,l,3).status,"UNKNOWN");
    verifyEqual(tc,bitrateFirstStep(1,2,0,l,3).status,"SUSPEND");
end
function testExhaustiveBudgetAndRecoveryBounds(tc)
    l=[0;1;2;3];
    for b=l'
        for c=0:2
            for budget=[0 .5 1 1.5 2 2.5 3 100]
                o=bitrateFirstStep(b,c,budget,l,3);
                verifyTrue(tc,ismember(o.bitrate_bps,l));
                verifyLessThanOrEqual(tc,o.bitrate_bps,budget);
                verifyLessThan(tc,o.recoveryCount,3);
                if o.bitrate_bps>b
                    verifyEqual(tc,c,2);verifyEqual(tc,o.bitrate_bps,b+1);
                end
            end
        end
    end
end
function testInvalidInputs(tc)
    base={1,0,2,[0;1;2],3};
    for i=1:5
        for bad={Inf,-Inf,1i,[],true,single(1),"1"}
            a=base;a{i}=bad{1};
            verifyError(tc,@()bitrateFirstStep(a{:}),'week12:InvalidInput');
        end
    end
    for a={{.5,0,2,[0;1;2],3},{1,-1,2,[0;1;2],3}, ...
            {1,3,2,[0;1;2],3},{1,.5,2,[0;1;2],3}, ...
            {1,0,-1,[0;1;2],3},{1,0,2,[0;1;1],3}, ...
            {1,0,2,[0 1 2],3},{1,0,2,[1;2],3}, ...
            {1,0,2,[0;NaN;1],3},{1,0,2,[0;1],1}, ...
            {1,0,2,[0;1],2.5},{1,0,2,[0;1],NaN}, ...
            {1,0,2,[0;1],flintmax*2},{NaN,0,2,[0;1],3}}
        verifyError(tc,@()bitrateFirstStep(a{1}{:}),'week12:InvalidInput');
    end
end
