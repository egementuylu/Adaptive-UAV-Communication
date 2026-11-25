function tests=test_two_ray_channel
% CP TWIN 004 Stage 2 (2a/2b): flat-ground two-ray excess loss, Rician
% fading, and their use in the twin (W14-TWIN-V5). Hand values and limits.
    tests=functiontests(localfunctions);
end

function setupOnce(tc)
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(fullfile(root,'experiments'));
    cfg=jsondecode(fileread(fullfile(root,'config','week13_interaction_design.json')));
    cfg.week12=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
    lqe=jsondecode(fileread(fullfile(root,'config','week10_lqe_design.json')));
    v4=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v4.json'))); v4.lqe=lqe;
    v5=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v5.json'))); v5.lqe=lqe;
    tc.TestData.cfg=twinDesignOverrides(cfg,v5); tc.TestData.v4=v4; tc.TestData.v5=v5;
    o=rmfield(v5.nominal,'class'); o.predictor="hold"; o.outageStart_s=30; o.outageDuration_s=10;
    tc.TestData.opt=o;
    tc.TestData.orbit=twinTrack(v5,"SYN_orbit","",120);
    tc.TestData.pec=struct('epsR',1e12,'sigma_S_m',0,'polarization',"H");   % Gamma -> -1
end

% ---- two-ray -----------------------------------------------------------
function testFreeSpaceLimit(tc)
    g=struct('epsR',15,'sigma_S_m',0.005,'polarization',"V");
    r=twoRayExcessLoss([10;500;3000],[60;60;120],2,5.735e9,g,0);
    verifyEqual(tc,r.excess_dB,zeros(3,1),'AbsTol',1e-12);
end

function testFarFieldFourthPowerLaw(tc)
    % Gamma = -1, d >> hu*hs/lambda: |F| ~ k*2*hu*hs/d, i.e. the d^-4 regime
    f=915e6; lambda=299792458/f; d=2000; hu=10; hs=2;
    r=twoRayExcessLoss(d,hu,hs,f,tc.TestData.pec,1);
    verifyEqual(tc,r.excess_dB,-20*log10(4*pi*hu*hs/(lambda*d)),'AbsTol',0.1);
    verifyEqual(tc,real(r.gamma),-1,'AbsTol',1e-5);
end

function testNullAndPeakForPerfectReflection(tc)
    f=5.735e9; lambda=299792458/f; hu=60; hs=2;
    dr=@(d) sqrt(d^2+(hu+hs)^2)-sqrt(d^2+(hu-hs)^2);
    dNull=fzero(@(d) dr(d)-lambda,[1 1e5]);          % path difference = 1 wavelength
    dPeak=fzero(@(d) dr(d)-lambda/2,[1 1e5]);        % half a wavelength
    rn=twoRayExcessLoss(dNull,hu,hs,f,tc.TestData.pec,1);
    rp=twoRayExcessLoss(dPeak,hu,hs,f,tc.TestData.pec,1);
    verifyGreaterThan(tc,rn.excess_dB,20);           % deep null (only R1/R2 < 1 is left)
    verifyEqual(tc,rp.excess_dB,-20*log10(2),'AbsTol',0.2);   % up to +6 dB
end

function testFresnelLimits(tc)
    % normal incidence: |Gamma_V| = |Gamma_H| = (sqrt(eps)-1)/(sqrt(eps)+1), opposite signs
    gv=struct('epsR',15,'sigma_S_m',0,'polarization',"V"); gh=gv; gh.polarization="H";
    rv=twoRayExcessLoss(0,500,2,915e6,gv,1); rh=twoRayExcessLoss(0,500,2,915e6,gh,1);
    want=(sqrt(15)-1)/(sqrt(15)+1);
    verifyEqual(tc,real(rv.gamma),want,'AbsTol',1e-12);
    verifyEqual(tc,real(rh.gamma),-want,'AbsTol',1e-12);
    % grazing incidence: Gamma -> -1 for both polarizations
    rv=twoRayExcessLoss(5e4,1,1,915e6,gv,1); rh=twoRayExcessLoss(5e4,1,1,915e6,gh,1);
    verifyLessThan(tc,abs(rv.gamma+1),0.05); verifyLessThan(tc,abs(rh.gamma+1),0.05);
    verifyEqual(tc,rv.grazing_deg,rad2deg(atan(2/5e4)),'AbsTol',1e-12);
end

