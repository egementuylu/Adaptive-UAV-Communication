# Frozen Project Decisions

Status: Week 1 initial freeze.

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

## Change control
Major architecture changes require a written change proposal and approval before merge.
