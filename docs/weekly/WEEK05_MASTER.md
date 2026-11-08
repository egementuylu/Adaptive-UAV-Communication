# Week05 engineering log

2026-11-09: **CLOSED / OWNER-DIRECTED** for synthetic software and data QA,
with explicit carry-forward of the unperformed human reviews and unresolved
measurement/model-freeze prerequisites. Owner Egemen supplied the closure
decision after the completion packet. Actual clean-source MATLAB 110/110 PASS,
Python 140/140 PASS and read-only raw reproduction are archived from tested
`754ba6e5a67a7b1ba32b64656739ad942626ab94`; packet merged via PR68 at `0291260`.
See [owner decision](../reviews/OWNER_DECISION_20261109_WEEK05_CLOSURE.md).
B0 diagnostic only, B1 blocks candidates only, fitting BLOCKED, accepted
measurements 0, CP-L1-002 OPEN, Studio pin unchanged. Historical entries below
retain the status at the time of each execution; no evidence is relabelled.

2026-11-07: Started by explicit owner instruction from Week4 CLOSED / PASS
(synthetic analytical scope). No prior Week05 records existed at audited main.
Added primary-source screening, synthetic FSPL/log-distance comparison, explicit
scenario/provenance manifest, reference tests and clean-checkout MATLAB runner.
No model selection/freeze, calibration, Student B approval or hardware claim.
Raw BIN availability/hash checked read-only; Week3 QA carry-forward remains open.
Evidence and exact tested SHA will be linked after actual execution.

Actual MATLAB: [94/94 PASS evidence](../../evidence/week05-r2024b-20261107/README.md), clean tested SHA 82d2383d4b1d7e63e2359c19ad77455265aa8cc6, R2024b Update 9, exit 0. Week5 gate and Student B review remain PENDING.

2026-11-07 readiness increment: Student B's main contributions preserved. Corrected
QA speed wording to match actual output and distinguish a conservative envelope.
Added an evidence-declaration readiness audit, not a fitting implementation. Raw
BIN identities rechecked read-only; record/time/decoding/review prerequisites and
cross-hardware calibration remain blocked. See WEEK05_DATA_READINESS.md for the
current blockers and independent Claude/Student B handoff. No gate closure.

Readiness increment actual validation: [103/103 MATLAB PASS plus BLOCKED demo](../../evidence/week05-readiness-20261107/README.md), source bf564d3e7c040bca13b1fc922590e72f94290e34, R2024b Update9, exit0. No fitting authorization or week closure.

2026-11-08 recovery increment: independent frozen-schema boundary enumeration,
PR55 cross-check and actual pymavlink 2.4.50 reparse reproduce B0's corruption,
exact clock anomalies and unverified last RAD. See
[recovery evidence and pending independent handoff](WEEK05_RECOVERY_CONFIDENCE.md).
Source 20386378787debe8d2710d5c310938eda9aeae16: Python 65/65 PASS; official
MATLAB R2026a U5 regression 110/110 PASS (does not execute Python). No recovery
taint cleared, no open ARM endpoint accepted; Week5 ACTIVE/PENDING,
CP-L1-002 OPEN, fitting BLOCKED, 0 accepted measurements. Draft review only.

2026-11-08 corroboration increment (Claude AI, draft PR): DSF byte accounting,
GNSS week/ms clock offsets and ARM/EV/STAT agreement bound B0's damage to four
512-byte blocks with no inserted/removed bytes, show no TimeUS step, and show
that the final ARM interval is an open recording end while STAT reports armed
and flying. See [recovery corroboration](WEEK05_RECOVERY_CORROBORATION.md) and
[PR56 AI review](../reviews/PR56_CLAUDE_AI_REVIEW.md). Taint not cleared; no
endpoint accepted; Week5 ACTIVE/PENDING; CP-L1-002 OPEN; fitting BLOCKED;
0 accepted measurements. Python 73/73 (AI-executed); MATLAB NOT RUN.

