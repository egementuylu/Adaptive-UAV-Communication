function tests=test_transparent_link_quality
    tests=functiontests(localfunctions);
end
function s=defaults
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    cfg=jsondecode(fileread(fullfile(root,'config','week10_lqe_design.json'))); s=week10LqeSpec(cfg);
end
function x=samples(t,signal,delivered,sent,arrival)
    t=t(:); x=struct('intervalStart_s',[0;t(1:end-1)],'metricTime_s',t, ...
        'arrivalTime_s',arrival(:),'signalProxy_dB',signal(:),'deliveredCount',delivered(:),'sentCount',sent(:));
end
function testHandEwmaNormalizationAndMeasurementClock(tc)
    s=defaults; s.filterTau_s=[2 2]; t=[1;1+2*log(2)];
    x=samples(t,[20;-10],[100;70],[100;100],t+.1);
    o=transparentLinkQuality(x,t+.1,s);
    verifyEqual(tc,o.filteredSignalProxy_dB(2),5,'AbsTol',1e-12);
    verifyEqual(tc,o.filteredDeliveryFraction(2),.85,'AbsTol',1e-12);
    verifyEqual(tc,o.filteredScore(2),.425,'AbsTol',1e-12);
    s=defaults; x=samples([1;2],[20;-10],[100;70],[100;100],[1;2.5]);
    o=transparentLinkQuality(x,[1;2.5],s);
    verifyEqual(tc,o.filteredSignalProxy_dB(2),30*exp(-.5)-10,'AbsTol',1e-12);
end
function testHandHysteresisEqualitiesAndCancellation(tc)
    s=defaults; m=struct('state',"UNKNOWN",'candidate',"NONE",'since',NaN);
    q=[.85 .85 .85 .6 .3 .5 .5 .5 .8 .8 .8];
    expected=["MARGINAL","MARGINAL","GOOD","MARGINAL","BAD","BAD","BAD","MARGINAL","MARGINAL","MARGINAL","GOOD"];
    for k=1:numel(q), m=advanceLqeHysteresis(m,q(k),k-.5,s); verifyEqual(tc,m.state,expected(k)); end
    m=struct('state',"GOOD",'candidate',"NONE",'since',NaN);
    m=advanceLqeHysteresis(m,.65,1,s); verifyEqual(tc,m.state,"GOOD");
    m=advanceLqeHysteresis(m,.35,2,s); verifyEqual(tc,m.state,"BAD");
    m=advanceLqeHysteresis(m,.45,3,s); verifyEqual(tc,m.candidate,"MARGINAL");
    m=advanceLqeHysteresis(m,.44,4,s); verifyEqual(tc,m.candidate,"NONE");
    m=struct('state',"MARGINAL",'candidate',"NONE",'since',NaN);
    m=advanceLqeHysteresis(m,.75,1,s); verifyEqual(tc,m.candidate,"GOOD");
end
function testMissingCountsCoverageAndExpiredHeartbeat(tc)
    s=defaults; x=samples(1,5,0,0,1);
    o=transparentLinkQuality(x,1,s);
    verifyEqual(tc,o.coverage,.6); verifyEqual(tc,o.filteredCompositeLowerBound,.225,'AbsTol',1e-12);
    verifyTrue(tc,isnan(o.filteredScore)); verifyEqual(tc,o.hysteresisState,"UNKNOWN");
    x=samples([1;2;3;4],[20;NaN;NaN;NaN],[100;100;100;100],100*ones(4,1),[1;2;3;4]);
    o=transparentLinkQuality(x,[1;3;3.25;4],s);
    verifyEqual(tc,o.coverage,[1;1;.4;.4]);
    verifyEqual(tc,o.availability(3:end),["PARTIAL";"PARTIAL"]);
    verifyTrue(tc,all(isnan(o.filteredScore(3:end))));
    verifyEqual(tc,o.receiveAge_s(end),0); verifyEqual(tc,o.signalAge_s(end),3);
end
function testUnobservedStaleGapAndNoDecisionDrivenPromotion(tc)
    s=defaults; t=[1;2;3;5]; x=samples(t,20+0*t,100+0*t,100+0*t,t);
    coarse=transparentLinkQuality(x,[1;3;5;5.25],s);
    fine=transparentLinkQuality(x,[1;2;3;4;4.75;5;5.25],s);
    verifyEqual(tc,coarse.hysteresisState,["MARGINAL";"GOOD";"MARGINAL";"MARGINAL"]);
    for f=fieldnames(coarse)'
        verifyEqual(tc,fine.(f{1})([1 3 6 7],:),coarse.(f{1}));
    end
    verifyEqual(tc,coarse.candidateSince_s(end),5);
    verifyEqual(tc,fine.hysteresisState(5),"UNKNOWN");
    % Query after dwell but without a confirming arrival cannot promote.
    s.maxReceiveAge_s=10; s.maxMetricAge_s=10;
    o=transparentLinkQuality(samples(1,20,100,100,1),[1;4],s);
    verifyEqual(tc,o.hysteresisState,["MARGINAL";"MARGINAL"]);
