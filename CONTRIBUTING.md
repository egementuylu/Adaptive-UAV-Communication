# Contribution Workflow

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

## Responsibility split
- Student A (~50%): architecture, mathematics, RF/tracker/LQE core, integration.
- Student B (~50%): data preparation, validation, video submodule, tests and documentation.

These percentages describe engineering responsibility, not AI-tool usage. The [Student A AI workflow](docs/workflows/STUDENT_A_AI_WORKFLOW.md) applies only to Student A. Student B chooses their own tools and working method. Both students remain responsible for shared project rules, provenance, reproducibility and week gates. Student B's independent Week 1 review remains required; assistant code review does not replace it.