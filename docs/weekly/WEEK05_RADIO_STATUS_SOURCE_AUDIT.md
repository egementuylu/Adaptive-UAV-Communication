# Week 5 RADIO_STATUS source audit (RAD origin, TxBuf, timing) — 8 November 2026

Addresses item 3 of "Missing evidence" in
[WEEK05_RADIO_DECODING_EVIDENCE.md](WEEK05_RADIO_DECODING_EVIDENCE.md):
which end the RAD fields describe, what TxBuf means, and what RAD TimeUS is.
Author: Claude (AI). This is a source audit plus log facts, **not** a decoding:
no RSSI→dBm, no packet loss, no measurement approval. radioDecoding stays
PENDING. MATLAB NOT RUN.

## 1. Sources read (exact versions)

The logs name their autopilot builds: B0 `ArduPlane V4.6.3 (3fc7011a)`, B1 and S1
`ArduPlane V4.7.0-dev (bade6273)`. Both hashes were read in the ArduPilot
repository (SRC-027). The radio-status handler is byte-identical in both
versions.

| ID | Source | Finding | Class |
| --- | --- | --- | --- |
| A1 | SRC-027 `GCS_Common.cpp` `handle_radio_status` (4.6.3 l.862–912; bade6273 l.900–950) | Every `RADIO` or `RADIO_STATUS` packet received on **any** MAVLink channel is handled; if radio logging is enabled, `AP_Logger::Write_Radio(packet)` is called (l.910 / l.948). | LITERATURE (exact build) |
| A2 | SRC-027 `LogFile.cpp` `Write_Radio` (4.6.3 l.389; bade6273 l.394) | `time_us = AP_HAL::micros64()` at logging; all seven fields copied from the packet without scaling. **RAD TimeUS is the autopilot's receive/log time, not the radio's measurement time.** | LITERATURE |
| A3 | SRC-027 same handler (l.883–889 / l.921–927) | Stream rate is slowed when `txbuf < 20` or `< 50` and sped up when `> 90` or `> 95`: ArduPilot treats txbuf as **free space in percent**. | LITERATURE |
| A4 | SRC-027 `LogStructure.h` RAD metadata (4.6.3 l.929; bade6273 l.904) | Documents TxBuf as "number of bytes in radio ready to be sent". **Conflicts with A3 and with MAVLink** ("Remaining free buffer space in percent", S-b). | LITERATURE — conflict flagged |
| K1 | SRC-028 SiK `mavlink.c` `MAVLink_report` | The radio writes RADIO_STATUS to **its own serial port** (the device attached to it): `rssi`/`noise` = this radio's averages, `remrssi`/`remnoise` = values received from the other radio, `rxerrors`/`fixed` = this radio's counters, `txbuf = serial_read_space()`. Source system id `'3'`. | LITERATURE (design reference) |
| K2 | SRC-028 SiK `serial.c` `serial_read_space` | Returns free space of the radio's serial receive buffer (data from the attached device waiting to go on air) in percent. | LITERATURE (design reference) |

Applicability limit: the open SiK repository supports Si1000/Si1060-family boards
(RFD900/900a/900p/900u), not RFD900x/RFD868x. RFD SiK 3.56/3.57 is RFDesign
firmware whose source was not available here. K1/K2 describe the SiK design, not
proven RFD868x behaviour: **TO_BE_VERIFIED**.

## 2. Log facts (MEASURED fields, DERIVED counts; `evidence/week05-radio-status-source-audit-20261108/`)

| | B0 | B1 | S1 (secondary) |
| --- | --- | --- | --- |
| MAVLink ports in PARM (SERIALn_PROTOCOL 1/2) | SERIAL0 (2), SERIAL1 (2), SERIAL5 (1) | same | same |
| RAD records (post-recovery) | 856 (493) | 1620 (0) | 995 (0) |
| TxBuf min / median / max | 86 / 99 / 100 | 92 / 97 / 100 | 93 / 99 / 100 |
| TxBuf < 50 (ArduPilot slow-down zone) | 0 | 0 | 0 |
| Near-pairs < 100 ms | 90 | 4 | 349 |
| … counters equal / remote fields equal / all fields equal | 90 / 90 / 0 | 4 / 3 / 0 | 300 / 310 / 0 |
| Consecutive RAD with RemRSSI and RemNoise unchanged | 371 / 855 | 485 / 1619 | 466 / 994 |
| Counter decreases | 0 | 2 (known reset, PR61) | 0 |

## 3. Interpretation (DERIVED, not proof)

* **Single counter source.** A second RADIO_STATUS source interleaved with the
  RFD868x would make RxErrors jump back and forth. Instead there are no
  decreases except the known B1 reset, and near-pair counters agree (B0 90/90,
  B1 4/4). This is consistent with one radio feeding RAD. It does not prove
  which serial port or device that is: three MAVLink ports exist.
* **Which end is "local".** With A1 and the SiK design K1, RSSI/Noise are the
  measurements of the radio attached to the autopilot (air modem) and
  RemRSSI/RemNoise those of the ground modem. For B0 that is air SiK 3.57 and
  ground SiK 3.56 (owner, SRC-026). The owner confirms the air modem is on
  SERIAL1 (P-049). Status stays **SUPPORTED, TO_BE_VERIFIED**: SERIAL5/USB use
  is unknown, and no RFD statement confirms that its firmware fills the fields
  like SiK.
* **TxBuf direction.** ArduPilot's executed code (A3) and MAVLink (S-b) agree:
  free space in percent; the ArduPilot log doc string (A4) disagrees. The logs
  stay in 86–100, never in the slow-down zone. Status: **free % at the
  ArduPilot consumer level (LITERATURE)**; what RFD's firmware puts in the field
  remains TO_BE_VERIFIED. The export keeps `txbuf_raw` unchanged.
* **Timing.** RAD TimeUS is the receive time (A2). Inter-arrival times are
  bimodal (mostly 0.1–0.3 s or 0.6–1.2 s), with near-pairs under 100 ms in all
  files. In a near-pair the counters and usually the remote fields are the same,
  while Noise and TxBuf differ. About 43 % (B0),
  30 % (B1) and 47 % (S1) of consecutive RAD rows repeat the remote fields.
  **RAD rows are not independent samples.** Their nominal 2–2.5 Hz rate must not
  be used as an effective sample rate for remote values. The cause of the pairs
  (report scheduling in RFD firmware, or a second path) is TO_BE_VERIFIED.

## 4. Open questions for the owner / Student B

1. Which port carries the RFD868x: **SERIAL1** (owner, 2026-11-08, P-049).
   Still open: what is connected to SERIAL5 (MAVLink1), and is USB (SERIAL0)
   connected in flight?
2. RFD statement (manual, support, or `ATI7`/`RTI7` output) on how RFD SiK
   3.5x fills RADIO_STATUS rssi/noise/txbuf with "RSSI in dBm" off: **none
   available** (owner). Stays open.
3. Student B: re-read A1–A4 at the two hashes and K1/K2, record the reviewed SHA.

## Validation

Python 3.13.18: 109/109 OK (106 + 3 new). 4/4 targeted mutants killed; two
survived first and got stronger tests. MATLAB **NOT RUN**. Raw inputs:
read-only copies, identities PASS.
