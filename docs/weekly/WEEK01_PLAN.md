# Week 01 — Project Foundation, Source Discipline and Environment Audit

## Goal

Create a trustworthy engineering workspace before mathematical implementation starts.

No RF-channel model, tracker, Kalman filter, LQE or adaptive-video implementation is approved in Week 1.

## Student A — Technical Lead (~50%)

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

The task areas above remain unchanged; the documented responsibility split is 50% / 50%. [Student A's AI workflow](../workflows/STUDENT_A_AI_WORKFLOW.md) applies only to Student A; Student B chooses their own tools. Both follow shared project rules and week gates. Assistant review does not replace Student B's independent review.

## Week 1 deliverables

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
9. dB/dBm/dBi technical note is understandable without AI.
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
| `CLAUDE_PROJECT_INSTRUCTIONS.md` | `CLAUDE.md` + `PROJECT_RULES.md` | Claude Code reads `CLAUDE.md` automatically |
| `CLAUDE_PROJECT_CONTEXT.md` | `docs/architecture/PROJECT_CONTEXT.md` | Same content role |
| `CLAUDE_FIRST_PROMPT.md` | not stored | One-time prompt; first interaction already completed |

Provenance classes: the PDF lists seven classes; `CLAUDE.md` adds `UNKNOWN` and `TO_BE_VERIFIED`. In the registries, the `provenance` column holds the class and the `status` column holds the verification state.