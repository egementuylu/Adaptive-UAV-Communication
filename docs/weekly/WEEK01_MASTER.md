# Week 01 — Engineering Log

Status: STUDENT A WEEK 1 COMPLETE; OVERALL WEEK 1 PROJECT GATE OPEN. This finalized Student A record preserves existing evidence and historical execution reports. Student B independently reviewed and approved Student A's research and implementation on 2026-10-03; independent review is recorded in [WEEK01_REVIEW.md](WEEK01_REVIEW.md). No reviewer, approval date or source verification is invented.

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

## Week Objective

Complete the foundation, source discipline, environment audit and unit-learning work in [WEEK01_PLAN.md](WEEK01_PLAN.md). Preserve the shared Student A ~50% / Student B ~50% responsibilities. Research and implementation aids are each student's choice; no specific AI tool is required.

## What We Learned

Student A submitted [handwritten Technical Note 001](weekly_notes/WEEK01_Student_A_RF_Fundamentals_Handwritten.pdf) as the Technical Note 001 evidence; a separate Markdown transcription is not required. Student A learning work is complete. Student B independently reviewed the note and approved it on 2026-10-03 (see Student Understanding Check below). Student B also completed independent RF fundamentals research, submitted as [handwritten notes](weekly_notes/WEEK01_Student_B_RF_Fundamentals_Handwritten.pdf); Student A review of this note is pending. [WEEK01_RESEARCH.md](WEEK01_RESEARCH.md) preserves the original learning specification.

| Date / author | Concept explained in own words | Evidence / reviewer feedback | Status |
|---|---|---|---|
| 2026-09-29 / Student A | RF fundamentals and synthetic EIRP hand calculation; see Student Understanding Check below | [Handwritten notes](weekly_notes/WEEK01_Student_A_RF_Fundamentals_Handwritten.pdf); reviewed and approved by Student B (2026-10-03) | REVIEWED |
| 2026-10-03 / Student B | RF fundamentals (dB, dBm, dBm arithmetic, antenna gain/directivity/efficiency, EIRP) and synthetic EIRP hand calculation; see Student Understanding Check below | [Handwritten notes](weekly_notes/WEEK01_Student_B_RF_Fundamentals_Handwritten.pdf); Student A review pending | NOT REVIEWED |

## Theory and Equations

Student A theory evidence is retained in the handwritten Technical Note 001 and the dated understanding entry below. The research sheet retains equation/unit/domain requirements. Student B independently reviewed Student A's RF unit equations and EIRP hand calculation for conceptual correctness and approved them on 2026-10-03. Student B's own RF unit-equation research is retained in [handwritten notes](weekly_notes/WEEK01_Student_B_RF_Fundamentals_Handwritten.pdf); Student A review of this note is pending. This log does not approve a new model.

| Equation / purpose | Variables and units | Assumptions / domain | Source / derivation | Human review |
|---|---|---|---|---|
| RF unit equations and conceptual EIRP (Student A) | See handwritten Technical Note 001 and research specification | Synthetic learning values; implementation limited by D-011 | Existing note; exact source/registry checks pending Student B | Reviewed and approved by Student B (conceptual correctness, 2026-10-03) |
| RF unit equations and conceptual EIRP (Student B) | See handwritten notes and research specification | Synthetic learning values; implementation limited by D-011 | Existing note; exact source/registry checks pending Student A | Independent review pending (Student A) |

## Hand Calculations

Student A hand-calculation work is complete and retained in the handwritten note. The historical test table below records independent reference values. Student B independently reviewed and approved Student A's EIRP hand calculation on 2026-10-03. Student B's own hand-calculation exercises (dB ratio conversion, dB loss application, directivity/efficiency-to-gain conversion, EIRP) are retained in [handwritten notes](weekly_notes/WEEK01_Student_B_RF_Fundamentals_Handwritten.pdf); Student A review of these is pending.

