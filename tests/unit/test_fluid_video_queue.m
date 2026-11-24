function tests=test_fluid_video_queue
% Tests for fluidVideoQueue (exact reference) and convergence of the Week11
% discrete queue to it. Hand values worked out in the comments.
    tests=functiontests(localfunctions);
end

function testHandFillThenDrop(tc)
    % 3.6 Mbit/s in, 2 Mbit/s out for 5.3 s, buffer 7.2 Mbit, start empty.
    % growth 1.6 Mbit/s -> full after 7.2/1.6 = 4.5 s; drop 1.6*0.8 = 1.28 Mbit.
    % served = 2*5.3 = 10.6 Mbit; backlog = 7.2/2*4.5 + 7.2*0.8 = 21.96 Mbit*s.
    o=fluidVideoQueue([0;5.3],3.6e6,2e6,7.2e6,0);
    verifyEqual(tc,o.queueEnd_bits,7.2e6,'AbsTol',1e-6);
    verifyEqual(tc,o.dropped_bits,1.28e6,'AbsTol',1e-6);
    verifyEqual(tc,o.served_bits,10.6e6,'AbsTol',1e-6);
    verifyEqual(tc,o.backlog_bit_s,21.96e6,'AbsTol',1e-3);
    verifyEqual(tc,o.overload_s,5.3,'AbsTol',1e-12);
    verifyEqual(tc,o.peak_bits,7.2e6,'AbsTol',1e-6);
end

function testHandDrainThenIdle(tc)
    % start 7.2 Mbit, 3.6 in, 6 out for 5 s: drain 2.4 Mbit/s -> empty at 3 s.
    % served = 3.6*5 + 7.2 = 25.2 Mbit; backlog = 7.2/2*3 = 10.8 Mbit*s.
    o=fluidVideoQueue([0;5],3.6e6,6e6,7.2e6,7.2e6);
    verifyEqual(tc,o.queueEnd_bits,0,'AbsTol',1e-6);
    verifyEqual(tc,o.served_bits,25.2e6,'AbsTol',1e-6);
    verifyEqual(tc,o.dropped_bits,0);
    verifyEqual(tc,o.backlog_bit_s,10.8e6,'AbsTol',1e-3);
    verifyEqual(tc,o.overload_s,0);
end

function testEqualRatesAndZeroService(tc)
    o=fluidVideoQueue([0;2],1e6,1e6,5e6,3e6);          % balance: q constant
    verifyEqual(tc,[o.queueEnd_bits o.served_bits o.backlog_bit_s],[3e6 2e6 6e6]);
    o=fluidVideoQueue([0;4],1e6,0,2e6,0);              % outage: fill, then drop
    verifyEqual(tc,[o.queueEnd_bits o.served_bits o.dropped_bits],[2e6 0 2e6]);
end

function testConservationRandom(tc)
    % arrived = dropped + served + (end - start), every segment.
    rng(12,'twister');
    for trial=1:50
        n=randi(30); edges=[0;cumsum(0.01+rand(n,1)*3)];
        a=rand(n,1)*8e6; s=rand(n,1)*8e6; s(rand(n,1)<.2)=0;
        B=rand*1e7; q0=rand*B;
        o=fluidVideoQueue(edges,a,s,B,q0);
        lhs=o.arrived_bits; rhs=o.dropped_bits+o.served_bits+o.queueEnd_bits-o.queueStart_bits;
        verifyLessThanOrEqual(tc,abs(lhs-rhs),1e-6+1e-10*abs(lhs));
        verifyTrue(tc,all(o.queueEnd_bits>=-1e-6 & o.queueEnd_bits<=B+1e-6));
        verifyEqual(tc,o.queueStart_bits(2:end),o.queueEnd_bits(1:end-1));
    end
end

function testDiscreteQueueConvergesToFluid(tc)
    % Week11 discrete queue with steps 1 -> 0.001 s approaches the reference;
    % the 1 s step overstates the drop (the Week11 artifact).
    edges=[0;7.3;12.6;20]; lam=[3.6e6;3.6e6;3.6e6]; mu=[6e6;2e6;6e6];
    ref=fluidVideoQueue(edges,lam,mu,7.2e6,0);
    err=zeros(1,4); h=[1 .1 .01 .001];
    for k=1:4
        e=unique([(0:h(k):20)';edges]);                 % event edges inserted
        mid=(e(1:end-1)+e(2:end))/2;
        L=interp1(edges,[lam;lam(end)],mid,'previous');
        M=interp1(edges,[mu;mu(end)],mid,'previous');
        d=fixedVideoQueue(e,L,M,7.2e6,0);
        err(k)=abs(sum(d.dropped_bits)-sum(ref.dropped_bits));
    end
    verifyGreaterThan(tc,err(1),err(4));
    verifyLessThan(tc,err(4),1e-3*sum(ref.arrived_bits));
end

function testInvalidInputs(tc)
    verifyError(tc,@()fluidVideoQueue([0;1],-1,1,1,0),'week12:InvalidInput');
    verifyError(tc,@()fluidVideoQueue([1;0],1,1,1,0),'week12:InvalidInput');
    verifyError(tc,@()fluidVideoQueue([0;1],1,1,1,2),'week12:InvalidInput');
    verifyError(tc,@()fluidVideoQueue([0;1;2],1,1,1,0),'week12:InvalidInput');
    verifyError(tc,@()fluidVideoQueue([0;1],Inf,1,1,0),'week12:InvalidInput');
end
