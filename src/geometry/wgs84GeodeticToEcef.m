function [x_m, y_m, z_m] = wgs84GeodeticToEcef(lat_deg, lon_deg, h_m)
%WGS84GEODETICTOECEF Convert one WGS84 geodetic point to ECEF coordinates.
%
%   [x_m, y_m, z_m] = wgs84GeodeticToEcef(lat_deg, lon_deg, h_m)
%
%   Purpose
%     Convert a single WGS84 geodetic position (latitude, longitude,
%     ellipsoidal height) into Earth-Centered, Earth-Fixed (ECEF)
%     Cartesian coordinates. First stage of the approved Week 2 chain:
%     geodetic -> ECEF -> local ENU/NED -> azimuth/elevation/range.
%
%   Theory
%     WGS84 is an oblate ellipsoid of revolution. The prime-vertical
%     radius of curvature at latitude phi is:
%         N(phi) = a / sqrt(1 - e^2 * sin(phi)^2)
%     where a is the semi-major axis and e^2 = f(2-f) is the first
%     eccentricity squared, f being the flattening. N(phi) is measured
%     along the ellipsoid normal, not the geocentric radius.
%     ECEF then follows from a right-handed frame centered at the
%     ellipsoid center, X through the equator/prime meridian, Z through
%     the north pole:
%         X = (N(phi) + h)         * cos(phi) * cos(lambda)
%         Y = (N(phi) + h)         * cos(phi) * sin(lambda)
%         Z = (N(phi)*(1-e^2) + h) * sin(phi)
%     The (1-e^2) factor in Z corrects for flattening: without it,
%     off-equator points would sit on a sphere of radius N(phi) instead
%     of the actual WGS84 ellipsoid.
%
%   Singular cases
%     None in the valid geodetic domain. e^2 < 1 for WGS84, so
%     1 - e^2*sin(phi)^2 > 0 for every phi in [-90, 90]; N(phi) is
%     always finite and positive. At the poles (phi = +-90), X and Y
%     correctly reduce to 0 and Z reduces to +-(N(phi)*(1-e^2) + h).
%
%   Inputs  (finite real scalar double)
%     lat_deg  geodetic latitude,  range [-90, 90]              [deg]
%     lon_deg  geodetic longitude, range [-180, 180]            [deg]
%     h_m      ellipsoidal height (WGS84 ellipsoid, not MSL/geoid) [m]
%
%   Outputs
%     x_m, y_m, z_m   ECEF Cartesian coordinates   [m]
%
%   Assumptions / limitations
%     - Scalar inputs only in the Week 2 baseline (no vectorised samples).
%     - h_m is height above the WGS84 ellipsoid. Future MAVLink altitude
%       fields cannot be fed into this function until their vertical
%       datum is independently verified (see WEEK02_RESEARCH.md).
%     - Longitude convention fixed to [-180, 180] for this project.
%
%   Validation
%     tests/unit/test_geometry.m:
%       - reference point lat=30, lon=60, h=0
%         -> x~=2764128.32, y~=4787610.69, z~=3170373.74
%       - sanity points: (0,0,0) -> (a,0,0); (0,90,0) -> (0,a,0);
%         (90,0,0) -> (0,0,b) with b = a(1-f); (0,0,100) -> (a+100,0,0)
%
%   Source (provenance kept separate per item)
%     WGS84 constants / ellipsoid definition (a, 1/f):
%       SRC-022 - NGA STND.0036_1.0.0_WGS84, "Department of Defense World
%       Geodetic System 1984: Its Definition and Relationships with Local
%       Geodetic Systems", v1.0.0, 2014-07-08, Sections 3.1, 3.4, Table 3.1.
%     Geodetic -> ECEF equations (N(phi), X, Y, Z):
%       SRC-023 - IOGP Report 373-07-02, "Geomatics Guidance Note Number 7,
%       Part 2 - Coordinate Conversions and Transformations including
%       Formulas", Revised September 2019, Section 4.1.1
%       (Geographic/geocentric conversions, EPSG method 9602).
%     Derived quantities f = 1/invf and e^2 = f(2-f): DERIVED from SRC-022.
%     API conventions (units, domains): docs/weekly/WEEK02_PLAN.md.

    arguments
        lat_deg (1,1) {mustBeA(lat_deg, "double"), mustBeReal, mustBeFinite, mustBeInRange(lat_deg, -90, 90)}
        lon_deg (1,1) {mustBeA(lon_deg, "double"), mustBeReal, mustBeFinite, mustBeInRange(lon_deg, -180, 180)}
        h_m     (1,1) {mustBeA(h_m,     "double"), mustBeReal, mustBeFinite}
    end

    % --- WGS84 defining parameters (SRC-022) ---
    a    = 6378137.0;          % semi-major axis [m]
    invf = 298.257223563;      % inverse flattening [-]
    f    = 1 / invf;
    e2   = f * (2 - f);        % first eccentricity squared [-]

    % --- degrees to radians ---
    phi    = deg2rad(lat_deg);
    lambda = deg2rad(lon_deg);

    % --- prime-vertical radius of curvature ---
    N = a / sqrt(1 - e2 * sin(phi)^2);

    % --- ECEF coordinates ---
    x_m = (N + h_m)          * cos(phi) * cos(lambda);
    y_m = (N + h_m)          * cos(phi) * sin(lambda);
    z_m = (N * (1 - e2) + h_m) * sin(phi);
end