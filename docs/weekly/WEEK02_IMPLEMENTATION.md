# Week 02 — Geometry Implementation Task Sheet

Status: ACTIVE — IMPLEMENTATION IN PROGRESS.
Human review is required before the Week 2 exit gate closes.

## Implementation principle

Keep each coordinate transformation small, deterministic and independently testable.

No function in `src/geometry/` may read MAVLink, use RF metrics, predict motion or depend on tracker/video state.

## Planned interfaces

### `wgs84GeodeticToEcef.m`

Purpose:
- convert one WGS84 geodetic point to ECEF Cartesian coordinates.

Initial public inputs:
- latitude [deg]
- longitude [deg]
- ellipsoidal height [m]

Outputs:
- X [m]
- Y [m]
- Z [m]

Requirements:
- finite real scalar inputs for the first baseline
- latitude domain validated
- longitude convention documented
- constants and provenance documented

### `ecefDeltaToEnu.m`

Purpose:
- rotate a relative ECEF vector into local ENU at the ground-station reference.

Inputs:
- delta X/Y/Z [m]
- ground-station latitude [deg]
- ground-station longitude [deg]

Outputs:
- East/North/Up [m]

### `enuToNed.m`

Purpose:
- explicit convention conversion.

Input:
- East/North/Up [m]

Output:
- North/East/Down [m]

### `enuToAzEl.m`

Purpose:
- calculate local line-of-sight angles and ranges.

Inputs:
- East/North/Up [m]

Outputs:
- azimuth [deg]
- elevation [deg]
- horizontal range [m]
- slant range [m]

Required behavior:
- azimuth normalized to `[0, 360)`
- vertical-axis azimuth returned as `NaN`
- zero-range azimuth/elevation returned as `NaN`
- ranges remain zero/nonnegative as mathematically appropriate

### `geodeticToAzEl.m`

Purpose:
- integration wrapper only.

Inputs:
- ground geodetic position
- UAV geodetic position

Outputs:
- azimuth/elevation
- ENU relative vector
- horizontal/slant range

It must compose the smaller validated functions rather than duplicate their equations.

## Unit-test design

Create `tests/unit/test_geometry.m`.

Tests must be based on independent expected values rather than calling the same formula twice.

Minimum categories:

1. cardinal ENU azimuths
2. diagonal azimuth/elevation
3. vertical-axis singularity
4. zero-range singularity
5. ENU <-> NED sign/order convention
6. WGS84/ECEF reference points
7. ECEF-delta -> ENU orientation
8. end-to-end geodetic -> az/el reference
9. invalid input/domain behavior

## Validation hierarchy

Preferred:

`hand/reference value -> project implementation`

Optional, if available:

`authoritative/toolbox implementation -> independent comparison`

Do not make optional Mapping Toolbox availability a Week 2 requirement.

## Code-review checkpoint

Before merge:

- Student A explains Student A-authored functions and tests.
- Student B explains Student B-authored functions and tests.
- Each student reviews the other's assigned implementation.
- actual MATLAB command/version/result is recorded in `WEEK02_MASTER.md`.
