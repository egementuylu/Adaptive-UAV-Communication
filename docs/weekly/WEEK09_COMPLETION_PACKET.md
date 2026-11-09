# Week9 bounded synthetic completion checkpoint

2026-11-09. **CLOSED / PASS for bounded synthetic scope**, by separate
[owner decision](../reviews/OWNER_DECISION_20261109_WEEK09_CLOSURE.md).
PR94 merged23d5a6f. Criteria1–5 retain actual sourcec917734 evidence;
criterion6 now APPROVED. Codex AI author; suggested student roles do not
establish Student A/B work/review. Human review optional and NOT DONE if absent.

| Plan exit criterion | Evidence | Disposition |
|---|---|---|
| 1 clocks/frame/units/causality/unavailable state | WEEK09_RESEARCH,BASELINE_DESIGN,KALMAN_DESIGN,COMPARISON_DESIGN; positionAge distinct from commandAge, predict to decision only, actual command latency once | PASS bounded contract |
| 2 causal hold/CV and edge/negative cases | causalPositionBaseline; hand/stationary/irregular/dropout/future/grid/invalid/cold-start tests; separate baseline and full comparison replay | PASS synthetic |
| 3 Kalman/covariance/cold-start/mismatch | frozen q/R/P0/prior/Joseph/PSD, exact hand covariance, q0/low-noise/stationary/maneuver, invalid/non-PD/overflow tests;17-row component and1212-row comparison covariance replay | PASS synthetic, not calibrated GNSS |
| 4 frozen equal-information comparison | four fixed truth/noise/arrival fixtures, same mount/play/links across hold/CV/Kalman; no tuning or warm-up exclusion; complete raw inputs/outputs and uncertainty diagnostics | PASS frozen experiment |
| 5 clean suites/replay/summary/repeat/hashes | sourcec917734: MATLAB174/Python194 PASS,exit0;80 observations/1212 decisions/4824 RF rows;12+24 summaries;two exports raw+summary CSV identical; source/evidence manifests | PASS actual execution |
| 6 report,scope,review,distinct owner closure | WEEK09_COMPARISON_REPORT records actual non-superiority and limits; report scope/review disclosed; separate linked owner closure APPROVED2026-11-09 | PASS bounded owner-approved closure |

[Comparison report](WEEK09_COMPARISON_REPORT.md),
[execution](../../evidence/week09-comparison-20261109/execution.json),
[manifest](../../evidence/week09-comparison-20261109/manifest.json).
Criteria1-5 support bounded synthetic completion, not exhaustive correctness
or physical applicability. tests/CI green cannot substitute for criterion6.

Post-Claude interpretation boundary: CV's ranking is specific to temporally
correlated deterministic disturbances; it is not a general comparison with
white GNSS noise. The reversed RF ranking is video-offset-specific; unoffset
telemetry mean attenuation follows CV<Kalman<Hold in the moving cases. Tiny
RF differences do not establish a meaningful LQE signal or predictor choice.
See updated WEEK09_COMPARISON_REPORT. Frozen inputs/scores and bounded closure
are preserved; no new physical evidence or Week10 selection inferred.

Post-Claude verification is a separate source/run: see
[finding disposition](../reviews/WEEK09_CLAUDE_DISPOSITION.md), actual MATLAB177/
Python194 and unchanged repeated frozen CSVs. Original criterion5 counts and
sourcec917734 above are preserved, not relabeled. Corrected-head Claude review
NOT RUN; this does not invent new owner approval or change the closed scope.

Historical pre-approval disposition was READY FOR OWNER DISPOSITION /
ACTIVE PENDING, gate OPEN; immutable execution metadata and original report
retain that status at execution time and do not override this approval.

Carry-forward independently of closure: measured fitting BLOCKED,admitted
measurements0,physical GNSS/antenna/backlash not validated,CP-L1-002 OPEN,
Studio pin unchanged/new compatibility NOT RUN; optional human/Claude review
not fabricated. Existing F05/F08/F10 and historical Week7 provenance limits
remain separately documented. No Week10/LQE/video module started here.
