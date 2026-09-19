# Adaptive UAV Communication and Antenna Tracking System

Undergraduate graduation project and TEKNOFEST Savaşan İHA communication-system research repository.

## Objective

Develop a mathematically justified, reproducible, simulation-first digital model of the UAV communication system before physical implementation.

Core research chain:

`UAV motion -> GPS/estimation -> azimuth/elevation -> tracker -> pointing error -> antenna gain -> RF channel -> link metrics -> LQE -> QoS/policy -> adaptive video`

## Canonical measured telemetry baselines

- `00000030.BIN` — RFD868x controlled / relatively clean RF test flight; team-recorded TX power setting: **10**.
- `00000143.BIN` — RFD868x competition flight in dense RF environment; team-recorded TX power setting: **30**.

These are historical RFD868x measurements. They must never be presented as RFD900x measurements.

## Proposed telemetry architecture

Autopilot / Cube Orange+ -> MAVLink/UART -> RFD900x -> 900 MHz RF -> ground RFD900x.

Ground antenna tracker carries on the SAME pan/tilt platform:
- approximately 6 dBi 900 MHz Yagi
- LiteBeam 5AC for the 5 GHz video/data link

RFD900x and the selected new antennas have not yet been physically tested. Their results are simulation / datasheet based until future measurements exist.

## Competition-tested video configuration

- 1280x720
- 30 fps
- H.264
- target bitrate: 3 Mbps
- I-frame period: 15
- MPEG-TS over UDP multicast
- competition operational requirement learned in the field: stream delivered to the competition server must be playable with VLC / FFplay.

## Start here

Read, in order:
1. [PROJECT_RULES.md](PROJECT_RULES.md)
2. [PROJECT_DECISIONS.md](PROJECT_DECISIONS.md)
3. [docs/architecture/PROJECT_CONTEXT.md](docs/architecture/PROJECT_CONTEXT.md)
4. [docs/weekly/WEEK01_PLAN.md](docs/weekly/WEEK01_PLAN.md)
5. Student A's assistant-specific guidance: [AI workflow](docs/workflows/STUDENT_A_AI_WORKFLOW.md), then [CLAUDE.md](CLAUDE.md).

The AI workflow applies only to Student A. Student B chooses their own tools while following shared governance and the responsibility split in [CONTRIBUTING.md](CONTRIBUTING.md).

Week 1 is repository foundation, source discipline, environment audit and dataset registration. Do not jump to the full digital twin.
````