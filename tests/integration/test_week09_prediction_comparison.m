function tests=test_week09_prediction_comparison
    tests=functiontests(localfunctions);
end
function testFrozenCountsInputsAndNoTruthFallback(tc)
    [obs,dec,rf]=week09PredictionComparison;
    verifyEqual(tc,[height(obs),height(dec),height(rf)],[80 1212 4824]);
    verifyFalse(tc,any(dec.available(dec.decisionTime_s<.4)));
    verifyTrue(tc,all(isnan(rf.commandAge_s(rf.time_s<.65))));
    verifyEqual(tc,rf.pan_deg(rf.time_s<.65),repmat(80,sum(rf.time_s<.65),1));
    verifyFalse(tc,any(obs.index(obs.caseID=="dropout")>=8 & obs.index(obs.caseID=="dropout")<=11));
    % Stationary observations still contain the frozen deterministic disturbance.
    verifyEqual(tc,obs.N(obs.caseID=="stationary" & obs.index==0),201);
    verifyTrue(tc,all(isnan(dec.P11(dec.method~="kalman"))));
end
function testCommonOutputGridAndVideoIsolation(tc)
    [~,d,a]=week09PredictionComparison;
    [~,fineD,b]=week09PredictionComparison(20);
    verifyEqual(tc,fineD,d);
    b=b(mod(round(b.time_s*20),2)==0,:);
    verifyEqual(tc,a.Properties.VariableNames,b.Properties.VariableNames);
    for key=a.Properties.VariableNames
        v=a.(key{1}); w=b.(key{1});
        if isnumeric(v), verifyEqual(tc,w,v,'AbsTol',1e-8); else, verifyEqual(tc,w,v); end
    end
    [~,mutatedD,c]=week09PredictionComparison(10,true);
    verifyEqual(tc,mutatedD,d);
    verifyEqual(tc,c(c.link=="telemetry",:),a(a.link=="telemetry",:));
    for key={'pan_deg','tilt_deg','motorPanUnwrapped_deg','motorTilt_deg','outputPanUnwrapped_deg'}
        verifyEqual(tc,c.(key{1}),a.(key{1}));
    end
    verifyEqual(tc,c.rxPower_dBm(c.link=="video")-a.rxPower_dBm(a.link=="video"), ...
        3+zeros(sum(a.link=="video"),1),'AbsTol',1e-10);
end
