# Contribution Workflow

Current owner amendment (2026-11-09): human review and student
explanations/reruns are optional, not delivery, merge, weekly-closure or progress
blockers. Do not invent them. Actual tests, provenance, scientific measurement
admission and explicit owner decisions remain separate. This takes precedence
over conflicting older review prerequisites below. See
[owner decision](docs/reviews/OWNER_DECISION_20261109_WEEK06_CLOSURE.md).


## Branches
- `main` — stable weekly-gate snapshots.
- Feature work: `feature/<short-name>`.
- Documentation/data metadata: `docs/<short-name>`.

Examples:
- `feature/week02-geometry`
- `feature/week03-log-analysis`
- `feature/week04-link-budget`

## Pull request checklist
1. Engineering purpose explained.
2. Mathematical models changed listed.
3. Assumptions and provenance listed.
4. Tests run.
5. No raw measurement file modified.
6. No RFD868x measurement mislabeled as RFD900x.
7. Author can explain the theory, code, sources, assumptions and validation; record the understanding checks in the weekly master log.
8. Research approval is recorded before formula implementation/model freeze; code explanation is recorded before merge. Applicable university/journal AI disclosures are followed.

## Responsibility split
- Student A (~50%): architecture, mathematics, RF/tracker/LQE core, integration.
- Student B (~50%): data preparation, validation, video submodule, tests and documentation.

These percentages describe engineering responsibility. Each student chooses their own research, learning and implementation tools; no specific AI tool is required. All committed technical work must be understood, reviewable, reproducible, source-traceable and defensible by its author. The [optional personal workflow example for Student A](docs/workflows/STUDENT_A_AI_WORKFLOW.md) does not bind Student B. Both follow shared project rules and week gates. Student B's independent Week 1 review remains required; assistant review does not replace it.

## Weekly learning and review sequence

1. Take scope and acceptance criteria from `docs/weekly/WEEKnn_PLAN.md`.
2. Work through `WEEKnn_RESEARCH.md`; record sources, units, assumptions, hand calculations and each author's own explanation in `WEEKnn_MASTER.md` or linked technical notes.
3. Record a human research review (reviewer, date, evidence, unresolved issues and decision) before formula implementation or model freeze. Use existing change control for major model/architecture changes.
4. Follow `WEEKnn_IMPLEMENTATION.md` within the approved week; record actual tests and an explanation of the code before merge.
5. Consolidate evidence in `WEEKnn_MASTER.md`. Student B completes the independent Week 1 review using `WEEK01_REVIEW_TEMPLATE.md`; the existing plan controls PASS/FAIL.

Describe engineering activities accurately, without claiming AI-free work. Tool choice never replaces source verification, authorship responsibility or applicable AI-use disclosure requirements. Students review, commit and push their own work; preparation of documents or assistant feedback does not authorize those actions.
