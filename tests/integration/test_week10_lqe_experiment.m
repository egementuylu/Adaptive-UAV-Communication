function tests=test_week10_lqe_experiment
    tests=functiontests(localfunctions);
end
function testFrozenGridAndLinkIsolation(tc)
    [obs,a]=week10LqeExperiment; [fineObs,b]=week10LqeExperiment(8);
    verifyEqual(tc,height(obs),290); verifyEqual(tc,height(a),3750); verifyEqual(tc,fineObs,obs);
    b=b(mod(round(b.decisionTime_s*8),2)==0,:); verifyEqual(tc,b,a);
    [~,mutated]=week10LqeExperiment(4,true);
    verifyEqual(tc,mutated(mutated.link=="telemetry",:),a(a.link=="telemetry",:));
    f=a(a.method=="filtered",:); h=a(a.method=="hysteresis",:);
    verifyEqual(tc,f.score,h.score); verifyEqual(tc,f.compositeLowerBound,h.compositeLowerBound);
    verifyTrue(tc,all(a.state(a.availability~="VALID")=="UNKNOWN"));
    verifyTrue(tc,all(isnan(a.score(a.availability~="VALID"))));
end
