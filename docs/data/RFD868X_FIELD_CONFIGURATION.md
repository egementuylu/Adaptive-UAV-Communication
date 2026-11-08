# RFD868x field configuration (historical telemetry, owner-supplied 2026-11-08)

Recorded by Claude (AI) from information the owner supplied in the Claude
session on 2026-11-08: one RFD Tools screenshot
([`rfd868x_rfdtools_settings_clean_flight.png`](rfd868x_rfdtools_settings_clean_flight.png),
SRC-026) and three answers. All values are **USER_RECORDED device settings**,
not measurements. Student B cross-check is PENDING. Nothing here applies to the
proposed RFD900x system.

## Owner statements (verbatim, Turkish)

| Question (Claude) | Owner answer |
| --- | --- |
| Which flights used the screenshot settings? | "temiz uçuş 10 tx power, yarışmada ise 868.5-869.0 MHz aralığı 30 tx power" |
| Which radio is "Local" (COM5)? | "Local = yer, Remote = uçak" |
| When were TX power 30 and SiK 3.57 on both radios set? | "tx power yarışmada kullanıldı. güncelleme de" |
| Mid-task messages | "tx power 30 a çekildi sonrasında haberin olsun." / "firmware de ikisinin 3.57 yapıldı." |

Reading used here: the screenshot shows the clean-flight configuration
(`00000030.BIN`, B0); before the competition flight (`00000143.BIN`, B1) TX power
was raised to 30, the band was moved to 868.5–869.0 MHz and both radios were
updated to SiK 3.57. The screenshot capture date was not recorded. **The owner
should confirm this reading.**

## Settings per flight

| Setting (RFD Tools / SiK register) | B0 clean flight | B1 competition flight | Registry |
| --- | --- | --- | --- |
| Firmware, ground (Local) | RFD SiK 3.56 on RFD868x2 | RFD SiK 3.57 | P-035 / P-046 |
| Firmware, air (Remote) | RFD SiK 3.57 on RFD868x2 | RFD SiK 3.57 | P-036 / P-046 |
| Tx Power (S4, dBm per SRC-024) | 10 | 30 | P-007 / P-008 (existing, consistent) |
| Min / Max Freq (S8/S9) | 867500 / 868000 kHz | 868500 / 869000 kHz | P-038, P-039 / P-047, P-048 |
| # of Channels (S10) | 1 | not stated | P-040 |
| Air Speed (S2) | 200 (200 kbit/s per SRC-024) | not stated | P-037 |
| ECC (S5) | off | not stated | P-041 |
| Mavlink (S6) | On | not stated | P-042 |
| RSSI in dBm (RFD Tools option) | off | not stated | P-043 |
| Antenna Mode (S20) | "Ant1&2" | not stated | P-044 |
| Baud (S1) | 57 (57600 bit/s) | not stated | P-045 |

Other screenshot values, both ends, B0 only: Format 63, Net ID 25, Duty Cycle
100, LBT Rssi 0, Op Resend off, RTS/CTS off, Max Window 131 ms, AES None, Air
Frame Length 120, Aux Baud 57600, Rate/FreqBand "Unused", Failsafe Frame Loss
50. Device ID field reads "DEVICE_ID_RFD900X2" while the version string says
"RFD868x2"; meaning TO_BE_VERIFIED. TARGET_RSSI (R0) is not visible, so
automatic power control during the flights is TO_BE_VERIFIED.

"Not stated" values for B1 are **not** assumed equal to B0.

## What this changes for radio decoding (Week 5 gate 3)

* Item 1 of the missing evidence in
  [WEEK05_RADIO_DECODING_EVIDENCE.md](../weekly/WEEK05_RADIO_DECODING_EVIDENCE.md)
  is now **partly supplied**: firmware versions for both flights, and the B0
  register settings. B1 register settings other than power, band and firmware
  are still missing.
* "RSSI in dBm" was off in B0, so the RAD RSSI/Noise values are in the firmware's
  native scale. No project source gives the dBm mapping of that scale for SiK
  3.56/3.57 on the RFD868x. `rssiToDbm` stays **NOT_ESTABLISHED**; radioDecoding
  stays **PENDING**.
* If RAD "local" is the vehicle modem (still TO_BE_VERIFIED), B0 RSSI/Noise
  come from the air radio (3.57) and RemRSSI/RemNoise from the ground radio
  (3.56). The two ends ran different firmware in B0.
