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
