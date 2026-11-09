# Week7 closure and Week8 entry audit - 2026-11-09

Author: Codex AI. Disposition: Week7 CLOSED / PASS for declared synthetic
software scope; Week8 ACTIVE / PENDING, planning/inventory started.
No fresh MATLAB, Python suite, hardware, raw BIN or Studio compatibility run
was performed in this audit. Archived execution is explicitly distinguished
from live GitHub CI.

## Decisions and repository snapshot

The referenced ChatGPT chat "Proje Bağlamını Doğrulama" contains a verification
handoff, not closure evidence. The later Codex chat "Verify Week 6 and start
Week 7" was read directly: the owner answered "Evet, birleştir ve sentetik
kapsamı kapat" to the explicit request to merge PR81, close only synthetic
Week7, and carry measurement/hardware/CP-L1-002 gaps into Week8.
The matching [owner record](../reviews/OWNER_DECISION_20261109_WEEK07_CLOSURE.md)
is in merged PR82. Human reviews are optional under the earlier Week6 owner
amendment; absent reviews are NOT DONE.

| Repository | Verified main | Recent history / open PRs |
| --- | --- | --- |
| Communication | 272d4c08b3bd0db850655860cec730a29a35d344 | PR79 startup -> PR80 experiment -> PR81 validation -> PR82 closure/startup; no open PR before this audit |
| Studio | 5ad2b49c5a4192c4b91a78abddd9b5e5a117196e | PR14 packaged lifecycle -> PR15 review evidence -> PR16 config/input correction -> PR17 protection preparation; no open PR |

