% DEMO_CP_L1_002_PHASES_ENVELOPE - ASSUMED, NOT physical acceptance.
% From repository root:
% startupProject
% run('experiments/demo_cp_l1_002_phases_envelope.m')
cfg=jsondecode(fileread('config/cp_l1_002_synthetic_overhead.json'));
v=jsondecode(fileread('config/cp_l1_002_metrics_envelope_assumed.json'));
assert(strcmp(cfg.provenance,'ASSUMED'));
assert(strcmp(v.provenance,'ASSUMED'));
t=(0:cfg.scenario.outputPeriod_s:cfg.scenario.duration_s)';
tc=(0:cfg.scenario.commandPeriod_s:cfg.scenario.duration_s)';
rows=struct([]);
idx=0;
for speed=reshape(cfg.scenario.eastSpeed_m_s,1,[])
    for miss=reshape(cfg.scenario.northMiss_m,1,[])
        for h=reshape(cfg.scenario.heightUp_m,1,[])
            los=syntheticOverheadLos(t,speed,miss,h,cfg.scenario.crossingTime_s);
            cmd=syntheticOverheadLos(tc,speed,miss,h,cfg.scenario.crossingTime_s);
            for threshold=reshape(cfg.comparisonThresholds_deg,1,[])
                tr=cfg.tracker;
                tr.keyholeElevation_deg=threshold;
                tr.commandTime_s=tc;
                tr.commandAz_deg=cmd.azimuth_deg;
                tr.commandEl_deg=cmd.elevation_deg;
                sim=simulateCommonTrackerLinks(t,los.azimuth_deg, ...
                    los.elevation_deg,los.slantRange_m,tr, ...
                    cfg.telemetry,cfg.video);
                phase=phaseSeparatedOverheadMetrics(los,sim, ...
                    cfg.telemetry,cfg.video,v.phaseSpec);
                env=analyzeSampledPanEnvelope(t,sim.pan_deg, ...
                    sim.tilt_deg,los.azimuth_deg, ...
                    los.horizontalRange_m,v.mechanicalEnvelope);
                idx=idx+1;
                row=struct('speed_m_s',speed,'miss_m',miss, ...
                    'height_m',h,'keyhole_deg',threshold, ...
                    'acqVideoP95_dB',phase.acquisition.video.timeWeightedP95_dB, ...
                    'overheadVideoP95_dB',phase.overhead.video.timeWeightedP95_dB, ...
                    'overheadVideoCapFrac',phase.overhead.video.timeFractionAtCap, ...
                    'overheadVideoAbove3dBFrac', ...
                        phase.overhead.video.timeFractionPenaltyAboveThreshold, ...
                    'overheadAngleP95_deg', ...
                        phase.overhead.video.timeWeightedSeparationP95_deg, ...
                    'panTravelEstimate_deg',env.totalAbsoluteTravelEstimate_deg, ...
                    'panNetEstimate_deg',env.netPanTravelEstimate_deg, ...
                    'panHardStopEstimateViolated',env.panHardStopEstimateViolated, ...
                    'cableBudgetEstimateViolated',env.cableBudgetEstimateViolated, ...
                    'maxLosRateDemand_deg_s',env.maxFiniteLosRateDemand_deg_s, ...
                    'losAzRateUndefinedIntervalCount',env.losAzRateUndefinedIntervalCount, ...
                    'losSampledRateHeuristicPassed',env.losSampledRateHeuristicPassed, ...
                    'halfTurnAmbiguousCount',numel(env.halfTurnAmbiguousIntervals));
                row.losUnderresolvedCount=numel(env.losUnderresolvedIntervals);
                row.losHalfTurnAmbiguousCount=numel(env.losHalfTurnAmbiguousIntervals);
                row.losNearOriginCount=numel(env.losNearOriginIntervals);
                row.panAccelSampleViolated=env.panAccelSampleViolated;
                row.tiltAccelSampleViolated=env.tiltAccelSampleViolated;
                row.maxSampledPanAccel_deg_s2=env.maxAbsSampledPanAcceleration_deg_s2;
                row.maxSampledTiltAccel_deg_s2=env.maxAbsSampledTiltAcceleration_deg_s2;
                row.accelerationModel=string(env.accelerationModel);
                row.panConstraintInterpretation=string(env.panConstraintInterpretation);
                % Every phase and link has identical export coverage.
                for phaseName={'acquisition','approach','overhead','exit'}
                    for linkName={'video','telemetry'}
                        q=phase.(phaseName{1}).(linkName{1});
                        prefix=[phaseName{1},'_',linkName{1},'_'];
                        row.([prefix,'P95_dB'])=q.timeWeightedP95_dB;
                        row.([prefix,'capFrac'])=q.timeFractionAtCap;
                        row.([prefix,'above3dBFrac'])=q.timeFractionPenaltyAboveThreshold;
                    end
                end
                if idx==1
                    rows=row;
                else
                    rows(idx)=row;
                end
            end
        end
    end
