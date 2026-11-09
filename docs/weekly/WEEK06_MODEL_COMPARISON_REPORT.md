# Week 6 fixed versus floating intercept — executed comparison

Review correction: parameter summaries below describe the original successful
subset, not all attempts. See WEEK06_CLAUDE_REVIEW_DISPOSITION.md for complete
distributions, cross-guard dependence and generator preference. Narrow-case
performance comparison is not evaluable for applicability; historical evidence
is preserved unchanged.

AI-authored synthetic experiment, not measured hardware validation. Read WEEK06_MODEL_COMPARISON_DESIGN.md for the design committed before execution. Seeds 101–120 are new relative to the earlier 1–20 cohort; both candidates were fixed before scoring, and no winner is selected. The same seven ASSUMED generators, time blocks and paired link/noise sequences remain in use. This is follow-up evidence prompted by prior holdout observations, not a blind physical validation.

## Paired results

Telemetry role, 20 attempts/case. Errors and parameters below use only the identical subset where both models succeeded, so survivor subsets are not silently mixed. Rejection counts use all attempts and are essential context. Full data for both roles are archived. The second role is a paired frequency translation, not an independent replication.

| Case | Rejected fixed / floating | Paired count | Calibration RMSE fixed / floating (dB) | Holdout RMSE fixed / floating (dB) | n fixed / floating | Floating offset (dB) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| clean | 0 / 0 | 20 | 7.944e-15 / 1.812e-14 | 9.173e-15 / 1.641e-14 | 3 / 3 | -2.132e-14 |
| iid-noise | 0 / 0 | 20 | 2.035 / 1.946 | 2.106 / 2.728 | 2.975 / 3.008 | -0.4749 |
| correlated-noise | 0 / 0 | 20 | 1.016 / 0.8096 | 2.446 / 4.086 | 2.971 / 3.23 | -2.279 |
| intercept-offset | 0 / 0 | 20 | 2.061 / 1.946 | 2.994 / 2.728 | 3.49 / 3.008 | 5.525 |
| narrow-calibration | 14 / 9 | 5 | 1.611 / 1.6 | 3244 / 1852 | 198.1 / 114.3 | 0.07474 |
| holdout-shift | 0 / 0 | 20 | 2.035 / 1.946 | 6.729 / 6.572 | 2.975 / 3.008 | -0.4749 |
| calibration-outlier | 0 / 1 | 19 | 5.271 / 4.77 | 2.282 / 9.919 | 3.066 / 0.8978 | 24.92 |

## Engineering interpretation

Adding a free intercept relaxes the FSPL anchor and can absorb a global offset. It also adds parameter variance: reducing calibration residuals does not guarantee lower holdout error. Centered calibration support, not merely two distinct ranges, controls floating-slope stability. Narrow support can leave enormous extrapolation sensitivity even for a positive fitted slope. Therefore this model does not cure the poor-information case. All negative slopes are rejected and retained; positivity is not sufficient scientific applicability.

The reported prediction sensitivity sqrt(1/N+(x-xbar)^2/Sxx) is a deterministic operator norm from calibration-response perturbations to a prediction. It is not a confidence interval, effective sample count or calibrated noise estimate. No numerical sensitivity cutoff was chosen from held-out errors. Diagnostics expose the weakness; a deployment admission rule still needs a separately justified uncertainty budget and geometry policy.

No automatic best-model selector, robust outlier model, measured fitting or model freeze was added. Both candidate definitions and all outcomes are preserved for review. A new family chosen after reading these results would require another predeclared cohort; these errors cannot become its unbiased final test score. Neither synthetic frequency role supplies RFD868x/RFD900x transfer evidence.

## Actual validation

MATLAB R2026a U5 PCWIN64 at 7932a1c8ce393315b9f7aa589d96eeb5f78ac24e: 136/136 PASS, zero failed/incomplete, clean source, exit 0. Two full comparison exports were byte-identical. Python at c9fc1828b3c98584e8e9ea7b7664403fd62b48b7: 151/151 PASS. MATLAB/config/experiment files are unchanged between these sources; the later code is Python arithmetic auditing only. Independent Python arithmetic verified all 280 paired attempts, predictions, error metrics, parameter values and sensitivity. This same-author implementation audit does not reproduce the RNG or provide independent human review.

Evidence: evidence/week06-model-comparison-20261109, full samples/runs, descriptive summary, audit JSON, logs, per-test CSV and source/evidence SHA256 manifest. Commands and declared log/line transformations are in execution.json. The Python verifier can be rerun with:

```text
python -B scripts/week06_model_audit.py evidence/week06-model-comparison-20261109
```

## Claude and student review handoff

Inspect the exact final PR head and verify executable equality with the tested SHAs. Independently derive centered OLS and its sensitivity; challenge numerical rank versus physical information, parameter covariance, extrapolation, positivity-only acceptance, retained NaNs, conditional comparisons and paired-seed assumptions. Check that holdout changes cannot alter either fitted parameter. Rerun full MATLAB/Python and state READ/RUN/NOT RUN scope. This report is not Claude review, Student A/B signoff or an owner closure decision.

Week6 ACTIVE/PENDING. Synthetic comparison is reviewable; general applicability and human acceptance remain unresolved. CP-L1-002 OPEN, zero accepted measurements, measured fitting BLOCKED. Studio pin, measurement policies and raw data unchanged. Raw BIN reproduction, hardware, Studio GUI/compatibility and independent human/Claude review NOT RUN.
