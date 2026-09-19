# Week 01 — Engineering Log

Status: OPEN. This is an evidence log, not a completed report. Replace pending entries only with student-authored work and actual review/test evidence. Date each entry and identify its author and reviewer. Link detailed artifacts rather than duplicating results.

## Week Objective

Complete the foundation, source discipline, environment audit and unit-learning work in [WEEK01_PLAN.md](WEEK01_PLAN.md). Preserve the shared Student A ~50% / Student B ~50% responsibilities. Research and implementation aids are each student's choice; no specific AI tool is required.

## What We Learned

Pending student explanations of dB, dBm, dBi, power versus antenna gain, gain/loss arithmetic and EIRP. Use [WEEK01_RESEARCH.md](WEEK01_RESEARCH.md) and complete `weekly_notes/NOTE_001_dB_dBm_dBi.md` from the [existing template](weekly_notes/NOTE_001_dB_dBm_dBi_TEMPLATE.md).

| Date / author | Concept explained in own words | Evidence / reviewer feedback | Status |
|---|---|---|---|
| Pending | Pending | Pending | NOT REVIEWED |

## Theory and Equations

Record each source-checked equation with variable definitions, units, valid domain, assumptions and a source ID or derivation reference. Research approval and own-words explanation are required before model freeze. No new model has been approved by this log.

| Equation / purpose | Variables and units | Assumptions / domain | Source / derivation | Human review |
|---|---|---|---|---|
| Pending | Pending | Pending | Pending | NOT APPROVED |

## Hand Calculations

Complete the research-sheet exercises before reproducing unit conversions in MATLAB. Preserve intermediate steps and independent expected values.

| Exercise | Inputs / units / provenance | Student calculation / result | Independent check |
|---|---|---|---|
| Pending | Pending | Pending | Pending |

## Sources and Provenance

Use [SOURCE_REGISTRY.csv](../../SOURCE_REGISTRY.csv) and [PARAMETER_REGISTRY.csv](../../PARAMETER_REGISTRY.csv). For each claim, record source ID, exact page/section, document revision/access date, claim supported and verification status. Register missing sources before relying on them. Separate original evidence from interpretations and derived values.

Shared records describe engineering activities accurately, without claiming AI-free work. Follow applicable university/journal AI-use disclosure rules; applicability and required disclosures still need student confirmation.

## Assumptions

- RFD868x settings **10/30 are device settings, not dBm**, until a mapping for the relevant device/firmware is verified. Leave the mapping `TO_BE_VERIFIED`.
- Historical RFD868x measurements and proposed RFD900x simulations remain separate.
- Exercise values are learning inputs (`ASSUMED`), not measured hardware parameters.
- Additional assumptions, rationale, provenance and limitations: pending student entry.

## MATLAB/Simulink Work

Follow [WEEK01_IMPLEMENTATION.md](WEEK01_IMPLEMENTATION.md). `startupProject.m` and `tests/unit/test_units.m` are pending. No Simulink model or future-week RF, tracker, LQE or video implementation is authorized. Existing configuration templates retain their current role.

## Tests and Validation

The existing [environment audit](ENVIRONMENT_AUDIT.md) records PASS; this cleanup did not rerun MATLAB or validate student code. Unit tests: NOT RUN; implementation pending.

| Date / author | Command / environment | Expected result and hand reference | Actual output / evidence | Outcome |
|---|---|---|---|---|
| Pending | Pending | Pending | None recorded | NOT RUN |

## Engineering Decisions

[PROJECT_DECISIONS.md](../../PROJECT_DECISIONS.md) and [SYSTEM_ARCHITECTURE.md](../architecture/SYSTEM_ARCHITECTURE.md) remain authoritative. The GCS Interface / Tracker Gateway boundary and Orange Cube snapshot records are unchanged. Record any future proposal, rationale and human approval through existing change control.

## Results

Weekly learning/review structure prepared. Existing environment readiness is recorded separately. No student learning completion, new calculation result, code execution or Week 1 PASS is claimed.

## Open Questions

- Complete Technical Note 001, source checks, hand calculations and student explanations.
- Resolve or explicitly retain unknown RFD868x setting-to-power mapping; do not guess.
- Write and explain the two allowed MATLAB files and record passing sanity checks.
- Student B must verify source/parameter registries, local raw-log placement/hashes and clone reproducibility. The environment audit still lists Student B identity/clone checks as pending.
- Record remaining source/provenance gaps and applicable disclosure requirements.
- Complete Student B's independent `WEEK01_REVIEW.md` against every plan exit criterion.

## Student Understanding Check

Each author must explain their own technical contribution, including units, sources, assumptions, calculations and limitations. Record actual explanations and reviewer feedback; a checkbox or assistant response alone is insufficient.

| Checkpoint | Author / explanation evidence | Human reviewer / date | Decision / corrections |
|---|---|---|---|
| Research: own words before model freeze and formula implementation | Pending | Pending | NOT APPROVED |
| Implementation: explain code and tests before merge | Pending | Pending | NOT APPROVED |

## Week Gate Status

**OPEN — Week 2 blocked pending the existing Week 1 exit gate.**

Student B completes `WEEK01_REVIEW.md` from [WEEK01_REVIEW_TEMPLATE.md](WEEK01_REVIEW_TEMPLATE.md) when evidence is available. Evaluate all twelve exit criteria in the plan; record unresolved questions rather than inventing answers. Environment PASS, document creation and assistant review do not pass Week 1.
