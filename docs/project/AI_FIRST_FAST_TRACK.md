# AI-first fast-track execution — owner decision (2026-11-06)

Current owner amendment (2026-11-09): human review and student
explanations/reruns are optional, not delivery, merge, weekly-closure or progress
blockers. Do not invent them. Actual tests, provenance, scientific measurement
admission and explicit owner decisions remain separate. This takes precedence
over conflicting older review prerequisites below. See
[owner decision](../reviews/OWNER_DECISION_20261109_WEEK06_CLOSURE.md).


Status: **proposed on feature branch; not merged / not model-frozen**.
The owner authorized faster AI-assisted implementation while retaining the
14-week naming, architecture, technical provenance and publication ambitions.
Learning sessions are moved after delivery; no actual test or understanding
review may be invented.

## Single engineering core, two deliverables
- TEKNOFEST engineering: practical tracker/GCS geometry, independent telemetry
  (~900MHz) and 5GHz video models, uncertainty-conscious parameter sheets,
  hardware integration guidance and bench validation plans.
- Scientific study: precise hypotheses, baselines/ablations, dataset splits
  when calibration is justified, sensitivity, scripts, reproducible figures
  and truthful AI-use disclosure appropriate to university/journal rules.
- Safety RC (~2.4GHz) is an independent link. Simulations are not aircraft
  control safety devices and may not be described as flight-tested.

## Accelerated rules
- AI may draft code, tests, analytical models and documentation **directly**;
  complete tutorial/hand-calculation study is not a coding prerequisite.
- Parallel independent synthetic modules may be prototyped ahead of their
  weekly teaching order, but historical gate statuses stay traceable.
- One student owns each change; the other cross-reviews important equations,
  code and evidence before merge. Both must be able to defend the result
  before external/academic use. Model freeze, field use and paper claims
  need risk-based human review.
- Automated checks are mandatory where feasible. Unexecuted MATLAB tests
  must be labelled PENDING, not PASS. AI review is not independent experimental
  evidence or replacement for student verification.
- Preserve MEASURED/USER_RECORDED/DATASHEET/LITERATURE/FITTED/DERIVED/
  ASSUMED/UNKNOWN/TO_BE_VERIFIED distinctions. Missing loss != assumed zero.
- B0/B1 historical RFD868x logs never become RFD900x observations.
  B0 parser anomalies, B1 suspect terminal RAD, unresolved decoding and
  different flight conditions/firmware prohibit causal TXPOWER claims.
- No RSSI raw->dBm, RxErrors->packet-loss-rate, simulated performance->field
  measurement or arbitrary receiver thresholds without real provenance.

## Workstream order, preserving original week labels
1. W2/W4: WGS84 -> az/el/range -> FSPL -> link budget, two distinct links.
2. W3 QA carry-forward: parser anomalies, timestamp/schema and safe export;
   resolve before fitting to recorded RF.
3. W5-W8: channel models, calibration and holdout if supported, antenna
   patterns/boresight and tracker dynamics.
4. W9-W10: position age, no prediction / CV / Kalman, multi-metric LQE.
5. W11-W12: 5GHz capacity/QoS and bitrate-first video policy, independent
   telemetry continuity constraint.
6. W13-W14: reproducibility, controlled baselines and ablations, robustness,
   integrated twin, TEKNOFEST hardware handoff and manuscript package.

## Prototype acceptance
Week 4 L0 must have a standalone analytical loss function, explicit budget
components, optional margin with unknown sensitivity, WGS84 integration,
independent synthetic reference tests and exact reproduction commands.
No field-validated claim until physical measurements are provided.

