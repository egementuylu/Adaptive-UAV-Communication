# Week06 — implementation and scientific contract

Current Week6 scope is owner-closed; student learning/review tasks below are
optional opportunities under OWNER_DECISION_20261109_WEEK06_CLOSURE.md, not
mandatory human-review blockers. Scientific measurement restrictions remain.


AI-authored first increment, 2026-11-09. Primary environment: MATLAB; modular
`src/rf` function, session-only paths from `startupProject`. No file writes in
the evaluator and no additional toolbox dependency.

## `evaluateSyntheticHoldout(s)` schema v1

One scalar struct per synthetic dataset/link. Required fields:

| Field | Type / meaning |
| --- | --- |
| datasetId, predictionRef, partitionRef | Nonempty character references to the fixture, fixed predictions/model and predeclared split |
| linkId | `telemetry900` or `video5735`, existing synthetic role IDs; frequency is not inferred from this label |
| provenance, responseUnit | Exactly `ASSUMED`, `dB`; synthetic path loss only |
| sampleId, blockId, role | Aligned nonempty string vectors; globally unique sample IDs within the call |
| role values | `CALIBRATION`, `HOLDOUT`, `GUARD`, `EXCLUDED` |
| observed_dB, predicted_dB | Aligned finite real double vectors, any row/column orientation, synthetic path-loss responses [dB] |

Both scored partitions must be nonempty. No block can appear in both scored
partitions. GUARD/EXCLUDED contribute counts only; even unscored responses must
be finite (this contract does not silently remove missing data). Labels are
caller declarations; the function cannot authenticate data origin, prove a
split was frozen, detect relabelled duplicates or verify model training history.
No raw export/selection rows are ingested. Future measured support requires a
separate reviewed admission design; relabelling measurements ASSUMED is invalid.

For partition S with N rows, e_i = prediction_i - observation_i [dB]:

* RMSE = sqrt(sum(e_i^2)/N) [dB].
* MAE = sum(abs(e_i))/N [dB].
* Bias = sum(e_i)/N [dB]; positive means path loss is overpredicted.

These are defined descriptive metrics, no fitted constants. Numeric computation
scales residuals before squaring/averaging. Nonrepresentable residuals error.
No standard error, confidence interval or independent sample count is inferred.

Output echoes dataset/link/prediction/partition references, units/provenance,
`calibration` and `holdout` metrics/counts, guard/exclusion counts; always
`SYNTHETIC_UNCALIBRATED`, `fittingAuthorized=false`, measurement acceptance
`NOT_EVALUATED`, independence `NOT_ESTABLISHED`. No empirical pass threshold.
Output provenance DERIVED is distinct from input provenance ASSUMED.

## Numerical verification

`tests/unit/test_synthetic_holdout.m` has an independent arithmetic oracle:
calibration residuals +4,-3 => RMSE sqrt(12.5), MAE 3.5, bias +0.5 dB;
holdout +2,-4 => RMSE sqrt(10), MAE 3, bias -1 dB. All inputs are ASSUMED test
fixtures, not RF parameters or entries to add to PARAMETER_REGISTRY.
Other tests perturb only holdout, ignore extreme guard/excluded values, reject
leakage/missing partitions/malformed inputs, exercise numeric range and compose
the Week5 FSPL predictor separately for video5735. No fitting is implemented.

## Reproduction

Commit changes first, use a clean isolated checkout at the recorded source SHA.
With an absolute **new** output folder outside that checkout:

```matlab
addpath('scripts'); run_week06_validation('ABSOLUTE_NEW_EXTERNAL_DIRECTORY')
```

The runner records version/release/architecture and exact tested SHA, runs all
MATLAB tests, exports the individual results, asserts success and checks the
checkout is still clean. Existing outputs and outputs inside checkout are refused.
Python: `python -B -m unittest discover -s scripts -p 'test_*.py' -v` with the
existing workflow's dependencies. Python does not execute the MATLAB function;
existing CI is Python/reference QA, not MATLAB coverage or human approval.
Actual run results belong in the separate execution bundle and WEEK06_MASTER.
