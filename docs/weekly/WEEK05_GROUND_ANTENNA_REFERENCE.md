# Week 5 ground-antenna position from "south of take-off" — 8 November 2026

Supports Week 5 exit gate 1 (geometry) and readiness item `antennaGeometry`.
Author: Claude (AI). Relative geometry only: **no coordinates are exported or
committed**. Nothing here selects a propagation model or approves a measurement.
`antennaGeometry` stays PENDING. MATLAB NOT RUN.

## Owner statement (2026-11-08 23:23, verbatim)

"temiz uçuşta kalkışın 1m güneyinde. yarışmada ise kalkışın 10m güneyinde.
enlem boylam bilgisi yok"

Recorded as USER_RECORDED **P-053** (B0, 1 m) and **P-054** (B1, 10 m). Earlier
answers: height about 1 m, stock RFD868x antennas, pointed toward the aircraft
(P-050…P-052).

## Problem

The antenna position is "take-off point + offset south", but the log does not
mark a take-off point. `scripts/week05_ground_antenna_reference.py` takes four
log readings of it and measures how far apart they are. It also measures how
much each choice, and the stated offset itself, moves the horizontal azimuth
and range from the antenna to the aircraft.

| Candidate | Rule |
| --- | --- |
| `home` | last ORGN Type 1 (ArduPilot AHRS home) at or before the first STAT isFlying 0→1 |
| `gpsArm` | first GPS fix (Status ≥ 3) at or after the last ARM-on before take-off |
| `posArm` | first POS (EKF) record at or after that ARM-on |
| `gpsFly` | last GPS fix at or before isFlying 0→1 |

Plane: local tangent plane at `home` with WGS84 radii of curvature (hand checks
in the tests: 1e-5° of latitude at 41° = 1.1105 m; 1e-5° of longitude = 0.8414 m).
"South" is taken as true south (ASSUMED). Points closer than 20 m to the antenna
are left out of the azimuth statistics (ASSUMED reporting threshold).

## Results (`evidence/week05-ground-antenna-reference-20261108/`)

| | B0 clean | B1 competition |
| --- | --- | --- |
| Last ARM-on → isFlying | 793.710 → 804.410 s (10.7 s) | 1119.376 → 1121.375 s (2.0 s) |
| All candidates PRE_RECOVERY | yes | yes |
| Candidate distance from `home`: gpsArm / posArm / gpsFly | 0.34 / 0.00 / 1.77 m | 0.07 / 0.01 / 0.12 m |
| Stated south offset | 1 m | 10 m |
| Range from antenna (home + offset): median / max | 178 m / 430 m | 578 m / 922 m |
| Max azimuth change, `gpsFly` instead of `home` | 4.33° | 0.30° |
| Max azimuth change if the offset is ignored | 2.07° | 22.73° |

The maxima come from the closest points (20–30 m). At the median range the
effect is about atan(d/r): B0 1.77 m at 178 m ≈ 0.6°; B1 10 m at 578 m ≈ 1.0°
(DERIVED hand check).

## Reading (DERIVED)

* **B1:** all four readings agree within 0.12 m, and take-off followed arming
  after 2 s. The 10 m offset is resolved; ignoring it would be a clear error
  close to the antenna.
* **B0:** the readings spread 1.77 m. That is more than the 1 m offset itself,
  because the aircraft moved before isFlying became 1. The B0 antenna position
  is therefore known only to about ±2 m horizontally: about 2° of azimuth at
  60 m range, about 4° at 30 m and about half a degree at the median range.
* **True vs magnetic south:** if the owner meant magnetic south, the antenna
  moves sideways by offset·sin(δ), where δ is the local declination (not looked
  up here). This matters for B1 (10 m) much more than for B0 (1 m).
* **Not covered:** absolute GPS accuracy (UNKNOWN), altitude datum and the
  ground height reference for elevation angles (ground +1 m relative to which
  altitude: home ORGN, GPS, or barometer), antenna patterns. These remain
  open for gate 1.

## Decision needed (owner / Student A)

| Option | Meaning |
| --- | --- |
| A — `home` (ArduPilot home at arming) | Uses the autopilot's own definition, set while the aircraft is still. Within 0.34 m of `gpsArm` in B0 and 0.07 m in B1. |
| B — `gpsArm` | Raw GPS at arming; independent of the EKF. |
| C — `gpsFly` | Position at the start of flight; in B0 the aircraft has already moved 1.77 m. |

AI view: A or B; C is not a take-off *point* in B0. For B0 the result should
carry a ±2 m horizontal position uncertainty, whichever option is chosen. Please
also say whether "south" was true (map) or compass (magnetic) south.

## Validation

Python 3.13.18: 113/113 OK (109 + 4 new). 8/8 targeted mutants killed; three
survived first and got stronger tests. Output JSON checked to contain no
latitude/longitude. MATLAB **NOT RUN**.
