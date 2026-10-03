# Week 01 — Project Foundation, Source Discipline and Environment Audit

## Completion status — 2026-09-30

**Student A Week 1: COMPLETE. Overall Week 1 project gate: OPEN.** Student A completion is recorded per the student's confirmation and the existing evidence; it does not constitute Student B approval.

- Technical Note 001: completed as the [student-authored handwritten PDF](weekly_notes/WEEK01_Student_A_RF_Fundamentals_Handwritten.pdf). No separate Markdown transcription is required.
- Setup and unit implementation: [startupProject.m](../../startupProject.m) and [tests/unit/test_units.m](../../tests/unit/test_units.m) are complete. The [recorded MATLAB run](WEEK01_UNIT_TEST_RESULTS.txt), 2026-09-30 12:45:13 Europe/Istanbul, reports **8 Passed, 0 Failed, 0 Incomplete** in R2026a Update 5. This documentation edit did not rerun MATLAB.
- [D-011](../../PROJECT_DECISIONS.md): scope decision recorded; EIRP/dBi remain conceptual and hand-calculation only. W/mW conversion remains theory/hand-calculation only; no additional Week 1 code is required.
- [Environment audit](ENVIRONMENT_AUDIT.md) and [raw audit](MATLAB_ENVIRONMENT_AUDIT_RAW.txt): existing environment PASS. The historical audit is R2024b; the later unit-test run is R2026a. The audit's remaining Student A task list is historical and superseded by this completion record.

Student B Week 1 completion — independent review recorded in [WEEK01_REVIEW.md](WEEK01_REVIEW.md):

- Test execution: independently re-ran `startupProject` and `tests/unit/test_units.m` (8/8 PASS) on a separate machine; see [WEEK01_UNIT_TEST_RESULTS_STUDENT_B.txt](WEEK01_UNIT_TEST_RESULTS_STUDENT_B.txt).
- Registries: independently cross-checked `SOURCE_REGISTRY.csv` and `PARAMETER_REGISTRY.csv`; resolved the RFD868x TX-power-setting-to-dBm mapping (P-007/P-008) using firsthand configuration evidence and the datasheet; one open gap remains (SRC-019).
- Research: completed own RF fundamentals research (dB, dBm, dBi, EIRP), recorded as [handwritten notes](weekly_notes/WEEK01_Student_B_RF_Fundamentals_Handwritten.pdf); reviewed and approved Student A's Technical Note 001 and MATLAB code/test explanation (2026-10-03), recorded in MASTER's Student Understanding Check table.
- Environment/clone: repository clone and environment independently verified.
- Review: completed [WEEK01_REVIEW.md](WEEK01_REVIEW.md) against all twelve plan exit criteria; unresolved items (SRC-019, Student A's pending review of Student B's own note) are recorded there rather than guessed.

## Goal

Create a trustworthy engineering workspace before mathematical implementation starts.

No RF-channel model, tracker, Kalman filter, LQE or adaptive-video implementation is approved in Week 1.

## Student A — Technical Lead (~50%) — completed scope specification

- Validate the project architecture against source documents.
- Install / audit MATLAB and required toolboxes.
- Create the parameter-provenance workflow.
- Learn and hand-derive:
  - power vs dB
  - dBm
  - dBi
  - gain/loss arithmetic
- Review all frozen project decisions.
- Approve the repository structure and naming conventions.

## Student B — Validation & Data (~50%)

- Build the source inventory.
- Register all measured datasets.
- Register datasheets and competition documents.
- Place canonical raw logs in the documented local locations.
- Extract the legacy TÜBİTAK ZIP into `legacy/tubitak_video_optimization/`.
- Verify that raw data is not modified.

## Personal tool choices

