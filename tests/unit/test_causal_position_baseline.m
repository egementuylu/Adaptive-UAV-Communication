function tests=test_causal_position_baseline
    tests=functiontests(localfunctions);
end
function testFrozenHandCase(tc)
    t=[0;1;2]; z=[1000+10*t,200+0*t,100+0*t];
    r=causalPositionBaseline(t,t+0.25,z,[0.2;0.25;1.24;1.25;1.4]);
    verifyTrue(tc,all(isnan(r.cvEnu_m(1,:))));
    verifyEqual(tc,r.available,[false;true;true;true;true]);
    verifyEqual(tc,r.velocityInitialized,[false;false;false;true;true]);
    verifyEqual(tc,r.latestObservationIndex,[0;1;1;2;2]);
    verifyEqual(tc,r.heldEnu_m(2:end,1),[1000;1000;1010;1010]);
    verifyEqual(tc,r.cvEnu_m(2:end,:),[1000 200 100;1000 200 100;1012.5 200 100;1014 200 100],'AbsTol',1e-12);
    verifyEqual(tc,r.positionAge_s(2:end),[0.25;1.24;0.25;0.4],'AbsTol',1e-12);
end
function testIrregularMeasurementClockAndDropout(tc)
    t=[0;2;5]; z=[100+3*t,-2*t,10+0*t]; d=[0;1;3;4;7;8;20];
    r=causalPositionBaseline(t,[1;4;8],z,d);
    verifyEqual(tc,r.latestObservationIndex,[0;1;1;2;2;3;3]);
    verifyEqual(tc,r.cvEnu_m(4:end,:),[112 -8 10;121 -14 10;124 -16 10;160 -40 10],'AbsTol',1e-12);
    verifyEqual(tc,r.positionAge_s(end),15);
    verifyEqual(tc,r.heldEnu_m(end,:),[115 -10 10]);
end
function testStationaryAndEmpty(tc)
    r=causalPositionBaseline([0;1],[0;2],repmat([3 4 5],2,1),[0;2;20]);
    verifyEqual(tc,r.cvEnu_m,repmat([3 4 5],3,1));
    r=causalPositionBaseline(zeros(0,1),zeros(0,1),zeros(0,3),[0;1]);
    verifyFalse(tc,any(r.available)); verifyTrue(tc,all(isnan(r.positionAge_s)));
    r=causalPositionBaseline(0,0,[3 4 5],zeros(0,1));
    verifySize(tc,r.cvEnu_m,[0 3]);
end
function testFutureMutationAndDecisionGrid(tc)
    t=[0;1;2]; a=[0.25;1.25;2.25]; z=[100+t,2*t,3*t]; d=[0.2;0.25;1.4];
    r=causalPositionBaseline(t,a,z,d); z(3,:)=[1e10 -1e8 100];
    verifyEqual(tc,causalPositionBaseline(t,a,z,d),r);
    fine=causalPositionBaseline(t,a,z,[0.2;0.22;0.25;1;1.4]);
    fields=fieldnames(r);
    for k=1:numel(fields)
        verifyEqual(tc,fine.(fields{k})([1 3 5],:),r.(fields{k}));
    end
end
function testRejectInvalidStreams(tc)
    f=@(t,a,z,d)causalPositionBaseline(t,a,z,d);
    cases={{[0;0],[0;1],zeros(2,3),1}, {[1;0],[1;2],zeros(2,3),2}, ...
        {[0;1],[2;1],zeros(2,3),2}, {1,0,zeros(1,3),2}, ...
        {0,0,[NaN 0 0],1}, {0,Inf,zeros(1,3),1}, ...
        {0,0,zeros(1,3),[1;1]}, {0,0,zeros(1,3),-1}, ...
        {[0 1],[0 1],zeros(2,3),2}, {0,0,zeros(3,1),1}, ...
        {0,0,zeros(1,3),NaN}, {0,0,zeros(1,3),1i}};
    for k=1:numel(cases), c=cases{k}; verifyError(tc,@()f(c{:}),'week09:InvalidInput'); end
    verifyError(tc,@()f([0;1],[0;1],[-realmax 0 0;realmax 0 0],2),'week09:DerivedOverflow');
end
