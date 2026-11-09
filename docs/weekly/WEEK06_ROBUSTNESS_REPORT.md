# Week 6 robustness study — executed results

Review correction: prior fitted-parameter ranges are conditional on accepted
positive slopes. AR(1) holdout is correlated with calibration across the guard.
See WEEK06_CLAUDE_REVIEW_DISPOSITION.md for complete diagnostic distributions,
assumed covariance and generator-preference limitations.

AI-authored numerical stress study, not measured RF validation. Week6 ACTIVE/PENDING.

## Frozen experiment

Two link roles, seven cases, seeds 1–20: 280 attempts and 13,440 samples. All settings are ASSUMED and fixed in config/week06_robustness_design.json before execution. Reference distance 10 m, generating exponent 3, ideal LOS, equal 2 m terminal heights. Base distance = 10*10^(1+t/48) m at t=0..47 s. Calibration 0..15, guard 16..19, holdout 20..43, excluded 44..47. Holdout is farther than calibration: this tests extrapolation, not independent flight validation.

Noise is Gaussian with assumed sigma 2 dB and a local seeded mt19937ar stream. Correlated case uses rho=0.9 and innovation scaled by sqrt(1-rho^2), starting from a sigma-2 sample. The IID sequence is reused across cases and links for paired comparisons; link roles are not independent replicates. No hardware-derived noise model or effective sample count is claimed.

Cases: clean; IID noise; correlated noise; +6 dB offset on all observations (wrong fixed intercept); calibration only at 10*(1+0.0001*j) m for j=1..16 with IID noise; +6 dB holdout-only shift; and +20 dB on the first calibration observation. No retuning, clipping, retry or model selection uses holdout.

## Results

Telemetry role, 20 attempts/case. Statistics of fitted exponent and fitted errors are conditional on FIT_OK; rejected attempts are listed explicitly. Baseline median uses all attempts. Video role repeats the same controlled relative-noise experiment at another frequency and is not extra independent evidence.

| Case | Rejected / 20 | Fitted n median [min,max] | Holdout RMSE median / max (dB), successful only | FSPL RMSE median (dB), all |
| --- | ---: | --- | ---: | ---: |
| clean | 0 | 3 [3, 3] | 9.173e-15 / 9.173e-15 | 16.63 |
| iid-noise | 0 | 2.998 [2.924, 3.049] | 1.943 / 2.683 | 16.78 |
| correlated-noise | 0 | 2.991 [2.749, 3.262] | 1.921 / 7.834 | 16.75 |
| intercept-offset | 0 | 3.513 [3.439, 3.564] | 3.144 / 3.881 | 22.72 |
| narrow-calibration | 11 | 38.58 [4.189, 132.3] | 591.7 / 2150 | 16.78 |
| holdout-shift | 0 | 2.998 [2.924, 3.049] | 6.309 / 8.141 | 22.72 |
| calibration-outlier | 0 | 3.091 [3.017, 3.141] | 2.317 / 3.053 | 16.78 |

## Interpretation and limits

The clean case is only an arithmetic sanity check. IID noise tests slope scatter under the declared model. Correlation means 16 calibration rows must not be treated as 16 independent measurements. An intercept error is partially absorbed into the slope, producing biased extrapolation. The holdout-only shift leaves the paired IID fit unchanged while changing residual bias by -6 dB. The calibration outlier tests least-squares leverage; no robust estimator was added after seeing holdout results.

The narrow case is algebraically identifiable but poorly informative near d0. The exported slopeSensitivity_per_dB = 1/||x_cal||2 is the deterministic Euclidean operator norm from response perturbation to slope perturbation. It is not a confidence interval or an empirical uncertainty estimate. Its much larger value explains amplified noise; positive-only fits must not hide rejected negative slopes. Unboundedly large positive slopes can still pass the present fitter. The distance-range columns expose extrapolation but do not establish applicability.

No universal performance threshold, confidence interval or model superiority claim follows from 20 assumed seeds. Reported finite-run ranges are descriptive, not population bounds. Fixed FSPL intercept remains an assumption; a floating-intercept or robust alternative requires a predeclared calibration-only design and separate evaluation rather than tuning to these held-out outcomes.

## Verification and review handoff

MATLAB R2026a U5: 132/132 PASS at 332f137a3bef4214489be83b18e034bdcea5ae10. Python: 148/148 PASS at 1d579a02fa83833c7ef08ffa55675d29a66f46c6. Later Python-only additions do not change the tested MATLAB/config source. Two full exports are byte-identical. Independent Python arithmetic checked all 280 slopes, predictions, sensitivity values, metrics and 22 retained rejections without MATLAB calls. It does not reproduce the RNG sequence or independently validate the assumed distribution. Same AI author, not independent human review.

Evidence: evidence/week06-robustness-20261109, source/blob SHA256 manifest, per-test results, logs, full samples, runs, summary and chart. Raw log digests and declared path/line normalization are in execution.json.

Claude review checklist: inspect exact final head; verify tested-source equality; recompute narrow-case failures including all attempts; challenge geometry, fixed intercept, noise pairing/correlation and sensitivity interpretation; check leakage, RNG isolation, retained NaNs and CSV audit failure paths. Run MATLAB/Python and state READ/RUN/NOT RUN scope. Claude is AI review and does not replace named Student A/B or owner decisions.

Student A: explain equations and applicability. Student B: independently rerun and assess split/correlation limitations. Owner: decide scoped synthetic completion only after reviewing evidence. Measured fitting, accepted observations and model freeze stay blocked/pending. Studio pin and raw data unchanged; CP-L1-002 OPEN. No physical measurements, raw BIN rerun, hardware or Studio compatibility run.

Plot note: clean-case errors are floored at 1e-12 dB for log display only; actual CSV values are unchanged.
