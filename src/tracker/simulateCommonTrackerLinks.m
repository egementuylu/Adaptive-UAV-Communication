function out = simulateCommonTrackerLinks(t_s,losAz_deg,losEl_deg, ...
    range_m,trackerSpec,telemetrySpec,videoSpec)
%SIMULATECOMMONTRACKERLINKS Discrete synthetic common-tracker two-link twin.
%
% Input arrays all numeric, real column/row vectors of equal length:
%   t_s: strictly increasing time [s]; finite and >=0.
%   losAz_deg: [deg] clockwise from North; NaN allowed for undefined LOS.
%   losEl_deg: [deg] above horizon; NaN allowed for undefined LOS.
%   range_m: slant range [m]; invalid <=0/NaN rows flagged, never fitted.
%
% trackerSpec mandatory fields:
%  mode = 'SLEW' | 'IDEAL'
%  initialPan_deg, initialTilt_deg [deg]
%  panRate_deg_s, tiltRate_deg_s [deg/s] (SLEW)
%  tiltMin_deg, tiltMax_deg [deg]
%  commandLatency_s >=0 [s]
%
% telemetrySpec and videoSpec EACH have:
%  .pattern (fields defined by assumedDirectionalGain)
%  .rf (fields of freeSpaceLinkBudget EXCEPT rxGain_dBi and distance_m,
%       which are computed from pattern and input geometry).
%  .rf.frequency_Hz, txPower_dBm, txFeedLoss_dB, txGain_dBi,
%       rxFeedLoss_dB, otherLoss_dB; receiverThreshold_dBm is optional.
%
% Discrete convention:
%  - IDEAL uses current LOS immediately (optimistic baseline).
%  - SLEW: interval [t(k-1),t(k)] follows latest valid command timestamp
%    <= t(k-1)-commandLatency_s. If none exists, HOLD current pose.
%    Commands arriving during the interval are considered NEXT step.
%    This is sample-and-hold with quantization (<= one full step), NOT an
%    exact continuous-time transport simulator.
%  - The tracker receives a valid LOS command only when both angles and
%    range are valid. No prediction, GPS age, filtering or telemetry loss.
%  - Undefined/singular LOS yields NaN RF predictions and an invalid flag;
%    it never becomes north/0deg by convenience.
%  - Pan treated cyclic (no hard stop); see advanceCommonTracker warning.
%
% Outputs: out.* row-aligned Nx1 double arrays, including:
%  .pan_deg/.tilt_deg, .geometryValid, .commandAge_s (NaN if no command),
%  .telemetry/.video each with gain_dBi, attenuation_dB,
%  rxPower_dBm, pathLoss_dB, margin_dB (NaN when unavailable),
%  .marginAvailable (per-link boolean), .scenario.
% ALL predicted metrics are SYNTHETIC, not RFD868x measurements.
    arguments
        t_s (:,1) double {mustBeReal}
        losAz_deg (:,1) double {mustBeReal}
        losEl_deg (:,1) double {mustBeReal}
        range_m (:,1) double {mustBeReal}
        trackerSpec (1,1) struct
        telemetrySpec (1,1) struct
        videoSpec (1,1) struct
    end
    n=numel(t_s);
    if n==0 || numel(losAz_deg)~=n || numel(losEl_deg)~=n || ...
            numel(range_m)~=n
        error('tracker:InvalidSeries','All inputs require equal nonzero length.');
    end
    if any(~isfinite(t_s)) || any(t_s<0) || any(diff(t_s)<=0)
        error('tracker:InvalidTime','Time must be finite, nonnegative and increasing.');
    end
    validateTrackerSpec(trackerSpec);
    validateLinkSpec(telemetrySpec);
    validateLinkSpec(videoSpec);
    mode=upper(string(trackerSpec.mode));
    if ~any(mode==["SLEW","IDEAL"])
        error('tracker:InvalidMode','mode must be SLEW or IDEAL.');
    end

    valid=isfinite(losAz_deg)&isfinite(losEl_deg)& ...
          isfinite(range_m)&range_m>0& ...
          losEl_deg>=-90&losEl_deg<=90;
    pose=struct('pan_deg',mod(trackerSpec.initialPan_deg,360), ...
        'tilt_deg',trackerSpec.initialTilt_deg);
    pan=NaN(n,1); tilt=NaN(n,1); commandAge=NaN(n,1);
    tele=emptyLink(n,isfield(telemetrySpec.rf,'receiverThreshold_dBm'));
    video=emptyLink(n,isfield(videoSpec.rf,'receiverThreshold_dBm'));
    for k=1:n
        if mode=="IDEAL"
            if valid(k)
                pose.pan_deg=mod(losAz_deg(k),360);
                pose.tilt_deg=min(trackerSpec.tiltMax_deg, ...
                    max(trackerSpec.tiltMin_deg,losEl_deg(k)));
                commandAge(k)=0;
            end
        elseif k>1
            start_s=t_s(k-1);
            eligible=find(valid(1:k-1)& ...
                t_s(1:k-1)<=start_s-trackerSpec.commandLatency_s,1,'last');
            if ~isempty(eligible)
                target=struct('pan_deg',losAz_deg(eligible), ...
                    'tilt_deg',losEl_deg(eligible));
                pose=advanceCommonTracker(pose,target,trackerSpec, ...
                    t_s(k)-t_s(k-1));
                commandAge(k)=t_s(k)-t_s(eligible);
            end
        end
        pan(k)=pose.pan_deg;
        tilt(k)=pose.tilt_deg;
        if valid(k)
            tele=populateLink(tele,k,pose, ...
                losAz_deg(k),losEl_deg(k),range_m(k),telemetrySpec);
            video=populateLink(video,k,pose, ...
                losAz_deg(k),losEl_deg(k),range_m(k),videoSpec);
        end
    end
    out=struct('model','SYNTHETIC_COMMON_TRACKER_TWO_LINK', ...
        'scenario',char(mode),'time_s',t_s,'geometryValid',valid, ...
        'pan_deg',pan,'tilt_deg',tilt,'commandAge_s',commandAge, ...
        'telemetry',tele,'video',video);
