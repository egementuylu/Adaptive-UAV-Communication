function tests = test_geo_rf_slice
%TEST_GEO_RF_SLICE Synthetic WGS84->LOS->RF end-to-end examples.
%   startupProject; r=runtests('tests/integration/test_geo_rf_slice.m');
%   assertSuccess(r)
    tests = functiontests(localfunctions);
end

function test_verticalOneKm(tc)
    g=site(0); u=site(1000);
    r=geodeticRfBaseline(g,u,rfFixture(900e6));
    verifyTrue(tc,isnan(r.azimuth_deg));
    verifyEqual(tc,r.elevation_deg,90,'AbsTol',1e-8);
    verifyEqual(tc,r.slantRange_m,1000,'AbsTol',1e-6);
    verifyEqual(tc,r.link.pathLoss_dB,91.53,'AbsTol',0.06);
    verifyFalse(tc,r.link.marginAvailable);
end

function test_twoIndependentCarriers(tc)
% 900MHz and 5.735GHz are separate synthetic channel scenarios.
    g=site(0); u=site(1000);
    t=geodeticRfBaseline(g,u,rfFixture(900e6));
    v=geodeticRfBaseline(g,u,rfFixture(5.735e9));
    verifyEqual(tc,t.slantRange_m,v.slantRange_m,'AbsTol',1e-9);
    verifyEqual(tc,v.link.pathLoss_dB-t.link.pathLoss_dB, ...
        20*log10(5.735/0.9),'AbsTol',1e-10);
end

function test_rangeOverrideAndZeroRangeRejected(tc)
    g=site(0); u=site(1000); p=rfFixture(900e6);
    p.distance_m=42;
    verifyError(tc,@()geodeticRfBaseline(g,u,p),'rf:RangeMustComeFromGeometry');
    verifyError(tc,@()geodeticRfBaseline(g,g,rfFixture(900e6)), ...
        'rf:UndefinedLinkDistance');
end

function p=site(h)
    p=struct('latitude_deg',0,'longitude_deg',0,'heightEllipsoid_m',h);
end

function p=rfFixture(f)
% ALL values ASSUMED; zero gains/losses ONLY for isotropic L0 test.
    p=struct('frequency_Hz',f,'txPower_dBm',20, ...
        'txFeedLoss_dB',0,'txGain_dBi',0,'rxGain_dBi',0, ...
        'rxFeedLoss_dB',0,'otherLoss_dB',0);
end

