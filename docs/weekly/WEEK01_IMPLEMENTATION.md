# Week 01 — Coding and Learning Task Sheet

Status: STUDENT A COMPLETE; EIGHT UNIT TESTS PASS; STUDENT B INDEPENDENT REVIEW COMPLETE (SEE WEEK01_REVIEW.MD); OVERALL GATE OPEN. This remains a task specification; actual execution evidence is recorded in [WEEK01_MASTER.md](WEEK01_MASTER.md). Students choose their learning and implementation aids and must understand their own work. Follow [WEEK01_PLAN.md](WEEK01_PLAN.md) and retain the Student A ~50% / Student B ~50% responsibilities.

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

## Original prerequisites (retained for traceability)

Use [WEEK01_RESEARCH.md](WEEK01_RESEARCH.md) to complete source-checked theory, hand calculations and the own-words checkpoint. Record human research approval in [WEEK01_MASTER.md](WEEK01_MASTER.md) before implementing the affected conversion formulas. Project setup may be prepared independently; no formula is approved by this sheet alone.

## Required files and interfaces

| File / entry point | Inputs | Outputs / side effects | Learning and implementation task |
|---|---|---|---|
| `startupProject.m` / `startupProject` | No arguments; locate the repository from the script's own location | Configure only required project paths for the current session; no scientific outputs | Explain repository-relative paths and repeatable startup. Avoid machine-specific paths and recursive inclusion of legacy code. Repeated startup must work without changing raw data or global saved settings. |
| `tests/unit/test_units.m` / `test_units` | Approved conversion equations and synthetic constants with hand-calculation references | MATLAB unit-test suite, run through `runtests`; actual pass/fail evidence | Learn test discovery, assertions and numerical tolerances. Keep any required conversion expressions/local helpers within this file for Week 1. Do not create an RF library. |

No Simulink blocks are required in Week 1. Existing configuration templates remain in place. Only the two files above are coding tasks in this sheet; no future-week RF/channel, geometry, tracker, Kalman, LQE or video model is authorized.

## Formulas eligible only after research approval

- W-to-mW and mW-to-W conversions with explicit factor 1000 remain theory/hand-calculation only; implementation is N/A for Week 1 per D-011.
- Positive linear power in mW to dBm using the 1 mW reference, and the inverse conversion.
- Positive power ratio to dB and the inverse ratio conversion.

Document input/output units, domain, source/derivation and the linked hand calculation for each expression. EIRP and dBi remain conceptual/hand-calculation work in Week 1; do not implement antenna gain models or a link-budget engine.

## Original sanity-check specification (implementation complete)

1. Verify startup from the repository and from another working directory, and repeat startup. Confirm required paths resolve without pulling legacy code into scope or modifying data.
2. Check known power reference points from the independently completed 1 mW / 100 mW / 1 W hand calculations. Also check the inverse directly: [0,20,30] dBm -> [1,100,1000] mW. Do not compute the expected value using the same expression under test.
3. Check mW/dBm round trips over several positive values; explain the chosen floating-point tolerance.
   W/mW conversion in both directions — N/A for Week 1 implementation per D-011; retained as theory/hand-calculation only.
4. Check that unity power ratio gives zero dB and that a ratio and its reciprocal have opposite dB signs. Independently check power ratios [1,10,100] -> [0,10,20] dB; the reciprocal property alone does not verify the logarithm coefficient. Compare +6 dB / -3 dB cases with hand calculations and appropriate tolerances.
5. Include a positive power below 1 mW to distinguish valid negative dBm from invalid negative linear power. Explain that zero power has no finite dBm value. If local conversion helpers are used, define and test their rejection of nonpositive power/ratio inputs rather than accepting complex or nonfinite results silently.

Use clearly labelled synthetic test values. RFD868x settings 10/30 are confirmed equal to dBm values (10/30 dBm); still not used as `test_units.m` inputs.

## Execution and evidence

The completed run used `startupProject` and `results = runtests('tests/unit/test_units.m'); assertSuccess(results)` from the repository root. MATLAB version, command, actual output and execution history are recorded in MASTER and the linked raw output. PASS is based on that execution evidence.

## Student checkpoint before merge

- [x] Student A implementation contribution is complete; the recorded author explanation is in MASTER. Student B independently reviewed it and approved it on 2026-10-03.
- [x] Explanation and independent-reference test evidence are recorded in MASTER, including the reciprocal-test limitation; Student B reviewed and approved this evidence on 2026-10-03.
- [x] Human reviewer records name, date, explanation evidence, review findings and decision in MASTER before merge.
- [x] Actual sanity-test results are recorded: 8/8 PASS, with historical runs and the initial launch failure preserved in MASTER.
- [x] Student B performs the independent Week 1 review using `WEEK01_REVIEW_TEMPLATE.md`; assistant review is supplementary only.

Student A implementation: **COMPLETE**. Independent code-understanding review: **APPROVED (Student_B, 2026-10-03)**, recorded in MASTER. Tests: **fresh eight-test PASS recorded on 2026-09-30**, see MASTER; historical six-test evidence is retained separately. The students retain final review, commit and push; this task sheet does not pass the Week 1 gate.
