# Week 02 — Pure 3D UAV-GCS Geometry

Status: PASS — Week 2 gate closed on 2026-10-20 (see WEEK02_REVIEW.md). Scope was limited to coordinate geometry and deterministic line-of-sight angles.

## Goal

Build and validate a small MATLAB geometry library that converts UAV and ground-station positions into local relative coordinates, azimuth, elevation and range.

Week 2 must remain independent of RF/channel models, antenna gain, tracker dynamics, prediction, Kalman filtering, LQE and adaptive video.

## Scope freeze

Approved chain:

`WGS84 geodetic positions -> ECEF -> local ENU/NED -> azimuth/elevation/range`

The geometry module receives position samples as inputs. It does not estimate, predict, filter or time-align them.

### Coordinate conventions

Project API convention to research, verify and freeze before implementation:

- geodetic latitude/longitude: degrees at public function interfaces
- height: metres; vertical datum must be explicit
- local ENU: `[East, North, Up]` in metres
- local NED: `[North, East, Down]` in metres
- azimuth: clockwise from North, normalized to `[0, 360)` degrees
- elevation: positive above local horizon, `[-90, 90]` degrees
- horizontal range: metres
- slant range: metres

The exact altitude semantics of future MAVLink data remain `TO_BE_VERIFIED`. Week 2 synthetic tests use explicitly defined positions in a consistent datum.

## Student A — Geometry / integration (~50%)

- Research and derive ENU/NED conventions.
- Research and derive azimuth/elevation from ENU.
- Define singular/undefined cases.
- Produce independent hand references for cardinal and diagonal directions.
- Implement and explain `enuToNed.m` and `enuToAzEl.m`.
- Review Student B's WGS84/ECEF work.
- Participate in integration wrapper and integration tests.

## Student B — Geodesy / validation (~50%)

- Research WGS84 ellipsoid definitions from authoritative sources.
- Derive geodetic-to-ECEF equations with units and domains.
- Derive ECEF-delta-to-local-ENU rotation about the ground-station reference.
- Produce independent reference cases for ECEF/ENU transforms.
- Implement and explain `wgs84GeodeticToEcef.m` and `ecefDeltaToEnu.m`.
- Review Student A's ENU/NED and azimuth/elevation work.
- Participate in integration wrapper and integration tests.

## Planned MATLAB deliverables

After the research checkpoint passes:

- `src/geometry/wgs84GeodeticToEcef.m`
- `src/geometry/ecefDeltaToEnu.m`
- `src/geometry/enuToNed.m`
- `src/geometry/enuToAzEl.m`
- `src/geometry/geodeticToAzEl.m`
- `tests/unit/test_geometry.m`

No Mapping Toolbox dependency is required for the core implementation. If an installed toolbox function is used, it is an optional independent validation reference rather than the expression under test.

## Required synthetic reference cases

The test plan must include independently calculated cases such as:

| Relative ENU [m] | Expected azimuth | Expected elevation |
|---|---:|---:|
| `[0, +R, 0]` | 0 deg | 0 deg |
| `[+R, 0, 0]` | 90 deg | 0 deg |
| `[0, -R, 0]` | 180 deg | 0 deg |
| `[-R, 0, 0]` | 270 deg | 0 deg |
| `[+R, +R, 0]` | 45 deg | 0 deg |
| `[+R, +R, +R]` | 45 deg | derived by hand |
| `[0, 0, +R]` | azimuth undefined | +90 deg |
| `[0, 0, -R]` | azimuth undefined | -90 deg |
| `[0, 0, 0]` | azimuth/elevation undefined | range 0 |

`R` is a synthetic positive distance, not a hardware parameter.

## Explicit exclusions

Do not implement in Week 2:

- RF link budget or FSPL
- antenna gain or radiation pattern
- pointing-error loss
- tracker servo/PID/dynamics
- GNSS noise/filtering
- prediction or Kalman filtering
- position-age effects
- MAVLink parsing
- RFD868x/RFD900x decoding
- LQE
- network/video adaptation

## Exit gate

Week 2 passes only if:

1. WGS84 source and ellipsoid constants used by the implementation are recorded with provenance.
2. Public coordinate/unit conventions are frozen and documented.
3. Geodetic -> ECEF derivation is explained in the student author's own words and human-reviewed.
4. ECEF delta -> ENU/NED derivation is explained and human-reviewed.
5. ENU -> azimuth/elevation/range derivation and angle conventions are explained and human-reviewed.
6. Undefined/singular cases are explicitly specified rather than hidden.
7. Core MATLAB geometry functions contain no RF, prediction, tracker-control, LQE or video logic.
8. Independent unit tests cover cardinal, diagonal, vertical, zero-range and at least one end-to-end geodetic case.
9. Actual MATLAB test output is recorded.
10. Student A and Student B each explain their own implementation and review the other's assigned contribution.
11. Any toolbox/reference comparison is independent of the implementation under test.
12. `WEEK02_REVIEW.md` records unresolved questions rather than guessing.

Week 3 remains blocked until this gate passes.
