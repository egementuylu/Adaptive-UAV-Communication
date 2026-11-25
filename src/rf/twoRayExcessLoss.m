function out=twoRayExcessLoss(horizontal_m,uavHeight_m,stationHeight_m,frequency_Hz,ground,rho)
%TWORAYEXCESSLOSS Flat-ground two-ray loss relative to the direct ray (CP TWIN 004, 2a).
%
% Purpose
%   The twin's link budget uses the free-space loss of the direct ray. Over
%   flat ground a second ray, reflected at the ground, arrives with a longer
%   path and a reflection coefficient; the two add as phasors and the
%   received field rises (up to +6 dB) or falls into deep nulls. This
%   function returns that change, as a loss to ADD to the free-space budget.
%
% Theory (two-ray model, e.g. Rappaport ch. 4; Khawaja et al. 2019 survey)
%   R1 = sqrt(d^2 + (hu - hs)^2)        direct path            [m]
%   R2 = sqrt(d^2 + (hu + hs)^2)        path via the ground image [m]
%   psi = atan((hu + hs)/d)             grazing angle at the reflection point
%   epsc = epsr - j*60*lambda*sigma     complex relative permittivity
%   Gamma_V = (epsc sin psi - sqrt(epsc - cos^2 psi)) /
%             (epsc sin psi + sqrt(epsc - cos^2 psi))      (vertical pol.)
%   Gamma_H = (sin psi - sqrt(epsc - cos^2 psi)) /
%             (sin psi + sqrt(epsc - cos^2 psi))           (horizontal pol.)
%   F = 1 + rho * Gamma * (R1/R2) * exp(-j*k*(R2 - R1)),   k = 2*pi/lambda
%   excess_dB = -20*log10(|F|)    (> 0 loss, < 0 gain; >= -6.02 dB if rho <= 1)
%   rho is the amplitude ratio of the antenna gains toward the reflected and
%   the direct ray (1 for omni antennas at both ends; < 1 when the ground
%   antenna points at the UAV and the reflection arrives off its boresight;
%   > 1 only if the reflection is nearer the boresight than the UAV).
%
% Inputs (same length columns, or scalars)
%   horizontal_m     ground distance station -> UAV [m], >= 0
%   uavHeight_m      UAV height above the (flat) ground [m], > 0
%   stationHeight_m  ground antenna height above the ground [m], > 0
%   frequency_Hz     carrier [Hz], > 0
%   ground           struct: epsR (> 0), sigma_S_m (>= 0),
%                    polarization "V" | "H"
%   rho              amplitude ratio reflected/direct antenna gain, >= 0
%                    (scalar or column; default 1)
% Output struct (columns)
%   excess_dB, gamma (complex), grazing_deg, pathDifference_m
%
% Assumptions: flat, smooth ground (no roughness, no Earth curvature), one
%   specular reflection, same polarization at both ends, the air antenna
%   gain is the same toward the station and toward its ground image.
% Validation: tests/unit/test_two_ray_channel.m (free-space limit, the
%   d^-4 far-field law, null positions for Gamma = -1, Fresnel limits).
    arguments
        horizontal_m double {mustBeReal,mustBeNonnegative}
        uavHeight_m double {mustBeReal}
        stationHeight_m (1,1) double {mustBeReal,mustBePositive}
        frequency_Hz (1,1) double {mustBeReal,mustBePositive}
        ground (1,1) struct
        rho double {mustBeReal} = 1
    end
    assert(all(isfield(ground,{'epsR','sigma_S_m','polarization'})),'rf:InvalidInput', ...
        'ground needs epsR, sigma_S_m and polarization.');
    assert(ground.epsR>0 && ground.sigma_S_m>=0,'rf:InvalidInput','Invalid ground constants.');
    assert(all(isfinite(rho(:)) & rho(:)>=0),'rf:InvalidInput','rho must be finite and >= 0.');
    d=horizontal_m(:); hu=max(uavHeight_m(:),1e-3); hs=stationHeight_m;  % on the ground: 1 mm
    c=299792458; lambda=c/frequency_Hz; k=2*pi/lambda;
    R1=sqrt(d.^2+(hu-hs).^2); R2=sqrt(d.^2+(hu+hs).^2);
    psi=atan2(hu+hs,d);
    epsc=ground.epsR-1j*60*lambda*ground.sigma_S_m;
    root=sqrt(epsc-cos(psi).^2);
    switch upper(string(ground.polarization))
        case "V", G=(epsc*sin(psi)-root)./(epsc*sin(psi)+root);
        case "H", G=(sin(psi)-root)./(sin(psi)+root);
        otherwise, error('rf:InvalidInput','polarization must be "V" or "H".');
    end
    F=1+rho(:).*G.*(R1./R2).*exp(-1j*k*(R2-R1));
    out=struct('excess_dB',-20*log10(abs(F)),'gamma',G,'grazing_deg',rad2deg(psi), ...
        'pathDifference_m',R2-R1);
end
