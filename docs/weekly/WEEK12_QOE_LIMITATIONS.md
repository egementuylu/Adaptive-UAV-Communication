# W12-6: codec/source inventory and QoE limitations

Status: 2026-11-24, AI-authored (Claude) on the owner's instruction; human
review NOT RECORDED. Result: **perceptual QoE NOT RUN**. WEEK12_PLAN
criterion 7 is met by stating this explicitly; no QoE claim is made anywhere
in Week12. Physical evidence stays in
[#109](https://github.com/egementuylu/Adaptive-UAV-Communication/issues/109).

## What exists

| Item | Status | Source |
| --- | --- | --- |
| Competition pipeline: 1280x720, 30 fps, H.264, target 3 Mbit/s, I-frame period 15, MPEG-TS, UDP multicast | USER_RECORDED configuration | [baseline](../video/COMPETITION_VIDEO_BASELINE.md), P-001..P-006 |
| Server playback requirement: decodable by VLC or FFplay | USER_RECORDED field knowledge | same |
| Short aircraft clip `testvideo.h264` | decodes with FFmpeg; header nominal 30 fps; capture cadence unverified | [physical inputs](../video/WEEK11_PHYSICAL_INPUTS.md) |
| Radio settings (LiteBeam 15 dBm / Bullet 21 dBm, 5735 MHz, 10 MHz) | USER_RECORDED, not calibrated | same |

## What is missing for a QoE result

1. **Encoder platform.** The pipeline uses a Raspberry Pi encoder
   (`libcamerasrc`, `v4l2h264enc`); the KTR describes Jetson Orin NX with
   Arducam. Which one flew decides whether the bitrate can be changed while
   streaming and how rate control behaves ([assessment](../video/VIDEO_LINK_ASSESSMENT.md)).
2. **Actual encoded bitrate.** 3 Mbit/s is a target; no measured encoded
   bitrate, rate-control mode or per-frame size record exists.
3. **Reference/received pair.** No paired source and received stream, so no
   PSNR, SSIM or VMAF, and no frame-loss count.
4. **Transport counters.** No sender/receiver byte or packet counters, so the
   W12-4 "dropped wire bits" cannot be mapped to lost packets or frames.
5. **Server playback test.** VLC/FFplay playability at the competition server
   after a bitrate change has not been tested.

## What W12-4 can and cannot say

W12-4 reports service-level quantities only: offered and delivered payload,
dropped wire bits, queue backlog, bitrate switches and recovery time. It does
not say which policy gives better video. In particular a dropped bit in the
fixed policy and a lower bitrate in the adaptive policy have different, and
here unquantified, effects on picture quality. The comparison table must not
be read as a QoE ranking.

## Minimum capture plan (for #109, not run)

On the bench, with the encoder that actually flew: encode the same 720p30
source at 0.5, 1, 2 and 3 Mbit/s (GOP 15) and record the encoder name and
version; stream each through the LiteBeam/Bullet pair while logging sender
and receiver packet counters with synchronized clocks; save source and
received streams; compute PSNR/SSIM in MATLAB; check VLC/FFplay playback
after a mid-stream bitrate change. Keep one session for fitting and one held
out for validation.

Update 2026-11-26: the tools and step-by-step procedure for this plan are in
[BENCH_CAPTURE_PROCEDURE.md](../video/BENCH_CAPTURE_PROCEDURE.md) (tested on
synthetic streams, not yet run on the hardware).
