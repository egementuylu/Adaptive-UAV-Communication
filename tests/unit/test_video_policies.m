function tests = test_video_policies
%TEST_VIDEO_POLICIES Hand-calculated checks for simulateVideoPolicies.
%   startupProject; r=runtests('tests/unit/test_video_policies.m'); assertSuccess(r)
%   Trace (dt = 1 s): C = [10 10 10 2 2 2 0 0 10 10] Mbps, a link that
%   degrades, drops out for 2 s and recovers. Policy values from
%   config/video_policy.json: fixed 3, alpha 0.7, min 0.5, max 3,
%   up 0.5 Mbps/s, buffer 1.5 Mbit. All ASSUMED / SIMULATED.
    tests = functiontests(localfunctions);
end

function setupOnce(tc)
    tc.TestData.cfg = jsondecode(fileread('config/video_policy.json'));
    tc.TestData.t = (0:9).';
    tc.TestData.C = [10 10 10 2 2 2 0 0 10 10].';
end

function test_fixedQueueByHand(tc)
% R = 3 always. k4: B=1 (delay 0.5 s). k5: B=2 -> drop 0.5, B=1.5.
% k6: B=2.5 -> drop 1. k7,k8 (C=0): B=4.5 -> drop 3 each, delay Inf.
% k9: B=max(0,1.5+3-10)=0. Dropped 7.5 of 30 Mbit -> loss 0.25.
    o = simulateVideoPolicies(tc.TestData.t, tc.TestData.C, tc.TestData.cfg);
    f = o.fixed;
    verifyEqual(tc, f.backlog_Mbit, [0 0 0 1 1.5 1.5 1.5 1.5 0 0].', 'AbsTol', 1e-12);
    verifyEqual(tc, f.delay_s(4:6), [0.5 0.75 0.75].', 'AbsTol', 1e-12);
    verifyEqual(tc, f.delay_s(7:8), [Inf Inf].');
    verifyEqual(tc, f.loss_fraction(5:8), [0.5/3 1/3 1 1].', 'AbsTol', 1e-12);
    verifyEqual(tc, f.summary.totalLoss_fraction, 0.25, 'AbsTol', 1e-12);
    verifyEqual(tc, f.summary.timeWithLoss_s, 4);
    verifyEqual(tc, f.summary.timeLinkDown_s, 2);
end

function test_adaptiveNoDelayByHand(tc)
% estimatorDelay = 0: target = clamp(0.7*C, 0.5, 3).
% k1-3: 3. k4-6: 1.4 (fast down). k7-8: 0.5 (floor).
% k9: target 3 but slow up: 0.5+0.5 = 1.0. k10: 1.5.
% Backlog only during outage: 0.5, 1.0 Mbit (<= 1.5) -> no loss.
    cfg = tc.TestData.cfg; cfg.adaptive.estimatorDelay_s.value = 0;
    o = simulateVideoPolicies(tc.TestData.t, tc.TestData.C, cfg);
    a = o.adaptive;
    verifyEqual(tc, a.bitrate_Mbps, [3 3 3 1.4 1.4 1.4 0.5 0.5 1 1.5].', 'AbsTol', 1e-12);
    verifyEqual(tc, a.backlog_Mbit(7:8), [0.5 1.0].', 'AbsTol', 1e-12);
    verifyEqual(tc, a.summary.totalLoss_fraction, 0);
    verifyEqual(tc, a.summary.meanBitrate_Mbps, 1.67, 'AbsTol', 1e-12);
end

function test_adaptiveWithEstimatorDelay(tc)
% Default delay 0.5 s with dt = 1 s -> policy sees previous sample.
% k4 still sends 3 (sees 10): B=1. k5: 1.4, B=0.4. k7: 1.4 into C=0,
% B=1.4. k8: 0.5, B=1.9 -> drop 0.4. Sent 18.2 Mbit -> loss 0.4/18.2.
    o = simulateVideoPolicies(tc.TestData.t, tc.TestData.C, tc.TestData.cfg);
    a = o.adaptive;
    verifyEqual(tc, a.bitrate_Mbps, [3 3 3 3 1.4 1.4 1.4 0.5 0.5 1].', 'AbsTol', 1e-12);
    verifyEqual(tc, a.summary.totalLoss_fraction, 0.4/18.2, 'AbsTol', 1e-12);
    verifyEqual(tc, a.summary.maxFiniteDelay_s, 0.5, 'AbsTol', 1e-12);
    % Delay makes adaptive worse than ideal but still far better than fixed.
    verifyLessThan(tc, a.summary.totalLoss_fraction, o.fixed.summary.totalLoss_fraction);
end

function test_constantGoodLinkNoDifference(tc)
% Capacity always 10 Mbps: both send 3, nothing queues, nothing lost.
    o = simulateVideoPolicies(tc.TestData.t, 10*ones(10,1), tc.TestData.cfg);
    verifyEqual(tc, o.adaptive.bitrate_Mbps, 3*ones(10,1));
    verifyEqual(tc, o.fixed.summary.totalLoss_fraction, 0);
    verifyEqual(tc, o.adaptive.summary.totalLoss_fraction, 0);
end

function test_inputChecks(tc)
    cfg = tc.TestData.cfg;
    verifyError(tc, @() simulateVideoPolicies([0;1], [1;2;3], cfg), 'video:BadSeries');
    verifyError(tc, @() simulateVideoPolicies([0;0], [1;1], cfg), 'video:BadSeries');
    verifyError(tc, @() simulateVideoPolicies(0, 1, cfg), 'video:BadSeries');
    verifyTrue(tc, throwsAny(@() simulateVideoPolicies([0;1], [-1;1], cfg)));
    bad = cfg; bad.adaptive.alpha.value = 1;
    verifyError(tc, @() simulateVideoPolicies([0;1], [1;1], bad), 'video:BadPolicy');
end

function tf = throwsAny(fn)
    try
        fn(); tf = false;
    catch
        tf = true;
    end
end
