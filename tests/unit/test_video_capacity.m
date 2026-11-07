function tests = test_video_capacity
%TEST_VIDEO_CAPACITY Hand-calculated checks for videoLinkCapacity.
%   startupProject; r=runtests('tests/unit/test_video_capacity.m'); assertSuccess(r)
%   Inputs come from config/video_5g_link.json (SIMULATED / DATASHEET-BASED).
%   Fixed gain = Gtx 2.6 + Grx 23 - Ltx 0.5 - Lpol 3 - Lrx 0 = 22.1 dB.
    tests = functiontests(localfunctions);
end

function setupOnce(tc)
    tc.TestData.cfg = jsondecode(fileread('config/video_5g_link.json'));
end

function test_oneKmAligned(tc)
% FSPL(1 km, 5735 MHz) = 107.6185 dB.
% MCS9 (256QAM 3/4): 18 + 22.1 - 107.6185 = -67.5185 dBm >= -69 -> OK
% MCS10 (256QAM 5/6): -67.5185 < -65 -> not usable. Selected MCS 9.
% Capacity = 39 Mbps * 0.6 = 23.4 Mbps; margin = 1.4815 dB.
    c = videoLinkCapacity(1000, 0, tc.TestData.cfg);
    verifyEqual(tc, c.pathLoss_dB, 107.6185, 'AbsTol', 1e-3);
    verifyEqual(tc, c.mcsIndex, 9);
    verifyEqual(tc, c.mcsLabel, {'256QAM 3/4'});
    verifyEqual(tc, c.rxPower_dBm, -67.5185, 'AbsTol', 1e-3);
    verifyEqual(tc, c.margin_dB, 1.4815, 'AbsTol', 1e-3);
    verifyEqual(tc, c.capacity_Mbps, 23.4, 'AbsTol', 1e-9);
    verifyTrue(tc, c.linkUp);
end

function test_pointingLossLowersMcs(tc)
% Same 1 km with 10 dB pointing loss:
% MCS7 (64QAM 3/4): 21 + 22.1 - 10 - 107.6185 = -74.5185 >= -77 -> OK
% MCS8 (64QAM 5/6): 20 + 22.1 - 10 - 107.6185 = -75.5185 < -74 -> no.
% Capacity = 29.25 * 0.6 = 17.55 Mbps.
    c = videoLinkCapacity(1000, 10, tc.TestData.cfg);
    verifyEqual(tc, c.mcsIndex, 7);
    verifyEqual(tc, c.capacity_Mbps, 17.55, 'AbsTol', 1e-9);
end

function test_longRangeLowestMcs(tc)
% 40 km: FSPL 139.6597; MCS1: 22 + 22.1 - 139.6597 = -95.5597 >= -96.
    c = videoLinkCapacity(40000, 0, tc.TestData.cfg);
    verifyEqual(tc, c.mcsIndex, 1);
    verifyEqual(tc, c.margin_dB, 0.4403, 'AbsTol', 1e-3);
    verifyEqual(tc, c.capacity_Mbps, 3.25*0.6, 'AbsTol', 1e-9);
end

function test_linkDown(tc)
% 60 km: MCS1 Prx = 44.1 - 143.18 = -99.08 dBm < -96 -> no usable MCS.
    c = videoLinkCapacity(60000, 0, tc.TestData.cfg);
    verifyEqual(tc, c.mcsIndex, 0);
    verifyFalse(tc, c.linkUp);
    verifyEqual(tc, c.capacity_Mbps, 0);
    verifyEqual(tc, c.mcsLabel, {'LINK_DOWN'});
    verifyLessThan(tc, c.margin_dB, 0);
end

function test_vectorShapeAndMonotonic(tc)
% Capacity must never increase when range or pointing loss increases.
    r = [100; 1000; 1000; 5000; 40000; 60000];
    p = [0; 0; 10; 0; 0; 0];
    c = videoLinkCapacity(r, p, tc.TestData.cfg);
    verifySize(tc, c.capacity_Mbps, [6 1]);
    verifyEqual(tc, c.mcsIndex, [10; 9; 7; 6; 1; 0]);
    verifyTrue(tc, all(diff(c.capacity_Mbps) <= 0));
end

function test_inputChecks(tc)
    cfg = tc.TestData.cfg;
    verifyError(tc, @() videoLinkCapacity([1;2], 0, cfg), 'video:SizeMismatch');
    verifyTrue(tc, throwsAny(@() videoLinkCapacity(0, 0, cfg)));
    verifyTrue(tc, throwsAny(@() videoLinkCapacity(100, -1, cfg)));
    verifyTrue(tc, throwsAny(@() videoLinkCapacity(NaN, 0, cfg)));
    bad = cfg; bad.macEfficiency.value = 1.5;
    verifyError(tc, @() videoLinkCapacity(100, 0, bad), 'video:BadEfficiency');
    bad = cfg; bad.mcsTable.phyRate_Mbps(3) = 1;
    verifyError(tc, @() videoLinkCapacity(100, 0, bad), 'video:BadMcsTable');
end

function tf = throwsAny(fn)
% Local copy: argument-validation error IDs differ between releases.
    try
        fn(); tf = false;
    catch
        tf = true;
    end
end
