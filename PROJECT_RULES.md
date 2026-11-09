# Project Rules

Current owner amendment (2026-11-09): human review and student
explanations/reruns are optional, not delivery, merge, weekly-closure or progress
blockers. Do not invent them. Actual tests, provenance, scientific measurement
admission and explicit owner decisions remain separate. This takes precedence
over conflicting older review prerequisites below. See
[owner decision](docs/reviews/OWNER_DECISION_20261109_WEEK06_CLOSURE.md).


1. Measured RFD868x data and proposed RFD900x simulations are always separated.
2. No numerical value without a provenance class.
3. No fabricated simulation, experiment, antenna pattern, citation or datasheet value.
4. Raw data is immutable.
5. Calibration data and validation data must be separated when model fitting begins.
6. Every important equation is accompanied by variable definitions and units.
7. MATLAB/Simulink is the primary scientific environment.
8. Fusion 360 is secondary and only for digital mechanical geometry / mass-property support.
9. airMAX is not to be claimed as a standard 802.11 MAC simulation.
10. LTE is excluded from the final architecture.
11. Week gates are mandatory: do not implement future-week modules early.
12. Each student may choose their own research, learning and implementation tools. No specific AI tool is required. All committed technical work must be understood, reviewable, reproducible, source-traceable and defensible by its author; code must be reviewed and tested.
13. Shared engineering records describe the work performed, equations, sources, assumptions, decisions and actual validation evidence. Do not claim AI-free work. Follow applicable university and journal AI-use disclosure rules.
14. Before a researched model is frozen, its student author must explain it in their own words and record a human review. Before code is merged, its author must explain the code and validation. Tool output alone is neither evidence nor approval; Week 1 independent review evidence is recorded in `docs/weekly/WEEK01_REVIEW.md`; the Week 1 gate is controlled by the remaining plan exit criteria.
15. Raw radio fields, decoded physical values and derived metrics must remain distinguishable. Record the decoding/conversion method and source when applicable.
16. Cumulative telemetry counters must not be interpreted as instantaneous error rates. Use reset-aware differences and explicit time intervals when rate features are required.
17. External repositories are references, not vendored project dependencies by default. Record repository URL, reviewed commit SHA, license, useful concept and limitations instead of copying large upstream repositories into this repository.
18. External datasets and high-fidelity tools are benchmark/reference evidence unless explicitly calibrated to project hardware. Do not present AERPAW, Sionna, CST or third-party measurements as measurements of this UAV system.

## Weekly engineering records

Use `docs/weekly/WEEKnn_PLAN.md` for scope, `WEEKnn_RESEARCH.md` for learning tasks, `WEEKnn_IMPLEMENTATION.md` for coding-learning tasks and `WEEKnn_MASTER.md` for the engineering log. Complete `WEEKnn_REVIEW.md` from the review template when evidence is available. The plan's exit criteria control the gate; creating these records does not pass it.

Record parameter provenance using the existing classes: `MEASURED`, `USER_RECORDED`, `DATASHEET`, `LITERATURE`, `FITTED`, `DERIVED`, `ASSUMED`, `UNKNOWN`, `TO_BE_VERIFIED`. Keep the provenance class and verification status distinct in the registries.
## 2026-11-06 owner amendment — AI-first fast track (proposed; pending merge)

This amendment takes precedence over the *timing* restrictions in rules 11
and 14 for **synthetic, isolated prototype work**: AI can implement code
and tests directly, including parallel candidate modules from later weeks,
without prior student tutorial or hand calculations. Learning can follow.
It does not bypass actual MATLAB tests, documentation, provenance, physical evidence requirements, model applicability or physical flight safety.
Human cross-review is optional under the 2026-11-09 amendment above.

Week gate labels remain evidence-based (or explicitly user-directed with
carry-forward), and unverified data cannot be fitted, calibrated or reported
as measured hardware performance. Keep reviewer, authorship and AI-use
disclosure records. See [AI-first execution decision](docs/project/AI_FIRST_FAST_TRACK.md)
and [two-student workflow](docs/workflows/TWO_STUDENT_AI_WORKFLOW.md).
