# Week11 competition video baseline and capacity budget

2026-11-10: CLOSED / PASS for bounded synthetic scope under
[owner decision](../reviews/OWNER_DECISION_20261110_WEEK11_CLOSURE.md).
All six exit criteria are satisfied within declared software/fixture limits;
see [completion packet](WEEK11_COMPLETION_PACKET.md). Startup stages below
are historical. Physical calibration/network/camera limitations carry forward.
Entry audit: [Week10 audit](WEEK10_CLOSURE_AUDIT.md).
Scope comes from [roadmap](ROADMAP_14_WEEKS.md) Week11, D-007/D-008/D-017,
P-001 through P-006 and [video assessment](../video/VIDEO_LINK_ASSESSMENT.md).

Baseline: USER_RECORDED 1280x720,30fps,H.264,target3000000bit/s,GOP15,
MPEG-TS/UDP multicast; target is not observed encoder or network throughput.
VLC/FFplay interoperability is an operational requirement, not a new test PASS.
MATLAB owns scientific models/config/experiments/tests; Studio owns adapters,
UI/package and a separate reviewed science pin. No Studio PR required for this
isolated slice: no adapter or output schema currently consumes the new function.

| Work | Suggested lead | Deliverable |
|---|---|---|
| W11-1 | B | Competition pipeline/source inventory, bitrate/overhead accounting, missing hardware/network evidence |
| W11-2 | A | Capacity input/estimator contract, units/validity/freshness/provenance; no synthetic-LQE-to-Mbps calibration |
| W11-3 | B | Pure fixed-target video budget and later fixed-rate finite-queue model; no encoder action |
| W11-4 | A | Separately written arithmetic/replay and invalid-input/conservation/causality challenges |
| W11-5 | A+B | Precommitted synthetic capacity experiment, full exports/repeat tests and limitations report |
| W11-6 | Owner | Distinct final disposition after measurable criteria below |

Approximately equal A/B workload; suggested assignments are not performed work
or signatures. Human independent review optional under existing owner amendment;
actual READ/RUN/NOT RUN and author identity must always be recorded.

Exit criteria (current disposition in WEEK11_REVIEW.md):
1. Baseline/source/unknown inventory distinguishes encoder target, mux/network
   demand, service capacity and application goodput; unknown TX/antenna/feed,
   encoder platform, multicast,10MHz thresholds and measurements stay unknown.
2. Capacity interface explicitly defines transport accounting boundary, clock,
   age, units, validity and provenance. Any estimator mapping is predeclared and
   evaluated against independent held-out synthetic truth; physical estimation
   remains unavailable without admitted measurements. A capacity trace supplied
   by a caller is an input, not an implemented RF capacity estimator.
3. Pure fixed-target budget handles equality,zero/unknown capacity and missing
   overhead without assuming zero overhead; units/invalid/overflow tests pass.
   No telemetry bandwidth subtraction; no Week10 LQE score used as capacity.
4. Before scoring, freeze fixed-rate network experiment cases (healthy,
   bottleneck,outage,recovery,missing/stale),time grids,queue/service/drop order,
   buffer/initial conditions,metrics,parameters/provenance and tolerances.
   Report finite-buffer conservation,delay/censoring and overload duration;
   no overload ratio presented as measured packet loss or playable-video QoE.
5. Clean full MATLAB and relevant Python suites PASS; independent all-row and
   summary replay,causal/future/grid/isolation/negative cases,two identical
   exports,source identity,complete per-test/log/hash manifests.
6. Report scope/tradeoffs/physical limits and actual review status. Document
   VLC/FFplay/codec test evidence if available,otherwise explicitly NOT RUN.
   Separate owner closure required; no unconditional Week11 PASS.

Historical startup slice: [frozen budget contract](WEEK11_BUDGET_DESIGN.md).
Capacity estimator,queue experiment and final report are now completed for
bounded synthetic scope;earlier pending descriptions are historical.
No bitrate adaptation/encoder commands,QoE ranking,flight/policy action,ML or
Week12 implementation. CP-L1-002 OPEN; CP-LQE-001 PROPOSED/NOT ACCEPTED/NOT
IMPLEMENTED; real counter ingestion blocked pending aggregation/reset decision.
Measurements0,measured fitting BLOCKED,physical applicability NOT_ESTABLISHED.

## Current implementation stage

Earlier budget-only status is historical. Capacity probe/queue design and test plan now frozen in [design](WEEK11_CAPACITY_QUEUE_DESIGN.md). The first synthetic saturated-probe estimator and fixed queue are implemented;actual clean-source evidence/report determines completion,not file presence. Gate is now CLOSED/PASS for bounded synthetic scope by the linked owner decision. Owner-confirmed settings/video evidence is [registered separately](../video/WEEK11_PHYSICAL_INPUTS.md);its configured TX/gain/loss entries do not establish physical RF calibration.
