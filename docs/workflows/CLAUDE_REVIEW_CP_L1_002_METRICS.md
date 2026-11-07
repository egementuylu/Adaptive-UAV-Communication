# Claude + Student B independent review: CP-L1-002 metric/envelope correction

Created 2026-11-07. Status: REVIEW REQUESTED / NOT ACCEPTED.
Based on Issue #33 independent Claude findings F-1/F-3/F-4/F-5/F-8.
Review code in new PR, not an older cached branch. The code is a
synthetic analytical diagnostic, not a validated controller.

## Integration review update — 2026-11-07

Status: REVIEW REQUESTED / NOT ACCEPTED. Claude's Issue #33 decision remains CHANGES REQUIRED until a new independent report; Student B human review and Week 4 human gate remain pending. This document does not execute Claude. The user must explicitly run the review using this branch/PR.

### Immutable provenance

- Checked main: `87e841c463585e0e16c7f04f282fcffa223b0fad` (PR34 merge).
- Old correction/evidence head: `f2277b37063c725f0d3439bb63d75c806e051629`; merge base with main: `e8ce1462b72d360c0694c0c0d462a8f8afa73ea8`, ahead 4 / behind 1.
- Clean integration commit: `ceb2c899c8d1eda83dd3fb4dfe29f256f471d661`, sole parent checked main. Its complete tree `09ed37371a4de3112d3a74ce9205ab5e6cd54e31` equals the old correction/evidence head tree.
- PR35 three MATLAB files and all 25 PR36 evidence files reuse the exact original Git blob IDs, including binaries and SHA256SUMS.csv. No old merge commits are replayed. The additional change in this PR is this handoff only.
- Tested source commit: `355b1fb196d8101cbaadb3920954de86ffdbed0d`. Complete tree comparison to integration differs only in evidence and this documentation. Thus executable source, configuration and tests are byte-identical; the recorded 45/45 result belongs to 355b1f, not a fresh execution of integration HEAD.
- Evidence: [README](../../evidence/pr34-r2024b/README.md), corrected test-results.csv, console.log, 24-scenarios.csv, 192-phase-link-rows.csv, traces MAT, PNG/FIG, SHA256SUMS.csv. MATLAB R2024b Update 9, 24.2.0.3212159. Original and corrected runs each report 45 PASS / 0 FAIL / 0 INCOMPLETE. Harness failures are retained.
- Evidence README's "No PR was merged" describes the capture session; PR34/35/36 were subsequently merged as described above. Neither PR35 nor PR36 was merged into main.

### Required independent audit

Review BOTH main's PR34 diagnostic changes against Issue #33 and this PR's three-file observability fix; reviewing only the small integration diff is insufficient to clear F1/F3.

- F1: acquisition [0,4), approach [4,8), zenith [8,12), exit [12,20) now separate; clipped left-hold time weights, cap fraction and uncapped separation expose censoring. Acquisition video P95 remains 30 dB in every case; this is not fixed tracking performance or measured acquisition completion.
- F3: pseudo-unwrapped shortest-path reconstruction estimates cable/hard-stop violations. It is not actual unwrapped controller state, encoder feedback, hard-stop enforcement or a cable-safe trajectory. Exact 180-degree ambiguity and hidden intersample turns remain relevant.
- PR35: finite-only LOS azimuth-rate maximum remains 0 at exact zenith, but two undefined adjacent intervals and fullyObservable=false now prevent a false complete-observation interpretation. This exposes the singularity; it does not solve continuous 3D steering.
- Independently recount 45 CSV results, 24 scenarios and 192 phase/link rows; inspect eight direct crossings, raw traces, log run boundaries and checksum coverage. Recompute SHA256 values on downloaded original bytes if possible; blob identity proves transfer equality, not independent validation of the original recorded hashes.
- Run MATLAB independently if available; record exact reviewed/tested SHA and environment. Say NOT RUN otherwise. GitHub Python CI is not MATLAB evidence.
- Return PASS / CHANGES REQUIRED / BLOCKED for research diagnostics separately from POLICY OPEN. Include file/line findings and execution evidence; do not infer Claude or human approval from this request.

### Separate next work: policy design and test plan (not implementation acceptance)

CP-L1-002 remains OPEN. Before implementing constrained independent A/C candidates, Student A/B must review pan/tilt ranges, cable budget, slip ring, rates, acceleration, backlash, encoder/calibration and watchdog requirements from real hardware. B (flip-over) is eligible only if verified tilt mechanics allow it.

Pre-register identical trajectories with miss 0, +/-1, +/-5, +/-20 m, both directions and multiple headings; aligned/misaligned starts; off-grid crossing; output/command-step refinement; seeded GNSS noise/dropout/age cases; repeated passes to expose cable accumulation. Compare hold/no-hold baselines with independently implemented radius-keyhole A and predictive early-turn C. Model actual continuous unwrapped state, stops and acceleration before acceptance tests.

Tests must assert command/rate/acceleration limits, cable and stop constraints, explicit infeasibility/failsafe response, deterministic seeds, mirror behaviour and numerical convergence. RF thresholds must come from reviewed link margins, not these synthetic gain assumptions. Report acquisition, approach, zenith and exit separately with uncertainty. Simulation success does not establish field safety; bench verification and human gate remain required. No measured antenna datasheet or actual motor envelope is supplied by these ASSUMED parameters.

---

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