2026-11-08 radio decoding evidence (Claude AI, draft PR): RAD fields are declared
unitless/unscaled by the logs' own FMTU; no RSSI->dBm mapping is established for
the RFD868x firmware in use; counters run from radio start (B1 "suspect final
RAD" follows an RxErrors reset 1501->1); Fixed is always 0. See
[radio decoding evidence](WEEK05_RADIO_DECODING_EVIDENCE.md). radioDecoding
stays PENDING; no conversion approved. Python 91/91 (AI-executed); MATLAB NOT RUN.

2026-11-08 normalized export (Claude AI, draft PR): proposed schema v0.1 RAD
export with raw radio values, preceding-GPS pairing (equal to the committed
pymavlink pairing), reset-aware counter deltas and QA flags; CSVs local only
(coordinates), hashes committed. Schema PROPOSED_NOT_ACTIVE; eligibility
NOT_EVALUATED. See [normalized export](WEEK05_NORMALIZED_EXPORT.md). Python
100/100 (AI-executed); MATLAB NOT RUN.

2026-11-08 owner decisions (recorded by Claude AI, draft PR): Q1 = 1B additive
`CORROBORATED_POST_RECOVERY` label (taint kept), Q2 = 2B
`RIGHT_CENSORED_RECORDING_END` for the B0 final interval (Policy B not approved),
Q3 not asked (3A stays), schema v0.1 ACTIVE. B0: 493/493 post-recovery RAD rows
corroborated; no row eligible. See
[owner decision](../reviews/OWNER_DECISION_20261108_B0_RECOVERY_SCHEMA.md).
Student A/B reviews PENDING. Python 106/106 (AI-executed); MATLAB NOT RUN.

2026-11-08 RFD868x field configuration (owner-supplied, recorded by Claude AI,
draft PR): RFD Tools screenshot SRC-026 and owner answers recorded as
USER_RECORDED P-035…P-048 (B0: ground SiK 3.56, air 3.57, TX 10, 867.5–868.0 MHz,
"RSSI in dBm" off; B1: both 3.57, TX 30, 868.5–869.0 MHz). Band and KTR-formula
conflicts flagged. radioDecoding, linkConfiguration and antennaGeometry stay
PENDING; Student B cross-check PENDING. See
[field configuration](../data/RFD868X_FIELD_CONFIGURATION.md).

2026-11-08 RADIO_STATUS source audit (Claude AI, draft PR): ArduPilot code at
the exact log builds and open SiK read; RAD TimeUS = receive time, TxBuf = free %
at the ArduPilot level, one counter source, local = air modem SUPPORTED /
TO_BE_VERIFIED, RAD near-pairs (not independent samples). radioDecoding PENDING.
See [source audit](WEEK05_RADIO_STATUS_SOURCE_AUDIT.md). Python 109/109
(AI-executed); MATLAB NOT RUN. Owner answers 2026-11-08 recorded as
USER_RECORDED P-049…P-052: air modem on SERIAL1; ground antennas about 1 m above
ground, stock small straight RFD868x antennas, pointed toward the aircraft (both
flights). Ground position, antenna model/gain and orientation still missing;
antennaGeometry stays PENDING.

2026-11-08 ground-antenna reference (Claude AI, draft PR): owner states the
antennas stood 1 m (B0) / 10 m (B1) south of take-off, no lat/lon (P-053/P-054).
Four log readings of the take-off point agree within 0.12 m in B1 but spread
1.77 m in B0 (aircraft moved before isFlying), so B0 carries about ±2 m
horizontal uncertainty. Ignoring the B1 offset would change azimuth by up to 23°
near the antenna. Owner decision 23:29: reference A (`home`). Offsets and height
are owner estimates from memory, so P-050/P-053/P-054 are ASSUMED; true vs
magnetic south unknown. Azimuth bound atan(offset/r): B1 ≤ 1° beyond the median
range, 5.7° at 100 m. No coordinates committed. See
[ground-antenna reference](WEEK05_GROUND_ANTENNA_REFERENCE.md). Python 114/114
(AI-executed); MATLAB NOT RUN.

2026-11-08 elevation reference (Claude AI, owner-delegated choice, draft PR):
height reference `POS.RelHomeAlt` (EKF height above home) selected by Claude
after the owner delegated the choice; GPS and BARO variants kept for comparison.
B1 BARO agrees closely (median +0.2 m) while GPS height drifts +5…+14 m;
elevations B0 median 14.4° / max 47.9°, B1 median 6.3° / max 26.5°. B0's last
second shows an unexplained height split (UNKNOWN). See
[elevation reference](WEEK05_ELEVATION_REFERENCE.md). Python 118/118
(AI-executed); MATLAB NOT RUN.

2026-11-09 measurement policy v1 (owner decisions recorded by Claude AI, draft
PR): within-flight time blocks for calibration/holdout (values ASSUMED), RSSI
relative raw only, B0 corroborated post-recovery rows included with sensitivity,
standard exclusions. Candidate rows B0 406 CAL / 172 HOLD, B1 897 / 402; B0 has
no holdout without its recovered part. Fitting not authorized. See
[measurement policy](WEEK05_MEASUREMENT_POLICY.md) and
[gate status](WEEK05_GATE_STATUS.md). Python 124/124 (AI-executed); MATLAB NOT
RUN.

2026-11-09 audit remediation (Claude AI, draft PR from
`fix/week5-audit-remediation-20261109`; PR #66 had been merged into the #65
branch, not main):
* safe exclusive-create outputs that never overwrite the raw input;
* selection row schema v2 with verbatim flags, separate RAD/GPS recovery and
  `CANDIDATE_NOT_APPROVED`;
* fail-closed RAD/GPS/ARM time-order checks;
* azimuth sensitivity corrected to asin(δ/r) with an UNKNOWN uncertainty radius
  (the earlier atan(offset/r) table is withdrawn);
* machine-readable validation availability (B0 has no holdout without its
  recovered part);
* Week05 Python CI.

Counts and export CSV hashes are unchanged. See
[remediation](WEEK05_AUDIT_REMEDIATION_20261109.md). MATLAB NOT RUN.
