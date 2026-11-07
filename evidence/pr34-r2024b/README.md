# PR #34 Windows MATLAB evidence — 2026-11-07

## Identity and isolation

- Original PR #34 head verified against GitHub and clone: `e8ce1462b72d360c0694c0c0d462a8f8afa73ea8`.
- Tested correction (PR #35): `355b1fb196d8101cbaadb3920954de86ffdbed0d`.
- Windows MATLAB `24.2.0.3212159 (R2024b) Update 9`, executable `E:\matlab\bin\matlab.exe`.
- Separate fresh clone under the Codex project workspace (`pr34-clean-test`). No access or changes to `E:\Adaptive-UAV-Communication` or personal Claude `outputs/`, `outputs/`, `tmp/` files. No motors or hardware used. `startupProject` adds nine session-only paths.
- Source changes are limited to PR #35. Evidence scripts are untracked during testing. Fresh Windows checkout also shows an unrelated pre-existing CRLF-only conversion in week03 parser stderr; it is excluded from both PRs.

## Real test results

| Suite | PASS | FAIL | INCOMPLETE |
|---|---:|---:|---:|
| RF baseline | 7 | 0 | 0 |
| Geometry/RF slice | 3 | 0 | 0 |
| Shared tracker | 11 | 0 | 0 |
| Shared tracker links | 13 | 0 | 0 |
| CP-L1-002 overhead | 5 | 0 | 0 |
| New metric/envelope | 6 | 0 | 0 |
| **Total, original and corrected commits independently** | **45** | **0** | **0** |

`original/console.log` is the original full process log; `console.log` is the successful final corrected run. CSV files contain individual outcomes/durations; MAT files retain MATLAB results with recorded diagnostics. No project-test failure stacks occurred.

Two evidence-harness failures are retained, not hidden: `original/harness-first-attempt.log` records a MATLAB test-array construction error before any tests ran, and `fixed-first-console.log` records a supplemental table construction error after 45/45 passed. Both were corrected and rerun successfully. The initial restricted launch failed before MATLAB execution with `System Error: File system inconsistency`; the permitted launch succeeded. `matlab-full.log` is an append-mode diary and contains multiple attempts; use the separate console logs for run boundaries.

## Reproduce

From the tested checkout root, copy the two evidence `.m` scripts into the root, then run:

```powershell
& 'E:\matlab\bin\matlab.exe' -batch "run('verify_pr34.m')" -logfile matlab-fixed-launch.log
```

The wrapper executes `startupProject`, all six suites, the requested demo, and supplemental phase exports. Root-level scripts are needed because MATLAB `run` changes to a script's folder. No toolbox installation or persistent path changes were made. The final console includes the installed toolbox/version list.

## Synthetic findings

All figures and values are ASSUMED diagnostics, **not a policy ranking or hardware acceptance**. Scenario row identity follows `24-scenarios.csv`; `192-phase-link-rows.csv` maps each row to four phases and two independent links.

- Acquisition `[0,4)` video P95: **30 dB in 24/24 cases**, cap-time fraction **47.5–60%**. Telemetry P95: **25 dB**, cap-time fraction **27.5–35%**.
- Zenith/overhead `[8,12)` video P95: **0.038682–15.565001 dB**; **0% time at the 30 dB cap in every case**. Time above 3 dB: **0–30%**. Uncapped 3D separation P95: **1.135516–22.643784 degrees**.
- Approach `[4,8)` video P95 approximately **0.039–0.15 dB**; exit `[12,20)` reaches **17.08 dB**. A delayed pan return extends beyond the zenith window. Acquisition and overhead alone do not characterize the entire flight.
- Exact overhead, 0 m miss (8/24 cases): estimated absolute travel **360 degrees**, net travel **−360 degrees**, reconstructed pan **90 to −270 degrees**. All eight flag both the assumed ±180 degree hard stop and assumed 180 degree cable budget. These are shortest-path estimates, not encoder observations.
- Nonzero misses: estimated absolute pan travel **318.217–352.751 degrees**; no assumed hard-stop/cable violation in these 16 cases. Absence of a flag does not prove physical safety.
- 5 m miss finite LOS azimuth-rate demand: **113.099 deg/s at 10 m/s**, **166.992 deg/s at 15 m/s**, exceeding assumed **60 deg/s** in 8/24 cases. At 20 m miss: **28.624 / 42.892 deg/s**.
- Exact zenith reports finite-only maximum **0 deg/s** because two adjacent intervals touch undefined azimuth. PR #35 now explicitly exports **2 undefined intervals** and **fully observable=false** for all eight direct crossings. Zero must not be read as zero overall steering demand; the coordinate singularity is unresolved. Neither sampled rates nor this flag supply a continuous 3D actuator model.
- No sampled mount half-turn ambiguity in these traces; full intersample turns remain unobservable from wrapped samples alone. Rate/acceleration, tilt, cable, raw LOS and RF arrays are preserved in `all-scenario-traces.mat`.

## Figures and data

- [24-case overview PNG](demo-1.png) / [editable FIG](demo-1.fig)
- [Acquisition/zenith/pan time history PNG](demo-2.png) / [editable FIG](demo-2.fig)
- [24-case summary](24-scenarios.csv)
- [All phase/link metrics](192-phase-link-rows.csv)
- [Full corrected console](console.log) / [original console](original/console.log)
- `SHA256SUMS.csv` covers evidence files (excluding itself).

## Remaining risks / decision boundary

**CP-L1-002 physical steering policy remains OPEN.** 85 and 89.9 degrees are settings of one unapproved pan-hold policy. No controller selection, actual hard stops, cable layout, encoders, acceleration dynamics, transient overshoot, watchdog/GNSS errors, measured antenna patterns, field link performance, or independent Student A/B acceptance is established. Mechanical values are hypothetical, not hardware specifications. These tests do not authorize real motor operation. No PR was merged.
