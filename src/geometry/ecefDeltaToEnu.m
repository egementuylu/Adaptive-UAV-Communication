function [east_m, north_m, up_m] = ecefDeltaToEnu(deltaX_m, deltaY_m, deltaZ_m, gsLat_deg, gsLon_deg)
%ECEFDELTATOENU Rotate a relative ECEF vector into the local ENU frame.
%
%   [east_m, north_m, up_m] = ecefDeltaToEnu(deltaX_m, deltaY_m, deltaZ_m, gsLat_deg, gsLon_deg)
%
%   Purpose
%     Rotate a relative ECEF vector (e.g. UAV ECEF minus ground-station
%     ECEF) into the local East-North-Up frame tangent to the WGS84
%     ellipsoid at the ground-station reference latitude/longitude.
%     Second stage of the approved Week 2 chain: geodetic -> ECEF ->
%     local ENU/NED -> azimuth/elevation/range.
%
%   Theory
%     The ENU frame at (gsLat, gsLon) is reached from ECEF by a fixed
%     rotation (no translation - deltaX/Y/Z are already relative to the
%     ground station):
%         E = -sin(lambda0)*dX + cos(lambda0)*dY
%         N = -sin(phi0)*cos(lambda0)*dX - sin(phi0)*sin(lambda0)*dY + cos(phi0)*dZ
%         U =  cos(phi0)*cos(lambda0)*dX + cos(phi0)*sin(lambda0)*dY + sin(phi0)*dZ
%     where phi0/lambda0 are the ground-station geodetic latitude/
%     longitude. The matrix's rows are the East/North/Up unit vectors
%     expressed in ECEF, so it is orthogonal - it preserves vector
%     length and is always invertible.
%
%   Singular cases
%     The rotation matrix is computable (finite, orthogonal) for every
%     valid ground-station latitude/longitude; no division or sqrt is used.
%     At the poles (gsLat = +-90 deg), however, "local East" and "local
%     North" are not unique geographically (at the North Pole every
%     horizontal direction points south, at the South Pole every one
%     points north), so the East/North pair obtained here depends on
%     the chosen gsLon_deg (E = [-sin(lon0), cos(lon0), 0] in ECEF). Up is
%     still unique (+-Z).
%     The Week 2 baseline accepts this as valid because longitude is an
%     explicit input: the horizontal orientation at a pole is defined by
%     that input rather than hidden inside the function.
%
%   Inputs  (finite real scalar double)
%     deltaX_m, deltaY_m, deltaZ_m   relative ECEF vector             [m]
%                                     (e.g. UAV_ECEF - GS_ECEF)
%     gsLat_deg   ground-station geodetic latitude,  [-90, 90]        [deg]
%     gsLon_deg   ground-station geodetic longitude, [-180, 180]      [deg]
%
%   Outputs
%     east_m, north_m, up_m   relative position in the ground-station
%                             local ENU frame                          [m]
%
%   Assumptions / limitations
%     - Scalar inputs only in the Week 2 baseline (no vectorised samples).
%     - Uses the ground station's GEODETIC latitude, not a geocentric
%       latitude - consistent with wgs84GeodeticToEcef.m.
%     - Pure geometry: no refraction, no antenna or tracker effects.
%
%   Validation
%     tests/unit/test_geometry.m:
%       - GS lat=30, lon=60; delta=(400,250,120)
%         -> E~=-221.41, N~=-104.33, U~=420.71
%       - axis orientation at GS lat=0, lon=0 (E = dY, N = dZ, U = dX)
%
%   Source
%     SRC-023 - IOGP Report 373-07-02, "Geomatics Guidance Note Number 7,
%     Part 2 - Coordinate Conversions and Transformations including
%     Formulas", Revised September 2019, Sections 4.1.1, 4.1.2.
%     Project convention frozen in docs/weekly/WEEK02_PLAN.md.

    arguments
        deltaX_m  (1,1) {mustBeA(deltaX_m,  "double"), mustBeReal, mustBeFinite}
        deltaY_m  (1,1) {mustBeA(deltaY_m,  "double"), mustBeReal, mustBeFinite}
        deltaZ_m  (1,1) {mustBeA(deltaZ_m,  "double"), mustBeReal, mustBeFinite}
        gsLat_deg (1,1) {mustBeA(gsLat_deg, "double"), mustBeReal, mustBeFinite, mustBeInRange(gsLat_deg, -90, 90)}
        gsLon_deg (1,1) {mustBeA(gsLon_deg, "double"), mustBeReal, mustBeFinite, mustBeInRange(gsLon_deg, -180, 180)}
    end

    phi0    = deg2rad(gsLat_deg);
    lambda0 = deg2rad(gsLon_deg);

    east_m  = -sin(lambda0)*deltaX_m + cos(lambda0)*deltaY_m;
    north_m = -sin(phi0)*cos(lambda0)*deltaX_m - sin(phi0)*sin(lambda0)*deltaY_m + cos(phi0)*deltaZ_m;
    up_m    =  cos(phi0)*cos(lambda0)*deltaX_m + cos(phi0)*sin(lambda0)*deltaY_m + sin(phi0)*deltaZ_m;
end