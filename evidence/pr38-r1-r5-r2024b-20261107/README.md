# PR38 R1–R5 follow-up — real MATLAB R2024b evidence

Tested source: ecdd92f2034ff234f18315fef56f01d31d51223a.
Base main rechecked: 3302c613de59f9d5e8694c6081812f9d8e64c1e9.
Windows MATLAB 24.2.0.3212159 (R2024b) Update 9. UTC start 2026-11-07 11:54:45.
The evidence commit adds only this new directory; executable/config/test files are unchanged after the run.

## Actual execution

- **53 PASS, 0 FAIL, 0 INCOMPLETE** (six suites: 7/11/3/13/5/14).
- 24/24 baseline cases, 50 columns; 96/96 sensitivity cases.
- MATLAB process exit **0**, recorded by the PowerShell parent in execution.json.
- Empty pre-run and post-run git status, recorded in execution.json and MATLAB log.
- Raw Week3 log before and after equals committed blob 04e3fe0d7f3e3abd0944e879f40f959560bf3191.
- New tests include R1's fast-close counterexamples (30m/s at 1.01m, 15m/s at 1.5m), positive heuristic pass for 15m/s at 5m on/off grid, and window/envelope/phase guards. No project test failure occurred in this final run.

## Semantics and numerical decision

losAzRateFullyObservable was removed from ACTIVE outputs and replaced by losSampledRateHeuristicPassed. Historical evidence is unchanged and retains historical schema.
Required ASSUMED controls: losResolutionRadius_m=1 and losMaxInterval_deg=20 (must be >0 and <=20). Missing controls now error; there is no silent zero-radius fallback.
A pass means this sampled linear-EN heuristic passed; continuousLosRateObservable remains false. It does not certify peak rate, curved intersample motion, encoder state or physical safety.

Sensitivity factor maximum spans (overhead / exit video P95, dB):
- output step: 1.3821 / 0.22378
- command step: 0.55875 / 0.79326
- latency: 0.73309 / 1.4448
- crossing alignment: 0.88575 / 0.66926

The predeclared ASSUMED output-step target is 0.2dB for both phases: **NOT CONVERGED**.
Roughly +/-1.5dB is an empirical caution band for this sweep, NOT a confidence interval or a global error bound. It does not justify ranking small differences or claim general convergence. Other speeds/heights/thresholds still need study. The 53 tests passing validates the tested diagnostic behaviour, not the numerical convergence of all scenario metrics.

## Clean checkout and raw evidence

The repository attributes mark the historical CRLF Week3 raw log as text eol=lf, causing a normalization-only dirty status in some checkouts.
The isolated final test clone used this LOCAL .git/info/attributes entry:
docs/weekly/evidence/week03/2026-11-03_parser-stderr.txt -text

This is an attribute override, not assume-unchanged/skip-worktree. It changes no file bytes and is not committed to the repository. execution.json records effective attributes and no-filter Git blob hashes before/after, both matching HEAD. All other source status checks remained active. No E:\Adaptive-UAV-Communication, user outputs/tmp, original evidence or raw log was edited.
The initial preflight attempts stopped before MATLAB: first on the normalization-only dirty status, then on a missing scoped git safe.directory option in the new raw-byte proof reads. The wrapper was corrected before the tested source commit. The final run above completed successfully.

## Reproduce

Use a separate clean checkout of the tested source SHA. If the raw-log normalization conflict appears, use only the local -text entry above, and verify the raw blob identity as the wrapper does.
From checkout root in PowerShell:

./scripts/invoke_cp_l1_002_review_validation.ps1 -MatlabExe 'E:/matlab/bin/matlab.exe' -OutputDirectory '../new-pr38-evidence' -ExpectedSha 'ecdd92f2034ff234f18315fef56f01d31d51223a'

OutputDirectory must be new and outside the checkout. The wrapper records the actual MATLAB process exit code; the MATLAB runner fails on failed tests/demo or nonempty source status. No persistent MATLAB path/toolbox change or hardware operation occurs.

## Integrity and remaining review

SHA256SUMS.csv covers every file here except itself, including README.md and .gitattributes. Files are uploaded as original bytes with text conversion disabled in this new directory.
No new figures are claimed; CSVs and full final MATLAB console are supplied.
Claude's CHANGES REQUIRED is not automatically superseded. Independent re-review is still requested.
N2's both-direction controller/minimum-twist optimization remains deferred; F2/F7/F10 remain OPEN.
**CP-L1-002 POLICY OPEN; Student B and Week4 human gate pending.** No physical motor/cable/field safety or measured antenna datasheet claim.
