% DEMO_WEEK04_L0 — synthetic test scenario, never field-measured performance.
% MATLAB from repo root:
% startupProject
% run('experiments/demo_week04_l0.m')
% All parameters ASSUMED. Gains and losses set zero only in ideal L0 demo.
gcs=struct('latitude_deg',0,'longitude_deg',0,'heightEllipsoid_m',0);
uav=struct('latitude_deg',0,'longitude_deg',0,'heightEllipsoid_m',1000);
rf=struct('frequency_Hz',900e6,'txPower_dBm',20, ...
    'txFeedLoss_dB',0,'txGain_dBi',0,'rxGain_dBi',0, ...
    'rxFeedLoss_dB',0,'otherLoss_dB',0);
telemetry=geodeticRfBaseline(gcs,uav,rf);
rf.frequency_Hz=5.735e9;
video=geodeticRfBaseline(gcs,uav,rf);
fprintf('SYNTHETIC: slant %.1f m, elev %.1f deg, azimuth undefined\n', ...
    telemetry.slantRange_m,telemetry.elevation_deg);
fprintf('900MHz L0: FSPL %.3f dB, Prx %.3f dBm\n', ...
    telemetry.link.pathLoss_dB,telemetry.link.rxPower_dBm);
fprintf('5.735GHz L0: FSPL %.3f dB, Prx %.3f dBm\n', ...
    video.link.pathLoss_dB,video.link.rxPower_dBm);
fprintf('Link margin unavailable until receiver thresholds are justified.\n');

