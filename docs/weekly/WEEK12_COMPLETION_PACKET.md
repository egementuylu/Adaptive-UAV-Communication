# Week12 bounded synthetic completion packet

2026-11-24, Claude (AI) under the owner's instruction. Proposed status:
**CLOSED / PASS for the bounded synthetic scope only**, recorded in the
[owner decision](../reviews/OWNER_DECISION_20261124_WEEK12_CLOSURE.md) and
effective when the owner merges the closure PR. Perceptual QoE NOT RUN.
Human review by Student A/B NOT RECORDED (optional under the 2026-11-09
amendment).

| Exit criterion (WEEK12_PLAN) | Evidence |
| --- | --- |
| 1 Frozen causal contract | [W12-ADAPTER-V1](WEEK12_ADAPTER_DESIGN.md) frozen before execution: event identity, freshness expiry, actuation at event time, unknown rule, units, provenance. |
| 2 Kernel properties | Ladder membership, rate <= known budget, immediate decrease, one step per N=3 qualifying events, unknown -> 0, no repeated evidence: `test_causal_bitrate_adapter` invariants and golden events (MATLAB), independent Python replay. |
| 3 Paired precommitted cases | Eight W12-3 cases unchanged; identical truth, probes, buffer and schedule for both policies; truth used only for service and scoring; off-grid events. |
| 4 Queue artifact resolved before ranking | Exact fluid reference (`fluidVideoQueue`); 1/0.1/0.01/0.001 s refinement with event edges; 16/16 CONVERGED. The 1 s step overstated drops 2.1x / 1.3x / 8.8x. [Result](WEEK12_W4_RESULT.md). |
| 5 Exports and separate metrics | Per-event, per-segment, summary and convergence tables; conservation checked per segment; every precommitted metric reported separately; no composite score; adaptive not required to win (and does not in 6 of 8 cases on delivered payload). |
| 6 Tests, replay, identity | MATLAB R2024b Update 9: 250 PASS / 0 failed / 0 incomplete at `312eb36`; Python 239 OK; two byte-identical exports; Python all-row audit PASS; manifest and commit-tree identity verified. [Logs](../../evidence/week12-closure-20261124/). |
| 7 QoE | NOT RUN, stated explicitly; [codec inventory and limits](WEEK12_QOE_LIMITATIONS.md); service proxies only. |

## Findings carried forward

- **Unknown -> 0 costs half the payload** when only the probes fail
  (missing, stale, unsaturated). A softer unknown rule (for example hold the
  last known rate for a bounded time) is a model change and needs a
  CHANGE PROPOSAL; it was not tuned here.
- **Recovery is slow** (5.65 to 5.85 s to regain 3 Mbit/s with N = 3).
- **Which policy gives better video is unknown** until #109 provides codec,
  transport and reference/received evidence.
- Carry forward unchanged: approved measurements 0, fittingAuthorized false,
  hardware applicability NOT ESTABLISHED, CP-L1-002 OPEN (#33), #109 OPEN.

Next: Week13 (Monte Carlo, sensitivity and the telemetry-tracker-video
interaction study), starting with a CHANGE PROPOSAL for the K3/K4
recommendations of the 2026-11-16 project review.
