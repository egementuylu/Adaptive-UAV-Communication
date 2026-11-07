% DEMO_CP_L1_002_OVERHEAD - research diagnostics only, NOT approved policy.
% From repository root:
%   startupProject
%   run('experiments/demo_cp_l1_002_overhead.m')
% Results are ASSUMED, uncalibrated RF, and never field evidence.
cfg=jsondecode(fileread('config/cp_l1_002_synthetic_overhead.json'));
assert(strcmp(cfg.provenance,'ASSUMED'));
t=(0:cfg.scenario.outputPeriod_s:cfg.scenario.duration_s)';
tCommand=(0:cfg.scenario.commandPeriod_s:cfg.scenario.duration_s)';
nr=0;
rows=struct('speed_m_s',{},'miss_m',{},'height_m',{}, ...
    'keyholeThreshold_deg',{},'maxElevation_deg',{}, ...
    'keyholeSamples',{},'panRateExceeded',{}, ...
    'videoP95_dB',{},'videoTimeAbove3dB',{});
for speed=reshape(cfg.scenario.eastSpeed_m_s,1,[])
    for miss=reshape(cfg.scenario.northMiss_m,1,[])
        for h=reshape(cfg.scenario.heightUp_m,1,[])
            los=syntheticOverheadLos(t,speed,miss,h, ...
                cfg.scenario.crossingTime_s);
            command=syntheticOverheadLos(tCommand,speed,miss,h, ...
                cfg.scenario.crossingTime_s);
            for threshold=reshape(cfg.comparisonThresholds_deg,1,[])
                tracker=cfg.tracker;
                tracker.keyholeElevation_deg=threshold;
                tracker.commandTime_s=tCommand;
                tracker.commandAz_deg=command.azimuth_deg;
                tracker.commandEl_deg=command.elevation_deg;
                out=simulateCommonTrackerLinks(t,los.azimuth_deg, ...
                    los.elevation_deg,los.slantRange_m,tracker, ...
                    cfg.telemetry,cfg.video);
                metric=overheadDiagnosticMetrics(los,out,tracker, ...
                    cfg.penaltyThreshold_dB);
                nr=nr+1;
                rows(nr)=struct('speed_m_s',speed, ...
                    'miss_m',miss,'height_m',h, ...
                    'keyholeThreshold_deg',threshold, ...
                    'maxElevation_deg',metric.maximumElevation_deg, ...
                    'keyholeSamples',metric.keyholeSampleCount, ...
                    'panRateExceeded',metric.sampledPanRateExceededCount, ...
                    'videoP95_dB',metric.video.penaltyP95_dB, ...
                    'videoTimeAbove3dB', ...
                        metric.video.fractionTimePenaltyAboveThreshold);
            end
        end
    end
end
T=struct2table(rows);
disp('UNVALIDATED SYNTHETIC DIAGNOSTICS — NOT a policy ranking:');
disp(T);
fprintf(['Each comparison includes overhead/keyhole cases; no policy is ' ...
    'approved, hardware-safe, or publication-validated.\n']);

% Show diagnostic plotting for a central illustrative case, without
% inferring physical antenna tracking performance.
v=cfg.scenario.eastSpeed_m_s(1);
miss=cfg.scenario.northMiss_m(1);
h=cfg.scenario.heightUp_m(1);
l=syntheticOverheadLos(t,v,miss,h,cfg.scenario.crossingTime_s);
c=syntheticOverheadLos(tCommand,v,miss,h, ...
    cfg.scenario.crossingTime_s);
tracker=cfg.tracker;
tracker.commandTime_s=tCommand;
tracker.commandAz_deg=c.azimuth_deg;
tracker.commandEl_deg=c.elevation_deg;
result=simulateCommonTrackerLinks(t,l.azimuth_deg,l.elevation_deg, ...
    l.slantRange_m,tracker,cfg.telemetry,cfg.video);

figure('Name','CP-L1-002 SYNTHETIC overhead diagnostic — NOT SAFETY APPROVED');
tiledlayout(3,1);
nexttile;
plot(t,l.elevation_deg,'k-',t,result.tilt_deg,'b-');
ylabel('Elevation [deg]');grid on;
legend('LOS','Mount');
nexttile;
plot(t,l.azimuth_deg,'k-',t,result.pan_deg,'r-');
ylabel('Azimuth [deg]');grid on;
legend('LOS (undefined at zenith)','Mount');
nexttile;
plot(t,result.telemetry.attenuation_dB,'b-', ...
    t,result.video.attenuation_dB,'r-');
xlabel('Time [s]');ylabel('Assumed pointing penalty [dB]');
legend('900 MHz telemetry','5.735 GHz video');grid on;

