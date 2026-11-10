# Week11 exit and Week12 entry audit — 2026-11-10

Codex AI. Live science main4e3945a376ede479e02dc4b3c96f1c27c5de3176;
Studio main2350d23098b68e6eead48148672c64ce7900acfc. Existing Week11
closure PR107 merged07:47UTC; no additional closure operation needed.
Read PROJECT_RULES,PROJECT_DECISIONS,PROJECT_CONTEXT,14-week roadmap,
Week11 plan/review/packet/design/report,Claude disposition and owner closure.
Referenced chat contains planning handoffs, not execution/approval evidence.

## Week11 criteria and review

1 baseline inventory: configured target,wire demand,capacity,goodput separate;
PR103/105/106 preserve physical/header/capture uncertainty.
2 estimator: explicit saturated-probe/freshness/clock/unknown contract and
independent synthetic replay; actual RF deployment not established.
3 budget: equality/zero/unknown/overflow checks and separate telemetry link.
4 six-case frozen finite queue: conservation/repeats; PR105 explicitly
discloses dt1 discrete6.4/14.4Mbit versus continuous2.8/10.8Mbit drop artifact.
Not physical packet loss or validated Week12 policy feedback.
5 actual archived source110bc91 MATLAB203/Python209 PASS; entry audit rechecks
195 scientific files unchanged on main,79 historical evidence hashes,
203 archived all-PASS rows and115observation/510decision/120queue/6summary replay.
New Week12 full MATLAB207/Python209 run also preserves all existing regressions.
6 report/review/owner closure: existing exact conditional owner instruction
and distinct record in OWNER_DECISION_20261110_WEEK11_CLOSURE.md, mergedPR107.
Human Student A/B review NOT DONE/optional, supplied Claude AI report attributed
with actual READ/RUN/NOT RUN boundaries; corrected-head Claude NOT RUN.

Conclusion: preserve CLOSED/PASS ONLY for existing bounded synthetic Week11
scope; not an unconditional physical/video/network/QoE acceptance. No signature
or new owner decision inferred. Measurements0,fittingAuthorized=false;
physical calibration/fitting BLOCKED,CP-L1-002 OPEN,CP-LQE-001 unaccepted/
unimplemented,actual camera cadence/operational server playback unverified.

## Complete issue triage

Initial all-state REST issue scan: science107 entries across100+7 pages,
106 PRs and ONE issue (#33,open),zero closed issues. Studio21 entries,
all21 merged PRs,zero issues. No open PR in either repository. Milestones
open/closed empty in both; only default labels; #33 initially unlabeled,
no milestone/assignee. Full branch/last100science PR/recentCI snapshot archived.
All initial scan results are time-specific; new issues below were then created.

| Priority / issue | Decision | Evidence and dependency |
|---|---|---|
| P0 | None identified in reviewed scope | No failing current main CI or unresolved startup blocker; not physical safety certification. |
| P1 #108 (new) | Week12 required | Causal observation adapter/full matched experiment/reference/exports missing after kernel; blocks Week12 completion. |
| P1 #109 (new) | Carry-forward; physical/QoE BLOCKED | Week11 PR103/105/106/107 and Studio19/21 do not establish RF calibration,camera cadence,network loss/decoder QoE. Does not block isolated synthetic work. |
| P2 #33 | Keep open,defer outside bitrate startup | PR34/37/38/39 and S1 refined evidence delivered numerical diagnostics; policy/mechanical F2/F7/F10/N2 remain unresolved. Later synthetic prediction tests do not accept physical policy. Current triage comment updates historical draft/human-review language. |
| Duplicate / closable issues | None | #33 includes unresolved policy scope; diagnostic subwork already delivered is acknowledged,not used to close entire issue. PRs are not counted as remaining issues. |

GitHub labels: #33 documentation, #108/109 enhancement; priorities explicit in
titles/table. No invented Student GitHub identities or automatic assignments.
No milestone was fabricated to imply prior scheduling. #109 is separate from
#33 (video measurement admission vs tracker policy),not a duplicate.

## PRs, branches, CI and Studio

Science PR102..107 all merged; recent Week11 source heads preserved on
feature/week11-video-budget164eba3,feature/week11-capacity-queue63e8820,
fix/week11-claude-findingsd29ff53,docs/week11-h264-timing60df594 and
docs/week11-owner-closuree209f0d. They are historical branches,not new blockers.
Science main CI42777784597 SUCCESS. Studio PR18..21 merged; main CI
42776978203 and42776978159 SUCCESS; inspect job skips separately from workflow
conclusion. PR107 zero GitHub reviews; optional human review not invented.

Studio science pin117b905 stays independent. PR18 compatibility,PR19 actual
packaged MATLAB execution and PR20/21 saved-result warning/restart evidence
retain original source002ca488/science117b905,not relabeled latest science.
Current pure MATLAB kernel changes no consumed output/schema/adapter;
no Studio PR or pin bump warranted. Capacity/queue UI not integrated/tested.
If a consumer is later requested: typed adapter/schema+pin,real MATLAB/API/
Node/lint/build/package/form/restart tests required in a separate scoped PR.

Reproduction and startup results in [implementation](WEEK12_IMPLEMENTATION.md),
[entry audit](../../evidence/week12-startup-20261110/entry-audit.json) and
[snapshot](../../evidence/week12-startup-20261110/github-snapshot.json).
