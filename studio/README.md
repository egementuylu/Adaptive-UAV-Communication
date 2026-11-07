> Windows desktop revision: see [DESKTOP.md](DESKTOP.md) for the portable EXE, local launch, security, new JPEG frame playback and validation. The browser development instructions below are retained for contributors.

# Adaptive UAV Digital Twin Studio (draft MVP)

An actual local React / TypeScript / Three.js application connected to the existing MATLAB project. It renders exported flight samples, not a generated mockup or live hardware feed. This work was implemented with AI assistance at the owner's explicit request; scientific interpretation, human review and merge approval remain the project authors' responsibility.

## Start

Requires Node 22.12+ (verified with Node 24.15), npm and a browser with WebGL. From a fresh checkout:

```powershell
cd studio
npm ci
npm run build
npm start
```

Open **http://127.0.0.1:4311**. The server serves the production build and API together. Only loopback is bound. Verified, committed MATLAB exports and archived job artifacts are available even without MATLAB. MATLAB jobs are enabled if `E:\matlab\bin\matlab.exe` exists; override the executable path using `STUDIO_MATLAB` before starting the server. Do not run this in an administrator session. MATLAB must be able to access its normal license, preferences and temporary files.

For frontend development, keep `npm start` in one terminal and run `npm run dev` in another. Open http://127.0.0.1:5173 (Vite proxies `/api` to 4311).

## Demo walkthrough

1. In Flight studio, select an overhead or WGS84 tracker scenario and press Play. Orbit, zoom and pan the real Three.js scene. The UAV glyph and tracker are schematic, enlarged for readability; ENU sample positions and LOS use a consistent 1:10 rendering scale. This is a communication model viewer, without aerodynamic physics or terrain.
2. Scrub to 10 s for the zenith / near-overhead cases. Observe LOS/keyhole state, mount pan/tilt and independent 900 MHz and 5.735 GHz outputs. At exact zenith, LOS azimuth remains unavailable. The graph cursor and metrics use the nearest actual sample; playback does not invent intermediate model samples.
3. Change the chart metric to received power, path loss or receive gain. Expand tracker angle series. Compare attenuation with another exported scenario; the gold curve is nearest-sample alignment, a descriptive comparison, not a policy ranking.
4. Run & export supports one bounded parameter: near-overhead lateral miss in [0,20] m. All other inputs come from repository manifests. A completed job refreshes the viewer. Old files are retained in separate UUID job directories.
5. Experiment lab inventories all six current MATLAB experiment entry points, their source and execution adapters. Run a module, then open CSV results, logs, JSON metadata and MATLAB PNG plots in execution history. The same explorer can show library functions, configs, legacy files and supporting scripts.
6. Test explorer distinguishes historical **55/55** evidence from the fresh **85/85** full discovery run. Historical validation intentionally selected seven test files; full recursive discovery also includes 22 geometry and 8 unit tests. Select a test file to inspect individual names, exact matched results, duration in the CSV and source. All test execution uses the single bounded full-suite wrapper.
7. Evidence library opens original artifacts read-only. CSVs use a table renderer, JSON uses a structured text renderer, and source/logs remain readable. New run artifacts include source SHA, complete input/adapter SHA256 hashes, exit status and timestamps in `job.json`.

## Coverage

`npm run inventory` regenerates `public/catalog.json`. The backend also discovers the current checkout at startup and after completed jobs. Initial baseline inventory: **142 entries**: 16 MATLAB library functions, 7 experiment-directory files (six `.m` entry points plus the log template), 9 test files, 7 config files, 84 evidence artifacts, 12 legacy files and 7 supporting scripts. Empty future module directories are not executable modules.

| Area | MVP behavior | Remaining gaps |
|---|---|---|
| Geometry / RF / antenna / tracker | Existing functions via scenarios, experiments and tests; WGS84/ECEF/ENU and synthetic ENU exports; actual replay and two-link plots | No new scientific propagation or controller model |
| Six MATLAB experiments | Fixed allowlist; CSV/table, scalar JSON, PNG and console artifacts as applicable | Inputs other than one exporter parameter are manifest-driven |
| Unit / integration tests | All 9 files discovered, full MATLAB suite, per-test results, run histories, failure logs, original source | No individual arbitrary test expressions |
| Historical evidence / configs | Full file index, original CSV/JSON/text/image links; source provenance retained | Historical evidence lacking metadata remains explicitly unknown |
| Review validation scripts | Discoverable source; existing strict clean-tree review scripts are not invoked from a dirty development checkout | Their substantive tests/demos/convergence are available as isolated Studio jobs; this does not reproduce a signed clean-tree review |
| Legacy video | All legacy scripts and two SLX models inventoried, linked and marked unadapted | JPEG compression code **does** exist, plus synthetic-video generators, but no actual video frames are committed. Toolboxes, input paths and destructive `clear`/output behavior need a separate isolated adapter review. No video playback/bitrate/PSNR is fabricated |
| Measured RFD868x / parser helpers | Source/evidence discovery where present; never relabeled as RFD900x measurements | Raw BIN logs are not in this clone; no live or invented measured metrics |
| Kalman / fusion / LQE / adaptive video | Documented adapter / renderer extension points | Algorithms not implemented by this MVP |

