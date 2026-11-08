# Week 5 measurement policy v1: selection and time-block partition — 9 November 2026

Implements the owner decisions of 2026-11-09
([record](../reviews/OWNER_DECISION_20261109_MEASUREMENT_POLICY.md)) for the two
canonical historical RFD868x flights. Author: Claude (AI). The output lists
**candidate** calibration and holdout rows. It does not fit anything, approve any
row or authorize fitting. MATLAB NOT RUN.

## Rules (`config/week05_measurement_policy.json`)

| Rule | Value | Provenance |
| --- | --- | --- |
| RSSI use | raw, relative within one flight/radio; no dBm; no B0–B1 comparison | owner decision |
| Flying window | first STAT isFlying 0→1 to next 1→0, else end of file | owner decision ("standard package") |
| GPS support | required (range needs the paired fix) | implied |
| Minimum range from antenna | 20 m | owner decision; value proposed by Claude |
| Excluded flags | `SUSPECT_RADIO_STATUS`, `SHORT_CHAIN_ISLAND` | owner decision / implied |
| Post-recovery rows | corroborated included and counted separately; others excluded | owner decision |
| Right-censored end | last 2 s before the last STAT record excluded | owner decision |
| Partition | contiguous blocks from take-off, 60 s; cycle CAL, CAL, HOLD; 5 s guard on each side of internal block boundaries | method: owner decision; values: **ASSUMED (Claude)** |

Range geometry: home (decision A) + owner-estimated south offset (P-053/P-054,
ASSUMED). Rationale for the ASSUMED values: about two thirds calibration and one
third holdout; holdout blocks are spread over the whole flight instead of only
the end. The guards are longer than the about 1 s report repetition found in the
RADIO_STATUS audit, but whether 5 s removes channel correlation is **UNKNOWN**.

## Results (`evidence/week05-measurement-policy-20261109/`)

| | B0 clean | B1 competition |
| --- | --- | --- |
| RAD rows | 856 | 1620 |
| CALIBRATION / HOLDOUT / GUARD / EXCLUDED | 406 / 172 / 102 / 176 | 897 / 402 / 238 / 83 |
| … without post-recovery rows | 179 / **0** / 20 / 164 | unchanged |
| Exclusion reasons (a row can have several) | NOT_FLYING 160, CLOSE_RANGE 172, RIGHT_CENSORED_FINAL_SECONDS 4 | NOT_FLYING 77, CLOSE_RANGE 54, SUSPECT 3 |
| Blocks (role, rows) | 6 blocks: C107, C100, H100, C97, C102, H72 | 13 blocks, 4 HOLD |

Row lists without coordinates: `B0-selection-rows.csv`, `B1-selection-rows.csv`.
Their SHA-256 is in each summary.

### Finding: B0 has no holdout without its recovered part (DERIVED)

B0's pre-recovery flight lasts only about 100 s (804.7–904.8 s), which is blocks
0 and 1, both CALIBRATION. Without the corroborated post-recovery rows, B0 has
**no holdout at all**. The required "without post-recovery" sensitivity for B0
can therefore only be a calibration-side comparison. Options for Student
B/owner, not decided here:
(a) accept that limitation;
(b) use a B0-specific cycle or shorter blocks;
(c) validate B0-without-recovery only against B0's own corroborated holdout,
reported as such.

## Review items (Student B, exact head)

* Re-run `scripts/week05_measurement_selection.py` on independently hashed raw
  files and compare the row-CSV SHA-256 values.
* Check the block/guard values and the guard rule (internal boundaries only).
* Check that every exclusion reason follows the owner decision record.
* Propose changes to the ASSUMED values in your own words if needed.

## Validation

Python 3.13.18: 124/124 OK (118 + 6 new). 11/11 targeted mutants killed with the
bytecode cache disabled; one survived first and got a new test. MATLAB **NOT RUN**.