| Exercise | Inputs / units / provenance | Student calculation / result | Independent check |
|---|---|---|---|
| Synthetic EIRP hand calculation (Student A) | 20 dBm transmitter, 2 dB feed loss, 6 dBi antenna gain; ASSUMED learning inputs | 24 dBm EIRP; existing note and D-011 | Reviewed and approved by Student B (2026-10-03) |
| dB-to-power-ratio conversion, exact vs. approximate (Student B) | +6 dB and -3 dB; ASSUMED learning inputs | +6 dB: ratio = 10^(6/10) ≈ 3.98 (≈4x power); -3 dB: ratio = 10^(-3/10) ≈ 0.501 (≈0.5x power) | Independent review pending (Student A) |
| 3 dB loss applied to synthetic 100 mW input, linear vs. logarithmic (Student B) | 100 mW input, 3 dB loss; ASSUMED learning input | Linear: 100 mW x 0.501 = 50.1 mW. Logarithmic: 100 mW = 20 dBm; 20 dBm - 3 dB = 17 dBm = 50.12 mW | Independent review pending (Student A) |
| Directivity/efficiency-to-gain conversion (Student B) | Linear directivity 10, efficiency 80%; ASSUMED learning inputs | Linear gain G = 10 x 0.8 = 8; G_dBi = 10 log10(8) ~ 9.03 dBi | Independent review pending (Student A) |
| Synthetic EIRP hand calculation (Student B) | 20 dBm transmitter, 2 dB feed loss, 6 dBi antenna gain; ASSUMED learning inputs | 24 dBm EIRP | Independent review pending (Student A) |

## Sources and Provenance

Use [SOURCE_REGISTRY.csv](../../SOURCE_REGISTRY.csv) and [PARAMETER_REGISTRY.csv](../../PARAMETER_REGISTRY.csv). For each claim, record source ID, exact page/section, document revision/access date, claim supported and verification status. Register missing sources before relying on them. Separate original evidence from interpretations and derived values.

Shared records describe engineering activities accurately, without claiming AI-free work. Follow applicable university/journal AI-use disclosure rules; applicability and required disclosures still need student confirmation.

## Assumptions

- RFD868x settings 10/30 are confirmed equal to dBm values (10 dBm / 30 dBm) by Student B, based on firsthand radio configuration experience and the datasheet's 0-30 dBm output power range (RFDesign_X-Series_Datasheet_v2.0.pdf, p.30).
- Historical RFD868x measurements and proposed RFD900x simulations remain separate.
- Exercise values are learning inputs (`ASSUMED`), not measured hardware parameters.
- Source/parameter provenance gaps and limitations remain for Student B independent validation; do not infer missing hardware values.

## MATLAB/Simulink Work

Follow [WEEK01_IMPLEMENTATION.md](WEEK01_IMPLEMENTATION.md). `startupProject.m` and `tests/unit/test_units.m` are present. The completed suite includes independent ratio-to-dB and dBm-to-mW reference tests alongside the existing checks; no shared RF library is introduced. No Simulink model or future-week RF, tracker, LQE or video implementation is authorized. Existing configuration templates retain their current role.

## Tests and Validation

The existing [environment audit](ENVIRONMENT_AUDIT.md) records PASS. The dated Student A entries below are preserved historical reports, not a fresh run of the updated suite. Fresh local MATLAB rerun on 2026-09-30: **8 Passed, 0 Failed, 0 Incomplete**; `assertSuccess(results)` completed without error. See [raw MATLAB output](WEEK01_UNIT_TEST_RESULTS.txt). Reviewer: Student B, approved 2026-10-03.

