# Week 04 — Engineering log

Status: CLOSED / PASS for synthetic analytical software; independent Claude PASS and explicit owner Egemen closure recorded on 2026-11-07. CP-L1-002 POLICY OPEN. See WEEK04_REVIEW.md for the 2026-11-07 owner-directed staffing reassignment; older checkpoints below are historical.
Opened 2026-11-03. The entries below record successive checkpoints.

## Transition decision
Egemen explicitly confirmed Week 3 PASS and instructed continuation in the chat. [Week 3 review](WEEK03_REVIEW.md) records user-directed closure with carried technical gaps; this is not a claim those gaps were experimentally resolved. Week 2 remains CLOSED / PASS.

## Completed first increment
- Checked official ITU-R P.525-5 Annex 2.3, equations (5)-(6), and registered SRC-025.
- Audited existing SOURCE_REGISTRY and PARAMETER_REGISTRY for telemetry/video inputs.
- Drafted component-budget equations, input/reference-plane and uncertainty contract, validation cases and missing-value behaviour in WEEK04_RESEARCH.
- Identified rated-band limitation of the candidate Yagi and direction-specific video TX-power issue. Numerical full-system budgets remain unavailable until justified inputs are assembled.
- No numerical model fitted, raw RSSI decoded, MATLAB RF function implemented or MATLAB test run.

## Work sequence
1. Student A: explain free-space/component equations, reference planes, scenario definitions.
2. Student B: independently check inputs, source applicability and reference cases.
3. Record human research review, then implement the small approved MATLAB functions and run independent tests.

Source verification: assistant source audit; not a student understanding signoff.
Human model reviewer/date/evidence/decision: pending.
Author explanations/cross-review: pending.
Week 4 exit gate: OPEN.

## Validation of this increment
Documentation relative links and source-ID uniqueness checked before commit. Prior read-only Week 3 inventory evidence retained unchanged. No fabricated simulation or test result.

## 2026-11-06 — Owner-authorized AI-first acceleration (new state)
Status: ACTIVE / AI-FIRST L0 PROTOTYPE; WEEK 4 GATE OPEN.
Owner confirmed two students and tooling: Student A GPT Plus + Claude Pro;
Student B Claude Pro. See [workflow](../workflows/TWO_STUDENT_AI_WORKFLOW.md).
Historical record above remains preserved; former no-implementation statement
describes its 2026-11-03 checkpoint and is superseded for synthetic L0 prototype.

A separate feature branch adds pure MATLAB FSPL, mandatory component budget,
WGS84->RF wrapper, synthetic example and unit/integration test source.
Model assumptions are NOT equipment measurements or a calibrated fit.
Week 3 DataFlash QA carry-forward remains unresolved for calibration.

MATLAB version, execution, actual pass/fail, student human cross-review and
Week 4 gate decision: PENDING. The existence of test source is not test PASS.
No merge or field validation is claimed.

## 2026-11-06 — Independent numerical oracle and repeatable CI source

- Added [synthetic scenario manifest](../../config/week04_l0_synthetic_cases.json)
  and [standalone Python check](../../scripts/week04_l0_reference_checker.py).
  Cases are ASSUMED ideal isotropic 1 km links, 900 MHz and 5.735 GHz,
  both with 20 dBm conducted *synthetic* power; these are not manufacturer
  or measured transmitter specifications. Receiver threshold is omitted.
- **Actual execution in the assistant's Python 3 environment:** script
  succeeded. Reference FSPL was 91.532633411 dB at 900 MHz and
  107.618451667 dB at 5.735 GHz, independent wavelength-ratio form.
  Analytic 1 GHz/1 km reference agrees with P.525's rounded 92.4 dB
  within the documented 0.06 dB tolerance. Doubling range/frequency,
  +/- 1 dB gain/feed-loss signs, and carrier separation checks passed.
  `python -m py_compile scripts/week04_l0_reference_checker.py` passed.
