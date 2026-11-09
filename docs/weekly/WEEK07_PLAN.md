# Week 7 - 3D antenna orientation and common pointing

Current authoritative status: CLOSED / PASS, bounded synthetic scope,
2026-11-09, under ../reviews/OWNER_DECISION_20261109_WEEK07_CLOSURE.md.
Explicit owner disposition completes criterion6. Measured fitting BLOCKED,
admitted measurements0, CP-L1-002 OPEN. Earlier checkpoints below are historical.

## Historical pre-closure readiness checkpoint (superseded)

At this checkpoint, synthetic criteria1-5 were verified and criterion6 was
pending. Criterion6 is now approved by the owner decision above. See
[completion packet](WEEK07_COMPLETION_PACKET.md).

Current increment: sweep/export and arithmetic audit executed; see
WEEK07_EXPERIMENT_REPORT.md. The startup-state table below is historical;
W7-3/W7-4 are now implemented and tested, gate disposition was still pending at that historical checkpoint.

Historical startup status: ACTIVE / PENDING, 2026-11-09. This startup is documentation, baseline
verification and experiment design; it does not pass Week7 or claim a new
antenna implementation. Base main: `350c7ecea3f1af536c05607116e6f34e1a6cd1c4`.

## Entry disposition

Week5 was CLOSED / OWNER-DIRECTED by PR69. Week6 was CLOSED /
OWNER-DIRECTED by PR78, merge `350c7ec`, for bounded synthetic software,
experiments and quality verification. It is not blanket scientific PASS.
See [transition audit](WEEK06_TO_WEEK07_AUDIT.md) and the
[approved decision](../reviews/OWNER_DECISION_20261109_WEEK06_CLOSURE.md).
Human reviews/explanations/reruns are optional; absent work is NOT DONE.

## Scope

Follow roadmap Week7: link-specific gain versus 3D pointing error, rigid
mount-local boresight offsets, orientation conventions and shared mechanical
pointing. Extend `assumedDirectionalGain` and the existing shared-mount
interfaces where evidence justifies it; do not duplicate scientific models
in Studio. Begin with explicitly ASSUMED synthetic patterns, separate
telemetry/video identities, static geometry and per-link output.

Measured fitting remains BLOCKED, `fittingAuthorized=false`, admitted
observations=0, CP-L1-002 OPEN. No physical model freeze or winner from Week6.
Hardware-pattern admission needs exact hardware/band/configuration,
reference planes, orientation, source and uncertainty evidence. Missing
hardware patterns block hardware applicability, not synthetic exploration.
Tracker dynamics/control is Week8; prediction, LQE, bitrate and hardware
actuation are outside this increment. Keep the Studio science pin unchanged.

## Work packages

| ID | Suggested role | Deliverable | Startup state |
| --- | --- | --- | --- |
| W7-1 | Student A / AI preparation | Existing antenna/API/test inventory and coordinate contract | DONE in implementation record |
| W7-2 | Student B / AI preparation | Predeclared static sweep and numerical oracles | DESIGN RECORDED; execution pending |
| W7-3 | Student A | Reproducible MATLAB sweep/export using existing gain function | TODO |
| W7-4 | Student B | Separate arithmetic audit, failure/edge cases, per-link comparison | TODO |
| W7-5 | A/B optional; owner disposition separate | Evidence, applicability limits and completion review | PENDING |
| W7-S | Studio follow-up | Separate compatibility/pin PR if justified by new scientific interface | DEFERRED; pin held |

Roles are suggested balanced ownership, not claims of student participation.
Codex AI authored this startup; no student acceptance is fabricated.

## Exit criteria for synthetic Week7 scope

1. Equations, axes, angular units, offset order, link identities and all
   pattern parameters/provenance are explicit. No measured-pattern claim.
2. Static 3D sweep artifact reports each link's gain, attenuation, local
   angular errors and angular separation. Preserve design/source identity,
   inputs and all attempted cases; deterministic repeat comparison required.
3. Analytical boresight, half-power, wrap, high-elevation, exact vertical,
   offset and attenuation-cap checks pass; malformed/nonfinite inputs fail
   according to the declared API. Separate oracle implementation documented.
4. A shared pose produces two independent gains; changing video pattern
   cannot silently change telemetry gain. Existing zero-offset pointing is
   only a baseline; any common-pointing optimization needs a predeclared
   objective and constraints in a later increment, with no automatic policy
   approval or CP-L1-002 closure.
5. Actual clean-source MATLAB suite and relevant Python audits pass with
   release, commands, counts, exit codes and evidence hashes. CI scope and
   NOT RUN items remain explicit. Test source alone is insufficient.
6. Completion review gives separate synthetic and hardware dispositions;
   explicit owner closure is distinct from tests. Optional human review
   cannot become an invented mandatory blocker. No automatic merge.

Hardware calibration, approved measurements, measured antenna patterns and
actuation stay unavailable until their own evidence/admission conditions
are met. A synthetic Week7 PASS would not waive them.
