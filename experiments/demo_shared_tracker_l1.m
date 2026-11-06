% DEMO_SHARED_TRACKER_L1 - Entirely SYNTHETIC / ASSUMED
% Run from repo root after startupProject. No hardware specification is
% validated by this demo; it does NOT use the historical RFD868x logs.
cfg=jsondecode(fileread('config/week04_tracker_synthetic_case.json'));
assert(strcmp(cfg.provenance,'ASSUMED'));
assert(strcmp(cfg.verification,'SYNTHETIC_NO_HARDWARE_VALIDATION'));

t_s=(0:cfg.trajectory.outputStep_s:cfg.trajectory.duration_s)';
gcs=cfg.gcs;
uavLat=cfg.trajectory.latitude_deg*ones(size(t_s));
uavLon=cfg.trajectory.longitudeBase_deg + ...
    cfg.trajectory.longitudeAmplitude_deg * ...
    sin(2*pi*t_s/cfg.trajectory.duration_s);
uavH=cfg.trajectory.ellipsoidHeight_m*ones(size(t_s));
az=NaN(size(t_s)); el=NaN(size(t_s)); range_m=NaN(size(t_s));
for k=1:numel(t_s)
    [az(k),el(k),~,range_m(k)]=geodeticToAzEl( ...
        gcs.latitude_deg,gcs.longitude_deg,gcs.heightEllipsoid_m, ...
        uavLat(k),uavLon(k),uavH(k));
end

tracker=cfg.tracker;
slew=simulateCommonTrackerLinks(t_s,az,el,range_m, ...
    tracker,cfg.telemetry,cfg.video);
tracker.mode='IDEAL';
ideal=simulateCommonTrackerLinks(t_s,az,el,range_m, ...
    tracker,cfg.telemetry,cfg.video);

% Two distinct metrics: acquisition/full-run and post-warmup. 'post'
% is a diagnostic window, NOT a guaranteed settled-tracking regime.
post=t_s>=cfg.metricStart_s & slew.geometryValid;
allValid=slew.geometryValid;
penaltyThreshold=cfg.thresholdPenalty_dB;
fprintf('SYNTHETIC: N=%d valid geometry=%d; no field verification\n', ...
    numel(t_s),sum(allValid));
for linkName={'telemetry','video'}
    name=linkName{1};
    raw=slew.(name).attenuation_dB;
    ref=ideal.(name).attenuation_dB;
    fullValues=raw(allValid);
    postValues=raw(post);
    fprintf('%s FULL: P50=%.3f dB P95=%.3f dB >%.1f dB=%.2f%%\n', ...
        name,prctile(fullValues,50),prctile(fullValues,95), ...
        penaltyThreshold,100*mean(fullValues>penaltyThreshold));
    fprintf('%s POST(t>=%.1fs): P50=%.3f dB P95=%.3f dB >%.1f dB=%.2f%%\n', ...
        name,cfg.metricStart_s,prctile(postValues,50), ...
        prctile(postValues,95),penaltyThreshold, ...
        100*mean(postValues>penaltyThreshold));
    fprintf('%s IDEAL: P50=%.3f dB (offsets may be nonzero)\n', ...
        name,prctile(ref(allValid),50));
end

figure('Name','Synthetic common tracker - local-frame 3D model');
tiledlayout(3,1);
nexttile;
plot(t_s,az,'k-',t_s,slew.pan_deg,'b-',t_s,ideal.pan_deg,'r--');
ylabel('Azimuth [deg]');legend('LOS','SLEW','IDEAL');grid on;
nexttile;
plot(t_s,slew.telemetry.attenuation_dB,'b-', ...
    t_s,slew.video.attenuation_dB,'r-');
ylabel('Penalty [dB]');legend('900 MHz','5.735 GHz');grid on;
nexttile;
plot(t_s,slew.telemetry.rxPower_dBm,'b-', ...
    t_s,slew.video.rxPower_dBm,'r-');
xlabel('Time [s]');ylabel('Simulated P_{rx} [dBm]');
legend('900 MHz','5.735 GHz');grid on;

