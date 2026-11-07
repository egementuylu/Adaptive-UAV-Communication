# Week 5 measured time QA — review pending

Executable source tested: `2acfa2d6e892d1bc491c8a0a1c86fb7c276633cd`.
Evidence: `evidence/week05-measured-qa-20261107/` (raw BINs excluded).
MATLAB R2024b Update 9: 108/108 PASS, no failed/incomplete; runner exit 0,
clean checkout before and after. Python 3.11.1: five boundary tests PASS.
Actual canonical B0/B1 parser rerun: exit **2**, intentionally BLOCKED.
Dependencies and full BIN identity before/after are recorded in report.json.

## Actual observations, not accepted data selection

B0: 856 RAD / 2125 GPS records; 1680 bad-header diagnostics at byte offsets
9586197–9600508. ATT indices 4525/4531 and BAT 1810 exceed exact TimeUS range.
This audit refuses alignment for those types; it neither repairs nor sorts them.
ARM candidates include two short closed intervals and an open final interval.
The maximum preceding GPS age across all B0 RAD records is 0.219569 s.

B1: 1620 RAD / 4057 GPS records, no bad-header diagnostics. The maximum preceding
GPS age across the **whole log** is 254.720159 s, outside the main armed interval.
This is a stale diagnostic pairing, NOT an accepted position estimate. Whole-log
RxErrors decreases occur at indices 1591 and 1592; Student B's single-drop result
was scoped to the armed interval. These populations must not be conflated.
No age cutoff is invented. No claim of receiver outage follows from a logging gap.
CSV pairs retain both decoded indices, byte END offsets and clocks. The symlog
plot includes zero-age pairs and the large stale age without silently removing it.

## Limits and missing evidence

`auditMeasurementClock` only checks a single type's original-order TimeUS vector.
Its alignmentEligible means structural clock eligibility only, never scientific
acceptance; fittingAuthorized is always false. Python checks ARM sequence and
exports candidate spans, not approved masks. No raw record is removed. No RAD
interpolation, dBm conversion, PLR, propagation fitting or cross-hardware calibration.
The age pairs are entire-log preceding-GPS diagnostics within GPS support only.
No cross-log boot-clock alignment or GPS-time clock-map fit is performed.

Still missing: accepted anomaly disposition and segment/time-age policy; exact
modem/firmware and RSSI/RemRSSI delay/endpoint semantics; ground antenna position,
orientation, height datum and geometry; link hardware configuration; reviewed
holdout split; Student A/B and owner acceptance. Historical RFD868x data does not
calibrate proposed RFD900x hardware. Readiness manifest is unchanged.

## PR #48 post-merge audit

GitHub was checked before edits: #48 was already merged by hyceanfb, merge
`a40b45a8a4cb036cbf7ea5b3137a9e9e8dfcbe71`. No merge was performed here.
bb11547 → merge changes exactly eight documentation/evidence files, no scientific
source/config/test changes. Original S1 evidence: 19/19 committed hashes match.
Student B rerun: all three committed payloads match their hashes; its eight
numerical output digest declarations match original committed outputs. The rerun
does not commit those eight payloads separately, so byte identity of the independent
run is attested by Student B's digest record, not a new independent rerun here.
Source tested by Student B: e8cb89a5ffe4729b25f98ddf705b1806546ce358,
R2024b U10 55/55 PASS as recorded; human decision attributed to Fehmi Berke Kocabas,
report AI-assisted. No separate GitHub review approval is inferred from merge.
B1–B4 LOW/INFO do not block the diagnostics-only merge. No policy/Week5 acceptance.

## Independent review handoff (not executed)

Claude: independently inspect code and committed evidence; reproduce hash checks,
clock bounds/errors, stale pair handling and conservative blocked outcomes.
Student B: rerun parser on canonical originals without changes; verify decoded
indices/offsets and segment-scoped versus whole-log observations.
Student A: independently challenge ARM boundaries, anomaly scope, age policy,
radio endpoint semantics, antenna geometry and holdout design.
Owner: record exact reviewed PR head SHA, environment, executed versus read scope,
findings and PASS / CHANGES REQUIRED / BLOCKED. These are prepared handoffs,
not completed reviews. Week5 ACTIVE/PENDING; CP-L1-002 POLICY OPEN.

Reproduce from a clean clone with outputs outside it:
`matlab -batch "addpath('scripts'); run_week05_validation('../new-matlab-evidence')"`
and `python scripts/week05_measured_qa.py --out ../new-qa-evidence B0_PATH B1_PATH`.
Expected latter exit: 2 (BLOCKED). Use numpy 2.3.5, pymavlink 2.4.50,
matplotlib 3.10.7; unit tests: `python -m unittest discover -s scripts -p test_week05_measured_qa.py`.
