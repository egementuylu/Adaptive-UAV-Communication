# Week 6 Claude review disposition

Second-review correction: C-6's relative-tolerance description below is
superseded by WEEK06_SECOND_REVIEW_FOLLOWUP.md. Fixed regression uses an
absolute near-zero floor; floating regression uses relative centered variation.
The same followup completes source guards, source-config comparison and config
schema versioning. Historical evidence and original review context are retained.

2026-11-09, Codex AI corrections to the owner-supplied Claude AI report on
641d46bc4d902adaf4800c74596fe47b242b8357. Source document digest is in the
new execution.json. Claude ran Python 151/151 and recalculated exported
arithmetic; MATLAB NOT RUN by Claude. Decision: CHANGES REQUIRED, no equation
error found. Corrected-head Claude/Student A/B review PENDING. Week6 ACTIVE.

| Finding | Disposition |
| --- | --- |
| C-1 survivor distributions | Every unconstrained slope/intercept and raw diagnostic prediction retained, including rejected attempts. Accepted columns remain NaN after rejection; diagnostics cannot replace them. Negative-slope MATLAB test and separate Python arithmetic verify this. Complete distributions below supersede conditional parameter tables. |
| C-2 hardcoded design | Schema-v2 exports serialize resolved links/frequencies, d0, seeds and block counts; MATLAB/Python consume this snapshot. Only legacy schema-v1 evidence uses a clearly immutable historical snapshot. Tests change d0=20 m, frequencies=915/5600 MHz and partition counts in both languages. |
| C-3 asymmetric diagnostics | Both models export slope and maximum holdout prediction sensitivities, including rejected attempts; independently recomputed in Python. |
| C-4 test gaps | Added deterministic/nondefault-design driver tests, retained rejections, negative slope, d<d0, link mismatch, near-rank and sensitivity-oracle tests. |
| C-5 unscored invalid rows | Strict experiment-package contract intentionally retained: ALL synthetic rows must have finite observations/valid distances. Unscored observations cannot affect coefficients but may invalidate the package. Negative test added; this is not a standalone calibration-only API. |
| C-6 rank tolerance | Both use sqrt(eps)*max(1,max(abs(x_cal))); floating applies it to centered x. Minimum samples/distinct-range requirements still differ with parameter count. Numerical rank is not physical informativeness. |
| C-7 output/source guards | All Week06 exporters/full-suite runner atomically create output directories with Java createDirectory, refusing existing/concurrent creation. Repeat-creation test added. Entrypoints reject ignored MATLAB sources and missing/multiple/external resolutions of key study functions using which -all; actual clean executions passed these checks. Comments corrected. |
| C-8 label aliases | Block IDs must be trimmed lowercase; sample IDs trimmed, retaining case-sensitive semantics. Reject ambiguity instead of silently rewriting. Whitespace/case tests added. |
| M-1 dependence | Explicit correction and covariance diagnostic below. No independent-holdout claim. |
| M-2 generator preference | Explicit below; experiment cannot select a model for hardware. |
| M-3 applicability | Missing criteria enumerated below, no invented threshold. |
| M-4 new seeds | New realization, same design; not independent scenario/geometry validation. |
| M-5 norms | Euclidean perturbation norms are not confidence intervals; assumed covariance analysis is separate. |

## Primary narrow-case result all attempts

Telemetry, seeds 101–120; second role is paired frequency translation, not
extra independent evidence. Primary result is rejection and severe instability.

| Quantity | Fixed | Floating |
| --- | ---: | ---: |
| Attempts | 20 | 20 |
| Rejected nonpositive slopes | 14 / 20 | 9 / 20 |
| Unconstrained n median ALL attempts | -67.8469 | 6.70964 |
| Unconstrained n range ALL attempts | [-198.765,252.258] | [-430.872,641.043] |
| Slope sensitivity | 59.5687 | 124.981 |
| Max holdout prediction sensitivity | 1129.32 | 2368.98 |