The task areas above remain unchanged; the documented responsibility split is 50% / 50%. Each student chooses their research, learning and implementation tools; no specific AI tool is required. All committed technical work must be understood, reviewable, reproducible, source-traceable and defensible by its author. [Student A's optional personal workflow](../workflows/STUDENT_A_AI_WORKFLOW.md) does not bind Student B. Both follow shared rules and week gates; assistant review does not replace Student B's independent review. Applicable university/journal AI disclosure rules must be followed.

## Weekly working records

- [WEEK01_RESEARCH.md](WEEK01_RESEARCH.md): learning questions, sources, hand calculations and own-words explanation before model freeze.
- [WEEK01_IMPLEMENTATION.md](WEEK01_IMPLEMENTATION.md): startup and unit-sanity coding tasks after research approval, with code explanation before merge.
- [WEEK01_MASTER.md](WEEK01_MASTER.md): engineering log and evidence index; keep pending work explicitly pending.
- [WEEK01_REVIEW_TEMPLATE.md](WEEK01_REVIEW_TEMPLATE.md): retain as a template; Student B creates `WEEK01_REVIEW.md` during the independent review.

These records organize the existing deliverables and do not expand Week 1 scope or change its exit criteria.

## Week 1 deliverables

The list below preserves the original project deliverable specification; it is not a claim that Student B validation or the overall gate is complete. See the completion status above.

1. Repository initialized.
2. MATLAB environment audit documented.
3. `SOURCE_REGISTRY.csv` completed for currently available sources.
4. `PARAMETER_REGISTRY.csv` started.
5. Canonical dataset metadata completed.
6. Technical Note 001: dB / dBm / dBi written by the students.
7. Raw-data placement verified.
8. Legacy TÜBİTAK project placed in the correct directory.
9. Minimal setup code only: `startupProject.m`, config templates and `tests/unit/test_units.m` unit sanity tests.
10. `docs/weekly/WEEK01_REVIEW.md` completed by Student B (independent review).
11. No future-week model implementation.

## Exit gate

Acceptance gate from the Week 1 handoff PDF (SRC-020, section 11). Week 1 passes only if:

1. Repository clones cleanly and contains the agreed folder structure.
2. MATLAB `ver` output and toolbox audit are committed.
3. `00000030.BIN` and `00000143.BIN` are identified as the canonical clean-vs-competition RFD868x pair.
4. Measured RFD868x data and proposed RFD900x design are not mixed.
5. Every critical numeric parameter has a provenance label.
6. RFD868x settings 10/30 are not described as dBm without verification.
7. Competition video baseline and VLC/FFplay compatibility requirement are documented.
8. LTE is absent from the final architecture.
9. dB/dBm/dBi technical note is self-contained and explainable by its student authors.
10. Basic unit sanity tests pass.
11. Student B has independently reviewed the source/parameter registries.
12. `WEEK01_REVIEW.md` contains unresolved questions, if any, instead of guessing answers.

## Repository deviations from the Week 1 handoff PDF

The handoff PDF is kept unmodified as a source (SRC-020). Where the repository differs, the repository layout below is authoritative:

| Handoff PDF | Repository | Reason |
|---|---|---|
| `data/measured/clean_rf/` | `data/raw/flight_logs/clean_rf/` | Raw/processed separation; raw files immutable |
| `data/measured/competition/` | `data/raw/flight_logs/competition/` | Same |
| (not specified) | `data/raw/flight_logs/secondary/` | Holds `00000141.BIN` (SRC-019, P2) |
| `tests/test_units.m` | `tests/unit/test_units.m` | Unit / integration test separation |
| `CLAUDE_PROJECT_INSTRUCTIONS.md` | `PROJECT_RULES.md`; optional `CLAUDE.md` | Shared governance is tool-neutral; assistant guidance is optional |
| `CLAUDE_PROJECT_CONTEXT.md` | `docs/architecture/PROJECT_CONTEXT.md` | Same content role |
| `CLAUDE_FIRST_PROMPT.md` | not stored | One-time prompt; first interaction already completed |

Provenance classes: the PDF lists seven classes; the shared `PROJECT_RULES.md` also records `UNKNOWN` and `TO_BE_VERIFIED`. In the registries, the `provenance` column holds the class and the `status` column holds the verification state.