# Week9 position age GPS uncertainty and prediction

Status: CLOSED / PASS for bounded synthetic scope,2026-11-09, per
[owner decision](../reviews/OWNER_DECISION_20261109_WEEK09_CLOSURE.md).
Hold/CV and replay merged in PR90/91;
Kalman component mergedPR93; frozen tracker/RF comparison now implemented
and validated; PR94 merged23d5a6f. Explicit bounded closure approved. See
[completion packet](WEEK09_COMPLETION_PACKET.md). [Kalman design](WEEK09_KALMAN_DESIGN.md) and
[comparison design](WEEK09_COMPARISON_DESIGN.md) now freeze numerical choices.
Below entry evidence describes the original planning checkpoint, not new runs.
Entry: Week7/8 bounded synthetic closures; combined Claude retrospective
review of50f7bc3 received; corrective PR88 merged4611e24a4c545b34dbb7affcd3c1f883bc0ecc6a.
F01-04 addressed, actual MATLAB160/Python178 PASS at matching published tree.
Latest merged-main Python CI SUCCESS; not a new MATLAB run.
See [review disposition](../reviews/WEEK07_WEEK08_CLAUDE_DISPOSITION.md).
Corrected-head Claude follow-up NOT RUN, human review optional.

## Scope

D-013/D-014 control this week: causal position age and GPS uncertainty,
no-prediction / constant-velocity / linear Kalman comparison. Keep pure Week2
geometry unchanged. Use synthetic ENU position fixtures, then convert predicted
positions to LOS and feed the existing common tracker and separate RF links.
No new LQE, video adaptation, flight-control actuation or overhead policy.

## Work packages

| ID | Suggested responsibility, not claimed student work | Deliverable |
| --- | --- | --- |
| W9-1 | A/Codex | Inventory, clock contract and frozen analytical fixtures |
| W9-2 | A | Causal observation selection and no-prediction/CV baseline |
| W9-3 | B | Separate analytical/Python replay, future-data and timing negative tests |
| W9-4 | A/B | Linear Kalman model only after baseline, explicit Q/R/P0 and initialization |
| W9-5 | A/B | Frozen common-input tracker/RF comparison and uncertainty diagnostics |
| W9-6 | Owner; human review optional | Actual suites/export/hash evidence and separate weekly closure |

Order: clock contract -> analytical cases -> causal baselines -> Kalman ->
common-input comparison -> actual validation -> owner disposition.
No extra user permission is required for routine within-scope design work;
numerical design must be committed before scoring, never tuned on evaluation.

## Exit criteria

1. Define measurement/arrival/decision/command/actuation times, position age,
   prediction horizon, units, coordinate frame, causality and unavailable state.
2. No-prediction and CV pass hand-derived stationary/constant-velocity cases,
   cold start, dropout/stale/future/nonfinite inputs and irregular arrival tests.
3. Kalman equations, Q/R/P0 units, initialization and numerical covariance
   treatment documented; zero/low-noise and maneuver/mismatch behavior tested.
   No assumed covariance is presented as calibrated GNSS uncertainty.
4. Freeze trajectories, observations/arrival delays, errors, parameters,
   seeds if any, grids, warm-up and metrics before scoring. Same information
   and actuator/RF configuration for all methods; no held-out tuning.
5. Full clean-source MATLAB/relevant Python PASS; separate replay of all
   rows, tracked summary generation/audit, repeats and complete hashes/source
   identity. Negative tests challenge future-data leakage and summary tampering.
6. Report no universal Kalman superiority, separate synthetic/physical scope,
   actual review scope, carried limitations and a distinct owner closure.

Measured fitting BLOCKED, observations0, hardware applicability not established,
CP-L1-002 OPEN. Studio pin unchanged; new compatibility NOT RUN and conditional
on a separately scoped integration. Optional review absence is not gate failure.
