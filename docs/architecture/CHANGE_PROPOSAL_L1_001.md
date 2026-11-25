# Change proposal CP-L1-001: correct antenna frame, latency and zenith

Date: 2026-11-06
Status: ACCEPTED BY OWNER, 2026-11-26 ([decision](../reviews/OWNER_DECISION_20261126_TWIN_004.md)); implemented on main and used by every later week. (Earlier status: implemented in an unmerged review branch, approval pending.)
Origin: Claude independent review of PRs #23–#25, provided by owner.
Scope: critical F-01, F-02, F-03; partial F-04/F-05/F-06/F-07/F-12.

## Problem
1. The original gain model penalized global azimuth error directly at
   high elevation. The physical 3D pointing error is substantially lower.
2. The original SLEW delay added a full simulation step, making effective
   age and resulting attenuation depend on arbitrary plotting step.
3. Exactly vertical or near-zenith LOS produced invalid RF samples or
   numerically arbitrary pan commands.

## Design decision proposed for review
- Use ENU 3D line-of-sight unit vectors and mount-local boresight axes;
  apply offsets as local rigid rotations. The assumed quadratic pattern
  remains explicitly uncalibrated.
- Integrate finite-slew tracker motion between command-arrival events.
  Add OPTIONAL independent source-command timestamps/angles to the
  simulator spec; preserve legacy input-as-command when absent.
- Introduce required keyholeElevation_deg; for high elevation retain pan
  while continuing tilt. A vertical LOS with NaN azimuth remains valid.

## Engineering trade-offs
- The old fixed-step behavior is intentionally changed; tests checking
  old commandAge values must be revised.
- Integration uses an event pointer (O(N+M) rather than repeated O(N^2)
  command search); it does not yet model asynchronous dynamics/noise.
- Rigidity is still approximate because the same quadratic angular
  model is applied in the local antenna frame. No measured patterns.
- Keyhole threshold is a synthetic scenario input requiring selection
  and acceptance for physical deployment. Keeping pan is NOT a tested
  above-head tracking solution, and actuators still lack real hard stops.

## Verification requirements
- High-elevation analytic reference: 60-degree el, 20-degree azimuth
  difference, 20-degree HPBW -> about 2.978 dB attenuation.
- Near-zenith high-elevation test: 85-degree el -> about 0.090 dB.
- Zero-latency/ideal-rate SLEW -> IDEAL output equality.
- Command arrival at 1.5 seconds across 0.1 and 0.05 second output
  grids for a source command at t=1 and L=0.5 sec.
- Exact vertical LOS (NaN az, el=90): finite RF results, no pan chase.
- Mechanical tilt bound, pan wrap, loss sign, unknown sensitivity retained.
- Execute actual MATLAB unit/integration tests and inspect demo plots.
  No assistant-side MATLAB run or PASS is claimed.

## Noncritical follow-up
- F-04: demo parameters now in ASSUMED JSON. Actual Yagi/LiteBeam
  hardware values still require independent datasheet validation.
- F-05: demo now separates full-run and post-warmup metrics. The latter
  is NOT automatically settled-state tracking.
- F-06: local rigid offsets corrected, but choosing which antenna to
  optimize remains an OPEN system-policy decision.
- F-07: additional MATLAB regression cases authored; run evidence open.
- F-08: MATLAB CI still not available. Python CI != MATLAB validation.
- F-09: rule/roadmap/CLAUDE files need a unified governance update.
- F-10: near-field validity; F-11: column-vector contract; F-13:
  polar singularity and mechanical safeguards. Recheck at review.
- F-14/15/16: audit notes, metadata and AI disclosure to resolve in
  original PR dependencies if accepted.

## Signoff
Proposer: GPT-assisted implementation; owner requested Claude review.
Independent AI report: Claude, 2026-11-06; before corrections.
Student A review: PENDING.
Student B review: PENDING.
MATLAB actual test evidence: PENDING.
Merger decision: BLOCKED pending technical reviews and test evidence.
