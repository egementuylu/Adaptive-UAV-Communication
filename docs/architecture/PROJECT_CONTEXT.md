# Project Context

## Verified progress and evidence boundaries (2026-11-10)

Week8 is CLOSED / PASS **only for bounded synthetic software** under the
[explicit owner decision](../reviews/OWNER_DECISION_20261109_WEEK08_CLOSURE.md)
and [completion packet](../weekly/WEEK08_COMPLETION_PACKET.md).
Communication PR84 supplied scalar play and event-time tracker validation;
PR85 recorded closure. Actual tested source0607ce1 has MATLAB158/Python174
archived PASS; the original Week8 closure changes were documentation/evidence.
Later Week9 scientific execution is indexed separately below.

Measured fitting remains BLOCKED, accepted measurements0, physical antenna
patterns/backlash applicability NOT_ESTABLISHED and CP-L1-002 OPEN.
Studio main5ad2b49 pins sciencec88e9bd; Week7/8/9 science is not integrated or
compatibility-tested there. A Studio pin PR is conditional on a separately
scoped integration and actual compatibility evidence, not a Week8 exit criterion.
Week9 is now CLOSED/PASS for bounded synthetic hold/CV/Kalman and the frozen
common-input tracker/RF comparison under D-014, per
[explicit owner decision](../reviews/OWNER_DECISION_20261109_WEEK09_CLOSURE.md).
PR94 merged23d5a6f; actual sourcec917734 MATLAB174/Python194 PASS, all-row/
summary/repeat/hash evidence in [completion packet](../weekly/WEEK09_COMPLETION_PACKET.md).
This is not calibrated GNSS/hardware/policy or new Studio compatibility.
That Week9 closure did not itself start Week10. Week10 is now CLOSED/PASS for
bounded synthetic scope by [owner decision](../reviews/OWNER_DECISION_20261110_WEEK10_CLOSURE.md)
under [plan](../weekly/WEEK10_PLAN.md),after mergedPR96 Claude corrections.
Initial receipt-freshness component validated(MATLAB181/Python197);full frozen
synthetic LQE pipeline/comparison now validated(MATLAB188/Python203),see
[completion packet](../weekly/WEEK10_COMPLETION_PACKET.md). PR99 mergedf21b445;
explicit closure approved. No calibrated physical accuracy claimed;Week11 not
started here. No Week9 rankings/tiny RF differences promoted
into LQE feature/quality labels. Prior [Week8 audit](../weekly/WEEK08_CLOSURE_AUDIT.md)
retains its historical snapshot; measurement/fitting/policy limits carry forward.

## Project identity

**Adaptive UAV Communication and Antenna Tracking System** is an Electrical/Electronics Engineering graduation project derived from real TEKNOFEST Savaşan İHA communication problems.

The current academic scope is deliberately **simulation-first and non-physical**: mathematical modelling, measured-baseline analysis, simulation, calibration, uncertainty analysis and a digital twin.

## Motivation from competition

The team experienced unreliable telemetry in a dense RF environment. Historical telemetry used **RFD868x**. The project must not rewrite those measured results as RFD900x results.

Two canonical DataFlash logs define the measured baseline:

- `00000030.BIN` — relatively clean / controlled RF flight, RFD868x, team-recorded TX power setting 10.
- `00000143.BIN` — competition flight, RFD868x, dense RF, team-recorded TX power setting 30.

The project evaluates whether a redesigned telemetry architecture, directional ground antenna tracking, link-quality estimation and adaptive video can improve communication robustness.

## Proposed telemetry system

Proposed, not yet physically validated:

`Autopilot -> MAVLink/UART -> RFD900x -> 900 MHz RF -> ground RFD900x`

Ground tracker carries a directional 900 MHz Yagi. The ground RFD900x second antenna path is an approximately 3 dBi omni/dipole fallback/diversity path (DESIGN CONCEPT; exact antenna not selected). UAV-side RFD900x uses two diversity antennas.

All RFD900x performance outputs remain `SIMULATED / DATASHEET-BASED` until future physical measurements exist.

## 5 GHz video system

Competition-used video system is based on a Bullet AC-class airborne radio and a ground LiteBeam 5AC link.

Known competition-used RF settings include a 5735 MHz center frequency and 10 MHz channel width in the provided LiteBeam configuration screenshot. Exact device parameters must be entered only after source verification.

The video transport baseline used GStreamer, H.264, MPEG-TS and UDP multicast. The team learned operationally that the competition-server stream must be playable with VLC or FFplay.

## Common antenna tracker

The ground pan/tilt tracker carries BOTH:

