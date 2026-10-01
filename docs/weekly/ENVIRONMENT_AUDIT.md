# Week 01 — Environment Audit

## Audit status

**Status: PASS**

The primary MATLAB/Simulink environment required for the project is available.

---

## MATLAB

- MATLAB release: **R2024b**
- MATLAB version: **24.2.0.2712019**
- Architecture: **PCWIN64**
- Operating system: **Microsoft Windows 10 Home Single Language, Build 19045**
- MATLAB root: `E:\matlab`
- Raw audit output: `docs/weekly/MATLAB_ENVIRONMENT_AUDIT_RAW.txt`

## MATLAB (Student B)

- MATLAB release: **R2024b**
- MATLAB version: **24.2.0.3361896** (Update 10)
- Operating system: **Microsoft Windows 11 Pro, Build 26200**
- MATLAB root: `C:\Program Files\MATLAB\R2024b`
- License type: University license
- Raw audit output: `docs/weekly/MATLAB_ENVIRONMENT_AUDIT_RAW_STUDENT_B.txt`

## Core toolbox availability

| Toolbox | Available | Version | Project role | Week 1 status |
|---|---:|---:|---|---|
| Simulink | Yes | 24.2 | System-level modelling and integration | Required / PASS |
| Communications Toolbox | Yes | 24.2 | RF/channel and communication modelling | Required / PASS |
| Antenna Toolbox | Yes | 24.2 | Antenna patterns and gain modelling | Required / PASS |
| Statistics and Machine Learning Toolbox | Yes | 24.2 | Statistics, fitting, uncertainty and LQE analysis | Required / PASS |
| Optimization Toolbox | Yes | 24.2 | Parameter fitting and later optimization | Required / PASS |
| Control System Toolbox | Yes | 24.2 | Tracker dynamics and control | Required / PASS |
| Stateflow | Yes | 24.2 | Later supervisory / state logic if justified | Available |
| SimEvents | Yes | 24.2 | Later packet/event-level simulation if justified | Available |
| Wireless Network Toolbox | No | — | Optional network-level modelling | Not blocking |
| WLAN Toolbox | Yes | 24.2 | Generic WLAN reference / benchmark only | Available |

## Core toolbox availability (Student B)

| Toolbox | Available | Version | Project role | Week 1 status |
|---|---:|---:|---|---|
| Simulink | Yes | 24.2 | System-level modelling and integration | Required / PASS |
| Communications Toolbox | Yes | 24.2 | RF/channel and communication modelling | Required / PASS |
| Antenna Toolbox | Yes | 24.2 | Antenna patterns and gain modelling | Required / PASS |
| Statistics and Machine Learning Toolbox | Yes | 24.2 | Statistics, fitting, uncertainty and LQE analysis | Required / PASS |
| Optimization Toolbox | Yes | 24.2 | Parameter fitting and later optimization | Required / PASS |
| Control System Toolbox | Yes | 24.2 | Tracker dynamics and control | Required / PASS |
| Stateflow | Yes | 24.2 | Later supervisory / state logic if justified | Available |
| SimEvents | Yes | 24.2 | Later packet/event-level simulation if justified | Available |
| Wireless Network Toolbox | No | — | Optional network-level modelling | Not blocking |
| WLAN Toolbox | Yes | 24.2 | Generic WLAN reference / benchmark only | Available |

## Additional useful installed products

The following installed products may support later project phases:

- UAV Toolbox
- Aerospace Toolbox
- Aerospace Blockset
- Navigation Toolbox
- Sensor Fusion and Tracking Toolbox
- Signal Processing Toolbox
- DSP System Toolbox
- RF Toolbox
- RF Blockset
- Phased Array System Toolbox
- Parallel Computing Toolbox
- MATLAB Test
- System Identification Toolbox
- Model Predictive Control Toolbox

These are supporting tools, not automatic requirements.

## Additional useful installed products (Student B)

- UAV Toolbox
- Aerospace Toolbox
- Aerospace Blockset
- Navigation Toolbox
- Sensor Fusion and Tracking Toolbox
- Signal Processing Toolbox
- DSP System Toolbox
- RF Toolbox
- RF Blockset
- Phased Array System Toolbox
- Parallel Computing Toolbox
- MATLAB Test
- System Identification Toolbox
- Model Predictive Control Toolbox

## Important modelling rule

Ubiquiti airMAX is proprietary and must not be represented as if a generic WLAN simulation were an exact airMAX implementation.

WLAN Toolbox may be used only for reference, benchmark or simplified network studies unless a model is explicitly validated against the real system.

## License observation

`license('inuse')` reported only MATLAB during the audit.

This records products active at audit time and must not be interpreted as proof that the installed toolboxes are unlicensed or unavailable.

## Missing product decision

**Wireless Network Toolbox is not a Week 1 blocker.**

Current action:

- Do not install it solely because it is absent.
- Continue the project using the available toolchain.
- Reassess only if a later validated modelling requirement specifically needs it.

## Git

- Repository: `egementuylu/Adaptive-UAV-Communication`
- Default stable branch: `main`
- Foundation audit branch: `feature/week01-foundation` (merged into `main` via PR #1; retained here as audit history)
- Student A Git identity: egementuylu <ege_tuylu@hotmail.com>
- Student B Git identity: hyceanfb <kocabasfehmiberke@gmail.com>
- Clone verification on Student B machine: 22.09.2026

## Autodesk / Fusion

- Student access: TO_BE_VERIFIED
- Installed version: TO_BE_RECORDED
- Week 1 use: no mechanical modelling required; access verification only.

## Week 1 environment decision

The software environment is sufficient to proceed.

**Environment Gate: PASS**

This records environment readiness only. Week 1 remains open until all exit criteria in `WEEK01_PLAN.md`, including Student B's independent review, are satisfied.

Remaining Week 1 technical tasks:

1. Complete Technical Note 001 — dB / dBm / dBi.
2. Implement `startupProject.m`.
3. Implement and pass `tests/unit/test_units.m` basic MATLAB unit sanity tests.
4. Complete `docs/weekly/WEEK01_REVIEW.md` through Student B's independent review.