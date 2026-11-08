# PR56 AI review — corrective changes (R-2 to R-9)

AI-authored by Claude, 2026-11-08. Draft only; not Student A/B review and not an
owner decision. Findings are defined in `PR56_CLAUDE_AI_REVIEW.md`.

| ID | Change | File |
| --- | --- | --- |
| R-2 | `prefixTailClockFlags`: PRE_RECOVERY records (last 8 before the first gap) whose `TimeUS` exceeds 2^53−1 are listed. Classification itself is unchanged. | `scripts/week05_recovery_confidence.py` |
| R-3 | Forward-jump check compares with the previous same-type record even after taint; reason `FORWARD_FROM_TAINTED_OR_ANOMALOUS_REFERENCE`. | `scripts/week05_raw_boundaries.py` |
| R-4 | Forward rule only for periodic RAD/ATT/BAT (ASSUMED); untainted jumps spanning an untainted ARM-on go to `loggingPauseCandidates`, not `clockAnomalies`. | `scripts/week05_raw_boundaries.py` |
| R-5 | A last disarm that is not PRE_RECOVERY gives `LAST_CANDIDATE_DISARM_POST_RECOVERY_UNVERIFIED`. | `scripts/week05_recovery_confidence.py` |
| R-6 | `lastRADByteWindow` writes `xx` for bytes outside known neighbour boundaries or inside records with Lat/Lng columns. | `scripts/week05_recovery_confidence.py` |
| R-8 | Config resolved from `__file__`, not the working directory (code and test). | `scripts/week05_segment_diagnostic.py`, test |
| R-9 | 9 new tests; 7 fail on the previous code (the other 2 document already-correct behaviour). | `scripts/test_week05_raw_boundaries.py`, `scripts/test_week05_recovery_confidence.py` |

R-7 (rewritten historical log) is not changed retroactively: historical evidence
stays as committed. R-1 and R-10 are documentation/process items.

## Effect on canonical files (DERIVED; evidence `evidence/week05-diagnostic-review-fixes-20261108/`)

| | B0 before → after | B1 before → after |
| --- | --- | --- |
| `clockAnomalies` | 16 → **6** (only ATT4525/4526, ATT4531/4532, BAT1810/1811) | 7 → **0** |
| `loggingPauseCandidates` | — → 6 (RAD/ATT/BAT at ARM-on 438.609798 s and 774.410485 s) | — → 3 (at 1119.375557 s) |
| `prefixTailClockFlags` | — → VIBE @9586169, TimeUS 1152930318784867975 | — → none |
| Frozen vs PR55 cross-parse | 15742 / 0 / 0 (unchanged) | 30012 / 0 / 0 (unchanged) |
| `openARMStatus` | unchanged (UNRESOLVED) | unchanged (last disarm PRE_RECOVERY) |

Source `120fb15`, Python 3.13.18: 82/82 OK. MATLAB **NOT RUN**. PR55/PR56
evidence directories are historical and were not modified.

Week 5 ACTIVE/PENDING · CP-L1-002 OPEN · fitting BLOCKED · 0 approved
measurements · B0 endpoint BOUNDS_UNVERIFIED · no taint cleared.

## Exact-head handoff — PENDING

* Student B: rerun the 82 tests and both commands on independently hashed
  originals; confirm the before/after table.
* Student A: confirm that treating jumps at ARM-on as logging pauses is
  correct for `LOG_DISARMED=0` and that RAD/ATT/BAT are the right periodic set.
* Owner: decide after the reviews; do not merge earlier.
