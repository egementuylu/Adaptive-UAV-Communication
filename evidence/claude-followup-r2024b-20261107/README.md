# Claude follow-up: real MATLAB evidence — 2026-11-07

Tested source commit: `96e16cc8e4b5072d08f613335de4b191558478ef`.
Base main: `3302c613de59f9d5e8694c6081812f9d8e64c1e9`.
Windows MATLAB 24.2.0.3212159 (R2024b) Update 9.
Run started 2026-11-07 11:32:39 UTC in a separate project-workspace worktree, not E:\Adaptive-UAV-Communication.
The log records exact HEAD and an empty git status. Status remained empty after execution.
The evidence commit changes only this new evidence directory; it is not a new source test.

## Actual results
- Six suites: 7 RF + 11 shared tracker + 3 geometry/RF + 13 shared tracker links + 5 overhead + 9 metric/envelope = **48 PASS, 0 FAIL, 0 INCOMPLETE**.
- Demo: **24/24 cases**, complete phase/link summary, 50 columns.
- Sensitivity: **96/96 cases** (3 output steps x 2 command steps x 2 latencies x 2 crossing times x 4 signed misses).
- Process exit code **0**; final log line explicitly reports completion. No project-test failure occurred in this final run.
- On-grid and off-grid direct crossings and +/-1cm misses are marked unresolved; none of the 12 off-grid exact-crossing sensitivity cases reports resolved=true.
- Sampled pan acceleration violation is now visible in **24/24** baseline rows; maxima grow from 600 to 3000 deg/s^2 as output step shrinks from 0.1 to 0.02s. These are finite differences of a model with unbounded acceleration, not motor measurements.
- Stop/cable estimates change under +/-1cm miss and remain direction-convention-dependent. No both-tie controller optimization or minimum achievable twist has been implemented.
- Exit video P95 in the baseline still reaches about 17.08dB and is now in the summary, together with all telemetry phases. No tracking-performance improvement is claimed.

## Reproduce
From a clean checkout of the tested SHA, run:

```matlab
addpath('scripts');
run_cp_l1_002_review_validation('../new-review-evidence');
```

Choose a NEW output directory. The runner refuses an existing one, records HEAD/status/version, writes three CSV files, and lets test/demo errors fail MATLAB batch execution. The wide console table is preserved in matlab.log; individual results are in test-results.csv. No persistent MATLAB path changes, toolbox installation or hardware access was used.

## Retained development failures
development-demo-failure.log: development working copy passed 48 tests, then failed with dissimilar structure assignment when adding the expanded table. Fixed before the tested source commit.
development-runner-failure.log: first evidence runner stopped at git identity/status assertion before tests. Fixed before the tested source commit.
A restricted MATLAB launch also failed before MATLAB startup (filesystem inconsistency); a permitted launch succeeded. Development runs were followed by the clean commit-specific final run above. No failed attempt is evidence of a project-test failure.

## Integrity and limits
.gitattributes disables text conversion only in this new directory. SHA256SUMS.csv records byte lengths and SHA256 for the six uploaded data/log files. Original evidence/pr34-r2024b and Week3 logs are untouched.
No figures were regenerated in this follow-up; numeric exports and raw MATLAB console are supplied.
The 1m exclusion radius and >=90deg criterion are ASSUMED straight-segment resolution heuristics. They do not prove continuous-time peak-rate observability.
**CP-L1-002 POLICY OPEN.** No constrained controller, physical motor/cable/encoder model or field safety is accepted. N2 and the full invalid-input test matrix remain partially open; Claude re-review and Student B/Week4 human gate remain pending.
