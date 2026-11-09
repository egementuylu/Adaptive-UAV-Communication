# Week 7 synthetic completion checkpoint - 2026-11-09

Current authoritative disposition: CLOSED / PASS for bounded synthetic scope.
Owner approved PR81 merge, synthetic closure and Week8 entry; merge51faab3.
See ../reviews/OWNER_DECISION_20261109_WEEK07_CLOSURE.md. Criterion6 below is
now satisfied by that separate owner decision; readiness checkpoint retained
historically. Hardware applicability and scientific carry-forward remain open.

## Historical pre-closure readiness checkpoint (superseded)

Disposition at that checkpoint: READY FOR OWNER DISPOSITION for the planned synthetic scope;
Week7 remains ACTIVE / PENDING. No owner closure or hardware PASS invented.
PR80 is merged as `20b627d52acfc895804b26547608298b0cdefe7d`.
Codex AI authored implementation and this checkpoint. Student A/B review
NOT DONE, optional under the approved owner preference; not a blocker.

## Plan criteria mapped to evidence

| Criterion | Evidence and disposition |
| --- | --- |
| 1 axes/equations/parameters/provenance | Implementation/research documents and explicit frozen ASSUMED patterns; synthetic scope satisfied, measured applicability unavailable |
| 2 reproducible static 3D package | 47 shared poses / 94 separate link rows, source/design metadata; PR80 identical repeats, fresh export unchanged; satisfied |
| 3 analytical/edge/invalid tests and oracle | Boresight/half-power/wrap/high elevation/vertical/combined offsets/cap; nonfinite pattern fields and direction rejected; separate Python arithmetic verifies94 rows; satisfied |
| 4 link separation on common pose | New integration test changes video pattern, requires identical full telemetry result and mount pose; satisfied; no common-pointing optimization or new policy |
| 5 actual validation | Clean source efc8d02, MATLAB148 PASS / 0 failed / 0 incomplete, Python166 PASS, fresh94-row export/arithmetic PASS, exit0; archived manifests; satisfied |
| 6 completion and owner decision | APPROVED for bounded synthetic scope by the separate [owner decision](../reviews/OWNER_DECISION_20261109_WEEK07_CLOSURE.md), recorded in merged PR82; physical applicability remains unavailable |

## Additional findings corrected before readiness

- Python assertions are part of this narrow auditor's validation. Running with
  -O/-OO formerly could remove them and report PASS. Optimized invocation now
  fails explicitly; subprocess regression verifies nonzero exit. Use normal
  `python -B`, not optimization. This is not a claim about other auditors.
- CSV reader now requires the exact frozen header and rejects extra cells;
  duplicate-column and surplus-value negative tests pass. CSV file is closed.
- Exporter resolves/tracks its startup and helper functions before executing
  startupProject, instead of checking only afterward. No generic secure-loader
  or sandbox guarantee is claimed; cwd/root and clean checkout are explicit.
- New MATLAB tests directly cover the earlier acos endpoint bug, simultaneous
  local yaw/elevation at high tilt, nonfinite inputs and full link isolation.

## Actual clean-source execution

MATLAB source `efc8d029ba185e7cadb93f1914a62659a468a229`, tree
`fd0f671dab854a64479bbcd57ba3fa7872fc7ead`; R2026a U5 PCWIN64,
148 passed, zero failed/incomplete; full-suite and export exit0.
Python3.11.1: 166 passed, exit0, including three new fail-closed regressions.
Commands: `addpath('scripts'); run_week06_validation('NEW_EXTERNAL_OUTPUT')`,
`export_week07_orientation('NEW_EXTERNAL_EXPORT')`,
`python -B scripts/week07_orientation_audit.py EXPORT_DIRECTORY`,
`python -B -m unittest discover -s scripts -p 'test_*.py' -v`.
The historical runner's Week6 status banner does not decide Week7 status.

New CSV matches prior repeated numerical export byte-for-byte; no change to
design, gains or fitted parameters. It reuses the existing archived CSV, with
new source metadata in `evidence/week07-gate-readiness-20261109/` plus full logs,
test rows, source hashes and reuse digest. New committed docs/evidence follow
execution; no tested MATLAB/Python function changes afterward.

## Remaining dispositions and limits

The separate owner decision above closes the bounded synthetic Week7 scope;
this packet supplies test evidence, not the authorization itself. Hardware antenna pattern/roll/polarization,
source-backed applicability/uncertainty, measured fitting/admission and
actuation remain unavailable. Accepted measurements=0, fittingAuthorized=false,
CP-L1-002 OPEN. Studio pin unchanged; new-pin compatibility, GUI, hardware,
raw BIN rerun and measured fitting NOT RUN. These missing physical claims are
not being converted to synthetic software blockers or waived by readiness.
No Week8 module, model winner, automatic merge or administrative change.

## Retrospective provenance clarification 2026-11-09

The historical execution SHAs efc8d02 and3e036b5 do not resolve through current
GitHub commit endpoints (422). Preserve their original local execution identities;
do not relabel old CSVs as newly exported. Week8 published0607ce1 validates the
then-current Week7 code; the combined-review correction adds a fresh full160-test
MATLAB run at a published matching tree. No fresh Week7 export is claimed.
See [combined review disposition](../reviews/WEEK07_WEEK08_CLAUDE_DISPOSITION.md).
