# Claude review follow-up — 2026-11-07

Status: DRAFT, NOT ACCEPTED. CP-L1-002 POLICY OPEN; Student B and Week 4 human gate pending.
Base main: 3302c613de59f9d5e8694c6081812f9d8e64c1e9 (PR37 already merged by owner before Claude review).
Review: https://github.com/egementuylu/Adaptive-UAV-Communication/pull/37#issuecomment-6706190775

## Scope and finding disposition

- N1/N5: retain finite chord-average rates for backwards compatibility, but no longer declare resolution from finite endpoints alone. Mark >=90 degree interval changes, +/-180 ties and linear-EN segments approaching an ASSUMED 1m exclusion radius unresolved. Horizontal EN is reconstructed from range and azimuth. This is a straight-segment diagnostic; curved intersample motion remains unknown. Even an unflagged interval does not prove continuous peak-rate observability.
- N2: label all stop/cable estimates DIRECTION_CONVENTION_DEPENDENT_ESTIMATE. The historical 8/8 flags reflect the simulator's negative tie rule, not overhead geometry. The +/-1cm sensitivity sweep shows the sign sensitivity. Both-tie controller simulation / minimum achievable twist is NOT implemented, so N2 remains partially addressed. No shortest-path branch is certified safe.
- N3: export both sampled acceleration maxima and violation flags; label accelerationModel=UNBOUNDED_IN_MODEL. The unchanged rate-clipped tracker has no acceleration state. Refining dt increases apparent acceleration; these are finite differences, not physical acceleration estimates.
- N4: export acquisition, approach, overhead and exit P95, cap fraction and above-3dB fraction for BOTH telemetry and video. Fixed clock windows remain assumptions.
- N6/N9: export the assumed-rate provenance of the legacy extra-revolution flag. Hidden intersample revolutions remain unobservable; continuousLosRateObservable=false always.
- N7: add off-grid exact zenith and +/-1cm regressions, midpoint acceleration golden value and sample/time P95 golden distinction. Full invalid-input matrix remains follow-up.
- N8: new validation runner records version, git HEAD, tracked/untracked status and fails on test/demo errors. Old evidence scripts and logs stay immutable; they are historical artifacts.
- F5: add 96-case sweep (output 0.1/0.05/0.02 s, command 0.2/0.1 s, latency 0.1/0.3 s, crossing 10/10.05 s, miss -0.01/0/+0.01/5 m). This exposes sensitivity, not policy ranking or statistical uncertainty.
- F9: update contracts to distinguish historical 45/45 at 355b1fb from this changed source, which requires new tests.
- F2/F7/F10 stay OPEN: controllers, GNSS/age/watchdog and nominal 900MHz vs hardware rated band are not changed.

## Evidence boundary

The original evidence/pr34-r2024b files are unchanged, including README and checksum list.
Their 45 PASS applies to 355b1fb only; changed diagnostics require new MATLAB evidence.
See this PR's validation comment/evidence for the exact tested commit, outcomes and CI.
Claude's CHANGES REQUIRED is not superseded by this author's changes or MATLAB success.
Independent re-review and human review must occur before acceptance.

## Reproduce

Run startupProject; run the six suites listed in the prior handoff, then
experiments/demo_cp_l1_002_phases_envelope.m and
experiments/demo_cp_l1_002_resolution_sensitivity.m.
Use scripts/run_cp_l1_002_review_validation.m to export results into a NEW directory.
Never overwrite historical evidence. No hardware or motor operation is authorized.

## PR38 re-review R1–R5 follow-up

Source replaces losAzRateFullyObservable with losSampledRateHeuristicPassed throughout active code/tests/exports. This is an intentional diagnostic schema change; historical CSVs keep their old columns. Required config controls are losResolutionRadius_m and losMaxInterval_deg; the latter must be in (0,20]. Missing/negative/invalid controls fail explicitly.

Fast-close counterexamples (30m/s, 1.01m; 15m/s, 1.5m) fail the interval heuristic. A 15m/s, 5m miss passes on/off grid. Passing never establishes continuous peak rate; continuousLosRateObservable stays false. The 20deg threshold is ASSUMED. For the one-sided straight-line chord its rate/peak ratio is atan(x)/x with x=v*dt/miss, giving about 0.96 at 20deg; this is not a general trajectory bound.

The 96-case sweep gives factor-specific P95 spans. The ASSUMED output-step convergence target is 0.2dB for both overhead and exit. The measured overhead span (~1.38dB in prior evidence) exceeds it: NOT CONVERGED. About +/-1.5dB is an empirical caution band for these specific trajectories/factors, not a confidence interval or a universal error bound. Do not rank differences below this scale; even larger differences require convergence and policy review. Other speeds/heights/thresholds remain unassessed.

The runner now rejects dirty source, logs post-run status and fails if it changed. The PowerShell wrapper records actual process exit code and pre/post status in execution.json after MATLAB returns; source evidence must include that file. New checksum coverage includes README and .gitattributes; checksum list excludes only itself. Original evidence remains immutable. N2's controller/twist optimization stays deferred, F2/F7/F10 OPEN and policy/human gates unchanged.
