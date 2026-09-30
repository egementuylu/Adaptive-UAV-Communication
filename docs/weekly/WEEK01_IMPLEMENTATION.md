# Week 01 — Coding and Learning Task Sheet

Status: IMPLEMENTED; EIGHT UNIT TESTS PASS; HUMAN REVIEW PENDING. This remains a task specification; actual execution evidence is recorded in [WEEK01_MASTER.md](WEEK01_MASTER.md). Students choose their learning and implementation aids and must understand their own work. Follow [WEEK01_PLAN.md](WEEK01_PLAN.md) and retain the Student A ~50% / Student B ~50% responsibilities.

## Prerequisites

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

## Basic sanity checks to implement

1. Verify startup from the repository and from another working directory, and repeat startup. Confirm required paths resolve without pulling legacy code into scope or modifying data.
2. Check known power reference points from the independently completed 1 mW / 100 mW / 1 W hand calculations. Also check the inverse directly: [0,20,30] dBm -> [1,100,1000] mW. Do not compute the expected value using the same expression under test.
3. Check mW/dBm round trips over several positive values; explain the chosen floating-point tolerance.
   W/mW conversion in both directions — N/A for Week 1 implementation per D-011; retained as theory/hand-calculation only.
4. Check that unity power ratio gives zero dB and that a ratio and its reciprocal have opposite dB signs. Independently check power ratios [1,10,100] -> [0,10,20] dB; the reciprocal property alone does not verify the logarithm coefficient. Compare +6 dB / -3 dB cases with hand calculations and appropriate tolerances.
5. Include a positive power below 1 mW to distinguish valid negative dBm from invalid negative linear power. Explain that zero power has no finite dBm value. If local conversion helpers are used, define and test their rejection of nonpositive power/ratio inputs rather than accepting complex or nonfinite results silently.

Use clearly labelled synthetic test values. RFD868x settings 10/30 must not be treated as dBm test inputs or hardware powers until the mapping is verified.

## Execution and evidence

After the files exist, run `startupProject` and `results = runtests('tests/unit/test_units.m'); assertSuccess(results)` from the repository root. Record MATLAB version, command, actual output, failures/fixes and links to hand calculations in MASTER. Do not mark a test PASS because it was specified here.

## Student checkpoint before merge

- [ ] Author explains each important code path, I/O, units, domains, assumptions and source-to-formula mapping in their own words.
- [ ] Author explains the difference between an independent expected result and a circular test, plus tolerances and failures.
- [ ] Human reviewer records name, date, explanation evidence, review findings and decision in MASTER before merge.
- [ ] Actual sanity-test results are recorded; unresolved failures remain visible.
- [ ] Student B performs the independent Week 1 review using `WEEK01_REVIEW_TEMPLATE.md`; assistant review is supplementary only.

Code-understanding review: **NOT APPROVED**. Tests: **fresh eight-test PASS recorded on 2026-09-30**, see MASTER; historical six-test evidence is retained separately. The students retain final review, commit and push; this task sheet does not pass the Week 1 gate.
