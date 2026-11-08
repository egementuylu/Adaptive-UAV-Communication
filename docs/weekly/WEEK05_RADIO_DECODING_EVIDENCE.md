# Week 5 radio (RAD) field decoding evidence (8 November 2026)

Supports exit gate 3 ("modem/firmware decoding") and readiness item
`radioDecoding`, which **stays PENDING**. Nothing here converts RSSI or Noise to
dBm, turns RxErrors into packet loss, or approves a measurement. Week 5
ACTIVE/PENDING; CP-L1-002 OPEN; fitting BLOCKED; 0 approved measurements.
Author: Claude (AI); not Student A/B review.

## 1. What the sources say

| # | Source | Statement (short quote or paraphrase) | Class |
| --- | --- | --- | --- |
| S-a | The logs themselves (FMTU/UNIT/MULT, B0/B1/S1) | RAD columns RSSI, RemRSSI, TxBuf, Noise, RemNoise, RxErrors, Fixed have unit `-` and multiplier `-`; only TimeUS has unit `s`, multiplier 1e-6. ArduPilot stores the radio's integers without scaling. | MEASURED (file declaration) |
| S-b | MAVLink RADIO_STATUS (generated C header) | `rssi` "Local signal strength", `remrssi` "Remote signal strength", `txbuf` "Remaining free buffer space in percent", `noise`/`remnoise` background noise; `rssi..remnoise` uint8, `rxerrors` "Receive errors" and `fixed` "Count of error corrected packets" uint16. No units given for rssi/noise. | LITERATURE |
| S-c | ArduPilot "SiK Radio — Advanced Configuration" | "The RSSI value scales approximately as 1.9x the dBm signal strength, plus an offset"; formula `signal_dBm = (RSSI / 1.9) - 127` with reference to the **Si1000** data sheet. | LITERATURE (Si1000-based SiK radios) |
| S-d | SRC-024 RFD Point-to-Point/SiK manual v1.4 (in repo) | Firmware reports "MAVLink radio status (Local RSSI, Remote RSSI, Local Noise, Remote Noise)"; TARGET_RSSI "V3.09 and earlier … based on RSSI figures. After v3.12 … based on receiver dBm"; ECC "Disabled in version 3.15 and up". | DATASHEET/manual |
| S-e | RFD900x DataSheet V1.2 (RFDesign site) | Received power "can be estimated from the modem's RSSI figure (ATI7…)" via its formula 4-1 (text not reliably extractable); "Some firmware version have the option to switch RSSI to report in dBm". Chip not named. | DATASHEET, TO_BE_VERIFIED (formula) |
| S-f | SRC-006 RFD X-series datasheet v2.0 (in repo) | No RSSI mapping; transceiver chip not named. | DATASHEET |
| S-g | ArduPilot log message docs (DSF) | `Bytes`: "Current write offset". | LITERATURE — conflicts with the per-interval behaviour observed in PR57; the DSF relation stays empirical. |

**Conclusion (DERIVED):** no source available to the project gives an RSSI→dBm
mapping for the RFD868x with its (unknown) firmware version. S-c applies to
Si1000-based radios; S-d and S-e show that the meaning and scale of the RSSI
figures depend on the modem firmware version and settings. RSSI/Noise therefore
remain dimensionless raw values: `rssiToDbm = NOT_ESTABLISHED_FOR_THIS_MODEM_AND_FIRMWARE`.

The MAVLink header says TxBuf is *free* space in percent; the ArduPilot page
describes the radio reporting "how full the buffer is". The two wordings
conflict. The data (values 86–100, mostly 100) agree with the MAVLink "free %"
reading. This remains TO_BE_VERIFIED.

## 2. What the raw fields do (`scripts/week05_rad_field_qa.py`, evidence `evidence/week05-radio-field-qa-20261108/`)

| | B0 (856 RAD; 493 post-recovery) | B1 (1620) | S1 (995, secondary) |
| --- | --- | --- | --- |
| RSSI min–max (count at max) | 122–201 (3) | 0–206 (71) | 142–206 (91) |
| RemRSSI min–max (count at max) | 120–206 (32) | 0–206 (72) | 151–206 (101) |
| Noise / RemNoise | 55–103 / 33–53 | 17–182 / 0–167 | 47–185 / 36–171 |
| TxBuf | 86–100 | 92–100 | 93–100 |
| RxErrors first value | 1 | 101 | 418 |
| RxErrors decreases | none | 1501→1 (1891.774→1892.535 s), 1→0 | none |
| Fixed | always 0 | always 0 | always 0 |
| Rows with RemRSSI/RemNoise/RSSI = 0 | 0 | 3 (1892.535–1894.373 s) | 0 |

Observations (DERIVED, not explanations):

* **Counters are not reset at log start** (first RxErrors 1, 101, 418). They
  count from the radio's own start, so differences are only meaningful inside
  one continuous radio uptime. Any later loss-like metric would have to be
  segmented at counter resets.
