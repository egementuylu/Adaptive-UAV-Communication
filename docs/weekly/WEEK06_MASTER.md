# Week06 engineering log

Current status: CLOSED / OWNER-DIRECTED (2026-11-09), bounded synthetic
software/experiment/quality scope. Human reviews are optional under the owner
amendment; absence is NOT DONE, not a progress blocker. Measured fitting
BLOCKED, admitted observations0, CP-L1-002 OPEN; no physical model freeze.
See WEEK06_REVIEW.md and
../reviews/OWNER_DECISION_20261109_WEEK06_CLOSURE.md. Earlier entries below
retain historical scope/status and do not override the current decision.


2026-11-09 — Codex AI, owner-requested execution. Fresh isolated science checkout
from live main `342ab5f8f7f4f058ad9476261d9e728fee75c03d`. No pre-existing Week06
records in this tree. Existing roadmap specifies calibration/held-out validation.
Started ACTIVE/PENDING with a synthetic fixed-prediction scoring increment;
measured fitting remains BLOCKED. See PLAN, RESEARCH and IMPLEMENTATION.

## Verified Week5 closure and precise carry-forward

PR67 remediation is on main via `754ba6e5a67a7b1ba32b64656739ad942626ab94`;
PR68 evidence via `0291260e8dff8e841a97d16b792ab57da6778d88`;
PR69 closure via `342ab5f8f7f4f058ad9476261d9e728fee75c03d`.
Actual closure decision is in OWNER_DECISION_20261109_WEEK05_CLOSURE.md:
CLOSED / OWNER-DIRECTED, synthetic software/data QA only. It carries forward
the original six scientific gates. This audit respects that bounded closure.
Archived evidence reports official MATLAB R2026a U5 110/110 PASS, Python 140/140
PASS and canonical read-only reproduction at `754ba6e5...`; these are previous
executions, not new raw reruns. PR68 CI run 42527357302 was checked live SUCCESS.
GitHub reviews for PR67/68/69 were checked live: each has zero submissions.
Student A/B independent current-head approvals remain absent/pending, and owner
operational closure does not retroactively supply those reviews.

Outstanding: human source/model/code explanation, physical applicability and
LOS/Fresnel/height evidence, independent flag/normalization/firmware review,
split/correlation acceptance, antenna/configuration evidence and model freeze.
B0 diagnostic only (no recovery-independent holdout, endpoint BOUNDS_UNVERIFIED);
B1 blocks candidates only; S1 secondary; 0 accepted measurements, fitting false,
CP-L1-002 OPEN. Existing partition/registry policy is not changed.

Studio live main `5ad2b49c5a4192c4b91a78abddd9b5e5a117196e`; pinned science
`c88e9bdf9388c41ae7ea85e6e300aec92225f668` remains intentionally separate.
No Studio change/compatibility execution in this increment. A pin update needs
its own reviewed PR and actual compatibility evidence; Week5 closure alone is
insufficient. No original E: checkout, raw BIN, Claude output or historical
evidence directory was changed. New execution evidence will be recorded below.

## Actual execution and final review handoff

Tested clean source `e410b9bc96472320dc1d930c30aee65c90f97052`:
MATLAB R2026a U5 (26.1.0.3346908), PCWIN64, **119/119 PASS**, zero failed or
incomplete, exit 0; checkout clean before and after. Nine new tests. Restricted
startup initially failed before any tests; normal-access retry succeeded.
Python 3.11.1, numpy 2.3.5, matplotlib 3.10.7, pymavlink 2.4.50: **140/140 PASS**,
zero failures/skips. Python does not execute the new MATLAB module.
Evidence: `evidence/week06-synthetic-validation-20261109/`, exact commands,
individual results, scrubbed logs, declared transformations and SHA-256 manifest.
Week5 archive manifest verified against 17/17 committed Git blobs; no changes in
scientific code/config/tests/workflows between its tested source and closure.
Live milestone list and existing Week6/Week06 PR search were empty at audit.

Subsequent commit adds documentation/evidence only. No new raw rerun, physical
measurement, measured fit, Studio GUI/compatibility run or student review claimed.
Keep draft; resolve the live final head for the independent reviewer using
WEEK06_REVIEW_TEMPLATE. Current-head independent review and distinct owner
pre-merge decision remain PENDING. Next implementation is W6-3 synthetic
calibration-only fitting after model/contract review; measured fitting stays
blocked by the explicitly carried prerequisites.

## 2026-11-09 — reproducible synthetic experiment increment

