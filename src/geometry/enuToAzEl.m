function [azimuth_deg, elevation_deg, horizontalRange_m, slantRange_m] = enuToAzEl(east_m, north_m, up_m)
%ENUTOAZEL Line-of-sight azimuth, elevation and ranges from one ENU vector.
%
%   [azimuth_deg, elevation_deg, horizontalRange_m, slantRange_m] = ...
%       enuToAzEl(east_m, north_m, up_m)
%
%   Purpose
%     Convert the GCS->UAV vector, expressed in the local ENU frame of the
%     GCS, into the pointing angles and distances seen from the GCS.
%
%   Theory
%     Horizontal range  Rh = sqrt(E^2 + N^2)         -> hypot(E, N)
%     Slant range       Rs = sqrt(E^2 + N^2 + U^2)   -> hypot(Rh, U)
%     Azimuth           Az = atan2(E, N)             -> atan2d(E, N)
%       atan2(E, N) (not atan2(N, E)) because azimuth is measured from
%       North towards East: N plays the "cosine" role, E the "sine" role.
%       atan2d returns (-180, 180]; mod(., 360) maps it to [0, 360).
%     Elevation         El = atan2(U, Rh)            -> atan2d(U, Rh)
%       Rh >= 0, so El is always in [-90, 90].
%
%   Singular cases (exact-zero definition, no tolerance - WEEK02 baseline)
%     E = N = 0, U ~= 0  vertical axis: Az = NaN (no horizontal direction),
%                        El = +90 (U > 0) or -90 (U < 0), Rh = 0, Rs = |U|
%     E = N = U = 0      zero range:    Az = NaN, El = NaN, Rh = 0, Rs = 0
%     MATLAB's atan2d(0, 0) returns 0; that value is NOT a valid direction,
%     so these cases are handled explicitly instead of trusting atan2d.
%
%   Inputs  (finite real scalar double)
%     east_m, north_m, up_m   GCS->UAV vector in local ENU at the GCS   [m]
%
%   Outputs
%     azimuth_deg        clockwise from North, [0, 360), or NaN       [deg]
%     elevation_deg      positive above horizon, [-90, 90], or NaN    [deg]
%     horizontalRange_m  >= 0                                          [m]
%     slantRange_m       >= 0                                          [m]
%
%   Assumptions / limitations
%     - Vector direction is GCS->UAV (UAV minus GCS), see ecefDeltaToEnu.
%     - Pure geometry: no refraction, no antenna or tracker effects.
%     - Scalar inputs only in the Week 2 baseline.
%
%   Validation
%     tests/unit/test_geometry.m: cardinal, diagonal, 3D diagonal,
%     vertical up/down, zero range and the 360-degree wrap guard.
%
%   Source
%     Project convention frozen in docs/weekly/WEEK02_PLAN.md.

    arguments
        east_m  (1,1) {mustBeA(east_m,  "double"), mustBeReal, mustBeFinite}
        north_m (1,1) {mustBeA(north_m, "double"), mustBeReal, mustBeFinite}
        up_m    (1,1) {mustBeA(up_m,    "double"), mustBeReal, mustBeFinite}
    end

    horizontalRange_m = hypot(east_m, north_m);
    slantRange_m      = hypot(horizontalRange_m, up_m);

    isVerticalAxis = (east_m == 0) && (north_m == 0);
    isZeroRange    = isVerticalAxis && (up_m == 0);

    % --- Azimuth -----------------------------------------------------------
    if isVerticalAxis
        azimuth_deg = NaN;
    else
        azimuth_deg = mod(atan2d(east_m, north_m), 360);
        % A tiny negative angle (e.g. -1e-15 deg) gives 360 - 1e-15, which
        % rounds to exactly 360 in double precision. 360 is the same
        % direction as 0 but lies outside [0, 360), so map it back to 0.
        if azimuth_deg == 360
            azimuth_deg = 0;
        end
    end

    % --- Elevation ---------------------------------------------------------
    if isZeroRange
        elevation_deg = NaN;
    else
        elevation_deg = atan2d(up_m, horizontalRange_m);
    end
end
