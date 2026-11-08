# Owner decision record — Week 5 measurement policy (holdout, RSSI use, selection)

Date: 2026-11-09, about 00:15 Europe/Istanbul. Recorded by Claude (AI) from the
owner's answers to four multiple-choice questions in the Claude session. The
owner should confirm this wording. No reason was given in the owner's own words.
No Student A/B review happened before the decision. WEEK05_PLAN assigns the
holdout *proposal* to Student B; the owner chose the method now, and Student B's
review of the method and of the AI-proposed values stays PENDING.

## Owner selections (verbatim option labels)

| Question | Owner selection | Recorded meaning |
| --- | --- | --- |
| Gate 4 calibration/holdout split | **"Uçuş içi zaman blokları (Önerilen)"** | Within each flight, contiguous time blocks for calibration/holdout with gaps between them; no row-random split; B0 and B1 stay separate link identities. |
| RSSI use | **"Sadece göreli ham (Önerilen)"** | Raw RSSI/Noise only, as relative trends within one flight/radio; no dBm; no direct B0–B1 comparison. |
| B0 recovered part | **"Etiketle dahil + duyarlılık (Önerilen)"** | `CORROBORATED_POST_RECOVERY` rows may be selected, with taint kept; every result must also be reported without them. |
| Row exclusion rules | **"Standart paket (Önerilen)"** | Flying window only; < 20 m from the antenna excluded; `SUSPECT_RADIO_STATUS` excluded; last 2 s of B0 excluded. |

## Implementation

* `config/week05_measurement_policy.json` (policy v1) holds every rule and value.
* `scripts/week05_measurement_selection.py` applies it.
* The partition values (60 s blocks, 5 s guards, cycle CAL–CAL–HOLD) are
  **ASSUMED values proposed by Claude**. The owner chose only the method.
* Implied by the selections and implemented: uncorroborated post-recovery rows,
  short-chain islands, and rows without GPS support are not selected.

## What this decision does NOT do

* It does not authorize fitting (`fittingAuthorized` false), approve a
  measurement, or clear recovery taint.
* It does not establish an RSSI→dBm mapping (`rssiToDbm` NOT_ESTABLISHED) and
  does not allow B0/B1 pooling or RFD868x→RFD900x transfer.
* It does not close Week 5. Gates 1, 2 and 6 need named human reviews.
* It does not change readiness statuses in `config/week05_data_readiness.json`.
