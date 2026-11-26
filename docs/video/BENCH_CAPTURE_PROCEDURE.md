# Video bench capture procedure (issue #109)

2026-11-26. Written by Claude (AI) on the owner's request to work on all open
issues. Status: **tools written and tested on synthetic streams; NOT RUN on
the real hardware.** Approved measurements stay **0** until the owner admits
a session (step 6).

Issue #109 cannot be closed by simulation. It needs real numbers for:
- what the encoder really produces at each target bitrate;
- the camera's real frame cadence;
- loss over the 5 GHz link;
- whether the received stream still decodes, as the competition server
  must play it in VLC/FFplay;
- the picture quality after loss.

This procedure gets all of them in one bench session with the encoder that
flew.

## What is measured, and what is not

| Quantity | How | File |
|---|---|---|
| Encoded video bitrate per target (mean, P95, max per 1 s) | H.264 packet sizes in the stream that was sent | `sender/ref_<run>.ts` |
| Capture cadence (frame interval mean/max, late frames) | Frame timestamps in the sent stream | same |
| GOP | Frames between key frames | same |
| TS packet loss (exact) | Sent minus received 188-byte packets: both files are raw TS. Continuity-counter gaps are a cross-check. | `receiver/recv.ts` |
| Arrival pauses, TS goodput per second | Datagram arrival times on the ground PC | `receiver/arrivals.csv` |
| Decodability | FFmpeg decode errors on the received stream | analysis |
| Frame loss, PSNR, SSIM | Every sent frame against the picture a player would show at that time | analysis |
| Behaviour across a bitrate change | 3 → 1 Mbit/s with a sender restart, receiver recording throughout | `switch` run |
| **Not measured** | One-way delay (needs synchronised per-datagram send times); perceptual QoE (needs a viewing test) | — |

## Steps

1. **Set-up.**
   - Use the onboard computer and camera that flew. The owner's guide of 19.11.2026 ([OLD_SYSTEM_PIPELINE_20261119.md](OLD_SYSTEM_PIPELINE_20261119.md)) says the **Raspberry Pi 4 hardware encoder** makes the main stream and the Jetson only bridges and reads QR codes, so run the sender on the Pi.
   - Pick the profile:
     - `SOURCE=libcamerasrc` (default) is the competition baseline: 720p, I-frame 15.
     - `SOURCE=rpicam` is the November 2026 set-up: 1080p, intra 30, TS alignment 7.
     - Run one session per profile if both matter.
   - Stop the field stream first, because the camera opens only once: `sudo systemctl stop gokcen-yayin`. Start it again afterwards.
   - The sender copies `~/yayin.sh` into the session so the field command is on record.
   - On the first trial, check that `ffprobe sender/ref_*.ts` shows frame timestamps. The `rpicam` profile timestamps raw H.264 at the frame rate in GStreamer.
   - Link: Bullet AC → LiteBeam 5AC with the competition settings (5735 MHz, 10 MHz channel).
   - Ground PC with Python 3 and FFmpeg (`ffmpeg`, `ffprobe`, `ffplay` on PATH).
   - Write down the antenna distance and any attenuator. A bench is not a flight; the result is a property of this set-up.
   - Record nothing that gives a location.
2. **Receiver first** (ground PC):

   ```
   python scripts/video_bench/receive.py D:\bench\S1 --iface-ip <ground PC IP on the LiteBeam side>
   ```

3. **Sender** (onboard computer, same session name):

   ```
   SOURCE=rpicam ./scripts/video_bench/sender.sh ~/bench/S1 60 500000 1000000 2000000 3000000 4000000
   ```

   - It runs the chosen pipeline at each bitrate for 60 s, with a 3 s pause between runs, then the switch run.
   - A `tee` after `mpegtsmux` saves the exact sent stream; the network branch is unchanged.
   - While it runs, open `ffplay udp://235.10.10.10:10029` on a second ground machine and note whether it plays through the switch. This is the live VLC/FFplay check.
4. **Stop the receiver** with Ctrl+C after the sender prints "Sender finished".
5. **Analyse.**
   - Copy `sender/` next to `receiver/` in one session folder on the ground PC, then:

     ```
     python scripts/video_bench_analyse.py D:\bench\S1
     ```

   - Output: `analysis/summary.json` and `analysis/summary.csv`, one row per run.
   - The receiver file is split into runs at the pauses, so the two computers need no common clock.
6. **Admission (owner).**
   - Run two sessions on different days or set-ups: S1 for fitting, S2 held out for validation.
   - Commit only `summary.*`, `session.json`, `session.log`, `receiver.json` and SHA-256 hashes of the raw `.ts` files. The raw video stays outside git.
   - The owner then admits a session with a decision record. Only then are its numbers entered in `PARAMETER_REGISTRY.csv` as MEASURED (bench, encoder named) and used in the twin.
   - Until then every number is "MEASURED, NOT ADMITTED".

## What closes #109

All of the following:
- an admitted S1/S2 pair;
- the encoder platform named;
- the encoded bitrate and cadence at every target;
- loss and decode results over the real link;
- the live FFplay/VLC note across the bitrate change.

The twin's video capacity and queue inputs can then be checked against them under a change proposal.

## Tests

`scripts/test_video_bench.py` (runs with the Python suite; skipped without FFmpeg/libx264) uses synthetic H.264/MPEG-TS streams with known removed datagrams. It checks that:
- a lossless run gives 0 loss, 0 decode errors and identical frames, with a 33.33 ms frame interval and GOP 15;
- isolated drops are counted exactly (7 TS packets per datagram), by sent-minus-received and by the continuity counters;
- a 280-packet burst is counted exactly; the continuity-counter estimate can only undercount (it wraps every 16 packets);
- the switch run is joined whether the restart pause is shorter or longer than the split pause, and the muxer restart is not counted as loss.
