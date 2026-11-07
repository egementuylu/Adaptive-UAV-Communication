function tests=test_propagation_candidates
    tests=functiontests(localfunctions);
end
function testDecadeReference(tc)
% Independent hand example: n=3, 100m to 1km adds 30dB.
    r=comparePropagationCandidates(fixture(),struct('model','log-distance','referenceDistance_m',100,'exponent',3));
    verifyEqual(tc,diff(r.pathLoss_dB),30,'AbsTol',1e-10);
    verifyEqual(tc,r.pathLoss_dB(2),101.532633410670,'AbsTol',1e-9);
end
function testExponentTwoRecoversFSPL(tc)
    s=fixture(); s.distance_m=[100 400 1000];
    r=comparePropagationCandidates(s,struct('model','log-distance','referenceDistance_m',100,'exponent',2));
    verifyEqual(tc,r.deltaFromFSPL_dB,zeros(3,1),'AbsTol',1e-10);
end
function testReferenceAnchor(tc)
    s=fixture();s.distance_m=100;
    a=comparePropagationCandidates(s,struct('model','fspl'));
    b=comparePropagationCandidates(s,struct('model','log-distance','referenceDistance_m',100,'exponent',4));
    verifyEqual(tc,a.pathLoss_dB,b.pathLoss_dB,'AbsTol',1e-10);
end
function testNoBelowReferenceExtrapolation(tc)
    s=fixture();s.distance_m=99;
    verifyError(tc,@()comparePropagationCandidates(s,struct('model','log-distance','referenceDistance_m',100,'exponent',3)),'propagation:BelowReference');
end
function testMeasuredAndUnknownLOSReject(tc)
    s=fixture();s.provenance='MEASURED';
    verifyError(tc,@()comparePropagationCandidates(s,struct('model','fspl')),'propagation:SyntheticOnly');
    s=fixture();s.los=false;
    verifyError(tc,@()comparePropagationCandidates(s,struct('model','fspl')),'propagation:Applicability');
end
function testLinkAndGeometryReject(tc)
    s=fixture();s.linkId='rc2400';
    verifyError(tc,@()comparePropagationCandidates(s,struct('model','fspl')),'propagation:Link');
    s=fixture();s.frequency_provenance='MEASURED';
    verifyError(tc,@()comparePropagationCandidates(s,struct('model','fspl')),'propagation:FrequencyProvenance');
    s=fixture();s.distance_m=1;
    verifyError(tc,@()comparePropagationCandidates(s,struct('model','fspl')),'propagation:Geometry');
end
function testUnimplementedAndMissingReject(tc)
    verifyError(tc,@()comparePropagationCandidates(fixture(),struct('model','two-ray')),'propagation:Unimplemented');
    verifyError(tc,@()comparePropagationCandidates(fixture(),struct('model','log-distance')),'propagation:MissingInput');
end
function testDomainReject(tc)
    for x=[0 -1 NaN Inf]
        s=fixture();s.distance_m=x;
        verifyTrue(tc,throws(@()comparePropagationCandidates(s,struct('model','fspl'))));
        verifyTrue(tc,throws(@()comparePropagationCandidates(fixture(),struct('model','log-distance','referenceDistance_m',100,'exponent',x))));
    end
end
function s=fixture()
    s=struct('linkId','telemetry900','frequency_Hz',900e6,'frequency_provenance','ASSUMED','distance_m',[100 1000], ...
        'txHeight_m',50,'rxHeight_m',2,'environment','ideal-unobstructed','los',true,'provenance','ASSUMED');
end
function testConfiguredChannelUsedWithoutOverride(tc)
    s=fixture();s.frequency_Hz=915e6;
    r=comparePropagationCandidates(s,struct('model','fspl'));
    verifyEqual(tc,r.pathLoss_dB(2),91.676205102910,'AbsTol',1e-8);
    s.frequency_Hz=902e6;a=comparePropagationCandidates(s,struct('model','fspl'));
    s.frequency_Hz=928e6;b=comparePropagationCandidates(s,struct('model','fspl'));
    verifyGreaterThan(tc,b.pathLoss_dB,a.pathLoss_dB);
end
function tf=throws(fn)
    try,fn();tf=false;catch,tf=true;end
end
function testSwappedRoleFrequenciesRejected(tc)
    s=fixture();s.frequency_Hz=5735e6;
    verifyError(tc,@()comparePropagationCandidates(s,struct('model','fspl')),'propagation:LinkFrequency');
    s.linkId='video5735';s.frequency_Hz=900e6;
    verifyError(tc,@()comparePropagationCandidates(s,struct('model','fspl')),'propagation:LinkFrequency');
end
function testConfiguredRoleBoundaries(tc)
    s=fixture();
    for f=[860e6 930e6]
        s.frequency_Hz=f;r=comparePropagationCandidates(s,struct('model','fspl'));
        verifyEqual(tc,r.scenario.frequency_Hz,f);
    end
    for f=[860e6-1 930e6+1]
        s.frequency_Hz=f;
        verifyError(tc,@()comparePropagationCandidates(s,struct('model','fspl')),'propagation:LinkFrequency');
    end
    s.linkId='video5735';
    for f=[5150e6 5875e6]
        s.frequency_Hz=f;r=comparePropagationCandidates(s,struct('model','fspl'));
        verifyEqual(tc,r.scenario.frequency_Hz,f);
    end
    for f=[5150e6-1 5875e6+1]
        s.frequency_Hz=f;
        verifyError(tc,@()comparePropagationCandidates(s,struct('model','fspl')),'propagation:LinkFrequency');
    end
end
