# Week9 causal baseline replay â€” 2026-11-09

Historical checkpoint: original execution/design status below is preserved.
Current Week9 bounded synthetic CLOSED/PASS is recorded in
[owner decision](../reviews/OWNER_DECISION_20261109_WEEK09_CLOSURE.md);
this document does not reopen that gate.

PASS for W9-CAUSAL-REPLAY-V1 analytical fixtures only. Week9 ACTIVE/PENDING.
Codex AI authored both implementations; separate Python arithmetic is not
independent human review or physical accuracy validation.

Design f5f1030 was committed before implementation0699deb4cb26f84a1918ac1dc040882f1ebb8c70.
Executed that clean tracked source with MATLAB R2026a Update5 PCWIN64:
165 PASS, zero failed/incomplete, exit0; two external exclusive exports.
Python3.11.1 full suite185 PASS,exit0, including7 replay regression tests.
Both exports pass separate Python oracle for8 observation and17 decision rows,
all columns including availability/initialization/index/measurement age and
held/CV ENU. The two raw CSV pairs are byte-identical; digests retained.
Fixtures cover hand/equality/cold-start, irregular clocks/dropout, stationary
and no-observation states. Regression mutations challenge every numeric column,
observations/timestamps, row identity/schema, missing/duplicate/extra rows,
future leakage, nonfinite output and forged admission.

The Python oracle reconstructs fixed input fixtures independently and filters
all available observations; it does not call MATLAB or reuse its cursor logic.
These fixed fixtures are not a noise/maneuver or Kalman/tracker benchmark.
Existing MATLAB future-mutation and common-grid tests remain in the165 suite.

[Execution and source hashes](../../evidence/week09-replay-20261109/execution.json),
[manifest](../../evidence/week09-replay-20261109/manifest.json),
[design](WEEK09_REPLAY_DESIGN.md).

Commands: addpath('scripts'); run_week06_validation('../week09-replay-validation');
export_week09_baseline('../week09-replay-a'); export_week09_baseline('../week09-replay-b');
then python -B scripts/week09_baseline_audit.py EXPORT_FOLDER for each output.
Full Python: python -B -m unittest discover -s scripts -p 'test_*.py' -v.
Existing dependency environment selected explicitly. The reused full-suite
runner's Week6 footer is historical and does not close or describe Week9.
Source hashes bind scientific code, tests, config, experiment and scripts;
export metadata SHA/tree additionally match the actually executed commit.
Only docs/evidence changed after execution. Log normalization is recorded.

Next: freeze Kalman Q/R/P0/prior/numerical covariance rules and the entire
equal-input benchmark before implementation/scoring. No Kalman or tracker/RF
comparison, fresh GNSS data, fitting, hardware, Studio integration, corrected
Claude or student review claimed. Measurements0/fitting BLOCKED, CP-L1-002 OPEN.
Studio pin unchanged; no gate closure or automatic merge.
