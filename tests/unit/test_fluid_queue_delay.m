function tests=test_fluid_queue_delay
% Twin V7.2: FIFO waiting time of the fluid video queue (hand cases).
    tests=functiontests(localfunctions);
end

function testNoQueueNoDelay(tc)
    o=fluidQueueDelay((0:3)',[1;1;1],[1;1;1]);
    verifyEqual(tc,o.delay_s,[0;0;0]); verifyEqual(tc,[o.max_s o.p95_s o.censored_bits],[0 0 0]);
end

function testBacklogOfOneSecond(tc)
    % 2 bit/s accepted for 1 s, served at 1 bit/s for 3 s: the last bit
    % accepted at t=1 is served at t=2 -> 1 s
    o=fluidQueueDelay((0:3)',[2;0;0],[1;1;0]);
    verifyEqual(tc,o.delay_s(1),1,'AbsTol',1e-12);
    verifyTrue(tc,all(isnan(o.delay_s(2:3))));
    verifyEqual(tc,o.max_s,1,'AbsTol',1e-12);
end

function testLinearInsideASegment(tc)
    % 3 bits accepted in [0,1); 1 bit served in [0,1), 2 in [1,2):
    % bit 3 leaves at 1 + (3-1)/2*1 = 2 -> delay 1 s
    o=fluidQueueDelay((0:2)',[3;0],[1;2]);
    verifyEqual(tc,o.delay_s(1),1,'AbsTol',1e-12);
end

function testCensoredAndWeightedP95(tc)
    % 19 segments without delay (1 bit each) and one heavy segment (1 bit)
    % with a 2 s wait: P95 by bits stays 0, max is 2
    e=(0:22)'; acc=[ones(19,1);1;0;0]; srv=[ones(19,1);0;0;1];
    o=fluidQueueDelay(e,acc,srv);
    verifyEqual(tc,o.max_s,2,'AbsTol',1e-12); verifyEqual(tc,o.p95_s,0);
    o=fluidQueueDelay((0:2)',[2;0],[1;0]);                 % one bit never served
    verifyEqual(tc,o.censored_bits,1); verifyTrue(tc,isnan(o.delay_s(1)));
end

function testInvalid(tc)
    verifyError(tc,@()fluidQueueDelay((0:1)',1,2),'twin7:InvalidInput');
    verifyError(tc,@()fluidQueueDelay([0;0],1,1),'twin7:InvalidInput');
end
