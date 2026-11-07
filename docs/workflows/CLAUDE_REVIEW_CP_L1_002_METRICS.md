# Claude + Student B independent review: CP-L1-002 metric/envelope correction

Created 2026-11-07. Status: REVIEW REQUESTED / NOT ACCEPTED.
Based on Issue #33 independent Claude findings F-1/F-3/F-4/F-5/F-8.
Review code in new PR, not an older cached branch. The code is a
synthetic analytical diagnostic, not a validated controller.

## Read first
- docs/architecture/CP_L1_002_METRICS_ENVELOPE_CONTRACT.md
- config/cp_l1_002_metrics_envelope_assumed.json
- src/tracker/timeWindowPenaltyStats.m
- src/tracker/phaseSeparatedOverheadMetrics.m
- src/tracker/analyzeSampledPanEnvelope.m
- tests/integration/test_cp_l1_002_metric_envelope.m
- experiments/demo_cp_l1_002_phases_envelope.m
- Existing Issue #33, CHANGE_PROPOSAL_L1_002, MATLAB evidence from PR #32.

## High-priority questions
1. Does phase separation remove the full-run acquisition P95
   censoring without pretending the assumed t=4s cutoff is actual
   acquisition completion? Do intervals [start,end) clip correctly
   at off-grid window boundaries?
2. Independently compute irregular left-hold weights and golden
   P95/cap values from testClippedIrregularWindowAndCap.
   Check weighted empirical inverse CDF vs MATLAB prctile difference.
3. Check all sample shape/nonfinite/empty window guards.
   Is 30dB pattern cap detectable as censored? Is uncapped angle
   separated from any implied empirical RF loss?
4. Does wrapped->unwrapped reconstruct ONLY a possible minimum-turn
   path? What turns are impossible to infer without real encoders?
   Examine exact 180deg ties, pan sign, possible intersample extra
   revolutions, cable budget, hard stops and uncalibrated start angle.
5. Examine sampled acceleration and LOS rate demand. Can finite
   differentiation mask real acceleration/overshoot or cause aliasing?
   Check units deg/s and deg/s^2, particularly irregular timestamps.
6. Verify that the two telemetry/video RF branches remain independent
   and nothing implies 2.4GHz RC or RFD868x field measurements.
7. Assess hypothetical mechanical envelope and phase assumptions,
   no unsupported claims from parameter registry. There is NO
   real hardware envelope or controller accepted in this PR.
8. Run all existing **39** MATLAB tests plus new **6** tests and the
   new 24-row demo in R2024b. Report actual release, output, failure
   stack and plot inspection. If MATLAB is unavailable, say NOT RUN.
   Do not infer new PASS from old GitHub CI or PR #32 evidence.
9. CP-L1-002 physical pointing policy is STILL OPEN. The next PR
   must implement independently constrained candidate A/C policies
   only after mechanical envelope review and proper numerical uncertainty.

## Exact MATLAB command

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

Return PASS / CHANGES REQUIRED / BLOCKED with:
- file+line, severity, minimal reproduction and suggested patch;
- distinguish verified MATLAB outputs from independently reasoned math;
- real Student A/B human signoff only if actually performed.
No merge and no physical motor-use approval.

