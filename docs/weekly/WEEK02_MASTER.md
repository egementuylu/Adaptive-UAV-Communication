# Week 02 — Engineering Log

Status: ACTIVE — IMPLEMENTATION IN PROGRESS; HUMAN REVIEW PENDING.

## Week objective

Research, hand-calculate and implement only the pure 3D UAV-GCS geometry approved in `WEEK02_PLAN.md`. The research/human-review checkpoint must be recorded before the Week 2 gate can close.

## Research and understanding evidence

| Contribution | Author / evidence | Human reviewer / date | Decision / corrections |
|---|---|---|---|
| ENU/NED + azimuth/elevation/range derivation | Student A — pending | Student B — pending | Pending |
| WGS84 geodetic/ECEF + ECEF-delta/ENU derivation | Student B — `docs/weekly/weekly_notes/WEEK02_Student_B_Geodesy_Handwritten.pdf`; sources SRC-022 and SRC-023; implementation in `wgs84GeodeticToEcef.m` and `ecefDeltaToEnu.m` | Student A — pending | Human review pending |

## Frozen conventions

Pending research/human review.

Student B's implemented input conventions for review: geodetic latitude/longitude in degrees; longitude in `[-180,180]`; height above the WGS84 ellipsoid in metres; ECEF and ENU components in metres; relative ECEF vector from GCS to UAV (`UAV - GCS`). These are documented in the Student B functions. Final convention freeze awaits human review.

Record at minimum:

- latitude/longitude units
- height datum
- ECEF units
- ENU order/signs
- NED order/signs
- azimuth origin/direction/range
- elevation sign/range
- vertical-axis behavior
- zero-range behavior

## Hand calculations

Student B's handwritten reference cases are recorded below. Student A cases, the end-to-end geodetic hand calculation and independent human checks remain pending.

| Case | Inputs | Expected result | Independent check | Reviewer |
|---|---|---|---|---|
| North | pending | pending | pending | pending |
| East | pending | pending | pending | pending |
| South | pending | pending | pending | pending |
| West | pending | pending | pending | pending |
| Diagonal | pending | pending | pending | pending |
| Vertical | pending | pending | pending | pending |
| WGS84/ECEF reference | Synthetic geodetic point: lat = 0 deg, lon = 0 deg, ellipsoidal h = 0 m | ECEF = (6378137, 0, 0) m; a from SRC-022 | Student B handwritten calculation, p. 3; independent check pending | Student A — pending |
| ECEF-delta/ENU reference | Synthetic GCS: lat = 0 deg, lon = 0 deg; GCS-to-UAV ECEF delta = (0, 40, 0) m | ENU = (40, 0, 0) m; rotation from SRC-023 | Student B handwritten calculation, p. 2; independent check pending | Student A — pending |
| End-to-end geodetic case | pending | pending | pending | pending |

## MATLAB implementation

Student B implemented `src/geometry/wgs84GeodeticToEcef.m` and `src/geometry/ecefDeltaToEnu.m`. Student A's `enuToNed.m` and `enuToAzEl.m` and the joint `geodeticToAzEl.m` integration wrapper are present in the current branch. Human review remains pending. Planned interfaces are listed in `WEEK02_IMPLEMENTATION.md`.

## Tests and validation

`tests/unit/test_geometry.m` includes Student B's WGS84/ECEF and ECEF-delta/ENU reference cases and the joint end-to-end geodetic cases. Actual MATLAB Command Window output is recorded below; written test expectations alone are not a recorded PASS result.

Before the Week 2 gate closes, record:

- MATLAB version
- exact command
- test count
- actual PASS/FAIL output
- optional independent reference/toolbox comparison
- corrections made after review

Student B — MATLAB Command Window output (`version`; `startupProject`; `results = runtests('tests/unit/test_geometry.m')`):

```text
ans =

    '26.1.0.3346908 (R2026a) Update 5'

Project root: C:\Projects\adaptive_uav_communication
Added 9 of 9 project folders to the path.
Running test_geometry
.......... .......... ..
Done test_geometry
_______________

results =

  1×22 TestResult array with properties:

    Name
    Passed
    Failed
    Incomplete
    Duration
    Details

Totals:
  22 Passed, 0 Failed, 0 Incomplete.
  2.0082 seconds testing time.
```

## Open questions

- Exact altitude semantics of future MAVLink position fields remain `TO_BE_VERIFIED`.
- Student B selected SRC-022 (NGA WGS84) for ellipsoid definitions and SRC-023 (IOGP) for ECEF/ENU conversion; final human review is pending.
- Student B's implemented longitude input convention is `[-180,180]`; final human review is pending.
- RFD868x TXPOWER follow-up: Student B's clean/competition settings remain USER_RECORDED as 10/30 dBm (P-007/P-008). Manufacturer manual SRC-024 defines the S4 TXPOWER setting in dBm; `docs/data/FLIGHT_LOGS.md` records the distinction between configured settings and measured RF output. The exact historical modem variant and firmware remain `TO_BE_VERIFIED`. PARAMETER_REGISTRY.csv entries were retained.
- Any additional uncertainty must remain explicit rather than guessed.

## Week gate status

**OPEN — Week 3 blocked.**

Week 2 passes only after every criterion in `WEEK02_PLAN.md` is checked with evidence and `WEEK02_REVIEW.md` is completed.
