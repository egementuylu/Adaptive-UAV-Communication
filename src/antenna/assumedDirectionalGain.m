function [gain_dBi,attenuation_dB,azError_deg,elError_deg, ...
    angularSeparation_deg] = assumedDirectionalGain( ...
    pan_deg,tilt_deg,losAz_deg,losEl_deg,pattern)
%ASSUMEDDIRECTIONALGAIN Synthetic antenna-frame 3D angular attenuation.
%
% Coordinates: ENU [E,N,U], az clockwise North, el positive up [degrees].
% An antenna is rigidly attached to the pan/tilt mount. Offset angles
% azOffset_deg and elOffset_deg are defined in the MOUNT-LOCAL axes, not
% as global az/el additions. Thus the effective pointing direction is a
% unit vector even near zenith.
%
% ASSUMED quadratic, separable *local angular* attenuation:
% A=min(maxAtten,12*(localAzimuthError/HPBWaz)^2 +
%                12*(localElevationError/HPBWel)^2).
% localAzimuthError=atan2(u dot rA,u dot boresight).
% localElevationError=asin(u dot vA). These are distinct from cross-elevation.
% This is NOT a measured 3D pattern, nor a calibrated hardware model.
% Model unsuitable for physical actuation or paper performance claims
% without independent antenna validation. Polarization is not modelled.
%
% NaN LOS azimuth is allowed ONLY at an exactly vertical LOS (+/-90deg),
% where the 3D unit vector is independent of azimuth. Otherwise rejected.
    arguments
        pan_deg (1,1) double {mustBeReal,mustBeFinite}
        tilt_deg (1,1) double {mustBeReal,mustBeFinite}
        losAz_deg (1,1) double {mustBeReal}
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
        error('antenna:InvalidPattern','Invalid beamwidth or cap.');
    end
    if abs(losEl_deg)>90 || abs(tilt_deg)>90
        error('antenna:InvalidElevation','Elevation outside [-90,90].');
    end
    if ~isfinite(losAz_deg)
        if isnan(losAz_deg) && abs(losEl_deg)==90
            losAz_deg=pan_deg; % Vertical LOS azimuth has no physical meaning.
        else
            error('antenna:InvalidAzimuth','Azimuth invalid except vertical LOS.');
        end
    end
    f=[sind(pan_deg)*cosd(tilt_deg); ...
       cosd(pan_deg)*cosd(tilt_deg); sind(tilt_deg)];
    r=[cosd(pan_deg); -sind(pan_deg); 0];
    v=cross(r,f); % Mount-local up: right cross forward.
    cA=cosd(pattern.azOffset_deg); sA=sind(pattern.azOffset_deg);
    cE=cosd(pattern.elOffset_deg); sE=sind(pattern.elOffset_deg);
    fYaw=cA*f+sA*r;
    boresight=cE*fYaw+sE*v;
    rA=cA*r-sA*f;
    vA=-sE*fYaw+cE*v;
    u=[sind(losAz_deg)*cosd(losEl_deg); ...
       cosd(losAz_deg)*cosd(losEl_deg); sind(losEl_deg)];
    azError_deg=atan2d(dot(u,rA),dot(u,boresight));
    elError_deg=asind(max(-1,min(1,dot(u,vA))));
    % atan2 avoids acos amplification of roundoff near parallel vectors.
    angularSeparation_deg=atan2d(norm(cross(u,boresight)),dot(u,boresight));
    attenuation_dB=min(pattern.maxAtten_dB, ...
        12*(azError_deg/pattern.beamwidthAz_deg)^2 + ...
        12*(elError_deg/pattern.beamwidthEl_deg)^2);
    gain_dBi=pattern.peakGain_dBi-attenuation_dB;
end