end
phaseEnvelopeTable=struct2table(rows);
disp('ASSUMED/UNVALIDATED 24-row phase and mechanical diagnostics (NOT policy ranking):')
disp(phaseEnvelopeTable);
fprintf(['Warning: pan travel is sampled shortest-path estimate; no actual ' ...
    'unwrapped encoder or field mechanical constraints are measured.\n']);
fprintf(['No policy selection: still only two keyhole thresholds of one ' ...
    'unapproved pan-hold controller. CP-L1-002 remains OPEN.\n']);

% One graphical example: initial acquisition versus zenith window.
los=syntheticOverheadLos(t,cfg.scenario.eastSpeed_m_s(1), ...
    cfg.scenario.northMiss_m(1),cfg.scenario.heightUp_m(1), ...
    cfg.scenario.crossingTime_s);
cmd=syntheticOverheadLos(tc,cfg.scenario.eastSpeed_m_s(1), ...
    cfg.scenario.northMiss_m(1),cfg.scenario.heightUp_m(1), ...
    cfg.scenario.crossingTime_s);
tr=cfg.tracker;
tr.commandTime_s=tc;
tr.commandAz_deg=cmd.azimuth_deg;
tr.commandEl_deg=cmd.elevation_deg;
sim=simulateCommonTrackerLinks(t,los.azimuth_deg, ...
    los.elevation_deg,los.slantRange_m,tr,cfg.telemetry,cfg.video);
env=analyzeSampledPanEnvelope(t,sim.pan_deg,sim.tilt_deg, ...
    los.azimuth_deg,los.horizontalRange_m,v.mechanicalEnvelope);
figure('Name','CP-L1-002 UNVALIDATED acquisition vs overhead diagnostics');
tiledlayout(3,1);
nexttile;
plot(t,sim.video.attenuation_dB);
xline(v.phaseSpec.acquisitionEnd_s,'--');
xline(cfg.scenario.crossingTime_s-v.phaseSpec.overheadHalfWidth_s,':');
xline(cfg.scenario.crossingTime_s+v.phaseSpec.overheadHalfWidth_s,':');
ylabel('Assumed video penalty [dB]');grid on;
nexttile;
plot(t,env.panUnwrappedEstimate_deg);
yline(v.mechanicalEnvelope.panMin_deg,'--');
yline(v.mechanicalEnvelope.panMax_deg,'--');
ylabel('Estimated pan [deg]');grid on;
nexttile;
plot(t(1:end-1),abs(env.sampledLosAzRateDemand_deg_s),'k-', ...
    t(1:end-1),abs(env.sampledPanRate_deg_s),'b-');
yline(v.mechanicalEnvelope.panRate_deg_s,'--');
ylabel('Rate [deg/s]');xlabel('Time [s]');grid on;
legend('Sampled LOS chord-average rate','Estimated mount pan rate','Assumed limit');

