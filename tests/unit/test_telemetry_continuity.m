function tests=test_telemetry_continuity
    tests=functiontests(localfunctions);
end
function testHandEqualityStalenessAndRecovery(tc)
    d=[0;.25;1.25;1.5;1.5001;3;4;4.01];
    r=telemetryContinuity([.25;.5;3],d,1);
    verifyEqual(tc,r.hasReception,[false;true;true;true;true;true;true;true]);
    verifyEqual(tc,r.latestReceptionIndex,[0;1;2;2;2;3;3;3]);
    verifyEqual(tc,r.receiveAge_s(2:end),[0;.75;1;1.0001;0;1;1.01],'AbsTol',1e-12);
    verifyEqual(tc,r.state,["UNAVAILABLE";"FRESH";"FRESH";"FRESH";"STALE";"FRESH";"FRESH";"STALE"]);
    verifyTrue(tc,isnan(r.receiveAge_s(1))); verifyFalse(tc,r.isFresh(1));
end
function testNoReceptionAndNoDecisions(tc)
    r=telemetryContinuity(zeros(0,1),[0;1;10],1);
    verifyFalse(tc,any(r.hasReception)); verifyTrue(tc,all(isnan(r.latestReceiveTime_s)));
    verifyEqual(tc,r.state,repmat("UNAVAILABLE",3,1));
    r=telemetryContinuity([0;1],zeros(0,1),.5); verifySize(tc,r.state,[0 1]);
end
function testFutureGridAndLinkIsolation(tc)
    a=telemetryContinuity([.25;1;3],[0;.25;.5;1.5],.5);
    verifyEqual(tc,telemetryContinuity([.25;1;100],[0;.25;.5;1.5],.5),a);
    b=telemetryContinuity([.25;1;3],[0;.1;.25;.5;1;1.5],.5);
    for f=fieldnames(a)'
        verifyEqual(tc,b.(f{1})([1 3 4 6],:),a.(f{1}));
    end
    telemetryContinuity([0;.1;.2],[0;.25;1],.1); % unrelated stream/state cannot mutate first result
    verifyEqual(tc,telemetryContinuity([.25;1;3],[0;.25;.5;1.5],.5),a);
end
function testRejectMalformedThresholdAndClocks(tc)
    for bad={-1,0,Inf,NaN,1i,[1 2],single(1)}
        verifyError(tc,@()telemetryContinuity(0,0,bad{1}),'week10:InvalidThreshold');
    end
    for bad={[-1;1],[0;0],[1;0],[0;Inf],[NaN;1],[0 1],single([0;1]),1i}
        verifyError(tc,@()telemetryContinuity(bad{1},0,1),'week10:InvalidTime');
        verifyError(tc,@()telemetryContinuity(0,bad{1},1),'week10:InvalidTime');
    end
end
