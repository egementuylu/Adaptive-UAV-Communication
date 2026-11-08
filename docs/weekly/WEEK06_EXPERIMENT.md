# Week 6 deterministic synthetic experiment v1

AI implementation, 2026-11-09; independent current-head review PENDING.

The experiment completes the reproducible software portion of exit gate 3:
calibration-only fitting, fixed holdout predictions, FSPL comparison and explicit
input/partition/prediction references. It does not close the Week 6 gate.

Frozen design (ASSUMED, not hardware values): telemetry900 at 900 MHz and
video5735 at 5735 MHz, reference distance 10 m, equal 2 m terminal heights,
ideal unobstructed LOS. For integer time t=0..19 seconds, slant distance is
100*10^(t/20) m. CALIBRATION is t=0..5, GUARD 6..7, HOLDOUT 8..17, EXCLUDED
18..19. Blocks are declared before fitting; there is no random split or tuning.
The trajectory is an algebraic benchmark, not a flight dynamics simulation.
Time separation and synthetic labels do not prove statistical independence.

Three declared responses per link:

1. FSPL truth (close-in exponent 2).
2. Noiseless close-in truth (exponent 3).
3. Same exponent 3, with +6 dB applied only to holdout observations.

The third case must keep fitted n=3 while giving holdout RMSE/MAE=6 dB and
bias=-6 dB (prediction minus observation). It illustrates an unseen mismatch;
there is no stochastic noise model, confidence interval or hardware accuracy
claim. Baseline FSPL should agree with case 1 to floating-point precision.
No fitted model is selected using holdout scores.

`week06SyntheticExperiment` returns 120 sample rows and 24 metric rows in
memory. `export_week06_experiment` writes samples.csv, metrics.csv and
experiment.json to a new external directory only, refusing existing outputs
and requiring a clean source tree. Metadata records source SHA and approval
limits. Export logs do not become human approval. Sample rows identify each
dataset/link, time/sample/block/role, distance, observation and both predictions.
The source SHA plus frozen v1 design identifies the input recipe and model.
ASSUMED observations, FITTED exponents and DERIVED outputs remain distinct.

Actual clean-source R2026a U5 full suite: 129/129 PASS, zero failed/incomplete.
Python: 140/140 PASS (not MATLAB coverage). Two exports at the same source
were byte-identical for all three files. Evidence and per-file hashes:
`evidence/week06-experiment-20261109/`; see execution.json for exact source,
commands, transformations and scope. No new external library/toolbox required.

Reproduction from clean source:

```matlab
addpath('scripts');
run_week06_validation('ABSOLUTE_NEW_EXTERNAL_TEST_DIRECTORY');
export_week06_experiment('ABSOLUTE_NEW_EXTERNAL_EXPORT_DIRECTORY');
```

Student A: explain fixed-intercept identifiability, residual sign and assumed
design. Student B: independently recompute CSV metrics, challenge leakage,
repeat clean-source export and record exact-head READ/RUN scope. Owner:
separate disposition after review. No named human acceptance is supplied here.

Measured fitting BLOCKED; accepted observations 0; CP-L1-002 OPEN. Studio pin,
measurement policies, raw data and historical evidence unchanged. No raw BIN
rerun, Studio GUI/compatibility run, hardware execution or empirical calibration.