- GitHub Actions workflow
  [week04_l0_reference.yml](../../.github/workflows/week04_l0_reference.yml)
  was added to rerun those Python checks on a GitHub runner.
  **GitHub Actions outcome: pending/not claimed**, distinct from the
  local Python result.
- **MATLAB unit/integration tests: still NOT RUN.** Python's independent
  oracle neither executes nor certifies the MATLAB implementation.
- No flight log was accessed or modified; no field RF measurement,
  packet-loss estimate, calibrated link margin or Week 4 gate PASS claimed.
- Requested human acceptance: Student B repeats test cases in MATLAB,
  reviews sign/reference-plane/provenance and logs release and results;
  Student A reviews the interface, two-link assumptions and integration.

## 2026-11-06 — Parallel L1 shared tracker exploratory branch (PR #25)

Owner-authorized AI-first implementation created a separate proposed
prototype extending the Week 4 L0 budget (PR #24), while the Week 3/4
transition stays in draft PR #23. The L1 branch includes independent
pan/tilt slew constraints, discrete delayed LOS commands, link-specific
assumed antenna gain/boresight models and **two independent** free-space
RF predictions on one mechanical platform. It includes function-based
MATLAB unit/integration test source and a synthetic moving-WGS84 demo.

This is explicitly **parallel experimental work beyond the Week 4
baseline**, not a retroactive Week 4 gate PASS or a claim to have completed
Week 7/8 tracker modelling. The antenna patterns, rate bounds, transmit
power and frequency choices in the demonstration are ASSUMED test values,
not new datasheet verification or real UAV hardware results.

Actual MATLAB execution: NOT RUN in this assistant session; no MATLAB
runtime available. Static interface reasoning is not executable evidence.
Independent Claude/Student B review: REQUESTED; human acceptance PENDING.
Review checklist and commands:
[CLAUDE_REVIEW_HANDOFF](../workflows/CLAUDE_REVIEW_HANDOFF.md).
API/limitations:
[SHARED_TRACKER_L1_CONTRACT](../architecture/SHARED_TRACKER_L1_CONTRACT.md).
PR dependency: #23 -> #24 -> #25; do not merge without reviews and
real test evidence.

## 2026-11-06 — Claude independent audit and proposed critical corrections

Owner provided an independent Claude (AI) technical audit of PRs #23–#25.
Audit decision: #25 must NOT be merged unchanged; three high-severity
issues F-01/F-02/F-03 and further medium/low limitations recorded.
This is AI review evidence, NOT human Student A/B signoff.

A correction branch was created. Changes proposed:
- F-01: replace global az/el subtraction with 3D antenna-local LOS
  and rigid boresight offsets; synthetic Python reference verified
  60deg elevation/20deg az difference with 20deg HPBW gives
  ~2.9778dB rather than the previous 12dB; at 85deg ~0.0902dB.
- F-02: event-time source command arrivals at sourceTime+latency,
  optionally separate command stream, with integration splitting at
  arrivals; additional zero-latency infinite-rate equivalence tests.
- F-03: valid exact-zenith RF with undefined azimuth, plus required
  keyholeElevation_deg pan-hold policy.
- F-04/F-05: demo parameters externalized in an explicit ASSUMED JSON
  scenario and acquisition vs post-warmup summaries separated.
- F-06: mount offsets now rigidly rotate locally; central mount
  pointing policy remains an OPEN design decision.
- F-07: regression cases expanded and high-precision FSPL case added.
- F-08: Python-only CI paths updated. MATLAB CI NOT configured.

Contract and change-control evidence:
[CHANGE_PROPOSAL_L1_001](../architecture/CHANGE_PROPOSAL_L1_001.md).
Independent re-review handoff:
[CLAUDE_REVIEW_HANDOFF](../workflows/CLAUDE_REVIEW_HANDOFF.md).

Actual MATLAB execution: NOT RUN by assistant.
Automated test success in this correction branch: NOT claimed.
Week 4 gate: still OPEN. Human model approval: PENDING.
No merge or field safety approval.
## 2026-11-06 — Second Claude audit: CHANGES REQUIRED; child correction branch

The owner supplied a second independent Claude report for PR #26.
The analytical F-01 3D antenna frame and F-02 event-time core were
verified by Claude's independent numerical port, but **MATLAB remained
NOT RUN**, and the reported review decision was **CHANGES REQUIRED**.
This was NOT a human technical acceptance.

A separate CHILD branch fix/pr26-claude-r01-r05 addresses:
- R-01: correct impossible zenith-test fixture (90deg reachable mount)
  and add 60deg mechanical-limit reference (12dB expected).
- R-03: threshold 90deg explicitly disallowed.
- R-04: distinct 0.2s ASSUMED command source sampled independently
  of the demo's output time grid.
- R-05: finite-slew sub-step event regression (command times
  0/0.83/1.61s, latency 0.37s, output grids 0.5s/0.01s).
- R-06: update obsolete timing comment.
- R-10: document explicit deviation of synthetic manifest numbers
  from registry P-014/P-017, WITHOUT claiming hardware calibration.

R-02 pan-hold keyhole crossover remains **OPEN**. A proposed
[CP-L1-002](../architecture/CHANGE_PROPOSAL_L1_002.md) documents
horizontal-range/early-pan/flip-over alternatives but implements none.
The demo now omits comparative performance claims for trajectories
that enter any keyhole; plotting remains diagnostic.

Status: child branch review candidate, Week 4 gate OPEN, actual MATLAB
tests NOT RUN, independent Student A/B human review PENDING. No PR merge.

## 2026-11-06 — Post-merge Windows MATLAB verification

GitHub `main` resolved to `ff3bc34039651ac0c06acc4de765ff7f5fa3f404`,
the PR #28 merge of `fix/pr26-claude-r01-r05`. The existing
`E:\Adaptive-UAV-Communication` checkout was on `docs/week03-data-inventory`
at `7f22f82c3f3623627ce6562764fb993a4904c4bb`, equal to its locally cached
upstream. Its local `main` was `d7b5a60`. Untracked `Claude outputs/` and
`tmp/` were present and the stash list was empty. An isolated local clone
of GitHub `main` provided the test checkout.

**Local MATLAB verification: PASS.** MATLAB R2024b Update 9
(`24.2.0.3212159`, `PCWIN64`) loaded 9/9 project folders with
`startupProject`. The final batch exited with code 0.

| MATLAB suite | Passed | Failed | Incomplete |
| --- | ---: | ---: | ---: |
| `tests/unit/test_rf_baseline.m` | 7 | 0 | 0 |
| `tests/integration/test_geo_rf_slice.m` | 3 | 0 | 0 |
| `tests/unit/test_shared_tracker.m` | 11 | 0 | 0 |
| `tests/integration/test_shared_tracker_links.m` | 13 | 0 | 0 |
| Total | 34 | 0 | 0 |

- **R-01** passed `testExactZenithAndKeyholeHold` and
  `testZenithWithPhysicalTiltLimit`, including the 60° tilt-limit fixture
  with 12 dB expected attenuation.
- **R-05** passed `testFiniteRateBetweenArrivalGridPoints`, covering
  off-grid command arrival times with finite slew rates.
- **L0 demo** completed. At 1 km, FSPL was 91.533 dB at 900 MHz and
  107.618 dB at 5.735 GHz. Predicted received powers were −71.533 dBm
  and −87.618 dBm, respectively. Link margin remains unavailable.
- **L1 demo** completed with 41 valid samples, 101 commands and zero
  keyhole samples. For t ≥ 4 s, P95 pointing attenuation was 0.164 dB
  for telemetry and 4.376 dB for video.
- **CP-L1-002 / R-02 remains OPEN.** The exact-zenith regression covers
  the present pan-hold behavior. The synthetic demo exercised no
  overhead crossing. Week 4 exit gate remains OPEN and independent
  Student A/B acceptance is pending.

The first MATLAB launch stopped before project execution with
`std::exception::what: System Error: File system inconsistency`.
No MATLAB stack was emitted. Both batches in the normal Windows
session completed without MATLAB test or demo errors.

Evidence: [final MATLAB log](evidence/week04/2026-11-06_matlab_r2024b.log),
[initial completed batch](evidence/week04/2026-11-06_matlab_r2024b_initial.log),
[L1 diagnostic plot](evidence/week04/2026-11-06_l1_demo.png),
[batch runner](evidence/week04/run_week04_matlab.m).

To repeat the verification, run the archived runner with the tested commit
checked out and the runner placed at the evidence path shown above. From the
repository root:

```powershell
matlab -batch "addpath('docs/weekly/evidence/week04'); run_week04_matlab"
```

### Week 4 exit criteria review

The [Week 4 plan](WEEK04_PLAN.md#proposed-exit-criteria) lists seven proposed
criteria. This checkpoint records the evidence available for each:

| Criterion | Status at this checkpoint |
| --- | --- |
| 1. Traceable model and assumptions | Equations and provenance are documented in [Week 4 research](WEEK04_RESEARCH.md). Human review remains pending. |
| 2. Separate scenarios and parameters | The 900 MHz telemetry and 5 GHz video synthetic cases are separate. Review of the historical 868 MHz, proposed 900 MHz and video inputs against the registries remains pending. |
| 3. Deterministic MATLAB interfaces | Local L0 unit and integration tests passed, including component gains and losses, invalid geometry and unknown receiver thresholds. |
| 4. Independent reference cases | The standalone Python oracle and MATLAB regression results are recorded above. Independent student review remains pending. |
| 5. Executed MATLAB evidence | The release, tested commit, runner, suite results and both demo outputs are recorded above. |
| 6. Uncertainty and limitations | The research record documents input gaps and limitations. The synthetic L0 demo leaves link margin unavailable. |
| 7. Human acceptance | Student A and Student B still need to record their explanations, independent cross-reviews and named gate decision. |

**Week 4 exit gate remains OPEN.** CP-L1-002 overhead/keyhole strategy
validation remains open as separate L1 work.

## 2026-11-07 — CP-L1-002 sampled metrics/envelope exploratory PR

Following Claude's Issue #33 independent code audit (**CHANGES REQUIRED**),
a NEW UNMERGED branch adds windowed/sample-vs-time-weighted phase metrics,
explicit synthetic cap censoring statistics, an uncapped 3D angular
separation diagnostic, and a sampled estimate of accumulated pan rotation,
hard-stop/cable winding risk, velocity/acceleration and LOS-rate demand.

The same 24 synthetic 900MHz telemetry / 5.735GHz video scenarios
are used for diagnostic continuity; 2.4GHz RC remains out of model.
The 85/89.9deg threshold variations DO NOT represent distinct controllers.

All mechanical limits, acceleration, initial unwrapped pan and cable
budget are ASSUMED; no physical hardware values or real unwrapped
encoder measurements were supplied. The shortest-path reconstruction
cannot prove actual cable winding, and sampling cannot certify
continuous-time actuator dynamics. It is expressly NOT an actuator
command generator or field-safety check.

New MATLAB source, six function-based regression test cases,
phase/envelope manifest, a 24-row demo and independent Claude handoff
are included. This branch's MATLAB execution is **NOT RUN**; the
prior real R2024b 39/39 PASS remains applicable only to the historical
main source commit 03ade18, not these new files.

New code review/verification and Student A/B human signoff: PENDING.
CP-L1-002 physical strategy: OPEN. Week 4 research exit gate remains
OPEN pending human process review; neither state is advanced by this
draft implementation.
