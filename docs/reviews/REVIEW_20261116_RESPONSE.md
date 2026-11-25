# Response to the 2026-11-16 project and repository review

2026-11-25. Prepared by Claude (AI) under the owner's instruction "Weeklerde
eksik olan ya da yanlış olan yerleri düzelt" (fix what is missing or wrong
in the weeks). The review itself (`Proje_ve_Depo_Incelemesi_2026-11-16.docx`)
is kept outside the repository. Each finding is listed with what was done,
where, and what still needs the owner.

Legend: **DONE** = addressed in the repository; **RECORDED** = documented,
decision still the owner's; **OPEN** = not yet started; **OUT OF SCOPE** = owner
chose not to do it now.

## Critical findings

| # | Finding | Status | Where |
| --- | --- | --- | --- |
| K1 (a) | Use the real B0/B1 GPS trajectories and position age instead of synthetic paths | **DONE** | Week13: `scripts/week13_extract_trajectory.py`, 4 windows, 24 000-run Monte Carlo ([result](../weekly/WEEK13_RESULT.md)); Week14 twin uses the same windows |
| K1 (b) | Estimate a path-loss exponent from relative RSSI within one flight | **OPEN** (owner decision) | Needs measured data admission; `fittingAuthorized=false`, approved measurements 0 |
| K2 | 868 → 900 MHz decision lacks justification; band legality in Turkey unverified | **RECORDED** | [PROJECT_DECISIONS.md](../../PROJECT_DECISIONS.md) K2 open question: BTK/KET legality TO_BE_VERIFIED, D-004 unchanged, RFD900x outputs labelled SIMULATED / DATASHEET-BASED |
| K3 | Scenarios do not discriminate; synthetic video pattern 12 dBi / 20° instead of the LiteBeam | **DONE** | Week13/14 use LiteBeam 23 dBi (DATASHEET), HPBW 12° (9–15° in Monte Carlo) and the 6 dBi 60°/50° Yagi; correction notices added to the [Week9 comparison](../weekly/WEEK09_COMPARISON_REPORT.md) and [Week4 review](../weekly/WEEK04_REVIEW.md) |
| K4 | The telemetry-loss → pointing → 5 GHz dependency loop is not modelled | **DONE** (imposed outage) | Week13 Monte Carlo (outage D, hold/CV/Kalman, capacity, bitrate) and the Week14 one-command twin. A *closed-loop* outage (Yagi loss prolonging the outage) remains a change-proposal candidate |
| K5 | Ownership and defensibility (AI-written code) | **PARTLY DONE** | Turkish explanation notes with hand calculations and defence Q&A for Weeks 12–14 (`Claude outputs/`, outside the repo); Weeks 1–11 notes pending. Human review remains NOT RECORDED |

## Important findings

| Finding | Status | Where |
| --- | --- | --- |
| Tracker model has no acceleration, inertia, motor, PID | **OUT OF SCOPE (Week14)** | Owner chose option A; preferences for later recorded: plain Simulink, ASSUMED parameter ranges ([decisions](../../PROJECT_DECISIONS.md)) |
| RSSI → dBm lock; QGC formula not for RFD x-series | **RECORDED** | No RSSI-to-dBm conversion is used anywhere; field calibration is a measurement-plan item |
| 5 GHz capacity estimate depends on saturated probes not available in the field | **RECORDED** | Still the Week12/13 design; airOS-metric estimator is a change-proposal candidate |
| Encoder platform unclear (Raspberry Pi vs Jetson) | **OPEN** (owner decision) | Affects runtime bitrate change, not the simulation |
| Validation not independent; MATLAB tests not in CI | **RECORDED** | Python audits are labelled same-AI, not human review; MATLAB suite is run on the owner's PC and archived per closure (e.g. 263 PASS at Week14). MATLAB in CI needs a licence for a private repository |
| Missing physical effects (bank angle, body shadowing, polarisation, two-ray ground reflection, interference) | **OPEN** | Listed as limitations in Week13/14 results |
| Week11 queue artefact (discrete vs continuous) | **DONE** | Week12 exact fluid queue; correction notice on the [Week11 report](../weekly/WEEK11_CAPACITY_QUEUE_REPORT.md) |

## Repository findings

| Finding | Status | Where |
| --- | --- | --- |
| Documentation load; hard to find the current state | **DONE** | One plain-language page per week: [WEEKLY_SUMMARY.md](../weekly/WEEKLY_SUMMARY.md); README status table |
| Telegraph-style reports | **PARTLY DONE** | Weeks 12–14 written in plain prose; older reports kept as historical records, summarised in WEEKLY_SUMMARY |
| README describes Week 1 | **DONE** | README status table, run commands (PR #115, Week14) |
| `figures/` and `results/` empty; no figure script | **PARTLY DONE / OUT OF SCOPE** | Week14 writes per-scenario figures; `make_paper_figures` not selected for Week14 |
| Week-specific names (`run_week06_validation`, CI week04/week05) | **DONE** | `scripts/run_full_validation.m` wrapper and CI display names (PR #115) |
| LICENSE, CITATION.cff; licensed PDFs in history | **DONE** (owner decision 2026-11-25) | LICENSE: all rights reserved; CITATION.cff added; third-party PDFs kept in the private repository and listed in NOTICE (not redistributed); history NOT rewritten, so commit SHAs, evidence identity and the Studio pin stay valid |
| Literature registry only 11 sources | **OPEN** | |
| `tests/unit/test_units.asv` committed | **DONE** | Not tracked any more; `*.asv` is in `.gitignore` |
| Studio pinned to Week11; outputs missing | **OPEN (next phase)** | Studio phase after the week corrections |
| Claude project knowledge filled with Studio `win-unpacked` files | **OPEN** (owner decision) | Deleting project documents needs the owner's approval |
