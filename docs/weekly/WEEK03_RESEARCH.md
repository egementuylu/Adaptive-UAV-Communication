# Week 03 — Read-Only DataFlash/RAD Investigation

Week status: CLOSED / PASS by user-directed transition 2026-11-03 (WEEK03_REVIEW).
Evidence status: provisional; measurement-readiness review remains outstanding. Scope: inventory and data quality only.

## Source and reproduction limits

All parser/metric results are `observed-from-user-console`, supplied in the task and the referenced conversation identified in [WEEK03_MASTER.md](WEEK03_MASTER.md). The retrieved conversation directly includes DSF counts, RAD offset checks and the B0 anomaly-neighbour inspection; additional observations are transcribed from the user's consolidated request. Neither source is an independent rerun.
Byte sizes and SHA-256 alone were independently verified locally on 2026-10-20. The session did not decode the logs. Parser version, full commands for every statistic, and complete original stdout/stderr remain TO_BE_VERIFIED.

## Canonical inventory

| Item | B0 | B1 |
|---|---|---|
| File | clean_rf/00000030.BIN | competition/00000143.BIN |
| Bytes | 22515712 | 43298816 |
| SHA-256 | 8B51525E6BFA1658176F1A3FAA3B1D89476D9F2494BA6604AC32A8167DB38DAB | 367B968691DE9653E12844C85FCE536F0FBE3002DD6F1697EE3458D97F3E76EE |
| Historical radio | RFD868x | RFD868x |
| TXPOWER, USER_RECORDED | 10 dBm | 30 dBm |
| Autopilot firmware, console observation | ArduPlane V4.6.3 | ArduPlane V4.7.0-dev |
| Decoded RAD / indexed offsets | 856 / 856 | 1620 / 1620 |
| DSF count | 418 | 796 |
| DSF Dp nonzero / maximum | 0 / 0 | 0 / 0 |

TXPOWER is a historical configuration setting, not measured output or EIRP. Exact historical modem variant/firmware remain TO_BE_VERIFIED; autopilot firmware is not modem firmware. Target RFD900x is distinct and unmeasured here. Follow P-007/P-008 and FLIGHT_LOGS.md; do not introduce duplicate registry parameters.

RAD FMT fields: `TimeUS,RSSI,RemRSSI,TxBuf,Noise,RemNoise,RxErrors,Fixed`.
FMTU specifies microseconds for TimeUS; no other units are specified in the reported metadata. Preserve other fields as raw values. Values at 206 are observations, not a confirmed saturation/encoding diagnosis.

## Logging context and segments

Both files report LOG_DISARMED=0 and LOG_FILE_DSRMROT=0.

| File | ARM events (TimeUS / 1e6, seconds) |
|---|---|
| B0 | 269.110 disarm; 438.610 arm; 448.710 disarm; 774.410 arm; 783.210 disarm; 793.710 arm |
| B1 | 849.674 disarm; 1119.376 arm; 1892.975 disarm |

Long RAD gaps: B0 155.061 s at reported index 50 and 311.060 s at index 100; B1 255 s at index 45. These are associated with arm-dependent logging, NOT classified as RF outages. Exact index convention for these gap reports remains to be checked against the original script.

| Candidate | RAD count | Observed RAD bounds, seconds | Qualification |
|---|---:|---|---|
| B0-S1 | 20 | not retained in supplied summary | short candidate |
| B0-S2 | 18 | not retained in supplied summary | short candidate |
| B0-S3 | 717 | 793.790–1148.770 | main candidate; last boundary open |
| B1-S1 | 1547 | 1119.393–1892.535 | main candidate; final record suspect |

The observed first/last RAD times are sample bounds, not precise physical flight boundaries. Other RAD records are retained; candidate counts do not partition the entire log.
B1-S1 segment-local index 1546 (zero-based final record) has RSSI=45, RemRSSI=0, RemNoise=0, RxErrors=1 after previous RxErrors=1501. Flag `SUSPECT_RADIO_STATUS`; provisional normal subset has 1546 records. Do not delete it or assert the cause is a reset.

## Active-candidate QA

| Observation | B0-S3 | B1-S1 (including suspect final record) |
|---|---:|---:|
| Reported zero-signal records | 0 | 1 |
| RSSI raw = 206 | 0 | 26 |
| Counter drops | 0 | 1, final active record |
| RAD gaps > 2 s | 0 | 0 |
| Maximum RAD gap | 1.041 s | 1.545 s |
| RxErrors trajectory | 1 → 200 | 154 → 1501 before drop to 1 |
| Sum of positive counter deltas | 199 | 1347 |