Communication [PR82](https://github.com/egementuylu/Adaptive-UAV-Communication/pull/82)
contains first Week8 commit b5c3e96f94a1a4229e14aed318280b9c46ea1bea on
docs/week07-closure-week08-start; merged as 272d4c0. It is no longer a draft.
PR81 head4816f38 merged as51faab3; PR80 head65aa7f6 merged as20b627d;
PR79 heade2dbe3c merged as95ea588. Branch inventories were read for both repos.
Week8 has a combined closure/startup documentation branch, no dedicated new
backlash implementation branch or implementation commit in the inspected
main tree/history. Historical branches were left unchanged.

## Week7 exit criteria

| Criterion | Evidence | Disposition |
| --- | --- | --- |
| 1 equations/axes/offset order/provenance | WEEK07_RESEARCH and IMPLEMENTATION; declared ASSUMED patterns | Satisfied for synthetic scope; no measured applicability |
| 2 repeatable static 3D package | PR80; 47 shared poses / 94 link rows, repeated numerical export | Satisfied in archived package |
| 3 analytical/edge/invalid tests and separate arithmetic | PR80 atan2 correction; PR81 boresight/combined offset/nonfinite regressions and Python -O/schema hardening | Satisfied in archived validation |
| 4 shared pose, distinct gains and link isolation | PR81 full telemetry/mount invariance test under video-pattern change | Satisfied for software; no new pointing policy |
| 5 actual source execution and provenance | Archived efc8d029ba185e7cadb93f1914a62659a468a229, tree fd0f671dab854a64479bbcd57ba3fa7872fc7ead; MATLAB148/148, Python166/166, export94 rows | Archived PASS, integrity checked below; not rerun here |
| 6 separate owner closure | Exact chat approval and owner record, PR81/82 merged | APPROVED for bounded synthetic scope |

[Completion packet](WEEK07_COMPLETION_PACKET.md) and
[experiment report](WEEK07_EXPERIMENT_REPORT.md) retain commands and limitations.
GitHub reviews endpoints for PR80,81,82 each returned an empty array.
Student A/B review NOT DONE; no independent human acceptance or signature
is inferred from a merge or from a separate Python implementation by Codex.

## Verification performed during this audit

The clean local snapshot809df1c and remote main272d4c0 have the identical Git
tree0e0823bf92528b1c7cbe24916a2bd12a7f2edfb8. Local commit identity is not
misrepresented as remote ancestry. Git-blob bytes were used to check:
- all six hashes in evidence/week07-gate-readiness-20261109/manifest.json;
- all five sourceGitBlobSHA256 entries against the current matching tree;
- reused orientation.csv SHA256443c0f8fa1a58678ccd4ea7390d0e9feb5a0ccaab22badd9a73ea487834547a5;
- all148 archived MATLAB result rows: Passed1, Failed0, Incomplete0;
- archived Python log:166 tests, OK.

Live CI:
- [PR81 synthetic_reference](https://github.com/egementuylu/Adaptive-UAV-Communication/actions/runs/42611236407): SUCCESS.
- [PR81 week05_python](https://github.com/egementuylu/Adaptive-UAV-Communication/actions/runs/42611236384): SUCCESS.
- [Communication main](https://github.com/egementuylu/Adaptive-UAV-Communication/actions/runs/42612237200): week05_python SUCCESS.
- [Studio main run1](https://github.com/egementuylu/Adaptive-UAV-Studio/actions/runs/42501033598) and
  [run2](https://github.com/egementuylu/Adaptive-UAV-Studio/actions/runs/42501033558): SUCCESS.

The inspected Communication CI jobs explicitly say NOT MATLAB. Their green
status is not a new MATLAB execution or hardware validation. Historical
execution.json scope/owner-pending text remains an immutable pre-closure
execution record, subordinate to the later decision.

## Week8 opening and dependency assessment

[Plan](WEEK08_PLAN.md), [research](WEEK08_RESEARCH.md),
[inventory](WEEK08_IMPLEMENTATION.md), [engineering log](WEEK08_MASTER.md)
and [open review](WEEK08_REVIEW.md) exist in the merged startup commit.
Scope matches the roadmap: ideal/delayed/backlash tracker dynamics.
Rate/latency/event-time behavior already exists and is correctly listed as
reuse. New scalar play implementation, independent arithmetic/export and
multi-axis integration are TODO, not PASS.

W8-1 inventory and W8-2 frozen scalar contract are recorded. W8-3 suggests A
for MATLAB state/initialization; W8-4 suggests B for arithmetic/replay;
W8-5 suggests A/B integration; W8-6 separates owner closure and optional
review. These are suggested roles, not confirmed student assignments.
Dependencies are explicit: scalar proof before integration; state persistence,
unwrapped pan, tilt stops, latency/rate/play ordering, zero-width baseline
equivalence and output-grid invariance before integrated comparison.
The frozen integer hand sequence agrees with the declared projection equation;
this is document arithmetic, not a MATLAB experiment. W8-1/2 alone cannot pass
the Week8 gate.

Studio [science-link.json](https://github.com/egementuylu/Adaptive-UAV-Studio/blob/5ad2b49c5a4192c4b91a78abddd9b5e5a117196e/science-link.json)
still pins c88e9bdf9388c41ae7ea85e6e300aec92225f668. Week7/8 science
compatibility with Studio is NOT VERIFIED. A separate actual compatibility run
and pin PR are prerequisites if that integration is pursued; no pin edit here.

## Prioritized findings and corrections

| Priority | Finding / action | State |
| --- | --- | --- |
| P2 | Week7 documents prepend correct closure but retain unlabeled "Current"/"Latest"/pending language and an old criterion6 row. Clearly mark historical checkpoints and update criterion6. | Corrected by this documentation change |
| Next engineering task | Implement W8-3 scalar play and W8-4 deterministic arithmetic/export against the frozen contract, then full actual validation. | TODO |
| Before W8 integration/closure | Define and test rate/latency/play ordering, persistent motor/output states, unwrap, stops, width0 and grid invariance; frozen ideal/delayed/backlash comparison. | TODO |
| Physical applicability prerequisite | Measured fitting BLOCKED, admitted observations0; hardware patterns/backlash/uncertainty not established. | Carried; not PASS |
| Policy prerequisite | CP-L1-002 OPEN; [issue33](https://github.com/egementuylu/Adaptive-UAV-Communication/issues/33) still appears in the open-issue query. | Carried; no policy approval |
| Studio integration prerequisite | New-science pin compatibility not run. | DEFERRED |

No new scientific-code defect is established by this bounded audit.
This change does not implement Week8, close its gate, merge itself or alter
repository settings. Only documentation corrections and this evidence report
are proposed.
