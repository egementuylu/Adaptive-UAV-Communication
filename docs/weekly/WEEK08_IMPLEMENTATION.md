# Week8 implementation and reuse inventory

Authoritative disposition, 2026-11-09: **CLOSED / PASS for bounded synthetic scope**.
Owner explicitly approved merging PR83/84 and closing synthetic Week8.
See [owner decision](../reviews/OWNER_DECISION_20261109_WEEK08_CLOSURE.md).
PR83 merge cf8e4cc; PR84 merge4863b20. Criteria1-5 are evidenced in the
completion packet; criterion6 is now APPROVED. Human review NOT DONE where
absent, optional. Measured fitting BLOCKED, admitted observations0,
CP-L1-002 OPEN; Studio pin unchanged and new compatibility NOT RUN.

## Historical pre-closure checkpoint (superseded by decision above)

Current checkpoint, 2026-11-09: W8-3/4/5 implemented and tested by Codex AI.
- initializeScalarPlay / advanceScalarPlay: explicit finite scalar initialization
  and persistent projection state, direct endpoint validation.
- simulateCommonTrackerLinks: optional SLEW-only backlash, unwrapped motor/output
  pan diagnostics, rate/clamp before play, RF from output; omitted field preserves
  original API. No physical output stop/cable model.
- week08TrackerExperiment / export_week08_tracker: frozen48 scalar/1944 link rows,
  tracked clean-source checks, exclusive external outputs and source metadata.
- week08_tracker_audit.py: separate branch arithmetic, full input/state/RF replay
  and fail-closed schema/admission checks, including optimized Python.
- MATLAB158/Python174 PASS at published source0607ce1; repeats identical.

See WEEK08_EXPERIMENT_REPORT.md and WEEK08_COMPLETION_PACKET.md. Gate remains
ACTIVE / PENDING pending owner disposition; hardware/Studio compatibility NOT RUN.

## Historical startup inventory (superseded)

Status at startup: inventory DONE; new implementation NOT STARTED. Codex AI.

| Component | Reuse / current limitation |
| --- | --- |
| src/tracker/advanceCommonTracker.m | Cyclic shortest-path pan, bounded tilt and rates; no play state or unwrapped motor/output split |
| src/tracker/simulateCommonTrackerLinks.m | Event-time command arrival and held-command simulation, common pose and independent link RF outputs; no backlash |
| tests/unit/test_shared_tracker.m | Wrap, limits, rates, orientation and invalid-input baselines |
| tests/integration/test_shared_tracker_links.m | Delay, arrival-grid invariance, distinct links, keyhole diagnostic behavior and video-pattern isolation |
| CP-L1-002 records | Physical overhead/cable/mechanics policy still OPEN; do not imply closure by a scalar play test |

First code task: add isolated scalar play implementation and tests from
WEEK08_RESEARCH.md. Keep existing simulator behavior unchanged until the
stateful primitive is actually validated. Later integration must expose
motor-side versus output-side state, retain state across event segments,
define initial conditions and unwrapped pan, and verify width0 equivalence.
No direct servo control or physical calibration.
