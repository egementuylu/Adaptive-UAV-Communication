# Week9 causal Kalman component validation

Historical checkpoint: original execution/design status below is preserved.
Current Week9 bounded synthetic CLOSED/PASS is recorded in
[owner decision](../reviews/OWNER_DECISION_20261109_WEEK09_CLOSURE.md);
this document does not reopen that gate.

2026-11-09. PASS for frozen analytical Kalman component; Week9 ACTIVE/PENDING.
Codex AI implementation and separate arithmetic, not independent human review.
Full noisy tracker/RF comparison is NOT RUN; no universal superiority claim.

PR91 merged to main4fbe418. PR92 merged into feature/week09-baseline-replay
as de158b4, not main. This branch carries the identical design patch127c42e
as3c0e635 on top of main, then implements it; no gate/merge decision inferred.

causalKalmanPosition accepts strictly increasing measurement/arrival clocks,
uses only arrived observations, initializes once from first sample, uses
measurement-epoch F/Q updates and Joseph covariance with linear solves.
Decision projections are copies; extra decision timestamps cannot double-update
or feed projected covariance back. Position age remains distinct from command
age. Strict spec fields, finite inputs, PD R, symmetry/PSD and overflow checks
fail explicitly; no jitter/clipping. Assumed initial velocity/covariance and
q/R are the precommitted design, not fitted/calibrated hardware parameters.

Actual clean source13992beffa27edec50e813b8a356b673e82256be:
MATLAB R2026a Update5 PCWIN64 172 PASS,0failed/incomplete,exit0;
Python3.11.1 188 PASS,exit0. Seven MATLAB groups cover exact hand state/all
covariance blocks and single assimilation, stationary/low-noise CV/q0,
irregular arrival vs measurement clocks/dropout, future mutation/common-grid,
correlated R/empty states, invalid spec/streams/overflow, maneuver mismatch
and large finite covariance. No performance-based pass threshold.

Separate Python reconstructs four frozen baseline fixtures and replays each
decision from scratch using independent scalar2x2 axis filters and conditional
covariance subtraction (MATLAB uses6x6 Joseph). All17 rows, positions/velocities,
36 covariance cells and availability/age/index pass1e-8 absolute tolerance.
Three Python groups include mutation of every state/covariance cell, unavailable
substitution, future indices, missing/extra/duplicate rows and schema tampering.
Two clean-source exclusive exports produce byte-identical raw kalman.json.

Earlier source73db095 passed171 MATLAB/188 Python and replay; final source
adds maneuver/large-covariance regression and symmetrizes via P/2+P'/2 to avoid
avoidable overflow from P+P'. Final full suites/exports rerun; tolerances unchanged.

[Execution/source hashes/repeat digest](../../evidence/week09-kalman-20261109/execution.json),
[manifest](../../evidence/week09-kalman-20261109/manifest.json),
[Kalman design](WEEK09_KALMAN_DESIGN.md),
[analytical replay design](WEEK09_KALMAN_REPLAY_DESIGN.md).
Logs/full test CSV retained; transformations explicitly recorded. The existing
validation runner's Week6 footer is historical, not Week9 status. Later commits
only add docs/evidence. No fresh GNSS, measured fitting, hardware, Studio pin/
GUI/compatibility, human or corrected-head Claude review claimed.
Measurements0, fitting BLOCKED, CP-L1-002 OPEN. Next: frozen4-case noisy
hold/CV/Kalman common-input tracker/RF comparison, all-row/summary audits and
separate eventual owner closure. No automatic merge.
