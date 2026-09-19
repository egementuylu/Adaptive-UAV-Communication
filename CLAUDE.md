# Claude Repository Instructions

Project: **Adaptive UAV Communication and Antenna Tracking System**

## Authority

- ChatGPT is the primary technical architect and weekly decision-maker.
- Claude is the primary repository implementation, pair-programming, test and code-review assistant.
- Do not silently change project architecture, scope, mathematical models, hardware assumptions or weekly milestones.
- For any major change, write a `CHANGE PROPOSAL` before implementation.

## Engineering-learning rule

The students must understand every important equation, model and code path.

Before implementing a new technical concept:
1. Explain the physical problem.
2. Explain the required theory.
3. Give the mathematical model.
4. Define variables and units.
5. State assumptions and limitations.
6. Give a small hand-calculation example where useful.
7. Implement.
8. Validate.

Do not dump unexplained code.

## Parameter provenance

Every important parameter must be classified as one of:
- MEASURED
- USER_RECORDED
- DATASHEET
- LITERATURE
- FITTED
- DERIVED
- ASSUMED
- UNKNOWN
- TO_BE_VERIFIED

Never convert an assumption into a fact.

## Historical vs proposed telemetry

Historical measured system: **RFD868x**.

Canonical measured datasets:
- `00000030.BIN` = clean / controlled RF baseline
- `00000143.BIN` = competition RF baseline

Proposed system: **RFD900x + selected 900 MHz antennas + common antenna tracker**.

RFD900x is not yet physically tested. Label its outputs `SIMULATED / DATASHEET-BASED` unless future measured data is added.

## Final architecture

Telemetry:
Cube Orange+ / autopilot -> MAVLink/UART -> RFD900x -> 900 MHz RF -> ground RFD900x.

Ground RFD900x second antenna path: ~3 dBi omni/dipole fallback/diversity path — DESIGN CONCEPT, exact antenna not selected (`P-019`).

Ground common pan/tilt tracker:
- 900 MHz directional Yagi (~6 dBi target class)
- 5 GHz LiteBeam 5AC
- both mechanically coupled on the same tracker
- GPS-based coarse pointing
- RF/link-metric-based fine tracking
- predictive tracking evaluated later

Video:
camera/onboard computer -> H.264 -> Bullet AC-class 5 GHz link -> LiteBeam 5AC -> ground / competition infrastructure.

LTE is NOT part of the final architecture.

Competition-used video baseline:
- 1280x720 @ 30 fps
- H.264
- target 3 Mbps
- I-frame period 15
- MPEG-TS / UDP multicast
- must remain playable by VLC / FFplay at the competition server.

## Repository discipline

- Never overwrite raw logs.
- Raw measurement files are not committed unless explicitly approved.
- Do not hard-code important parameters throughout source code.
- Use `config/` and registry files.
- Prefer small testable MATLAB functions.
- Mathematical functions require unit tests.
- Every major function should document: purpose, theory, inputs, outputs, units, assumptions, validation and source.
- Do not create files randomly at repo root.
- Work only on the currently approved week.

## Review discipline

For code review check:
- mathematics
- physical meaning
- units / dimensional consistency
- array dimensions
- numerical stability
- edge cases
- assumptions
- reproducibility
- consistency with architecture

Do not review syntax only.

## Final principle

**Simple -> understood -> tested -> validated -> extended.**
