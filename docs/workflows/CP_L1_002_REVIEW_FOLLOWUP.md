# Claude review follow-up — 2026-11-07

Status: independent Claude AI PASS for diagnostics at source ecdd92f / reviewed HEAD d9e4dcf. Draft PR; NOT merge approval. CP-L1-002 POLICY OPEN; Student B and Week 4 human gate pending.
Base main: 3302c613de59f9d5e8694c6081812f9d8e64c1e9 (PR37 already merged by owner before Claude review).
Review: https://github.com/egementuylu/Adaptive-UAV-Communication/pull/37#issuecomment-6706190775

## Scope and finding disposition

- N1/N5: retain finite chord-average rates, but never declare peak-rate observability. Mark interval changes reaching the required configured threshold (at most 20deg), +/-180 ties and linear-EN segments approaching an ASSUMED 1m exclusion radius unresolved. Horizontal EN is reconstructed from range and azimuth. This is a straight-segment diagnostic; curved intersample motion remains unknown. Even an unflagged interval does not prove continuous peak-rate observability.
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
Claude independently superseded CHANGES REQUIRED with PASS for diagnostics on 2026-11-07 (review link below). This is not the author's self-approval and not a new MATLAB execution by Claude. Human review remains pending before merge/acceptance.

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

## Independent PASS recorded — 2026-11-07

[Claude AI re-review #2](https://github.com/egementuylu/Adaptive-UAV-Communication/pull/38#issuecomment-6706750561) records **PASS for diagnostic implementation only**, reviewed HEAD d9e4dcf74d004d747ad641199941771473759296 / tested source ecdd92f2034ff234f18315fef56f01d31d51223a.
R1–R5 are resolved in that review. Claude verified evidence integrity, provenance and independent Python reproduction; **MATLAB NOT RUN by Claude**. Real MATLAB R2024b Update9 evidence remains 53 PASS / 0 FAIL / 0 INCOMPLETE at ecdd92f. This documentation update changes no source/config/tests/evidence.

The AI PASS is not GitHub merge approval, Student B human review, Week4 gate completion, controller acceptance or physical safety. PR38 remains draft and unmerged. The legacy review handoff and immutable evidence contain historical review-request language; this dated record is the latest disposition. N2 policy work and F2/F7/F10 remain open.

### Next numerical work (S1), separately scoped

The 0.1s baseline overhead video P95 can be optimistic by about 1.4dB in the evaluated sweep. Claude's independent Python refinement suggests stability below 0.02s; that observation is NOT new MATLAB evidence.

1. Preserve the existing 0.1s baseline and historical evidence as a comparison.
2. Produce a separately labelled refined 24-case summary at dt=0.02s or finer. Use a dedicated manifest/profile rather than silently changing old experiment identity.
3. In real MATLAB compare successive output refinements (0.02, 0.01, 0.005s), holding command period, latency, initial pose, trajectory and phase windows fixed. Record case identities and per-case deltas for both links and all phases, including cap/time fractions and angular separation.
4. Predeclare the research tolerance: absolute successive P95 delta <=0.2dB for every reported case/link/phase, checked on the finest pair. Declare and justify separate tolerances for time fractions/angles before running them. Flag each failure rather than passing an aggregate maximum-span heuristic.
5. For the sensitivity study, distinguish output-step numerical convergence from changes to command period/latency (different model inputs). Preserve off-grid and signed-miss cases.
6. Record clean tested SHA, real process exit, checksums, plots/CSVs and model assumptions. Do not claim convergence until the real run meets the stated criteria.

S2 (named/documented 20deg cap), S3 (minor test gaps) and S4 (repository-level raw-log attributes) remain non-blocking follow-ups. No repository -text change is authorized by this record; local byte-preserving test handling remains documented.

### Human decision still required

Student B must record their actual review of code, tests, assumptions and unresolved numerical limits at an exact SHA; owners decide merge after that review. No one is marked as having reviewed without their report. Real mechanical envelope review precedes any actuator/policy acceptance, and simulation success cannot authorize hardware operation.

### S1 executed — 2026-11-07, draft PR39

[Draft PR39](https://github.com/egementuylu/Adaptive-UAV-Communication/pull/39)
adds a separate refined profile; the old 0.1s profile/evidence remains unchanged.
Tested SHA e8cb89a5ffe4729b25f98ddf705b1806546ce358: real MATLAB R2024b
Update9, 55/55 PASS, exit0, clean pre/post status. For 24 base cases plus eight
signed/off-grid cases, every link/phase passes all four predeclared finest-pair
criteria (0.01 -> 0.005s): 0.2dB P95, 0.005 time fractions, 0.2deg 3D separation
P95. Zero exceptions; max P95 delta0.01620141dB. The 0.02 -> 0.01 pair also passes.
See ../../evidence/s1-refined-r2024b-20261107/README.md for exact evidence and
scope, and S1_STUDENT_B_REVIEW.md for pending actual human review. This closes
the requested S1 numerical experiment for the specified synthetic cases only;
it does not close model uncertainty, physical policy, or Student A/B gates.
No independent Claude review of PR39 has yet been claimed. Issue33 was updated
with the new review handoff. Mechanical provenance and independent A/C design
fixtures are documented separately with unknown hardware values and no motors.
