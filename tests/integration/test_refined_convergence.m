function tests=test_refined_convergence
tests=functiontests(localfunctions);
end
function testIndependentOutputGrid(tc)
% Same off-grid command arrivals, signed miss and physical inputs.
cfg=jsondecode(fileread('config/cp_l1_002_synthetic_overhead.json'));
for miss=[-0.01 0 0.01]
 commandT=(0:0.2:20)';cmd=syntheticOverheadLos(commandT,10,miss,100,10.053);
 tr=cfg.tracker;tr.commandLatency_s=0.103;
 tr.commandTime_s=commandT;tr.commandAz_deg=cmd.azimuth_deg;tr.commandEl_deg=cmd.elevation_deg;
 sims=cell(1,2);
 for j=1:2
  dt=[0.02 0.005];t=(0:dt(j):20)';los=syntheticOverheadLos(t,10,miss,100,10.053);
  sims{j}=simulateCommonTrackerLinks(t,los.azimuth_deg,los.elevation_deg,los.slantRange_m,tr,cfg.telemetry,cfg.video);
 end
 verifyEqual(tc,sims{1}.pan_deg,sims{2}.pan_deg(1:4:end),'AbsTol',1e-8);
 verifyEqual(tc,sims{1}.tilt_deg,sims{2}.tilt_deg(1:4:end),'AbsTol',1e-8);
 verifyEqual(tc,sims{1}.video.attenuation_dB,sims{2}.video.attenuation_dB(1:4:end),'AbsTol',1e-8);
end
end
function testPredeclaredContract(tc)
p=jsondecode(fileread('config/cp_l1_002_refined.json'));
verifyEqual(tc,p.outputSteps_s,[0.02;0.01;0.005]);
verifyEqual(tc,p.p95Tolerance_dB,0.2);
verifyEqual(tc,p.fractionTolerance,0.005);
verifyEqual(tc,p.separationTolerance_deg,0.2);
end
