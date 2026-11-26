# Old system video pipeline, November 2026 set-up (owner guide v2)

2026-11-26. Recorded by Claude (AI) from the owner's guide *GÖKÇEN
Haberleşme ve Görüntü Sistemi, Kurulum, Kullanım ve Sorun Giderme Rehberi*,
version 2.0 of 19.11.2026 (SRC-053, registered by hash; the document itself
is not committed because it holds team members' names and network details). Everything below is
**USER_RECORDED** configuration, not a measurement. Approved measurements stay 0.

## Chain

```
Arducam B0429 (AR0234) -> Raspberry Pi 4: ISP + hardware H.264 encoder
  -> MPEG-TS (mpegtsmux alignment=7, 1316-byte datagrams) -> UDP multicast 235.10.10.10:10029
  -> Ethernet -> Jetson Orin NX: Linux bridge br0 (STP and IGMP snooping off), QR reader
  -> Bullet AC (air, bridge mode) ~ 5735 MHz, 10 MHz channel ~ LiteBeam 5AC (ground, bridge mode)
  -> ground PC (Windows): GStreamer udpsrc ! tsdemux ! h264parse ! d3d11h264dec ! d3d11videosink sync=false
```

All devices sit in one bridged drone network; the two radios carry it like
one LAN. The Jetson also sends a second, optional stream: the QR reader's
annotated picture.

**Owner clarification, 2026-11-26:** the video stream is sent by the
Raspberry Pi, not by the Jetson. In the competition the Pi streamed straight
to the Bullet AC and the Jetson was not in the video path. In the November
2026 set-up of the guide, the Pi's packets only pass through the Jetson's
network bridge on their way to the Bullet (layer 2; the Jetson neither
encodes nor re-sends the main stream).

## Recorded parameters

| ID | Item | Value | Note |
|---|---|---|---|
| P-205 | Encoder platform | Raspberry Pi 4 hardware H.264 (ISP + encoder); camera Arducam B0429, AR0234 sensor | Answers #109's encoder question for this set-up: the **Pi** encodes; the Jetson only bridges and reads QR codes |
| P-206 | Resolution | 1920 × 1080 | Pi 4 hardware encoder limit 1080p30 |
| P-207 | Frame rate | 30 fps | |
| P-208 | Target bitrate | 4 000 000 bit/s | "3–4 Mbps in the field depending on the link" |
| P-209 | Intra period | 30 frames | one full frame per second at 30 fps (DERIVED) |
| P-210 | TS alignment | 7 TS packets per datagram (1316 bytes) | so one lost datagram does not take a whole frame |
| P-211 | Sensor mode | 1920:1200:10:P (full sensor) | the 1080p crop mode caused camera time-outs |
| P-212 | QR debug stream (Jetson) | 960 × 540, 20 fps, 2.5 Mbit/s, GOP 5, `nvv4l2h264enc`, 235.10.10.11:10030 | optional; both streams together use about 6.5 Mbit/s of the link |
| P-213 | Link capacity seen on the bench | 32 Mbit/s, signal −48 / −51 dBm, 8x / 256QAM | vendor UI figure in the lab, **not** a goodput measurement |

## How it differs from the competition baseline

| Item | Competition baseline (P-001..P-006, SRC-011) | November 2026 set-up (this file) |
|---|---|---|
| Resolution | 1280 × 720 | 1920 × 1080 |
| Target bitrate | 3 Mbit/s | 4 Mbit/s (3–4 in the field) |
| I-frame period | 15 | 30 |
| Capture | `libcamerasrc` (GStreamer) | rpicam with sensor mode 1920:1200:10:P (service `gokcen-yayin`) |
| TS alignment | not set | 7 |
| Path on the UAV | Pi → Bullet (no Jetson in the video path, owner 2026-11-26) | Pi → Jetson network bridge → Bullet (the Pi still sends the stream) |
| Second stream | none | QR debug, 2.5 Mbit/s (optional) |

Both are USER_RECORDED and both are kept; neither replaces the other. The
twin and every week's results use the **competition baseline** (720p,
3 Mbit/s). Changing the twin's video inputs to the November set-up would be
a model change and needs a change proposal.

## Consequences recorded here, not acted on

- **Link load.** The November main stream at 4 Mbit/s plus the QR stream at 2.5 Mbit/s is about 6.5 Mbit/s, more than twice the competition baseline. The owner's guide already says the field test of both streams plus telemetry on the 10 MHz channel is still to do. This is #109's link-capacity question.
- **Bench kit.** `scripts/video_bench/sender.sh` now has a `SOURCE=rpicam` profile with these values, next to the default competition profile. Before a session, the sender copies the Pi's own `~/yayin.sh` into the session folder so the exact command that streams in the field is on record.
