function tests=test_causal_kalman_position
    tests=functiontests(localfunctions);
end
function s=defaults
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    d=jsondecode(fileread(fullfile(root,'config','week09_prediction_design.json')));
    s=d.kalman; s.initialVelocity_m_s=s.initialVelocity_m_s(:);
end
function testExactHandStateAndAllCovarianceBlocks(tc)
    s=defaults; r=causalKalmanPosition([0;1],[.25;1.25],[100 0 0;110 0 0],[.2;.25;1;1.25],s);
    verifyFalse(tc,r.available(1)); verifyTrue(tc,all(isnan(r.covariance(:,:,1)),'all'));
    verifyEqual(tc,r.positionEnu_m(2,:),[100 0 0]);
    verifyEqual(tc,r.velocityInitialized,[false;false;false;true]);
    verifyEqual(tc,r.positionEnu_m(4,:),[110.7125 0 0],'AbsTol',1e-10);
    verifyEqual(tc,r.velocityEnu_m_s(4,:),[7.65 0 0],'AbsTol',1e-10);
    P=[88/25*eye(3) 153/50*eye(3);153/50*eye(3) 2597/400*eye(3)];
    F=[eye(3) .25*eye(3);zeros(3) eye(3)];
    Q=[.25^3/3*eye(3) .25^2/2*eye(3);.25^2/2*eye(3) .25*eye(3)];
    verifyEqual(tc,r.covariance(:,:,4),F*P*F'+Q,'AbsTol',1e-10);
    % Single initialization, never assimilate the same observation twice.
    P0=diag([4 4 4 25 25 25]);
    verifyEqual(tc,r.covariance(:,:,2),F*P0*F'+Q,'AbsTol',1e-10);
end
function testStationaryLowNoiseAndQZero(tc)
    s=defaults; t=(0:5)'; z=repmat([10 20 30],6,1);
    r=causalKalmanPosition(t,t+.25,z,t+.25,s);
    verifyEqual(tc,r.positionEnu_m,z,'AbsTol',1e-10);
    s.q_m2_s3=0; s.R_m2=1e-6*eye(3); s.initialVelocity_m_s=[2;-1;.5];
    z=[10+2*t,20-t,30+.5*t];
    r=causalKalmanPosition(t,t+.25,z,t+.25,s);
    verifyEqual(tc,r.positionEnu_m,z+repmat([.5 -.25 .125],6,1),'AbsTol',1e-10);
end
function testIrregularClockAndDropout(tc)
    s=defaults; s.q_m2_s3=0; s.initialPositionVariance_m2=0; s.initialVelocityVariance_m2_s2=0;
    s.initialVelocity_m_s=[3;-2;1]; t=[0;2;5]; z=[100+3*t,-2*t,10+t];
    r=causalKalmanPosition(t,[1;4;8],z,[0;1;4;8;20],s);
    verifyEqual(tc,r.positionEnu_m(2:end,:),[103 -2 11;112 -8 14;124 -16 18;160 -40 30],'AbsTol',1e-10);
    verifyEqual(tc,r.latestObservationIndex,[0;1;2;3;3]); verifyEqual(tc,r.positionAge_s(end),15);
    s=defaults; r=causalKalmanPosition(0,0,[1 2 3],[0;1;5],s);
    verifyGreaterThan(tc,trace(r.covariance(:,:,3)),trace(r.covariance(:,:,2)));
end
function testFutureMutationGridAndPsd(tc)
    s=defaults; t=[0;1;2]; a=t+.25; z=[100 2 3;110 3 4;120 5 8]; d=[.2;.25;1.25;1.4];
    r=causalKalmanPosition(t,a,z,d,s); z(3,:)=[1e8 -1e8 2e8];
    verifyEqual(tc,causalKalmanPosition(t,a,z,d,s),r);
    fine=causalKalmanPosition(t,a,z,[.2;.22;.25;1;1.25;1.3;1.4],s);
    fields=fieldnames(r);
    for k=1:numel(fields)
        if strcmp(fields{k},'covariance')
            verifyEqual(tc,fine.covariance(:,:,[1 3 5 7]),r.covariance);
        else
            verifyEqual(tc,fine.(fields{k})([1 3 5 7],:),r.(fields{k}));
        end
    end
    for k=2:numel(d)
        P=r.covariance(:,:,k); verifyEqual(tc,P,P','AbsTol',1e-12);
        verifyGreaterThanOrEqual(tc,min(eig(P)),-1e-12);
    end
end
function testCorrelatedRAndEmpty(tc)
    s=defaults; s.R_m2=[4 1 0;1 4 .5;0 .5 4];
    r=causalKalmanPosition([0;1],[0;1],[0 0 0;10 2 -1],[0;1],s);
    P=diag([4 4 4 25 25 25]); F=[eye(3) eye(3);zeros(3) eye(3)];
    Q=[eye(3)/3 eye(3)/2;eye(3)/2 eye(3)]; H=[eye(3) zeros(3)];
    P=F*P*F'+Q; K=(P*H')/(H*P*H'+s.R_m2); x=K*[10;2;-1];
    verifyEqual(tc,r.positionEnu_m(2,:),x(1:3)','AbsTol',1e-10);
    verifyGreaterThan(tc,abs(r.covariance(1,2,2)),0);
    r=causalKalmanPosition(zeros(0,1),zeros(0,1),zeros(0,3),[0;1],s);
    verifyFalse(tc,any(r.available)); verifyTrue(tc,all(isnan(r.positionEnu_m),'all'));
    r=causalKalmanPosition(0,0,[1 2 3],zeros(0,1),s); verifySize(tc,r.covariance,[6 6 0]);
end
function testRejectInvalidSpecAndStreams(tc)
    s=defaults; f=@(v)causalKalmanPosition(0,0,[1 2 3],0,v);
    cases={rmfield(s,'R_m2'),setfield(s,'extra',0), ...
        setfield(s,'R_m2',zeros(3)),setfield(s,'R_m2',[4 1 0;0 4 0;0 0 4]), ...
        setfield(s,'R_m2',diag([4 4 -1])),setfield(s,'q_m2_s3',-1), ...
        setfield(s,'initialVelocity_m_s',[0 0 0]),setfield(s,'covariancePsdRelativeTolerance',1), ...
        setfield(s,'covarianceUpdate','simple'),setfield(s,'initialPositionVariance_m2',Inf)}; %#ok<SFLD>
    for k=1:numel(cases), verifyError(tc,@()f(cases{k}),'week09:InvalidSpec'); end
    bad={{[0;0],[0;1],zeros(2,3),1},{[1;0],[1;2],zeros(2,3),2}, ...
        {0,0,[NaN 0 0],1},{1,0,zeros(1,3),2},{0,0,zeros(1,3),[1;1]}, ...
        {0,Inf,zeros(1,3),1},{0,0,zeros(1,3),-1},{[0 1],[0 1],zeros(2,3),1}};
    for k=1:numel(bad), c=bad{k}; verifyError(tc,@()causalKalmanPosition(c{:},s),'week09:InvalidInput'); end
    verifyError(tc,@()causalKalmanPosition(0,0,[1 2 3],realmax,s),'week09:NumericalFailure');
end
function testManeuverMismatchAndLargeFiniteCovariance(tc)
    % Model mismatch must remain finite/PSD; no superiority requirement.
    s=defaults; t=(0:10)'; z=[100+2*t.^2,20-t,10+0*t];
    r=causalKalmanPosition(t,t+.25,z,t+.25,s);
    verifyTrue(tc,all(isfinite(r.positionEnu_m),'all'));
    verifyGreaterThan(tc,norm(r.positionEnu_m(end,:)-[100+2*10.25^2,20-10.25,10]),0.01);
    for k=1:numel(t), verifyGreaterThanOrEqual(tc,min(eig(r.covariance(:,:,k))),-1e-10); end
    % Symmetrizing finite covariance must not overflow just by adding P+P'.
    s.q_m2_s3=0; s.initialPositionVariance_m2=realmax*.6;
    s.initialVelocityVariance_m2_s2=0; s.R_m2=eye(3)*(realmax*.6);
    r=causalKalmanPosition(0,0,[1 2 3],0,s);
    verifyTrue(tc,all(isfinite(r.covariance),'all'));
end
function testWrongVelocityPriorLowNoiseActuallyUpdates(tc)
    s=defaults; s.q_m2_s3=0; s.R_m2=1e-6*eye(3);
    s.initialPositionVariance_m2=1e-6; t=[0;1;2];
    z=[100+10*t,200-2*t,30+.5*t];
    r=causalKalmanPosition(t,t+.25,z,t+.25,s);
    verifyEqual(tc,r.velocityEnu_m_s(1,:),[0 0 0]);
    verifyEqual(tc,r.velocityEnu_m_s(2:end,:),repmat([10 -2 .5],2,1),'AbsTol',1e-5);
    verifyEqual(tc,r.positionEnu_m(2:end,:), ...
        [112.5 197.5 30.625;122.5 195.5 31.125],'AbsTol',1e-5);
end
function testDtTwoUpdateHandOracle(tc)
    s=defaults; r=causalKalmanPosition([0;2],[0;2],[100 0 0;120 0 0],[0;2],s);
    verifyEqual(tc,r.positionEnu_m(2,:),[100+1600/83 0 0],'AbsTol',1e-10);
    verifyEqual(tc,r.velocityEnu_m_s(2,:),[780/83 0 0],'AbsTol',1e-10);
    verifyEqual(tc,r.covariance(:,:,2), ...
        [320/83*eye(3),156/83*eye(3);156/83*eye(3),213/83*eye(3)],'AbsTol',1e-10);
end
function testHugeAsymmetricRRejectedAndBoundaryPreserved(tc)
    s=defaults; L=realmax*.6; s.R_m2=[L realmax*.1 0;0 L 0;0 0 L];
    verifyError(tc,@()causalKalmanPosition(0,0,[1 2 3],0,s),'week09:InvalidSpec');
    % Original absolute floor remains1e-12 for small matrices.
    s=defaults; s.R_m2=[1e-4 1e-13 0;0 1e-4 0;0 0 1e-4];
    r=causalKalmanPosition(0,0,[1 2 3],0,s); verifyTrue(tc,r.available);
    s.R_m2(1,2)=1e-10;
    verifyError(tc,@()causalKalmanPosition(0,0,[1 2 3],0,s),'week09:InvalidSpec');
end
