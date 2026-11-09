# Week8 - synthetic tracker dynamics and control

Authoritative disposition, 2026-11-09: **CLOSED / PASS for bounded synthetic scope**.
Owner explicitly approved merging PR83/84 and closing synthetic Week8.
See [owner decision](../reviews/OWNER_DECISION_20261109_WEEK08_CLOSURE.md).
PR83 merge cf8e4cc; PR84 merge4863b20. Criteria1-5 are evidenced in the
completion packet; criterion6 is now APPROVED. Human review NOT DONE where
absent, optional. Measured fitting BLOCKED, admitted observations0,
CP-L1-002 OPEN; Studio pin unchanged and new compatibility NOT RUN.

## Historical pre-closure checkpoint (superseded by decision above)

Current status: ACTIVE / PENDING; READY FOR OWNER DISPOSITION, 2026-11-09.
Scalar play, integration and frozen comparison implemented and validated.
See [completion packet](WEEK08_COMPLETION_PACKET.md) and
[experiment report](WEEK08_EXPERIMENT_REPORT.md). Owner closure remains separate.

## Historical startup checkpoint (superseded)

Status at startup: ACTIVE / PENDING; planning/inventory only.
Entry: Week7 CLOSED / PASS for bounded synthetic scope under
[owner decision](../reviews/OWNER_DECISION_20261109_WEEK07_CLOSURE.md).
Base: PR81 merge `51faab3ba8845b3fbc3670ba0c92b5560473e616`.
No Week8 code/execution or gate closure claimed by these records.

## Scope and existing baseline

Roadmap Week8: ideal/delayed/backlash tracker model. Reuse
advanceCommonTracker and simulateCommonTrackerLinks; existing code already
models independent pan/tilt rate limits, ideal actuator limit, event-time
latency, held commands and keyhole diagnostic behavior. Do not reimplement
those or label them newly completed Week8 work. Primary new increment:
an isolated, explicit, stateful backlash/play operator with no hardware I/O.

Use the [research contract](WEEK08_RESEARCH.md) before implementation. Preserve
the existing tracker/API as baseline; backlash width=0 must recover baseline
behavior. First prove scalar noncyclic semantics before integrating two axes.
Pan unwrapping/wrap, initialization, stop interactions and command timing need
explicit tests before shared-mount integration; do not wrap each scalar sample
and feed a discontinuity into the play operator.

## Work packages and balanced suggested roles (historical startup state)

| ID | Suggested role | Deliverable / current state |
| --- | --- | --- |
| W8-1 | A / Codex preparation | Existing tracker/API/test inventory and state contract - recorded |
| W8-2 | B / Codex preparation | Synthetic play equation, hand oracle and frozen scalar cases - recorded; execution TODO |
| W8-3 | A | Pure MATLAB scalar play step, explicit initialization/state, invalid-input tests - TODO |
| W8-4 | B | Separate arithmetic and deterministic replay audit, zero-width and reversal cases - TODO |
| W8-5 | A/B | Integrate only after scalar verification; pan unwrap, two axes, latency/output-grid invariance and per-link RF diagnostics - TODO |
| W8-6 | Owner; A/B optional | Completion review, bounded disposition and carried hardware limits - PENDING |

Roles are suggested responsibilities, not claims that students have done work.
Codex authorship is explicit; human review optional under the current preference.

## Exit criteria

1. Units, initialization, persistent state, full-width versus half-width and
   ordering of latency/rate limit/play/output are documented; every input is
   ASSUMED unless separately source-admitted. No hardware backlash estimate.
2. Scalar play operator and independent hand/Python oracle pass increasing,
   decreasing, reversal, zero-motion, boundary, zero-width and invalid cases;
   preserve all attempted cases and state transitions in reproducible export.
3. Zero backlash recovers existing tracker at declared timestamps. Multi-axis
   integration explicitly handles unwrapped pan and existing tilt stops and
   command arrivals; no output-grid-dependent extra latency or reset-per-row.
4. Compare ideal / finite-rate delayed / assumed-backlash responses on frozen
   trajectories; report pose errors and separate link losses without claiming
   hardware superiority, field stability or a tuned controller.
5. Actual clean-source full MATLAB and relevant Python suites pass, with
   commands, source/tree identity, counts, exit codes, repeat exports and hashes.
   AI review scope and NOT RUN items remain explicit.
6. Completion separates synthetic and physical applicability; owner closure
   is separate from tests. No automatic merge or fabricated student signoff.

Hardware acceleration, hard stops/cable wrap, motor calibration, encoder
noise, roll/polarization, prediction/LQE/video adaptation and actuation are
not silently introduced. CP-L1-002 OPEN; no new overhead policy. Measured fitting
BLOCKED, admitted observations0. Studio pin unchanged; compatibility later.
