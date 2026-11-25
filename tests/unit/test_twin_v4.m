function tests=test_twin_v4
% Tests for W14-TWIN-V4 (CP TWIN 004 Stage 1): V3 scenarios and system
% configurations are kept, and three inherited inputs are corrected for
% every configuration through twinDesignOverrides:
%   1a  video PHY rates for ONE spatial stream (Bullet AC: one connector)
%   1b  ground Yagi pattern floor = datasheet F/B lower bound (13 dB)
%   1c  keyhole pan-hold at the tilt limit (80 deg; closes CP-L1-002)
    tests=functiontests(localfunctions);
end

function setupOnce(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(fullfile(root,'experiments'));
    cfg=jsondecode(fileread(fullfile(root,'config','week13_interaction_design.json')));
    cfg.week12=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
    lqe=jsondecode(fileread(fullfile(root,'config','week10_lqe_design.json')));
    v3=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v3.json'))); v3.lqe=lqe;
    v4=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v4.json'))); v4.lqe=lqe;
    tc.TestData.cfg=cfg; tc.TestData.v3=v3; tc.TestData.v4=v4;
    o=rmfield(v4.nominal,'class'); o.predictor="hold"; o.outageStart_s=0; o.outageDuration_s=0;
    tc.TestData.opt=o;
end

function sc=scenarios(d)
    sc=d.scenarios; if iscell(sc), sc=cellfun(@orderfields,sc); end
end

function testV3ScenariosAndConfigurationsKept(tc)
    d=tc.TestData;
    verifyEqual(tc,scenarios(d.v4),scenarios(d.v3));
    for f=["nominal","telemetryLink","lqeInputs","windows","synthetic","timeline","configurations","inherits"]
        verifyEqual(tc,d.v4.(f),d.v3.(f),f);
    end
    verifyEqual(tc,string(d.v4.designID),"W14-TWIN-V4");
    verifyFalse(tc,isfield(d.v3,'overrides'));
end

function testDesignsWithoutOverridesAreUnchanged(tc)
    d=tc.TestData;
    verifyEqual(tc,twinDesignOverrides(d.cfg,d.v3),d.cfg);
end

function testStage1ValuesApplied(tc)
    d=tc.TestData; c=twinDesignOverrides(d.cfg,d.v4);
    % 1a: 802.11ac VHT MCS0..8, 10 MHz, 1 SS = half of the 20 MHz 1 SS table
    verifyEqual(tc,c.video.modulation.phyRate_bps,d.cfg.video.modulation.phyRate_bps/2);
    verifyEqual(tc,c.video.modulation.phyRate_bps([1 end]),[3.25e6;39e6]);
    verifyEqual(tc,c.video.modulation.sensitivity_dBm,d.cfg.video.modulation.sensitivity_dBm);
    % 1b: Yagi floor from the datasheet F/B ratio; the LiteBeam floor is unchanged
    verifyEqual(tc,c.telemetry.groundPattern.maxAtten_dB,13);
    verifyEqual(tc,c.video.groundPattern.maxAtten_dB,30);
    % 1c: keyhole pan-hold starts at the tilt limit
    verifyEqual(tc,c.tracker.keyholeElevation_deg,c.tracker.tiltMax_deg);
    verifyEqual(tc,c.tracker.keyholeElevation_deg,80);
    % nothing else changed
    verifyEqual(tc,rmfield(c.tracker,'keyholeElevation_deg'),rmfield(d.cfg.tracker,'keyholeElevation_deg'));
end

function testTopCapacityIsOneStream(tc)
    % hand calculation: 0.6 x 39 Mbit/s = 23.4 Mbit/s (was 46.8 with 2 SS)
    d=tc.TestData; c=twinDesignOverrides(d.cfg,d.v4); m=c.video.modulation;
    q=modulationCapacity(-40,struct('sensitivity_dBm',m.sensitivity_dBm(:),'phyRate_bps',m.phyRate_bps(:), ...
        'sensitivityOffset_dB',m.sensitivityOffset_dB,'macEfficiency',d.opt.macEfficiency));
    verifyEqual(tc,q.capacity_bps,23.4e6,'RelTol',1e-12);
    verifyEqual(tc,q.modulationIndex,9);
end

function testLegacyKeepsOmniTelemetryAntenna(tc)
    % the configuration is applied after the overrides: the old system's
    % stock omni (maxAtten 0) is not replaced by the Yagi floor
    d=tc.TestData; c=twinDesignOverrides(d.cfg,d.v4);
    cl=twinConfiguration(c,d.v4,"legacy",d.opt);
    verifyEqual(tc,cl.telemetry.groundPattern.maxAtten_dB,0);
    cp=twinConfiguration(c,d.v4,"proposed",d.opt);
    verifyEqual(tc,cp.telemetry.groundPattern.maxAtten_dB,13);
end

function testOverrideGuards(tc)
    d=tc.TestData;
    bad=d.v4; bad.overrides=struct('tracker',struct('keyholeElevationDeg',80));    % typo
    verifyError(tc,@()twinDesignOverrides(d.cfg,bad),'week14:InvalidInput');
    bad=d.v4; bad.overrides=struct('video',struct('modulation',struct('phyRate_bps',[1 2 3])));
    verifyError(tc,@()twinDesignOverrides(d.cfg,bad),'week14:InvalidInput');
    bad=d.v4; bad.overrides=struct('tracker',80);                               % section replaced by a value
    verifyError(tc,@()twinDesignOverrides(d.cfg,bad),'week14:InvalidInput');
end

function testSyntheticRunUsesHalvedCapacity(tc)
    % same synthetic orbit, same seed: V4 capacity is exactly half of V3
    % wherever both are at the same modulation (the thresholds are unchanged)
    d=tc.TestData; o=d.opt; o.outageStart_s=30; o.outageDuration_s=10;
    tr=twinTrack(d.v4,"SYN_orbit","",120);
    c4=twinDesignOverrides(d.cfg,d.v4);
    A=digitalTwinRun(tr,d.cfg,d.v3,o);
    B=digitalTwinRun(tr,c4,d.v4,o);
    same=A.timeline.modulationIndex==B.timeline.modulationIndex & A.timeline.modulationIndex>0;
    verifyGreaterThan(tc,nnz(same),0);
    verifyEqual(tc,B.timeline.capacity_bps(same),A.timeline.capacity_bps(same)/2,'RelTol',1e-12);
end
