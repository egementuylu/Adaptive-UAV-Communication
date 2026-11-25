function tests=test_twin_v3
% Tests for W14-TWIN-V3 (CP W14 003): V2 is kept unchanged, the realistic
% hand operator ("legacy_manual") reduces EXACTLY to the ideal V2 operator
% when it can always see the UAV and does not wobble, and out of sight it
% aims on spoken directions only.
    tests=functiontests(localfunctions);
end

function setupOnce(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(fullfile(root,'experiments'));
    cfg=jsondecode(fileread(fullfile(root,'config','week13_interaction_design.json')));
    cfg.week12=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
    lqe=jsondecode(fileread(fullfile(root,'config','week10_lqe_design.json')));
    v2=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v2.json'))); v2.lqe=lqe;
    v3=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v3.json'))); v3.lqe=lqe;
    tc.TestData.cfg=cfg; tc.TestData.v2=v2; tc.TestData.v3=v3;
    o=rmfield(v3.nominal,'class'); o.predictor="hold"; o.outageStart_s=0; o.outageDuration_s=0;
    tc.TestData.opt=o;
    tc.TestData.far3=twinTrack(v3,"SYN_far3km","",120);
    tc.TestData.orbit=twinTrack(v3,"SYN_orbit","",120);
end

function sc=scenarios(d)
    sc=d.scenarios; if iscell(sc), sc=cellfun(@orderfields,sc); end
end

function testV2ScenariosAndInputsKept(tc)
    s2=scenarios(tc.TestData.v2); s3=scenarios(tc.TestData.v3);
    verifyEqual(tc,s3(1:numel(s2)),s2);                               % 13 unchanged
    verifyEqual(tc,string({s3(numel(s2)+1:end).configuration}),repmat("legacy_manual",1,3));
    verifyEqual(tc,tc.TestData.v3.timeline,[tc.TestData.v2.timeline;{'operatorMode'}]);
    for f=["nominal","telemetryLink","lqeInputs","windows","synthetic"]
        verifyEqual(tc,tc.TestData.v3.(f),tc.TestData.v2.(f),f);
    end
    c2=tc.TestData.v2.configurations; c3=tc.TestData.v3.configurations;
    verifyEqual(tc,c3.proposed,c2.proposed);
    verifyEqual(tc,rmfield(c3.legacy.options,{'pointingSource','pointingSourceClass'}),c2.legacy.options);
    verifyEqual(tc,rmfield(c3.legacy,'options'),rmfield(c2.legacy,'options'));
end

function testProposedTimelineSameUnderV2AndV3(tc)
    d=tc.TestData; o=d.opt; o.outageStart_s=30; o.outageDuration_s=10;
    A=digitalTwinRun(d.orbit,d.cfg,d.v2,o);
    B=digitalTwinRun(d.orbit,d.cfg,d.v3,o);
    verifyEqual(tc,B.timeline(:,1:end-1),A.timeline);
    verifyEqual(tc,unique(B.timeline.operatorMode),"TRACKER");
end

function testManualReducesToIdealOperator(tc)
    % always in sight + no wobble = the V2 "legacy" ideal operator, exactly
    d=tc.TestData;
    [c,t,o]=twinConfiguration(d.cfg,d.v3,"legacy",d.opt);
    L=digitalTwinRun(d.far3,c,t,o);
    [c,t,o]=twinConfiguration(d.cfg,d.v3,"legacy_manual",d.opt);
    o.operator.visualRange_m=1e9; o.operator.wobbleSigma_deg=0;
    M=digitalTwinRun(d.far3,c,t,o);
    verifyEqual(tc,M.timeline(:,1:end-1),L.timeline(:,1:end-1));
    verifyEqual(tc,unique(L.timeline.operatorMode),"EYE");
    verifyEqual(tc,unique(M.timeline.operatorMode),"EYE");
end

function testFar3kmIsCalloutsOnlyAndWorse(tc)
    % 3 km > 650 m: never seen; the dish follows spoken, quantised, 3 s old
    % directions plus wobble, so its pointing loss is larger than the ideal
    % operator's. The telemetry link (omni) is not affected at all.
    d=tc.TestData;
    [c,t,o]=twinConfiguration(d.cfg,d.v3,"legacy",d.opt); L=digitalTwinRun(d.far3,c,t,o);
    [c,t,o]=twinConfiguration(d.cfg,d.v3,"legacy_manual",d.opt); M=digitalTwinRun(d.far3,c,t,o);
    verifyEqual(tc,unique(M.timeline.operatorMode),"CALLOUT");
    verifyEqual(tc,M.summary.timeOperatorOutOfSight_s,120,'AbsTol',1e-9);
    verifyGreaterThan(tc,M.summary.videoPointingLossMean_dB,L.summary.videoPointingLossMean_dB);
    verifyEqual(tc,M.timeline.telemetryMargin_dB,L.timeline.telemetryMargin_dB,'AbsTol',1e-12);
    verifyEqual(tc,M.timeline.telemetryLqeState,L.timeline.telemetryLqeState);
    verifyLessThan(tc,M.summary.l0MaxError_dB,1e-9);
end

function testBaseCannotBeItself(tc)
    d=tc.TestData; v=d.v3; v.configurations.loop=struct('base','loop');
    verifyError(tc,@() twinConfiguration(d.cfg,v,"loop",d.opt),'week14:InvalidInput');
end
