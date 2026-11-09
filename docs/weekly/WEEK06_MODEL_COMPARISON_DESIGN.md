# Predeclared synthetic fixed/floating-intercept comparison

Design recorded with implementation before execution. Both candidates reported;
no automatic winner, tuning, gate threshold or measured-model approval.

The seven PR74 scenarios remain fixed, but the new cohort uses seeds 101–120
instead of 1–20. This is a fresh synthetic noise cohort from the same assumed
generator, not an independent physical validation dataset. Earlier holdout
results motivated this follow-up; the original cohort must not be called blind
validation of the new model. New model and cohort are frozen before scoring.

Compare PL=FSPL(d0,f)+n*x and PL=alpha+n*x, x=10log10(d/d0), d0=10 m.
The second model estimates alpha [dB] and dimensionless n using calibration
rows only: n=sum((x-xbar)*(y-ybar))/sum((x-xbar)^2), alpha=ybar-n*xbar.
Centering/scaling avoids raw normal equations. At least three calibration
observations and numerically distinct ranges are required. This numerical rank
check is not a physical data-quality threshold. Finite positive slopes required;
all rejections retained without clipping/retry.

Floating-intercept slope sensitivity is 1/||x_cal-xbar||2. Prediction sensitivity
at x is sqrt(1/N+(x-xbar)^2/sum((x_cal-xbar)^2)). These are deterministic
Euclidean response-perturbation norms, not confidence intervals or uncertainty
estimates. Distances of prediction points enter diagnostics only; they never
choose coefficients, fit subsets or model settings. Narrow support remains a
limitation even if a numerical solution exists.

Expected question, not pass requirement: can a fitted intercept absorb an
assumed +6 dB global offset, and what variance/extrapolation cost does adding
that parameter impose? Lower calibration error from an extra parameter does
not establish better holdout performance. Noise correlation and paired link
sequences remain synthetic assumptions, not additional independent trials.

Report all 280 paired attempts, both rejection counts, parameter distributions,
calibration/holdout errors and their pairing. NaN means rejected/unavailable,
not zero. No hardware thresholds or fitted admission policy are introduced.
Measured fitting remains BLOCKED, CP-L1-002 OPEN, accepted observations zero.
