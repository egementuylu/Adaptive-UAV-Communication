# Week10 metric and clock contract

2026-11-10, design/inventory,not executed research. D-016 transparent baseline.
First slice uses ASSUMED synthetic local receipt timestamps in monotonic seconds.
Receive age=decisionTime-last available receiptTime; this is NOT remote sample
age,positionAge,commandAge,one-way latency,packet loss or a radio quality score.
Receive equality is available; age<=explicit maxAge means FRESH for this
declared application requirement only. Never infer a physical threshold.

Historical entry inventory at merged1e9d6a5 (receipt component now implemented
in this branch;full LQE still pending):
- src/lqe is scaffold only. No composite LQE/filter/state pipeline is claimed.
- config/week05_measurement_policy.json: historical RFD868x raw RSSI usable
  only relatively; no dBm conversion/cross-flight comparison or RFD900x claim.
- Existing Python measured QA/export/readiness scripts are reference/validation
  tools, not automatic admitted LQE features. Raw RAD field availability is not
  decoded physical power or packet-delivery truth. Data admission unchanged.
- Tracker/RF provides ASSUMED gain/loss/Rx, not measured RSSI/PER/RTT/throughput.
- No verified packet-sent denominator, queue, RTT,jitter,goodput or receiver
  sensitivity for this first slice; missing stays missing, not filled by RF.

The now-frozen [pipeline design](WEEK10_LQE_PIPELINE_DESIGN.md) and
[experiment design](WEEK10_LQE_EXPERIMENT_DESIGN.md) resolve numerical choices;
implementation/execution now recorded in [report](WEEK10_LQE_REPORT.md).
These are synthetic rules,not measured radio-quality calibration. Original checklist follows:
Within-week design must explicitly predeclare causal irregular-dt filter
initialization/gaps/reset, normalization monotonicity and ranges, missing-metric
coverage and weights, hysteresis thresholds/dwell/equalities. Missingness must
not silently improve quality. Counter decreases are reset/invalid intervals,
not wrap unless modulus/device semantics are proven. No counter-rate code yet.
LQE_T and LQE_V operate on distinct streams. Composite score and GOOD/MARGINAL/
BAD require separate frozen design; FRESH/STALE receipt state is not that score.
Accuracy can only be relative to declared synthetic labels without measured
ground truth. No Week9 noise/winner/RF ranking reused to select a predictor.
