function tests=test_lqe_bitrate_controller
% CP TWIN 004 item 2e (W14-TWIN-V7): video bitrate decided from the radio's
% capacity report and the video LQE. Hand sequences for the controller,
% then the controller inside the twin.
    tests=functiontests(localfunctions);
end

function setupOnce(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(fullfile(root,'experiments'));
    cfg=jsondecode(fileread(fullfile(root,'config','week13_interaction_design.json')));
    cfg.week12=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
    lqe=jsondecode(fileread(fullfile(root,'config','week10_lqe_design.json')));
    v6=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v6.json'))); v6.lqe=lqe;
    v7=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v7.json'))); v7.lqe=lqe;
    v71=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v7_1.json'))); v71.lqe=lqe;
    tc.TestData.v71=v71;
    tc.TestData.cfg=twinDesignOverrides(cfg,v7); tc.TestData.v6=v6; tc.TestData.v7=v7;
    o=rmfield(v7.nominal,'class'); o.predictor="hold"; o.outageStart_s=30; o.outageDuration_s=10;
    tc.TestData.opt=o;
    tc.TestData.orbit=twinTrack(v7,"SYN_orbit","",120);
    % hand parameters: budget = capacity * 0.8 / 1.2 = capacity * 2/3
    tc.TestData.p=struct('ladder_bps',[0;5e5;1e6;2e6;3e6],'utilization',0.8,'wireExpansion',1.2, ...
        'target_bps',3e6,'initial_bps',3e6,'upMargin',0.15,'upHold_s',3,'holdDown_s',4, ...
        'staleAsBad_s',2,'encoderLag_s',1.5);
end

function r=reports(cap,state,valid)
    n=numel(cap); r=struct('arrival_s',(1:n)'+0.25,'capacity_bps',cap(:), ...
        'lqeState',string(state(:)),'lqeValid',logical(valid(:)));
end

function testDownIsImmediateAndLagged(tc)
    % 6 Mbit/s -> budget 4 Mbit/s (rate stays at the 3 Mbit/s target); 2.4 Mbit/s -> budget
    % 1.6 -> rung 1 Mbit/s at once; the encoder applies it 1.5 s later
    d=lqeBitrateController(reports([6e6 2.4e6],["GOOD" "GOOD"],[1 1]),tc.TestData.p);
    verifyEqual(tc,d.rate_bps,[3e6;1e6]);
    verifyEqual(tc,d.action,["HOLD";"DOWN"]);
    verifyEqual(tc,d.budget_bps,[4e6;1.6e6],'AbsTol',1e-6);
    verifyEqual(tc,d.effectiveTime_s,[2.75;3.75],'AbsTol',1e-12);
end

function testUpNeedsMarginHoldAndHoldDown(tc)
    % down to 1 Mbit/s at t=1.25; then budget 4 Mbit/s every second.
    % next rung 2 Mbit/s needs budget >= 2.3 (ok); hold-down until 5.25;
    % up condition starts at 5.25, holds 3 s -> UP at 8.25 to 2 Mbit/s;
    % the next rung (3 Mbit/s, needs budget >= 3.45) must hold 3 s again:
    % condition from 9.25 -> UP at 12.25
    cap=[1.6e6 6e6*ones(1,11)];
    d=lqeBitrateController(reports(cap,repmat("GOOD",1,12),true(1,12)),tc.TestData.p);
    up=find(d.action=="UP");
    verifyEqual(tc,d.time_s(up),[8.25;12.25],'AbsTol',1e-12);
    verifyEqual(tc,d.rate_bps(up),[2e6;3e6]);
    verifyEqual(tc,d.rate_bps(2:7),1e6*ones(6,1));
end

function testUpMarginBlocksAClosePair(tc)
    % at 1 Mbit/s with budget 2.2 Mbit/s: 2.2 < 1.15 x 2 = 2.3 -> never up
    cap=[1.6e6 3.3e6*ones(1,11)];       % budget 2.2 Mbit/s
    d=lqeBitrateController(reports(cap,repmat("GOOD",1,12),true(1,12)),tc.TestData.p);
    verifyEqual(tc,d.rate_bps(2:end),1e6*ones(11,1));
end

function testLqeGate(tc)
    p=tc.TestData.p;
    % BAD caps the rate at the lowest non-zero rung even with a big budget
    d=lqeBitrateController(reports([6e6 6e6],["BAD" "BAD"],[1 1]),p);
    verifyEqual(tc,d.rate_bps,[5e5;5e5]);
    % MARGINAL allows no up step (only hold or down)
    cap=[1.6e6 6e6*ones(1,9)];
    d=lqeBitrateController(reports(cap,["GOOD" repmat("MARGINAL",1,9)],true(1,10)),p);
    verifyEqual(tc,d.rate_bps(2:end),1e6*ones(9,1));
    % an LQE that is not VALID counts as BAD only after staleAsBad_s
    d=lqeBitrateController(reports(6e6*ones(1,4),repmat("UNKNOWN",1,4),false(1,4)),p);
    verifyEqual(tc,d.gateState,["UNKNOWN";"UNKNOWN";"BAD";"BAD"]);
    verifyEqual(tc,d.rate_bps,[3e6;3e6;5e5;5e5]);
    % budget below the lowest non-zero rung: zero (suspension)
    d=lqeBitrateController(reports(6e5,"GOOD",1),p);          % budget 0.4 Mbit/s
    verifyEqual(tc,d.rate_bps,0);
end

function testNotBadGateAllowsRecoveryWhenMarginal(tc)
    % V7.1: the same MARGINAL sequence that keeps V7 at 1 Mbit/s recovers;
    % BAD still blocks and caps
    p=tc.TestData.p; p.upGate="NOT_BAD";
    cap=[1.6e6 6e6*ones(1,11)];
    d=lqeBitrateController(reports(cap,["GOOD" repmat("MARGINAL",1,11)],true(1,12)),p);
    verifyEqual(tc,d.time_s(d.action=="UP"),[8.25;12.25],'AbsTol',1e-12);
    d=lqeBitrateController(reports(cap,["GOOD" repmat("BAD",1,11)],true(1,12)),p);
    verifyEqual(tc,d.rate_bps(2:end),5e5*ones(11,1));
    d=lqeBitrateController(reports(cap,["GOOD" repmat("UNKNOWN",1,11)],false(1,12)),p);
    verifyEqual(tc,max(d.rate_bps(2:end)),1e6);                % stale after 2 s -> BAD
    p.upGate="ANY"; verifyError(tc,@()lqeBitrateController(reports(1e6,"GOOD",1),p),'twin7:InvalidInput');
end

function testV71ChangesOnlyTheGate(tc)
    d=tc.TestData; a=d.v7; b=d.v71;
    verifyEqual(tc,b.videoController.upGate,'NOT_BAD');
    c=rmfield(b.videoController,{'upGate','upGateClass'}); c.lqeGate=a.videoController.lqeGate;
    verifyEqual(tc,c,a.videoController);
    for f=setdiff(fieldnames(a),{'designID','status','scope','videoController'})'
        verifyEqual(tc,b.(f{1}),a.(f{1}),f{1});
    end
end

function testInvalidInputs(tc)
    p=tc.TestData.p;
    verifyError(tc,@()lqeBitrateController(reports(-1,"GOOD",1),p),'twin7:InvalidInput');
    verifyError(tc,@()lqeBitrateController(reports(1e6,"OK",1),p),'twin7:InvalidInput');
    q=p; q.ladder_bps=[5e5;1e6;3e6];
    verifyError(tc,@()lqeBitrateController(reports(1e6,"GOOD",1),q),'twin7:InvalidInput');
    verifyError(tc,@()lqeBitrateController(reports(1e6,"GOOD",1),rmfield(p,'encoderLag_s')),'twin7:InvalidInput');
end

function testV7KeepsV6(tc)
    d=tc.TestData;
    for f=["scenarios","configurations","nominal","telemetryLink","overrides","channel","telemetryLoop","timeline","windows","synthetic","lqeInputs"]
        verifyEqual(tc,d.v7.(f),d.v6.(f),f);
    end
end

function testTwinUsesTheController(tc)
    % in the twin: rates change only at decision + lag; pointing, powers and
    % the fixed stream equal V6; the video LQE uses radio-level inputs
    d=tc.TestData; tw=d.v7; tw.channel.video.extraLoss_dB=20;  % make the adapter work (V6: rate falls to 0)
    t6=d.v6; t6.channel.video.extraLoss_dB=20;
    A=digitalTwinRun(d.orbit,d.cfg,t6,d.opt);
    B=digitalTwinRun(d.orbit,d.cfg,tw,d.opt);
    for f=["trackerPan_deg","videoRxPower_dBm","capacity_bps","fixedQueue_bits","telemetryLqeState"]
        verifyEqual(tc,B.timeline.(f),A.timeline.(f),f);
    end
    T=B.timeline; ch=find(diff(T.adaptiveRate_bps)~=0);
    verifyNotEmpty(tc,ch);
    lag=tw.videoController.encoderLag_s; dl=d.cfg.week12.inherited.probeDelay_s;
    for i=ch'
        k=floor((T.t_s(i+1)-dl-lag)/tw.videoController.reportPeriod_s+1e-9);
        verifyTrue(tc,T.t_s(i)<k+dl+lag+1e-9 && k+dl+lag<=T.t_s(i+1)+1e-9,"change at row "+i);
    end
    r=B.videoReports;
    verifyEqual(tc,r.sentCount,10*ones(numel(r.sentCount),1));    % ten 0.1 s steps per report
    verifyTrue(tc,all(r.deliveredCount==round(r.deliveredCount)));
    verifyGreaterThan(tc,B.summary.adaptiveRateChanges,0);
    verifyTrue(tc,ismember(min(T.adaptiveRate_bps),d.cfg.week12.ladder_bps));
end

function testVideoLqeReachesBadUnderHeavyLoss(tc)
    % V5/V6 finding: the video LQE never reached BAD. With the rescaled
    % range and radio-level delivery it must, when the link fails
    % (score = 0.6 signal + 0.4 delivery: BAD needs the delivery to fall,
    % i.e. the capacity to drop to zero inside a report second)
    d=tc.TestData; tw=d.v7; tw.channel.video.extraLoss_dB=70;
    B=digitalTwinRun(d.orbit,d.cfg,tw,d.opt);
    verifyGreaterThan(tc,B.summary.videoLqeBadShare,0.5);
    verifyLessThanOrEqual(tc,max(B.timeline.adaptiveRate_bps(B.timeline.t_s>20)),5e5);
end
