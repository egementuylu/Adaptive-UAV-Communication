# Week 02 — Engineering Log

Status: WEEK 2 COMPLETE; WEEK 2 GATE PASS (2026-10-20).

## Week objective

Research, hand-calculate, implement and test only the pure 3D UAV-GCS geometry approved in `WEEK02_PLAN.md`:

`WGS84 geodetic -> ECEF -> relative ECEF (UAV - GCS) -> local ENU/NED -> azimuth/elevation/range`

## Research and understanding evidence

| Contribution | Author / evidence | Human reviewer / date | Decision / corrections |
|---|---|---|---|
| ENU/NED + azimuth/elevation/range derivation | Student A — [handwritten notes](weekly_notes/WEEK02_Student_A_Geometry_Handwritten.pdf) | Student B — Face-to-face cross-review; confirmed by Student A on 2026-10-20 | Approved |
| WGS84 geodetic/ECEF + ECEF-delta/ENU derivation | Student B — [handwritten notes](weekly_notes/WEEK02_Student_B_Geodesy_Handwritten.pdf); sources SRC-022 and SRC-023; implementation in `wgs84GeodeticToEcef.m` and `ecefDeltaToEnu.m` | Student A — Face-to-face cross-review; confirmed by Student A on 2026-10-20 | Approved |

Assistant review notes on Student A's hand calculations (2026-10-09, Claude; not a human review): case 8 elevation must read −90° (U < 0); "atan2(0,0) = NaN" should read "undefined → NaN by project rule" because MATLAB `atan2(0,0)` returns 0.

## Frozen conventions

Implemented and tested in `src/geometry/`; confirmed in the face-to-face cross-review (2026-10-20).

| Item | Convention |
|---|---|
| Latitude / longitude | degrees at every public interface |
| Latitude domain | [−90, 90], enforced (`mustBeInRange`) |
| Longitude domain | [−180, 180], enforced; no silent normalization |
| Height | metres, **ellipsoidal** (WGS84), not MSL/geoid |
| ECEF | [X, Y, Z] metres, WGS84, X through equator/prime meridian, Z through North Pole |
| Relative vector | always `ECEF_UAV − ECEF_GCS` (GCS → UAV) |
| ENU | [E, N, U] metres at the GCS geodetic lat/lon |
| NED | [N, E, D] = [N, E, −U] metres |
| Azimuth | degrees, clockwise from North, [0, 360) |
| Elevation | degrees, positive above horizon, [−90, 90] |
| Ranges | horizontal `hypot(E,N)`, slant `hypot(Rh,U)`, metres, ≥ 0 |
| Vertical axis (E = N = 0, U ≠ 0) | Az = NaN, El = ±90° (exact-zero rule, no tolerance) |
| Zero range (E = N = U = 0) | Az = NaN, El = NaN, Rh = Rs = 0 |
| 360° wrap | a `mod` result that rounds to exactly 360 is returned as 0 |
| Poles (ENU reference) | East/North orientation defined by the explicit GCS longitude input |
| Numeric type | finite real scalar `double` (single/int/char rejected) |

Sources: WGS84 constants a = 6378137.0 m, 1/f = 298.257223563 — SRC-022 (NGA STND.0036 v1.0.0, §3.1, §3.4, Table 3.1). Geodetic→ECEF — SRC-023 (IOGP 373-07-02, §4.1.1). ECEF→topocentric ENU — SRC-023 §4.1.2. f and e² = f(2−f) are DERIVED.

## Hand calculations

| Case | Inputs | Expected result | Independent check | Reviewer |
|---|---|---|---|---|
| North / East / South / West | ENU [0,100,0] / [100,0,0] / [0,−100,0] / [−100,0,0] m | Az 0 / 90 / 180 / 270°, El 0, Rh = Rs = 100 m | `test_enuToAzEl_cardinalDirections` | Face-to-face (2026-10-20) |
| Diagonals (4 quadrants) | ENU [±100, ±100, 0] m | Az 45 / 135 / 225 / 315°, Rh = Rs = 100√2 m | `test_enuToAzEl_horizontalDiagonals` | Face-to-face (2026-10-20) |
| 3D diagonal | ENU [100,100,100] m | Az 45°, El = atan(1/√2) ≈ 35.26438968°, Rs = 100√3 m | `test_enuToAzEl_3dDiagonal` | Face-to-face (2026-10-20) |
| Vertical up / down | ENU [0,0,±100] m | Az NaN, El ±90°, Rh 0, Rs 100 m | `test_enuToAzEl_verticalUp/Down` | Face-to-face (2026-10-20) |
| Zero range | ENU [0,0,0] | Az NaN, El NaN, Rh = Rs = 0 | `test_enuToAzEl_zeroRange` | Face-to-face (2026-10-20) |
| ENU→NED | ENU [20,50,30] m | NED [50,20,−30] m | `test_enuToNed_orderAndSign` | Face-to-face (2026-10-20) |
| WGS84/ECEF reference (Student B handwritten, p. 3) | lat 0°, lon 0°, ellipsoidal h 0 m | ECEF = (6378137, 0, 0) m; a from SRC-022 | `test_wgs84GeodeticToEcef_equatorPrimeMeridian` | Face-to-face (2026-10-20) |
| ECEF-delta/ENU reference (Student B handwritten, p. 2) | GCS lat 0°, lon 0°; ECEF delta (0, 40, 0) m | ENU = (40, 0, 0) m; rotation from SRC-023 | same axis rule as `test_ecefDeltaToEnu_axisOrientationAtOrigin` | Face-to-face (2026-10-20) |
| WGS84/ECEF reference | lat 30°, lon 60°, h 0 | X ≈ 2764128.32, Y ≈ 4787610.69, Z ≈ 3170373.74 m | `test_wgs84GeodeticToEcef_referencePoint` | Face-to-face (2026-10-20) |
| WGS84/ECEF sanity | (0,0,0) / (0,90,0) / (90,0,0) / (0,0,100) | (a,0,0) / (0,a,0) / (0,0,b = a(1−f)) / (a+100,0,0) | four `test_wgs84GeodeticToEcef_*` tests | Face-to-face (2026-10-20) |
| ECEF delta → ENU | GCS 30°/60°, Δ = (400,250,120) m; GCS 0°/0° axis cases | E ≈ −221.41, N ≈ −104.33, U ≈ 420.71 m; E = dY, N = dZ, U = dX | `test_ecefDeltaToEnu_*` | Face-to-face (2026-10-20) |
| End-to-end geodetic case | GCS (0,0,0) → UAV (0,±90,0), (0,0,100), (90,0,0); coincident points | Az 90/270°, El −45° (tangent-chord), Rs = a√2; vertical El 90°; pole El = −atan(a/b) ≈ −45.09621215° | four `test_geodeticToAzEl_*` tests | Face-to-face (2026-10-20) |