* **B1 "suspect final RAD"** (Week 3 Student B finding, 1892.534732 s) is the
  first record after an RxErrors decrease from 1501 to 1. The following records
  show RemRSSI = RemNoise = 0, and one shows RSSI = 0. This is consistent with the
  reporting radio's counters restarting and the remote end not yet being heard.
  It does not identify the cause (power, reboot, link re-establishment).
  Disarm follows at 1892.974558 s.
* **Fixed = 0 in all 3471 records**: consistent with ECC being disabled
  (S-d, firmware ≥ 3.15). This is not proof of the firmware version.
* **206 is the maximum RSSI/RemRSSI in all three files** and occurs repeatedly
  (up to 101 times). This could be a scale ceiling or saturation. Unverified.
* Prefix parameters: `SERIAL1_PROTOCOL=2`, `SERIAL1_BAUD=57` (57600 baud, the RFD SiK default),
  `SERIAL2_PROTOCOL=23`. B1/S1 also contain "ELRS:" messages. Attributing RAD to
  the RFD868x on SERIAL1, and treating "local" as the vehicle-side modem, is
  TO_BE_VERIFIED against the ArduPilot parameter docs and RADIO_STATUS handling.

## 3. Missing evidence (what would close the gate)

1. Modem firmware version of both RFD868x units at the time of each flight
   (ATI / ATI3 / RFD Tools screenshot) and their S/R register settings
   (ECC, MAVLINK, TARGET_RSSI). **USER_RECORDED, owner/Student B.**
2. RFD's RSSI→dBm statement for that firmware (formula 4-1 text in S-e, or RFD
   support answer), added to SOURCE_REGISTRY. **Student B source audit.**
3. Confirmation of which end the RAD "local" values describe (ArduPilot
   RADIO_STATUS handling source), and of the TxBuf direction.
4. A decision whether RSSI may ever be converted, or stays relative-only.

Until then: raw values only, relative within one radio/firmware and one uptime,
never compared with RFD900x.

Update 2026-11-08: item 1 is **partly supplied** by the owner (SRC-026, P-035…P-048,
[RFD868X_FIELD_CONFIGURATION.md](../data/RFD868X_FIELD_CONFIGURATION.md)): B0
ground SiK 3.56 / air SiK 3.57, "RSSI in dBm" off, ECC off, MAVLink on; B1 both
SiK 3.57. TARGET_RSSI and the B1 register settings are still missing. The team
KTR table (SRC-005) uses the Si1000 formula, which is not established for this
modem/firmware. Items 2–4 stay open; radioDecoding stays PENDING.

Update 2026-11-08 (item 3): [RADIO_STATUS source audit](WEEK05_RADIO_STATUS_SOURCE_AUDIT.md)
read the exact ArduPilot builds (SRC-027) and open SiK (SRC-028). RAD TimeUS is
the autopilot receive time; ArduPilot treats TxBuf as free space in percent
(its log doc string says otherwise: conflict flagged); RAD fields are consistent
with one counter source; "local = air modem" is SUPPORTED but TO_BE_VERIFIED
(three MAVLink ports exist; RFD firmware source not available). RAD rows come in
near-pairs and repeat remote fields, so they are not independent samples.

Update 2026-11-09 (item 4): owner decision "Sadece göreli ham" — RSSI/Noise are
used only as raw, relative values within one flight/radio; no dBm and no direct
B0–B1 comparison ([record](../reviews/OWNER_DECISION_20261109_MEASUREMENT_POLICY.md)).
`rssiToDbm` stays NOT_ESTABLISHED; radioDecoding stays PENDING for review.

## Validation

Source `1b8aaae`, Python 3.13.18: 91/91 OK (85 + 6 new). MATLAB **NOT RUN**.
Raw inputs: read-only copies; identities PASS (B0/B1 canonical, S1 SRC-019).

## Exact-head handoff — PENDING

* Student B: read S-d/S-e originals; record modem firmware/settings; rerun the
  91 tests and three commands; add sources to SOURCE_REGISTRY.
* Student A: judge whether the counter-segmentation rule and "raw only" status
  are physically correct; write the gate-3 decoding note in your own words.
* Owner: decide item 4 after the reviews.

## Sources

* [MAVLink RADIO_STATUS struct documentation](https://mkschreder.github.io/ninjaflight/struct____mavlink__radio__status__t.html)
* [ArduPilot — SiK Radio Advanced Configuration](https://ardupilot.org/plane/docs/common-3dr-radio-advanced-configuration-and-technical-information.html)
* [RFD900x DataSheet V1.2](https://files.rfdesign.com.au/Files/documents/RFD900x%20DataSheet%20V1.2.pdf)
* [RFD900x Peer-to-peer User Manual V1.1](https://files.rfdesign.com.au/Files/documents/RFD900x%20Peer-to-peer%20User%20Manual%20V1.1.pdf)
* [ArduPilot Plane log messages (DSF)](https://autotest.ardupilot.org/LogMessages/Plane/LogMessages.html)
* In repository: SRC-024 `literature/rf/RFD900x-Peer-to-peer-V3.X-User-Manual-V1.4.pdf`, SRC-006 `literature/rf/RFDesign_X-Series_Datasheet_v2.0.pdf`
