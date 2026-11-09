# Week6 to Week7 entry audit - 2026-11-09

Disposition: Week6 remains CLOSED / OWNER-DIRECTED, not blanket PASS.
Week7 startup may proceed within its synthetic scope. Author: Codex AI.

## Live repository and history checks

| Repository | Verified main | PR/branch state at entry |
| --- | --- | --- |
| Communication | `350c7ecea3f1af536c05607116e6f34e1a6cd1c4` | PR78 merged; no open PR; branch inventory read |
| Studio | `5ad2b49c5a4192c4b91a78abddd9b5e5a117196e` | PR17 latest main merge; no open PR; branch inventory read |

No Week7 branch was present in either returned branch inventory at entry.
Historical feature branches remain; no branch cleanup or history rewrite.
Both main branches reported protected=false in the branch API; no protection
settings were changed, and documented process is not enforced protection.

Week5 closure: [PR69](https://github.com/egementuylu/Adaptive-UAV-Communication/pull/69),
merge `342ab5f8f7f4f058ad9476261d9e728fee75c03d`, bounded software/data QA.
Week6 progression verified merged: PR70 validation foundation; PR71 synthetic
fitter; PR72 repeatable experiment; PR73 audit; PR74 robustness; PR75 model
comparison; PR76 Claude remediation; PR77 numerical/config follow-up; PR78
owner closure. PR77 merge `c51c89a082eda08192c1880420552c29ed808424`;
PR78 merge is current main. No duplicate closure commit is needed.

The referenced ChatGPT conversation was read directly; it promised verification,
not completed closure. The later merged owner decision is the current record.

## Week6 exit criteria, one by one

| Original criterion | Verified evidence | Disposition |
| --- | --- | --- |
| 1 equations / Student A explanation / Student B review | Plan/implementation, mathematical tests and recorded Claude AI findings; no Student explanation/signature supplied | Software scope documented; human work NOT DONE where absent, OPTIONAL under PR78 |
| 2 actual clean-source regressions | Archived 142 MATLAB and 155 Python PASS at `291f227`; fresh matching-tree reruns below | PASS for synthetic software; no hardware inference |
| 3 calibration-only fit, frozen holdout and FSPL comparison | Fitter/evaluator, repeat exports, 280 comparison attempts / 13,440 rows, 28 fixed / 20 floating rejections retained; schema/source audits and corrective PRs | Accepted bounded synthetic scope; no physical winner/freeze |
| 4 measured prerequisites | Approved owner record preserves fittingAuthorized=false, admitted observations=0, CP-L1-002 OPEN | BLOCKED / CARRIED, not waived |
| 5 joint acceptance / separate owner disposition | PR78 explicitly records approved bounded closure and optional human review | Owner disposition APPROVED; joint student acceptance not fabricated |

GitHub review submissions for PR69 through PR78 are empty. That does not erase
owner-supplied Claude AI reports recorded in the repo; those are AI review with
their stated READ/RUN/NOT RUN scope. Corrected-head independent human review
was not performed here. Its absence is not a progression blocker under the
[owner amendment](../reviews/OWNER_DECISION_20261109_WEEK06_CLOSURE.md).

Plan/master/completion/review/roadmap and workflow precedence were inspected.
Older ACTIVE/PENDING and mandatory-review statements remain dated history
subordinate to the current closure/owner amendment. The full-suite runner also
prints its historical 'Week6 ACTIVE/PENDING' banner; it is not the gate authority.
Do not turn that text into a new open/closed decision.

## Actual verification in this startup

Local clean checkout `619dea511490bfc1a9a745d840961aaf75de624a` has tree
`36b86502ac15811440512f5a441180d09dd80625`, equal to live main `350c7ec`.
GitHub comparison from executed historical source `291f227` to live main shows
only documentation/evidence differences, no scientific code/config/test change.
The runner's clean-before/after assertion passed before startup documents were
added. Source SHA and tree equality are both recorded, not conflated.

- Fresh MATLAB 26.1.0.3346908, R2026a Update5, PCWIN64: **142 passed, 0 failed,
  0 incomplete**, exit0. Full `runtests('tests','IncludeSubfolders',true)` via
  `addpath('scripts'); run_week06_validation('NEW_EXTERNAL_OUTPUT')`.
  Initial restricted startup failed before testing; normal-access retry passed.
- Fresh Python3.11.1 through existing qa-env: **155 passed**, exit0,
  `python -B -m unittest discover -s scripts -p 'test_*.py' -v`.
  Matplotlib used a temporary cache after the default cache was unavailable;
  no test failure resulted.
- Verified archive SHA256 against Git blob bytes: 7 evidence files,
  7 source files at historical executed SHA, 2 reused normalized CSVs.
  Archived test-results.csv contains 142 passing rows.
- Live main CI [42603273628](https://github.com/egementuylu/Adaptive-UAV-Communication/actions/runs/42603273628)
  SUCCESS, including dependency installation and regression step. PR77-head
  runs 42601743371 and 42601743581 SUCCESS. These are Python checks, not MATLAB.
- Studio [42501033558](https://github.com/egementuylu/Adaptive-UAV-Studio/actions/runs/42501033558)
  SUCCESS at current Studio main; inspected actual credential-free checks,
  private scientific integration and Windows packaging steps. Evidence integrity
  run42501033598 also SUCCESS. These certify that historical pin's CI scope,
  not compatibility with Week6 main.

Fresh logs, test rows, source/environment and integrity summary:
`evidence/week07-transition-20261109/`. Sanitized log transformations and original
digests are recorded; local originals remain outside the checkout. No fresh raw
BIN reproduction, measured fit, hardware or Studio GUI/compatibility execution.

## Remaining blockers and corrective path

| Blocked claim/action | Missing evidence and concrete next step |
| --- | --- |
| Measured RF calibration/admission | Establish response semantics, exact link/configuration and geometry, admissible observations, split/correlation adequacy and explicit fitting authorization before estimating measured parameters |
| Recovery-independent B0 validation | B0 without recovered data has no holdout; keep diagnostic/sensitivity-only; do not invent a split or clear recovery taint |
| Hardware antenna performance | Obtain exact antenna/band patterns and mounting/polarization/uncertainty evidence; keep new Week7 numerical fixtures ASSUMED meanwhile |
| Studio use of new science | Dedicated compatibility checkout/run and later pin PR; current pin stays `c88e9bdf9388c41ae7ea85e6e300aec92225f668` |
| CP-L1-002 physical policy closure | Separate evidence-backed overhead/mechanical policy decision; Week7 static work does not close it |

B1 blocks stay candidates; S1 secondary. No raw RSSI-to-dBm or radio-counter-to-PLR
conversion, no RFD868x-to-RFD900x transfer. These scientific limits block the
corresponding claims/actions, not the [synthetic Week7 plan](WEEK07_PLAN.md).