| Date / author | Command / environment | Expected result and hand reference | Actual output / evidence | Outcome |
|---|---|---|---|---|
| 2026-09-29 / [Student_A] | `startupProject` ×3; `sum(strcmp(strsplit(path,pathsep), fullfile(pwd,'config')))`; MATLAB R2026a Update 5 (26.1.0.3346908) | 9/9 folders each run; `config` on path exactly once (repeatable startup) | `Added 9 of 9 project folders` ×3; `ans = 1` | PASS |
| 2026-09-29 / [Student_A] | `p = strsplit(path,pathsep); any(startsWith(p, fullfile(pwd,'legacy')))` | `0`: repository `legacy/` not on path | `ans = logical 0` | PASS |
| 2026-09-29 / [Student_A] | `cd(tempdir); run('<repo>\startupProject.m')` | Same root resolved from another working directory; 9/9 folders | `Project root: E:\Adaptive-UAV-Communication`; `Added 9 of 9` | PASS |
| 2026-09-29 / [Student_A] | `results = runtests('tests/unit/test_units.m'); assertSuccess(results)`; MATLAB R2026a Update 5 | 6 tests; independent hand references: 1/100/1000 mW = 0/20/30 dBm; +3/+6/−3 dB ≈ 1.995/3.981/0.501; 0.5 mW ≈ −3.010 dBm; unity/reciprocal ratio; mW↔dBm round trip; rejection of 0 and negative inputs | `6 Passed, 0 Failed, 0 Incomplete`; `assertSuccess` raised no error | PASS |
| 2026-09-29 / [Student_A] | `contains(path,'legacy')` (first attempt) | Check was too broad | `1`: all 12 matches are MATLAB toolbox paths (`E:\mat_lab\toolbox\...`), none in the repo | Superseded by the `startsWith` check above |
| 2026-09-30 12:45:13 Europe/Istanbul / Codex local execution (not Student B review) | MATLAB 26.1.0.3346908 (R2026a) Update 5; `startupProject; results = runtests('tests/unit/test_units.m'); assertSuccess(results)` | Eight tests, including independent ratio [1,10,100] -> [0,10,20] dB and [0,20,30] dBm -> [1,100,1000] mW | `Added 9 of 9`; `8 Passed, 0 Failed, 0 Incomplete`; eight-test count assertion and `assertSuccess` succeeded; [raw output](WEEK01_UNIT_TEST_RESULTS.txt) | PASS (unit suite only) |

Execution note: the first restricted-environment MATLAB launch failed before test discovery with `System Error: File system inconsistency` (exit 1). The subsequent authorized local MATLAB run completed with exit 0 and the eight-test result above; the startup failure is not counted as a test run.

## Engineering Decisions

[PROJECT_DECISIONS.md](../../PROJECT_DECISIONS.md) and [SYSTEM_ARCHITECTURE.md](../architecture/SYSTEM_ARCHITECTURE.md) remain authoritative. The GCS Interface / Tracker Gateway boundary and Orange Cube snapshot records are unchanged. Record any future proposal, rationale and human approval through existing change control.

## Results

Student A evidence is consolidated in this canonical log. The reported 2026-09-29 six-test PASS is historical; the updated eight-test suite passed a fresh local MATLAB run on 2026-09-30. The handwritten PDF is present at its canonical path. Student A Week 1 is complete per student confirmation and the linked evidence. Student B independently reviewed and approved Student A's RF theory, hand-calculation notes and MATLAB code/test explanation on 2026-10-03; source/registry validation and the overall gate decision remain pending. The overall Week 1 project gate remains OPEN.

## Open Questions

- Technical Note 001 is submitted as the [handwritten PDF](weekly_notes/WEEK01_Student_A_RF_Fundamentals_Handwritten.pdf); Student B reviewed the explanations and hand calculations for conceptual correctness and approved them on 2026-10-03. Student B must still independently validate the underlying sources; no separate Markdown note is required.
- Resolve or explicitly retain unknown RFD868x setting-to-power mapping; do not guess.
- Student B must independently review the two completed MATLAB files, recorded author explanation and eight-test validation evidence.
- Student B must verify source/parameter registries, local raw-log placement/hashes and clone reproducibility. The environment audit still lists Student B identity/clone checks as pending.
- Record remaining source/provenance gaps and applicable disclosure requirements.
- Complete Student B's independent `WEEK01_REVIEW.md` against every plan exit criterion.

