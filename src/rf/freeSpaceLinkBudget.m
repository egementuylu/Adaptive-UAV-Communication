function budget = freeSpaceLinkBudget(p)
%FREESPACELINKBUDGET Pure component accounting, ideal line-of-sight only.
%   Required scalar real finite double fields:
%     distance_m [m]; frequency_Hz [Hz]; txPower_dBm [conducted dBm];
%     txFeedLoss_dB [dB >=0]; txGain_dBi [dBi]; rxGain_dBi [dBi];
%     rxFeedLoss_dB [dB >=0]; otherLoss_dB [dB >=0].
%   Optional: receiverThreshold_dBm [dBm] for exact receiver mode.
%   If omitted: marginAvailable=false; margin_dB=NaN (NOT zero).
%
%   Missing gain/loss is NEVER silently replaced with zero. Source,
%   provenance, uncertainty, reference plane, directional gain and
%   applicability must be recorded by caller in a scenario manifest.
%   P525 free space does not describe obstruction, pointing or fading.
    arguments
        p (1,1) struct
    end
    required = {'distance_m','frequency_Hz','txPower_dBm', ...
        'txFeedLoss_dB','txGain_dBi','rxGain_dBi', ...
        'rxFeedLoss_dB','otherLoss_dB'};
    for i = 1:numel(required)
        name = required{i};
        if ~isfield(p,name)
            error('rf:MissingParameter','Missing budget input: %s',name);
        end
        validateattributes(p.(name),{'double'}, ...
            {'scalar','real','finite'},mfilename,name);
    end
    if any([p.txFeedLoss_dB,p.rxFeedLoss_dB,p.otherLoss_dB] < 0)
        error('rf:InvalidLoss','Loss magnitudes must be >= 0 dB.');
    end

    pathLoss_dB = freeSpacePathLoss(p.distance_m,p.frequency_Hz);
    eirp_dBm = p.txPower_dBm-p.txFeedLoss_dB+p.txGain_dBi;
    rxPower_dBm = eirp_dBm-pathLoss_dB+p.rxGain_dBi ...
        -p.rxFeedLoss_dB-p.otherLoss_dB;

    marginAvailable = isfield(p,'receiverThreshold_dBm');
    threshold_dBm = NaN; margin_dB = NaN;
    if marginAvailable
        validateattributes(p.receiverThreshold_dBm,{'double'}, ...
            {'scalar','real','finite'},mfilename,'receiverThreshold_dBm');
        threshold_dBm = p.receiverThreshold_dBm;
        margin_dB = rxPower_dBm-threshold_dBm;
    end
    budget = struct('model','IDEAL_FREE_SPACE_UNCALIBRATED', ...
        'distance_m',p.distance_m,'frequency_Hz',p.frequency_Hz, ...
        'txPower_dBm',p.txPower_dBm, ...
        'txFeedLoss_dB',p.txFeedLoss_dB,'txGain_dBi',p.txGain_dBi, ...
        'txEIRP_dBm',eirp_dBm,'pathLoss_dB',pathLoss_dB, ...
        'rxGain_dBi',p.rxGain_dBi,'rxFeedLoss_dB',p.rxFeedLoss_dB, ...
        'otherLoss_dB',p.otherLoss_dB,'rxPower_dBm',rxPower_dBm, ...
        'receiverThreshold_dBm',threshold_dBm, ...
        'marginAvailable',marginAvailable,'margin_dB',margin_dB);
end

