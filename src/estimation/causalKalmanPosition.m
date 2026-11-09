function out=causalKalmanPosition(mt,at,z,dt,spec)
%CAUSALKALMANPOSITION Causal ENU CV-state Kalman; ASSUMED uncertainty.
% measurement/arrival/decision clocks in s, positions m. See frozen W9 design.
    clock(mt); clock(at); clock(dt);
    n=numel(mt); m=numel(dt);
    if numel(at)~=n || ~isa(z,'double') || ~isreal(z) || ...
            ~isequal(size(z),[n 3]) || any(~isfinite(z),'all') || any(at<mt)
        error('week09:InvalidInput','Invalid observation shape/values/timing.');
    end
    spec=validateSpec(spec);
    out=struct('available',false(m,1),'velocityInitialized',false(m,1), ...
        'latestObservationIndex',zeros(m,1),'measurementTime_s',nan(m,1), ...
        'positionAge_s',nan(m,1),'positionEnu_m',nan(m,3), ...
        'velocityEnu_m_s',nan(m,3),'covariance',nan(6,6,m));
    j=0; x=[]; P=[]; H=[eye(3) zeros(3)];
    for k=1:m
        while j<n && at(j+1)<=dt(k)
            j=j+1;
            if j==1
                x=[z(j,:)';spec.initialVelocity_m_s];
                P=diag([repmat(spec.initialPositionVariance_m2,1,3), ...
                    repmat(spec.initialVelocityVariance_m2_s2,1,3)]);
            else
                [x,P]=project(x,P,mt(j)-mt(j-1),spec.q_m2_s3);
                S=H*P*H'+spec.R_m2;
                if any(~isfinite(S),'all'), error('week09:NumericalFailure','Innovation overflow.'); end
                [~,bad]=chol(S);
                if bad, error('week09:NumericalFailure','Innovation covariance not positive definite.'); end
                K=(P*H')/S;
                x=x+K*(z(j,:)'-H*x);
                A=eye(6)-K*H;
                P=checkCov(A*P*A'+K*spec.R_m2*K');
            end
            if any(~isfinite(x)), error('week09:NumericalFailure','Nonfinite state.'); end
        end
        if j==0, continue; end
        age=dt(k)-mt(j);
        [projected,C]=project(x,P,age,spec.q_m2_s3);
        out.available(k)=true; out.velocityInitialized(k)=j>=2;
        out.latestObservationIndex(k)=j; out.measurementTime_s(k)=mt(j);
        out.positionAge_s(k)=age; out.positionEnu_m(k,:)=projected(1:3)';
        out.velocityEnu_m_s(k,:)=projected(4:6)'; out.covariance(:,:,k)=C;
    end
end
function clock(t)
    if ~isa(t,'double') || ~isreal(t) || ~ismatrix(t) || size(t,2)~=1 || ...
            any(~isfinite(t)) || any(t<0) || any(diff(t)<=0)
        error('week09:InvalidInput','Invalid monotonic column clock.');
    end
end
function s=validateSpec(s)
    keys={'q_m2_s3','R_m2','initialPositionVariance_m2','initialVelocityVariance_m2_s2', ...
        'initialVelocity_m_s','covarianceSymmetryRelativeTolerance', ...
        'covariancePsdRelativeTolerance','covarianceUpdate'};
    if ~isstruct(s) || ~isscalar(s) || ~isequal(sort(fieldnames(s)),sort(keys'))
        error('week09:InvalidSpec','Exact frozen specification fields required.');
    end
    for key={'q_m2_s3','initialPositionVariance_m2','initialVelocityVariance_m2_s2', ...
            'covarianceSymmetryRelativeTolerance','covariancePsdRelativeTolerance'}
        v=s.(key{1});
        if ~isa(v,'double') || ~isreal(v) || ~isscalar(v) || ~isfinite(v) || v<0
            error('week09:InvalidSpec','Finite nonnegative scalar required.');
        end
    end
    if s.covarianceSymmetryRelativeTolerance~=1e-12 || s.covariancePsdRelativeTolerance~=1e-12
        error('week09:InvalidSpec','Frozen tolerances required.');
    end
    label='Joseph; symmetrize; reject significant negative eigenvalues; no jitter or clipping';
    if ~(ischar(s.covarianceUpdate) && isrow(s.covarianceUpdate) && strcmp(s.covarianceUpdate,label)) && ...
            ~(isstring(s.covarianceUpdate) && isscalar(s.covarianceUpdate) && strcmp(s.covarianceUpdate,label))
        error('week09:InvalidSpec','Unsupported covariance convention.');
    end
    v=s.initialVelocity_m_s;
    if ~isa(v,'double') || ~isreal(v) || ~isequal(size(v),[3 1]) || any(~isfinite(v))
        error('week09:InvalidSpec','Velocity prior must be finite3-by-1 double.');
    end
    R=s.R_m2;
    if ~isa(R,'double') || ~isreal(R) || ~isequal(size(R),[3 3]) || any(~isfinite(R),'all') || ...
            ~symmetricWithinTolerance(R)
        error('week09:InvalidSpec','Finite symmetric R required.');
    end
    R=R/2+R'/2; [~,bad]=chol(R);
    if bad, error('week09:InvalidSpec','Strictly positive definite R required.'); end
    s.R_m2=R;
end
function [x,P]=project(x,P,t,q)
    F=[eye(3) t*eye(3);zeros(3) eye(3)];
    Q=q*[t^3/3*eye(3) t^2/2*eye(3);t^2/2*eye(3) t*eye(3)];
    x=F*x; P=checkCov(F*P*F'+Q);
    if any(~isfinite(x)), error('week09:NumericalFailure','Projection overflow.'); end
end
function P=checkCov(P)
    if any(~isfinite(P),'all') || ~symmetricWithinTolerance(P)
        error('week09:NumericalFailure','Nonfinite/asymmetric covariance.');
    end
    P=P/2+P'/2;
    scale=max(1,max(abs(P),[],'all')); normalized=P/scale;
    if min(eig(normalized))< -1e-12*max(1/scale,norm(normalized,2))
        error('week09:NumericalFailure','Covariance is not PSD.');
    end
end
function ok=symmetricWithinTolerance(P)
% Algebraically identical absolute/relative bound without overflow in norms
% or P-P'. Scaling >=1 also preserves the original small-matrix absolute floor.
    scale=max(1,max(abs(P),[],'all')); normalized=P/scale;
    ok=norm(normalized-normalized','fro')<=1e-12*max(1/scale,norm(normalized,'fro'));
end