The previous five common successful attempts are **NOT EVALUABLE FOR MODEL
APPLICABILITY**. Historical conditional errors remain traceable, not a
representative parameter distribution. Raw diagnostics are never admitted
predictions. All cases are in all-attempt-summary.json. Base geometry slope
sensitivity is 0.0215474/0.260317, max prediction sensitivity 0.408503/1.94142,
fixed/floating. These quantify amplification for this geometry only.

## Cross-guard correlation

Stationary ASSUMED AR(1) continues through calibration, four guard samples and
holdout. Last calibration t=15 to first holdout t=20 is lag five: rho^5=0.59049
for rho=0.9. E-folding time -1/log(rho)=9.49122 samples. Guard does not establish
independence. These are blocked correlated-sequence extrapolation diagnostics,
not independent generalization or out-of-flight validation.

Prediction-noise variance is w^T Sigma_cal w. For residuals construct full
sequence v with calibration weights and -1 at the held-out index; v^T Sigma v
includes cross covariance. Sigma_ij=sigma^2*rho^abs(i-j), ASSUMED sigma=2 dB.
This conditional noise variance excludes deterministic bias and is not measured
uncertainty or a confidence interval. Base-geometry maximum prediction-noise
standard deviation is 0.817/3.883 dB under IID and 2.556/6.691 dB under AR,
fixed/floating. Max AR residual-noise standard deviation is 3.189/6.913 dB;
maxima need not occur at one sample. See covariance.json and the reproducible
week06_covariance_diagnostic.py with quadratic-form hand-oracle tests. AR
columns for narrow geometry are counterfactual; its generator is IID.

## Generator preference and unresolved applicability

Six of seven cases retain the fixed FSPL anchor, with noise/outlier/holdout
perturbations. Only intercept-offset changes the global anchor. Apparent
fixed-model advantage largely reflects the generating law; no real-link FSPL
intercept or hardware model selection follows. New realization, same design:
fresh seeds do not independently test scenario-family, geometry or split
choices motivated by earlier observations.

Before any measured fit or applicability/admission policy, resolve calibration
log-distance support versus prediction range; source-backed noise/covariance
and an externally justified accuracy budget; amplification/extrapolation;
physical parameter ranges (TO_BE_VERIFIED); residual/leverage/influence checks;
response decoding, geometry and exact hardware identity. Human review must
justify limits. No universal slope/guard threshold or new authorization is
introduced; positivity remains insufficient.

## Actual verification and decisions

Clean MATLAB R2026a U5 PCWIN64 at 0e11da1da8623dc0d190241dccfa25d6348a3b88:
141/141 PASS, zero failed/incomplete, exit 0. Two comparison schema-v2 exports
are byte-identical; robustness schema-v2 export completed. Python at
ed0915b1ab0846da4ae602c492956327b19aff00: 154/154 PASS. MATLAB/config unchanged
between these sources; later executable additions are Python checks/analysis.
Verifiers checked 280 paired attempts (28/20 rejections) and 280 robustness
attempts (22 rejections), including raw diagnostics. Historical evidence is
unchanged. Python does not independently reproduce RNG sequences.

H-1 past merges/MERGE_GATE scope remain owner decisions, no retrospective
approval or administrative change. H-2/H-3 model, applicability, noise/guard and
scoped acceptance remain Student A/B and owner decisions. H-4 measured fitting
BLOCKED; approved observations 0; CP-L1-002 OPEN. No Studio pin, hardware,
measurement-policy or raw-data change. Corrected-head Claude/Student A/B review,
Studio GUI/compatibility, hardware and measured fitting NOT RUN.

Reviewer follow-up: compare final head with 641d46b; challenge raw/accepted
separation, nondefault-design propagation, symmetric diagnostics, strict-data
and label decisions, atomic/source guards and covariance assumptions. Rerun
MATLAB/Python and record exact-head READ/RUN/NOT RUN scope. This disposition
and passing tests do not close Week6 or approve the corrected head.
