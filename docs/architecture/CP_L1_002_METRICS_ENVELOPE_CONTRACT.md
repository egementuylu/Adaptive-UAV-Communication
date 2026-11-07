# CP-L1-002 phase metrics and mechanical envelope — technical contract

Status: CHANGES REQUIRED by Claude / independent human review PENDING.
Date: 2026-11-07. Basis: Issue #33 Claude independent audit, F-1/F-3/F-4/F-5/F-8.
Historical source 355b1fb has Windows MATLAB R2024b U9 45/45 evidence.
This follow-up changes source and needs new validation; see the PR evidence.

## Intent

Correct metrics obscured by the first ~3s of initial acquisition, and
display sampled pan mechanical hazards. Do NOT alter the existing
RF budgets or tracker simulation. This is diagnostic research software,
not a physical motor controller and not an approved CP-L1-002 policy.

### New source contracts

1. src/tracker/timeWindowPenaltyStats.m
   - Nx1 series; strictly increasing seconds. Windows [start,end)
     with exact left-hold intersection at time-grid boundaries.
   - Sample P50/P95: MATLAB prctile of included left-endpoint values.
   - Time-weighted P50/P95: weighted empirical inverse CDF of losses
     using overlap duration, NOT the sample percentile and NOT interpolated.
   - Tracks fraction of sample intervals at assumed gain cap,
     time fraction at cap and above explicitly provided threshold,
     and time-weighted uncapped 3D **angular separation** P95 in degrees.
     The uncapped angle is NOT uncapped or measured RF gain.
   - Last sample has no left-hold time support.

2. src/tracker/phaseSeparatedOverheadMetrics.m
   - Four explicit phases: acquisition [t0,acqEnd), approach
     [acqEnd,cross-half), overhead [cross-half,cross+half),
     exit [cross+half,tEnd). All must have positive duration.
   - The absolute windows are ASSUMED; they do not infer servo settling.
   - Calls assumedDirectionalGain separately for telemetry/video
     to compute 3D separation angle, never common RF budget pooling.

3. src/tracker/analyzeSampledPanEnvelope.m
   - Reconstructs ONLY a shortest-path unwrapped-pan ESTIMATE from
     wrapped samples, an explicit initial unwrapped angle and a
     hypothetical mechanical envelope. Physical encoder is absent.
   - Exact 180-degree ties flagged; possible intersample revolutions
     flagged under the assumed pan-rate bound.
   - Reports estimated cumulative/net pan travel, cable budget and
     hard-stop breaches, sampled rates, sampled acceleration and
     sampled LOS azimuth-rate demand relative to limit.
   - A zero exceedance count is NOT a motor safety certification.
     Real acceleration, cable wear, faults, jerk or hard stops are
     NOT measured, and sampling can hide continuous-time overshoot.

### Provenance and demonstration

config/cp_l1_002_metrics_envelope_assumed.json contains explicit
ASSUMED phase boundaries, +/-180 deg mechanical stop hypothesis,
180deg twist budget, 60deg/s pan, 30deg/s tilt, 120deg/s^2
acceleration assumptions, and initial unwrapped pan 90deg.
NONE of these figures is verified physical tracker hardware.

experiments/demo_cp_l1_002_phases_envelope.m runs 24 synthetic cases:
10/15m/s, 0/5/20m misses, 100/150m heights, 85/89.9deg pan-hold
threshold sensitivity. It reports acquisition vs zenith video loss,
capped-time fractions, angular separation, sampled pan travel/stop
flags and LOS rate demand. Both thresholds remain a SINGLE unapproved
pan-hold controller's settings — NOT two distinct candidate policies.
900MHz telemetry and 5.735GHz video have separate model inputs;
2.4GHz RC is excluded, and no RFD868x logs are fitted.

tests/integration/test_cp_l1_002_metric_envelope.m adds SIX golden
tests for irregular-grid window clipping, time-weighted metrics,
cap fractions, expected unwrapped pan, 180deg ambiguity and phase
integration. Historical execution passed 45/45 at 355b1fb; new tests need rerun.

### Run on MATLAB R2024b from repository root

    startupProject
    a=runtests('tests/unit/test_rf_baseline.m');
    b=runtests('tests/integration/test_geo_rf_slice.m');
    c=runtests('tests/unit/test_shared_tracker.m');
    d=runtests('tests/integration/test_shared_tracker_links.m');
    e=runtests('tests/integration/test_cp_l1_002_overhead.m');
    f=runtests('tests/integration/test_cp_l1_002_metric_envelope.m');
    assertSuccess(a);assertSuccess(b);assertSuccess(c);
    assertSuccess(d);assertSuccess(e);assertSuccess(f);
    run('experiments/demo_cp_l1_002_phases_envelope.m');

Save true MATLAB version, commit, counts, output CSV and plots.
Historical and current execution status must be read from commit-specific evidence.
Do not claim tests passed or publish performance based on these drafts.

### Open blockers

- CP-L1-002 physical policy remains OPEN: early-turn, horizontal-radius
  keyhole and mechanically permitted flip-over are NOT implemented.
- Hard stops, cable-wrap, acceleration are currently sampled estimates
  and hypothetical limits; not an enforced physical plant model.
- No GNSS-noise/age watchdog, dropout, polarization, measured antenna
  gain, receiver margin, physical motor/servo response or field tests.
- Student A/B real human review and independent MATLAB verification
  required before any merge or model acceptance.


## Review follow-up

See [finding disposition and limits](../workflows/CP_L1_002_REVIEW_FOLLOWUP.md).
Historical evidence does not certify changed source. Independent review remains pending.

### PR38 resolution semantics and uncertainty

See the follow-up R1–R5 section. Required ASSUMED radius and <=20deg interval controls produce losSampledRateHeuristicPassed, not full observability. Historical column names remain in historical evidence only. The 96-case sweep has an ASSUMED 0.2dB output-step convergence target; current variation exceeds it (NOT CONVERGED). Treat roughly +/-1.5dB P95 as an empirical caution scale for this sweep, not a CI or general uncertainty bound. No controller ranking or physical approval follows.
