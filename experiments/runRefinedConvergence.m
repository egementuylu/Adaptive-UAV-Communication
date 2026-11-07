function [metrics,deltas,manifest]=runRefinedConvergence(outDir)
% Separate S1 profile. Command stream, latency and RF do not vary with dt.
cfg=jsondecode(fileread('config/cp_l1_002_synthetic_overhead.json'));
v=jsondecode(fileread('config/cp_l1_002_metrics_envelope_assumed.json'));
manifest=jsondecode(fileread('config/cp_l1_002_refined.json'));
cases=repmat(makeCase(0,'',0,0,0,0,0),1,0); k=0;
for speed=cfg.scenario.eastSpeed_m_s'
 for miss=cfg.scenario.northMiss_m'
  for h=cfg.scenario.heightUp_m'
   for threshold=cfg.comparisonThresholds_deg'
    k=k+1;cases(k)=makeCase(k,'base24',speed,miss,h,threshold,cfg.scenario.crossingTime_s);
   end
  end
 end
end
assert(k==24);
for crossing=manifest.sensitivityCrossing_s'
 for miss=manifest.sensitivityMiss_m'
  k=k+1;cases(k)=makeCase(k,'signed-offgrid',10,miss,100,85,crossing);
 end
end
rows=struct([]); n=0;
for c=cases
 tc=(0:cfg.scenario.commandPeriod_s:cfg.scenario.duration_s)';
 cmd=syntheticOverheadLos(tc,c.speed_m_s,c.miss_m,c.height_m,c.crossing_s);
 tr=cfg.tracker;tr.keyholeElevation_deg=c.keyhole_deg;
 tr.commandTime_s=tc;tr.commandAz_deg=cmd.azimuth_deg;tr.commandEl_deg=cmd.elevation_deg;
 for dt=manifest.outputSteps_s'
  t=(0:dt:cfg.scenario.duration_s)';
  los=syntheticOverheadLos(t,c.speed_m_s,c.miss_m,c.height_m,c.crossing_s);
  sim=simulateCommonTrackerLinks(t,los.azimuth_deg,los.elevation_deg,los.slantRange_m,tr,cfg.telemetry,cfg.video);
  p=phaseSeparatedOverheadMetrics(los,sim,cfg.telemetry,cfg.video,v.phaseSpec);
  for phase={'acquisition','approach','overhead','exit'}
   for link={'telemetry','video'}
    q=p.(phase{1}).(link{1});r=c;r.profile=string(manifest.profile);
    r.dt_s=dt;r.commandDt_s=cfg.scenario.commandPeriod_s;r.latency_s=tr.commandLatency_s;
    r.link=string(link{1});r.phase=string(phase{1});r.start_s=q.start_s;r.end_s=q.end_s;
    r.P95_dB=q.timeWeightedP95_dB;r.capFraction=q.timeFractionAtCap;
    r.above3dBFraction=q.timeFractionPenaltyAboveThreshold;
    r.separationP95_deg=q.timeWeightedSeparationP95_deg;
    n=n+1;if n==1,rows=r;else,rows(n)=r;end
   end
  end
 end
 fprintf('Refined case %d/%d complete\n',c.caseId,numel(cases));
end
metrics=struct2table(rows);dr=struct([]);n=0;
fields={'P95_dB','capFraction','above3dBFraction','separationP95_deg'};
tol=[manifest.p95Tolerance_dB manifest.fractionTolerance manifest.fractionTolerance manifest.separationTolerance_deg];
for i=1:height(metrics)
 a=metrics(i,:);j=find(abs(manifest.outputSteps_s-a.dt_s)<1e-12);
 if j==numel(manifest.outputSteps_s),continue,end
 b=metrics(metrics.caseId==a.caseId & metrics.link==a.link & metrics.phase==a.phase & ...
  abs(metrics.dt_s-manifest.outputSteps_s(j+1))<1e-12,:);
 assert(height(b)==1);
 r=table2struct(a);r.finerDt_s=b.dt_s;r.finestPair=j==2;r.pass=true;
 for f=1:4
  key=fields{f};delta=b.(key)-a.(key);
  r.(['signedDelta_' key])=delta;r.(['absDelta_' key])=abs(delta);
  r.(['pass_' key])=abs(delta)<=tol(f);r.pass=r.pass && abs(delta)<=tol(f);
 end
 n=n+1;if n==1,dr=r;else,dr(n)=r;end
end
deltas=struct2table(dr);
if nargin>0
 writetable(metrics,fullfile(outDir,'refined-metrics.csv'));
 writetable(deltas,fullfile(outDir,'successive-deltas.csv'));
 writetable(deltas(deltas.finestPair & ~deltas.pass,:),fullfile(outDir,'convergence-exceptions.csv'));
 manifest.baseConfigSnapshot=cfg;manifest.phaseConfigSnapshot=v;
 manifest.pass=all(deltas.pass(deltas.finestPair));
 fid=fopen(fullfile(outDir,'refined-manifest.json'),'w');fprintf(fid,'%s',jsonencode(manifest,PrettyPrint=true));fclose(fid);
 figure('Visible','off');
 tiledlayout(2,1);nexttile;
 plot(deltas.absDelta_P95_dB,'.');yline(manifest.p95Tolerance_dB);ylabel('Successive P95 delta [dB]');grid on;
 nexttile;plot(deltas.absDelta_separationP95_deg,'.');yline(manifest.separationTolerance_deg);ylabel('3D separation delta [deg]');xlabel('Case/link/phase/pair row');grid on;
 saveas(gcf,fullfile(outDir,'convergence.png'));savefig(gcf,fullfile(outDir,'convergence.fig'));
 fprintf('S1 FINEST-PAIR ALL-METRIC PASS=%d; exceptions=%d\n',manifest.pass,sum(deltas.finestPair & ~deltas.pass));
end
end
function c=makeCase(id,group,speed,miss,h,threshold,crossing)
c=struct('caseId',id,'caseGroup',string(group),'speed_m_s',speed,'miss_m',miss, ...
 'height_m',h,'keyhole_deg',threshold,'crossing_s',crossing);
end

