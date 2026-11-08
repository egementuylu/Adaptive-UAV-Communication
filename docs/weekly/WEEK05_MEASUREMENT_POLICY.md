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

## Audit fixes 2026-11-09: output contract v2 and validation availability

**Row CSV schema `adaptive-uav-week05-selection-rows/2`.** The policy rules are
unchanged (policy v1). Columns:

`selection_schema_version, policy_id, dataset, dataset_sha256, rad_index,
timeus_exact, candidate_status, role, block, range_m, rad_recovery_class,
rad_corroborated, gps_index, gps_status, gps_age_s, gps_recovery_class,
gps_corroborated, any_post_recovery, export_flags, reasons`

* `export_flags` holds the export flags verbatim. The v1 CSV dropped them, for
  example `COUNTER_SEGMENT_START` and `RIGHT_CENSORED_RECORDING_END`.
* `candidate_status` is `CANDIDATE_NOT_APPROVED` for CALIBRATION/HOLDOUT rows and
  `NOT_SELECTED` otherwise. **Candidate roles are not accepted measurements.**
* RAD and GPS recovery are separate columns. The "without post-recovery"
  sensitivity now drops a row when either its RAD or its paired GPS record is
  post-recovery.
* No coordinates. Writing refuses the raw input and any existing file.

**Counts did not change.** In B0 every post-recovery RAD row is also paired with
a post-recovery GPS fix and vice versa (493/493, `postRecoveryBreakdown`). For
the rows shared with v1, `rad_index`, time, role, block, range and reasons are
identical (`selection-v1-v2-comparison.json`).

**Machine-readable validation availability** (`validationAvailability`):

| | with post-recovery | without post-recovery | limitations |
| --- | --- | --- | --- |
| B0 | CAL 406 / HOLD 172: HOLDOUT_AVAILABLE | CAL 179 / HOLD 0: **NO_HOLDOUT** | NO_HOLDOUT_WITHOUT_POST_RECOVERY, GUARD_ADEQUACY_UNKNOWN, PARTITION_VALUES_ASSUMED |
| B1 | CAL 897 / HOLD 402: HOLDOUT_AVAILABLE | same | GUARD_ADEQUACY_UNKNOWN, PARTITION_VALUES_ASSUMED |

`validatedHoldoutPerformanceClaimAllowed` is always false: no model has been
fitted or validated.

**GPS quality (descriptive only, no rule in policy v1).** All candidate rows
have a fix: B0 status 4 (578 rows), age ≤ 0.22 s; B1 status 3 (823) or 4 (476),
age ≤ 0.20 s. Status meanings follow ArduPilot's GPS status enum (LITERATURE,
not re-verified here). Adding a fix-quality or age rule is a separate
owner/Student B decision.

## Options for B0 without its recovered part (for Student B; nothing chosen)

No model scores exist yet, so none of these options was chosen or ranked
against results. A choice must be made before any fitting and recorded as a
separate owner/Student B decision.

| Option | What it gives | Independence limit |
| --- | --- | --- |
| (a) Accept: B0-without-recovery is calibration-only | honest; no extra split | no B0 validation without the recovered part |
| (b) B0-specific shorter blocks in the 100 s pre-recovery span (e.g. 20–30 s) | a small holdout | blocks seconds apart in one flight; 5 s guards not shown to remove correlation; very few independent segments |
| (c) Leave-one-block-out inside the pre-recovery span | uses all 100 s | same correlation limit as (b); estimates of variance are optimistic |
| (d) Validate B0 against B1 | a fully separate flight | different link identity (TX power, band, firmware, environment): this tests transfer, not fit |
| (e) New controlled flight data | real independence | needs a new flight; outside Week 5 |

## Review items (Student B, exact head)

* Re-run `scripts/week05_measurement_selection.py` on independently hashed raw
  files and compare the row-CSV SHA-256 values.
* Check the block/guard values and the guard rule (internal boundaries only).
* Check that every exclusion reason follows the owner decision record.
* Propose changes to the ASSUMED values in your own words if needed.

## Validation

Python 3.13.18: 124/124 OK (118 + 6 new). 11/11 targeted mutants killed with the
bytecode cache disabled; one survived first and got a new test. MATLAB **NOT RUN**.
