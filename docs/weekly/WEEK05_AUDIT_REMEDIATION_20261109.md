# Week 5 audit remediation — 9 November 2026

Author: Claude (AI), on the owner's request (Turkish task brief, 2026-11-09). This
is an **implementation and test report, not an independent review**. Student A/B
exact-head reviews and the owner's merge decision are PENDING. Nothing was
merged, approved, auto-merged or pushed to main. No branch protection or
ruleset was changed.

## 1. Live state checked (2026-11-09, before changes)

| Item | Found |
| --- | --- |
| Communication `main` | `b8b6b881cee29d13400ac6f9ac83dae2591e9464` (merge of #65) |
| PR #57–#65 | merged into `main` |
| PR #66 | head `b42899b4f25d…`, merged into `qa/week5-radio-status-source-audit-20261108` (merge `921ae7ea…`), **not main** |
| Reviews/comments on #57–#66 | none (0 reviews, 0 issue comments, 0 review comments each) |
| `main` protection | `protected=false`, 0 rulesets (Communication and Studio) |
| Studio `main` | `5ad2b49c5a41…`; `science-link.json` commit = gitlink = `c88e9bdf9388…` |
| CI on #66 head | only "Week 04 L0 numerical reference checks" (run 42524330032); the Week 5 Python suite never ran in CI |
| `AGENTS.md` | not present in the repository; PROJECT_RULES.md and docs/reviews/MERGE_GATE.md were read |

The remediation branch `fix/week5-audit-remediation-20261109` starts at main
`b8b6b88`. Its first commit `dd95324` merges the #66 merge result; the tree is
identical to `qa/week5-radio-status-source-audit-20261108` at that point.

## 2. Findings

| ID | Severity | Finding | Verdict | Change |
| --- | --- | --- | --- | --- |
| H-1 | HIGH | `week05_measurement_selection.run()` wrote `--rows-csv` with `write_bytes`; the same path as `--raw` overwrote the raw file after identity check | **CONFIRMED → FIXED** (synthetic repro: input changed; after fix: `OUTPUT_IS_INPUT`, input unchanged) | new `scripts/week05_safe_output.py`; selection and export use it |
| M-1 | MEDIUM | selection CSV dropped export flags and did not separate RAD/GPS recovery or identity/policy | **CONFIRMED → FIXED** | selection row schema v2 |
| M-2 | MEDIUM | export paired via `bisect_right` without checking time order (GPS 10, 5, 20 s → RAD 12 s paired with 5 s) | **CONFIRMED → FIXED** | fail-closed strict-order checks |
| M-3 | MEDIUM | azimuth "bound" used atan(offset/r) and treated the offset as the uncertainty radius | **CONFIRMED → FIXED** | disc model asin(δ/r), UNBOUNDED for δ ≥ r, radius UNKNOWN, illustrative radii ASSUMED in config |
| M-4 | MEDIUM | B0 has 0 holdout rows without the recovered part; partition values ASSUMED | **CONFIRMED**; reporting FIXED, policy decision **left open** | `validationAvailability` in summaries; options for Student B |
| L-1 | LOW | Week05 Python tests not in CI | **CONFIRMED → FIXED** (workflow added; first CI run is on the draft PR) | `.github/workflows/week05_python_regressions.yml` |
| P-1 | HIGH (process) | merges without recorded review; #66 off main | **CONFIRMED**; not fixable by code | no approvals fabricated; this draft PR carries #66 to main for review |
| X-1 | HIGH (found during this work) | the export test fixture (added by Claude in `bccf6c1`, PR62) used a latitude/longitude about **1 m from the real B0 home**. Student B's committed Week 3 QA text (`docs/weekly/evidence/week03/2026-11-06_student_b_dataflash_qa.txt`, `e27adba`) also prints the B0/B1 HOME coordinates | **CONFIRMED**; fixture **FIXED** (synthetic 10.1234567/20.7654321); Student B evidence **not modified** (historical) | git history still contains both; removing them needs a history rewrite and force push, which is an owner decision (see §6) |

The repro harness and its pre-/post-fix outputs are in
`evidence/week05-audit-remediation-20261109/finding-reproduction/`. The harness
uses temporary synthetic files only.

## 3. Behaviour changes (implementation commits `9e823fc` + fixture fix `e883bdc`)

* `scripts/week05_safe_output.py` (new):
  * `check_new_output` refuses any existing path: `OUTPUT_IS_INPUT` when it is
    the same file as a protected input (path spelling, symlink or hard link),
    otherwise `OUTPUT_EXISTS`, including dangling symlinks;
  * `write_new` opens with `O_CREAT|O_EXCL` (and `O_NOFOLLOW`), re-checks the
    created inode, and on a write error removes only the file it created;
  * file extensions play no role.
* `scripts/week05_measurement_selection.py`:
  * early refusal before reading the raw file; exclusive write at the end;
  * row schema `adaptive-uav-week05-selection-rows/2` (see
    WEEK05_MEASUREMENT_POLICY.md);
  * "without post-recovery" uses RAD **or** GPS post-recovery;
  * new summary fields: `validationAvailability`, `postRecoveryBreakdown`,
    `gpsQuality` (descriptive; `fixQualityRule`/`ageRule` =
    `NONE_IN_POLICY_V1`), `candidateRolesAreNotAcceptedMeasurements`.
* `scripts/week05_normalized_export.py`:
  * `require_strictly_increasing` for RAD, GPS and ARM
    (`TIME_ORDER_VIOLATION` / `DUPLICATE_TIMESTAMP`); nothing is sorted or
    repaired;
  * safe exclusive output with early refusal;
  * summary gains `timeOrderCheck`; the CSV contract (schema 0.1) is
    unchanged.
* `scripts/week05_ground_antenna_reference.py`:
  * `disc_azimuth_deviation_deg(δ, r)`;
  * `positionUncertaintyRadiusM: UNKNOWN`;
  * `azimuthDeviationForIllustrativeRadiiDeg` from
    `config/week05_geometry_sensitivity.json` (ASSUMED);
  * the old `azimuthBoundIfOffsetUnknownDeg` is removed.
* CI: `.github/workflows/week05_python_regressions.yml`:
  * triggers on all pull requests, pushes to main and manual dispatch, with no
    path filter;
  * Python 3.13 with numpy 2.5.4, matplotlib 3.11.2 and pymavlink 2.4.50;
  * prints the tested SHA and the test count;
  * the Week04 workflow is unchanged.

## 4. Validation

| Kind | Result |
| --- | --- |
| Synthetic Python suite (local, Python 3.13.18, bytecode cache off, at `e883bdc`) | **140 run / 140 OK / 0 FAIL / 0 SKIPPED** (124 before + 16 new). Symlink/hard-link tests ran; they would self-report SKIPPED where unsupported. |
| Clean venv (only numpy, matplotlib, pymavlink installed, at `e883bdc`) | 140/140 OK. Without pymavlink, `test_week05_measured_qa` cannot import, so all three are real dependencies. |
| Targeted mutants on the new code | 20/20 killed at `9e823fc` (four survived first and got stronger tests); `e883bdc` changes only test fixture values |
| Raw re-execution (read-only copies, identity PASS, SHA-256 before = after for B0/B1/S1) | export B0 856, B1 1620, S1 995 rows; CSV hashes unchanged; selection, ground-antenna and elevation summaries regenerated |
| MATLAB | **NOT RUN** (not available to Claude) |
| CI | runs on the draft PR; see PR checks. Not MATLAB, not raw data, not a review |

## 5. Not changed (scientific limits)

* Week 5 stays ACTIVE/PENDING; CP-L1-002 OPEN; `fittingAuthorized` false; 0
  accepted measurements.
* B0 endpoint stays BOUNDS_UNVERIFIED; recovery taint is kept; corroboration is
  not authentication; right-censoring creates no disarm time.
* No RSSI→dBm or RxErrors→PLR conversion; B0 and B1 stay separate link
  identities; no RFD868x→RFD900x transfer.
* S1 stays secondary/diagnostic.
* Policy v1 rules and partition values are unchanged; no new split or
  threshold was adopted.
* Studio was not changed: pin and gitlink stay `c88e9bd`.
* Historical evidence directories are unchanged; new evidence is in
  `evidence/week05-audit-remediation-20261109/`.

## 6. Branch-protection recommendation (not applied)

Proposed for the owner, who needs repository admin rights to apply it:
* protect `main` in both repositories;
* require one approving review;
* require the "Week 05 synthetic Python regressions" check (Communication);
* dismiss stale approvals on new commits;
* disallow force pushes and deletions.

Claude has not changed these settings and does not assert that they are in force.

Coordinates in history (X-1): the repositories are private. Purging the values
from history would need `git filter-repo` (or BFG) on both affected paths, a
force push to `main` and re-cloning by everyone. That breaks existing PR/commit
references and needs the owner's explicit approval; it was not done here.

## 7. Exact-head review scope (Student A/B)

Review the PR head SHA as listed in the PR. Steps:

1. Read `week05_safe_output.py` and its tests. Check the symlink, hard-link and
   race reasoning on your own OS; record any SKIPPED tests.
2. Re-run the suite. Re-run export and selection on independently hashed raw
   files. Compare the CSV/row hashes in `raw-execution/`.
3. Check selection schema v2 against WEEK05_MEASUREMENT_POLICY.md. Decide one
   of the B0-without-recovery options (a)–(e) together with the owner.
4. Check the asin(δ/r) derivation and the withdrawn atan table.
5. Run MATLAB on the reviewed head; it is NOT RUN here.
6. Record reviewer, date, exact SHA, read/run scope, findings and disposition
   as required by MERGE_GATE.md.
