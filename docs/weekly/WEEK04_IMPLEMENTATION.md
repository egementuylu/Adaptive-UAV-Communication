# Week 04 — Conditional implementation task sheet

Current status (2026-11-07): superseded by [WEEK04_REVIEW.md](WEEK04_REVIEW.md). Statements below are historical checkpoints; actual MATLAB evidence and the latest gate status are in that review.

Status: **AI-FIRST L0 PROTOTYPE** (feature branch); MATLAB execution and
human model review PENDING. Week 3 user-directed transition remains preserved.

## Decision
The owner adopted accelerated AI-assisted implementation on 2026-11-06.
See [AI-FIRST_FAST_TRACK](../project/AI_FIRST_FAST_TRACK.md) and
[TWO_STUDENT_AI_WORKFLOW](../workflows/TWO_STUDENT_AI_WORKFLOW.md).
This supersedes the former tutorial-before-code timing for **synthetic
prototyping only**; merge, model freeze, calibration and hardware deployment
still require recorded evidence and appropriate human technical review.

## Prototype files
- src/rf/freeSpacePathLoss.m: SI-c P.525-5 analytical free-space loss.
- src/rf/freeSpaceLinkBudget.m: mandatory component inputs; missing receiver
  threshold gives unavailable margin, not an invented sensitivity.
- src/rf/geodeticRfBaseline.m: WGS84-to-az/el/range-to-budget wrapper.
- tests/unit/test_rf_baseline.m: independent reference and domain tests.
- tests/integration/test_geo_rf_slice.m: synthetic vertical geometry and
  separate telemetry/video frequencies.
- experiments/demo_week04_l0.m: explicitly ASSUMED test-only scenario.

## Reproduce in MATLAB from repository root
    startupProject
    r1 = runtests('tests/unit/test_rf_baseline.m');
    r2 = runtests('tests/integration/test_geo_rf_slice.m');
    assertSuccess(r1); assertSuccess(r2);
    run('experiments/demo_week04_l0.m')

No assistant-side MATLAB execution, CI PASS, measured hardware budget or
full-system model approval is asserted. Keep test outcomes PENDING until run.

## Handoff
Student A: API/geometry/telemetry integration owner (GPT + Claude).
Student B: independent numerical validation, video inputs and test evidence
(Claude). Human review and correct hardware-specific manifests precede merge.

