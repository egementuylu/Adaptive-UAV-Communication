# CP-L1-002 — Exploratory overflight diagnostics, first implementation

**Status:** merged research baseline; CP-L1-002 POLICY OPEN / human review pending.
**Provenance:** ASSUMED local-ENU trajectories; no RFD868x/RFD900x
flight evidence, ground hardware acceptance or measured antenna patterns.

## What is implemented

An **isolated** overhead-crossing experiment. It does **not** edit the
previously verified 34 MATLAB test cases or the main tracker model:

1. syntheticOverheadLos — straight-line local ENU crossing geometry
   (East = speed*(t-tCross), North = signed miss, Up = fixed height above the local ENU origin).
   It uses the Week 2 verified enuToAzEl scalar function.
2. overheadDiagnosticMetrics — sample P50/P95 antenna pointing loss,
   time fraction above 3dB, keyhole sample count/time, maximum sampled
   pan/tilt rates and sampled limit exceedances, kept per link.
3. demo_cp_l1_002_overhead — a deterministic manifest-driven sweep
   over 10/15 m/s, 0/5/20 m lateral miss, 100/150 m above local
   ground, and synthetic pan-hold thresholds of 85/89.9 degrees.
   Independent command cadence = 0.2s; output grid = 0.1s.
4. test_cp_l1_002_overhead — synthetic geometry/reference, exact
   zenith undefined azimuth, miss distances, validation and dual-link
   diagnostic regression source.

The parameters are in config/cp_l1_002_synthetic_overhead.json with
explicit ASSUMED provenance. **Not representative of the currently
proposed real LiteBeam/Yagi without manufacturer-specific calibration.**

## Scientific interpretation boundaries

These two keyhole thresholds are **sensitivity variations within the
same pan-hold policy**, NOT two independently engineered or physically
approved controllers. The experiment is a diagnostic of the problem
described in CP-L1-002, not a resolution of it.

The existing tracker contains NO pan cable-wrap/hard stop, position-age
failsafe, actuator acceleration/backlash, tilt beyond 90deg, or
physically validated flip-over/early-turn policy. In particular a
straight overhead pass can require large post-zenith pan reversal:
**do not use generated poses to command motors.**

The scenario includes no GNSS error/noise or time-varying transmitter
polarization, and is an ideal free-space RF model with independent
900MHz telemetry and 5.735GHz video receive antenna assumptions.
2.4GHz RC stays separate and is not simulated.

The diagnostic structure explicitly sets:

    policyApproved = false
    eligibleForScientificComparison = false
    mechanicalCableWrapAssessed = false
    antennaPatternMeasured = false

No ranking of policies, link availability, loss rate, stream throughput
or flight-safe result may be inferred from these numbers. The previous
Week 4 MATLAB 34/34 PASS is **historical evidence for commit ff3bc34**,
not a test result for this branch.

## Reproducibility on MATLAB R2024b

From a clean repo root with this branch checked out:

    startupProject
    a=runtests('tests/unit/test_rf_baseline.m');
    b=runtests('tests/integration/test_geo_rf_slice.m');
    c=runtests('tests/unit/test_shared_tracker.m');
    d=runtests('tests/integration/test_shared_tracker_links.m');
    e=runtests('tests/integration/test_cp_l1_002_overhead.m');
    assertSuccess(a); assertSuccess(b); assertSuccess(c);
    assertSuccess(d); assertSuccess(e);
    disp(table([a b c d e]));
    run('experiments/demo_cp_l1_002_overhead.m');

Record MATLAB version/update, exact test counts, screenshots and demo
table. The above instructions have **not been executed by this assistant**
in MATLAB; therefore new test status is PENDING. Do not record PASS
merely because source files exist.

## Further model work needed before CP-L1-002 acceptance

- Specify actual pan mechanical range, yaw calibration, cable-wrap,
  tilt range and whether flip-over is possible in the actual hardware.
- Independent candidate early-turn or alternative pointing policy,
  defined with bounded commands and transition logic, not a hacked
  keyhole threshold.
- Compare same scenarios with position age/GNSS error, link-specific
  gain patterns, confidence intervals over uncertainties and signal
  continuity metrics.
- Real MATLAB regression results plus Student A/B cross-review.
- Keep current Week 4 signoff separate from overhead research work.


## Review follow-up

See [finding disposition and limits](../workflows/CP_L1_002_REVIEW_FOLLOWUP.md).
Historical evidence does not certify changed source. Independent review remains pending.
