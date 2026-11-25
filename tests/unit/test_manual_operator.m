function tests=test_manual_operator
% Tests for the hand-operator model of the old system (CP W14 003):
% manualOperatorObservations (eye / spoken directions / stale rule) and
% gaussMarkovWobble (statistics). Expected values are hand calculations.
    tests=functiontests(localfunctions);
end

function op=baseOperator()
    op=struct('visualRange_m',650,'reactionLatency_s',1,'verbalLatency_s',3, ...
        'calloutInterval_s',3,'azQuant_deg',15,'elQuant_deg',5);
end

function tr=radialTrack(t,r)
% UAV on a fixed direction az 37 deg, el 3 deg at range r(t)
    u=[cosd(3)*sind(37) cosd(3)*cosd(37) sind(3)];
    tr=struct('t_s',t,'E_m',r*u(1),'N_m',r*u(2),'U_m',r*u(3));
end

function testAllVisibleIsEyeOnEveryFix(tc)
    t=(0:0.2:10)'; tr=radialTrack(t,100*ones(size(t)));
    M=manualOperatorObservations(tr,baseOperator());
    verifyTrue(tc,all(M.visible));
    verifyEqual(tc,M.measurementTime_s,t);
    verifyEqual(tc,M.arrivalTime_s,t+1,'AbsTol',1e-12);
    verifyEqual(tc,M.source,ones(size(t)));
    verifyEqual(tc,M.positionEnu_m,[tr.E_m tr.N_m tr.U_m]);   % eye = true position
end

function testOutOfSightGivesQuantisedCallouts(tc)
    % 100 m (seen) for t<5, 1000 m (not seen) for 5<=t<15, 100 m again.
    % Callouts at 5, 8, 11, 14 s (every 3 s until seen again at 15 s),
    % arriving 3 s later: 8, 11, 14, 17 s. The eye fix at 15 s arrives at
    % 16 s, so the 14 s callout (arrives 17 s) is stale and dropped.
    % Spoken direction: az 37 -> 30 deg (15 deg steps), el 3 -> 5 deg.
    t=(0:0.2:20)'; r=100+900*(t>=5-1e-9 & t<15-1e-9);
    M=manualOperatorObservations(radialTrack(t,r),baseOperator());
    verifyEqual(tc,M.visible,r<=650);
    c=M.source==2;
    verifyEqual(tc,M.measurementTime_s(c),[5;8;11],'AbsTol',1e-9);
    verifyEqual(tc,M.arrivalTime_s(c),[8;11;14],'AbsTol',1e-9);
    q=1000*[cosd(5)*sind(30) cosd(5)*cosd(30) sind(5)];
    verifyEqual(tc,M.positionEnu_m(c,:),repmat(q,3,1),'AbsTol',1e-9);
    verifyEqual(tc,nnz(M.source==1),25+26);                    % fixes 0..4.8 and 15..20
    verifyTrue(tc,all(diff(M.arrivalTime_s)>0) && all(diff(M.measurementTime_s)>0));
end

function testNeverSeenIsCalloutsOnly(tc)
    t=(0:0.2:30)'; M=manualOperatorObservations(radialTrack(t,3000*ones(size(t))),baseOperator());
    verifyFalse(tc,any(M.visible));
    verifyEqual(tc,M.source,2*ones(10,1));                     % 0,3,...,27 s
    verifyEqual(tc,M.measurementTime_s,(0:3:27)','AbsTol',1e-9);
end

function testInvalidInputs(tc)
    t=(0:0.2:2)'; tr=radialTrack(t,100*ones(size(t)));
    op=baseOperator(); op.calloutInterval_s=0;
    verifyError(tc,@() manualOperatorObservations(tr,op),'operator:InvalidInput');
    op=baseOperator(); op=rmfield(op,'verbalLatency_s');
    verifyError(tc,@() manualOperatorObservations(tr,op),'operator:InvalidInput');
end

function testWobbleStatistics(tc)
    % stationary Gauss-Markov: std = sigma, lag-1 correlation = exp(-dt/tau)
    t=(0:0.2:0.2*(200000-1))';
    e=gaussMarkovWobble(t,4,1,RandStream('mt19937ar','Seed',7));
    verifyEqual(tc,std(e),4,'RelTol',0.03);
    verifyEqual(tc,mean(e),0,'AbsTol',0.1);
    c=corrcoef(e(1:end-1),e(2:end));
    verifyEqual(tc,c(1,2),exp(-0.2),'AbsTol',0.01);
end

function testWobbleReproducibleAndZero(tc)
    t=(0:0.2:10)';
    a=gaussMarkovWobble(t,4,1,RandStream('mt19937ar','Seed',3));
    b=gaussMarkovWobble(t,4,1,RandStream('mt19937ar','Seed',3));
    verifyEqual(tc,a,b);
    verifyEqual(tc,gaussMarkovWobble(t,0,1,RandStream('mt19937ar','Seed',3)),zeros(size(t)));
    verifyError(tc,@() gaussMarkovWobble(t,4,0,RandStream('mt19937ar')),'operator:InvalidInput');
end
