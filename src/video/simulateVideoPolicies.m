function out = simulateVideoPolicies(time_s, capacity_Mbps, pcfg)
%SIMULATEVIDEOPOLICIES Fixed vs adaptive video bitrate over a capacity trace.
%
%   out = simulateVideoPolicies(time_s, capacity_Mbps, pcfg)
%
%   Purpose
%     Answer: if the link capacity changes like this during a flight, what
%     happens to the video with (a) the fixed competition bitrate and
%     (b) a bitrate that follows the capacity?
%
%   Theory
%     Policy (adaptive, per sample k):
%       Cest(k)   = capacity at time t(k) - estimatorDelay (sample-and-hold)
%       target(k) = clamp(alpha * Cest(k), minBitrate, maxBitrate)
%       R(k)      = target(k)                       if target < R(k-1)  (fast down)
%                 = min(target, R(k-1) + up*dt)     otherwise          (slow up)
%     Queue (fluid model, same for both policies, rate held over dt(k)):
%       B = B + R*dt - C*dt,  B >= 0
%       if B > Blimit: dropped = B - Blimit, B = Blimit
%       delay(k) = B / C(k)   (Inf if C = 0 and B > 0, 0 if B = 0)
%       loss(k)  = dropped / (R*dt)
%
%   Inputs
%     time_s         [N x 1] strictly increasing sample times [s], N >= 2
%     capacity_Mbps  [N x 1] usable capacity per sample [Mbit/s], >= 0
%                    (e.g. videoLinkCapacity(...).capacity_Mbps)
%     pcfg           struct from jsondecode(config/video_policy.json)
%
%   Outputs
%     out.time_s, out.capacity_Mbps
%     out.fixed / out.adaptive, each with [N x 1] fields:
%       bitrate_Mbps, backlog_Mbit, delay_s, loss_fraction
%     and a summary struct:
%       meanBitrate_Mbps, totalLoss_fraction, timeWithLoss_s,
%       maxFiniteDelay_s, timeLinkDown_s
%
%   Assumptions
%     Fluid (bit-level) queue: no packets, frames or I-frame bursts yet.
%     Encoder follows the requested bitrate instantly. All policy values
%     ASSUMED (see config). Output label: SIMULATED.
%
%   Validation
%     tests/unit/test_video_policies.m (hand-calculated references).

    arguments
        time_s (:,1) double {mustBeReal, mustBeFinite}
        capacity_Mbps (:,1) double {mustBeReal, mustBeFinite, mustBeNonnegative}
        pcfg (1,1) struct
    end
    N = numel(time_s);
    if N < 2 || numel(capacity_Mbps) ~= N
        error('video:BadSeries', ...
            'Need N>=2 samples and equal-length time/capacity.');
    end
    if any(diff(time_s) <= 0)
        error('video:BadSeries','time_s must be strictly increasing.');
    end

    a = pcfg.adaptive;
    alpha = a.alpha.value;  rMin = a.minBitrate_Mbps.value;
    rMax = a.maxBitrate_Mbps.value;  up = a.upRate_Mbps_per_s.value;
    lag = a.estimatorDelay_s.value;  Blim = pcfg.queue.bufferLimit_Mbit.value;
    rFix = pcfg.fixedBitrate_Mbps.value;
    if ~(alpha > 0 && alpha < 1), error('video:BadPolicy','alpha must be in (0,1).'); end
    if ~(rMin > 0 && rMin <= rMax), error('video:BadPolicy','Need 0 < minBitrate <= maxBitrate.'); end
    if up <= 0 || lag < 0 || Blim <= 0 || rFix <= 0
        error('video:BadPolicy','upRate, bufferLimit, fixedBitrate > 0; estimatorDelay >= 0.');
    end

    % Duration each sample's rate is held: next time minus this time;
    % the last sample reuses the previous step.
    dt = [diff(time_s); time_s(end) - time_s(end-1)];

    % Delayed capacity estimate: last sample at or before t - lag.
    % Before the first sample is old enough, use the first sample.
    Cest = zeros(N,1);
    for k = 1:N
        j = find(time_s <= time_s(k) - lag + 1e-12, 1, 'last');
        if isempty(j), j = 1; end
        Cest(k) = capacity_Mbps(j);
    end

    % Adaptive bitrate decision.
    rAd = zeros(N,1);
    for k = 1:N
        target = min(max(alpha*Cest(k), rMin), rMax);
        if k == 1 || target < rAd(k-1)
            rAd(k) = target;                                % fast down
        else
            rAd(k) = min(target, rAd(k-1) + up*dt(k-1));   % slow up
        end
    end

    out.time_s = time_s;
    out.capacity_Mbps = capacity_Mbps;
    out.fixed    = runQueue(rFix*ones(N,1), capacity_Mbps, dt, Blim);
    out.adaptive = runQueue(rAd, capacity_Mbps, dt, Blim);
    out.adaptive.estimatedCapacity_Mbps = Cest;
    out.label = 'SIMULATED';
end

function q = runQueue(R, C, dt, Blim)
    N = numel(R);
    B = 0;
    q.bitrate_Mbps  = R;
    q.backlog_Mbit  = zeros(N,1);
    q.delay_s       = zeros(N,1);
    q.loss_fraction = zeros(N,1);
    dropped = zeros(N,1);
    for k = 1:N
        B = max(0, B + (R(k) - C(k))*dt(k));
        if B > Blim
            dropped(k) = B - Blim;
            B = Blim;
        end
        q.backlog_Mbit(k) = B;
        if B == 0
            q.delay_s(k) = 0;
        elseif C(k) > 0
            q.delay_s(k) = B / C(k);
        else
            q.delay_s(k) = Inf;
        end
        q.loss_fraction(k) = dropped(k) / (R(k)*dt(k));
    end
    finiteDelay = q.delay_s(isfinite(q.delay_s));
    q.summary.meanBitrate_Mbps   = sum(R.*dt) / sum(dt);
    q.summary.totalLoss_fraction = sum(dropped) / sum(R.*dt);
    q.summary.timeWithLoss_s     = sum(dt(dropped > 0));
    q.summary.maxFiniteDelay_s   = max([0; finiteDelay]);
    q.summary.timeLinkDown_s     = sum(dt(C == 0));
end
