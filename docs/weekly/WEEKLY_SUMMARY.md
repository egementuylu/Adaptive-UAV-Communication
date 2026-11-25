# Weekly summary: what each week did, in plain words

2026-11-25. One short entry per week, written for an advisor or reviewer who
wants the current picture without reading the engineering logs. Each entry
links to the authoritative documents; where this page and a weekly record
differ, the weekly record and its owner decision win. Across all weeks:
approved RF measurements 0, measured fitting BLOCKED, every model output
SIMULATED unless marked otherwise, human review by Student A/B mostly NOT
RECORDED (optional since the 2026-11-09 owner amendment).

## Week 1: foundation

Repository structure, source and parameter registries with provenance
classes, project rules and the MATLAB environment audit. No physics yet.
[Plan](WEEK01_PLAN.md) · [Review](WEEK01_REVIEW.md)

## Week 2: geometry

A small, tested MATLAB library from WGS84 positions to the local east-north-up
frame, then azimuth, elevation and range from the ground station to the UAV.
Everything later builds on it.
[Plan](WEEK02_PLAN.md) · [Review](WEEK02_REVIEW.md)

## Week 3: measured baseline

Inventory of the two RFD868x flight logs: B0 (`00000030.BIN`, clean /
controlled) and B1 (`00000143.BIN`, competition). Common data schema and
parsers. Closed by the owner with carry-forward items (time QA, export,
modem counter semantics).
[Master](WEEK03_MASTER.md) · [Review](WEEK03_REVIEW.md)

## Week 4: link budgets

Free-space link budgets for the 868/900 MHz telemetry and the 5 GHz video
link with explicit inputs, units and uncertainty (ITU-R P.525). Its
illustrative tracker case used an ASSUMED 12 dBi video pattern (see the
correction notice in the review).
[Plan](WEEK04_PLAN.md) · [Review](WEEK04_REVIEW.md)

## Week 5: propagation choice and data QA

Free-space loss kept as the reference; log-distance only as an uncalibrated
sensitivity. Data-quality rules for B0/B1, normalised-export policy (no raw
coordinates in the repository) and the measurement policy that blocks fitting
until measurements are admitted.
[Completion packet](WEEK05_COMPLETION_PACKET_20261109.md) · [Gate status](WEEK05_GATE_STATUS.md)

## Week 6: calibration versus held-out validation

A fitter and a frozen synthetic experiment showing how calibration would be
validated on held-out data. Measured calibration stayed BLOCKED (no admitted
measurements).
[Completion packet](WEEK06_COMPLETION_PACKET.md)

## Week 7: 3D antenna pointing

Gain as a function of 3D pointing error for two antennas on one mechanical
mount, with mount offsets, keyhole (overhead) handling and link isolation.
Synthetic ASSUMED patterns.
[Completion packet](WEEK07_COMPLETION_PACKET.md)

## Week 8: tracker dynamics

Pan/tilt rate limits (20°/s, 15°/s), command latency and an explicit
backlash operator, integrated with both links. No inertia, motor or
controller model yet (review finding; not selected for Week14).
[Completion packet](WEEK08_COMPLETION_PACKET.md)

## Week 9: position age and prediction

Causal position age, GPS noise and three predictors: hold, constant velocity
and a linear Kalman filter. Its comparison used synthetic paths and wide
ASSUMED beams, so the methods differed by < 0.01 dB; Week13 repeated it with
datasheet patterns and real flights, where the predictor matters.
[Comparison report](WEEK09_COMPARISON_REPORT.md) · [Completion packet](WEEK09_COMPLETION_PACKET.md)

## Week 10: telemetry continuity and link-quality estimate

A transparent link-quality estimator (LQE): signal proxy and delivery
fraction, normalised, filtered, combined 0.6/0.4 with hysteresis
(GOOD / MARGINAL / BAD / UNKNOWN) and a receive-age rule. Frozen as
W10-TRANSPARENT-LQE-V1.
[Report](WEEK10_LQE_REPORT.md) · [Completion packet](WEEK10_COMPLETION_PACKET.md)

## Week 11: video baseline and capacity

The competition video baseline (1280×720, 30 fps, H.264, 3 Mbit/s, MPEG-TS
over UDP) as a wire-rate budget, a capacity estimator and a 1 s discrete
queue. The discrete queue overstated drops; Week12 replaced it (correction
notice in the report).
[Report](WEEK11_CAPACITY_QUEUE_REPORT.md) · [Completion packet](WEEK11_COMPLETION_PACKET.md)

## Week 12: adaptive bitrate

A causal bitrate adapter on the ladder 0 / 0.5 / 1 / 2 / 3 Mbit/s (immediate
step down, three good probes per step up) and an exact fluid tail-drop queue.
On the frozen benchmark only the fixed stream dropped bits (e.g. bottleneck:
fixed 58.9 Mbit delivered and 1.3 Mbit dropped, adaptive 44.0 and 0); the
adapter paid with lower payload, and with missing or stale metrics it backed
off although the link was healthy (unknown → 0 rule).
[Result](WEEK12_W4_RESULT.md) · [Completion packet](WEEK12_COMPLETION_PACKET.md)

## Week 13: the interaction study (main result for a paper)

Real B0/B1 trajectories, LiteBeam 23 dBi (DATASHEET) and the 6 dBi Yagi on one
tracker, telemetry outages of 0–10 s, three predictors, modulation-table
capacity and the Week12 adapter. 24 000 Monte Carlo runs, independently
audited. Kalman was never worse than hold or CV; hold reached the 30 dB cap at
a 5 s outage in the fast window; the close pass is tracker-limited; the
LiteBeam beamwidth is the dominant uncertain input. Video was never starved
(short ranges, ASSUMED 30 dB cap), so adaptation was not exercised.
[Result](WEEK13_RESULT.md) · [Completion packet](WEEK13_COMPLETION_PACKET.md)

## Week 14: integrated digital twin in one command

`runDigitalTwin` runs the whole chain (track → telemetry → prediction →
tracker → both antennas → telemetry margin and video capacity → fixed and
adaptive video → LQE) for eight frozen scenarios and writes a 0.1 s timeline
and a figure for each in about 45 s. It showed that an outage's cost
outlasts it (tracker re-acquisition) and that the frozen LQE detects
telemetry availability but not dish pointing.
[Result](WEEK14_RESULT.md) · [Completion packet](WEEK14_COMPLETION_PACKET.md)

## What is not established

A calibrated twin (no admitted measurements), RFD900x behaviour (not tested,
868 vs 900 MHz legality open), tracker inertia/motor sizing, closed-loop
outage, multipath / body shadowing / interference, and any benefit of the
adaptive policy in a real capacity shortfall. See the
[review response](../reviews/REVIEW_20261116_RESPONSE.md).
