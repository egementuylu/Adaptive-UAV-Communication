# Week 01 ÔÇö Learning and Research Task Sheet

Status: STUDENT A COMPLETE; STUDENT B INDEPENDENT REVIEW COMPLETE (SEE WEEK01_REVIEW.MD); OVERALL GATE OPEN. The questions and exercises below are retained as the original learning specification, not outstanding Student A tasks. Use any chosen research/learning tools. Preserve the responsibilities in [WEEK01_PLAN.md](WEEK01_PLAN.md).

## Completion status ÔÇö 2026-09-30

**Student A Week 1: COMPLETE. Overall Week 1 project gate: OPEN.** Student A completion is recorded per the student's confirmation and the existing evidence; it does not constitute Student B approval.

- Technical Note 001: completed as the [student-authored handwritten PDF](weekly_notes/WEEK01_Student_A_RF_Fundamentals_Handwritten.pdf). No separate Markdown transcription is required.
- Setup and unit implementation: [startupProject.m](../../startupProject.m) and [tests/unit/test_units.m](../../tests/unit/test_units.m) are complete. The [recorded MATLAB run](WEEK01_UNIT_TEST_RESULTS.txt), 2026-09-30 12:45:13 Europe/Istanbul, reports **8 Passed, 0 Failed, 0 Incomplete** in R2026a Update 5. This documentation edit did not rerun MATLAB.
- [D-011](../../PROJECT_DECISIONS.md): scope decision recorded; EIRP/dBi remain conceptual and hand-calculation only. W/mW conversion remains theory/hand-calculation only; no additional Week 1 code is required.
- [Environment audit](ENVIRONMENT_AUDIT.md) and [raw audit](MATLAB_ENVIRONMENT_AUDIT_RAW.txt): existing environment PASS. The historical audit is R2024b; the later unit-test run is R2026a. The audit's remaining Student A task list is historical and superseded by this completion record.

Student B Week 1 completion ÔÇö independent review recorded in [WEEK01_REVIEW.md](WEEK01_REVIEW.md):

- Test execution: independently re-ran `startupProject` and `tests/unit/test_units.m` (8/8 PASS) on a separate machine; see [WEEK01_UNIT_TEST_RESULTS_STUDENT_B.txt](WEEK01_UNIT_TEST_RESULTS_STUDENT_B.txt).
- Registries: independently cross-checked `SOURCE_REGISTRY.csv` and `PARAMETER_REGISTRY.csv`; resolved the RFD868x TX-power-setting-to-dBm mapping (P-007/P-008) using firsthand configuration evidence and the datasheet; one open gap remains (SRC-019).
- Research: completed own RF fundamentals research (dB, dBm, dBi, EIRP), recorded as [handwritten notes](weekly_notes/WEEK01_Student_B_RF_Fundamentals_Handwritten.pdf); reviewed and approved Student A's Technical Note 001 and MATLAB code/test explanation (2026-10-03), recorded in MASTER's Student Understanding Check table.
- Environment/clone: repository clone and environment independently verified.
- Review: completed [WEEK01_REVIEW.md](WEEK01_REVIEW.md) against all twelve plan exit criteria; unresolved items (SRC-019, Student A's pending review of Student B's own note) are recorded there rather than guessed.

## Questions to investigate

1. What distinguishes a dimensionless power ratio in dB, absolute power in dBm and antenna gain in dBi? What reference does each use?
2. How do linear power multiplication and division become addition and subtraction in dB? How are gain and loss signs handled?
3. Why does power use `10 log10`? Under what impedance and amplitude assumptions is `20 log10` valid? Give a case where blindly using it would be wrong.
4. Why does antenna gain describe directional radiation relative to a reference rather than creating transmitter power? Distinguish gain, directivity and efficiency at a conceptual level.
5. What is EIRP? Identify the transmitter power reference plane, feed loss and antenna gain; explain why EIRP is not the transmitter's conducted power.
6. What evidence would establish the physical meaning of the RFD868x device settings 10 and 30? Which device variant, firmware and configuration details must match?

