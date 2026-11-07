% Diagnostic sensitivity only; no controller selection or physical acceptance.
cfg=jsondecode(fileread('config/cp_l1_002_synthetic_overhead.json'));
v=jsondecode(fileread('config/cp_l1_002_metrics_envelope_assumed.json'));
rows=struct([]); k=0;
for dt=[0.1 0.05 0.02]
 for commandDt=[0.2 0.1]
  for latency=[0.1 0.3]
   for crossing=[10 10.05]
    for miss=[-0.01 0 0.01 5]
     t=(0:dt:20)';tc=(0:commandDt:20)';
     los=syntheticOverheadLos(t,10,miss,100,crossing);
     cmd=syntheticOverheadLos(tc,10,miss,100,crossing);
     tr=cfg.tracker;tr.commandLatency_s=latency;
     tr.commandTime_s=tc;tr.commandAz_deg=cmd.azimuth_deg;
     tr.commandEl_deg=cmd.elevation_deg;
     sim=simulateCommonTrackerLinks(t,los.azimuth_deg,los.elevation_deg, ...
         los.slantRange_m,tr,cfg.telemetry,cfg.video);
     p=phaseSeparatedOverheadMetrics(los,sim,cfg.telemetry,cfg.video,v.phaseSpec);
     e=analyzeSampledPanEnvelope(t,sim.pan_deg,sim.tilt_deg, ...
         los.azimuth_deg,los.horizontalRange_m,v.mechanicalEnvelope);
     k=k+1;
     row=struct('dt_s',dt,'commandDt_s',commandDt, ...
         'latency_s',latency,'crossing_s',crossing,'miss_m',miss, ...
         'overheadVideoP95_dB',p.overhead.video.timeWeightedP95_dB, ...
         'exitVideoP95_dB',p.exit.video.timeWeightedP95_dB, ...
         'losResolved',e.losAzRateFullyObservable, ...
         'sampledLosMax_deg_s',e.maxFiniteLosRateDemand_deg_s, ...
         'panNetEstimate_deg',e.netPanTravelEstimate_deg, ...
         'stopEstimate',e.panHardStopEstimateViolated, ...
         'cableEstimate',e.cableBudgetEstimateViolated, ...
         'sampledPanAccelMax_deg_s2',e.maxAbsSampledPanAcceleration_deg_s2);
     if k==1,rows=row;else,rows(k)=row;end
    end
   end
  end
 end
end
sensitivityTable=struct2table(rows);
disp('ASSUMED sensitivity sweep: 96 cases; not peak rates or physical acceleration.');
disp(sensitivityTable);
