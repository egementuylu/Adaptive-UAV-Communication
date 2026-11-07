# CP-L1-002 actual Windows MATLAB execution — 2026-11-07

Tested source commit: `8c2660aee051a61dea9af1ec455c1fb2581693d7`.
PR #31 head was verified against GitHub before execution and again afterward.
GitHub already reported PR #31 merged, merge commit / current main:
`aab9c75e59ef20fba7e8a0bba0c291c77a9f9b4b`.
This evidence is submitted separately; no merge was performed during this work.

## Environment and invocation

Windows, MATLAB R2024b Update 9, version 24.2.0.3212159, installation
`E:\matlab`. Exact runtime version and installed products are in the diary.
The PATH default was a different R2026a installation, deliberately not used.

A separate Git clone with `core.autocrlf=false` was clean before adding
the evidence runner. All tracked source/config/test/demo files were unchanged.
The existing `E:\Adaptive-UAV-Communication` checkout and its untracked
`outputs/` and `tmp/` were not modified.

Executed from the clean clone root using PowerShell:

```powershell
& 'E:\matlab\bin\matlab.exe' -batch "addpath('docs/weekly/evidence/cp-l1-002-2026-11-07'); runEvidence" 1> docs/weekly/evidence/cp-l1-002-2026-11-07/stdout-user.txt 2> docs/weekly/evidence/cp-l1-002-2026-11-07/stderr-user.txt
```

MATLAB process exit code: **0**. `stderr-user.txt` is empty.
`stdout-user.txt` and `matlab-diary.txt` preserve actual output, including
an incidental Git ownership warning from the runner's `system('git rev-parse HEAD')`.
This Git command failed because MATLAB ran as the normal Windows user while
the clone was created by the restricted execution user. It did not affect
MATLAB execution. Commit identity was independently verified from the shell
and remote PR ref. No MATLAB error stack was emitted.

An initial restricted-user MATLAB launch produced no output and was stopped;
its empty `stdout.txt` / `stderr.txt` are retained. The successful run used
the normal Windows user context. These are not two completed test runs.

## Actual results, in execution order

| Suite | Total | Pass | Fail | Incomplete |
|---|---:|---:|---:|---:|
| test_rf_baseline | 7 | 7 | 0 | 0 |
| test_geo_rf_slice | 3 | 3 | 0 | 0 |
| test_shared_tracker | 11 | 11 | 0 | 0 |
| test_shared_tracker_links | 13 | 13 | 0 | 0 |
| test_cp_l1_002_overhead (new) | 5 | 5 | 0 | 0 |
| **Total** | **39** | **39** | **0** | **0** |

`startupProject` ran first. The demo was executed via the requested
`run('experiments/demo_cp_l1_002_overhead.m')` and completed with **DEMO PASS**.
No source bug was observed in this execution; no implementation fix was made.
Passing these suites is not an exhaustive independent scientific review.

## Artifacts

- `test-results.csv`: individual test names, results and durations.
- `demo-diagnostics.csv`: full 24-row diagnostic table at CSV precision.
- `demo-1.png`: actual MATLAB figure exported at 150 dpi; visually inspected.
- `demo-1.fig`: editable MATLAB figure.
- `demo-workspace.mat`: demo table, configuration and final diagnostic structures.
- `test-results.mat`: MATLAB test result objects.
- `runEvidence.m`: the exact runner used, including its incidental Git warning.
- `SHA256SUMS.txt`: artifact hashes (excludes itself).

## Interpretation boundaries

All numbers are **ASSUMED, UNVALIDATED SYNTHETIC DIAGNOSTICS**. The two
85 / 89.9 degree thresholds are sensitivity variants of the same pan-hold
policy, not an approved comparison of independent controllers.
Video P95 is 30 dB in all 24 cases (the configured attenuation cap).
The fraction above 3 dB ranges from 0.125 to 0.275 and includes initial
acquisition; it is neither packet loss nor link availability.
All reported sampled pan-rate exceedance counts are zero; this does not
validate continuous actuator motion, hard stops or cable wrap.
The plotted azimuth discontinuity at 0/360 degrees is a wrapped-angle
display, not evidence of a physical instantaneous motor rotation.

**CP-L1-002 remains OPEN. Field safety and physical policy approval are
not established. No motor commands, measured antenna validation, or
scientific policy ranking are authorized by these results.**
