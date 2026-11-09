# Week9 implementation inventory

2026-11-09. Hold/CV and Kalman analytical components implemented and validated;
full frozen tracker/RF benchmark now implemented and validated per the
[comparison report](WEEK09_COMPARISON_REPORT.md). Current Week9 CLOSED/PASS
for bounded synthetic scope by [owner decision](../reviews/OWNER_DECISION_20261109_WEEK09_CLOSURE.md).
Later pending passages are historical implementation checkpoints.

Observation identifier meanings differ by artifact; see
[index semantics](WEEK09_OBSERVATION_INDEX_SEMANTICS.md) before joining streams.
Post-Claude corrections and actual177/194 verification are recorded in
[disposition](../reviews/WEEK09_CLAUDE_DISPOSITION.md); original execution
counts below retain their historical source identities.

Reuse pure geometry (ecefDeltaToEnu, enuToAzEl, geodeticToAzEl) without adding
prediction inside geometry. For local ENU fixtures use enuToAzEl directly.
Reuse advanceCommonTracker/simulateCommonTrackerLinks for common mount and RF.
Existing commandAge_s measures age of generated commands, not observation age.
Week8 play and link isolation tests remain regression requirements.

src/estimation/causalPositionBaseline.m now implements the first slice;
no Kalman implementation is claimed. Implemented slice:
pure causal observer and no-prediction/CV outputs with separate measurement,
arrival and decision timestamps, validity/initialization and positionAge.
Kalman and tracker adapters follow later. Baseline API frozen in
[WEEK09_BASELINE_DESIGN](WEEK09_BASELINE_DESIGN.md).

Meaningful tests: analytical stationary/CV, one/no available observation,
irregular measured intervals vs arrival intervals, future-leakage mutation,
duplicate/out-of-order/nonfinite rejection, dropout age, decision-grid invariance
at common times. Then covariance/cold-start tests and full integration.

F05 duplicated long-run pan accumulator and F08 Week7 exporter/schema hardening
remain deferred; neither is a claimed Week9 result. F07 historical export
provenance note remains; no new Week7 export. F10 Studio gate alignment
belongs in scoped Studio maintenance. See combined review disposition.

## Causal baseline replay completed

W9-3 analytical baseline replay now implemented: week09BaselineReplay,
export_week09_baseline and week09_baseline_audit.py. Frozen fixtures, strict
schemas and every-field comparison; seven negative/known-value test groups.
Actual source0699deb: MATLAB165/Python185 PASS;8 observations/17 decisions
audited twice; repeated raw CSV bytes identical. See [report](WEEK09_REPLAY_REPORT.md).
The later full Kalman/tracker/RF benchmark replay is still pending.

## Causal Kalman component implemented

causalKalmanPosition now implements the frozen numerical/API design. Seven
MATLAB groups and three separate Python replay groups; actual source13992be
MATLAB172/Python188 PASS, both17-row exports PASS and byte-identical.
See [component report](WEEK09_KALMAN_REPORT.md). Prior NOT IMPLEMENTED entries
are historical for this component. The full noisy tracker/RF benchmark and
its summaries/replay are still pending; this does not satisfy all Week9 gates.

## Full frozen comparison completed

Prior pending entries are historical. week09PredictionComparison reuses pure
geometry and unchanged common tracker/RF; causal estimates drive commands only,
true geometry drives evaluation only. Four cases/three methods,80 observations,
1212 decisions,4824 RF rows. Separate week09_comparison_audit.py checks all
fields and exclusively generates/audits12 decision+24 RF summaries. Actual
sourcec917734: MATLAB174/Python194 PASS,two full exports identical;grid and
link-isolation diagnostics PASS. [Completion packet](WEEK09_COMPLETION_PACKET.md)
historically ready; at that checkpoint explicit owner closure was pending. No Week10 or Studio work.

Actual clean source98ddedc/tree984745e: MATLAB165 PASS,0failed/incomplete,
exit0; Python178 PASS,exit0. Initial restricted MATLAB startup failed before
tests; normal-access retry succeeded. Full logs/results/source hashes in
[evidence](../../evidence/week09-causal-baseline-20261109/execution.json).
The reused validation runner prints a historical Week6 status line; it is
not authoritative for Week9. Historical checkpoint: Week9 ACTIVE/PENDING, gate OPEN. No new export,
Kalman, benchmark, independent replay or Studio compatibility claimed.
