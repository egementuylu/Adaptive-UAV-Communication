# Claude / Student B independent technical review — CP-L1-002

Review target: feature/cp-l1-002-overhead-experiments (new draft PR).
Based on main 8ac56d51b0ff, which has prior Work-verified 34/34
MATLAB R2024b tests and 2 demo runs. This feature branch has **NOT
YET RUN MATLAB**. Do not equate previous success with new test success.

## Scope

Inspect:
- src/tracker/syntheticOverheadLos.m
- src/tracker/overheadDiagnosticMetrics.m
- tests/integration/test_cp_l1_002_overhead.m
- config/cp_l1_002_synthetic_overhead.json
- experiments/demo_cp_l1_002_overhead.m
- docs/architecture/CP_L1_002_EXPERIMENT_CONTRACT.md
- docs/architecture/CHANGE_PROPOSAL_L1_002.md
- Existing event-driven simulator and antenna/RF models.

## Questions requiring independent reasoning

1. At exact overhead in local ENU, E=N=0 and U>0: horizontal
   range 0, az NaN, elevation +90deg, slant range U. Check no
   arbitrary pan bearing or nonfinite RF links.
2. For 5m and 20m lateral miss and 100m height, does maximum
   elevation equal atan2d(100,5) and atan2d(100,20)?
3. Do independent command timestamps and output grid remain separate?
   Check event-driven source control and no accidental extra latency.
4. Is the sample rate-limit exceedance detector accurate at pan wrap
   and across short sampling intervals? Its numbers are diagnostic
   ONLY, not actual actuator safety validation.
5. Is keyhole pan-hold after crossing a scientifically unacceptable
   basis for selecting a real pointing controller? Yes until a fully
   constrained policy is implemented: report open risks, do not
   accept CP-L1-002 as solved.
6. Verify 900MHz telemetry and 5.735GHz video remain independent RF
   models, while 2.4GHz RC remains outside the synthetic research.
7. Check synthetic provenance and discrepancies from equipment
   parameter registry. Do not read assumed gains as datasheet values.
8. Run existing 34 tests and the new tests plus demo on real MATLAB,
   attach release/update, test counts, expected-vs-actual errors,
   output table and plots. If no MATLAB, mark NOT RUN explicitly.
9. Report any flaws in geometry shape handling, sampled integration,
   diagnostic metrics, missing data/NaN and unrealistic assumptions.
10. **Do not merge this research PR** until student review and
    MATLAB execution. Do not approve actual physical operation.

## MATLAB repro

    startupProject
    base=runtests({'tests/unit/test_rf_baseline.m', ...
      'tests/integration/test_geo_rf_slice.m', ...
      'tests/unit/test_shared_tracker.m', ...
      'tests/integration/test_shared_tracker_links.m'});
    ext=runtests('tests/integration/test_cp_l1_002_overhead.m');
    assertSuccess(base); assertSuccess(ext);
    run('experiments/demo_cp_l1_002_overhead.m');

Provide PASS / CHANGES REQUIRED / BLOCKED with reason and findings
(file, line, expected, observed, severity). The correct result of
a passing code test suite is **NOT** that overhead physical policy
is proven; the policy remains OPEN.

