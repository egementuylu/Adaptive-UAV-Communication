function out=ricianFadeLoss(t_s,K_dB,coherenceTime_s,rs)
%RICIANFADELOSS Time-correlated Rician small-scale fading as a loss in dB (CP TWIN 004, 2b).
%
% Purpose
%   A line-of-sight air-to-ground link sees a strong direct component plus
%   a diffuse (scattered) component; the received amplitude then follows a
%   Rician distribution around the mean path loss. This function draws one
%   such fading track on a time grid, as a loss to ADD to the link budget.
%
% Theory
%   h(t) = sqrt(K/(K+1)) + sqrt(1/(K+1)) * w(t),     E|h|^2 = 1
%   w: zero-mean circular complex Gaussian, E|w|^2 = 1, first-order
%   Gauss-Markov in time (exact discretisation):
%     w_k = a w_{k-1} + sqrt(1 - a^2) n_k,  a = exp(-dt/Tc),  n_k ~ CN(0,1)
%   fade_dB = -20*log10(|h|)    (> 0: fade below the mean, < 0: up-fade)
%   K is the ratio of direct to diffuse power (K_dB = 10 log10 K).
%
% Inputs
%   t_s              column of times [s], strictly increasing
%   K_dB             Rician factor [dB] (scalar, finite)
%   coherenceTime_s  Tc [s] > 0 (correlation time of the diffuse part)
%   rs               RandStream (own stream: other draws stay unchanged)
% Output struct (columns): fade_dB, h (complex)
%
% Sources / classes: K for an air-to-ground LOS channel from the NASA
%   Matolak & Sun campaigns (L-band ~12-15 dB, C-band ~27-31 dB; flown at
%   520-1952 m, so a geometry mismatch to state); Tc ASSUMED and swept.
% Validation: tests/unit/test_two_ray_channel.m (mean power 1, K recovered
%   from a long track, correlation a^lag, deterministic for a seed).
    arguments
        t_s (:,1) double {mustBeReal,mustBeFinite}
        K_dB (1,1) double {mustBeReal,mustBeFinite}
        coherenceTime_s (1,1) double {mustBeReal,mustBePositive}
        rs (1,1) RandStream
    end
    assert(isempty(t_s) || all(diff(t_s)>0),'rf:InvalidInput','Times must increase.');
    n=numel(t_s); K=10^(K_dB/10);
    z=(randn(rs,n,1)+1j*randn(rs,n,1))/sqrt(2);
    w=complex(zeros(n,1));
    if n>0, w(1)=z(1); end
    for k=2:n
        a=exp(-(t_s(k)-t_s(k-1))/coherenceTime_s);
        w(k)=a*w(k-1)+sqrt(1-a^2)*z(k);
    end
    h=sqrt(K/(K+1))+sqrt(1/(K+1))*w;
    out=struct('fade_dB',-20*log10(abs(h)),'h',h);
end