* The bench reading in the screenshot is L/R RSSI 206/206, noise 62/44. The RAD
  maximum in the logs is also 206. This fits the "possible scale ceiling"
  hypothesis but does not prove it.
* B0 and B1 differ in TX power (10 vs 30), band and ground firmware, so their raw
  RSSI levels cannot be compared directly.

## Conflicts flagged (not resolved)

1. **Competition band.** The RFD X-series datasheet v2.0 (SRC-006, p. 31) lists
   the unlocked RFD868x band as 865–868 MHz. The SiK manual v1.4 (SRC-024,
   Table 4-3) allows MIN/MAX_FREQ between 865000 and 870000 kHz on 868 modems.
   The stated competition band 868.5–869.0 MHz lies outside the first and inside
   the second. Regulatory fit was not assessed.
2. **KTR RSSI conversion.** The team report (SRC-005, section 8.1.1, Table 9, p. 23)
   gives a dBm column that equals `RSSI/1.9 − 127`, the Si1000 formula, within
   0.05 dB in all 18 values. Its SNR column equals `(RSSI − noise)/1.9` within
   0.08 dB (DERIVED check by Claude). That formula is documented for Si1000-based
   SiK radios (S-c in the radio decoding evidence). Whether it applies to the
   RFD868x on SiK 3.56/3.57 is TO_BE_VERIFIED. The KTR table therefore cannot be
   used as an established RSSI→dBm calibration. Its measurement conditions were
   not re-derived (SRC-005 note).

## Installation (owner answers, 2026-11-08 23:19)

Verbatim: "uçakta serial1e bağlı." / "iki uçuşta da yerden 1 metre yukarda olup
uçağa doğru yöneltilmiştir ve rfd868x içinden çıkan küçük düz antenler
kullanılmıştır." / RFD RSSI statement or ATI7 output: "yok".

| Item | Value (both flights) | Class | Registry |
| --- | --- | --- | --- |
| Air modem autopilot port | SERIAL1 | USER_RECORDED | P-049 |
| Ground antenna height | about 1 m above ground | ASSUMED (owner estimate from memory, 23:29) | P-050 |
| Ground antenna type | small straight antennas supplied with the RFD868x | USER_RECORDED | P-051 |
| Ground antenna pointing | "pointed toward the aircraft" | USER_RECORDED | P-052 |

Notes and limits:

* **Antenna model and gain are not established.** RFD's datasheet (SRC-006
  section 8.3, p. 25) lists a straight 2 dBi quarter-wave monopole and a 3 dBi
  half-wave dipole among its antennas. It does not say which one ships with the
  modem. Which antenna was used, and therefore its gain, is TO_BE_VERIFIED. The
  datasheet also says the monopole needs "a suitably sized ground plane" for its
  rated performance, so the rated gain need not hold as installed.
* "Pointed toward the aircraft" does not say whether the antennas were fixed or
  moved by hand, or whether they were vertical, horizontal or 90° apart (the
  modem ran in diversity mode "Ant1&2"). These details are TO_BE_VERIFIED.
* Aircraft-side antennas (type, mounting, orientation) were not stated.
* RFD RSSI scale statement: none available (owner). `rssiToDbm` stays
  NOT_ESTABLISHED.
* A height of about 1 m is low compared with typical first-Fresnel-zone radii
  at 868 MHz over hundreds of metres. Whether ground reflection must be modelled
  is a question for the gate 1 human review. It is not decided here.

## Still missing

* Ground antenna position: owner gave "1 m south of take-off" (B0) and "10 m
  south of take-off" (B1), no lat/lon (P-053/P-054). Which log record is the
  take-off point, and true vs magnetic south, are open; see
  [ground-antenna reference](../weekly/WEEK05_GROUND_ANTENNA_REFERENCE.md).
* Exact ground antenna model/gain and orientation; aircraft antennas.
* What was on SERIAL5 (MAVLink1) and whether USB was connected in flight.
* B1 settings other than power, band and firmware (screenshot or ATI/ATI5
  output if still available).
* Student B cross-check of SRC-026 against P-035…P-048.

Status unchanged: readiness `linkConfiguration`, `radioDecoding` and
`antennaGeometry` remain PENDING; approved measurements 0; fitting not
authorized; no RFD868x→RFD900x transfer.
