function tests=test_twin_v7_2
% Twin V7.2: LiteBeam pattern floor from the datasheet plots (17 dB) and
% the queueing-delay summaries.
    tests=functiontests(localfunctions);
end

function setupOnce(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(fullfile(root,'experiments'));
    cfg=jsondecode(fileread(fullfile(root,'config','week13_interaction_design.json')));
    cfg.week12=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
    lqe=jsondecode(fileread(fullfile(root,'config','week10_lqe_design.json')));
    a=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v7_1.json'))); a.lqe=lqe;
    b=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v7_2.json'))); b.lqe=lqe;
    tc.TestData.cfg=cfg; tc.TestData.v71=a; tc.TestData.v72=b;
    o=rmfield(b.nominal,'class'); o.predictor="hold"; o.outageStart_s=30; o.outageDuration_s=10;
    tc.TestData.opt=o; tc.TestData.orbit=twinTrack(b,"SYN_orbit","",120);
end

function testOnlyTheVideoFloorChanges(tc)
    d=tc.TestData; a=d.v71; b=d.v72;
    verifyEqual(tc,b.overrides.video.groundPattern.maxAtten_dB,17);
    bo=b.overrides; bo.video=rmfield(bo.video,'groundPattern');
    verifyEqual(tc,bo,a.overrides);
    for f=setdiff(fieldnames(a),{'designID','status','scope','overrides'})'
        verifyEqual(tc,b.(f{1}),a.(f{1}),f{1});
    end
    c=twinDesignOverrides(d.cfg,b);
    verifyEqual(tc,c.video.groundPattern.maxAtten_dB,17);
    verifyEqual(tc,c.telemetry.groundPattern.maxAtten_dB,13);        % V4 value kept
end

function testFloorCapsTheVideoAttenuation(tc)
    % a 10 s hold on the orbit swings the dish off the UAV: the video
    % attenuation reaches but never exceeds the new floor
    d=tc.TestData; c=twinDesignOverrides(d.cfg,d.v72);
    T=digitalTwinRun(d.orbit,c,d.v72,d.opt);
    att=T.timeline.videoAttenuation_dB;
    verifyLessThanOrEqual(tc,max(att),17+1e-9);
    verifyGreaterThan(tc,max(att),16.9);
end

function testDelaySummaries(tc)
    d=tc.TestData; c=twinDesignOverrides(d.cfg,d.v72);
    T=digitalTwinRun(d.orbit,c,d.v72,d.opt);
    s=T.summary;
    for f=["videoDelayFixedMax_s","videoDelayFixedP95_s","videoDelayAdaptiveMax_s","videoDelayAdaptiveP95_s"]
        verifyGreaterThanOrEqual(tc,s.(f),0,f);
    end
    verifyLessThanOrEqual(tc,s.videoDelayFixedP95_s,s.videoDelayFixedMax_s);
    % a full 7.2 Mbit buffer served at >= the lowest capacity bounds the wait
    verifyLessThan(tc,s.videoDelayAdaptiveMax_s,120);
    % +30 dB on the video link: queues build. The bit at the tail of a
    % queue Q waits at least Q / (largest service rate), less one 0.1 s
    % segment of resolution
    tw=d.v72; tw.channel.video.extraLoss_dB=30;
    U=digitalTwinRun(d.orbit,c,tw,d.opt); L=U.timeline; muMax=max(L.capacity_bps);
    for q=["fixed","adaptive"]
        Q=max(L.(q+"Queue_bits"));
        verifyGreaterThan(tc,Q,0,q);
        m=U.summary.("videoDelay"+upper(extractBefore(q,2))+extractAfter(q,1)+"Max_s");
        verifyGreaterThanOrEqual(tc,m,Q/muMax-0.1,q);
    end
end
