# Week 5 segment/GPS-age diagnostic — acceptance pending

Week 5 remains **ACTIVE/PENDING**; CP-L1-002 remains **POLICY OPEN**.
No measured fitting, flight validation, mask acceptance, or cross-hardware
calibration is authorized by this increment.

`scripts/week05_segment_diagnostic.py` now consumes the existing committed B0/B1
parser report and preceding-GPS CSVs in original order. It does not access raw
BINs, interpolate positions, decode RSSI to dBm, or convert counters into loss.
This is a new executable diagnostic of prior measured parser outputs, **not a
fresh parser run or raw-identity verification**. The original parser source SHA
and exact input hashes are retained in the generated summary.

## Executed result

Tested executable source: `b8d045c51a2f9c34060e03ada78b49397e71d1a9`.
Evidence: `evidence/week05-segment-diagnostic-20261108/`.
MATLAB 26.1.0.3346908 (R2026a) Update 5, PCWIN64: **110/110 PASS**, exit 0,
no failed/incomplete, clean checkout before/after. MATLAB tests are unchanged;
the new implementation is Python. Python 3.11.1: **22/22 PASS**, comprising
8 existing tests and 14 new synthetic negative/boundary tests. An initial
Python run in an environment without matplotlib could not load the existing
suite; the complete suite was then executed successfully in the existing QA
environment. An initial restricted MATLAB launch failed before runtime; the
recorded normal Windows launch completed the full suite.

The actual diagnostic was executed with the **unapproved illustrative** GPS-age
limit `0.25 s`; exit **2 / BLOCKED** is deliberate. There is no default limit.
This number is not a calibrated or accepted freshness criterion.

| Prior measured population | Pairs | Structural candidate rows | Approved rows |
| --- | ---: | ---: | ---: |
| B0 `00000030.BIN` | 856 | 38 | 0 |
| B1 `00000143.BIN` | 1620 | 1546 | 0 |

B0 exclusions: 102 outside candidate ARM intervals, 716 in an unapproved open
final interval. B1 reasons: 73 outside candidate ARM intervals; 1 stale under
the illustrative rule (these reason populations can overlap). No row is erased.
The full per-row rejection JSON is reproducible outside the clone; its SHA-256
is in the committed summary, while the compact summary is included here.
The same 254.720159 s whole-log B1 age observed previously is flagged; no claim
about receiver outage or accepted flight position follows from it.

## Diagnostic rules versus scientific acceptance

- Closed candidate ARM intervals use `[startUS,endUS)`; exact disarm time is
  excluded. Open final intervals are excluded from candidate masks. Overlapping,
  reversed, empty, unknown or unordered spans fail closed for the entire input.
- RAD indices, TimeUS and byte END offsets must strictly increase. GPS pairs may
  reuse the same preceding GPS record. Regressions, changed identity for a reused
  GPS index, invalid integer clocks, future GPS, inconsistent/nonfinite age,
  unknown provenance, an ineligible source clock, ARM issues or missing pair
  population fail closed. No sorting or clock repair occurs.
- A row at the explicitly supplied age limit is a structural candidate; a row
  above it receives `GPS_STALE_DIAGNOSTIC_RULE`. Every row's `approvedMask`
  remains false and `fittingAuthorized` remains false in all outputs.
- Candidates only describe a structural population. They do not dispose of
  B0's 1680 parser bad-header diagnostics or its ATT/BAT clock anomalies. Those
  issues remain subject to independent review even where RAD/GPS clocks pass.

The **acceptance gate remains open** until a named independent reviewer and
owner accept: (1) clock-domain semantics, GPS instance and boot/GPS synchronization
evidence, rollover/reboot/gap handling and clock-map residual limits; (2) anomaly
disposition plus interval conventions and segment masks; (3) a justified age rule
with sensitivity review; (4) exact modem model/firmware and local/remote RAD
endpoint, units, counter reset/aging semantics; (5) antenna position, orientation,
height datum and uncertainty; (6) calibration/holdout split with no leakage.
No executable in this PR turns these pending decisions into approvals.

The manifest identifies historical **RFD868x** data and proposed **RFD900x**
hardware. Cross-hardware transfer remains blocked; this diagnostic never changes
the manifest or calibrates either family. Studio's pin must remain at reviewed
science main until a separately reviewed science merge and separate pin PR.

## Reproduction and independent review handoff

From a clean checkout, with a new output directory outside the clone:

```text
python -m unittest discover -s scripts -p "test_week05*.py" -v
python scripts/week05_segment_diagnostic.py --evidence evidence/week05-measured-qa-20261107 --max-gps-age-s 0.25 --out ../NEW-diagnostic
matlab -batch "addpath('scripts'); run_week05_validation('../NEW-matlab')"
```

The new diagnostic needs only Python's standard library; the pre-existing
measured-QA test module also imports numpy, pymavlink and matplotlib. Diagnostic
output refuses an existing destination and never overwrites archived results.
Committed logs are scrubbed copies; hashes of original external execution logs
are recorded separately. Input/output hashes provide integrity, not independent
human acceptance or proof of a fresh BIN decode. The observed input hashes do not authenticate an independently modified report against a trusted authority; independent review must compare them with the referenced committed parser outputs.

**Claude — PENDING, not contacted:** reproduce source/input hashes, negative
tests, fail-closed paths and exact threshold/ARM boundaries. Challenge whether
the diagnostic can accidentally be read as scientific eligibility.

**Student B — PENDING, not contacted:** compare every rejected population with
canonical B0/B1 parser output, ARM records, decoded indices and byte END offsets;
repeat raw decode separately under read-only identity checks if authorized.

**Student A — PENDING, not contacted:** challenge clock synchronization, stale
age sensitivity, anomaly disposition, radio endpoint semantics, hardware family,
geometry and holdout acceptance requirements.

**Owner decision — OPEN:** record PASS / CHANGES REQUIRED / BLOCKED against the
exact current PR head (reported in the draft PR body), reviewer identity, scope,
environment, unresolved findings and links to real reports. Any new executable
commit invalidates prior exact-head review. Green tests are not human approval.
This handoff assigns no invented reviewer signoffs and does not freeze policy.

## Acceptance ordering from third review

Resolve the open final ARM interval policy before choosing the GPS-age cutoff. See docs/reviews/REVIEW3_DISPOSITION.md for required sensitivity evidence and pending owner/reviewer decisions. Existing exclusion and approvedMask=false remain unchanged; no new mask acceptance is declared.
