# Week 01 Review

Independent Week 1 review by Student B. Student A Week 1 is complete per student confirmation; this review determines whether the overall Week 1 gate passes.

## Gate result
- [x] PASS
- [ ] FAIL - Week 2 blocked

## Completed deliverables
- [x] PROJECT_DECISIONS.md
- [x] ENVIRONMENT_AUDIT.md
- [x] SOURCE_REGISTRY.csv
- [x] PARAMETER_REGISTRY.csv
- [x] Technical Note 001 — `weekly_notes/WEEK01_Student_A_RF_Fundamentals_Handwritten.pdf` (submitted; separate Markdown transcription not required)
- [x] tests/unit/test_units.m (recorded 8/8 PASS; independently re-run by Student B — see `WEEK01_UNIT_TEST_RESULTS_STUDENT_B.txt`)
- [x] startupProject.m (independently re-run by Student B)
- [x] Repository skeleton (clean clone independently tested by Student B)

## Independent checks by Student B
1. Canonical BIN files verified (SHA-256 vs `docs/data/FLIGHT_LOGS.md`): `00000030.BIN` and `00000143.BIN` hashes match `docs/data/FLIGHT_LOGS.md` and `SOURCE_REGISTRY.csv` exactly. `00000141.BIN` (SRC-019, secondary/non-canonical) could not be re-verified — file not present on Student B's machine as of 2026-09-30.
2. Source registry gaps: SRC-019 (`00000141.BIN`) — file missing locally, hash not independently re-verified; recorded as an open issue in `SOURCE_REGISTRY.csv`. No other gaps found.
3. Parameter provenance gaps: P-010 (ground Yagi gain target, ~6 dBi) and P-019 (ground second antenna gain, ~3 dBi) remain `ASSUMED`/`TO_BE_VERIFIED` — intentionally labeled, not missing. P-007/P-008 (RFD868x TX power settings 10/30) were resolved this cycle: confirmed equal to dBm values via Student B's firsthand RFD Tools configuration experience plus the datasheet's 0-30 dBm output power range (`RFDesign_X-Series_Datasheet_v2.0.pdf`, p.30); not independently extracted from the raw `.BIN` log itself.
4. Architecture mismatches: none found. `PROJECT_CONTEXT.md`, `SYSTEM_ARCHITECTURE.md` and `COMPETITION_VIDEO_BASELINE.md` were checked against the registries and the stated RFD868x/RFD900x separation, LTE exclusion and VLC/FFplay video requirement; all consistent.
5. Unsupported assumptions found: none beyond the already-labeled `ASSUMED` entries (P-010, P-019) above.

## Learning and implementation evidence

- Master log and linked technical note: `WEEK01_MASTER.md` indexes both Technical Note 001 (Student A) and Student B's own handwritten RF-fundamentals note (`weekly_notes/WEEK01_Student_B_RF_Fundamentals_Handwritten.pdf`).
- Research checkpoint: author, own-words explanation, sources, reviewer, date and decision: recorded in `WEEK01_MASTER.md`'s "Student Understanding Check" table. Student A's research row — reviewed and approved by Student B (conceptual correctness) on 2026-10-03. Student B's own research row — reviewed and approved by Student A on 2026-10-07.
- Code checkpoint: author explanation, I/O, units, test results, reviewer, date and decision before merge: recorded in the same table — Student A's implementation row reviewed and approved by Student B on 2026-10-03.
- Test command, MATLAB version and actual output reference: `startupProject; results = runtests('tests/unit/test_units.m'); assertSuccess(results)`. MATLAB R2024b Update 10 (Student B) and R2026a Update 5 (Student A / Codex); both report 8 Passed, 0 Failed, 0 Incomplete. See `WEEK01_UNIT_TEST_RESULTS_STUDENT_B.txt` and `WEEK01_UNIT_TEST_RESULTS.txt`.
- All twelve `WEEK01_PLAN.md` exit criteria checked with evidence:

| # | Exit criterion | Status | Evidence |
|---|---|---|---|
| 1 | Repository clones cleanly, agreed folder structure | PASS | Independently tested by Student B |
| 2 | MATLAB `ver` output and toolbox audit committed | PASS | `ENVIRONMENT_AUDIT.md`; `MATLAB_ENVIRONMENT_AUDIT_RAW.txt` (Student A) and `MATLAB_ENVIRONMENT_AUDIT_RAW_STUDENT_B.txt` (Student B) |
| 3 | `00000030.BIN`/`00000143.BIN` identified as canonical clean-vs-competition RFD868x pair | PASS | `SOURCE_REGISTRY.csv` SRC-001/SRC-002; `docs/data/FLIGHT_LOGS.md` |
| 4 | Measured RFD868x data and proposed RFD900x design not mixed | PASS | `PROJECT_CONTEXT.md`, `SYSTEM_ARCHITECTURE.md` explicit separation |
| 5 | Every critical numeric parameter has a provenance label | PASS | `PARAMETER_REGISTRY.csv` — all rows labeled; P-010/P-019 correctly labeled `ASSUMED`/`TO_BE_VERIFIED` rather than omitted |
| 6 | RFD868x settings 10/30 not described as dBm without verification | PASS | P-007/P-008 confirmed via Student B's firsthand configuration experience + datasheet 0-30 dBm range |
| 7 | Competition video baseline and VLC/FFplay compatibility documented | PASS | `COMPETITION_VIDEO_BASELINE.md` |
| 8 | LTE absent from final architecture | PASS | `SYSTEM_ARCHITECTURE.md`, "Explicit exclusions" |
| 9 | dB/dBm/dBi technical note self-contained and explainable by its student authors | PASS | Student A's note reviewed and approved by Student B (2026-10-03); Student B's note reviewed and approved by Student A (2026-10-07) |
| 10 | Basic unit sanity tests pass | PASS | 8/8 PASS, independently re-run by Student B |
| 11 | Student B has independently reviewed the source/parameter registries | PASS | `SOURCE_REGISTRY.csv`/`PARAMETER_REGISTRY.csv` record Student B's independent cross-checks (2026-09-30); one open gap (SRC-019) recorded, not hidden |
| 12 | `WEEK01_REVIEW.md` contains unresolved questions instead of guessing | PASS | See Open questions below |

- Applicable university/journal AI disclosure requirements and how addressed (or applicability not yet determined): not yet determined — carried into Week 2 as an open question.

## Student A resolution notes

Student A independently reviewed `weekly_notes/WEEK01_Student_B_RF_Fundamentals_Handwritten.pdf` on 2026-10-07 and confirmed that the explanations and calculations were sufficient. This closes exit criterion 9.

## Open questions carried into Week 2

- SRC-019 (`00000141.BIN`) remains secondary/non-canonical and was not independently re-verified on Student B's machine. Do not use it in analysis until this gap is resolved.
- Applicable university/journal AI-use disclosure requirements remain to be confirmed before publication/submission.

## Decision

**PASS - Week 1 closed on 2026-10-07. Week 2 may begin.**

All twelve exit criteria in `WEEK01_PLAN.md` pass. Student A independently reviewed Student B's RF-fundamentals explanations and calculations on 2026-10-07. SRC-019 remains an explicitly recorded secondary/non-canonical data gap and must not be used until resolved; it does not block the canonical Week 1 baseline or Week 2 geometry work.