“Zero-signal” is the console summary label; exact predicate requires the original script. The B1 final sample explicitly contains remote zeros. Counter differences are DERIVED diagnostic quantities; they are not packet-loss counts or packet-loss ratios. No packet denominator or established counter semantics is available.

## Provisional raw distributions

Min / median / max, from B0-S3 (717 records) and B1-S1 provisional normal subset (1546 records); the original filtering script must be retained before reproducible release.

| Raw field | B0 | B1 |
|---|---|---|
| RSSI | 122 / 138 / 199 | 155 / 182 / 206 |
| RemRSSI | 120 / 147 / 206 | 150 / 186 / 206 |
| Noise | 55 / 86 / 103 | 17 / 105 / 182 |
| RemNoise | 33 / 39 / 52 | 30 / 80 / 167 |
| TxBuf | 86 / 99 / 100 | 92 / 97 / 100 |

B0 RemRSSI=206 count: 18. B1 RSSI=206 count: 26; RemRSSI=206 count: 27. These are raw-unit summaries; no dBm or percent interpretation is attached. Different flight conditions, geometry, traffic and autopilot firmware prevent a causal 10-versus-30 dBm comparison.

## B0 parser anomaly

User console reports bad headers around byte offsets 9586197–9600508, within active B0-S3. Mark `PARSE_ANOMALY_WINDOW` in separate QA metadata; exact byte extent and affected records remain provisional.

| Whole-file decoded RAD index (zero-based) | Offset, bytes | Time, s | RSSI | RemRSSI | Noise | RemNoise | RxErrors |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 362 | 9567080 | 904.793 | 138 | 147 | 91 | 39 | 61 |
| 363 | 9614628 | 905.693 | 141 | 148 | 79 | 40 | 61 |

Both reported bad-byte positions fall between these RAD offsets. Time separation is DERIVED: 0.900 s. This brackets the anomaly; it does not establish precise anomaly timestamps or validate either record.
Other message types decode inside the byte region: the supplied output includes RCIN, IMU, ATT, GPS, POS and many others. The region is not an entirely undecodable 14312-byte block (inclusive endpoint span, DERIVED).
Earlier skip report: 10 events, byte lengths 223,108,362,61,60,178,57,148,238,245; arithmetic sum = 1680. The skip total and bad-header span describe different observations and must not be equated. Full diagnostics are needed to reconcile event boundaries and whether these events all belong to the same region.

DSF Dp=0 does not prove clean bytes. Equal RAD record/offset counts establish indexing consistency only, not integrity of every decoded record or absence of omitted records. An unchanged RxErrors across the bracketing RAD records does not resolve parser damage or radio health.

## QA handling and unresolved questions

Keep raw data immutable. Any future QA companion should identify dataset/hash, segment, original decoded index/offset, flag, reason, evidence source and review decision; preserve multiple flags per record/window. Do not silently exclude every record within a bracket, repair bytes, interpolate gaps or replace a suspect sample with zero/NaN in the raw layer.

Before analysis eligibility is frozen:
- Retain parser version and original commands/stdout/stderr, including skip diagnostics and segment/filter definitions.
- Reconcile parser skip boundaries and verify record-level effects; do not infer no B1 anomalies from the lack of a supplied B1 anomaly report.
- Verify exact radio/firmware encoding, meaning of 206, counter widths/reset behaviour and TxBuf units.
- Review B1 final sample cause and inclusion policy; keep both raw and provisional counts.
- Confirm time origin, ARM alignment, segment boundaries, and open B0 end.
- Obtain named human review and decision; no reviewer/date/approval is fabricated.

No RSSI→dBm, RxErrors→PLR, gap→RF-outage or calibrated B0/B1 performance conclusion follows from this investigation.

## 2026-11-03 independent follow-up
The previous reproduction limits above describe the 2026-10-20 work. A new read-only inventory on both hash-matched BINs now verifies selected counts/field names/time bounds independently; see [WEEK03_REVIEW](WEEK03_REVIEW.md) and its evidence links. This supersedes the previously unexecuted GPS/GPA/POS/ATT/MODE/BAT/POWR inventory step only.
B0 ATT has two TimeUS decreases and BAT one, with implausibly large decoded maxima. Investigate original indices/offsets and neighbours; do not sort these away or assume the parser bracket explains every affected record. GPS fix/accuracy, altitude datum, sensor-instance handling and a common time-alignment policy have not been validated. Historical distributions, DSF value checks, segment counts and anomaly attribution are not independently rerun by this inventory.
