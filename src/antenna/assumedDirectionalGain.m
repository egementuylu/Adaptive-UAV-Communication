function [gain_dBi, attenuation_dB, azError_deg, elError_deg] = ...
    assumedDirectionalGain(pan_deg,tilt_deg,losAz_deg,losEl_deg,pattern)
%ASSUMEDDIRECTIONALGAIN Synthetic separable quadratic gain approximation.
% The SAME physical pan/tilt is shared; each antenna has its own pattern.
% Boresight azimuth = mod(pan + azOffset_deg,360), elevation = tilt +
% elOffset_deg. Angular errors use the shortest pan wrap [-180,180).
% The ATTENUATION formula is ASSUMED:
%   A_dB=min(maxAtten_dB,
%       12*(azError/beamwidthAz_deg)^2 +
%       12*(elError/beamwidthEl_deg)^2)
%   gain_dBi=peakGain_dBi-A_dB
% beamwidths are assumed HPBW; the formula gives ~3dB at HPBW/2.
% This is NOT a measured 3D Yagi or LiteBeam pattern, and the separated
% local angle approximation is not valid at extreme elevation/gimbal-lock.
% All values must be supplied explicitly with provenance in the scenario.
    arguments
        pan_deg (1,1) double {mustBeReal,mustBeFinite}
        tilt_deg (1,1) double {mustBeReal,mustBeFinite}
        losAz_deg (1,1) double {mustBeReal,mustBeFinite}
        losEl_deg (1,1) double {mustBeReal,mustBeFinite}
        pattern (1,1) struct
    end
    keys={'peakGain_dBi','beamwidthAz_deg','beamwidthEl_deg', ...
        'maxAtten_dB','azOffset_deg','elOffset_deg'};
    for i=1:numel(keys)
        name=keys{i};
        if ~isfield(pattern,name)
            error('antenna:MissingParameter','Pattern field required: %s',name);
        end
        validateattributes(pattern.(name),{'double'}, ...
            {'scalar','real','finite'},mfilename,name);
    end
    if pattern.beamwidthAz_deg<=0 || pattern.beamwidthAz_deg>180 || ...
            pattern.beamwidthEl_deg<=0 || pattern.beamwidthEl_deg>180 || ...
            pattern.maxAtten_dB<0
        error('antenna:InvalidPattern','Invalid synthetic beamwidth/attenuation.');
    end
    if losEl_deg < -90 || losEl_deg > 90
        error('antenna:InvalidElevation','LOS elevation outside [-90,90].');
    end
    boresightAz_deg=mod(pan_deg+pattern.azOffset_deg,360);
    boresightEl_deg=tilt_deg+pattern.elOffset_deg;
    azError_deg=mod(losAz_deg-boresightAz_deg+180,360)-180;
    elError_deg=losEl_deg-boresightEl_deg;
    attenuation_dB=min(pattern.maxAtten_dB, ...
        12*(azError_deg/pattern.beamwidthAz_deg)^2 + ...
        12*(elError_deg/pattern.beamwidthEl_deg)^2);
    gain_dBi=pattern.peakGain_dBi-attenuation_dB;
end

