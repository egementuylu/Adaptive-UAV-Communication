# Two-student, AI-assisted execution workflow (2026-11-06)

Current owner amendment (2026-11-09): human review and student
explanations/reruns are optional, not delivery, merge, weekly-closure or progress
blockers. Do not invent them. Actual tests, provenance, scientific measurement
admission and explicit owner decisions remain separate. This takes precedence
over conflicting older review prerequisites below. See
[owner decision](../reviews/OWNER_DECISION_20261109_WEEK06_CLOSURE.md).


Current tool access, as reported by project owner:
- **Student A:** ChatGPT Plus (GPT) + Claude Pro.
- **Student B:** Claude Pro.
Subscriptions are per-person, not shared; access plans do not certify outputs.
This workflow is tool-neutral if plans or providers later change.

## Responsibility ownership (~50/50 meaningful contribution)
| Workstream | Primary owner | AI assistant | Independent human reviewer |
|---|---|---|---|
| Architecture, WGS84 integration, telemetry RF and tracker | Student A | GPT + Claude | Student B |
| DataFlash data QA / schema, video link, validation/test evidence | Student B | Claude | Student A |
| Combined experiment matrix, ablations, final paper & TEKNOFEST handoff | Shared | Both assistants as available | Both students |

These are starting ownership boundaries, not exclusive islands.
The Week 4 prototype in this branch is initially **AI-authored on Student A's
requested workflow**, with NO student code-review signoff yet; Student B
should independently test/review the reference cases and hardware assumptions.

## Two independent lanes, one reviewed integration
1. Student A specifies API and units; GPT drafts the technical slice and
   tests. Claude may critique it against equations and API contracts.
2. Student B uses Claude to check independent references and edge cases,
   and develops validation/video/data modules in a separate branch.
3. Both students review the other's assumptions, test evidence and code.
   A second AI opinion alone does not count as independent human review.
4. Attach actual MATLAB release, commands, pass/fail and artifact provenance
   to PR/weekly master. Log blockers and open questions without false PASS.
5. Integrate by PR into main only after conflicts, tests, review and relevant
   human model-freeze/field-safety decisions. Avoid force pushes.

## Next handoff (Week 4)
- Student A: own WGS84->L0 RF model API and parameter contract.
- Student B: independently validate P.525 unit reference and ±1 dB sign
  perturbations, test undefined receiver threshold, audit 900 MHz vs video
  band-specific gains, and report exact MATLAB test results.
- Both: keep unknown feed losses, mode-dependent receiver thresholds and
  unverified antenna bands out of real-hardware calculations.

## Academic/engineering safeguards
AI contributions should be disclosed according to applicable academic
policies. The authors remain responsible for checking source citations,
engineering validity, legal operation, physical system safety and manuscript
claims. No AI account can independently establish lab or flight performance.

