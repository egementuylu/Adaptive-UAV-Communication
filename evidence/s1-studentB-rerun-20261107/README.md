# S1 independent rerun — Student B, 2026-11-07

Executed by Student B (Fehmi Berke Kocabas) on Student B's own Windows machine with
MATLAB **R2024b Update 10** (24.2.0.3361896), using the committed runner
`scripts/invoke_cp_l1_002_refined_validation.ps1` on a fresh clone checked out at
source **e8cb89a5ffe4729b25f98ddf705b1806546ce358** (PR #39 tested SHA).
The original evidence (`evidence/s1-refined-r2024b-20261107/`) was produced on the
owner's machine with R2024b **Update 9**.

## Execution proof (files in this folder, as written by the runner)
- `execution.json`: sourceSHA e8cb89a…, matlabExitCode 0, postGitExitCode 0,
  preStatus/postStatus empty, raw evidence blob 04e3fe0… unchanged before/after.
  Completed 2026-11-07T18:42:45Z.
- `matlab.log`: run start 18:36:28 UTC, `S1 FINEST-PAIR ALL-METRIC PASS=1; exceptions=0`,
  `COMPLETE: 55 tests; 24 summary + 96 sensitivity cases. POLICY OPEN.`
- `test-results.csv`: 55 passed, 0 failed, 0 incomplete; same test names as the original run.

## Reproducibility result
Every numerical output of this rerun is **byte-identical** to the committed original
evidence. The identical files are not duplicated here; their SHA-256 values are listed in
`SHA256SUMS.csv` (column `matchesOriginal` = the same hash appears in
`evidence/s1-refined-r2024b-20261107/SHA256SUMS.csv`).

| Output | Rows | Result |
|---|---|---|
| refined-metrics.csv | 768 | identical |
| successive-deltas.csv | 512 | identical |
| convergence-exceptions.csv | 0 (header only) | identical |
| 24-scenarios.csv, 96-sensitivity.csv, sensitivity-assessment.csv | 24 / 96 / 4 | identical |
| test-results.csv | 55 | identical |
| refined-manifest.json | — | identical |

Different machine and different MATLAB update, zero numerical difference. Only files that
carry timestamps/version (`execution.json`, `matlab.log`) and the rendered `convergence.png`
differ, as expected.

## Not included
`convergence.png` / `convergence.fig` (rendering only; PNG hash recorded), the runner's
`-launch.log`. Review findings and the Student B decision are in
[`docs/reviews/S1_STUDENT_B_REVIEW_20261107.md`](../../docs/reviews/S1_STUDENT_B_REVIEW_20261107.md).
