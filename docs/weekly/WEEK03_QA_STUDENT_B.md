# Week 03 carry-forward — DataFlash QA and time-alignment requirements (Student B)

Status: EXECUTED READ-ONLY QA, 2026-11-06. AI-assisted (Claude) under the
2026-11-06 AI-first workflow; owner Student B. Human cross-review by Student A: **pending**.
This record does not change the Week 3 status and approves no calibration.

Relation to Week 5: this is Student B's input to [WEEK05_PLAN.md](WEEK05_PLAN.md)
item 3 (B0 parser/ATT/BAT timestamp damage, B1 suspect final RAD) and to the open
items listed in [WEEK03_RESEARCH.md](WEEK03_RESEARCH.md) (indices/offsets and neighbours,
GPS fix/accuracy, altitude datum, time-alignment policy). It proposes dispositions;
it does not resolve or close them without review.

History: first submitted in PR #27 (2026-11-06). #27 was merged into
`feature/week04-ai-first-l0-slice` 48 s after that branch's own PR #24 had been
merged, so the content never reached `main`. Re-submitted unchanged except for the
2026-11-07 correction in Finding 1 below.

## Evidence
- Script: [`scripts/week03_dataflash_qa.py`](../../scripts/week03_dataflash_qa.py)
  (verifies SHA-256 first; decodes with pymavlink; never writes to raw logs).
- Actual output: [`evidence/week03/2026-11-06_student_b_dataflash_qa.txt`](evidence/week03/2026-11-06_student_b_dataflash_qa.txt)
  — Python 3.13.18, pymavlink 2.4.50 (same pymavlink as the 2026-11-03 inventory), numpy 2.5.3.
- Reproduce from repo root:
  `python scripts/week03_dataflash_qa.py data/raw/flight_logs/clean_rf/00000030.BIN data/raw/flight_logs/competition/00000143.BIN`
- Both SHA-256 values and all selected message counts match
  [`2026-11-03_inventory.json`](evidence/week03/2026-11-03_inventory.json).
- Index convention: `idx` = zero-based decoded index per message type; `off` =
  reader byte offset **after** decoding the record (record end). The WEEK03_RESEARCH
  table used record-start offsets, hence e.g. RAD #362 at 9567080 there vs 9567100 here.

## Finding 1 — B0 parser anomaly: scope established
| Item | Result |
|---|---|
| Bad-header bytes | 1680, span [9586197, 9600508] (equals the earlier 1680-byte skip total) |
| RAD records **decoded** inside span | **0**; bracketing RAD #362 (904.793 s) → #363 (905.693 s), Δt 0.900 s, within the observed B0-S3 RAD spacing (median 0.379 s, max 1.041 s). Records lost inside the 1680 skipped bytes **cannot be excluded**; from the median spacing, 1–2 RAD records may be missing (DERIVED estimate, not observed) |
| Records with corrupt TimeUS | **3 only**: ATT #4525 (off 9586618), ATT #4531 (off 9599804), BAT #1810 (off 9599711) — these explain all ATT/BAT TimeUS regressions and implausible maxima |
| GPS/POS inside span | decode with continuous Lat/Lng/Alt/Spd and monotonic time (manual neighbour inspection, 904.5–906.5 s) |

Proposed policy (for Student A review): flag the 3 records `PARSE_ANOMALY_WINDOW`
in a QA companion and flag the RAD interval 904.793–905.693 s as
`PARSE_ANOMALY_GAP` (possible lost records); keep all raw records. The effect on
B0-S3 RAD/GPS analysis is bounded to that single ≤0.9 s interval, not zero.
No byte repair, sorting, interpolation or deletion.

Correction (2026-11-07): the PR #27 version stated that RAD/GPS analysis was
"not affected". That overstated the evidence: absence of decoded RAD records in
the span does not prove that no RAD record was lost in the skipped bytes.

## Finding 2 — segments, counters, suspect samples
- B0 armed segments: 438.610–448.710 s (RAD 20), 774.410–783.210 s (RAD 18),
  **793.710 s – end of log, OPEN END** (last RAD 1148.770 s; RAD 717).
