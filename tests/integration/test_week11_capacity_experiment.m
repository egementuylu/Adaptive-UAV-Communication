function tests=test_week11_capacity_experiment
    tests=functiontests(localfunctions);
end
function testFrozenCountsIdentityAndConservation(tc)
    addpath(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),'experiments'));
    [o,d,q,s]=week11CapacityExperiment;
    verifyEqual(tc,[height(o),height(d),height(q),height(s)],[115 510 120 6]);
    verifyEqual(tc,q.queueStart_bits+q.arrived_bits,q.dropped_bits+q.served_bits+q.queueEnd_bits,'AbsTol',1e-6);
    verifyTrue(tc,all(isnan(d.capacity_bps(d.available==0))));
    verifyTrue(tc,all(d.budgetStatus(d.available==0)=="UNKNOWN"));
    verifyEqual(tc,s.dropped_bits(s.caseID=="healthy"),0);
    verifyGreaterThan(tc,s.dropped_bits(s.caseID=="outage_recovery"),0);
    verifyEqual(tc,s.served_bits(s.caseID=="missing"),s.served_bits(s.caseID=="healthy"));
end