PR71 was verified merged at ab6341b83f8802866a1598f2fefe25783b82f3ef.
This increment starts there and adds a frozen two-link, three-case benchmark,
sample/prediction CSV, separate model/partition metrics and source metadata.
Actual source d669fa638a8a21beb7b55fff7412d44e2fadfbe1: clean full MATLAB
R2026a U5 129/129 PASS, zero failed/incomplete; Python 140/140 PASS. Two
actual exports agree byte for byte. See WEEK06_EXPERIMENT.md and
evidence/week06-experiment-20261109 for design, evidence and limitations.
Subsequent changes are records/evidence only. This implements the software
part of exit gate 3; student cross-review and owner disposition remain PENDING.
No new scientific acceptance, measured fitting or Studio pin update.

## 2026-11-09 — independent implementation audit and completion packet

Python standard-library arithmetic verified all 120 archived synthetic samples
and 24 metrics without calling MATLAB. Actual source
4ee5336f025ec616524f7181f450d18641418854: Python 145/145 PASS, MATLAB R2026a
U5 129/129 PASS (zero failed/incomplete), clean checkout, exit 0. Evidence in
evidence/week06-export-audit-20261109; subsequent records/evidence only.
WEEK06_COMPLETION_PACKET maps all five original gates to evidence and the
remaining human/scientific decisions. Same AI author, not independent student
approval. Week6 remains ACTIVE/PENDING; measured calibration BLOCKED.

## 2026-11-09 — robustness and misspecification study

Following the owner's request for deeper assessment before Claude review,
added a frozen 7-case/20-seed/two-role study, 280 attempts and 13,440 samples.
Actual MATLAB source 332f137a3bef4214489be83b18e034bdcea5ae10: 132/132 PASS;
two exports byte-identical. Python source 1d579a02fa83833c7ef08ffa55675d29a66f46c6:
148/148 PASS; independent arithmetic verifies every run and all 22 retained
nonpositive-slope rejections. MATLAB/config unchanged between these sources.
See WEEK06_ROBUSTNESS_REPORT for results, conditional summaries, assumptions,
limits and Claude/Student A/B review handoff. Positive slope alone is not a
sufficient applicability guard: narrow support produced unstable large slopes.
No threshold was invented to hide this finding; no held-out model tuning.

## 2026-11-09 — predeclared fixed/floating-intercept comparison

PR74 merge aa3ce4e6fbbe29eeb3f8994db306ba4ff455b74b verified. New design
committed before execution: two calibration-only candidates, fresh seeds
101–120, same seven ASSUMED generators; no model winner or threshold selected.
MATLAB source 7932a1c8ce393315b9f7aa589d96eeb5f78ac24e: 136/136 PASS and
two byte-identical exports. Python source c9fc1828b3c98584e8e9ea7b7664403fd62b48b7:
151/151 PASS, all 280 paired attempts arithmetically verified, retaining 28
fixed and 20 floating rejections. MATLAB source unchanged between those SHAs.
WEEK06_MODEL_COMPARISON_REPORT gives paired-subset counts and conditional
errors: a free intercept is not a general improvement and does not cure narrow
support. No automatic selection, model freeze, measured admission or gate
closure. Claude and Student A/B review remain pending.

## 2026-11-09 Claude report and corrective increment

Owner supplied Claude AI review on main 641d46b: CHANGES REQUIRED, equations
and independent Python arithmetic verified, MATLAB NOT RUN by reviewer.
WEEK06_CLAUDE_REVIEW_DISPOSITION maps every C/M/H finding to correction,
explicit contract or unresolved human decision. Raw rejected diagnostics,
serialized design, symmetric sensitivity, driver/boundary tests, canonical
labels, atomic output/source guards and cross-guard covariance are addressed.
All-attempt narrow-case medians are -67.8469 / 6.70964, not the prior
five-survivor 198.1 / 114.3. No applicability comparison follows from that subset.
MATLAB at 0e11da1: 141/141 PASS, zero failed/incomplete, two identical model
exports plus robustness export. Python at ed0915b: 154/154 PASS. Historical
evidence unchanged; new bundle evidence/week06-review-remediation-20261109.
Corrected-head Claude/Student A/B review and owner disposition still PENDING.

## 2026-11-09 second review low-priority followup

Owner supplied Claude re-review of e9f7f3d: eleven findings resolved and two
partial; technical scope ready for human review, not approved. Remaining four
small points addressed in WEEK06_SECOND_REVIEW_FOLLOWUP: truthful fixed-model
near-zero floor semantics, startup/propagation shadow checks, exact-source
config comparison and config schema 2. Actual source 291f227: MATLAB142/142,
Python155/155 PASS; fresh experiment CSVs equal prior preserved rows exactly.
Week6 remains ACTIVE/PENDING; human acceptance and measured blockers unchanged.
