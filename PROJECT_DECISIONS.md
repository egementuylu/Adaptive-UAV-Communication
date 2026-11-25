# Frozen Project Decisions

Status: Week 1 initial freeze.

## Current disposition index (2026-11-10)

The Week1 status above describes the original architecture freeze, not current
weekly progress. This index links existing approved decisions; it introduces
no new architecture, policy, review approval or numerical parameter.

- [Week6 owner amendment](docs/reviews/OWNER_DECISION_20261109_WEEK06_CLOSURE.md):
  human/Student reviews are optional; absent reviews stay NOT DONE. Actual
  validation, provenance and explicit owner closure remain separate.
- [Week7 closure](docs/reviews/OWNER_DECISION_20261109_WEEK07_CLOSURE.md) and
  [Week8 closure](docs/reviews/OWNER_DECISION_20261109_WEEK08_CLOSURE.md):
  CLOSED / PASS for bounded synthetic scope only. Week8 implementation PR84,
  closure PR85; measured fitting BLOCKED, accepted measurements0,
  CP-L1-002 OPEN, hardware applicability not established.
- [Week8 closure audit](docs/weekly/WEEK08_CLOSURE_AUDIT.md) records source/CI
  evidence and carried prerequisites. Studio pin unchanged; new compatibility
  NOT RUN. That audit's Week9-not-started snapshot is historical.
- [Week9 closure](docs/reviews/OWNER_DECISION_20261109_WEEK09_CLOSURE.md):
  CLOSED/PASS for bounded synthetic causal hold/CV/Kalman and frozen D-014
  comparison, PR94 merge23d5a6f. MATLAB174/Python194 and full replay/repeat
  evidence in [completion packet](docs/weekly/WEEK09_COMPLETION_PACKET.md).
  Measured fitting BLOCKED,measurements0,hardware applicability unestablished,
  CP-L1-002 OPEN,Studio pin unchanged/new compatibility NOT RUN. No Week10 start.

- [Week10 closure](docs/reviews/OWNER_DECISION_20261110_WEEK10_CLOSURE.md):
  CLOSED/PASS for bounded synthetic continuity/filter/normalization/composite/
  hysteresis and frozen response comparison;PR99 mergef21b445. Actual
  MATLAB188/Python203 and replay/repeat evidence in
  [completion packet](docs/weekly/WEEK10_COMPLETION_PACKET.md). No empirical
  physical-quality calibration,measured fitting,policy or new Studio
  compatibility;existing blockers retained. No Week11 start.

## D-001 — Project title
**Adaptive UAV Communication and Antenna Tracking System**

## D-002 — Simulation-first scope
The current graduation-project phase is completed without requiring physical implementation. Mathematical analysis, modelling, simulation, measured-baseline analysis and digital-twin integration are the primary deliverables.

## D-003 — Historical telemetry baseline
Historical competition/test telemetry uses **RFD868x**.

Canonical comparison pair:
- `00000030.BIN`: controlled / relatively clean RF test
- `00000143.BIN`: competition flight in dense RF environment

## D-004 — Proposed telemetry system
The proposed architecture uses **RFD900x**. It is not yet physically tested.

## D-005 — Common tracker
Ground station uses one common pan/tilt platform carrying:
- a 900 MHz directional Yagi
- LiteBeam 5AC

## D-006 — Tracking strategy
Research progression:
GPS coarse pointing -> filtering/prediction -> RF/link-metric fine tracking.

## D-007 — Video baseline
Competition-used GStreamer concept:
720p30 H.264, target ~3 Mbps, I-frame period 15, MPEG-TS/UDP multicast.

## D-008 — Competition video compatibility
Operational field requirement: server-side video must be playable/decodable by VLC / FFplay.

## D-009 — LTE
LTE is excluded from the final project architecture.

## D-010 — Primary tools
MATLAB + Simulink are primary. Fusion 360 is secondary.

## D-011 — EIRP remains hand-calculation only in Week 1
2026-09-28 — EIRP (`Ptx_dBm − Lfeed_dB + Gant_dBi`) remains hand-calculation only in Week 1 (20 dBm − 2 dB + 6 dBi = 24 dBm, synthetic). No EIRP, antenna-gain, or link-budget code will be implemented until the RF link-budget module is formally opened. `test_units.m` is limited to ratio↔dB, mW↔dBm, and input-domain checks. Decision owner: Technical Architect.