## Reproduce actual executions

Start the backend, then:

```powershell
node server/validate-jobs.mjs
```

This runs the full MATLAB suite and all six experiments serially, using the same HTTP job interface as the UI. S1 refined convergence is slower than the other jobs. Every process has a deadline (3–10 min), only one job may run at a time, and process output is bounded. New exports can also be generated from the UI. The JSON contract is validated before series enter the viewer. `null` means unavailable, never a numerical zero.

```powershell
npm run lint
npm test
$env:STUDIO_API_TEST='1'
npm test
npm run build
```

Default tests cover actual export contracts, catalog coverage, request injection/bounds, discrete timeline behavior and coordinate transforms. The opt-in API test exercises the running service. Browser interaction validation and execution results are recorded in [VALIDATION.md](VALIDATION.md). `runtime/` is ignored; `validation/runs/` contains reviewed, committed snapshots so a fresh clone can open actual results.

## Safety and provenance boundaries

No hardware APIs, motor commands, flight-control approvals or field-safety claims are present. **CP-L1-002 physical controller policy remains OPEN.** All new scenario inputs are ASSUMED; computed geometry and RF outputs are derived from those assumptions. No RF calibration is claimed. Receiver thresholds are unknown, hence no link margin is displayed. Mechanical diagnostics are run-wide sampled minimum-rotation estimates, not observed cable winding or proof of continuous peak rates. Apparent acceleration violations arise under the existing unbounded-acceleration model and assumed envelope.

The API accepts an exact job ID and a finite bounded number, never MATLAB code, shell strings or file paths. Arguments use `spawn` with `shell:false`. Each job gets a UUID output directory. Origin/Host checks, same-origin token, one concurrent job, log cap and process-tree timeout limit the local surface. This is for a trusted local checkout; it is not an OS sandbox against maliciously edited MATLAB source. Do not expose the service on a network or run unreviewed repositories.

Historical `evidence/`, `docs/weekly/evidence/`, `src/`, configs and test files are unchanged. All new application code and exports are under `studio/`. The existing `E:\Adaptive-UAV-Communication` checkout and its untracked directories were not used for writes. This branch is intended for a **draft PR only**.

## Architecture and adding modules

```text
src/ + experiments/ + tests/ + config/ + evidence/ + legacy/
                         |
                  server/catalog.mjs
                  inventory + job registry
                         |
UI -- same-origin POST --> bounded queue (one process, timeout, UUID output)
                         |
            MATLAB studioJob -> existing scientific functions
                         |
             versioned JSON / CSV / PNG / logs + input hashes
                         |
          Zod contract validation --> React Three.js replay
                         +--------> artifact visualization plugins
```

Register reviewed execution metadata in `server/catalog.mjs`, then add an explicit fixed dispatch case to `matlab/studioJob.m`. Script workspace isolation avoids overwriting runner paths. Never accept an arbitrary filename from the client. For a new time-series model, export schema-v1 samples in ENU metres, seconds and degrees; preserve nulls, independent link fields and exact source/algorithm provenance. Add/extend the schema in `server/contract.mjs` for new typed channels. Artifact renderers are registered in `src/visualizations.tsx` before the escaped source fallback. `Scene.tsx` and `TrackerPlot.tsx` are current time-series consumers; future fusion or video consumers should be separate components, backed by actual algorithm outputs or actual frame assets. `public/series.schema.json` is the machine-readable v1 contract.

Known product limitations: nearest-sample replay, schematic vehicle geometry, a large lazy-loaded Three.js bundle, no streaming MATLAB progress protocol (logs can be opened during jobs), no authentication for multiple users, no arbitrary MAT-file importer, and no physical dynamics. Next priorities are additional typed module adapters, a reviewed isolated legacy-video runner with genuine frames, and explicit per-scenario parameter schemas.
