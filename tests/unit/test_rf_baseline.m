function tests = test_rf_baseline
%TEST_RF_BASELINE Independent synthetic Week 4 RF accounting references.
%   startupProject; r=runtests('tests/unit/test_rf_baseline.m'); assertSuccess(r)
%   All numerical scenario inputs ASSUMED. No equipment measurements.
    tests = functiontests(localfunctions);
end

function test_p525RoundedReference(tc)
% P.525 practical formula: 32.4+20log10(1000)+20log10(1)=92.4dB.
% Exact-c SI implementation differs ~0.048dB due to rounded constant.
    verifyEqual(tc,freeSpacePathLoss(1000,1e9),92.4,'AbsTol',0.06);
end


function testHighPrecisionP525IndependentReference(tc)
    % Independent wavelength-ratio reference, SI c=299792458 m/s.
    % This stricter synthetic case rejects c=3e8 approximations.
    verifyEqual(tc,freeSpacePathLoss(1000,900e6), ...
        91.532633410670,'AbsTol',1e-9);
end

function test_doubleDistanceAndFrequency(tc)
% Hand-rule: 20*log10(2) ~6.0206 dB.
    x = freeSpacePathLoss(1000,900e6);
    verifyEqual(tc,freeSpacePathLoss(2000,900e6)-x,6.0206,'AbsTol',1e-4);
    verifyEqual(tc,freeSpacePathLoss(1000,1800e6)-x,6.0206,'AbsTol',1e-4);
end

function test_domainChecks(tc)
    verifyTrue(tc,throwsAny(@()freeSpacePathLoss(0,1e9)));
    verifyTrue(tc,throwsAny(@()freeSpacePathLoss(1,-1e9)));
    verifyTrue(tc,throwsAny(@()freeSpacePathLoss(Inf,1e9)));
    verifyTrue(tc,throwsAny(@()freeSpacePathLoss(1,NaN)));
end

function test_handBudget(tc)
% ASSUMED: 1 km/1 GHz/+20 dBm, TX 2dB feed and 6dBi gain,
% RX 3dBi gain, 1dB feed, 2dB other; -110dBm threshold.
% EIRP=24dBm, Prx~24-92.45+3-1-2=-68.45dBm; margin~41.55dB.
    p=fixture(); p.receiverThreshold_dBm=-110;
    b=freeSpaceLinkBudget(p);
    verifyEqual(tc,b.txEIRP_dBm,24,'AbsTol',1e-10);
    verifyEqual(tc,b.rxPower_dBm,-68.45,'AbsTol',0.06);
    verifyEqual(tc,b.margin_dB,41.55,'AbsTol',0.06);
    verifyTrue(tc,b.marginAvailable);
end

function test_unknownThreshold(tc)
    b=freeSpaceLinkBudget(fixture());
    verifyFalse(tc,b.marginAvailable);
    verifyTrue(tc,isnan(b.margin_dB));
    verifyTrue(tc,isnan(b.receiverThreshold_dBm));
end

function test_signsAndRequiredLosses(tc)
    p=fixture(); b0=freeSpaceLinkBudget(p);
    p.txFeedLoss_dB=p.txFeedLoss_dB+1;
    b1=freeSpaceLinkBudget(p);
    verifyEqual(tc,b1.rxPower_dBm-b0.rxPower_dBm,-1,'AbsTol',1e-10);
    p=fixture(); p.rxGain_dBi=p.rxGain_dBi+1;
    b2=freeSpaceLinkBudget(p);
    verifyEqual(tc,b2.rxPower_dBm-b0.rxPower_dBm,1,'AbsTol',1e-10);
    p=rmfield(fixture(),'otherLoss_dB');
    verifyError(tc,@()freeSpaceLinkBudget(p),'rf:MissingParameter');
    p=fixture(); p.rxFeedLoss_dB=-1;
    verifyError(tc,@()freeSpaceLinkBudget(p),'rf:InvalidLoss');
    p=fixture(); p.txGain_dBi=NaN;
    verifyTrue(tc,throwsAny(@()freeSpaceLinkBudget(p)));
end

function p=fixture()
    p=struct('distance_m',1000,'frequency_Hz',1e9,'txPower_dBm',20, ...
        'txFeedLoss_dB',2,'txGain_dBi',6,'rxGain_dBi',3, ...
        'rxFeedLoss_dB',1,'otherLoss_dB',2);
end

function tf=throwsAny(fn)
    try
        fn(); tf=false;
    catch
        tf=true;
    end
end

