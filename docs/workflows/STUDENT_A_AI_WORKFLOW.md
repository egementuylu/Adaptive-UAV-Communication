# Student A AI Workflow

## Scope and shared governance

This is Student A's personal workflow. It does not prescribe Student B's AI tools or working method.

Read shared documents first, in this order:
1. [PROJECT_RULES.md](../../PROJECT_RULES.md)
2. [PROJECT_DECISIONS.md](../../PROJECT_DECISIONS.md)
3. [PROJECT_CONTEXT.md](../architecture/PROJECT_CONTEXT.md)
4. [WEEK01_PLAN.md](../weekly/WEEK01_PLAN.md)

Then read this workflow and [CLAUDE.md](../../CLAUDE.md). Assistant guidance cannot override shared rules, frozen decisions or week gates.

## Roles

| Participant | Role in Student A's workflow |
|---|---|
| ChatGPT | Technical manager/integrator: organize weekly work, review consistency, track unresolved questions and integrate research and implementation outputs within the agreed architecture. |
| Gemini | Scientific research and mathematics support: help locate sources, examine theory and derive equations with variables, units, assumptions and limitations. |
| Claude | MATLAB/Simulink coding and learning support: explain implementation concepts, assist with debugging and tests, and review code against the checked mathematical specification. Claude is not the scientific authority or architect. |
| Student A | Final engineering owner: verify sources, understand and explain the mathematics, make decisions within shared governance, write the code, run tests and own the resulting claims and artifacts. |

AI responses are working material, not scientific evidence or approval. Scientific claims must trace to verified sources or documented derivations; no assistant output alone closes a week gate.

## Working sequence

1. Student A and ChatGPT identify the current week's task, acceptance criteria and interfaces without expanding the approved scope.
2. Student A uses Gemini for research and mathematics, checks the original sources, and records equations, units, assumptions, limitations and parameter provenance in repository artifacts.
3. Student A brings the checked notes and unresolved questions to ChatGPT for consistency and integration review. Resolve unsupported claims before implementation; use the existing change-proposal process for major changes.
4. Student A uses Claude to learn the relevant MATLAB/Simulink techniques, writes the implementation, and can explain every important code path. Claude may provide focused examples, debugging help and code-review feedback.
5. Student A runs the required tests and validation, records actual results, and returns the evidence and open questions to ChatGPT for integration and weekly tracking.
6. Student B performs the required independent review using their chosen tools. AI feedback does not substitute for this review or for the documented week gate.

## Responsibilities and Week 1 boundary

The [CONTRIBUTING.md](../../CONTRIBUTING.md) documented responsibility split is: Student A approximately 50% (architecture, mathematics, RF/tracker/LQE core, integration); Student B approximately 50% (data preparation, validation, video submodule, tests and documentation). Tool choice does not reassign these responsibilities.

Both students follow common provenance, raw-data, reproducibility and review rules. This workflow does not change the technical architecture.

Week 1 remains open. The following work is still required:
- Technical Note 001, written and understood by the students.
- `startupProject.m`.
- `tests/unit/test_units.m`, with passing unit sanity tests.
- `docs/weekly/WEEK01_REVIEW.md`, completed through Student B's independent review.

The environment audit PASS is not a Week 1 PASS. No future-week RF, tracker, LQE or adaptive-video models are authorized by this workflow.
````