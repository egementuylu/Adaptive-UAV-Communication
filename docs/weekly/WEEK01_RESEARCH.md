# Week 01 — Learning and Research Task Sheet

Status: NOT COMPLETED / NOT APPROVED. This sheet assigns investigation and learning tasks; it is not a set of completed answers. Use any chosen research/learning tools. Preserve the responsibilities in [WEEK01_PLAN.md](WEEK01_PLAN.md).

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
- **RFD868x settings 10/30 are device settings, not dBm until their mapping is verified.** Do not substitute an RFD900x mapping or infer radiated power from an unverified setting. Record missing device/firmware evidence as `TO_BE_VERIFIED`.

## Hand-calculation tasks

Show intermediate steps, units, sign conventions, assumptions and an independent reasonableness check. These are synthetic learning values (`ASSUMED`), not project hardware claims. Do not fill this sheet with generated answers.

1. Convert 1 mW, 100 mW and 1 W to dBm; reverse each conversion.
2. Convert +6 dB and -3 dB to power ratios; explain approximate versus exact values.
3. Apply a 3 dB loss to a synthetic 100 mW input; compute the output using both linear and logarithmic arithmetic.
4. For a synthetic 20 dBm transmitter, 2 dB feed loss and 6 dBi antenna gain, calculate EIRP and explain each term. Explain what changes if antenna gain changes while conducted transmitter power stays fixed.
5. Explain why neither a bare dB value nor a dBi gain is an absolute power in mW. Explain why settings 10/30 cannot be inserted into a dBm equation yet.
6. Identify zero/negative-power logarithm issues and the physical interpretation of negative dBm. Distinguish invalid linear power from valid logarithmic values below the reference.

## Student checkpoint before model freeze

- [ ] Complete student-authored `weekly_notes/NOTE_001_dB_dBm_dBi.md` using the existing template; link it from [WEEK01_MASTER.md](WEEK01_MASTER.md).
- [ ] Each author explains their theory, units, assumptions and hand calculations in their own words, without relying on a prepared assistant answer.
- [ ] A human reviewer records name, date, source checks, explanation evidence, corrections and decision in MASTER. Student B's required independent review remains separate and mandatory.
- [ ] Resolve blocking research errors before approving the affected formulas for implementation or freezing the model. No approval is implied by this sheet.

Research status: **NOT APPROVED**. Reviewer/date/evidence: pending. Passing this checkpoint does not authorize future-week models or pass the Week 1 gate.
