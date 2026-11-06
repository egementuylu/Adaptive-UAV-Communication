# Independent Claude / Student B review handoff

Date: 2026-11-06. Status: REQUESTED / NOT PASSED.
AI-authored MATLAB synthetic engineering prototype. Student A owns
integration/RF/tracker; Student B owns independent validation/data/video.
Tools: Student A GPT Plus + Claude Pro; Student B Claude Pro.

## Branch / merge order

- PR #23: docs/week03-gate-week04-preparation -> main (draft)
- PR #24: feature/week04-ai-first-l0-slice -> branch of #23 (draft)
- Current L1 PR: feature/integrated-shared-tracker-l1 -> branch of #24

Please review all three stacked changes. Do not merge out of order.
No direct main updates and no forced pushes.

## Architecture to independently audit

WGS84 -> existing geometry (GCS->UAV az/el/slant range)
-> one discrete shared pan/tilt tracker
-> separate synthetic 900MHz and 5.735GHz receive gain approximations
-> independent free-space RF power budgets.
The 2.4GHz RC safety link is excluded.

Read:
- PROJECT_RULES.md and PROJECT_DECISIONS.md.
- docs/architecture/SHARED_TRACKER_L1_CONTRACT.md.
- src/rf/freeSpacePathLoss.m, freeSpaceLinkBudget.m,
  geodeticRfBaseline.m.
- src/tracker/advanceCommonTracker.m,
  simulateCommonTrackerLinks.m.
- src/antenna/assumedDirectionalGain.m.
- tests/unit/test_rf_baseline.m, test_shared_tracker.m.
- tests/integration/test_geo_rf_slice.m,
  test_shared_tracker_links.m.
- experiments/demo_week04_l0.m and demo_shared_tracker_l1.m.
- config/week04_l0_synthetic_cases.json and
  scripts/week04_l0_reference_checker.py.

## Exact reproducibility commands

Run from MATLAB project root:

    startupProject
    a=runtests('tests/unit/test_rf_baseline.m');
    b=runtests('tests/integration/test_geo_rf_slice.m');
    c=runtests('tests/unit/test_shared_tracker.m');
    d=runtests('tests/integration/test_shared_tracker_links.m');
    assertSuccess(a);assertSuccess(b);assertSuccess(c);assertSuccess(d);
    run('experiments/demo_week04_l0.m')
    run('experiments/demo_shared_tracker_l1.m')

Python stdlib reference oracle:

    python scripts/week04_l0_reference_checker.py

Document exact MATLAB release, result counts, failing test names,
tracebacks and screenshots/plot observations. If you cannot run MATLAB,
explicitly mark the run NOT EXECUTED; never invent PASS.

## Priority review checklist

1. Verify MATLAB syntax/API and function-based unit test behavior.
2. Check shortest-way pan 359->1, 180 tie, tilt limits, slew rates,
   nonnegative time and sample-and-hold latency timing.
3. Independently derive the P.525 path loss and signs of gains/losses;
   verify no measured output power or threshold is invented.
4. Inspect NaN/Inf/zero range, wrong vector shape and missing-field
   handling; undefined azimuth MUST NOT become zero North.
5. Check link-specific offset and assumed beamwidth/cap math. No
   measured radiation pattern or real field link-quality claim.
6. Check whether high elevation causes az/el model artifacts.
7. Verify IDEAL vs SLEW under the *same* synthetic trajectory; inspect
   figures and output dimensions.
8. Identify missing physical safeguards, such as pan cable stops,
   acceleration/backlash, motor saturation, GPS datum and time age,
   failsafe on telemetry loss and receiver sensitivity.
9. Check provenance and reproducibility. Historical RFD868x B0/B1
   raw RAD fields are uncalibrated; no RFD900x measured validation.
10. Keep Week 4 technical gate OPEN until real tests/human review.

## Prompt for Student B's Claude Pro

Inspect GitHub egementuylu/Adaptive-UAV-Communication and the stacked
PRs #23, #24 and the latest shared-tracker L1 PR. Read
docs/workflows/CLAUDE_REVIEW_HANDOFF.md and
docs/architecture/SHARED_TRACKER_L1_CONTRACT.md before changing code.
You are an independent MATLAB, RF, controls and scientific
reproducibility reviewer. Inspect every code path, independently
derive the test expectations and execute available tests. Report
precise file/line, minimal reproduction, expected/actual, severity
and suggested patch. If MATLAB is unavailable explicitly say NOT RUN.
If fixes are needed, propose a separate review branch and PR, not
direct edits to main or a merge. No measured-link or flight-safe PASS.
