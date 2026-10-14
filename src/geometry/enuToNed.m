function [northNed_m, eastNed_m, downNed_m] = enuToNed(east_m, north_m, up_m)
%ENUTONED Convert one local ENU vector to the same vector expressed in NED.
%
%   [northNed_m, eastNed_m, downNed_m] = enuToNed(east_m, north_m, up_m)
%
%   Purpose
%     Explicit convention change between two local-level frames that share
%     the same origin (the GCS) and the same local tangent plane:
%       ENU = [East, North, Up]     geodesy / GIS convention
%       NED = [North, East, Down]   aerospace / autopilot convention
%     Both frames share the same origin. This is a pure coordinate-basis
%     transformation: the horizontal component order changes and the
%     vertical-axis sign is reversed. No translation is involved.
%
%   Theory
%       N_ned =  N_enu
%       E_ned =  E_enu
%       D_ned = -U_enu
%     Matrix form:  [N; E; D] = [0 1 0; 1 0 0; 0 0 -1] * [E; N; U]
%     det = +1, so a right-handed frame maps to a right-handed frame and
%     vector length is preserved.
%
%   Inputs  (finite real scalar double)
%     east_m   East component of the GCS->UAV vector   [m]
%     north_m  North component                         [m]
%     up_m     Up component (positive above horizon)   [m]
%
%   Outputs
%     northNed_m  North component                      [m]
%     eastNed_m   East component                       [m]
%     downNed_m   Down component (positive below)      [m]
%
%   Assumptions / limitations
%     - Input already expressed in a local ENU frame (see ecefDeltaToEnu).
%     - Scalar inputs only in the Week 2 baseline (no vectorised samples).
%     - The Week 2 baseline API uses double precision consistently.
%       This also avoids unnecessary precision loss when the wider geometry
%       chain operates with ECEF-scale coordinates.
%     - up_m = 0 returns downNed_m = -0, which compares equal to 0.
%
%   Validation
%     tests/unit/test_geometry.m (ENU [20,50,30] -> NED [50,20,-30]).
%
%   Source
%     Project convention frozen in docs/weekly/WEEK02_PLAN.md.

    arguments
        east_m  (1,1) {mustBeA(east_m,  "double"), mustBeReal, mustBeFinite}
        north_m (1,1) {mustBeA(north_m, "double"), mustBeReal, mustBeFinite}
        up_m    (1,1) {mustBeA(up_m,    "double"), mustBeReal, mustBeFinite}
    end

    northNed_m =  north_m;
    eastNed_m  =  east_m;
    downNed_m  = -up_m;
end
