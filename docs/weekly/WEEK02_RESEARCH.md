# Week 02 — Geometry Research and Hand-Calculation Tasks

Status: COMPLETE — research and hand checks done; face-to-face cross-review confirmed 2026-10-20 (see WEEK02_MASTER.md).

## Research objective

Understand and independently derive the coordinate transformations needed to convert UAV and ground-station positions into deterministic local line-of-sight geometry.

## Student A research tasks

1. Define ENU and NED axes and sign conventions.
2. Explain the relationship between ENU and NED.
3. Derive azimuth from East/North components for the project convention:
   - North = 0 deg
   - East = 90 deg
   - clockwise positive
   - normalize to `[0, 360)`
4. Derive elevation from Up and horizontal range.
5. Define horizontal and slant range.
6. Explain why azimuth is undefined on the vertical axis and why both azimuth/elevation are undefined at zero range.
7. Produce hand calculations for cardinal, diagonal and vertical synthetic cases.

## Student B research tasks

1. Locate an authoritative WGS84 ellipsoid definition and record source/revision.
2. Define:
   - semi-major axis `a`
   - flattening `f`
   - first eccentricity squared `e^2`
   - prime-vertical radius of curvature `N(phi)`
3. Derive geodetic latitude/longitude/height to ECEF equations.
4. Define the ECEF reference frame and units.
5. Derive the rotation from relative ECEF coordinates to local ENU coordinates about the ground-station latitude/longitude.
6. Produce at least two independently checked reference cases.
7. Explain what height datum the equations expect and why future MAVLink altitude fields cannot be connected until their semantics are verified.

## Source discipline

For every external equation or convention:

- record authoritative source title
- record exact section/page or stable URL
- record access/revision information where applicable
- identify variables and units
- distinguish source definition from student derivation
- do not treat a software output as the mathematical source

Research-paper/database entries may support context, but geodetic definitions should prefer authoritative geodesy/standards documentation.

## Hand-calculation checkpoint

Before implementation, record:

### Student A

- North / East / South / West azimuth checks
- northeast diagonal check
- positive and negative vertical-axis behavior
- one nontrivial elevation calculation
- zero-range behavior

### Student B

- one simple geodetic-to-ECEF sanity case with an independently known result
- one ECEF-delta-to-ENU transformation check
- sign/orientation checks for East, North and Up axes

## Human review checkpoint

Before the Week 2 geometry model is frozen:

- Student B reviews Student A's ENU/NED and azimuth/elevation explanation.
- Student A reviews Student B's WGS84/ECEF/ENU explanation.
- Reviewer, date, corrections and decision are recorded in `WEEK02_MASTER.md`.

Assistant output alone does not pass this checkpoint.
