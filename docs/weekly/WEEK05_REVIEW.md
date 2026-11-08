# Week05 independent review handoff

## Current disposition — owner-directed closure, 2026-11-09

**CLOSED / OWNER-DIRECTED**, bounded synthetic software and data-QA scope.
See [explicit owner decision and gate-by-gate carry-forward](../reviews/OWNER_DECISION_20261109_WEEK05_CLOSURE.md).
This supersedes the earlier operational ACTIVE/PENDING labels below. It does
not supply A/B review, a student explanation, model-freeze approval or measured
fitting authorization. Those items remain pending; no student approval is inferred.
Actual execution evidence: MATLAB 110/110 PASS and Python 140/140 PASS at
`754ba6e5a67a7b1ba32b64656739ad942626ab94`, plus raw reproduction in the completion
bundle. Main at recording is `0291260e8dff8e841a97d16b792ab57da6778d88`.
CP-L1-002 OPEN; accepted measurements 0; fitting BLOCKED; Studio pin unchanged.

## Historical preparation and review requests (retained)

## 2026-11-09 completion preparation (Codex AI)

See [current completion packet](WEEK05_COMPLETION_PACKET_20261109.md) and
`evidence/week05-completion-independent-ai-20261109/`. Clean main source
`754ba6e5a67a7b1ba32b64656739ad942626ab94` was actually run with MATLAB R2026a
U5: 110/110 PASS, 0 failed/incomplete; Python 140/140 PASS. Independent AI
raw reproduction matched all B0/B1/S1 export hashes and both B0/B1 selection
hashes; original raw hashes did not change. These are AI execution results,
not a student review or owner acceptance.

Owner selected preparation of a proposal keeping B0 diagnostic/sensitivity-only
and B1 blocks as validation candidates; no policy or split changed. B0 has no
recovery-independent holdout. Human review and the final named gate decision
remain PENDING. Week5 is ACTIVE/PENDING; fitting BLOCKED; CP-L1-002 OPEN.
The older handoff below is historical; current PR state must be resolved live.

## Earlier handoff (retained)

Gate ACTIVE / PENDING. Student B review: PENDING, no PASS or signature supplied.
CP-L1-002 policy OPEN. Week4 closure scope unchanged.

Student B should inspect this draft head and record its full SHA, read-versus-run
scope, date/name and PASS / CHANGES REQUIRED / BLOCKED with file/line findings.
Check primary-source versions and full model domains, units, synthetic assumptions,
slant-range geometry, far-field/Fresnel limitations, two link identities, unknown
threshold handling, n=2/anchor/decade reference oracles and negative tests.
Review Week3 raw-log availability versus parser/time/decoding readiness and propose
independent flight/segment calibration/holdout partitions before fitting is allowed.
Explain the selected model in your own words before any model freeze. Automated
MATLAB PASS does not pass this human gate or prove field performance.

Owner/Student A must separately review and explain source and results before merge.
This is Codex-prepared implementation/research, not a student-authored independent
review. No student approval is inferred from the owner's request to begin Week5.

Studio compatibility: additive scientific function/config/tests only; current
Studio science-link pin remains Week4. A later Studio PR after reviewed science
merge must explicitly move both pins and test its allowlist/schema/adapters.
Communication PR40/41 remain open migration history; do not close automatically.