## Student Understanding Check

Each author must explain their own technical contribution, including units, sources, assumptions, calculations and limitations. Record actual explanations and reviewer feedback; a checkbox or assistant response alone is insufficient.

| Checkpoint | Author / explanation evidence | Human reviewer / date | Decision / corrections |
|---|---|---|---|
| Research: own words before model freeze and formula implementation | [Student_A], [29.09.2026]. Topics researched: decibel (dB), decibel-milliwatt (dBm), antenna gain (dBi), transmitter power, directivity, efficiency, gain (G = η·D), EIRP. Evidence: handwritten notes [WEEK01_Student_A_RF_Fundamentals_Handwritten.pdf](weekly_notes/WEEK01_Student_A_RF_Fundamentals_Handwritten.pdf); hand calculation 20 dBm − 2 dB + 6 dBi = 24 dBm EIRP (synthetic, see D-011). | [Student_B], [03.10.2026] | Approved. Conceptual correctness confirmed (dB/dBm/dBi arithmetic, EIRP calculation 20 dBm - 2 dB + 6 dBi = 24 dBm). |
| Implementation: explain code and tests before merge | [Student_A], 2026-09-30. Student-confirmed summaries (wording adapted from AI-assisted explanation; student reviewed and accepted): (1) **Path setup:** `genpath` would add the two same-named `init_parameters.m` files in `legacy/`, making it undefined which one runs; the explicit, non-recursive folder list prevents this. (2) **Tolerances:** tolerance is chosen from the precision of the reference, not machine precision; exact references get a very small tolerance (`1e-12`), rounded references get a tolerance matching the rounding (`1e-3`). (3) **Reciprocal test:** a circular test can never catch a wrong formula; the reciprocal test can, because it checks a property every correct dB formula must satisfy (`log10(1/r) = −log10(r)`). (4) **Input domain:** negative power is non-physical and MATLAB's `log10` silently returns a complex number instead of an error, so the helpers reject non-positive input explicitly; negative dBm is valid and means power below 1 mW. | [Student_B], [03.10.2026] | Approved. Code and test explanation reviewed (path setup, tolerance choice, reciprocal test, input domain rejection) — no corrections needed. |
| Research: own words before model freeze and formula implementation (Student B) | [Student_B], [03.10.2026]. Topics researched: decibel (dB), decibel-milliwatt (dBm), dBm arithmetic rules, antenna gain (dBi), directivity, efficiency, gain (G = η·D), EIRP. Evidence: handwritten notes [WEEK01_Student_B_RF_Fundamentals_Handwritten.pdf](weekly_notes/WEEK01_Student_B_RF_Fundamentals_Handwritten.pdf); hand calculations: +6 dB / -3 dB ratio conversion, 3 dB loss on 100 mW (linear and logarithmic), directivity/efficiency-to-gain conversion (G_dBi ≈ 9.03 dBi), and EIRP 20 dBm - 2 dB + 6 dBi = 24 dBm (synthetic, see D-011). | Pending (Student A) | Pending |

Review clarification (2026-09-30 / Codex): the reciprocal property alone cannot detect a wrong logarithm coefficient, such as `20*log10(r)` for a power ratio. The new independent ratio references check this scale explicitly. This clarification does not constitute Student B approval.

## Week Gate Status

**OPEN — Week 2 blocked pending the existing Week 1 exit gate.**

Student B completes `WEEK01_REVIEW.md` from [WEEK01_REVIEW_TEMPLATE.md](WEEK01_REVIEW_TEMPLATE.md) when evidence is available. Evaluate all twelve exit criteria in the plan; record unresolved questions rather than inventing answers. Environment PASS, document creation and assistant review do not pass Week 1.