## D-012 — Cross-layer research focus
2026-10-06 — The project will evaluate a measured-data-calibrated, multi-link UAV communication digital twin that couples a common antenna tracker, telemetry link-quality estimation and adaptive video control under fixed RF-channel constraints.

The primary research value is the interaction between the 900 MHz telemetry link, 5 GHz video link, common tracker, link-quality estimation and adaptive video policy. The project does not depend on claiming a novel antenna tracker, a novel Kalman filter or a novel DRL algorithm.

## D-013 — Position age is a first-class tracker metric
Tracker input freshness will be represented explicitly as:

`position_age = t_now - t_position`

Nominal GNSS rate, configured MAVLink stream rate and actual age of the most recently usable position are treated as different quantities.

Position age may later be related to LOS angular rate, prediction uncertainty and pointing error. No fixed numerical relationship is frozen yet.

## D-014 — Prediction benchmark
Week 9 prediction evaluation will compare:

`No Prediction -> Constant-Velocity Prediction -> Kalman Prediction`

Constant-velocity prediction is the engineering baseline before a Kalman estimator is justified.

Week 2 remains a pure geometry module:

`position_GS + position_UAV -> azimuth + elevation`

Prediction must wrap around the geometry module later rather than being implemented inside Week 2 geometry code.

## D-015 — Link-specific pointing and antenna models
The common tracker provides one mechanical pan/tilt orientation, but the 900 MHz Yagi and 5 GHz LiteBeam are not assumed to have perfectly identical electrical/mechanical boresights.

Future antenna modelling therefore supports link-specific calibration offsets and patterns:

- 900 MHz azimuth/elevation boresight offsets
- 5 GHz azimuth/elevation boresight offsets
- link-specific gain versus pointing error
- 3D antenna-pattern and orientation effects where supported by evidence

No calibration-offset numerical values are assumed until measured or otherwise justified.

## D-016 — LQE methodology
The first Link Quality Estimator will be transparent and multi-metric rather than ML-first.

The intended processing chain is:

`raw metrics -> validation/decoding -> time filtering -> normalization -> composite LQE -> hysteresis -> state`

Evaluation will consider accuracy, reactivity, stability and efficiency.

Raw radio fields and decoded physical values must remain distinguishable. Cumulative counters such as `rxerrors` and `fixed` must not be treated directly as instantaneous rates.

## D-017 - Adaptive-video baseline

The first adaptive-video controller changes bitrate only.

The 900 MHz telemetry link and the 5 GHz video link are physically separate RF links and must not be treated as one shared capacity pool.

The intended 5 GHz video-control chain is:

`5 GHz link metrics -> LQE_V -> C_5G estimate -> video budget -> encoder bitrate action`

The 900 MHz telemetry chain provides a separate system-safety input:

`900 MHz telemetry metrics -> LQE_T -> telemetry-continuity / policy constraint`

Telemetry/control continuity has higher priority at the system-policy level, but 900 MHz telemetry bitrate is not subtracted from 5 GHz video-link capacity unless a future architecture explicitly multiplexes both traffic classes onto the same transport.

The first policy should support fast bitrate decrease under degradation and slower recovery after link improvement.

GOP, FPS, resolution and other encoder controls remain later extensions and must be justified independently.

## D-018 — Multi-fidelity digital-twin strategy
MATLAB/Simulink remains the primary scientific environment.

Model fidelity progresses approximately as:

- L0: analytical baseline / scalar gains / FSPL
- L1: measurement-calibrated propagation model
- L2: 3D antenna pattern, orientation and pointing effects
- L3: optional high-fidelity reference model using CST, Sionna or equivalent tools

L3 tools are reference/validation tools and do not replace the primary MATLAB digital twin.

LabVIEW is not a core project dependency.
## Change control
Major architecture changes require a written change proposal and approval before merge.

## Week11 startup authorization (2026-11-10)

Current owner request to inspect Week10 and proceed authorizes the [Week11 plan](docs/weekly/WEEK11_PLAN.md),branch,initial necessary changes and PR. Existing Week10 bounded closure remains per [audit](docs/weekly/WEEK10_CLOSURE_AUDIT.md). No Week11 closure,CP-LQE-001 acceptance or Week12 implementation inferred. Architecture D-007/D-008/D-017 unchanged.