end

function validateTrackerSpec(s)
    keys={'initialPan_deg','initialTilt_deg','panRate_deg_s', ...
        'tiltRate_deg_s','tiltMin_deg','tiltMax_deg','commandLatency_s'};
    if ~isfield(s,'mode')
        error('tracker:MissingField','trackerSpec.mode is required.');
    end
    for i=1:numel(keys)
        nm=keys{i};
        if ~isfield(s,nm)
            error('tracker:MissingField','Required field: %s',nm);
        end
        validateattributes(s.(nm),{'double'}, ...
            {'scalar','real','finite'},mfilename,nm);
    end
    if s.panRate_deg_s<=0 || s.tiltRate_deg_s<=0 || ...
       s.commandLatency_s<0 || s.tiltMin_deg>s.tiltMax_deg || ...
       s.tiltMin_deg < -90 || s.tiltMax_deg>90 || ...
       s.initialTilt_deg<s.tiltMin_deg || s.initialTilt_deg>s.tiltMax_deg
        error('tracker:InvalidSpec','Invalid tracker limits, rate or latency.');
    end
end

function validateLinkSpec(s)
    if ~isfield(s,'rf') || ~isfield(s,'pattern')
        error('tracker:InvalidLink','Each link needs rf and pattern structs.');
    end
    if isfield(s.rf,'rxGain_dBi') || isfield(s.rf,'distance_m')
        error('tracker:OverrideForbidden', ...
            'Ground gain and slant range are derived, not overridden.');
    end
    required={'frequency_Hz','txPower_dBm','txFeedLoss_dB', ...
        'txGain_dBi','rxFeedLoss_dB','otherLoss_dB'};
    for j=1:numel(required)
        if ~isfield(s.rf,required{j})
            error('tracker:MissingLinkField', ...
                'Required rf field missing: %s',required{j});
        end
    end
    % Validate pattern even when every LOS is invalid.
    assumedDirectionalGain(0,0,0,0,s.pattern);
    p=s.rf;
    p.rxGain_dBi=0;
    p.distance_m=1;
    freeSpaceLinkBudget(p);
end

function result=emptyLink(n,thresholdKnown)
    result=struct('gain_dBi',NaN(n,1), ...
        'attenuation_dB',NaN(n,1), ...
        'pathLoss_dB',NaN(n,1), ...
        'rxPower_dBm',NaN(n,1), ...
        'margin_dB',NaN(n,1), ...
        'marginAvailable',thresholdKnown);
end

function dst=populateLink(dst,k,pose,az,el,dist,link)
    [g,a]=assumedDirectionalGain(pose.pan_deg,pose.tilt_deg, ...
        az,el,link.pattern);
    rf=link.rf;
    rf.rxGain_dBi=g;
    rf.distance_m=dist;
    b=freeSpaceLinkBudget(rf);
    dst.gain_dBi(k)=g;
    dst.attenuation_dB(k)=a;
    dst.pathLoss_dB(k)=b.pathLoss_dB;
    dst.rxPower_dBm(k)=b.rxPower_dBm;
    dst.margin_dB(k)=b.margin_dB;
end

