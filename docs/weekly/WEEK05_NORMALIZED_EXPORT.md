# Week 5 normalized RAD export v0.1 (ACTIVE since 8 November 2026)

Closes the *implementation* part of the Week 3 carry-forward "reproducible
normalized export" (Week 5 exit gate 3). The schema is **ACTIVE** by owner
decision on 2026-11-08 ([record](../reviews/OWNER_DECISION_20261108_B0_RECOVERY_SCHEMA.md));
Student A/B reviews are still PENDING. `eligibility` is
`NOT_EVALUATED` for every row. Decoded radio fields stay unavailable
(`radioDecoding` PENDING). Week 5 ACTIVE/PENDING; CP-L1-002 OPEN; fitting
BLOCKED; 0 approved measurements. Author: Claude (AI).

## What a row is

One row per decoded RAD record, columns from
`docs/data/COMMON_TIMESERIES_SCHEMA.md` plus provenance companions:

| Group | Columns | Rule |
| --- | --- | --- |
| Identity | dataset, dataset_sha256, rad_index, rad_byte_offset, timeus_exact, timestamp_s | TimeUS kept as exact string; seconds DERIVED |
| Structure | recovery_class, chain_records | from the frozen-prefix walk (PR56/PR57) |
| ARM | arm_state, arm_events_before | last ARM record at or before the RAD; `UNKNOWN` before the first |
| Radio raw | rssi_raw, remote_rssi_raw, noise_raw, remote_noise_raw, txbuf_raw, rxerrors, fixed | unchanged integers (FMTU: unitless, unscaled) |
| Counters | counter_segment, delta_t_s, delta_rxerrors, delta_fixed | a counter decrease starts a new segment; deltas only inside a segment; empty at segment start. Counts, not rates or PLR |
| Radio decoded | rssi_decoded … remote_noise_decoded | always empty (unavailable) |
| GPS | gps_index, gps_timeus_exact, gps_age_s, gps_status, gps_nsats, gps_hdop, lat/lon/alt raw and scaled | latest GPS with TimeUS ≤ RAD TimeUS; none before the first or after the last GPS (no extrapolation, no interpolation, no age cut-off); scaling from the file's FMTU/MULT, multipliers rounded to 7 significant digits (float32 storage of powers of ten) and values rounded to that decimal resolution |
| QA | flags, eligibility, provenance | flags below; eligibility `NOT_EVALUATED` |

Flags: `POST_RECOVERY_UNVERIFIED`, `SHORT_CHAIN_ISLAND`, `GPS_POST_RECOVERY_UNVERIFIED`,
`COUNTER_SEGMENT_START`, `SUSPECT_RADIO_STATUS` (RSSI, RemRSSI or RemNoise = 0),
`OPEN_FINAL_ARM_INTERVAL`, `OUTSIDE_GPS_SUPPORT`. Flags describe; they do not
select or exclude rows.

Owner-decision flags (2026-11-08), always **in addition to** the flags above:

* `CORROBORATED_POST_RECOVERY` / `GPS_CORROBORATED_POST_RECOVERY` (Q1 = 1B): the
  RAD record / attached GPS record is `POST_RECOVERY_UNVERIFIED`, lies in a chain
  of at least 10 records, does not touch a low-coverage block, and the file passes
  all three dataset checks (DSF residual 0 with `Dp` 0 across the envelope; no
  GNSS offset step > 50 ms; every ARM matched by EV and not contradicted by STAT).
  The taint flag stays on the same row.
* `RIGHT_CENSORED_RECORDING_END` (Q2 = 2B): the row is in an open final ARM
  interval and the file has no disarm evidence (ARM, EV or STAT) after the last
  arm-on. The interval ends at the end of the data; no disarm time is invented.

Empty cell = unavailable. The CSV contains coordinates, so the tool refuses to
write inside the repository and the CSV is **not committed**. Its SHA-256 and
size are recorded so that a reviewer can regenerate and compare it.