## MATLAB implementation

| File | Author | Purpose |
|---|---|---|
| `src/geometry/enuToNed.m` | Student A (Claude-assisted) | ENU → NED convention change |
| `src/geometry/enuToAzEl.m` | Student A (Claude-assisted) | ENU → azimuth / elevation / ranges, singular cases |
| `src/geometry/wgs84GeodeticToEcef.m` | Student B (documentation edits by Claude at Student A's request) | WGS84 geodetic → ECEF |
| `src/geometry/ecefDeltaToEnu.m` | Student B (documentation edits by Claude at Student A's request) | relative ECEF → local ENU at GCS |
| `src/geometry/geodeticToAzEl.m` | Joint wrapper (Claude-assisted) | composes the three functions; no own equations |
| `tests/unit/test_geometry.m` | Student A + Student B sections (Claude-assisted additions) | 22 independent unit / end-to-end tests |

No Mapping Toolbox dependency. No RF, antenna, tracker, prediction, Kalman, LQE, MAVLink or video logic. Commit: `23cca73` on `feature/week02-geometry` (pushed 2026-10-14; merged to `main` via PR #18).

## Tests and validation

- MATLAB 26.1.0.3346908 (R2026a) Update 5, 2026-10-14, Student A machine.
- Command: `startupProject; results = runtests('tests/unit/test_geometry.m'); assertSuccess(results); results_all = runtests('tests/unit'); assertSuccess(results_all)`
- Result: `test_geometry` **22 Passed, 0 Failed, 0 Incomplete**; full `tests/unit` **30 Passed, 0 Failed, 0 Incomplete**. Raw output: [WEEK02_UNIT_TEST_RESULTS.txt](WEEK02_UNIT_TEST_RESULTS.txt).
- Expected values come from hand calculations or closed-form geometry (tangent-chord angle, b = a(1−f)), never from the expression under test. Tolerances are justified in the test file (exact references 1e-12; ECEF scale 1e-6 m; rounded references by printed precision).
- Optional toolbox comparison: not performed (not required by `WEEK02_PLAN.md`).
- Independent re-run by Student B on a separate machine (`C:\Projects\adaptive_uav_communication`), R2026a Update 5: **22 Passed, 0 Failed, 0 Incomplete** — output below.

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

- Exact altitude semantics of future MAVLink position fields remain `TO_BE_VERIFIED`; no MAVLink field is connected to the geometry functions.
- Real-site vertical overflight: at a general GCS location (e.g. 41°N, 29°E, UAV directly overhead) subtracting two ~6.4e6 m ECEF coordinates leaves E, N ≈ 1e-10 m, so azimuth is a numerically arbitrary finite value instead of NaN (elevation ≈ 90° is correct). No tolerance was added without engineering justification; to be decided with the tracker keyhole/overhead behaviour (Week 8).
- Wrapper input errors are reported by the called functions, so the "argument position" in the message refers to the inner call.
- RFD868x TXPOWER follow-up: Student B's clean/competition settings remain USER_RECORDED as 10/30 dBm (P-007/P-008). Manufacturer manual SRC-024 defines the S4 TXPOWER setting in dBm; `docs/data/FLIGHT_LOGS.md` records the distinction between configured settings and measured RF output. The exact historical modem variant and firmware remain `TO_BE_VERIFIED`. PARAMETER_REGISTRY.csv entries were retained.
- Applicable university/journal AI-use disclosure requirements (carried from Week 1).
- Any additional uncertainty must remain explicit rather than guessed.

## Review method

Week 2 cross-reviews (Student B ↔ Student A: derivations, hand calculations, code and tests) were held face to face. Per Student A (2026-10-20), detailed review minutes are not kept; this log records only that the reviews took place and the outcome. No corrections beyond those already in the committed code were reported.

## Week gate status

**PASS — Week 2 exit gate closed on 2026-10-20. Week 3 may begin.**

All twelve `WEEK02_PLAN.md` exit criteria pass (see `WEEK02_REVIEW.md`). Open questions above are recorded, not blocking. Remaining housekeeping: merge the gate-closure documentation into `main`.
