function tests=test_twin_v7_3
% Twin V7.3 (CP TWIN 005): the old system's hand operator is calmer (wobble
% 2 deg / 4 s) and sometimes follows another aircraft (wrong-target spells).
    tests=functiontests(localfunctions);
end

function setupOnce(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(fullfile(root,'experiments'));
    cfg=jsondecode(fileread(fullfile(root,'config','week13_interaction_design.json')));
    cfg.week12=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
    lqe=jsondecode(fileread(fullfile(root,'config','week10_lqe_design.json')));
    a=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v7_2.json'))); a.lqe=lqe;
    b=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v7_3.json'))); b.lqe=lqe;
    tc.TestData.cfg=twinDesignOverrides(cfg,b); tc.TestData.v72=a; tc.TestData.v73=b;
    o=rmfield(b.nominal,'class'); o.predictor="hold"; o.outageStart_s=30; o.outageDuration_s=0;
    tc.TestData.opt=o; tc.TestData.orbit=twinTrack(b,"SYN_orbit","",120);
end

function op=baseOperator()
    op=struct('visualRange_m',650,'reactionLatency_s',1,'verbalLatency_s',3, ...
        'calloutInterval_s',3,'azQuant_deg',15,'elQuant_deg',5);
end

function tr=radialTrack(t,r)
    u=[cosd(3)*sind(37) cosd(3)*cosd(37) sind(3)];
    tr=struct('t_s',t,'E_m',r*u(1),'N_m',r*u(2),'U_m',r*u(3));
end

function testOnlyTheHandOperatorChanges(tc)
    d=tc.TestData; a=d.v72; b=d.v73;
    verifyEqual(tc,[b.configurations.legacy_manual.operator.wobbleSigma_deg b.configurations.legacy_manual.operator.wobbleTau_s],[2 4]);
    for f=setdiff(fieldnames(a),{'designID','status','scope','configurations'})'
        verifyEqual(tc,b.(f{1}),a.(f{1}),f{1});
    end
    verifyEqual(tc,b.configurations.proposed,a.configurations.proposed);
    verifyEqual(tc,b.configurations.legacy,a.configurations.legacy);
    ao=a.configurations.legacy_manual.operator; bo=b.configurations.legacy_manual.operator;
    for f=setdiff(fieldnames(ao),{'wobbleSigma_deg','wobbleTau_s','wobbleClass'})'
        verifyEqual(tc,bo.(f{1}),ao.(f{1}),f{1});
    end
end

function testNoConfusionKeepsTheV3Observations(tc)
    t=(0:0.2:30)'; tr=radialTrack(t,100*ones(size(t)));
    A=manualOperatorObservations(tr,baseOperator());
    op=baseOperator(); op.confusionRate_per_s=0;
    B=manualOperatorObservations(tr,op);
    verifyEqual(tc,rmfield(B,'confusion'),rmfield(A,'confusion'));
    verifyEmpty(tc,B.confusion);
end

function testWrongAircraftSpells(tc)
    % everything in sight; frequent spells; each spell turns the EYE
    % observations by its (dAz, dEl) and nothing else changes
    t=(0:0.2:120)'; tr=radialTrack(t,100*ones(size(t)));
    op=baseOperator(); op.confusionRate_per_s=0.1; op.confusionDuration_s=5;
    op.confusionAzMin_deg=15; op.confusionAzMax_deg=40; op.confusionElMax_deg=5; op.confusionSeed=11;
    M=manualOperatorObservations(tr,op);
    E=M.confusion; verifyNotEmpty(tc,E);
    verifyEqual(tc,E(:,2)-E(:,1),5*ones(size(E,1),1),'AbsTol',1e-12);
    verifyTrue(tc,all(abs(E(:,3))>=15 & abs(E(:,3))<=40 & abs(E(:,4))<=5));
    P=M.positionEnu_m; az=atan2d(P(:,1),P(:,2)); el=asind(P(:,3)./vecnorm(P,2,2));
    for k=1:numel(M.measurementTime_s)
        m=M.measurementTime_s(k); e=find(m>=E(:,1) & m<E(:,2),1,'last');
        if isempty(e)
            verifyEqual(tc,M.source(k),1); verifyEqual(tc,az(k),37,'AbsTol',1e-9);
        else
            verifyEqual(tc,M.source(k),3);
            verifyEqual(tc,mod(az(k)-37-E(e,3)+180,360)-180,0,'AbsTol',1e-9);
            verifyEqual(tc,el(k),min(89,max(0,3+E(e,4))),'AbsTol',1e-9);
        end
    end
    verifyEqual(tc,M.arrivalTime_s,M.measurementTime_s+1,'AbsTol',1e-12);   % eye latency
    N=manualOperatorObservations(tr,op); verifyEqual(tc,N,M);                 % reproducible
end

function testCalloutsAreNeverConfused(tc)
    t=(0:0.2:60)'; tr=radialTrack(t,1000*ones(size(t)));                     % never seen
    op=baseOperator(); op.confusionRate_per_s=1; op.confusionDuration_s=5;
    op.confusionAzMin_deg=15; op.confusionAzMax_deg=40; op.confusionElMax_deg=5; op.confusionSeed=3;
    M=manualOperatorObservations(tr,op);
    verifyTrue(tc,all(M.source==2)); verifyEmpty(tc,M.confusion);
end

function testTwinShowsWrongTargetOnlyInSight(tc)
    d=tc.TestData; [c,tw,o]=twinConfiguration(d.cfg,d.v73,"legacy_manual",d.opt);
    o.operator.confusionRate_per_s=0.1;                     % make spells certain in this test
    T=digitalTwinRun(d.orbit,c,tw,o);
    m=T.timeline.operatorMode;
    verifyTrue(tc,any(m=="WRONG_TARGET"));
    verifyTrue(tc,all(T.timeline.range_m(m=="WRONG_TARGET")<=o.operator.visualRange_m));
    verifyGreaterThan(tc,T.summary.operatorWrongTargetEvents,0);
end

function testCalmerHand(tc)
    % same scenario, no spells: the V7.3 hand moves the dish more smoothly
    % (smaller second difference of the pan angle) than the V3 hand
    d=tc.TestData;
    [c,tw,o]=twinConfiguration(d.cfg,d.v73,"legacy_manual",d.opt); o.operator.confusionRate_per_s=0;
    B=digitalTwinRun(d.orbit,c,tw,o);
    [c,tw,o]=twinConfiguration(twinDesignOverrides(d.cfg,d.v72),d.v72,"legacy_manual",d.opt);
    A=digitalTwinRun(d.orbit,c,tw,o);
    rough=@(p)sqrt(mean(diff(unwrap(deg2rad(p)),2).^2));
    verifyLessThan(tc,rough(B.timeline.trackerPan_deg),rough(A.timeline.trackerPan_deg));
end

function testExplicitSpellV74(tc)
    % V7.4 demonstration: one explicit spell [start 10 s, 5 s, dAz 30, dEl 2]
    t=(0:0.2:30)'; tr=radialTrack(t,100*ones(size(t)));
    op=baseOperator(); op.confusionFixed=[10 5 30 2];
    M=manualOperatorObservations(tr,op);
    verifyEqual(tc,M.confusion,[10 15 30 2]);
    in=M.measurementTime_s>=10-1e-9 & M.measurementTime_s<15-1e-9;
    verifyTrue(tc,all(M.source(in)==3) && all(M.source(~in)==1));
    P=M.positionEnu_m(in,:); az=atan2d(P(:,1),P(:,2));
    verifyEqual(tc,az,67*ones(size(az)),'AbsTol',1e-9);              % 37 + 30
end

function testDemoScenarioV74(tc)
    % the demo configuration keeps every V7.3 operator value and adds the spell
    d=tc.TestData; root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    v=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v7_4.json')));
    v.lqe=d.v73.lqe;
    [~,~,o]=twinConfiguration(d.cfg,v,"legacy_manual_demo",d.opt);
    verifyEqual(tc,o.operator.visualRange_m,650);
    verifyEqual(tc,o.operator.wobbleTau_s,4);
    verifyEqual(tc,o.operator.confusionRate_per_s,0);
    [c,tw,o]=twinConfiguration(d.cfg,v,"legacy_manual_demo",d.opt);
    T=digitalTwinRun(d.orbit,c,tw,o);
    w=T.timeline.t_s(T.timeline.operatorMode=="WRONG_TARGET");
    verifyNotEmpty(tc,w);
    verifyGreaterThanOrEqual(tc,min(w),40); verifyLessThanOrEqual(tc,max(w),47);  % 40-45 s + 1 s reaction
    verifyEqual(tc,T.summary.operatorWrongTargetEvents,1);
end
