# OPTIONAL PERSONAL WORKFLOW — Student A

This is an optional personal workflow example for Student A. It is not a shared project workflow requirement and does not bind Student B. Neither student is required to use ChatGPT/GPT, Gemini, Claude or any other AI tool. The filename is retained for existing links.

## Shared authority

Read [PROJECT_RULES.md](../../PROJECT_RULES.md), [PROJECT_DECISIONS.md](../../PROJECT_DECISIONS.md), [PROJECT_CONTEXT.md](../architecture/PROJECT_CONTEXT.md) and [WEEK01_PLAN.md](../weekly/WEEK01_PLAN.md). Shared governance and week gates take precedence over this example or any assistant guidance.

The documented responsibilities in [CONTRIBUTING.md](../../CONTRIBUTING.md) remain Student A ~50% (architecture, mathematics, RF/tracker/LQE core, integration) and Student B ~50% (data preparation, validation, video submodule, tests and documentation). Tool choice does not reassign work.

## Optional working sequence

1. Use the weekly PLAN to select approved tasks and acceptance criteria.
2. Work through RESEARCH using original sources and any chosen learning aids. Write personal explanations, equations, units, assumptions and hand calculations.
3. Record the source-checked evidence and human research review in MASTER and the linked technical note. Explain the concept in your own words before model freeze; resolve unsupported claims before formula implementation.
4. Use IMPLEMENTATION to learn and write small, understandable MATLAB changes. Optional learning or debugging assistance must stay within the accepted model. [CLAUDE.md](../../CLAUDE.md) is supplementary only if Student A elects to use that tool.
5. Run tests, record actual results and explain the code before merge. Log limitations and unresolved questions in MASTER.
6. Student B independently reviews Week 1 using their chosen tools and records the gate decision in `WEEK01_REVIEW.md`. Assistant output cannot substitute for that review.

All committed technical work must be understood, reviewable, reproducible, source-traceable and defensible by its author. Students retain engineering decisions and perform their own review, commit and push.

## Records and disclosure

Use neutral weekly names: `WEEKnn_PLAN.md`, `WEEKnn_RESEARCH.md`, `WEEKnn_IMPLEMENTATION.md`, `WEEKnn_MASTER.md` and a review template/completed `WEEKnn_REVIEW.md`. Record engineering activities and evidence accurately. AI responses are working material, not original scientific sources or approval. Do not claim AI-free work; comply with applicable university and journal AI-use disclosure rules.

## Week 1 boundary

Week 1 remains open. Complete the student-authored Technical Note 001, `startupProject.m`, passing `tests/unit/test_units.m` sanity checks and Student B's independent review. Track evidence in [WEEK01_MASTER.md](../weekly/WEEK01_MASTER.md).

The environment audit PASS is not a Week 1 PASS. This example authorizes no future-week RF, tracker, LQE or video models and changes no technical architecture.
