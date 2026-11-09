# Week9 frozen prediction / shared tracker / dual-link comparison

Current disposition2026-11-09: Week9 CLOSED/PASS only for bounded synthetic
scope by [separate owner decision](../reviews/OWNER_DECISION_20261109_WEEK09_CLOSURE.md).
Report below is the historical pre-approval execution checkpoint; its
ACTIVE/PENDING/owner-open wording describes the original execution time.

2026-11-09, Codex AI. Software/experiment validation PASS for bounded synthetic
design W9-PREDICTION-COMPARISON-V1. Historical Week9 ACTIVE/PENDING, owner closure OPEN.
No measured GNSS, calibrated hardware or universal predictor winner established.

## Actual execution and provenance

Entry PR93 mergedmain0f9337ef6e169f713975b1942413ac30bc4565f7.
Numerical design was committed in PR92 before Kalman/benchmark implementation
and carried into main in PR93. The benchmark consumes its exact JSON settings.
Actual clean sourcec9177348ac290b7b543fc9ed3806d79e6bdac3ee:
MATLAB R2026a Update5 PCWIN64 174 PASS,0failed/incomplete,exit0;
Python3.11.1 194 PASS,exit0. No tolerance changes or evaluation-based tuning.
Two exclusive external exports from this source; every raw/summary CSV pair
byte-identical. Code after this source unchanged; later additions docs/evidence.

80 original-index observations,1212 decisions,4824 tracker/link rows verified
against separate Python reconstruction; all21 upper covariance cells, available/
initialization/age state, truth/estimates/velocity, LOS/pose/motor/play state,
command age and both links' gain/loss/Rx audited. Python rebuilds Kalman via
scalar conditional-covariance filters and motor/play event replay, not MATLAB
calls. It reuses separately authored Python geometric/RF arithmetic from the
prior audited Week8 oracle; this is not independent human review or physical
model validation. Frozen absolute state/cov1e-8,angle1e-7deg,RF1e-8dB tolerances.

Tracked exclusive summary generator runs only after raw-row validation and
checks12 decision groups plus24 RF groups. Six new Python test groups cover
every numeric decision/RF field, changed observations/clocks, missing/duplicate/
extra identities, altered statistics, unavailable substitution, schema/cell
errors, forged admission and no overwrite/no summary from corrupted raw rows.
MATLAB integration tests actually rerun identical commands at0.05s outputs and
compare common times to0.1s; video peak-gain mutation leaves mount/telemetry
unchanged and changes video Rx by exactly3dB. No hidden truth command fallback:
commands begin0.4s, first arrival0.65s; initial pose held before that time.

## Fixed-design results

3D position RMSE in m over all available decision samples, including cold start.
Each case/method has101 total decisions,99 available,5 cold-start samples.
Unavailable decisions0/0.2s remain in raw data; no warm-up exclusion.

| Case | Hold | CV | Kalman | Maximum position age s |
|---|---:|---:|---:|---:|
| stationary | 1.593027 | 2.016310 | 2.174945 | 1.2 |
| cv | 8.777546 | 2.836424 | 2.874470 | 1.2 |
| maneuver | 14.827813 | 2.762839 | 3.784434 | 1.2 |
| dropout | 18.621832 | 3.071016 | 3.600681 | 5.2 |

Hold is best for the stationary fixture; CV has lower position RMSE than Kalman
on all four fixtures with the frozen parameters. This is an observed result,
not a reason to retune q/R on evaluation. Deterministic bounded disturbances
are NOT draws from R4I; model covariance is conditional assumed uncertainty,
not measured GNSS error calibration or empirical coverage.

Mean video attenuation in dB over all201 output samples, including acquisition:

| Case | Hold | CV | Kalman |
|---|---:|---:|---:|
| stationary | 1.202980 | 1.202980 | 1.202980 |
| cv | 0.615442 | 0.617241 | 0.616828 |
| maneuver | 0.535735 | 0.542894 | 0.542997 |
| dropout | 0.615442 | 0.617241 | 0.616836 |

Lower position RMSE does not imply lower antenna attenuation here: shared
tracker play/latency and the fixed5deg video boresight offset affect pointing
and link loss. Hold's lower mean video attenuation in the moving fixtures is
not a general recommendation. The stationary commands stay within the frozen
play deadband, producing identical RF outcomes across methods. Max video loss
is1.202980dB across all groups in these fixtures, not a hardware/QoS bound.
Complete unrounded statistics for both links, including pose/Rx, are retained
in raw CSV and decision-summary.csv/RF-summary.csv. Means are sample-weighted.

## Reproduction and limits

[Execution,source hashes,repeat digests](../../evidence/week09-comparison-20261109/execution.json),
[manifest](../../evidence/week09-comparison-20261109/manifest.json),
[frozen design](WEEK09_COMPARISON_DESIGN.md),
[decision statistics](../../evidence/week09-comparison-20261109/decision-summary.csv),
[RF statistics](../../evidence/week09-comparison-20261109/RF-summary.csv).

MATLAB: addpath('scripts'); run_week06_validation('../week09-comparison-validation');
export_week09_comparison('../week09-comparison-a'); export_week09_comparison('../week09-comparison-b');
Python: python -B scripts/week09_comparison_audit.py EXPORT_FOLDER --write-summaries
once per fresh export; omit flag to verify existing summaries. Full Python:
python -B -m unittest discover -s scripts -p 'test_*.py' -v.
Logs/full per-test CSV/sourceGitBlobSHA256 retained. Archived logs normalized
UTF8/LF and redacted; raw repeat digests refer to original export bytes. The
reused runner's Week6 footer is historical, not Week9 disposition.

Measurements0,fittingAuthorized=false,measured fitting BLOCKED,hardware
applicability NOT_ESTABLISHED,CP-L1-002 OPEN. No noise calibration, hardware
antenna/backlash validation, overhead policy, receiver threshold/outage/QoS,
LQE/video adaptation, Studio pin/GUI/new compatibility, corrected-head Claude
or Student A/B review claimed. Human reviews optional; absent NOT DONE. This
report and tests do not provide the separate Week9 owner closure decision.
