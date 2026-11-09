# Week9 supplied Claude review and finding disposition

2026-11-09, Codex AI remediation. Supplied DOCX reviews merged645fa8e and
reports bounded synthetic software/evidence PASS, MATLAB NOT RUN by reviewer,
conditional Week10 readiness with one P1 interpretation correction. Reported
counts:0P0,1P1,6P2,3 informational. Its Python194/full independent batch-Gaussian
and tracker recomputations are REVIEWER CLAIMS, not Codex executions or human
signatures. Reviewer model identity is supplied metadata, not authenticated here.

Original DOCX SHA256:
3f69dc5f18915c5dee5018daeaee50525753ed376f411a86b14630a31b8b365f.
[Extracted report](../../evidence/week09-claude-remediation-20261109/claude-report.txt)
preserves paragraph/table text in original order; layout is not reproduced.
Original DOCX is unchanged. This is retrospective AI review, not pre-merge
review/Student A/B acceptance or a new weekly gate decision.

| Finding | Disposition and evidence |
|---|---|
| F01 P1 correlated disturbance and video-specific ranking | Addressed in COMPARISON_REPORT/COMPLETION_PACKET. Independently recomputed successive-difference RMS[0.974946,0.283545,0.103243]m vs independent equal-power expectation[1.991433,0.992368,0.499349]. Smooth errors suppress CV finite-difference noise; ranking is fixture-specific. Archived unoffset telemetry mean attenuation follows CV<Kalman<Hold for all moving cases; video's offset changes that ordering. Claude's400-seed white-noise diagnostic NOT rerun or promoted to project results. No score/input/parameter changes. |
| F02 P2 RF has little discriminatory power | Addressed as interpretation/data-use boundary: maximum inter-method mean attenuation spreads0.005641dB telemetry/0.007262dB video. No claimed statistical/physical significance or useful LQE signal. Week9 RF differences/rankings cannot select a Week10 predictor/quality threshold without separately predeclared justification. No Week10 code/design started. |
| F03 P2 index semantics | Clarified in WEEK09_OBSERVATION_INDEX_SEMANTICS: API latestObservationIndex is1-based filtered-row ordinal, comparison observations index is original0-based sample ID, baseline replay index is1-based ordinal. Join available exported records by(caseID,measurementTime_s). Dropout d20 maps ordinal16 to original19. Existing immutable schema/exports unchanged; explicit-original-ID column/version migration deferred to a scoped consumer change. Documentation clarification does not claim a new schema version. |
| F04 P2 weak update tests | Addressed: low-noise wrong-velocity-prior convergence actually exercises update; separate dt2 hand oracle verifies gain/state/full covariance blocks. Original tests/evidence retained. |
| F05 P2 approval wording/timing | Accepted evidence-quality note. Exact owner answer“devam” to explicit bounded-closure question is retained verbatim; no stronger“evet” fabricated. Existing record already discloses PR94 was merged when rechecked. GitHub proves merge time, not question time; no new timing inference or retrospective pre-merge approval. Existing contextual closure authorization is not replaced by reviewer conjecture; no new owner affirmation claimed or gate silently changed. |
| F06 P2 old status text | Addressed with per-document historical-checkpoint labels in baseline design/Kalman and replay reports and explicit labels in implementation. Immutable execution logs and original source identities not rewritten. |
| F07 P2 overflowing norm comparison | Addressed and actually reproduced: old645fa8e accepts large asymmetric R; new source rejects week09:InvalidSpec. Both R and covariance symmetry compare normalized matrices before subtraction/norm; PSD check likewise uses scaled eigenvalues/norm. Algebraically identical1e-12 absolute/relative bounds, no tolerance relaxation, clipping or jitter. Tests retain valid realmax*.6 covariance and reject asymmetric large R; small-matrix absolute floor unchanged. |
| F08 shared oracle assumptions | Accepted limitation. Separate scalar/event arithmetic is not independent physical-model validation. Supplied reviewer batch-Gaussian result remains attributed to reviewer only. |
| F09 near-truth starting pose | Clarified: recorded initial transient is not general large-error acquisition validation. No unplanned acquisition experiment or frozen-pose tuning. |
| F10 Studio | Deferred scoped integration/maintenance: pin unchanged,new Week9 compatibility NOT RUN,old MERGE_GATE text drift remains. No Studio consumer/pin/policy change fabricated. |

## Actual Codex verification after correction

Clean executed sourceb4b8833c7b197f66c769fb7271414e1178ba3e81:
MATLAB R2026a Update5 PCWIN64 177 PASS,0failed/incomplete,exit0;
full Python3.11.1 194 PASS,exit0. Two new full comparison exports pass all
80 observations/1212 decisions/4824 tracker-RF rows and12+24 summary groups.
All five CSVs byte-identical between runs AND to the original frozen comparison.
No evaluation tuning; old numerical evidence not relabeled as new source.

Old/new asymmetric-R reproduction actually executed in MATLAB. Two earlier
diagnostic launches failed before tests because a hyphenated script name was
parsed as subtraction; corrected valid filename/explicit root succeeded.
Failure logs retained, no failed launch counted PASS. Full logs/results,
source Git-blob SHA256, diagnostics and repeat digests:
[execution](../../evidence/week09-claude-remediation-20261109/execution.json).
The reused runner's Week6 footer is historical, not current weekly status.
Later changes docs/evidence only. This run does not authenticate Claude's
reported runs or rerun its400-seed diagnostic.

Existing owner-approved Week9 bounded synthetic closure is preserved.
Measurements0,fitting BLOCKED,physical applicability not established,
CP-L1-002 OPEN,Studio new compatibility NOT RUN. Corrected-head Claude follow-up
NOT RUN; optional human review NOT DONE. No Week10/LQE/predictor selection,
hardware,policy,settings or new gate closure. Resolve mandatory interpretation
issue before using Week9 as Week10 input; these corrections remain proposed
until this PR is merged. Optional noise-spectrum/acquisition studies require
their own frozen designs before scoring.
