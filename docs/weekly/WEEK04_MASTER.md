# Week 04 — Engineering log

Status: ACTIVE / RESEARCH, opened 2026-11-03.

## Transition decision
Egemen explicitly confirmed Week 3 PASS and instructed continuation in the chat. [Week 3 review](WEEK03_REVIEW.md) records user-directed closure with carried technical gaps; this is not a claim those gaps were experimentally resolved. Week 2 remains CLOSED / PASS.

## Completed first increment
- Checked official ITU-R P.525-5 Annex 2.3, equations (5)-(6), and registered SRC-025.
- Audited existing SOURCE_REGISTRY and PARAMETER_REGISTRY for telemetry/video inputs.
- Drafted component-budget equations, input/reference-plane and uncertainty contract, validation cases and missing-value behaviour in WEEK04_RESEARCH.
- Identified rated-band limitation of the candidate Yagi and direction-specific video TX-power issue. Numerical full-system budgets remain unavailable until justified inputs are assembled.
- No numerical model fitted, raw RSSI decoded, MATLAB RF function implemented or MATLAB test run.

## Work sequence
1. Student A: explain free-space/component equations, reference planes, scenario definitions.
2. Student B: independently check inputs, source applicability and reference cases.
3. Record human research review, then implement the small approved MATLAB functions and run independent tests.

Source verification: assistant source audit; not a student understanding signoff.
Human model reviewer/date/evidence/decision: pending.
Author explanations/cross-review: pending.
Week 4 exit gate: OPEN.

## Validation of this increment
Documentation relative links and source-ID uniqueness checked before commit. Prior read-only Week 3 inventory evidence retained unchanged. No fabricated simulation or test result.

## 2026-11-06 — Owner-authorized AI-first acceleration (new state)
Status: ACTIVE / AI-FIRST L0 PROTOTYPE; WEEK 4 GATE OPEN.
Owner confirmed two students and tooling: Student A GPT Plus + Claude Pro;
Student B Claude Pro. See [workflow](../workflows/TWO_STUDENT_AI_WORKFLOW.md).
Historical record above remains preserved; former no-implementation statement
describes its 2026-11-03 checkpoint and is superseded for synthetic L0 prototype.

A separate feature branch adds pure MATLAB FSPL, mandatory component budget,
WGS84->RF wrapper, synthetic example and unit/integration test source.
Model assumptions are NOT equipment measurements or a calibrated fit.
Week 3 DataFlash QA carry-forward remains unresolved for calibration.

MATLAB version, execution, actual pass/fail, student human cross-review and
Week 4 gate decision: PENDING. The existence of test source is not test PASS.
No merge or field validation is claimed.

