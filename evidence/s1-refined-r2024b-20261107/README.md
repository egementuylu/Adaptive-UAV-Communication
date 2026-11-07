# S1 refined numerical convergence — real MATLAB evidence

Tested source: **e8cb89a5ffe4729b25f98ddf705b1806546ce358**.
Base main: b1ba680ba7316395348f891c4dad33d79eac0ba7 (PR37/38 merged).
Actual MATLAB: 24.2.0.3212159, R2024b Update 9, 2026-11-07.
Process exit **0**, **55 PASS / 0 FAIL / 0 INCOMPLETE** (53 existing + 2 new).
`execution.json` records empty pre/post tracked AND untracked status and raw
Week3 evidence blob equality. Outputs were outside the checkout during execution.
Final evidence/docs commits do not modify tested code/config/tests/scripts.

## Predeclared criteria and actual outcome

Profile `CP-L1-002-S1-refined-v1`, config/cp_l1_002_refined.json was committed
before execution. Only output dt varies: 0.02, 0.01, 0.005s. The finest pair is
0.01 -> 0.005s; signed delta = finer minus coarser. Absolute values also exported.
Every case, both links, all four phases must satisfy all criteria separately.

| Metric | Absolute tolerance | Max finest-pair delta, base24 | Max finest-pair delta, extra8 |
|---|---:|---:|---:|
| Time-weighted penalty P95 | 0.2 dB | 0.01620140924 dB | 0.01325129206 dB |
| Time at attenuation cap | 0.005 fraction | 0.00125 | 0.00125 |
| Time above 3dB | 0.005 fraction | 0.00125 | 0.00125 |
| Time-weighted 3D separation P95 | 0.2 deg | 0.01878786201 deg | 0.01243896522 deg |

**PASS: 192/192 base24 case/link/phase rows + 64/64 extra rows. Zero
finest-pair exceptions.** `convergence-exceptions.csv` is intentionally header-only.
The 0.02 -> 0.01s pair also passes all 256 rows: max deltas 0.06005337392dB,
0.0025 cap fraction, 0.0025 above3dB fraction, 0.08912124814deg.
Separate angle/fraction rationale is predeclared in the profile. These are
research comparison tolerances, not hardware pointing requirements.

Worst base24 P95: case14, video/overhead (15m/s, 0m miss, 100m, 89.9deg).
Worst extra P95: case31, video/exit (10m/s, +0.01m, 100m, 85deg, crossing10.053s).
Full per-case signed and absolute deltas are in `successive-deltas.csv`.

## Identity, assumptions and file interpretation

- Base cases1–24 use exactly the historical scenario factors: speed10/15m/s,
  miss0/5/20m, height100/150m, threshold85/89.9deg, crossing10s, duration20s.
- Extra cases25–32 hold speed10m/s, height100m, threshold85deg and compare
  crossing10/10.053s, miss-0.01/0/+0.01/5m. 10.053 is off all three output
  grids and the command grid. The historical 10.05s sensitivity remains in
  the separately rerun 96-case study; it is not silently renamed.
- Independent command period0.2s, latency0.1s, initial pan90/tilt0deg, rate
  limits60/30deg/s and all RF parameters are fixed within refinement.
  Full base/phase snapshots are embedded in `refined-manifest.json`.
- `refined-metrics.csv`: 768 rows = 32 cases x 3 dt x 2 links x 4 phases.
  `refined-base24-finest.csv`: 192 long-form rows, one refined 24-case summary
  at 0.005s. This derived CSV filters base24 and dt0.005 without rounding.
- Metrics retain existing LEFT_HOLD_WITH_CLIPPED_INTERVALS and weighted
  empirical inverse CDF semantics. 3D separation is uncapped, independent
  of the capped antenna penalty. It is a percentile, not a continuous maximum.
- `24-scenarios.csv`, `96-sensitivity.csv`, `sensitivity-assessment.csv` are
  fresh reruns of the old experiments, not replacements for historical files.
  The old 0.1/0.05/0.02 study still says NOT CONVERGED (1.3821dB overhead span).
  That is compatible with successive fine-grid convergence here.
- Command period and latency changes in the 96-case study are model-input
  sensitivity, not output quadrature error or statistical uncertainty. S1
  does not reduce uncertainty in trajectory, RF pattern, mechanics or GNSS.

## Reproduce and provenance

At the tested SHA, in a clean standalone clone with outputs OUTSIDE checkout:

```powershell
./scripts/invoke_cp_l1_002_refined_validation.ps1 -MatlabExe E:\matlab\bin\matlab.exe -OutputDirectory ../new-s1-evidence -ExpectedSha e8cb89a5ffe4729b25f98ddf705b1806546ce358
```

The known Week3 raw-log normalization conflict was handled with a LOCAL,
uncommitted .git/info/attributes `-text` entry for that exact path and restore
from its committed blob. No global attributes or historical tracked file changed.
The wrapper independently verifies no-filter raw blob equality before/after.
No E:\Adaptive-UAV-Communication or user outputs/tmp/Claude output was touched.

`matlab.log` and `launcher.log` are actual logs; test CSV and manifest come
from MATLAB. PNG and FIG were produced by MATLAB; PNG was visually inspected.
SHA256SUMS.csv covers every evidence file except itself, including this README
and local .gitattributes. Verify hashes against raw checkout bytes; .gitattributes
in this new directory preserves these evidence bytes without changing old data.

Development failures are disclosed in development-attempts/: restricted MATLAB
startup failed before tests; first unrestricted run at 24c1219 passed55 tests
and old sweeps but failed at new struct-array initialization (exit1). The final
tested commit initializes matching struct schemas and the entire run was repeated.
No failed run is represented as successful convergence.

## Boundaries and review

Numerical PASS applies only to these synthetic trajectories and this existing
pan-hold model. It is not a continuous-time error bound, controller ranking,
independent Claude review, Student B acceptance or hardware safety.
No production model change was needed; no nonconvergent final case was hidden.
CP-L1-002 POLICY OPEN; Week4 Student A/B human gate PENDING.
See docs/workflows/S1_STUDENT_B_REVIEW.md for the exact-SHA human review handoff.
