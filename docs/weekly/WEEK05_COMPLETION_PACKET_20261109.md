# Week 5 completion packet — 9 November 2026

Current operational status: CLOSED / OWNER-DIRECTED, bounded synthetic/data-QA
scope with mandatory carry-forward. See
[owner decision](../reviews/OWNER_DECISION_20261109_WEEK05_CLOSURE.md).
The preparation and unfilled review records below are historical; the decision
supersedes operational closure PENDING only, not the outstanding human reviews,
model freeze, measured acceptance or fitting restrictions. Prepared by Codex (AI).
Reviewed and executed source: `754ba6e5a67a7b1ba32b64656739ad942626ab94`.
The owner requested continuation and selected preparation of the scope below.
This is permission to prepare a proposal, not a human scientific review, model
freeze, measurement acceptance, or replacement of Student A/B requirements.

## Proposed completion scope

* Synthetic software: retain FSPL as the ideal unobstructed analytical reference;
  retain log-distance as an uncalibrated sensitivity comparison. Do not select a
  best empirical propagation model from raw RSSI. Other models stay deferred as
  described in WEEK05_RESEARCH.md; no new source-domain review is claimed here.
* Historical B0: diagnostics and recovery sensitivity only in this proposal.
  Retain all flags and policy-v1 candidate role assignments, but do not interpret
  its candidate HOLDOUT rows as recovery-independent validation. No new split.
* Historical B1: existing within-flight blocks remain validation candidates only.
  They are not an independent flight and the 5 s guard has not been shown to
  remove temporal/channel correlation. No validated performance claim.
* S1: secondary diagnostic replication only. Never calibration/validation data
  by implication. B0/B1 link identities remain separate.
* Fitting remains unauthorized; the schema and measurement policy are unchanged.
  Studio stays pinned to `c88e9bdf9388c41ae7ea85e6e300aec92225f668`.

This scope resolves how to report B0's limitation, not the missing data. It does
not by itself meet every original WEEK05_PLAN exit gate. Any closure with
carry-forward needs an explicit named decision identifying the unresolved gates.

## Independently reproduced technical evidence (AI, not human acceptance)

New bundle: `evidence/week05-completion-independent-ai-20261109/`.

| Check | Actual result | Limit |
| --- | --- | --- |
| Official `run_week05_validation` | R2026a U5, 110 PASS, 0 failed/incomplete; exit 0; clean before/after | MATLAB only, not Python, hardware or human review |
| Python full synthetic suite | 140 tests, 0 failed/skipped on Windows Python 3.11 | Synthetic regression, no statistical model validation |
| Read-only B0/B1/S1 execution | All canonical/registry identities pass; SHA-256 before = after | Raw identity is not measurement acceptance |
| Normalized export reproduction | B0/B1/S1 CSV hashes exactly match PR67 | Coordinate-bearing CSVs remain local, excluded from the bundle |
| Selection v2 reproduction | B0/B1 CSV hashes exactly match PR67 | Roles are candidates, not accepted measurements |
| Ground/elevation diagnostics | Recomputed for B0/B1 from the same verified inputs | Geometry is derived with ASSUMED antenna inputs |

The first MATLAB launch failed before tests with a filesystem startup error;
the normal-access retry completed the official suite. No failed test was hidden.
Original MATLAB output remains outside the checkout. A path-scrubbed copy and
its original digest/declared transformation are supplied in the new bundle.
Historical evidence is untouched. Manifest hashes describe committed bytes.

| Dataset | CAL / HOLD / GUARD / EXCL | Without RAD or GPS recovery |
| --- | --- | --- |
| B0 | 406 / 172 / 102 / 176 | 179 / **0** / 20 / 164 |
| B1 | 897 / 402 / 238 / 83 | unchanged |

No fitting, residual ranking, optimum selection or RF conversion was performed.
No test here supplies Student B's independent human review.

## Exit gate disposition

| WEEK05_PLAN gate | Technical preparation | Remaining acceptance |
| --- | --- | --- |
| 1 Scope, sources, geometry, Fresnel, heights | Existing applicability matrix and geometry diagnostics linked below | Named human explanation and source/version review; physical clearance not demonstrated |
| 2 Synthetic implementation and real MATLAB | Current clean source now has 110/110 actual MATLAB PASS and 140 Python PASS | Human source/result review |
| 3 Data QA, flag policy, normalization, decoding | Raw reproduction and hash agreement now complete; taint/counters/flags preserved | Student A/B policy review; RFD firmware semantics still unverified; dBm prohibited |
| 4 Predeclared holdout | Owner-selected proposal: B0 diagnostic only, B1 existing blocks remain candidates | Student B review of split/correlation; owner final scope decision; no independent B0 holdout |
| 5 Separate link and hardware assumptions | Distinct B0/B1 settings and synthetic telemetry/video identities preserved | Antenna model/pattern, aircraft orientation, exact configuration and threshold evidence missing |
| 6 Cross-review and named decision | Exact-source evidence packet prepared | Named Student A/owner explanation, Student B review and separate gate decision |

## Review prompts and mathematical limits

Student A/owner should explain in their own words:

1. FSPL uses slant range d [m], frequency f [Hz], c=299792458 m/s:
   L=20 log10(4 pi d f/c) [dB]. LOS metadata is not a Fresnel/far-field proof.
2. The comparison is L(d)=FSPL(d0,f)+10 n log10(d/d0), d>=d0. n is
   dimensionless and ASSUMED here. n=2 reproduces FSPL; a decade adds 10n dB.
   Relative raw RSSI cannot be substituted for calibrated received dBm.
3. A 1 m estimated ground antenna height does not establish terrain clearance,
   reflection coefficient, polarization, ground properties or two-ray validity.
   Antenna position uncertainty is UNKNOWN; illustrative disks are ASSUMED.
4. Corroborated recovery is not authentication. A right-censored recording end
   supplies no true disarm timestamp or missing flight observations.
5. B1 time blocks are from one flight. Adjacent channel states may be correlated;
   candidate row count is not an effective independent sample count.

Student B should independently verify the versioned sources in WEEK05_RESEARCH,
SRC-026/027/028 applicability, source equations/units, the PR67 corrections,
identity hashes and both row-list hashes; rerun the official MATLAB and Python
commands where possible. Record READ/RUN/NOT RUN precisely and explain whether
the proposed diagnostic scope is acceptable. Do not inherit this AI report as
their own execution.

## Named decision record — intentionally unfilled

* Reviewed final PR head SHA: PENDING (resolve live after docs/evidence commits).
* Student A/owner name, date, own explanation, findings: PENDING.
* Student B name, date, own explanation, READ/RUN scope, findings: PENDING.
* Owner gate decision: PENDING — KEEP OPEN, REQUEST CHANGES, or explicitly
  bounded closure with enumerated carry-forward; do not preselect acceptance.
* Measured fitting: BLOCKED regardless of this operational closure proposal.

Related records: WEEK05_PLAN.md, WEEK05_REVIEW.md, WEEK05_GATE_STATUS.md,
WEEK05_RESEARCH.md, WEEK05_MEASUREMENT_POLICY.md,
WEEK05_AUDIT_REMEDIATION_20261109.md and docs/reviews/MERGE_GATE.md.
