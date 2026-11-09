function s=week10LqeSpec(cfg)
% Explicit metadata-to-numerical adapter; no ignored API fields.
    keys={'signalProxyRange_dB','deliveryFractionRange','weights','filterTau_s','filterResetGap_s', ...
        'maxMetricAge_s','maxReceiveAge_s','requireBothMetrics','badEnter','badExit','goodExit','goodEnter', ...
        'recoveryDwell_s','degradationDwell_s','hysteresisClock'};
    s=struct;
    for key=keys, s.(key{1})=cfg.(key{1}); end
end
