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

## Current status (2026-11-25)

| Week | Topic | Status |
|---|---|---|
| 1–4 | Foundation, geometry, data inventory, L0 baseline | Closed |
| 5–11 | Measured-data audit, synthetic channel fit, orientation, tracker, prediction, LQE, capacity/queue | Closed for the bounded **synthetic** scope (measured fitting BLOCKED, approved measurements 0) |
| 12 | Causal adaptive bitrate vs fixed 3 Mbit/s, exact fluid queue | Closed for the bounded synthetic scope; QoE NOT RUN ([packet](docs/weekly/WEEK12_COMPLETION_PACKET.md)) |
| 13 | Telemetry → tracker → video interaction study, Monte Carlo (24 000 runs) | Closed for the bounded simulated scope on owner merge ([result](docs/weekly/WEEK13_RESULT.md), [packet](docs/weekly/WEEK13_COMPLETION_PACKET.md)) |
| 14 | Integrated digital twin: the whole chain in one command; default design V7.4 = V3 (16 scenarios) + three corrected inputs (V4) + two-ray ground reflection and Rician fading (V5) + a closed telemetry loop (V6) + an LQE-driven video bitrate controller (V7; V7.1 gates on BAD only) + the LiteBeam floor from its datasheet and the video delay (V7.2) + a calmer hand operator with wrong-aircraft spells (V7.3, CP TWIN 005; V7.4 adds one demonstration spell), CP TWIN 004 (V1: 8, V2: 13) | Closed for the bounded simulated scope on owner merge ([result](docs/weekly/WEEK14_RESULT.md), [packet](docs/weekly/WEEK14_COMPLETION_PACKET.md)) |
| S3 | First measurement–model link: relative RSSI slope and scatter per RFD868x flight (CP TWIN 004 Stage 3), FITTED (RFD868x), never transferred to the RFD900x | Done ([result](docs/weekly/STAGE3_RSSI_SLOPE_RESULT.md)): sign right, distance explains 3–19 % of the variance, no stable exponent |

Every result is SIMULATED or SYNTHETIC unless a file says otherwise. RFD900x,
the new antennas and the tracker have not been built or measured. Open
physical-video questions are tracked in issue #109 (#108 and #33 were closed
on 2026-11-26: Week12 and CP-L1-002 are decided in simulation) and in
[PROJECT_DECISIONS](PROJECT_DECISIONS.md) (K2: 868 vs 900 MHz).

For a plain-language page per week see [docs/weekly/WEEKLY_SUMMARY.md](docs/weekly/WEEKLY_SUMMARY.md); the response to the 2026-11-16 review is in [docs/reviews/REVIEW_20261116_RESPONSE.md](docs/reviews/REVIEW_20261116_RESPONSE.md).

## How to run the checks

MATLAB (R2024b or later), from a clean checkout:

```matlab
addpath('scripts'); run_full_validation('C:\path\outside\the\checkout\new-folder')
```

This runs every MATLAB test (`tests/`) and writes `matlab.log` and
`test-results.csv` to the new folder. Python (3.13, `numpy`, `matplotlib`,
`pymavlink`):

```bash
python -m unittest discover -s scripts -p "test_*.py"
```

The integrated digital twin (Week14) runs the whole chain, from the UAV
track to the adaptive video and the link-quality estimate, for every frozen
scenario and writes one timeline and figure per scenario (about 45 s):

```matlab
addpath('scripts'); runDigitalTwin('C:\path\outside\the\checkout\twin-out')            % synthetic scenarios
addpath('scripts'); runDigitalTwin('C:\path\twin-out','C:\path\week13-tracks')       % + real B0/B1 windows
```

Raw flight logs and coordinate tables are never committed; scripts that need
them take a path to a local copy and write outside the repository.

## Start here

Read, in order:
1. [PROJECT_RULES.md](PROJECT_RULES.md)
2. [PROJECT_DECISIONS.md](PROJECT_DECISIONS.md)
3. [docs/architecture/PROJECT_CONTEXT.md](docs/architecture/PROJECT_CONTEXT.md)
4. [docs/architecture/SYSTEM_ARCHITECTURE.md](docs/architecture/SYSTEM_ARCHITECTURE.md)
5. [docs/weekly/ROADMAP_14_WEEKS.md](docs/weekly/ROADMAP_14_WEEKS.md)
6. [docs/weekly/WEEK01_PLAN.md](docs/weekly/WEEK01_PLAN.md)
7. [Contribution and review workflow](CONTRIBUTING.md).
8. [Research reference database](research/README.md).

Each student chooses their research, learning and implementation tools. No specific AI tool is required. All committed technical work must be understood, reviewable, reproducible, source-traceable and defensible by its author. Shared responsibilities remain Student A ~50% / Student B ~50%.

## Weekly records

| File | Purpose |
|---|---|
| [WEEK01_PLAN.md](docs/weekly/WEEK01_PLAN.md) | Approved scope, responsibilities and exit criteria |
| [WEEK01_RESEARCH.md](docs/weekly/WEEK01_RESEARCH.md) | Questions, source checks, hand calculations and understanding checkpoint |
| [WEEK01_IMPLEMENTATION.md](docs/weekly/WEEK01_IMPLEMENTATION.md) | Coding-learning tasks, I/O, approved formulas and tests |
| [WEEK01_MASTER.md](docs/weekly/WEEK01_MASTER.md) | Weekly engineering log linking learning, calculations, sources, code and evidence |
| [WEEK01_REVIEW.md](docs/weekly/WEEK01_REVIEW.md) | Recorded independent Week 1 review and remaining gate issues |
| [WEEK01_REVIEW_TEMPLATE.md](docs/weekly/WEEK01_REVIEW_TEMPLATE.md) | Reusable review template retained for traceability |

Use the same neutral naming for later weeks. Research and implementation sheets contain tasks; students record their own work and actual results in the master log and linked artifacts. Explain theory in your own words before model freeze and explain code before merge. An assistant cannot approve either checkpoint or the week gate.

Shared records focus on engineering activities and evidence. This is not a claim of AI-free work; applicable university/journal AI disclosure rules must be followed. [Student A's optional personal workflow](docs/workflows/STUDENT_A_AI_WORKFLOW.md) and [optional Claude guidance](CLAUDE.md) are supplementary and do not bind Student B.

Week 1 is repository foundation, source discipline, environment audit and dataset registration. Do not jump to the full digital twin.
