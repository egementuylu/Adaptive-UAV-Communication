function cap = videoLinkCapacity(range_m, pointingLoss_dB, cfg)
%VIDEOLINKCAPACITY Usable 5 GHz video capacity for each flight sample.
%
%   cap = videoLinkCapacity(range_m, pointingLoss_dB, cfg)
%
%   Purpose
%     For every time sample, decide which airMAX modulation (MCS) the
%     UAV->ground video link can sustain and how many Mbps that gives.
%
%   Theory (per sample k and per MCS i)
%     Prx(k,i) = Ptx(i) - Ltx + Gtx - Lpol - Lpoint(k) - FSPL(d(k),f)
%                + Grx - Lrx                                    [dBm]
%     MCS i is usable when Prx(k,i) >= S(i) + M, where S(i) is the
%     receiver sensitivity and M the rate-selection margin.
%     The highest usable MCS is selected (radio picks its fastest
%     working rate). Usable capacity = phyRate(i) * macEfficiency.
%     Ptx depends on i because the Bullet lowers TX power at high MCS.
%
%   Inputs
%     range_m          [N x 1] slant range UAV-ground [m], > 0
%     pointingLoss_dB  [N x 1] extra antenna attenuation from pointing
%                      error [dB], >= 0 (0 = perfectly aligned)
%     cfg              struct from jsondecode(config/video_5g_link.json)
%
%   Outputs (struct, every field N x 1 unless noted)
%     mcsIndex          selected MCS, 1..numMcs; 0 = link down
%     mcsLabel          cellstr, "LINK_DOWN" when 0
%     rxPower_dBm       Prx at the selected MCS (at MCS 1 when down)
%     margin_dB         Prx - sensitivity at selected MCS (MCS 1 when down)
%     phyRate_Mbps      PHY rate of selected MCS, 0 when down
%     capacity_Mbps     usable IP capacity, 0 when down
%     linkUp            logical
%     pathLoss_dB       free-space loss
%
%   Assumptions
%     Ideal free space (no shadowing/fading); one spatial stream;
%     MCS-to-rate table and macEfficiency are TO_BE_VERIFIED / ASSUMED
%     (see config provenance). Output label: SIMULATED / DATASHEET-BASED.
%
%   Validation
%     tests/unit/test_video_capacity.m (hand-calculated references).
%
%   Source
%     SRC-012 (Bullet AC TX table), SRC-013 (LiteBeam sensitivity),
%     P-011/P-012/P-014, freeSpacePathLoss (ITU-R P.525).

    arguments
        range_m (:,1) double {mustBeReal, mustBeFinite, mustBePositive}
        pointingLoss_dB (:,1) double {mustBeReal, mustBeFinite, mustBeNonnegative}
        cfg (1,1) struct
    end
    if numel(range_m) ~= numel(pointingLoss_dB)
        error('video:SizeMismatch', ...
            'range_m and pointingLoss_dB must have the same length.');
    end

    t = cfg.mcsTable;
    ptx  = t.txPower_dBm(:).';        % [1 x M]
    sens = t.rxSensitivity_dBm(:).';  % [1 x M]
    rate = t.phyRate_Mbps(:).';       % [1 x M]
    M = numel(ptx);
    if numel(sens) ~= M || numel(rate) ~= M || numel(t.label) ~= M
        error('video:BadMcsTable','MCS table columns have different lengths.');
    end
    if any(diff(rate) <= 0) || any(diff(sens) <= 0)
        error('video:BadMcsTable', ...
            'Rate and sensitivity must increase with MCS index.');
    end

    f   = cfg.frequency_Hz.value;
    eff = cfg.macEfficiency.value;
    if ~(eff > 0 && eff <= 1)
        error('video:BadEfficiency','macEfficiency must be in (0,1].');
    end
    losses = [cfg.txFeedLoss_dB.value, cfg.polarizationLoss_dB.value, ...
              cfg.rxFeedLoss_dB.value];
    if any(losses < 0)
        error('video:InvalidLoss','Loss magnitudes must be >= 0 dB.');
    end

    % Everything that does not depend on MCS or time, in dB.
    fixedGain_dB = cfg.txGain_dBi.value + cfg.rxGain_dBi.value - sum(losses);

    N = numel(range_m);
    pathLoss_dB = zeros(N,1);
    for k = 1:N   % freeSpacePathLoss is scalar by design
        pathLoss_dB(k) = freeSpacePathLoss(range_m(k), f);
    end

    % Implicit expansion: [N x 1] - ... + [1 x M] -> [N x M]
    prx = ptx + fixedGain_dB - pointingLoss_dB - pathLoss_dB;
    usable = prx >= sens + cfg.rateSelectionMargin_dB.value;

    % Highest usable MCS per row; 0 if none.
    idx = zeros(N,1);
    for k = 1:N
        last = find(usable(k,:), 1, 'last');
        if ~isempty(last), idx(k) = last; end
    end

    linkUp = idx > 0;
    pick = max(idx,1);                      % column used for Prx/margin
    lin = sub2ind([N M], (1:N).', pick);

    cap.mcsIndex      = idx;
    cap.mcsLabel      = repmat({'LINK_DOWN'}, N, 1);
    cap.mcsLabel(linkUp) = t.label(idx(linkUp));
    cap.rxPower_dBm   = prx(lin);
    cap.margin_dB     = prx(lin) - sens(pick).';
    cap.phyRate_Mbps  = zeros(N,1);
    cap.phyRate_Mbps(linkUp) = rate(idx(linkUp)).';
    cap.capacity_Mbps = cap.phyRate_Mbps * eff;
    cap.linkUp        = linkUp;
    cap.pathLoss_dB   = pathLoss_dB;
    cap.label         = 'SIMULATED / DATASHEET-BASED';
end
