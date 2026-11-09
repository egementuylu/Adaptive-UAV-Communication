# Week9 bounded synthetic completion checkpoint

2026-11-09. READY FOR OWNER DISPOSITION; Week9 ACTIVE/PENDING, gate OPEN.
No automatic merge or closure. Codex AI author; suggested student roles do not
establish Student A/B work/review. Human review optional and NOT DONE if absent.

| Plan exit criterion | Evidence | Disposition |
|---|---|---|
| 1 clocks/frame/units/causality/unavailable state | WEEK09_RESEARCH,BASELINE_DESIGN,KALMAN_DESIGN,COMPARISON_DESIGN; positionAge distinct from commandAge, predict to decision only, actual command latency once | PASS bounded contract |
| 2 causal hold/CV and edge/negative cases | causalPositionBaseline; hand/stationary/irregular/dropout/future/grid/invalid/cold-start tests; separate baseline and full comparison replay | PASS synthetic |
| 3 Kalman/covariance/cold-start/mismatch | frozen q/R/P0/prior/Joseph/PSD, exact hand covariance, q0/low-noise/stationary/maneuver, invalid/non-PD/overflow tests;17-row component and1212-row comparison covariance replay | PASS synthetic, not calibrated GNSS |
| 4 frozen equal-information comparison | four fixed truth/noise/arrival fixtures, same mount/play/links across hold/CV/Kalman; no tuning or warm-up exclusion; complete raw inputs/outputs and uncertainty diagnostics | PASS frozen experiment |
| 5 clean suites/replay/summary/repeat/hashes | sourcec917734: MATLAB174/Python194 PASS,exit0;80 observations/1212 decisions/4824 RF rows;12+24 summaries;two exports raw+summary CSV identical; source/evidence manifests | PASS actual execution |
| 6 report,scope,review,distinct owner closure | WEEK09_COMPARISON_REPORT records actual non-superiority and limits; report scope/review disclosed. Explicit Week9 closure decision NOT YET GIVEN | Report ready; OWNER DISPOSITION PENDING |

[Comparison report](WEEK09_COMPARISON_REPORT.md),
[execution](../../evidence/week09-comparison-20261109/execution.json),
[manifest](../../evidence/week09-comparison-20261109/manifest.json).
Criteria1-5 support bounded synthetic completion, not exhaustive correctness
or physical applicability. tests/CI green cannot substitute for criterion6.

Carry-forward independently of closure: measured fitting BLOCKED,admitted
measurements0,physical GNSS/antenna/backlash not validated,CP-L1-002 OPEN,
Studio pin unchanged/new compatibility NOT RUN; optional human/Claude review
not fabricated. Existing F05/F08/F10 and historical Week7 provenance limits
remain separately documented. No Week10/LQE/video module started here.