1. 900 MHz directional Yagi for telemetry.
2. 5 GHz LiteBeam for video/data.

Therefore one mechanical pointing solution affects two links with different antenna patterns and beamwidths.
The same mechanical tracker pose does not imply identical effective pointing for both RF links. Separate telemetry/video boresight calibration offsets and link-specific antenna patterns may therefore be required. These offsets remain unknown until measured or calibrated.

Research progression:

`GPS coarse pointing -> filtered/predictive pointing -> RF/link-metric fine tracking`

## Adaptive communication chain

The intended digital-twin chain is:

`UAV motion -> measured/estimated position state -> position age -> optional prediction -> azimuth/elevation -> tracker dynamics -> link-specific pointing error -> antenna gain -> RF/channel model -> raw/decoded link metrics -> LQE -> capacity estimate -> QoS/QoM policy -> adaptive video`

## Link-quality philosophy

Do not optimize RSSI alone. Candidate metrics include, when actually available:

- RSSI / remote RSSI
- radio noise metrics
- RxErrors
- TxBuf
- packet loss / packet error rate
- throughput / goodput
- RTT
- jitter
- telemetry update continuity
- pointing error

Raw device fields and decoded physical values must remain distinguishable. Cumulative counters are not instantaneous quality indicators; interval differences or rates are used when appropriate.

The baseline LQE is evaluated not only for accuracy, but also for reactivity, stability and computational/measurement efficiency.
Unavailable metrics must not be invented.

## Video adaptation

The previous TÜBİTAK work provides a MATLAB/Simulink starting point around video reading, bitrate/compression simulation and quality metrics.

The first adaptive baseline controls bitrate only. Additional encoder parameters are introduced one at a time only if their independent contribution can be evaluated.

The graduation project extends it toward a link-aware model. Candidate control variables include:

- bitrate
- QP
- GOP / I-frame period
- FPS
- resolution

The intended control hierarchy is:

`5 GHz link metrics -> LQE_V -> C_5G estimate -> video budget -> encoder action`

`900 MHz telemetry metrics -> LQE_T -> telemetry-continuity / system-policy constraint`

The two RF links are physically separate. Telemetry/control continuity is treated as a harder system-level requirement than maximizing video bitrate, but 900 MHz telemetry bandwidth is not subtracted from 5 GHz video capacity unless a future architecture explicitly shares the same transport.

Compatibility with the competition delivery format is a hard constraint, not merely a quality metric.

## Scientific method

Every subsystem should progress through:

`Theory -> hand calculation -> MATLAB implementation -> unit test -> simulation -> calibration where data exists -> validation -> interpretation`

Do not choose a more complex model unless it produces a justified benefit.

## Week11 active (2026-11-10)

Current owner request opens Week11 after the [Week10 audit](../weekly/WEEK10_CLOSURE_AUDIT.md). See [Week11 plan](../weekly/WEEK11_PLAN.md). Earlier Week11-not-started statements are historical. First explicit-capacity budget is isolated MATLAB work; no RF/LQE-to-capacity calibration,adaptive encoder or new Studio integration claimed. Week10 remediation source4eab901 has archived MATLAB192/Python203 PASS.

Week11 synthetic service-probe capacity estimator and fixed3Mbps queue experiment executed; [report](../weekly/WEEK11_CAPACITY_QUEUE_REPORT.md) records MATLAB203/Python209,all-row/repeat/hash evidence. Real RF/throughput calibration remains unavailable;no LQE-to-Mbps mapping,Week12 controller or new Studio UI implied. Week11 owner closure pending.

## Week11 bounded closure (2026-11-10)

Current status CLOSED/PASS for declared synthetic software and experiment under [owner decision](../reviews/OWNER_DECISION_20261110_WEEK11_CLOSURE.md),following final evidence audit and owner instruction. Previous Week11-active/owner-pending stages above are historical. See [completion packet](../weekly/WEEK11_COMPLETION_PACKET.md). Physical fitting remains BLOCKED;capacity/UI integration and actual RF/video performance not established. Week12 NOT STARTED.

## Week12 active (2026-11-10)

Owner now requests Week12 startup and complete issue triage. Earlier Week12
NOT STARTED notes are historical. [Plan](../weekly/WEEK12_PLAN.md) and
[entry audit](../weekly/WEEK11_TO_WEEK12_AUDIT.md) preserve Week11 bounded
closure. First pure bitrate recommendation validated MATLAB207/Python209;
causal adapter,paired benchmark and actual codec/QoE still pending. No new
Studio science-pin update or UI integration required by isolated startup.
