function tests=test_video_service_queue
    tests=functiontests(localfunctions);
end
function testProbeHandFreshEqualityAndNoFallback(tc)
    s=samples;d=[0;1.25;2;2.25;3;3.01;3.25;4.25];
    o=estimateVideoService(s,d,2,1.5);
    verifyEqual(tc,o.latestIndex,[0;1;1;2;2;2;3;4]);
    verifyEqual(tc,o.available,[false;true;true;false;false;false;true;true]);
    verifyEqual(tc,o.capacity_bps([2 3 7 8]),[8;8;0;6]);
    verifyTrue(tc,all(isnan(o.capacity_bps([1 4 5 6]))));
    o=estimateVideoService(oneProbe(1,1.25,8),[2.75;2.7501],2,1.5);
    verifyEqual(tc,o.available,[true;false]);
    o=estimateVideoService(oneProbe(1,1.25,8),[3;3.0001],2,10);
    verifyEqual(tc,o.available,[true;false]);
end
function testProbeFutureGridIsolationAndEmpty(tc)
    s=samples;a=estimateVideoService(s,[0;1.25;2;3.25],2,1.5);
    s.served_bits(4)=1e8;s.saturated(4)=false;
    verifyEqual(tc,estimateVideoService(s,[0;1.25;2;3.25],2,1.5),a);
    z=estimateVideoService(s,[0;1;1.25;2;3;3.25],2,1.5);
    for f=fieldnames(a)',verifyEqual(tc,z.(f{1})([1 3 4 6]),a.(f{1}));end
    empty=struct('intervalStart_s',zeros(0,1),'metricTime_s',zeros(0,1), ...
        'arrivalTime_s',zeros(0,1),'served_bits',zeros(0,1),'saturated',false(0,1));
    z=estimateVideoService(empty,[0;1],2,1);verifyFalse(tc,any(z.available));
    verifySize(tc,estimateVideoService(s,zeros(0,1),2,1).available,[0 1]);
end
function testProbeRejectsUnqualifiedAndMalformed(tc)
    s=oneProbe(1,1.25,8);s.saturated=false;
    verifyFalse(tc,estimateVideoService(s,1.25,2,1).available);
    for f={'metricTime_s','arrivalTime_s','intervalStart_s','served_bits'}
        z=s;z.(f{1})=Inf;verifyError(tc,@()estimateVideoService(z,1.25,2,1),'week11:InvalidInput');
    end
    for name={'overlap','duplicate','future','negative','overflow'}
        z=samples;
        switch name{1}
            case 'overlap',z.intervalStart_s(2)=0;
            case 'duplicate',z.arrivalTime_s(2)=z.arrivalTime_s(1);
            case 'future',z.arrivalTime_s(1)=0;
            case 'negative',z.served_bits(1)=-1;
            case 'overflow',z.metricTime_s(1)=realmin;z.served_bits(1)=realmax;
        end
        verifyError(tc,@()estimateVideoService(z,1.25,2,1),'week11:InvalidInput');
    end
    verifyError(tc,@()estimateVideoService(s,[1;1],2,1),'week11:InvalidInput');
    verifyError(tc,@()estimateVideoService(s,1,0,1),'week11:InvalidInput');
end
function testQueueHandConservationAndClearance(tc)
    q=fixedVideoQueue([0;1;2;3],[5;5;0],[0;2;10],6,0);
    verifyEqual(tc,q.queueStart_bits,[0;5;4]);verifyEqual(tc,q.admitted_bits,[5;1;0]);
    verifyEqual(tc,q.dropped_bits,[0;4;0]);verifyEqual(tc,q.served_bits,[0;2;4]);
    verifyEqual(tc,q.queueEnd_bits,[5;4;0]);verifyEqual(tc,q.clearanceTime_s,[Inf;2;0]);
    verifyEqual(tc,q.queueStart_bits+q.arrived_bits,q.dropped_bits+q.served_bits+q.queueEnd_bits);
    q=fixedVideoQueue([0;.5;2],[2;4],[4;2],10,1);
    verifyEqual(tc,q.arrived_bits,[1;6]);verifyEqual(tc,q.served_bits,[2;3]);
    verifyEqual(tc,q.queueEnd_bits,[0;3]);
end
function testQueueZeroBufferEmptyAndFrozenOrder(tc)
    q=fixedVideoQueue([0;1],3,10,0,0);
    verifyEqual(tc,q.dropped_bits,3);verifyEqual(tc,q.served_bits,0);
    q=fixedVideoQueue(0,zeros(0,1),zeros(0,1),1,1);verifySize(tc,q.queueEnd_bits,[0 1]);
    a=fixedVideoQueue([0;1],10,10,5,0);
    verifyEqual(tc,a.dropped_bits,5); % discrete arrival-first,not continuous fluid
end
function testQueueInvalidAndOverflow(tc)
    for x={{[0;0],1,1,1,0},{[0;1],NaN,1,1,0},{[0;1],1,NaN,1,0}, ...
            {[0;1],1,-1,1,0},{[0;1],1,1,1,2},{[0;2],realmax,1,1,0}, ...
            {[0;1],[1 2],1,1,0},{[0;1],1,1,Inf,0}}
        verifyError(tc,@()fixedVideoQueue(x{1}{:}),'week11:InvalidInput');
    end
end
function s=samples
    s=struct('intervalStart_s',[0;1;2;3],'metricTime_s',[1;2;3;4], ...
        'arrivalTime_s',[1.25;2.25;3.25;4.25],'served_bits',[8;NaN;0;6],'saturated',true(4,1));
end
function s=oneProbe(t,a,b)
    s=struct('intervalStart_s',0,'metricTime_s',t,'arrivalTime_s',a,'served_bits',b,'saturated',true);
end
