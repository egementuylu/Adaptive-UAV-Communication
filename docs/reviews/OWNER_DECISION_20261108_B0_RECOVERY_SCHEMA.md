# Owner decision record — B0 recovery labels and schema v0.1

Date: 2026-11-08, evening (answers given before 22:49 Europe/Istanbul).
Recorded by Claude (AI) from the owner's answers to multiple-choice questions in
the Claude session. The owner should confirm this wording and, if wanted, add a
reason in their own words. No Student A/B review was held before the decision;
the owner chose not to wait for them (see "Reviews" below).

Questions were prepared in
[DECISION_DRAFT_B0_RECOVERY_20261108.md](DECISION_DRAFT_B0_RECOVERY_20261108.md).

## Owner selections (verbatim option labels)

| Question | Owner selection | Recorded meaning |
| --- | --- | --- |
| Q1 corroborated post-recovery status | **"1B: ek etiket ekle (Önerilen)"** | Taint stays. An additive `CORROBORATED_POST_RECOVERY` label is added when DSF residual = 0, `Dp` = 0, no GNSS step > 50 ms and ARM/EV/STAT agree. Code + tests, draft PR. |
| Q2 B0 final interval | **"2B: kayıt sonunda kesilmiş (Önerilen)"** | The interval ends where the data ends; the true disarm lies after the file. Marked `RIGHT_CENSORED_RECORDING_END`. |
| Q3 prefix boundary | **not asked** | Status quo 3A stays: boundary 9586197, corrupt VIBE flagged by `prefixTailClockFlags`. |
| Schema v0.1 | **"Şimdi aktif et"** | Record the decision and set the schema status to ACTIVE; eligibility stays `NOT_EVALUATED`. |

Reason (owner's own words): not provided.

## What this decision does

* `scripts/week05_recovery_corroboration.py` now outputs
  `postRecoveryCorroboration` (criteria and status) and `finalArmInterval`.
* `scripts/week05_normalized_export.py` adds `CORROBORATED_POST_RECOVERY`
  (RAD record) and `GPS_CORROBORATED_POST_RECOVERY` (attached GPS record) **next
  to** `POST_RECOVERY_UNVERIFIED`, and `RIGHT_CENSORED_RECORDING_END` next to
  `OPEN_FINAL_ARM_INTERVAL` when the file has no disarm evidence after the last
  arm-on.
* Schema string becomes `adaptive-uav-common-timeseries/0.1`, status `ACTIVE`.

Record rule for the Q1 label: the record is in a `POST_RECOVERY_UNVERIFIED`
chain of at least 10 records and its bytes do not touch a low-coverage 512-byte
block (B0: 18723, 18724, 18749, 18750).

## What this decision does NOT do

* Does not clear `POST_RECOVERY_UNVERIFIED` (`taintCleared` stays false) and
  does not authenticate recovered bytes: there is no CRC, and all checks share
  the same resync rule (PR56 review R-1).
* Does not approve Policy B, a measurement mask, a GPS-age threshold, RF
  decoding, calibration, fitting or RFD868x→RFD900x transfer.
* Does not choose a disarm time. The censoring point is the last complete record
  (1149.328219 s per PR57 evidence); no time after the file is invented.
* `endpointStatus` stays `BOUNDS_UNVERIFIED`; approved measurements 0;
  `fittingAuthorized` false; Week 5 ACTIVE/PENDING; CP-L1-002 POLICY OPEN.
* Readiness checks in `config/week05_data_readiness.json` are unchanged.

## Reviews

Student A and Student B exact-head reviews of PR57–PR62 and of this change are
**PENDING**. Activating schema v0.1 before those reviews is the owner's choice;
the Student B CSV regeneration and comparison remains an open verification step.
