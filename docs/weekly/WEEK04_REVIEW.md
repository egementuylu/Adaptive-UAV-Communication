# Week4 closure review — owner-directed reassignment

> **Later correction (2026-11-25, see [review response](../reviews/REVIEW_20261116_RESPONSE.md)).**
> The synthetic tracker case of this week (`config/week04_tracker_synthetic_case.json`)
> uses an ASSUMED 12 dBi video pattern. The selected LiteBeam 5AC Gen2 is
> 23 dBi with a ~12° beam (DATASHEET SRC-013; used from Week13 on). The
> link-budget equations of this week are unaffected; only that illustrative
> case is.

2026-11-07 owner instruction: Student B is unavailable; owner + Codex take over
Week4 completion/review preparation. Student B receives fresh work in Week5.
This explicitly replaces the requirement to wait for Student B's Week4 signoff;
it does not fabricate either student's understanding or signature.

> **Correction (Student B, 2026-11-07):** "unavailable" describes the owner's
> 2026-11-07 staffing instruction only. Student B did perform Week4 work on
> 2026-11-06 (PR #24 review, executed MATLAB tests, Week3 QA carry-forward); see
> [Student B Week4 contribution record](#student-b-week4-contribution-record-added-2026-11-07).
> The owner's closure decision below is unchanged.

Status: CLOSED / PASS for Week4 synthetic analytical software, confirmed by Egemen on 2026-11-07. Review at 0d2274144d4b41a715c1c55818833a26f20339ba:
[report](../reviews/PR39_WEEK4_S1_CLAUDE_20261107.md),
[finding disposition](../reviews/PR39_REVIEW_DISPOSITION.md).
No merge, model freeze, hardware approval or academic understanding signoff.

## Exit criteria disposition

| Original criterion | Evidence / current disposition |
|---|---|
| 1 Equations, units, domains and assumptions | WEEK04_RESEARCH; src/rf interfaces. FSPL uses SI-c wavelength ratio; EIRP=Ptx-Ltx+Gtx; Prx=EIRP-Lpath+Grx-Lrx-Lother; margin=Prx-threshold. Losses are positive magnitudes; dBm and dBi are not interchangeable. Owner-directed AI review substitutes the Week4 staffing gate only. |
| 2 Separate scenario manifests | config/week04_scenario_provenance.json explicitly separates historical868, proposed900 and video5735. Unknown hardware values remain null; executable ideal900/5735 fixtures remain separately ASSUMED. No shared link capacity pool. |
| 3 Deterministic interfaces | freeSpacePathLoss/freeSpaceLinkBudget/geodeticRfBaseline and 10 L0 MATLAB tests within the55-test run. Missing components reject; absent threshold gives NaN margin and false availability. |
| 4 Independent references | Existing wavelength-ratio Python oracle, rounded P.525 reference tolerance0.06dB, scaling/sign and WGS84 regression fixtures. No new Python execution claimed in this review. Actual MATLAB run includes those RF tests. |
| 5 Real executed MATLAB | Tested e8cb89a5ffe4729b25f98ddf705b1806546ce358, R2024b Update9,55 targeted tests (7 files),exit0, clean pre/post; evidence/s1-refined-r2024b-20261107. Earlier Week4 L0/L1 demo evidence retained under weekly/evidence/week04. Source/config/experiments/scripts/tests at that SHA remain unchanged except new documentary provenance manifest. |
| 6 Uncertainty and limits | No calibrated RF budget/margin, guessed hardware losses, measured pattern, lawful EIRP assertion or uncertainty distribution. P.525 is ideal unobstructed free space. Hardware uncertainty can dominate numerical output-step error. |
| 7 Staffing / gate decision | Owner explicitly reassigns Week4 Student B work to owner+Codex; no Student B signoff required for this operational week transition. Actual student learning/cross-review is unperformed and remains required before academic/external claims. *(Student B correction: an AI-assisted Student B review of PR #24 and Student B-executed MATLAB tests exist; see the contribution record below. A Student B learning assessment and S1 review remain unperformed.)* Independent Claude PASS recorded; owner Egemen confirmed closure on 2026-11-07. |

## Completed extension, not additional Week4 blockers

S1 separate refined profile passes 24+8 cases, both links/four phases, all
predeclared finest-pair gates. Source and full numerical evidence are linked in
PR39. S1 is diagnostic convergence, not approval of the existing pan-hold policy.

## Explicit carry-forward

- Week3 parser/decoding/timestamp QA before fitting historical RF data.
- Full hardware link budgets: exact frequency, directional TX plane/power,
  antenna variant/rated band, gains, cable losses and mode-specific threshold.
- CP-L1-002 policy, real mechanics, GNSS-age/watchdog and A/C controllers remain
  OPEN L1 work. Design/provenance templates exist; no motor integration.
- No field calibration, propagation fit, 3D measured pattern or video-QoS claim.

## Week5 handoff (not started)

Student B: independently review propagation-model applicability/primary sources,
audit available data QA and propose reference/holdout tests; deliver a report
with exact SHA, provenance and unknowns. Student A/owner: model selection and
integration plan. No fitting until data QA permits it. Preserve original14-week
labels; this package does not silently count exploratory L1 as later-week completion.

## Claude request

The request below is historical; the attached independent report returned PASS
for the technical scope. W-1/W-3 and numerical documentation notes are addressed.
W-2 is resolved by the actual owner confirmation recorded below.

Audit PR39 plus this closure matrix independently; check provenance applicability,
actual evidence/SHA, equations/signs/unknowns, separate scenario identities and
S1 convergence decisions. Return PASS / CHANGES REQUIRED / BLOCKED for Week4
synthetic analytical scope, with exact reviewed head, file/line findings and
executed-vs-read statement. CP-L1-002 POLICY OPEN is a separate decision.

## Confirmed owner gate entry — 2026-11-07

Owner: Egemen (project owner / Student A). Date: 2026-11-07.
Reviewed technical package: 0d2274144d4b41a715c1c55818833a26f20339ba;
MATLAB-tested source e8cb89a5ffe4729b25f98ddf705b1806546ce358.
Confirmed decision: CLOSED Week4 / PASS for synthetic analytical software only;
carry forward the explicitly listed physical, data QA and hardware-input gaps.
Student B Week4 work reassigned by owner; actual S1 human review deferred to Week5.

AI-prepared explanation explicitly accepted by the owner: EIRP is transmitter
conducted power minus transmit feed loss plus transmit antenna gain. Received
power subtracts path and receiver/other losses and adds receiver antenna gain.
Margin is received power minus the mode-specific receiver threshold; an unknown
threshold means unavailable margin. The synthetic cases and numerical PASS do
not establish measured equipment performance or physical pointing safety.

Owner confirmation in the project chat (verbatim):
> Açıklamayı kabul ediyorum; Egemen olarak Week4’ü bu kapsamda kapatıyorum

The explanation was AI-prepared and explicitly accepted by Egemen; it is not
represented as independently authored wording or a separate learning assessment.
This resolves W-2 and closes the operational Week4 gate. Student B did not sign
Week4; the deferred S1 human review remains a Week5 task. No PR merge or hardware
operation is authorized. CP-L1-002 POLICY OPEN; hardware/data QA carry-forward
items above remain unresolved. Closing the week does not close Issue33 or PR39.

## Student B Week4 contribution record (added 2026-11-07)

Added by Student B to complete the record; it does not alter the owner's
closure decision, add a Student B signature to the Week4 gate, or claim a
learning assessment. All items are verifiable on GitHub.

| Date (UTC) | Contribution | Evidence |
|---|---|---|
| 2026-11-06 16:43 | Independent review of PR #24 (AI-assisted with Claude; posted by Student B): formulas, units and signs confirmed; 40-digit independent reference values; three test-strength change requests (0.06 dB absolute tolerance, `throwsAny`, silently ignored struct fields) | [PR #24 review comment](https://github.com/egementuylu/Adaptive-UAV-Communication/pull/24#issuecomment-6690153437) |
| 2026-11-06 | PR #24 MATLAB tests **executed by Student B** on Student B's machine, R2024b Update 10, commit e932b25: `test_rf_baseline` 6/6, `test_geo_rf_slice` 3/3, `test_geometry` 22/22, demo output recorded | `docs/weekly/evidence/week04/2026-11-06_student_b_matlab_results.txt` (PR #27; re-submitted to `main` in PR #45) |
| 2026-11-06 | Week3 carry-forward DataFlash QA (hash-verified, read-only) and 5 GHz video link assessment | PR #27 (merged into `feature/week04-ai-first-l0-slice` after PR #24 had already merged, so it did not reach `main`); re-submitted in PR #45 |

Disposition of the PR #24 change requests on `main` (checked 2026-11-07):
an exact 900 MHz FSPL check at 1e-9 dB was added; `throwsAny`, the 0.06 dB
absolute tolerance in `test_handBudget` and unknown-field rejection in
`freeSpaceLinkBudget` remain open.

Still pending for Student B (unchanged by this record): S1 human review,
CP-L1-002 review and the Week5 review.

## CO-1 correction — independent Claude AI review 2026-11-07

The 55/55 run above is a targeted seven-file subset, NOT the full suite. It
excludes 22 geometry and 8 unit-conversion tests. The Week4 full-discovery suite
contains 85 tests. Studio archived run383604fa-b462-46ee-9e69-c267946d507d reports
85/85 at science6d199291f992d90dfc95d1d10b6de7a485855da4:
https://github.com/egementuylu/Adaptive-UAV-Studio/blob/main/studio/validation/runs/383604fa-b462-46ee-9e69-c267946d507d/test-results.csv
That archive was read by the reviewer, not rerun (MATLAB NOT RUN by reviewer).
New Week5 full-discovery evidence is separately labeled with its own source and
release; no old log, count or tested SHA is rewritten. Week4 closure retains its
owner-directed synthetic scope; independent student understanding is not inferred.
