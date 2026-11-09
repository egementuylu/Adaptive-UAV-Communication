# W9-CAUSAL-BASELINE-V1

Historical checkpoint: original execution/design status below is preserved.
Current Week9 bounded synthetic CLOSED/PASS is recorded in
[owner decision](../reviews/OWNER_DECISION_20261109_WEEK09_CLOSURE.md);
this document does not reopen that gate.

Preimplementation design, 2026-11-09, Codex AI. ASSUMED synthetic inputs,
DERIVED outputs. This slice is not the full Kalman/tracker benchmark.

API: causalPositionBaseline(measurementTime_s, arrivalTime_s, positionEnu_m,
decisionTime_s). First two inputs are real finite double N-by-1 columns,
nonnegative and strictly increasing; arrival >= measurement. Positions are
finite real double N-by-3. Decisions are finite real nonnegative double M-by-1,
strictly increasing. N/M may be zero with those exact shapes. Reject malformed,
duplicate/out-of-order/nonfinite streams; do not sort. Whole-stream validation
also rejects malformed future records; causality invariance applies to valid
streams. No truth or assumed velocity input. No stale-age cutoff in this slice.

Outputs: M rows of heldEnu_m and cvEnu_m; available, velocityInitialized,
latestObservationIndex (1-based,0 if none), measurementTime_s and positionAge_s.
Unavailable position/age/measurement timestamp is NaN, flags false.
Latest record satisfies arrival <= decision. Hold uses latest available sample;
CV uses last two available samples and measurement-time dt, projecting to
decision time. One sample falls back to hold with initialization false.
No command/actuation compensation; commandAge remains separate.
Reject overflow in DERIVED outputs rather than return Inf as a valid estimate.

Frozen analytical fixtures: WEEK09_RESEARCH hand case; stationary [3,4,5];
irregular measured times [0,2,5], arrivals [1,4,8], position [100+3*t,-2*t,10]
at decisions [0,1,3,4,7,8,20]. CV becomes exact from second availability;
dropout age grows to15 at20. Valid future-value mutation must not alter past
outputs. Adding decision samples must preserve common-time outputs.
MATLAB tests independently specify expected arrays, plus invalid/empty and
overflow tests. abs tolerance1e-12 for these exact/simple fixtures.
No noise/covariance/calibration or universal CV superiority claim.

Full clean-source MATLAB/Python regressions required for delivery. Kalman,
benchmark and Studio integration remain pending; Week9 gate OPEN.