end
function testResetBoundaryFutureAndEmpty(tc)
    s=defaults; t=[1;4]; x=samples(t,[20;-10],[100;100],[100;100],t);
    o=transparentLinkQuality(x,t,s); verifyEqual(tc,o.filteredSignalProxy_dB(2),30*exp(-1.5)-10,'AbsTol',1e-12);
    t=[1;4.01]; x=samples(t,[20;-10],[100;100],[100;100],t);
    o=transparentLinkQuality(x,t,s); verifyEqual(tc,o.filteredSignalProxy_dB(2),-10);
    t=[1;2;3]; x=samples(t,[20;10;0],[100;90;80],100+0*t,t+.1);
    a=transparentLinkQuality(x,[0;1.1;2.1],s); x.signalProxy_dB(3)=30;
    verifyEqual(tc,transparentLinkQuality(x,[0;1.1;2.1],s),a);
    e=struct; for f=fieldnames(x)', e.(f{1})=zeros(0,1); end
    o=transparentLinkQuality(e,[0;1],s); verifyEqual(tc,o.availability,["UNAVAILABLE";"UNAVAILABLE"]);
    verifyEqual(tc,o.coverage,[0;0]); verifyTrue(tc,all(isnan(o.filteredScore)));
    o=transparentLinkQuality(e,zeros(0,1),s); verifySize(tc,o.hysteresisState,[0 1]);
end
function testMalformedAndExtremeFiniteInputs(tc)
    s=defaults; x=samples(1,20,100,100,1);
    for pair={{'sentCount',NaN},{'deliveredCount',101},{'sentCount',2^53},{'deliveredCount',.5}, ...
            {'signalProxy_dB',Inf},{'arrivalTime_s',.5},{'intervalStart_s',1}}
        p=pair{1}; bad=x; bad.(p{1})=p{2}; verifyTrue(tc,didReject(@()transparentLinkQuality(bad,1,s)));
    end
    bad=s; bad.weights=[.8 .8]; verifyTrue(tc,didReject(@()transparentLinkQuality(x,1,bad)));
    bad=s; bad.goodEnter=.2; verifyTrue(tc,didReject(@()transparentLinkQuality(x,1,bad)));
    bad=x; bad.extra=1; verifyTrue(tc,didReject(@()transparentLinkQuality(bad,1,s)));
    verifyTrue(tc,didReject(@()transparentLinkQuality(x,[1;1],s)));
    t=[1;2]; x=samples(t,[-realmax;realmax],[100;100],[100;100],t);
    o=transparentLinkQuality(x,t,s); verifyTrue(tc,all(isfinite(o.filteredScore)));
    verifyEqual(tc,o.rawSignalNorm,[0;1]);
end
function yes=didReject(f)
    yes=false; try, f(); catch e, yes=startsWith(e.identifier,'week10:'); end
end
function testSeedBadAndBandRetention(tc)
    s=defaults; fresh=struct('state',"UNKNOWN",'candidate',"NONE",'since',NaN);
    m=advanceLqeHysteresis(fresh,.30,1,s); verifyEqual(tc,m.state,"BAD");
    m=advanceLqeHysteresis(m,.40,2,s); verifyEqual(tc,m.state,"BAD"); verifyEqual(tc,m.candidate,"NONE");
    m=struct('state',"GOOD",'candidate',"NONE",'since',NaN);
    m=advanceLqeHysteresis(m,.70,1,s); verifyEqual(tc,m.state,"GOOD");
    m=advanceLqeHysteresis(m,.60,2,s); verifyEqual(tc,m.state,"MARGINAL");
    m=advanceLqeHysteresis(m,.30,3,s); verifyEqual(tc,m.state,"BAD");
end
function testBandRetentionThroughPublicPipeline(tc)
    s=defaults; s.filterTau_s=[1e-6 1e-6]; % analytical override,not scored benchmark
    t=(1:7)'; q=[.8;.8;.8;.7;.6;.3;.4];
    x=samples(t,-10+40*q,round(1000*(.7+.3*q)),1000+0*t,t);
    o=transparentLinkQuality(x,t,s);
    verifyEqual(tc,o.hysteresisState,["MARGINAL";"MARGINAL";"GOOD";"GOOD";"MARGINAL";"BAD";"BAD"]);
    o=transparentLinkQuality(samples(1,-10,50,100,1),1,defaults);
    verifyEqual(tc,o.hysteresisState,"BAD");
end
function testDocumentedBinaryDwellEquality(tc)
    s=defaults; s.maxReceiveAge_s=10; s.maxMetricAge_s=10;
    t=[2;4;5]; a=[2.1;4.1;5.1]; x=samples(t,20+0*t,100+0*t,100+0*t,a);
    verifyLessThan(tc,a(2)-a(1),2);
    o=transparentLinkQuality(x,a,s);
    verifyEqual(tc,o.hysteresisState,["MARGINAL";"MARGINAL";"GOOD"]);
    verifyEqual(tc,o.candidateSince_s(2),2.1);
end
function testIntervalFractionIsNotPooledDelivery(tc)
    s=defaults; t=[1;2]; x=samples(t,[20;20],[0;1000],[1;1000],t);
    o=transparentLinkQuality(x,t,s);
    verifyEqual(tc,o.filteredDeliveryFraction(2),1-exp(-1),'AbsTol',1e-12);
    verifyGreaterThan(tc,1000/1001-o.filteredDeliveryFraction(2),.3);
end
