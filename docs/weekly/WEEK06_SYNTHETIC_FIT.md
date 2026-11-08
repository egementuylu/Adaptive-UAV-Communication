# Synthetic calibration-only close-in experiment

AI-authored Week 6 increment, 2026-11-09. Independent human review PENDING.

`fitSyntheticCloseIn(s, scenario, d0)` composes the existing Week 5 FSPL
scenario validator with the Week 6 partition evaluator. It accepts explicitly
ASSUMED path loss [dB] and slant distances [m] for one link at a fixed assumed
frequency [Hz]. It never reads raw measurements or modifies inputs/files.

Model: PL(d) = FSPL(d0,f) + n*x, x = 10*log10(d/d0).
Only CALIBRATION rows enter least squares: n = sum(x*y)/sum(x^2), where
y = observed PL - FSPL(d0,f). The implementation scales x before solving.
The intercept is fixed, not estimated. Positive finite n is required; there is
no clipping or parameter selection from holdout. Two distinct calibration
ranges are required; ranges below d0 are rejected. Parameter bounds beyond
positivity and measured hardware applicability have not been established.

Input s uses the evaluateSyntheticHoldout contract plus distance_m. Caller
predicted_dB is ignored/optional; predictionRef identifies this declared
experiment, and output metric references append the model identity. Scenario
must match dataset distances and link, and meet existing ideal-LOS geometry,
frequency-role and provenance checks. Partition identifiers are declarations,
not authenticated origin or proof of statistical independence.

The function returns frozen fitted predictions and fixed FSPL predictions,
with separate calibration/holdout RMSE, MAE and bias. Synthetic inputs remain
ASSUMED, the exponent is FITTED and predictions/metrics are DERIVED. Nested
evaluator status SYNTHETIC_UNCALIBRATED is its conservative legacy contract;
the experiment status is SYNTHETIC_FITTED_REVIEW_PENDING. fittingAuthorized
stays false (measured admission), accepted measurements remain zero.

Tests use noiseless n=3 and an independent n=3.1 arithmetic oracle. They
perturb holdout without changing the fit, add extreme unscored observations,
and reject malformed numbers, invalid frequency/distance, degenerate ranges,
nonpositive fitted exponent, measured provenance and sample/block reuse.
Fixtures are numerical ASSUMED examples, not hardware parameter estimates.

Actual execution records are in evidence/week06-synthetic-fit-20261109.
Initial run had one incorrect test expectation (d0=30 m was below all fixture
ranges); corrected to 300 m and rerun. This was a test defect, not a change
to the model equation. No run failure is represented as a pass.

Next: Student A explains assumptions/identifiability; Student B independently
reruns and checks split/metrics on the exact final head. Separate owner
disposition before merge/model freeze. Week 6 ACTIVE/PENDING; measured fitting
BLOCKED, CP-L1-002 OPEN. Studio pin unchanged; no Studio GUI, raw BIN rerun,
hardware execution, empirical RF claim or RFD868x-to-RFD900x transfer.