function testTwoRayInputGuards(tc)
    g=struct('epsR',15,'sigma_S_m',0.005,'polarization',"X");
    verifyError(tc,@()twoRayExcessLoss(100,50,2,915e6,g,1),'rf:InvalidInput');
    g.polarization="V";
    verifyError(tc,@()twoRayExcessLoss(100,50,2,915e6,g,-0.1),'rf:InvalidInput');
    verifyError(tc,@()twoRayExcessLoss(100,50,2,915e6,rmfield(g,'epsR'),1),'rf:InvalidInput');
end

% ---- Rician fading -----------------------------------------------------
function testRicianPowerAndK(tc)
    t=(0:2e5-1)'; K_dB=12; K=10^(K_dB/10);
    r=ricianFadeLoss(t,K_dB,1e-3,RandStream('mt19937ar','Seed',7));   % independent samples
    h=r.h;
    verifyEqual(tc,mean(abs(h).^2),1,'AbsTol',0.01);                    % E|h|^2 = 1
    Khat=abs(mean(h))^2/var(h);                                         % direct / diffuse power
    verifyEqual(tc,Khat,K,'RelTol',0.05);
    verifyEqual(tc,r.fade_dB,-20*log10(abs(h)),'AbsTol',1e-12);
end

function testRicianCorrelationAndSeed(tc)
    t=(0:0.1:2e4)'; Tc=0.5; K=10^(10/10);
    r=ricianFadeLoss(t,10,Tc,RandStream('mt19937ar','Seed',3));
    w=(r.h-sqrt(K/(K+1)))/sqrt(1/(K+1));                                % diffuse part
    rho=real(mean(w(2:end).*conj(w(1:end-1))))/mean(abs(w).^2);
    verifyEqual(tc,rho,exp(-0.1/Tc),'AbsTol',0.02);
    r2=ricianFadeLoss(t,10,Tc,RandStream('mt19937ar','Seed',3));
    verifyEqual(tc,r2.h,r.h);
end

% ---- in the twin (V5) --------------------------------------------------
function testV5KeepsV4AndAddsColumns(tc)
    d=tc.TestData;
    for f=["scenarios","configurations","nominal","telemetryLink","overrides","windows","synthetic"]
        verifyEqual(tc,d.v5.(f),d.v4.(f),f);
    end
    verifyEqual(tc,d.v5.timeline,[d.v4.timeline;{'telemetryChannelLoss_dB';'videoChannelLoss_dB'}]);
end

function testChannelLowersRxPowerByItsOwnColumn(tc)
    % same track, same seed: V5 received power = V4 received power - channel loss
    d=tc.TestData; c4=twinDesignOverrides(d.cfg,d.v4);
    A=digitalTwinRun(d.orbit,c4,d.v4,d.opt);
    B=digitalTwinRun(d.orbit,d.cfg,d.v5,d.opt);
    ok=~isnan(A.timeline.videoRxPower_dBm);
    verifyEqual(tc,B.timeline.videoRxPower_dBm(ok),A.timeline.videoRxPower_dBm(ok)-B.timeline.videoChannelLoss_dB(ok),'AbsTol',1e-9);
    verifyEqual(tc,B.timeline.telemetryRxPower_dBm(ok),A.timeline.telemetryRxPower_dBm(ok)-B.timeline.telemetryChannelLoss_dB(ok),'AbsTol',1e-9);
    verifyEqual(tc,B.timeline.trackerPan_deg,A.timeline.trackerPan_deg);   % pointing is unchanged
    verifyLessThan(tc,B.summary.l0MaxError_dB,1e-9);                      % L0 includes the channel
    verifyTrue(tc,isfield(B.summary,'videoChannelLossP95_dB'));
end

function testExtraLossOnlyIsAConstantShift(tc)
    d=tc.TestData; tw=d.v5;
    tw.channel.groundReflection.enabled=false; tw.channel.fading.enabled=false;
    tw.channel.telemetry.extraLoss_dB=7; tw.channel.video.extraLoss_dB=7;
    B=digitalTwinRun(d.orbit,d.cfg,tw,d.opt);
    ok=~isnan(B.timeline.videoRxPower_dBm);
    verifyEqual(tc,B.timeline.videoChannelLoss_dB(ok),7*ones(nnz(ok),1),'AbsTol',1e-12);
    verifyEqual(tc,B.timeline.telemetryChannelLoss_dB(ok),7*ones(nnz(ok),1),'AbsTol',1e-12);
end
