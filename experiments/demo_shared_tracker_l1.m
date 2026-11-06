% DEMO_SHARED_TRACKER_L1 - Entirely SYNTHETIC/ASSUMED
% NOT historical flight logs or measured radio performance.
% Run from repository root:
%   startupProject
%   run('experiments/demo_shared_tracker_l1.m')
t_s=(0:0.5:20)';
gcs=struct('latitude_deg',0,'longitude_deg',0,'heightEllipsoid_m',0);
lat=0.005*ones(size(t_s));
lon=0.005+0.005*sin(2*pi*t_s/20);
h=500*ones(size(t_s));
az=NaN(size(t_s));el=NaN(size(t_s));range_m=NaN(size(t_s));
for k=1:numel(t_s)
    [az(k),el(k),~,range_m(k)]=geodeticToAzEl( ...
        gcs.latitude_deg,gcs.longitude_deg,gcs.heightEllipsoid_m, ...
        lat(k),lon(k),h(k));
end

% ASSUMED tracker dynamics; NOT actual actuator specifications.
tracker=struct('mode','SLEW','initialPan_deg',0, ...
    'initialTilt_deg',0,'panRate_deg_s',25, ...
    'tiltRate_deg_s',15,'tiltMin_deg',-10, ...
    'tiltMax_deg',80,'commandLatency_s',0.5);

% ALL antenna and RF numbers below are ASSUMED synthetic values.
radio=struct('frequency_Hz',900e6,'txPower_dBm',20, ...
    'txFeedLoss_dB',0,'txGain_dBi',0, ...
    'rxFeedLoss_dB',0,'otherLoss_dB',0);
pat900=struct('peakGain_dBi',6,'beamwidthAz_deg',60, ...
    'beamwidthEl_deg',60,'maxAtten_dB',25, ...
    'azOffset_deg',0,'elOffset_deg',0);
telemetry=struct('rf',radio,'pattern',pat900);
radio.frequency_Hz=5.735e9;
pat5g=struct('peakGain_dBi',12,'beamwidthAz_deg',20, ...
    'beamwidthEl_deg',20,'maxAtten_dB',30, ...
    'azOffset_deg',5,'elOffset_deg',-2);
video=struct('rf',radio,'pattern',pat5g);

slew=simulateCommonTrackerLinks(t_s,az,el,range_m,tracker,telemetry,video);
tracker.mode='IDEAL';
ideal=simulateCommonTrackerLinks(t_s,az,el,range_m,tracker,telemetry,video);

fprintf('SYNTHETIC N=%d, valid geometry=%d\n',numel(t_s),sum(slew.geometryValid));
fprintf('900MHz mean pointing penalty: slew %.2f dB, ideal %.2f dB\n', ...
    mean(slew.telemetry.attenuation_dB,'omitnan'), ...
    mean(ideal.telemetry.attenuation_dB,'omitnan'));
fprintf('5.735GHz mean pointing penalty: slew %.2f dB, ideal %.2f dB\n', ...
    mean(slew.video.attenuation_dB,'omitnan'), ...
    mean(ideal.video.attenuation_dB,'omitnan'));

figure('Name','Synthetic shared tracker L1');
tiledlayout(3,1);
nexttile;
plot(t_s,az,'k-',t_s,slew.pan_deg,'b-',t_s,ideal.pan_deg,'r--');
ylabel('Azimuth [deg]');legend('LOS','Slew','Ideal');grid on;
nexttile;
plot(t_s,slew.telemetry.attenuation_dB,'b-', ...
    t_s,slew.video.attenuation_dB,'r-');
ylabel('Pointing penalty [dB]');legend('900 MHz','5 GHz');grid on;
nexttile;
plot(t_s,slew.telemetry.rxPower_dBm,'b-', ...
    t_s,slew.video.rxPower_dBm,'r-');
xlabel('Time [s]');ylabel('Simulated P_{rx} [dBm]');
legend('900 MHz','5 GHz');grid on;
