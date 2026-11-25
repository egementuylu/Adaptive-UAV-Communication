function e=gaussMarkovWobble(t_s,sigma_deg,tau_s,rs)
%GAUSSMARKOVWOBBLE Hand wobble of a manually aimed dish (CP W14 003).
%
% Purpose
%   A person holding a dish on a moving target cannot keep it still the way
%   a motor does (owner, 2026-11-25). The aiming error is modelled as a
%   first-order Gauss-Markov process: random, smooth, with a typical size
%   and a typical duration.
%
% Theory (exact discretisation for any time step)
%   e(1) ~ N(0, sigma^2)                              (stationary start)
%   a_k  = exp(-(t_k - t_{k-1}) / tau)
%   e(k) = a_k e(k-1) + sigma sqrt(1 - a_k^2) w_k,     w_k ~ N(0,1)
%   Stationary: E[e] = 0, Var[e] = sigma^2, correlation exp(-|dt|/tau).
%
% Inputs
%   t_s        increasing column of times [s]
%   sigma_deg  standard deviation of the wobble [deg] (ASSUMED, swept)
%   tau_s      correlation time [s] (ASSUMED), > 0
%   rs         RandStream (the caller owns the seed: reproducible)
% Output
%   e          column, same size as t_s [deg]
%
% Assumptions: pan and tilt wobble are independent (two calls); Gaussian;
%   not a measured human-operator model.
% Validation: tests/unit/test_manual_operator.m (variance, correlation,
%   reproducibility, sigma = 0).
% Source: CP W14 003 (ASSUMED values, SRC-043).
    t_s=t_s(:); n=numel(t_s);
    assert(all(diff(t_s)>0),'operator:InvalidInput','Times must increase.');
    assert(isscalar(sigma_deg) && sigma_deg>=0 && isscalar(tau_s) && tau_s>0, ...
        'operator:InvalidInput','sigma must be >= 0 and tau > 0.');
    e=zeros(n,1);
    if n==0 || sigma_deg==0, return; end
    w=randn(rs,n,1);
    e(1)=sigma_deg*w(1);
    for k=2:n
        a=exp(-(t_s(k)-t_s(k-1))/tau_s);
        e(k)=a*e(k-1)+sigma_deg*sqrt(1-a^2)*w(k);
    end
end
