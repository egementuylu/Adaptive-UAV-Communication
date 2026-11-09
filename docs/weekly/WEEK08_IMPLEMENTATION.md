# Week8 implementation inventory

Status: inventory DONE; new Week8 implementation NOT STARTED. Codex AI.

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
