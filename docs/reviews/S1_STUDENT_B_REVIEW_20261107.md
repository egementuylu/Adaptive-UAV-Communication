# S1 refined convergence — Student B independent review (diagnostics scope)

Reviewed tested source: **e8cb89a5ffe4729b25f98ddf705b1806546ce358** (PR #39), base b1ba680.
Evidence: `evidence/s1-refined-r2024b-20261107/`. Review date: 2026-11-07.
Reviewer: **Fehmi Berke Kocabas (Student B)**. Method: AI-assisted (Claude) independent
recomputation from committed source and CSV evidence (§1–§5), plus an independent MATLAB rerun
executed by Student B on Student B's own machine (§6).

**Decision (Student B, diagnostics only): PASS.** CP-L1-002 POLICY remains OPEN.

## 1. Diff scope (executed: GitHub compare API)
b1ba680 → e8cb89a adds exactly 5 files, modifies none: `config/cp_l1_002_refined.json`,
`experiments/runRefinedConvergence.m`, `scripts/run_cp_l1_002_refined_validation.m`,
`scripts/invoke_cp_l1_002_refined_validation.ps1`, `tests/integration/test_refined_convergence.m`
(one file, two test functions → 53 + 2 = 55). e8cb89a → `main` f503469 (checked 2026-11-07): no file under
`src/ tests/ experiments/ config/ scripts/` was modified, only new files added → the tested
behaviour is what `main` contains.

## 2. Evidence integrity (executed: Python)
- `SHA256SUMS.csv`: 19/19 files present, 19/19 hashes match.
- `execution.json`: sourceSHA e8cb89a…, matlabExitCode 0, postGitExitCode 0, preStatus and
  postStatus empty, raw blob 04e3fe0… identical before/expected/after.
- `test-results.csv`: 55 rows, 55 passed, 0 failed, 0 incomplete. `matlab.log`: R2024b Update 9
  (24.2.0.3212159), `S1 FINEST-PAIR ALL-METRIC PASS=1; exceptions=0`, `COMPLETE: 55 tests`.

## 3. Case tracing and invariance (executed: Python; source read)
- Case factors re-derived independently from the loop order in `runRefinedConvergence.m:7-21`:
  all 768 rows of `refined-metrics.csv` match (0 mismatches), 32 cases × 2 links × 4 phases × 3 dt.
- **case14** = 15 m/s, miss 0 m, 100 m, keyhole 89.9°, crossing 10 s (exact zenith).
  **case31** = 10 m/s, miss +0.01 m, 100 m, keyhole 85°, crossing 10.053 s (signed, off-grid).
- Phase windows: identical across dt for every case/link/phase and equal to the spec
  (acquisition 0–4, approach 4–c−2, overhead c±2, exit c+2–20): 0 deviations.
- Command period 0.2 s and latency 0.1 s constant in all rows; command stream built from `tc`
  independent of dt (`runRefinedConvergence.m:24-27`); RF/pattern/initial pose from fixed config.
- Model consistency check: with equal az/el beamwidths, zero offsets and no cap, the assumed
  pattern (`assumedDirectionalGain.m:68-70`) implies video attenuation = (60/20)² = 9 × telemetry.
  case14 overhead dt 0.005: 1.33017620960 × 9 = 11.97158588643 dB (CSV 11.971585886433);
  case31 exit dt 0.005: 1.24862273659 × 9 = 11.23760462931 dB (CSV 11.2376046293102). Consistent.

## 4. Convergence decisions (executed: Python, from `refined-metrics.csv`)
- Recomputed signed finer-minus-coarser deltas for all 512 pair rows: **0 mismatches** with
  `successive-deltas.csv`; **0 pass-decision mismatches**; 256/256 finest-pair rows pass all four
  metrics; `convergence-exceptions.csv` empty — consistent.
- Max |Δ| 0.01→0.005 s: P95 0.01620141 dB, cap fraction 0.00125, >3 dB fraction 0.00125,
  separation P95 0.01878786° — equal to the PR #39 claims. Worst ratio to tolerance: 0.25.
- Max |Δ| 0.02→0.01 s: 0.06005337 dB / 0.00250 / 0.00250 / 0.08912125° — also passes.
- Trend: P95/separation |Δ| shrinks from the coarser to the finest pair in 296 of 316
  non-zero comparisons; 20 do not shrink. This is an empirical successive-difference indicator,
  not a continuous error bound (as the evidence README already states).
- Fraction deltas of 0.00125 equal one 0.005 s sample in a 4 s window: the fraction metrics are
  sample-quantized at this resolution.

## 5. Findings
| ID | Severity | Location | Finding | Suggestion |
|---|---|---|---|---|
| B-1 | LOW | `config/cp_l1_002_refined.json:7-11` | Fraction and angle tolerances have a written rationale; the 0.2 dB P95 tolerance has none (only "ASSUMED target" in CP_L1_002_REVIEW_FOLLOWUP.md:41,59). | Add a `p95Rationale` (e.g. relation to the 3 dB penalty threshold or link-margin resolution). |
| B-2 | LOW | `runRefinedConvergence.m:72-76`, `convergence.png` | Plot mixes both pairs (512 rows) and omits the two fraction metrics; the decisive finest pair cannot be distinguished. | Plot finest pair separately and all four metrics, or label the pairs. |
| B-3 | LOW | `test_refined_convergence.m:16-18` | Off-grid invariance regression checks pan, tilt and video attenuation but not telemetry attenuation; only speed 10 m/s, 100 m. | Add telemetry attenuation (cheap) to the same assertion set. |
| B-4 | INFO | `docs/workflows/S1_STUDENT_B_REVIEW.md:9` | "two tests" = one new file with two test functions. | Wording only. |

None of B-1…B-4 changes the diagnostics verdict.

## 6. Independent MATLAB rerun (executed by Student B)
Fresh clone at e8cb89a, committed runner `scripts/invoke_cp_l1_002_refined_validation.ps1`,
MATLAB R2024b **Update 10** (original evidence: Update 9, owner's machine), 2026-11-07 18:36–18:42 UTC.
- Exit code 0, clean checkout before/after, raw evidence blob unchanged, 55/55 tests PASS,
  `S1 FINEST-PAIR ALL-METRIC PASS=1; exceptions=0`.
- `refined-metrics.csv`, `successive-deltas.csv`, `convergence-exceptions.csv`,
  `24-scenarios.csv`, `96-sensitivity.csv`, `sensitivity-assessment.csv`,
  `refined-manifest.json` and `test-results.csv` are **byte-identical** to the committed
  original evidence (SHA-256 match). Only `execution.json`, `matlab.log` (timestamps/version)
  and the rendered PNG differ.
- Evidence: [`evidence/s1-studentB-rerun-20261107/`](../../evidence/s1-studentB-rerun-20261107/README.md).

## 7. Student B decision
- Rerun executed: **YES** — 55/55 PASS; all numerical outputs byte-identical to the original evidence.
- Decision (diagnostics only): **PASS**. Findings B-1…B-4 are LOW/INFO and do not change it.
  This does not accept the CP-L1-002 pan-hold policy, the assumed antenna pattern or any physical
  mechanics, and it is not a Week 5 gate decision.
- Name / date: Fehmi Berke Kocabas (Student B), 2026-11-07. Decision stated by Student B in the
  project chat; this file was prepared with Claude and committed on Student B's instruction.

## Executed vs read
Executed (Python/git/GitHub API): diff scope, hash verification, execution/test parsing, case
re-derivation, phase-window/invariance checks, all 512 deltas and 256 decisions, model ratio check.
Executed by Student B: the full MATLAB runner (§6). Read only: MATLAB source logic, README,
development-attempt JSON, `convergence.png` (viewed). Not opened: `convergence.fig`.
