% Supplemental diagnostics for all phases/links; no physical acceptance.
phaseRows=struct([]); traceRows=struct([]); q=0;
for r=1:height(phaseEnvelopeTable)
    row=phaseEnvelopeTable(r,:);
    los=syntheticOverheadLos(t,row.speed_m_s,row.miss_m,row.height_m,cfg.scenario.crossingTime_s);
    cmd=syntheticOverheadLos(tc,row.speed_m_s,row.miss_m,row.height_m,cfg.scenario.crossingTime_s);
    tr=cfg.tracker;tr.keyholeElevation_deg=row.keyhole_deg;
    tr.commandTime_s=tc;tr.commandAz_deg=cmd.azimuth_deg;tr.commandEl_deg=cmd.elevation_deg;
    sim=simulateCommonTrackerLinks(t,los.azimuth_deg,los.elevation_deg,los.slantRange_m,tr,cfg.telemetry,cfg.video);
    phase=phaseSeparatedOverheadMetrics(los,sim,cfg.telemetry,cfg.video,v.phaseSpec);
    env=analyzeSampledPanEnvelope(t,sim.pan_deg,sim.tilt_deg,los.azimuth_deg,los.horizontalRange_m,v.mechanicalEnvelope);
    names={'acquisition','approach','overhead','exit'};links={'telemetry','video'};
    for a=1:4
        for b=1:2
            s=phase.(names{a}).(links{b});q=q+1;
            newPhaseRow=struct('scenario',r,'phase',names{a},'link',links{b},'duration_s',s.duration_s, ...
                'P50_dB',s.timeWeightedP50_dB,'P95_dB',s.timeWeightedP95_dB, ...
                'capFraction',s.timeFractionAtCap,'above3dBFraction',s.timeFractionPenaltyAboveThreshold, ...
                'uncappedAngleP95_deg',s.timeWeightedSeparationP95_deg);
            if q==1,phaseRows=newPhaseRow;else,phaseRows(q)=newPhaseRow;end
        end
    end
    traces(r)=struct('scenario',row,'los',los,'sim',sim,'phase',phase,'envelope',env);
end
writetable(struct2table(phaseRows),fullfile(out,'192-phase-link-rows.csv'));
save(fullfile(out,'all-scenario-traces.mat'),'traces','cfg','v');

