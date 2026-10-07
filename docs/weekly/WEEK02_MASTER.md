# Week 02 — Engineering Log

Status: ACTIVE — RESEARCH / HAND-CALCULATION PHASE.

## Week objective

Research and hand-calculate only the pure 3D UAV-GCS geometry approved in `WEEK02_PLAN.md`. MATLAB implementation remains blocked until the research/human-review checkpoint is recorded.

## Research and understanding evidence

| Contribution | Author / evidence | Human reviewer / date | Decision / corrections |
|---|---|---|---|
| ENU/NED + azimuth/elevation/range derivation | Student A — pending | Student B — pending | Pending |
| WGS84 geodetic/ECEF + ECEF-delta/ENU derivation | Student B — pending | Student A — pending | Pending |

## Frozen conventions

Pending research/human review.

Record at minimum:

- latitude/longitude units
- height datum
- ECEF units
- ENU order/signs
- NED order/signs
- azimuth origin/direction/range
- elevation sign/range
- vertical-axis behavior
- zero-range behavior

## Hand calculations

Pending student-authored calculations.

| Case | Inputs | Expected result | Independent check | Reviewer |
|---|---|---|---|---|
| North | pending | pending | pending | pending |
| East | pending | pending | pending | pending |
| South | pending | pending | pending | pending |
| West | pending | pending | pending | pending |
| Diagonal | pending | pending | pending | pending |
| Vertical | pending | pending | pending | pending |
| WGS84/ECEF reference | pending | pending | pending | pending |
| End-to-end geodetic case | pending | pending | pending | pending |

## MATLAB implementation

Blocked until the research checkpoint above is human-reviewed.

Planned files are listed in `WEEK02_IMPLEMENTATION.md`.

## Tests and validation

No Week 2 test result is recorded yet.

When implementation begins, record:

- MATLAB version
- exact command
- test count
- actual PASS/FAIL output
- optional independent reference/toolbox comparison
- corrections made after review

## Open questions

- Exact altitude semantics of future MAVLink position fields remain `TO_BE_VERIFIED`.
- Decide the authoritative WGS84/geodesy source used for constants and equations.
- Decide whether longitude input is accepted only in `[-180,180]` or normalized/documented more broadly.
- Before Week 3, follow up the provenance of RFD868x settings 10/30 versus 10/30 dBm (P-007/P-008); retain the current PARAMETER_REGISTRY.csv entries at this stage.
- Any additional uncertainty must remain explicit rather than guessed.

## Week gate status

**OPEN — Week 3 blocked.**

Week 2 passes only after every criterion in `WEEK02_PLAN.md` is checked with evidence and `WEEK02_REVIEW.md` is completed.
