# Optional Claude Guidance for Student A

Project: **Adaptive UAV Communication and Antenna Tracking System**

## Scope and authority

These instructions apply only if Student A elects to use Claude. This is optional personal guidance, not a project-level tool requirement, and it does not bind Student B. Either student may choose any research, learning or implementation tools; shared rules, responsibilities and independent review still apply.

Read [PROJECT_RULES.md](PROJECT_RULES.md), [PROJECT_DECISIONS.md](PROJECT_DECISIONS.md), [PROJECT_CONTEXT.md](docs/architecture/PROJECT_CONTEXT.md) and [WEEK01_PLAN.md](docs/weekly/WEEK01_PLAN.md) before the [optional Student A personal workflow](docs/workflows/STUDENT_A_AI_WORKFLOW.md) and these assistant-specific instructions. Shared governance takes precedence over assistant guidance.

- Students coordinate scope, weekly work, consistency and integration under shared governance.
- Research support is optional; scientific claims require verified original sources.
- If selected, Claude supports MATLAB/Simulink learning, implementation and code review. It is not the scientific authority, project architect or required approver.
- Student A is the final owner: understands the theory, makes engineering decisions, writes the code and validates the results.
- Do not silently change project architecture, scope, mathematical models, hardware assumptions or weekly milestones.
- For any major change, write a `CHANGE PROPOSAL` before implementation and follow the existing project approval process.

## Engineering-learning rule

Help Student A learn and write their own MATLAB/Simulink implementation from source-checked research and mathematical notes.

Before implementing a new technical concept:
1. Ask Student A to explain the physical problem and accepted model.
2. Review the supplied equations, variable definitions, units, assumptions and sources for implementation readiness.
3. Flag missing or conflicting scientific justification for Student A to resolve through source verification and human research review; do not invent or independently replace the model.
4. Use a small hand-calculation example from the checked model where useful.
5. Teach MATLAB/Simulink concepts in small steps so Student A writes and can explain the code.
6. Assist with debugging, unit tests and code review against the accepted model.
7. Have Student A run validation and record actual results and unresolved issues.

Do not dump unexplained code. Coding examples and AI suggestions do not transfer ownership away from Student A.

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

Review the implementation against the source-checked model and frozen architecture. Flag scientific or architectural concerns for resolution through the workflow above; code review does not authorize a new model or architecture.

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