## Week11 bounded closure (2026-11-10)

[Owner decision](docs/reviews/OWNER_DECISION_20261110_WEEK11_CLOSURE.md) records exact conditional instruction and satisfied criteria. Week11 CLOSED/PASS for bounded synthetic service probe,budget and fixed3Mbps discrete queue/software verification. Physical calibration/camera/network evidence and CP-L1-002/CP-LQE-001 limits carry forward. No Week12 start or physical/policy approval.

## Week12 startup authorization (2026-11-10)

Current owner request explicitly opens Week12 planning/first necessary changes,
tests and PR after both-repository audit and complete issue triage. See
[plan](docs/weekly/WEEK12_PLAN.md). D-017 retained: bitrate-only,fast decrease,
slow recovery,separate RF links. Startup is isolated synthetic recommendation;
no physical control,measured admission,CP-L1-002/CP-LQE-001 acceptance or Week12
closure. Existing Week11 closure remains unchanged;full experiment tracked #108.

## Open question K2: 868 vs 900 MHz telemetry (2026-11-24)

Recorded on the owner's instruction after the 2026-11-16 project review. The
repository has no written technical rationale for moving from the measured
RFD868x to the proposed RFD900x, and the legality of 902–928 MHz operation in
Turkey (BTK short-range device technical criteria, overlap with GSM-900) and
the 30 dBm 868 MHz setting are TO_BE_VERIFIED. D-004 is NOT changed. Until the
owner decides, every RFD900x result stays SIMULATED / DATASHEET-BASED and the
historical RFD868x data cannot calibrate it.

## Week13 proposal (2026-11-24)

[CP W13 001](docs/architecture/CHANGE_PROPOSAL_W13_001.md) proposes the review's
K3 (datasheet antenna parameters) and K4 (end-to-end telemetry → tracker →
video interaction study with Monte Carlo). ACCEPTED by the owner on
2026-11-24 with capacity option A (modulation table) and real B0/B1
trajectories; Week13 implements it.

## Week13 closure (2026-11-25)

Week13 CLOSED / PASS for the bounded simulated scope on owner merge
([decision](docs/reviews/OWNER_DECISION_20261125_WEEK13_CLOSURE.md)). Recorded
deviations: 200 runs per cell; window start on the last stored sample at or
before the rule's start (B1's two windows coincide); audit SE tolerance scaled
by the metric. Not decided: the 30 dB cap, closed-loop outage, adaptive
benefit (not exercised).

## Week14 scope and closure (2026-11-25)

Owner chose option A only: one command for the integrated twin. Design
W14-TWIN-V1 frozen before output; CLOSED / PASS for the bounded simulated
scope on owner merge ([decision](docs/reviews/OWNER_DECISION_20261125_WEEK14_CLOSURE.md)).
Owner preferences recorded for a later tracker-axis model: plain Simulink,
ASSUMED parameter ranges. Open: Simulink axis model, paper figures,
closed-loop outage and the 30 dB cap, the W10 LQE normalisation range for the
5 GHz link (Week14 finding 2), K2 (868 vs 900 MHz).

## Post-plan work: CP TWIN 004 and proposal statuses (2026-11-26)

([decision](docs/reviews/OWNER_DECISION_20261126_TWIN_004.md)). The repository
is the owner's personal development copy; a jury version may follow later.
[CP TWIN 004](docs/architecture/CHANGE_PROPOSAL_TWIN_004.md) ACCEPTED in all
three stages: Stage 1 (1 spatial stream, datasheet Yagi floor with sweep,
keyhole pan-hold from 80° = tilt limit) as design W14-TWIN-V4; Stage 2
(two-ray, Rician fading, stress sweep, closed telemetry loop, LQE-driven
adapter, realising CP LQE 001) in later designs; Stage 3 a relative-only RSSI
slope/scatter fit per RFD868x flight, labelled FITTED (RFD868x), never
transferred to RFD900x (every other fitting stays blocked, RSSI→dBm stays
NOT_ESTABLISHED). CP-L1-001 and CP W14 003 ACCEPTED. CP-L1-002 CLOSED by the
80° pan-hold from V4. K2 stays open.
