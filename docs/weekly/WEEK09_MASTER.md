# Week9 engineering log

2026-11-09, Codex AI. Opened planning/inventory after user said continue.
Verified PR88 merged as4611e24; its current main CI week05_python SUCCESS.
Prior actual validation MATLAB160/Python178 is archived, not rerun for startup.
Confirmed D-013/D-014 and existing tracker age/event timing before planning.

Recorded measurement/arrival/decision/actuation distinction and initial CV/
Kalman contract. Numeric fixtures/Q/R/P0 and experiment scoring remain TODO.
No new scientific source, tests, configuration, outputs, fitting or Studio pin.
Human/Claude corrected-head review NOT RUN. User-supplied Claude report of
50f7bc3 remains the only combined reviewer report.

## First causal baseline slice

Preimplementation design committed f0ff79b before source98ddedc. Added pure
causal hold/CV observer and five analytical/negative test groups. Actual
clean-source MATLAB165/Python178 PASS; logs and source hashes archived.
No independent human review, Kalman, full export benchmark or Studio pin work.
Week9 remains ACTIVE/PENDING. W9-3 full separate replay is still pending;
MATLAB analytical tests do not replace it.

## Separate analytical replay

Previous W9-3 pending entry is historical. Design f5f1030 precedes source0699deb.
Actual full MATLAB165 and Python185 PASS,exit0; two clean-source exports and
separate Python field-by-field replay PASS for8 observations/17 decisions.
Repeated CSVs byte-identical. [Report](WEEK09_REPLAY_REPORT.md) and evidence
retain source identity, logs, all results and hashes. No Kalman/full integrated
benchmark/Studio work or owner closure; Week9 ACTIVE/PENDING.

## Kalman and benchmark preimplementation freeze

W9-PREDICTION-COMPARISON-V1 and numerical/API Kalman design committed before
any Kalman code or scoring. Defaults q1,R4I,position variance4,velocity variance25,
zero prior velocity; all ASSUMED. Four deterministic scenarios, common inputs,
clocks/actuator/RF, raw-row and summary schemas, metrics and tolerances frozen.
Exact rational single-axis Kalman hand case checked separately; JSON parsed,
row-count arithmetic and whitespace checked. No new MATLAB/Python suite or
predictor/benchmark execution claimed by this documentation/configuration change.
PR91 remains pending; this design stacks on it, no merge or closure implied.

## Causal Kalman implementation

Previous pending PR status is historical. Live PR91 mergedmain4fbe418; PR92
merged into its old feature base, so identical design patch carried into this
main-based branch before code. Actual clean source13992be: MATLAB172/Python188
PASS,exit0; two17-row exports/independent scalar covariance replays PASS,
raw JSON identical. [Report](WEEK09_KALMAN_REPORT.md). Kalman component tested,
full noisy/integrated comparison NOT RUN,Week9 ACTIVE/PENDING. No student,
Claude, hardware, fitting, Studio acceptance or owner closure invented.

## Frozen common-input comparison and completion checkpoint

PR93 mergedmain0f9337e. Implemented precommitted four-case hold/CV/Kalman
comparison and separate all-row/summary replay. Actual clean sourcec917734:
MATLAB174/Python194 PASS,exit0; all80/1212/4824 raw rows and12+24 summary groups
verified;two exports' five CSVs byte-identical. Grid-invariance and video
isolation executed. No evaluation tuning. Stationary hold has best position
RMSE; CV lower than Kalman in all four cases; RF does not preserve this ordering.
[Report](WEEK09_COMPARISON_REPORT.md). Criteria1-5 evidenced;criterion6 owner
closure pending; Week9 READY FOR OWNER DISPOSITION / ACTIVE PENDING.

## Owner-approved bounded closure

The pending status above is historical. On2026-11-09 owner answered exactly
“devam” to the concrete PR94 merge/Week9-only synthetic CLOSED/PASS question.
PR94 was already merged on reinspection at expected headdbd1403/merge23d5a6f;
no duplicate merge or fabricated pre-merge review. Separate
[owner decision](../reviews/OWNER_DECISION_20261109_WEEK09_CLOSURE.md) records
scope and carry-forward. Current Week9 CLOSED/PASS for declared synthetic
components/experiment only. Documentation-only recording, no new scientific
run/source/config/evidence/pin/settings changes, no Week10 start. Existing
fitting/measurement/hardware/policy/Studio/review limitations remain open.
