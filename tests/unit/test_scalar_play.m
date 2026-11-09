function tests=test_scalar_play
    tests=functiontests(localfunctions);
end
function testFrozenHandSequenceAndMirror(tc)
    x=[0 1 2 3 5 4 3 1 -1 -4 -4]; y=[0 0 0 1 3 3 3 3 1 -2 -2];
    for direction=[-1 1]
        s=initializeScalarPlay(0,0,2);
        for i=1:numel(x)
            s=advanceScalarPlay(s,direction*x(i));
            verifyEqual(tc,s.output_deg,direction*y(i),'AbsTol',1e-12);
            verifyLessThanOrEqual(tc,abs(s.motor_deg-s.output_deg),2);
        end
    end
end
function testFractionalBoundaryLargeJumpAndZeroWidth(tc)
    s=initializeScalarPlay(0,0.25,0.25);
    s=advanceScalarPlay(s,0); verifyEqual(tc,s.output_deg,0.25);
    s=advanceScalarPlay(s,0.5); verifyEqual(tc,s.output_deg,0.25);
    s=advanceScalarPlay(s,100); verifyEqual(tc,s.output_deg,99.75);
    s=advanceScalarPlay(s,-100); verifyEqual(tc,s.output_deg,-99.75);
    s=initializeScalarPlay(0,0,0);
    for x=[0 1 -3 2.25 2.25]
        s=advanceScalarPlay(s,x); verifyEqual(tc,s.output_deg,x);
    end
end
function testMonotoneSubdivisionAndPersistentReversal(tc)
    a=initializeScalarPlay(0,0,2); b=a;
    a=advanceScalarPlay(a,10);
    for x=0:0.25:10, b=advanceScalarPlay(b,x); end
    verifyEqual(tc,a,b);
    for x=[9 8 7 6], b=advanceScalarPlay(b,x); verifyEqual(tc,b.output_deg,8); end
    b=advanceScalarPlay(b,5); verifyEqual(tc,b.output_deg,7);
end
function testDecimalProjectionEndpointAcceptedWithoutWidenedTolerance(tc)
    % abs(x-y)>b can reject a freshly projected upper endpoint by roundoff.
    s=initializeScalarPlay(0.4,0.4,0.1);
    s=advanceScalarPlay(s,0.2);
    verifyEqual(tc,s.output_deg,0.2+0.1);
    verifyGreaterThan(tc,s.output_deg-s.motor_deg,s.halfWidth_deg);
    % Validate against the computed interval endpoints instead, no tolerance.
    s=advanceScalarPlay(s,0.2); verifyEqual(tc,s.output_deg,0.2+0.1);
end
function testInvalidScalarAndState(tc)
    bad={NaN,Inf,-Inf,1i,[0 1],single(0),'0'};
    for i=1:numel(bad)
        v=bad{i};
        verifyError(tc,@()initializeScalarPlay(v,0,2),'tracker:InvalidPlay');
        verifyError(tc,@()initializeScalarPlay(0,v,2),'tracker:InvalidPlay');
        verifyError(tc,@()initializeScalarPlay(0,0,v),'tracker:InvalidPlay');
        verifyError(tc,@()advanceScalarPlay(initializeScalarPlay(0,0,2),v),'tracker:InvalidPlay');
    end
    verifyError(tc,@()initializeScalarPlay(0,0,-1),'tracker:InvalidPlay');
    verifyError(tc,@()initializeScalarPlay(0,3,2),'tracker:InvalidPlay');
    verifyError(tc,@()initializeScalarPlay(realmax,realmax,realmax),'tracker:InvalidPlay');
    verifyError(tc,@()advanceScalarPlay(struct(),0),'tracker:InvalidPlay');
    s=initializeScalarPlay(0,0,2); s.output_deg=4;
    verifyError(tc,@()advanceScalarPlay(s,0),'tracker:InvalidPlay');
end
