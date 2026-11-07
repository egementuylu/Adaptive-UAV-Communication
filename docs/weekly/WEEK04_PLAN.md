# Week 04 — RF link budget and uncertainty

Current status (2026-11-07): superseded by [WEEK04_REVIEW.md](WEEK04_REVIEW.md). Statements below are historical checkpoints; actual MATLAB evidence and the latest gate status are in that review.

Status: ACTIVE / RESEARCH as of 2026-11-03, following the user-directed Week 3 closure. Model approval remains pending.

## Goal
Develop analytical 868/900 MHz telemetry and 5 GHz video link budgets with explicit uncertainty and provenance, as required by the roadmap.

## Scope
Separate historical RFD868x configuration, proposed RFD900x simulation and 5 GHz video scenarios. Inputs must carry source, units, verification status and uncertainty; unsupported inputs remain unavailable. Proposed outputs are component losses/gains, received-power estimate and margin only when receiver threshold/configuration is justified. No measured validation or calibrated radio decoding is implied.

Student A (~50%): equations, units, scenario definitions and uncertainty contract; implementation explanation.
Student B (~50%): source/parameter audit, independent hand references, validation and review. Both cross-review.

## First research increment completed
Primary ITU-R P.525-5 point-to-point reference checked; existing parameter/source registries audited. See WEEK04_RESEARCH for equations, input gaps and implementation checkpoint. No full hardware budget is yet defensible.

## Entry criteria
- Week transition: satisfied by the user's explicit Week 3 closure; outstanding measurement work is tracked in WEEK03_REVIEW and excluded from analytical validation.
- Research is open now. Before implementation/model freeze, record the human research checkpoint for this module.
- Scenario-specific inputs/source versions, antenna assumptions and uncertainty representation reviewed.

## Proposed exit criteria
1. Source-traceable equations, units, domains and assumptions explained and human-reviewed.
2. Separate 868/900 MHz and 5 GHz scenario/parameter manifests; no guessed measured values or shared capacity pool.
3. Small deterministic MATLAB interfaces preserve component bookkeeping and explicit unknowns.
4. Independent hand/reference cases cover unit conversion, distance/frequency scaling, gain/loss signs and invalid inputs.
5. Actual MATLAB results, version and commands retained; no duplicated implementation formula as sole oracle.
6. Uncertainty/limitations reported without implying calibrated prediction, lawful EIRP limits or experimental validation.
7. Both authors explain code, cross-review it, and record named gate decision.

Week 5 propagation selection, fitting, 3D patterns, tracker/LQE and adaptive-video implementation remain outside this week.
