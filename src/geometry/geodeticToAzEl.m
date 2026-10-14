function [azimuth_deg, elevation_deg, horizontalRange_m, slantRange_m, enu_m] = ...
    geodeticToAzEl(gcsLat_deg, gcsLon_deg, gcsH_m, uavLat_deg, uavLon_deg, uavH_m)
%GEODETICTOAZEL Line-of-sight geometry from a GCS to a UAV, both WGS84 geodetic.
%
%   [azimuth_deg, elevation_deg, horizontalRange_m, slantRange_m, enu_m] = ...
%       geodeticToAzEl(gcsLat_deg, gcsLon_deg, gcsH_m, uavLat_deg, uavLon_deg, uavH_m)
%
%   Purpose
%     Integration wrapper for the approved Week 2 chain. It only composes
%     the validated building blocks; it contains no geometry equations of
%     its own:
%       WGS84 geodetic --wgs84GeodeticToEcef--> ECEF (GCS and UAV)
%       UAV ECEF - GCS ECEF                     relative ECEF vector
%       --ecefDeltaToEnu (GCS lat/lon)-->       local ENU at the GCS
%       --enuToAzEl-->                          azimuth/elevation/ranges
%
%   Theory
%     delta = ECEF_UAV - ECEF_GCS (always this order: the vector points
%     FROM the GCS TO the UAV, which is the direction the tracker looks).
%     The ENU frame is defined by the GCS latitude/longitude because the
%     angles are observed from the GCS.
%     Equations: see the three called functions.
%
%   Singular cases (inherited from enuToAzEl, exact-zero definition)
%     Coincident points            -> Az = NaN, El = NaN, ranges = 0
%     ENU exactly on vertical axis -> Az = NaN, El = +-90
%     Note: for a real overflight at a general site, subtracting two
%     ~6.4e6 m ECEF coordinates leaves E, N ~1e-10 m instead of exactly 0,
%     so Az is a numerically arbitrary finite value rather than NaN. No
%     tolerance is added in the Week 2 baseline (see WEEK02 open questions).
%
%   Inputs  (finite real scalar double; validated by the called functions)
%     gcsLat_deg, uavLat_deg   geodetic latitude,  [-90, 90]     [deg]
%     gcsLon_deg, uavLon_deg   geodetic longitude, [-180, 180]   [deg]
%     gcsH_m, uavH_m           ellipsoidal height (WGS84, not MSL) [m]
%
%   Outputs
%     azimuth_deg        clockwise from North, [0, 360), or NaN   [deg]
%     elevation_deg      positive above horizon, [-90, 90], or NaN [deg]
%     horizontalRange_m  >= 0                                      [m]
%     slantRange_m       >= 0 (straight-line chord, not surface distance) [m]
%     enu_m              1x3 [East, North, Up] GCS->UAV vector     [m]
%
%   Assumptions / limitations
%     - Both positions in the same WGS84 datum with ellipsoidal heights.
%       Future MAVLink altitude fields are TO_BE_VERIFIED and must not be
%       connected here until their vertical datum is confirmed.
%     - Positions are taken as given: no time alignment, prediction or
%       filtering (out of Week 2 scope).
%     - Scalar inputs only in the Week 2 baseline.
%
%   Validation
%     tests/unit/test_geometry.m, end-to-end section (coincident points,
%     equator +100 m vertical, equator 90-deg chord, equator->North Pole).
%
%   Source
%     Composition of wgs84GeodeticToEcef (SRC-022, SRC-023 4.1.1),
%     ecefDeltaToEnu (SRC-023) and enuToAzEl (project convention,
%     docs/weekly/WEEK02_PLAN.md).

    [gcsX_m, gcsY_m, gcsZ_m] = wgs84GeodeticToEcef(gcsLat_deg, gcsLon_deg, gcsH_m);
    [uavX_m, uavY_m, uavZ_m] = wgs84GeodeticToEcef(uavLat_deg, uavLon_deg, uavH_m);

    % UAV minus GCS: GCS -> UAV line of sight. Never reverse this order.
    [east_m, north_m, up_m] = ecefDeltaToEnu( ...
        uavX_m - gcsX_m, uavY_m - gcsY_m, uavZ_m - gcsZ_m, ...
        gcsLat_deg, gcsLon_deg);

    [azimuth_deg, elevation_deg, horizontalRange_m, slantRange_m] = ...
        enuToAzEl(east_m, north_m, up_m);

    enu_m = [east_m, north_m, up_m];
end