## Equations to derive and source-check

The following are study targets, not approved project model parameters. For each, supply the derivation or original reference, define every variable and unit, state valid domains and explain assumptions in your own words.

| Study target | Required unit/assumption checks |
|---|---|
| `G_dB = 10 log10(P2/P1)`; `P2/P1 = 10^(G_dB/10)` | Positive powers, same linear units, dimensionless logarithm argument |
| `P_dBm = 10 log10(P/(1 mW))`; `P = (1 mW) * 10^(P_dBm/10)` | Explicit 1 mW reference; distinguish a physical quantity from its numeric value in mW |
| `P_mW = 1000 * P_W`; `P_W = P_mW/1000` | Here subscripts denote numeric values in the indicated units |
| `G_dBi = 10 log10(G_linear)` | Gain relative to isotropic; specify direction and distinguish it from conducted power |
| `EIRP_dBm = P_tx_dBm - L_feed_dB + G_ant_dBi` | Define the power reference plane; positive feed-loss magnitude; consistent direction and loss accounting |
| Amplitude-ratio form using `20 log10` | Derive from power/amplitude relationship and explicitly state equal-impedance assumptions |

EIRP is a conceptual and hand-calculation task in Week 1; it does not authorize a link-budget engine.

## Source requirements

- Consult original textbooks, standards or manufacturer documentation for the relevant claim. Verify the actual passage rather than citing a search summary or assistant answer.
- Record source ID from `SOURCE_REGISTRY.csv`, title, edition/revision, page/section or stable URL, access date where applicable, and what it supports. Register missing sources and link the record in MASTER/Technical Note 001.
- Record assumptions and derived values separately from measured or datasheet values using the shared provenance classes. Keep unknowns visible and report conflicting references.
- RFD868x settings 10/30 are confirmed equal to dBm values (10 dBm / 30 dBm), per Student B's firsthand configuration experience and the datasheet's 0-30 dBm output power range. Do not substitute an RFD900x mapping.

## Hand-calculation tasks

Show intermediate steps, units, sign conventions, assumptions and an independent reasonableness check. These are synthetic learning values (`ASSUMED`), not project hardware claims. Do not fill this sheet with generated answers.

1. Convert 1 mW, 100 mW and 1 W to dBm; reverse each conversion.
2. Convert +6 dB and -3 dB to power ratios; explain approximate versus exact values.
3. Apply a 3 dB loss to a synthetic 100 mW input; compute the output using both linear and logarithmic arithmetic.
4. For a synthetic 20 dBm transmitter, 2 dB feed loss and 6 dBi antenna gain, calculate EIRP and explain each term. Explain what changes if antenna gain changes while conducted transmitter power stays fixed.
5. Explain why neither a bare dB value nor a dBi gain is an absolute power in mW. Explain why settings 10/30 cannot be inserted into a dBm equation yet.
6. Identify zero/negative-power logarithm issues and the physical interpretation of negative dBm. Distinguish invalid linear power from valid logarithmic values below the reference.

## Student checkpoint before model freeze

- [x] Student A completed Technical Note 001 as the [handwritten PDF](weekly_notes/WEEK01_Student_A_RF_Fundamentals_Handwritten.pdf), linked in [WEEK01_MASTER.md](WEEK01_MASTER.md); no Markdown transcription is required.
- [x] Student A learning contribution is complete; the dated note and explanation evidence are indexed in MASTER.
- [x] Student B independently reviewed Student A's RF-fundamentals work on 2026-10-03; reviewer/date/decision are recorded in `WEEK01_MASTER.md` and the independent review is recorded in `WEEK01_REVIEW.md`.
- [x] Resolve blocking research errors before approving the affected formulas for implementation or freezing the model. No approval is implied for future-week models.

Student A research status: **COMPLETE**. Independent human review approval for Student A's research: **APPROVED by Student B on 2026-10-03**. The overall Week 1 gate remains open until Student A independently reviews Student B's RF-fundamentals note. Passing this checkpoint does not authorize future-week models.
