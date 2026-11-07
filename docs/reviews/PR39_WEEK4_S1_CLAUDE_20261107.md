## Independent Claude review — Week 4 closure package + S-1 refined convergence (PR #39)

**Reviewer:** Claude (AI), 2026-11-07. This is AI review evidence. It is **not** a human Student A/B review or signoff, and it is not merge approval.
**Reviewed HEAD:** `0d2274144d4b41a715c1c55818833a26f20339ba` — confirmed current on GitHub (PR #39 is draft, open, unmerged).
**MATLAB-tested source:** `e8cb89a5ffe4729b25f98ddf705b1806546ce358`. **Base `main`:** `b1ba680ba7316395348f891c4dad33d79eac0ba7` (current; the PR #38 merge). No SHA discrepancy with the request.
I changed no files, pushed nothing, merged nothing, and touched neither `E:\Adaptive-UAV-Communication` nor any outputs/tmp folder.

### 1. Decisions

| Item | Decision |
|---|---|
| **Week 4 synthetic analytical software scope** (L0 RF budget code and tests, scenario separation, S-1 numerical convergence) | **PASS** |
| **Formal Week 4 gate record** | **One owner action before closing:** record the named owner (Student A) gate entry (W-2). This PASS does not substitute for it. Refresh the stale status lines in the same commit (W-1, W-3). |
| **CP-L1-002 physical pointing policy** | **OPEN** |

**Why PASS:**
- The RF component accounting is correct and fails closed on missing inputs.
- The scenario identities stay separate, and unknown hardware values stay unavailable instead of being invented.
- Real MATLAB evidence exists for the exact tested SHA. The reviewed HEAD differs from it only by documentation, evidence and one non-executable provenance JSON.
- I reproduced every S-1 metric, delta and decision independently, exactly.

**Why the open L1/hardware items do not block Week 4:** the Week 4 plan scope is analytical RF link budgets with explicit unknowns (`WEEK04_PLAN.md:6-9, 31`). The shared tracker/CP-L1-002 work is documented as *parallel exploratory work beyond the Week 4 baseline* (`WEEK04_MASTER.md:82-86`); in the roadmap, tracker dynamics belong to later weeks. Mechanical limits, GNSS age/watchdog, independent A/C controllers, flip-over and field calibration are therefore **explicit carry-forward work**. None of them is claimed complete anywhere in the package.

---

### 2. Provenance (executed: git and GitHub REST)

| Check | Result |
|---|---|
| PR #39 head on GitHub | `0d22741…` ✔. 7 commits, linear: `24c1219 → e8cb89a (tested) → 450f383 → 672045b → f26f89f → 6f1513e → 0d22741` |
| `b1ba680..e8cb89a` | 5 files **added**: `config/cp_l1_002_refined.json`, `experiments/runRefinedConvergence.m`, the 2 runner scripts, `tests/integration/test_refined_convergence.m`. No existing model file changed ✔ |
| `e8cb89a..0d22741` | docs, the new evidence directory, and `config/week04_scenario_provenance.json`. That JSON is **not referenced by any `.m`/`.py`/`.ps1`/`.yml` file**, so it cannot affect the tested behaviour ✔ |
| Existing files modified `b1ba680..0d22741` | only `WEEK04_MASTER.md` and `CP_L1_002_REVIEW_FOLLOWUP.md`. **No historical evidence or raw log modified or deleted** ✔ |
| Pre-declaration | The tolerances were committed in `24c1219` (12:28:39Z) **before** any run. `24c1219 → e8cb89a` changes only struct initialisation in `runRefinedConvergence.m`, not tolerances or cases. The failed attempt at `24c1219` stopped at case construction, before any refined metric was produced (no `Refined case` lines in its log), so no result was seen before the criteria were frozen ✔ |
| RF code history | `src/rf/*`, the L0 tests and the L0 fixture are unchanged since `5b1f253` (high-precision reference). This is the same code I audited in the first review ✔ |

### 3. Executed vs only read

**MATLAB: NOT RUN by reviewer.** There is no MATLAB in this environment. Reading `matlab.log` is not execution.

| Activity | Executed by me | Only read |
|---|---|---|
| SHA / tree / diff / blob checks (git, GitHub API) | ✔ | |
| `SHA256SUMS.csv`: **19/19** entries match (format `path,sha256`); the only unlisted file is the checksum list itself | ✔ | |
| Counts: `test-results.csv` 55 rows, all 1/0/0 (suites 7/11/3/13/5/14/2); `refined-metrics` 768; `successive-deltas` 512; `convergence-exceptions` **0 rows (header only)**; `refined-base24-finest` 192; 24-scenarios 24×50; 96-sensitivity 96; assessment 4 | ✔ | |
| Python port of `syntheticOverheadLos`, `simulateCommonTrackerLinks`, `assumedDirectionalGain` and `timeWindowPenaltyStats` (MATLAB colon/`mod`/`sind` semantics). This is **not MATLAB**. | ✔ | |
| 55/55 PASS, R2024b Update 9 24.2.0.3212159, run 12:30:41Z on `e8cb89a`, `S1 FINEST-PAIR ALL-METRIC PASS=1; exceptions=0`, empty `POST-RUN GIT STATUS` block, `COMPLETE: 55 tests` | | ✔ `matlab.log`, `launcher.log` |
| `execution.json`: matlabExitCode 0, postGitExitCode 0, empty pre/post status, raw week03 blob `04e3fe0d…` before = after = HEAD (blob ID re-confirmed by me in an earlier review) | | ✔ |
| Development failures: restricted start at `24c1219` (exit 1, 12:28:47Z); struct-initialisation failure at `24c1219` (exit 1, 12:29:56Z; its log contains no refined output) | | ✔ |
| `convergence.png`: 2 panels, 512 successive deltas against the 0.2 dB / 0.2° lines. Max visible ≈ 0.060 dB / 0.089°, consistent with the CSV. `.fig` not opened. | | ✔ (viewed) |

### 4. S-1 independent verification (executed, Python port)

- **Invariants:** for each case, the command stream `tc=(0:0.2:20)'`, latency 0.1 s, initial pose 90°/0°, rate limits, trajectory, phase windows and RF specs are built **once, outside** the `dt` loop (`runRefinedConvergence.m:24-27`). Only `t` changes (`:29`). In the CSV, `commandDt_s=0.2` and `latency_s=0.1` in all 768 rows, and each case/phase has one `[start,end)` window across all dt values and links ✔. `refined-manifest.json` snapshots match the configs ✔.
- **Case identity:** cases 1–24 are the historical factor grid; cases 25–32 are crossing {10, 10.053} s × miss {−0.01, 0, +0.01, 5} m at 10 m/s, 100 m, 85°. 10.053 s lies on none of the 0.02/0.01/0.005 output grids or the 0.2 s command grid ✔.
- **768 metric rows** reproduced: all 4 metrics within 1e-9 relative, case identity matched ✔.
- **512 successive pairs** (finer minus coarser): signed and absolute deltas reproduced within 1e-9; `pass` and `finestPair` flags identical ✔.
- **256 finest-pair decisions (0.01 → 0.005 s):** 256/256 pass. Maxima: base24 P95 **0.01620140924 dB**, cap fraction **0.00125**, > 3 dB fraction **0.00125**, separation P95 **0.01878786201°**; extra8 0.01325129206 dB / 0.00125 / 0.00125 / 0.01243896522°. Worst row: case 14, video, overhead ✔ — this matches what the request reported.
- **0.02 → 0.01 s pair:** 256/256 pass, max 0.06005337392 dB / 0.0025 / 0.0025 / 0.08912124814° ✔.
- **`refined-base24-finest.csv`** is exactly the base24, dt = 0.005 filter of `refined-metrics.csv` ✔.
- **Coarse result not hidden:** the rerun `sensitivity-assessment.csv` still reports the 0.1/0.05/0.02 output-step span 1.3821 dB, and `matlab.log:176` says `converged=0 (NOT CONVERGED)`. The README (`:53-59`) correctly separates output-quadrature convergence from command-period/latency *model* sensitivity and from model uncertainty ✔.
- **Pre-declared tolerances and their rationale** (`config/cp_l1_002_refined.json:7-11`): 0.2 dB, 0.005 fraction (= 20 ms in a 4 s phase), and 0.2° (= 1 % of the narrowest assumed 20° beam). These are reasonable *research* tolerances and are correctly marked as not hardware requirements.
- **Regression `testIndependentOutputGrid`:** with off-grid crossing 10.053 s and latency 0.103 s, pan/tilt/attenuation at dt 0.02 equal the dt 0.005 values subsampled every 4th sample (tolerance 1e-8). This is the right invariant for event-time integration ✔.

### 5. Week 4 RF scope checks

- **Signs** (`src/rf/freeSpaceLinkBudget.m:33-35, 43`): `EIRP = Ptx − Ltx + Gtx`; `Prx = EIRP − Lpath + Grx − Lrx − Lother`; `margin = Prx − threshold` ✔. Losses must be ≥ 0 (`:28-30`). `txPower` is documented as conducted dBm at the caller's reference plane (`:4-12`); reference planes and applicability belong in the scenario manifest, as stated.
- **Missing parameters:** any absent component raises `rf:MissingParameter`, and NaN/Inf/complex inputs fail `validateattributes`. No silent zero ✔. An absent `receiverThreshold_dBm` gives `marginAvailable=false` and `margin_dB=NaN` (`:37-44`); a NaN threshold is rejected rather than treated as known. Tested by `test_unknownThreshold` and `test_signsAndRequiredLosses` ✔.
- **Independent references:** the rounded P.525-5 constant 32.4 (0.06 dB tolerance; official text previously checked by me), 6.02 dB distance/frequency doubling, ±1 dB gain/loss perturbations, and the strict SI-c high-precision value. The Python oracle uses the same formula, so it is a cross-language check rather than an independent model. The P.525-rounded and scaling cases supply the required non-duplicated oracle ✔.
- **Scope separation** (`config/week04_scenario_provenance.json:4-6`):
  - historical-868: exact channel UNKNOWN; TX *settings* P-007/P-008 are USER_RECORDED, not measured output; budget UNAVAILABLE.
  - proposed-900: channel UNKNOWN; the 6 dBi P-015 / 902–928 MHz P-018 antenna is "do not apply unchanged at nominal 900 or historical 868"; budget UNAVAILABLE.
  - video: 5735 MHz / 10 MHz are USER_RECORDED (P-011/P-012). **P-013 (15 dBm) is marked as a ground-transmitter setting, "not UAV Bullet uplink output"**, and the UAV TX power/gain, feed loss and threshold are null; budget UNAVAILABLE.
  - No `868e6`/`902e6`/`915e6` appears in any executable file.
  - The executable fixtures (`week04_l0_synthetic_cases.json`: 900 MHz and 5.735 GHz, 20 dBm, 0 dBi, threshold omitted) are explicitly ASSUMED and distinct. No hardware value was used to fill an unknown ✔.
  - The unavailable hardware budgets are a **documented limitation, not a defect**.

### 6. Findings

| ID | Sev. | File:line | Finding | Suggested fix |
|---|---|---|---|---|
| **W-2** | **MEDIUM** (gate record) | `docs/weekly/WEEK04_REVIEW.md:16, 22, 47-53`; plan criteria `WEEK04_PLAN.md:23, 29` | Criteria 1 and 7 call for human review and a *named gate decision*. The owner reassignment legitimately removes the Student B Week 4 signoff, but the record still has no named owner (Student A) entry: no name, date, reviewed SHA, and a short own explanation of the EIRP/Prx/margin bookkeeping. An AI review cannot be that human entry (CLAUDE.md: Student A is final owner and must understand and validate). | Add a dated gate entry by the owner: reviewed SHA `0d22741`, this review link, a decision, and 3–5 lines of explanation in their own words. Then close Week 4. |
| W-1 | LOW | `WEEK04_RESEARCH.md:3-4, 43`; `WEEK04_PLAN.md:3`; `WEEK04_IMPLEMENTATION.md:3-4, 31-32` | Current-state headers contradict the closure evidence: they say "ACTIVE / RESEARCH", "No … MATLAB formula implementation is claimed", "MATLAB execution … PENDING" and "Keep test outcomes PENDING". (`WEEK04_MASTER.md` handles this correctly with "older checkpoints below are historical".) | Add one dated line at the top of each file: "Superseded for current status by WEEK04_REVIEW.md (2026-11-07)". |
| W-3 | LOW | `docs/workflows/S1_STUDENT_B_REVIEW.md:29-30` | "Week4 Student A and B gates require actual people" conflicts with the owner reassignment in `WEEK04_REVIEW.md:3-7`. | Rephrase: the Student B *S-1 review* is a Week 5 task; the Week 4 gate is owner-named per WEEK04_REVIEW. |
| S1-a | LOW | `evidence/s1-refined-r2024b-20261107/README.md:25-28` | The finest-pair delta is a convergence indicator, not an error bound. Refinement is **non-monotone in 86 of 1024 metric-pair comparisons**. Examples: cases 2/16 overhead separation P95 0 → 0.01879°; case 14 video overhead P95 0.01614 → 0.01620 dB; case 29 video exit P95 0.00814 → 0.01325 dB. All are far inside tolerance. | State the empirical numerical scale as the maximum over both pairs (≤ 0.061 dB, ≤ 0.0025, ≤ 0.090°). Optionally run 0.0025 s for cases 2, 14, 16, 29. |
| S1-b | LOW | `config/cp_l1_002_refined.json:8, 10` | The fraction deltas (0.00125) are exactly one 0.005 s sample in a 4 s window, i.e. the grid quantum. The 0.005 tolerance equals 4 quanta at the finest step. This is fine, and documenting it would help readers. | One sentence in the README. |
| S1-c | INFO | `experiments/runRefinedConvergence.m:72-76` | The figure mixes both pairs over 512 rows and omits the two fraction metrics. | Colour by pair; add fraction panels. Cosmetic. |
| S1-d | INFO | evidence `README.md:47-49` | `refined-base24-finest.csv` is not written by the MATLAB runner; it is a post-hoc derived file. I verified it is an exact filter. | Name the tool/command that produced it. |
| W-4 | INFO | `config/cp_l1_002_synthetic_overhead.json:45, 53`; `week04_tracker_synthetic_case.json:32, 40` | F-10 carry-forward: the synthetic telemetry uses 900 MHz with an assumed 6 dBi, numerically equal to P-015 but outside P-018's 902–928 MHz rated band. It is correctly labelled ASSUMED, and the provenance manifest forbids carrying P-015 over unchanged. | Keep as carry-forward until the operating channel and antenna are selected. |

There are no HIGH findings, and no defect in the RF equations, the unknown-value handling, the S-1 algorithm or the evidence integrity.

### 7. Week 4 exit criteria

| # | Criterion (`WEEK04_PLAN.md:23-29`) | Status | Evidence / gap |
|---|---|---|---|
| 1 | Source-traceable equations, units, domains, assumptions; human-reviewed | **MET technically / human entry pending (W-2)** | P.525-5 Annex §2.3 eq. (5)–(6) verified; bookkeeping and units in `WEEK04_RESEARCH.md:8-17`; code headers carry units. |
| 2 | Separate 868/900 MHz and 5 GHz manifests; no guessed values; no shared capacity pool | **MET** | `week04_scenario_provenance.json`; budgets UNAVAILABLE where inputs are unknown; separate ASSUMED fixtures; 2.4 GHz RC excluded. |
| 3 | Small deterministic MATLAB interfaces with explicit unknowns | **MET** | `freeSpacePathLoss`, `freeSpaceLinkBudget`, `geodeticRfBaseline`; 10 L0 tests inside the 55/55 run. |
| 4 | Independent hand/reference cases (units, scaling, signs, invalid inputs) | **MET** | P.525 rounded reference, 6.02 dB scaling, ±1 dB signs, domain and missing-input tests, WGS84 vertical case. |
| 5 | Actual MATLAB results, version, commands; no duplicated formula as sole oracle | **MET** | `e8cb89a`, R2024b U9, 55/55, exit 0, clean pre/post, wrapper command in README. The non-duplicated oracle is satisfied (see §5). |
| 6 | Uncertainty and limitations without implying calibration, lawful EIRP or validation | **MET (as documented unknowns)** | No quantified hardware uncertainty exists; it is explicitly unavailable, not fabricated. The S-1 numerical error is separated from model sensitivity. |
| 7 | Authors explain code, cross-review, named gate decision | **PARTIAL → owner action** | The Student B Week 4 signoff was legitimately removed by the owner and not fabricated. The owner's named gate entry is still to be written (W-2). |

### 8. Closure-blocking vs carry-forward

**Blocking the formal Week 4 gate entry** (documentation only; no code change needed):
1. W-2: the owner's named gate entry with SHA, decision, date and a short own explanation.
2. *(Recommended in the same commit)* W-1 and W-3 status refreshes.

**Not blocking: explicit carry-forward**
- CP-L1-002 policy: real mechanical envelope (`MECHANICAL_PROVENANCE_TEMPLATE.md` rows are all UNKNOWN), unwrapped acceleration-limited actuator with stops and cable budget, N-2 both-direction/minimum-twist analysis, independent A and C controllers (`INDEPENDENT_CONTROLLERS_PLAN.md` is design-only), flip-over feasibility, GNSS-age/watchdog, bench and field verification.
- Hardware RF budgets: operating channels, antenna variants and rated bands (F-10), feed/cable losses, UAV TX power and gains, mode-specific receiver thresholds.
- Week 3 DataFlash parser/timestamp QA before any fitting or calibration.
- MATLAB CI (Python CI is not MATLAB evidence).
- S1-a…S1-d documentation polish.

### 9. Concrete Week 5 tasks for Student B

1. **S-1 human review:** follow `S1_STUDENT_B_REVIEW.md` against `0d22741`/`e8cb89a`. Independently recompute cases 14 (overhead) and 31 (exit) for both dt pairs, and record what was executed vs read, with real name and date.
2. **Re-run the evidence:** run `invoke_cp_l1_002_refined_validation.ps1` in their own clean clone and check whether the 55/55 result and the hashes of the deterministic CSVs reproduce.
3. **Hardware inputs, so budgets can leave UNAVAILABLE:** from primary datasheets (RFD900x x-Series V2.0 and the Ubiquiti Bullet AC / LiteBeam 5AC Gen2 files already in the project), record receiver sensitivity per air data rate / MCS and bandwidth, rated bands and TX output vs setting. Tag every value DATASHEET with page/revision. Do not fill unknown cable losses by guessing.
4. **Week 5 propagation applicability:** a short primary-source review of candidate models beyond free space, e.g. two-ray ground reflection and the relevant ITU-R air-to-ground recommendation. Verify applicability ranges (frequency, height, distance) from the official texts before any selection.
5. **Data QA before fitting:** for `00000030.BIN` and `00000143.BIN`, list decodable RSSI/noise/error fields, timestamp continuity and corruption (Week 3 carry-forward). Propose a pre-registered holdout split, without fitting yet.
6. **Learning catch-up (not a retroactive Week 4 signoff):** a one-page hand calculation of EIRP → Prx → margin for one ASSUMED case, cross-checked against `freeSpaceLinkBudget`.

**CP-L1-002 POLICY: OPEN.** Week 4 PASS concerns the synthetic analytical software only. It approves no controller, motor operation, field safety or merge.
