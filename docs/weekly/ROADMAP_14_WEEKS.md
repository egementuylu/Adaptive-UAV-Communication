# 14-Week Simulation and Modelling Roadmap

Responsibility target: Student A ~50%, Student B ~50%.

| Week | Primary objective | Core deliverable |
|---|---|---|
| 1 | Repository, source/provenance discipline, environment audit, dB fundamentals | Reproducible project foundation |
| 2 | Pure 3D UAV-GCS geometry, NED/ENU, azimuth/elevation | Geometry library + unit tests |
| 3 | RFD868x measured baseline + common time-series schema | Clean-vs-competition baseline + normalized dataset structure |
| 4 | RF link-budget engine + uncertainty bookkeeping | 868/900 MHz and 5 GHz analytical baselines |
| 5 | Air-to-ground channel-model selection | FSPL -> CI/log-distance + shadowing baseline; optional higher-complexity candidates |
| 6 | Calibration versus held-out validation | Fitted model + RMSE/MAE validation package |
| 7 | 3D antenna patterns, orientation, boresight offsets and common pointing | Link-specific gain-vs-pointing-error models |
| 8 | Tracker dynamics and control | Ideal/delayed/backlash tracker model |
| 9 | Position age, GPS uncertainty and prediction | No-prediction vs constant-velocity vs Kalman benchmark |
| 10 | Telemetry continuity and multi-metric LQE | Filtering + normalization + composite LQE + hysteresis evaluation |
| 11 | Competition video/network baseline + capacity estimator | Fixed 3 Mbps baseline + link-capacity/video-budget model |
| 12 | Bitrate-first adaptive video and QoE | Fixed-vs-adaptive comparison; optional flight-state predictors |
| 13 | Monte Carlo, uncertainty, sensitivity and interaction analysis | Robustness + telemetry/tracker/video interaction study |
| 14 | Multi-fidelity integrated digital twin | Reproducible calibrated and validated final simulation system |

Week gates remain evidence-based under `PROJECT_RULES.md`. Week 1 passed on
2026-10-07, Week 2 on 2026-10-20; Week 3 was owner-closed on 2026-11-03 with
carry-forward. Week 4 is CLOSED / PASS for synthetic analytical software per
WEEK04_REVIEW.md. Week 5 is CLOSED / OWNER-DIRECTED on 2026-11-09 for synthetic
software and data QA only, with explicit carry-forward in
`docs/reviews/OWNER_DECISION_20261109_WEEK05_CLOSURE.md`. This does not establish
model freeze, measured calibration, hardware performance or Student A/B review.
Measured fitting remains BLOCKED and CP-L1-002 OPEN. Week6 is CLOSED /
OWNER-DIRECTED on 2026-11-09 for synthetic software, experiments and quality
verification per WEEK06_REVIEW.md and
`docs/reviews/OWNER_DECISION_20261109_WEEK06_CLOSURE.md`. Physical model freeze,
measured calibration and hardware performance are not established. Human
reviews are optional by explicit owner amendment; their absence is not a
progress blocker and no review is invented. Remaining scientific prerequisites
carry forward independently of that preference. Historical Week7 startup was ACTIVE / PENDING under
[WEEK07_PLAN](WEEK07_PLAN.md): existing antenna inventory and predeclared static
orientation design and sweep/export are implemented and tested. Week7 is now
CLOSED / PASS for bounded synthetic software by the explicit
[owner decision](../reviews/OWNER_DECISION_20261109_WEEK07_CLOSURE.md),
following PR81 merge51faab3 and the [completion packet](WEEK07_COMPLETION_PACKET.md).
Hardware-pattern validation is not established. Week8 is CLOSED / PASS for bounded synthetic scope under
[WEEK08_PLAN](WEEK08_PLAN.md); scalar play, event-time tracker integration and
frozen comparison are implemented and validated (MATLAB158/Python174 PASS).
See [completion packet](WEEK08_COMPLETION_PACKET.md): owner-approved closure recorded in
[Week8 decision](../reviews/OWNER_DECISION_20261109_WEEK08_CLOSURE.md).
No hardware applicability claimed. That Week8 closure did not start Week9.
Week9 is now CLOSED / PASS for bounded synthetic scope under
[WEEK09_PLAN](WEEK09_PLAN.md): hold/CV/Kalman and the frozen common-input
tracker/RF comparison are implemented and validated (MATLAB174/Python194 PASS).
See [completion packet](WEEK09_COMPLETION_PACKET.md) and
[explicit owner closure](../reviews/OWNER_DECISION_20261109_WEEK09_CLOSURE.md).
No physical applicability claimed; Week10 not started by this closure.
PR88 merged4611e24 addresses the combined Claude review's medium gaps; its
MATLAB160/Python178 validation remains entry evidence. Corrected-head Claude
follow-up is prepared, NOT RUN.

Week10 is now ACTIVE/PENDING under [WEEK10_PLAN](WEEK10_PLAN.md),following
mergedPR96 correction of Week9 Claude findings at1e9d6a5. Metric inventory and
first receipt-continuity component validated(MATLAB181/Python197),see
[report](WEEK10_CONTINUITY_REPORT.md). Filtering/normalization/composite/
hysteresis/full LQE benchmark still pending. No Week10 gate PASS,measured
calibration,predictor selection or new Studio compatibility claimed.
Corrected-head Week9 Claude follow-up NOT RUN.

