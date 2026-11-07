function studioExport(outDir, sourceSHA, miss)
% New derived exports only. Reuses existing scientific functions unchanged.
startupProject;
cfg=jsondecode(fileread('config/cp_l1_002_synthetic_overhead.json'));
v=jsondecode(fileread('config/cp_l1_002_metrics_envelope_assumed.json'));
ids={'overhead-0','overhead-5','overhead-20','wgs84-tracker'};
for j=1:numel(ids)
 tr=cfg.tracker;
 if j<4
  misses=[0 5 20]; selected=misses(j); if nargin>=3 && j==2, selected=miss; end
  t=(0:cfg.scenario.outputPeriod_s:cfg.scenario.duration_s)';
  tc=(0:cfg.scenario.commandPeriod_s:cfg.scenario.duration_s)';
  los=syntheticOverheadLos(t,cfg.scenario.eastSpeed_m_s(1),selected,cfg.scenario.heightUp_m(1),cfg.scenario.crossingTime_s);
  cmd=syntheticOverheadLos(tc,cfg.scenario.eastSpeed_m_s(1),selected,cfg.scenario.heightUp_m(1),cfg.scenario.crossingTime_s);
  inputConfig=cfg;inputConfig.selectedMiss_m=selected;
  frame='ASSUMED_LOCAL_ENU_STRAIGHT_LINE';
 else
  cfgW=jsondecode(fileread('config/week04_tracker_synthetic_case.json'));tr=cfgW.tracker;
  t=(0:cfgW.trajectory.outputStep_s:cfgW.trajectory.duration_s)';
  tc=(0:cfgW.commandPeriod_s:cfgW.trajectory.duration_s)';
  los=geoSeries(t,cfgW);cmd=geoSeries(tc,cfgW);inputConfig=cfgW;frame='WGS84_ECEF_ENU';
 end
 tr.commandTime_s=tc;tr.commandAz_deg=cmd.azimuth_deg;tr.commandEl_deg=cmd.elevation_deg;
 if j<4, tele=cfg.telemetry;vid=cfg.video;else,tele=cfgW.telemetry;vid=cfgW.video;end
 sim=simulateCommonTrackerLinks(t,los.azimuth_deg,los.elevation_deg,los.slantRange_m,tr,tele,vid);
 env=v.mechanicalEnvelope;env.panStartUnwrapped_deg=sim.pan_deg(1);
 mechanics=analyzeSampledPanEnvelope(t,sim.pan_deg,sim.tilt_deg,los.azimuth_deg,los.horizontalRange_m,env);
 samples=struct([]);
 for k=1:numel(t)
  phase='approach';if t(k)<v.phaseSpec.acquisitionEnd_s,phase='acquisition';elseif abs(t(k)-10)<=v.phaseSpec.overheadHalfWidth_s,phase='overhead';elseif t(k)>12,phase='exit';end
  if j==4,phase='tracking';end
  r=struct('time_s',t(k),'enu_m',[los.east_m(k),los.north_m(k),los.up_m(k)], ...
   'losAz_deg',los.azimuth_deg(k),'losEl_deg',los.elevation_deg(k),'range_m',los.slantRange_m(k), ...
   'pan_deg',sim.pan_deg(k),'tilt_deg',sim.tilt_deg(k),'keyhole',sim.keyholeActive(k), ...
   'geometryValid',sim.geometryValid(k),'commandAge_s',sim.commandAge_s(k),'phase',phase, ...
   'telemetry',sampleLink(sim.telemetry,k),'video',sampleLink(sim.video,k));
  if j==4,r.wgs84_deg_m=los.geodetic_deg_m(k,:);r.ecef_m=los.ecef_m(k,:);end
  if k==1,samples=r;else,samples(k)=r;end
 end
 exported=struct('schemaVersion',1,'id',ids{j},'sourceSHA',sourceSHA, ...
  'matlabVersion',version,'algorithmVersion','simulateCommonTrackerLinks@sourceSHA', ...
  'generatedAt',char(datetime('now','TimeZone','UTC','Format','yyyy-MM-dd''T''HH:mm:ss''Z''')), ...
  'provenance','ASSUMED','frame',frame,'videoStatus','RF_MODEL_ONLY_NO_FRAMES', ...
  'controllerPolicy','CP-L1-002 OPEN','inputConfig',inputConfig,'mechanics',mechanics, ...
  'phaseSpec',v.phaseSpec,'mechanicalEnvelope',env,'samples',samples);
 writeJson(fullfile(outDir,[ids{j} '.json']),exported);
 T=table(t,los.east_m,los.north_m,los.up_m,los.azimuth_deg,los.elevation_deg,sim.pan_deg,sim.tilt_deg,sim.telemetry.attenuation_dB,sim.video.attenuation_dB,'VariableNames',{'time_s','east_m','north_m','up_m','losAz_deg','losEl_deg','pan_deg','tilt_deg','telemetryAtten_dB','videoAtten_dB'});
 writetable(T,fullfile(outDir,[ids{j} '.csv']));
end
end
function s=sampleLink(link,k)
s=struct('attenuation_dB',link.attenuation_dB(k),'pathLoss_dB',link.pathLoss_dB(k),'rxPower_dBm',link.rxPower_dBm(k),'gain_dBi',link.gain_dBi(k),'margin_dB',link.margin_dB(k));
end
function los=geoSeries(t,c)
n=numel(t);e=zeros(n,1);north=e;u=e;az=e;el=e;horizontal=e;range=e;ecef=zeros(n,3);
[x0,y0,z0]=wgs84GeodeticToEcef(c.gcs.latitude_deg,c.gcs.longitude_deg,c.gcs.heightEllipsoid_m);
lat=c.trajectory.latitude_deg*ones(n,1);lon=c.trajectory.longitudeBase_deg+c.trajectory.longitudeAmplitude_deg*sin(2*pi*t/c.trajectory.duration_s);h=c.trajectory.ellipsoidHeight_m*ones(n,1);
for k=1:n
 [x,y,z]=wgs84GeodeticToEcef(lat(k),lon(k),h(k));ecef(k,:)=[x y z];
 [e(k),north(k),u(k)]=ecefDeltaToEnu(x-x0,y-y0,z-z0,c.gcs.latitude_deg,c.gcs.longitude_deg);
 [az(k),el(k),horizontal(k),range(k)]=enuToAzEl(e(k),north(k),u(k));
end
los=struct('time_s',t,'east_m',e,'north_m',north,'up_m',u,'azimuth_deg',az,'elevation_deg',el,'horizontalRange_m',horizontal,'slantRange_m',range,'geodetic_deg_m',[lat lon h],'ecef_m',ecef);
end
function writeJson(file,value)
fid=fopen(file,'w');assert(fid~=-1);cleanup=onCleanup(@()fclose(fid));fwrite(fid,jsonencode(value),'char');
end
