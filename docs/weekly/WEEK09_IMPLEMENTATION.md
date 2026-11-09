# Week9 implementation inventory

2026-11-09. Planning only; new code NOT IMPLEMENTED / NOT RUN.

Reuse pure geometry (ecefDeltaToEnu, enuToAzEl, geodeticToAzEl) without adding
prediction inside geometry. For local ENU fixtures use enuToAzEl directly.
Reuse advanceCommonTracker/simulateCommonTrackerLinks for common mount and RF.
Existing commandAge_s measures age of generated commands, not observation age.
Week8 play and link isolation tests remain regression requirements.

src/estimation is scaffold only in the inspected source; do not claim a Kalman
implementation from folder existence. Planned first implementation slice:
pure causal observer and no-prediction/CV outputs with separate measurement,
arrival and decision timestamps, validity/initialization and positionAge.
Kalman and tracker adapters follow later. API names/schema remain unfrozen.

Meaningful tests: analytical stationary/CV, one/no available observation,
irregular measured intervals vs arrival intervals, future-leakage mutation,
duplicate/out-of-order/nonfinite rejection, dropout age, decision-grid invariance
at common times. Then covariance/cold-start tests and full integration.

F05 duplicated long-run pan accumulator and F08 Week7 exporter/schema hardening
remain deferred; neither is a claimed Week9 result. F07 historical export
provenance note remains; no new Week7 export. F10 Studio gate alignment
belongs in scoped Studio maintenance. See combined review disposition.
