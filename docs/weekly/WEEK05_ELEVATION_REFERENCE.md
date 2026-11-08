# Week 5 elevation-angle height reference — 8 November 2026

Supports Week 5 exit gate 1 (geometry, heights) and readiness item
`antennaGeometry`. Author: Claude (AI). Relative heights and angles only, no
coordinates. No propagation model is selected and no measurement is approved.
`antennaGeometry` stays PENDING. MATLAB NOT RUN.

## Who chose

The owner delegated the choice (2026-11-08 23:52, verbatim): "elevasyon için
referansı sen al benim bi fikrim yok." The selection below is therefore an
**AI choice**, not a student or owner engineering decision. Student A/B review
can overturn it. The tool keeps every alternative in its output so the choice
can be changed without new code.

## Model

el = atan2(h_aircraft − h_antenna, r)

| Symbol | Meaning | Unit | Source / class |
| --- | --- | --- | --- |
| r | horizontal range from antenna to aircraft | m | home (owner decision A) + owner-estimated south offset (P-053/P-054, ASSUMED); WGS84 local plane |
| h_antenna | antenna height above the home ground level | m | P-050, about 1 m (ASSUMED, owner estimate) |
| h_aircraft | aircraft height above the home ground level | m | one of the variants below (MEASURED records, DERIVED differences) |

Assumptions: the ground between home and antenna is level; home was set with
the aircraft at ground level. Points within 20 m of the antenna are excluded
(ASSUMED reporting threshold). POS/BARO are paired with each GPS fix as the
latest record at or before it (no interpolation).

| Variant | Definition |
| --- | --- |
| **`posRelHome` (selected)** | `POS.RelHomeAlt`: ArduPilot's EKF height above home |
| `gpsMinusHome` | `GPS.Alt − ORGN(Type 1).Alt` (file's own cm→m scaling) |
| `baroSinceArm` | `BARO(I=0).Alt` minus its value at the last ARM-on before take-off |

## Results (`evidence/week05-elevation-reference-20261108/`)

| | B0 clean | B1 competition |
| --- | --- | --- |
| Points used / after take-off | 1695 / 1724 | 3921 / 3932 |
| Selected elevation: median / p95 / max | 14.4° / 32.7° / 47.9° | 6.3° / 10.4° / 26.5° |
| Selected elevation: min | −5.7° | −6.8° |
| Selected height: median / max | 48.8 m / 68.0 m | 69.1 m / 78.0 m |
| GPS − selected height: median / max abs / at end | +1.4 / 20.5 / +18.2 m | +8.6 / 15.0 / −4.9 m |
| BARO − selected height: median / max abs / at end | −2.4 / 17.8 / +1.1 m | +0.2 / 8.3 / −0.2 m |
| Max elevation change, GPS instead of selected | 7.1° | 6.3° |
| Max elevation change, BARO instead of selected | 11.3° | 9.4° |
| Max elevation change if the antenna is 1 m higher | 2.7° | 2.5° |

Maxima come from the closest used points; median-range effects are much
smaller.

## Why `posRelHome` (AI reasoning, DERIVED)

1. It is ArduPilot's own height above the same home point that is already the
   horizontal reference (decision A), so both axes share one origin.
2. In B1 it tracks the barometer closely (median difference +0.2 m, −0.2 m at
   the end). BARO differs by more than 6 m at only 11 of 3932 points, all within
   the first 8 s after take-off. GPS height differs by more than 6 m at 2863
   points: it sits about +5…+14 m above in flight and −4.9 m on the ground after
   landing. A GPS-based reference would carry a varying bias of several metres.
   `posRelHome` drops below −1 m at 41 points around landing (1889–1899 s).
3. In B0 the differences are larger than 6 m at 39 points (GPS) and 94 points
   (BARO) of 1724. These include the initial climb (BARO, about 806–808 s) and
   the last two seconds (1147.5–1149.2 s). In the last second POS and BARO fall
   to about −15…−17 m below home while GPS stays at +1…+3 m. These points lie
   in B0's right-censored final interval (Q2 = 2B). Their cause (rapid descent,
   GPS lag or a sensor effect) is **UNKNOWN**. They are not interpreted here
   and are left for the segment/eligibility decision.
4. EK3_SRC1_POSZ = 1 in the competition parameter snapshot (P-024; enum
   meaning TO_BE_VERIFIED). If 1 means barometer, the EKF height is
   barometer-led, which is consistent with point 2.

Limits: barometric height drifts with weather and temperature over a flight.
The ±1 m antenna-height estimate moves elevation by up to 2.5–2.7° near the
antenna. Absolute height accuracy is UNKNOWN.

Tracker note (DERIVED): the highest elevations are 48° (B0) and 26.5° (B1). No
point approaches overhead (≥ 80°) in these two flights.

## Validation

Python 3.13.18: 118/118 OK (114 + 4 new). 11/11 targeted mutants killed with
the bytecode cache disabled; three survived first and got stronger fixtures.
MATLAB **NOT RUN**.
