# Week 5 normalized RAD export v0.1 (PROPOSED, 8 November 2026)

Closes the *implementation* part of the Week 3 carry-forward "reproducible
normalized export" (Week 5 exit gate 3). The schema is **PROPOSED, not active**:
activation needs Student A/B review and an owner decision. `eligibility` is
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

## Decisions needed before activation (owner/Student A)

1. Accept the column set, empty-cell convention and flag names as schema v0.1.
2. Accept "latest preceding GPS record" as the pairing rule (versus GNSS-time
   alignment or rejection by age), still without an age threshold.
3. Accept the counter-segment rule (any decrease starts a segment).
4. Where the local CSVs live and who regenerates them (Student B rerun).

## Validation

Python 3.13.18: 100/100 OK (91 + 9 new); 6/6 targeted mutants killed.
MATLAB **NOT RUN**. Raw inputs: read-only copies, identities PASS.

## Exact-head handoff — PENDING

* Student B: regenerate the three CSVs from independently hashed originals and
  compare SHA-256 with the summaries; rerun the 100 tests.
* Student A: check units, scaling and the GPS pairing rule; decide items 1–3
  with the owner in your own words.