## Results (`evidence/week05-normalized-export-20261108/`, source `bccf6c1`)

| | B0 | B1 | S1 (secondary) |
| --- | --- | --- | --- |
| Rows | 856 | 1620 | 995 |
| Counter segments | 1 | 3 | 1 |
| POST_RECOVERY_UNVERIFIED | 493 | 0 | 0 |
| OPEN_FINAL_ARM_INTERVAL | 717 | 0 | 0 |
| SUSPECT_RADIO_STATUS | 0 | 3 | 0 |
| OUTSIDE_GPS_SUPPORT | 0 | 0 | 0 |
| CSV SHA-256 (prefix) | `002253b3ac2c` | `b8befd9f9e31` | `161dee8fca5e` |

GPS pairing cross-check: identical to the pymavlink-based pairing committed in
`evidence/week05-measured-qa-20261107` (B0 856/856, B1 1620/1620, 0 mismatches).

## Results with owner-decision flags (`evidence/week05-owner-decisions-b0-schema-20261108/`)

| | B0 | B1 | S1 (secondary) |
| --- | --- | --- | --- |
| Dataset post-recovery status | CORROBORATED | not applicable (no envelope) | not applicable |
| CORROBORATED_POST_RECOVERY | 493 of 493 | 0 | 0 |
| GPS_CORROBORATED_POST_RECOVERY | 493 | 0 | 0 |
| RIGHT_CENSORED_RECORDING_END | 717 | 0 | 0 |
| CSV SHA-256 (prefix) | `d25ebf312b68` | `21b15d8194ef` | `7dc1408b4228` |

Against the PR62 CSVs only `schema_version`, `provenance` and (B0) `flags` change;
no flag is removed and no other value differs (`csv-diff-vs-pr62.json`).

## Decisions

1. Column set, empty-cell convention and flag names as schema v0.1: **ACTIVE**
   (owner, 2026-11-08).
2. "Latest preceding GPS record" pairing, without an age threshold, is the v0.1
   row rule. It is not a measurement-selection policy; GNSS-time alignment or an
   age rule would be a new decision.
3. Counter-segment rule (any decrease starts a segment): part of v0.1 as
   implemented; Student A review PENDING.
4. Local CSV location and Student B regeneration: still open.

## Audit fixes 2026-11-09 (no column or value change)

* **Time order, fail closed.** RAD, GPS and ARM TimeUS must each be strictly
  increasing in file order. A regression raises `TIME_ORDER_VIOLATION:<type>`
  and a duplicate raises `DUPLICATE_TIMESTAMP:<type>`. Nothing is sorted,
  trimmed, interpolated or segmented; reboot segmentation would need a separate
  reviewed policy. Equal times across types mean "at or before" (unchanged).
  B0/B1/S1 pass, and their CSV SHA-256 values are unchanged (d25ebf312b68,
  21b15d8194ef, 7dc1408b4228).
* **Safe output.** The CSV is written with exclusive create
  (`week05_safe_output.write_new`): never the raw input, never an existing
  file or symlink. The check also runs before any processing.
* GPS fix quality and GPS age: still no rule. Exporting `gps_status` and
  `gps_age_s` remains descriptive. Any threshold is an owner/Student B decision.

## Validation

Python 3.13.18: 100/100 OK (91 + 9 new); 6/6 targeted mutants killed.
MATLAB **NOT RUN**. Raw inputs: read-only copies, identities PASS.

Owner-decision change: Python 3.13.18 106/106 OK (100 + 6 new); 5/5 targeted
mutants killed (one survived first and got a new test). MATLAB **NOT RUN**.

## Exact-head handoff — PENDING

* Student B: regenerate the three CSVs from independently hashed originals and
  compare SHA-256 with the owner-decision summaries; rerun the 106 tests.
* Student A: check units, scaling and the GPS pairing rule; decide items 1–3
  with the owner in your own words.
