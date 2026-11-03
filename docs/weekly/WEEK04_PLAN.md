# Week 04 — RF link budget and uncertainty

Status: PREPARATION ONLY / IMPLEMENTATION BLOCKED by Week 3 gate. Proposed scope, not model approval.

## Goal
After Week 3 PASS and human research review, develop analytical 868/900 MHz telemetry and 5 GHz video link budgets with explicit uncertainty and provenance, as required by the roadmap.

## Scope
Separate historical RFD868x configuration, proposed RFD900x simulation and 5 GHz video scenarios. Inputs must carry source, units, verification status and uncertainty; unsupported inputs remain unavailable. Proposed outputs are component losses/gains, received-power estimate and margin only when receiver threshold/configuration is justified. No measured validation or calibrated radio decoding is implied.

Student A (~50%): equations, units, scenario definitions and uncertainty contract; implementation explanation.
Student B (~50%): source/parameter audit, independent hand references, validation and review. Both cross-review.

## Entry criteria
- Week 3 adopted exit criteria all verified and human gate PASS recorded.
- Human research checkpoint for this module recorded before formulas are implemented or frozen.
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