Week10 pipeline and frozen comparison now executed (source7347c09,
MATLAB188/Python203 PASS). Earlier startup/pending stages above are historical.
See [report](WEEK10_LQE_REPORT.md) and [completion packet](WEEK10_COMPLETION_PACKET.md).
Current status CLOSED/PASS only for bounded synthetic scope,per
[distinct owner decision](../reviews/OWNER_DECISION_20261110_WEEK10_CLOSURE.md).
PR99 mergedf21b445;earlier owner-pending notes historical. Synthetic rule
conformance is not calibrated radio accuracy;Week11 not started here.

## Current Week11 startup (2026-11-10)

Week10 bounded closure retained after [audit](WEEK10_CLOSURE_AUDIT.md),including PR101 remediation. Earlier Week11-not-started snapshots above are historical. Week11 ACTIVE/PENDING under [plan](WEEK11_PLAN.md): fixed3Mbps baseline and explicit capacity/video budget; estimator and queue experiment pending. Week12 bitrate adaptation not started.

Week11 capacity/queue stage now executed: [report](WEEK11_CAPACITY_QUEUE_REPORT.md),MATLAB203/Python209 and repeated all-field audit PASS for synthetic scope. Earlier pending implementation text is historical. Week11 remains ACTIVE/PENDING until separate owner closure;Week12 not started.

## Current Week11 closure (2026-11-10)

Week11 CLOSED/PASS ONLY for bounded synthetic baseline,probe estimator,budget and discrete queue experiment,by [owner decision](../reviews/OWNER_DECISION_20261110_WEEK11_CLOSURE.md). All earlier ACTIVE/PENDING snapshots are historical. See [completion packet](WEEK11_COMPLETION_PACKET.md). Physical calibration/fitting BLOCKED,actual camera/network performance unverified;Week12 remains NOT STARTED.

## Current Week12 startup (2026-11-10)

Earlier NOT STARTED snapshots are historical. Week12 ACTIVE/PENDING under
[plan](WEEK12_PLAN.md),following [entry audit](WEEK11_TO_WEEK12_AUDIT.md).
Pure bitrate-only recommendation startup tested at e983fdb (MATLAB207/Python209
PASS). Causal adapter/full fixed-adaptive benchmark/reference and actual QoE
remain pending (#108/#109). No physical calibration,encoder deployment or
Week12 closure inferred;Studio integration conditional on a real consumer.

## Current Week12 closure (2026-11-24)

Week12 CLOSED / PASS for the bounded synthetic scope (adapter, exact queue
reference, fixed-vs-adaptive comparison, QoE NOT RUN) on owner merge; see the
[completion packet](WEEK12_COMPLETION_PACKET.md). Earlier Week12 snapshots
above are historical. Week13 starts next with a change proposal for the
2026-11-16 review recommendations K3 and K4.

## Current Week13 closure (2026-11-25)

Week13 CLOSED / PASS for the bounded simulated interaction study of CP W13 001
on owner merge: 120 cells × 200 runs on the B0/B1 trajectories, audit PASS;
see the [result](WEEK13_RESULT.md) and [completion packet](WEEK13_COMPLETION_PACKET.md).
The adaptive policy was not exercised (no capacity shortfall under the
ASSUMED 30 dB cap). Week14 (integrated digital twin) starts next.

## Current Week14 closure (2026-11-25)

Week14 CLOSED / PASS for the bounded simulated scope (owner option A: the
integrated twin in one command, 8 frozen scenarios, audit PASS) on owner merge;
see the [result](WEEK14_RESULT.md) and [completion packet](WEEK14_COMPLETION_PACKET.md).
"Calibrated" in the Week14 row above is NOT established: approved measurements
0, measured fitting BLOCKED. Not done: Simulink tracker axis, paper-figure
script, closed-loop outage (owner did not select them for Week14).
The twin was later extended to V2 (13 scenarios, CP W14 002) and V3
(16 scenarios, CP W14 003) and, after the 14-week plan, to V4 (three
corrected inputs, CP TWIN 004 Stage 1), V5 (two-ray + fading, Stage 2a–2c), V6 (closed telemetry loop, item 2d) V7 (LQE-driven bitrate controller, item 2e) V7.1 (its LQE gate on BAD only) and V7.2 (LiteBeam floor 17 dB from its datasheet plots, video queueing delay), V7.3 (calmer hand, wrong-aircraft spells, CP TWIN 005) and V7.4 (V7.3 plus one demonstration spell), all 2026-11-26; V7.4 is the default.
CP TWIN 004 Stage 3 (relative RSSI slope per RFD868x flight, FITTED (RFD868x),
never transferred to the RFD900x) is reported in
[STAGE3_RSSI_SLOPE_RESULT.md](STAGE3_RSSI_SLOPE_RESULT.md): the sign is right,
distance explains 3–19 % of the variance, no stable exponent.
Known model limits found on 2026-11-25 are listed in the WEEK14_RESULT
"Limitations" section.

## Issue status (2026-11-26)

Issue #108 (Week12 adapter) is CLOSED: delivered by PR #110/#112/#113, Week12
CLOSED / PASS for the bounded synthetic scope. Issue #33 (CP-L1-002) is
CLOSED: the 80° pan-hold from twin V4 ([decision](../reviews/OWNER_DECISION_20261126_TWIN_004.md));
the tracker's mechanical envelope stays ASSUMED and no physical controller was
tested. Issue #109 (physical video capacity, codec, QoE) stays OPEN with
approved measurements 0. The "CP-L1-002 OPEN" lines above are historical.
