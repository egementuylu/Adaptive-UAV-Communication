# Week06 — calibration versus held-out validation

Current status: CLOSED / OWNER-DIRECTED (2026-11-09), bounded synthetic
software/experiment/quality scope. Human reviews are optional under the owner
amendment; absence is NOT DONE, not a progress blocker. Measured fitting
BLOCKED, admitted observations0, CP-L1-002 OPEN; no physical model freeze.
See WEEK06_REVIEW.md and
../reviews/OWNER_DECISION_20261109_WEEK06_CLOSURE.md. Earlier entries below
retain historical scope/status and do not override the current decision.


Historical opening status: ACTIVE / PENDING, started 2026-11-09 at the owner's explicit request.
Base main: `342ab5f8f7f4f058ad9476261d9e728fee75c03d` (PR69).
No Week06 plan/master/implementation existed in that tree. The existing
ROADMAP_14_WEEKS assigns Week6 a fitted model and RMSE/MAE validation package.
The measured deliverable remains conditional on the carried prerequisites.

## Work packages and original responsibilities

| Package | Responsible role | Concrete deliverable / dependency |
| --- | --- | --- |
| W6-1 metric contract and equations | Student A/owner | Explain residual sign, dB units, RMSE/MAE/bias and synthetic model interface; review AI implementation |
| W6-2 independent verification | Student B | Independently calculate the hand oracle, rerun clean-source tests, challenge leakage checks and record exact head |
| W6-3 synthetic calibration experiment (next increment) | Student A/owner | Propose fixed CI or floating-intercept model, identifiability and calibration-only parameter estimation; no holdout-driven tuning |
| W6-4 split and applicability review | Student B | Review B1 correlation, guards and effective sample limitations; predeclare candidate flight/segment split before any measured estimate |
| W6-5 joint acceptance | Both students + owner | Resolve carried Week5 scientific gates before measured fitting/model freeze; separate named decisions |

These are assignments, not claims that either student has performed the work.
Codex AI prepares the first isolated software increment. Approximate A/B balance
is preserved; each reviews the other's scientific work.

## First increment actually implemented

`evaluateSyntheticHoldout` scores fixed synthetic path-loss predictions against
predeclared calibration/holdout blocks. Reports per-partition count, RMSE, MAE,
bias and unscored guard/exclusion counts. Rejects reused sample IDs, blocks in
both scored partitions, missing holdout, measured/raw-unit input and nonfinite
values. It does not estimate parameters, generate splits or prove independence.
It is intentionally the validation foundation of the roadmap deliverable.

## Original exit gates retained for historical traceability

1. Student A explains equations, model assumptions and identifiability; Student B
   independently verifies sources, units, numerical oracle and exact-head code.
2. Actual clean-SHA MATLAB regression and Python regression archived with
   environment, counts, failures/incomplete/skips, logs and SHA-256 manifest.
3. Synthetic calibration-only fit plus fixed held-out prediction experiment,
   reproducible input/prediction/partition references and comparison to FSPL;
   no parameter selection using held-out error. Software now implemented by
   the synthetic fit and deterministic experiment increments; independent
   human acceptance remains PENDING. See WEEK06_EXPERIMENT.md.
4. Before measured fitting: explicit authorization, admitted observations and
   calibrated response semantics, exact link/config/geometry applicability,
   predeclared reviewed split/correlation policy and remaining Week5 human gates.
   If unavailable, measured deliverable stays BLOCKED; synthetic work proceeds.
5. Named student cross-review and separate owner gate disposition at current
   final head. Draft PR and green tests alone do not close Week6.

## Carried scientific state

Week5 CLOSED / OWNER-DIRECTED is respected, not reopened. Its six original
scientific gates are not blanket PASS: see the closure decision and
WEEK06_MASTER. B0 diagnostic/recovery-sensitivity only; B1 blocks candidates
only; S1 secondary. `fittingAuthorized=false`, accepted measurements 0,
CP-L1-002 OPEN, no RSSI/dBm or PLR conversion or RFD868x/RFD900x transfer.
Existing policy-v1 partition values and all historical evidence stay intact.
Studio pin is held until a dedicated reviewed compatibility PR is justified.
