# S1 Student B review package — REVIEWED (diagnostics PASS)

Actual human reviewer: Fehmi Berke Kocabas (Student B), 2026-11-07. Decision: PASS for
diagnostics only; CP-L1-002 POLICY OPEN. Report and independent R2024b Update 10 rerun:
[S1_STUDENT_B_REVIEW_20261107.md](../reviews/S1_STUDENT_B_REVIEW_20261107.md).
The checklist below is kept as originally prepared by the package author.
Tested SHA: **e8cb89a5ffe4729b25f98ddf705b1806546ce358**.
Base main: b1ba680ba7316395348f891c4dad33d79eac0ba7.
Real MATLAB evidence: evidence/s1-refined-r2024b-20261107/README.md.
This author-prepared checklist does not count as a Student B review.

## Required independent checks

- [ ] Inspect diff against main: new profile, experiment, runner and two tests;
      existing model and historical evidence unchanged.
- [ ] Verify hashes, actual MATLAB version/exit0, 55 test outcomes, source SHA,
      empty pre/post statuses and raw blob equality in execution.json.
- [ ] Trace case1–24 factors and extra25–32 signed/off-grid geometry; independently
      verify at least case14 overhead and case31 exit against source/CSV.
- [ ] Verify command timestamps/latency/initial pose/phase windows/RF stay fixed
      while output dt varies. Review the off-grid command invariance regression.
- [ ] Recalculate signed finer-minus-coarser deltas, all 256 finest-pair decisions
      and the zero-exception CSV; examine all four metrics, not capped dB alone.
- [ ] Review the predeclared 0.2dB, 0.005fraction, 0.2deg tolerances and rationale;
      distinguish left-hold empirical quantile convergence from continuous bounds.
- [ ] Confirm old coarse-grid NOT CONVERGED results remain visible, command/latency
      sensitivity is not called numerical error, and uncertainty remains open.
- [ ] Inspect actual PNG/FIG and development failure disclosure; reproduce the
      run independently if required, recording what was executed vs only read.
- [ ] Record findings by file/line with reproduction and PASS / CHANGES REQUIRED
      / BLOCKED for diagnostics only, exact reviewed SHA, real name and date.
- [ ] Separately leave POLICY OPEN until actual mechanical envelope and independent
      controllers are validated. Student B S1 human review is deferred to Week5;
      Week4 uses the owner-named gate in WEEK04_REVIEW.md.

## Unresolved technical risks

ASSUMED RF pattern/bands and synthetic straight-line geometry; no uncertainty
distribution or field calibration. Cyclic pan has no actual hard stops/cable
state, no acceleration-limited dynamics/backlash, GNSS age/watchdog or calibrated
encoder/yaw. Exact zenith has undefined azimuth; turn direction remains convention
dependent. A passing sampled LOS heuristic never proves continuous peak rate.
Independent A radius and C early-turn controllers remain DESIGN ONLY; see
INDEPENDENT_CONTROLLERS_PLAN.md and MECHANICAL_PROVENANCE_TEMPLATE.md.

No Claude execution/review is claimed for this S1 PR. The prior PR38 diagnostic
AI PASS does not approve this new source. Owner decides merge after reviews;
this package author neither merges nor substitutes for a human signoff.