- B1 armed segment: 1119.376–1892.975 s, closed (RAD 1547).
- `Fixed` = 0 for every RAD record in both active segments → carries no information here.
- RxErrors: B0 1 → 200, monotonic. B1 154 → 1501, then 1 at the final record (single drop).
- B1 final RAD (TimeUS 1892534732): RSSI 45, RemRSSI 0, RemNoise 0, RxErrors 1 — confirms `SUSPECT_RADIO_STATUS`.
- B0 has one RAD near-duplicate (Δt < 10 ms).
- Firmware confirmed from MSG: B0 ArduPlane V4.6.3, B1 ArduPlane V4.7.0-dev; both CubeOrangePlus (different board IDs).

## Finding 3 — GNSS quality (active segments)
| | B0-S3 | B1-S1 |
|---|---|---|
| GPS instances / rate | 1 / 5 Hz (Δt median 0.200 s) | 1 / 5 Hz |
| Status counts | 4: 1776 | 3: 2470, 4: 1398 |
| NSats | 31–32 | 28–32 |
| HDop max | 0.50 | 0.56 |
| HAcc median / max [m] | 0.37 / 1.16 | 0.58 / 0.87 |
| VAcc median / max [m] | 0.53 / 1.45 | 0.92 / 1.43 |

GNSS quality is not a limiting factor for geometry at these ranges. Status enum
meaning (3 vs 4) should be confirmed against the firmware documentation before citing.

## Finding 4 — measured range envelope (scope limit)
Horizontal range from HOME (spherical QA approximation, AMSL heights):
B0 max **429 m** (slant 432 m), B1 max **915 m** (slant 917 m); relative altitude
up to 77 m / 90 m. Any channel fitting with these logs is limited to ≈0–0.9 km and
cannot support claims at 3–4 km.

## Time-alignment requirements (proposed, for review)
1. **Time base:** per-log `TimeUS` (boot clock). Never compare raw TimeUS across logs.
2. **External alignment** (GCS logs, video, future RFD900x tests): map via GPS time
   (`GWk`, `GMS`). Measured log-clock drift vs GPS time: 23.6 ppm (B0), 35.5 ppm (B1),
   ≈60 ms over each segment → fit a per-segment linear map, not a constant offset.
3. **RAD ↔ position:** RAD is irregular (median Δt 0.379 s B0, 0.500 s B1; max 1.545 s);
   GPS is 5 Hz. Zero-order hold gives GPS age up to 0.22 s; at the measured max speed
   (B0 43.08 m/s, B1 36.62 m/s in the attached output), the conservative
   0.22 s × 43.08 m/s envelope is ≈9.5 m (DERIVED, not a paired-sample maximum).
   Proposal: linear interpolation of
   position to RAD timestamps, labelled DERIVED, **plus** an explicit `position_age` column;
   no interpolation of RAD fields.
4. **Segments:** use ARM-defined armed intervals; mark B0 open end; exclude short segments
   from statistics but keep them in raw layers.
5. **GCS antenna position is not in the logs.** HOME (ORGN Type 1) and EKF origin
   (Type 0) differ (B1: 19 m in altitude). Ground-antenna position and mast height must be
   entered as USER_RECORDED; HOME must not be silently used as the antenna location.
6. **Height datum:** logs give AMSL; geometry functions expect WGS84 ellipsoidal height.
   For *relative* GCS→UAV geometry with both ends in the same datum, a common geoid offset
   (tested 30–40 m, B1 site, 915 m baseline) changed slant range by ≤6 mm and elevation by
   ≈4e-5 deg (DERIVED numerical check) → acceptable for relative geometry; absolute
   positions still need explicit datum labels.
7. **RSSI vs RemRSSI semantics** (which end measures what; whether remote values are
   delayed) remain TO_BE_VERIFIED for the exact RFD868x firmware; this directly affects
   alignment of each field.

## Not done / still open
No dBm decoding, no PLR from counters, no outage inference from gaps, no normalized
export file yet. Next Student B step after review: normalized export (raw / decoded=unavailable /
derived / QA layers) implementing requirements 1–5.
