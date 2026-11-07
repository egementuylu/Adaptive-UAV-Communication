# Executed validation — 7 November 2026

Base main and scientific model SHA: `6d199291f992d90dfc95d1d10b6de7a485855da4`.
Fresh separate clone; branch `feature/digital-twin-studio-mvp`. Remote main and PR39 were rechecked: PR39 merged at 2026-11-07 12:55:06 UTC, merge SHA equals this main SHA. Week4 CLOSED/PASS is the repository's synthetic analytical scope, with its documented carry-forwards. CP-L1-002 physical controller policy remains OPEN.

Environment actually used: Windows, Node 24.15.0, MATLAB **24.2.0.3212159 (R2024b) Update 9** from `E:\matlab\bin\matlab.exe`. ISO timestamps inside job artifacts are UTC (Europe/Istanbul is UTC+03:00). No hardware was accessed.

## Scientific execution

| Job | Actual result | Artifact directory under `validation/runs/` |
|---|---|---|
| Full recursive MATLAB test suite | **85/85 PASS**, zero failed/incomplete | `383604fa-b462-46ee-9e69-c267946d507d` |
| L0 demo | Exit 0; scalar JSON and logs | `58cd5f09-a591-4e5c-8c01-8208138ff487` |
| WGS84 shared tracker demo | Exit 0; MATLAB plot and logs | `439e267d-e25d-4bbc-bbb0-1ec57ac85ab2` |
| Overhead 24-case demo | Exit 0; CSV, MATLAB plot and logs | `f985d7ab-3dbf-4010-be72-59ded6a1b03f` |
| Phase / envelope demo | Exit 0; CSV, MATLAB plot and logs | `1ea33cd5-3a5a-46c9-b11d-f708effe6309` |
| Resolution sensitivity demo | Exit 0; sensitivity and assessment CSVs | `a6c6fc20-782e-4441-9fe8-c72f831e1bd3` |
| S1 refined convergence | Exit 0; finest-pair all-metric PASS, no exceptions; 512 successive-delta rows, 256 finest-pair rows | `242da244-3dcf-4241-a78d-75624b1401f7` |
| Final Studio exporter | Exit 0; three 201-sample ENU scenarios and one 41-sample WGS84 scenario; JSON + CSV | `91455579-20ea-445d-a56c-6086e4fe97f4` |

Historical **55/55** evidence is preserved unchanged in `evidence/s1-refined-r2024b-20261107/`, with tested source `e8cb89a5ffe4729b25f98ddf705b1806546ce358`. It selected seven test files. The Studio suite discovers all nine current test files, additionally executing `test_geometry` (22) and `test_units` (8); 55+22+8 = 85. The UI displays these scopes separately. No historical result is replayed as a fresh test run.

All six current experiment `.m` entry points were actually executed. Two corrected runs (overhead and final exporter) were launched through visible UI controls. The original batch report `validation/job-summary.json` intentionally retains the earlier failed overhead attempt; the successful retry is separate. The 11 archived UUID jobs contain 10 successful runs and one failure. This is an execution history, not a claim that every development attempt passed.

## Development failures retained

* MATLAB could not start under the initial restricted execution environment; the authorized non-interactive runner was then started with normal MATLAB filesystem access.
* The first exporter hit MATLAB's dissimilar empty-struct assignment behavior. Its error/logs remain in `validation/export/`; initialization was corrected before any successful series were used.
* The first overhead job allowed the demo's variable `out` to overwrite the wrapper's output path. That failure remains in `41ee4f75-605b-4cf5-b37d-57694edcbb00`. Script execution now has a separate workspace and the retry passed; the scientific demo was not edited.
* Manual browser testing found Express's default hidden-directory restriction when serving absolute artifacts from a `.codex` workspace. Validated artifact paths now explicitly allow that parent directory. An API regression test verifies successful source and actual CSV retrieval in addition to rejecting traversal.

## Application verification

* TypeScript check and Vite production build: PASS. The build reports a bundle-size advisory for the lazily loaded Three.js chunk; no build errors. This is recorded as a performance limitation, not hidden.
* ESLint: PASS.
* **7/7** frontend-model / backend / live API tests: PASS with `STUDIO_API_TEST=1`. Without this variable, six run and one live-service test is explicitly skipped.
* `npm install` security audit after updating CSV parsing and the affected development transitive dependency: **0 vulnerabilities** reported.
* Export validation checks schema version, finite ENU samples, monotonic time, LOS range norm and independent RF link results. Null azimuth and unknown margin remain null.
* Source/evidence preservation: `git diff --exit-code` against baseline source, experiments, tests, configs, historical evidence, docs and legacy paths returned success. All draft changes are under `studio/`. The pre-existing E-drive project checkout and its untracked output folders were not used for writes.

Manual Work browser checks on the actual production app:

* Play updated the sampled UAV position, tracker angles, command age and RF panels; Pause stopped playback.
* Timeline scrubbing to 8 and 10 s updated phase, sample position and chart cursor. Exact zero-miss zenith retained `Undefined at zenith`, 90-degree LOS elevation and source keyhole state.
* Scenario selection and attenuation comparison changed the plotted data. RF metric selection switched the telemetry graph to received power while video retained its independent attenuation graph.
* Tracker angle series expanded and displayed actual mount/LOS samples with a null azimuth gap.
* Experiment discovery and the overhead Run module control produced a real bounded MATLAB job. Its output `T.csv` opened as a 24-row table.
* Test explorer showed historical 55/55 and new full-discovery 85/85 separately. Search found `test_geometry`; its 22 exact-name result matches showed PASS.
* Final export Run & export control produced fresh MATLAB outputs and refreshed export provenance.

Screenshots are actual browser captures, not generated concepts:

* `validation/screenshots/flight-studio.jpg`
* `validation/screenshots/zenith-keyhole.jpg`
* `validation/screenshots/rf-and-provenance.jpg`
* `validation/screenshots/test-explorer.jpg`

The browser was allowed to use its current Work panel width; captures show the responsive layout. PNG plots inside run directories are actual MATLAB exports. Native `.fig` files remain runtime-only; the committed PNGs and numerical CSVs are reviewable without MATLAB. SHA256 checksums cover committed export/evidence snapshots; each `job.json` also captures the input and adapter hashes at launch. No numeric output in these captures is a live hardware metric.

## Gaps and next work

Inventory coverage is broad; execution coverage is deliberately reviewed: six current experiments and the full test suite are runnable. Low-level functions run through their callers/tests. Strict clean-tree audit scripts and legacy video/Simulink workflows are discoverable but have no unrestricted run button. Legacy JPEG frame compression and video generators exist, but no input/actual frame assets are committed, and their paths/toolboxes/workspace behavior need an isolated adapter. The current video pane is RF-only; it has no invented stream, bitrate, PSNR or frame-loss numbers.

Future fusion, Kalman, adaptive video and measured-log adapters are extension work, not completed algorithms. This MVP does not implement a physics engine, continuous motor model, real cable-winding observation, hardware controls or a validated physical pointing policy. Human review and draft-PR approval do not close CP-L1-002.
