# 5 GHz video link — architecture and parameter assessment (Student B)

Status: ASSESSMENT ONLY, 2026-11-06. AI-assisted (Claude); owner Student B.
Human cross-review by Student A: **pending**. No parameter registry values are changed here;
nothing below is a measurement of the video link.

## 1. Architecture check
The intended chain `5 GHz link metrics -> LQE_V -> C_5G estimate -> video budget -> encoder bitrate`
(D-017) is consistent with the recorded hardware: the video link is a physically separate
5 GHz airMAX link, independent from the 868/900 MHz telemetry and the 2.4 GHz RC link
(SRC-005 §3.3.4, §6.1). Bitrate-first adaptation remains the right first increment.

## 2. Hardware identity (now resolved from existing sources)
| Item | Value | Provenance / source |
|---|---|---|
| UAV radio | **B-DB-AC** (Bullet AC, not BulletAC-IP67) | USER_RECORDED, SRC-005 p.19 |
| Ground radio/antenna | **LBE-5AC-GEN2**, 23 dBi (not LBE-5AC-LR, 26 dBi) | USER_RECORDED, SRC-005 p.19; SRC-010 shows 23 dBi |
| Ground settings | PtP, 10 MHz, 5735 MHz, TX 15 dBm, auto-adjust distance ON (0.6 km), frame duration "Flexible (legacy)", WPA2 | USER_RECORDED, SRC-010 (screenshot 26.08.2026) |
| Onboard computer / camera | Jetson Orin NX 16 GB + Arducam B0429 (MIPI CSI-2) | USER_RECORDED, SRC-005 |
| Bullet placement | "maximum distance" from telemetry/RC antennas on the airframe | USER_RECORDED, SRC-005 p.22 (qualitative) |

## 3. Datasheet values and why they cannot yet be used as receiver thresholds
SRC-012 (B-DB-AC): average TX 22 dBm (BPSK 1/2 … 64QAM 2/3) down to 18 dBm (256QAM),
RX sensitivity −93 … −62 dBm, ±2 dB. SRC-013 (LBE-5AC-Gen2): TX 25 … 21 dBm,
RX sensitivity −96 … −65 dBm, ±2 dB.
- **Channel width is not stated** for either sensitivity table; the link used 10 MHz.
- The **B-DB-AC table does not state the band** (the device is dual-band 2.4/5 GHz).
- airMAX is proprietary; the MCS mapping, rate adaptation and MAC are not standard 802.11 (rule 9).

Decision proposal: keep `receiverThreshold_dBm` **unavailable** for the 5 GHz scenarios until a
10 MHz, 5 GHz threshold is source-verified or measured. Margin stays NaN, consistent with PR #24's API.

## 4. Still unknown (blocking a hardware-specific video budget)
1. **Bullet TX power setting at competition** — not in SRC-005 or SRC-010 (the Bullet tab is open
   in the screenshot but not shown). Request: Bullet wireless-page screenshot or airOS `.cfg` backups of both radios.
2. **UAV 5 GHz antenna** actually mounted on the Bullet (SRC-016 Molex lists 3.6 dBi *peak* @ 5 GHz,
   no pattern; SRC-016 notes "use only if this antenna" is confirmed) and the pigtail/connector loss (SRC-017: loss must not be assumed zero).
3. **Encoder platform conflict:** SRC-011 pipeline uses a Raspberry Pi (`libcamerasrc`, `v4l2h264enc`),
   SRC-005 describes Jetson Orin NX + Arducam. Which one produced the competition stream determines which
   encoder controls (runtime bitrate change, rate-control mode) are actually available.
4. **Actual bitrate:** 3 Mbps is the encoder *target* (P-003). Rate-control mode, actual encoded bitrate and
   MPEG-TS/UDP/IP overhead were not measured.
5. **Multicast over the airMAX bridge** (UDP 235.10.10.10): behaviour/settings TO_BE_VERIFIED.
6. **Country mode "Licensed"** (SRC-010): regional power limits are not enforced by the radio in this mode.
   The project must not claim regulatory EIRP compliance; legality needs separate verification.
7. **No video recordings** in `data/raw/video/`; no measured throughput, latency, jitter or loss for the 5 GHz link.

## 5. Illustrative order-of-magnitude check (not a model input)
DERIVED from DATASHEET + ASSUMED values, ideal free space, no feed/pointing/airframe/interference losses:
B-DB-AC 22 dBm (DATASHEET, low MCS) + 3.6 dBi (SRC-016 peak, ASSUMED to be the mounted antenna) + 23 dBi (LBE)
− FSPL(917 m, 5735 MHz) ≈ 106.9 dB → Prx ≈ −58 dBm. At the measured B1 range envelope, free-space received power
is therefore unlikely to be the dominant limitation; antenna orientation/pattern, shadowing and interference are the
more plausible limits. This is a hypothesis for the tracker/LQE study, **not a result**.

## 6. Proposed next video increments (Student B)
1. Rate–distortion data: encode a real flight/camera clip (preferred) or a documented public clip at fixed
   bitrates (e.g. 0.5–6 Mbps, 720p30, GOP 15) with a recorded encoder/version; compute PSNR/SSIM in MATLAB.
2. Simple capacity-driven network model (queue + loss when bitrate > capacity), synthetic capacity traces first,
   clearly labelled ASSUMED until 5 GHz link metrics exist.
3. Fixed 3 Mbps vs bitrate-first policy (fast decrease / slow recovery), with unit tests.
