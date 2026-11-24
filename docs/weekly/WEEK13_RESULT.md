# W13: telemetry → tracker → video interaction (SIMULATED)

Status: DEFINITIONS AND HAND VALUES FROZEN BEFORE SCORING, 2026-11-24.
Results are appended only after the run. AI-authored (Claude) under the
accepted [CP W13 001](../architecture/CHANGE_PROPOSAL_W13_001.md); human review
NOT RECORDED. Approved RF measurements 0; real trajectories USER_RECORDED,
station position ASSUMED; every output SIMULATED.

## Pipeline (one run, `experiments/week13InteractionRun.m`)

1. Truth: the logged GPS track of a 120 s window, station-relative, linear
   between 5 Hz fixes, on a 0.1 s grid.
2. Telemetry: every fix is observed with Gaussian noise σ and latency L,
   except fixes inside the outage [start, start + D).
3. Prediction at 0.2 s decisions: hold, constant velocity (from the last two
   fixes) or Kalman (frozen Week09 parameters).
4. Common tracker (Week08 SLEW: 20°/s pan, 15°/s tilt, command latency,
   backlash) starts on the true line of sight and follows the predictions.
5. Both antennas ride the mount: video LiteBeam 23 dBi, HPBW θ (9–15°),
   mount offset ±2°; telemetry Yagi 6 dBi, 60°/50°. Attenuation
   12·(error/θ)², capped at 30 dB (ASSUMED shape).
6. Video received power = 21 − 2 + 3 + 23 − FSPL(5735 MHz) − attenuation [dBm];
   capacity = efficiency × PHY rate of the highest modulation whose
   threshold (datasheet − 3 dB + tolerance) is met; 0 below BPSK ½.
7. Video: fixed 3 Mbit/s and the Week12 adaptive policy fed by saturated 1 s
   probes of that capacity, both through the exact fluid queue.

## Hand values (checked by tests before the run)

| Quantity | Hand value |
| --- | --- |
| FSPL at 920 m (B1 max range), 5735 MHz | 106.9 dB |
| Received power at 920 m, on boresight | −61.9 dBm, ~10 dB above the top threshold (−72 dBm) |
| Pointing error that costs 10 dB on a 12° beam | 12·√(10/12) ≈ 11° |
| Same error on the telemetry Yagi (60°) | 12·(11/60)² ≈ 0.4 dB |
| Top capacity (256QAM ¾, efficiency 0.6) | 0.6 × 78 = 46.8 Mbit/s |
| Lowest non-zero capacity (BPSK ½) | 0.6 × 6.5 = 3.9 Mbit/s (just above the 3.6 Mbit/s wire rate of 3 Mbit/s video) |
| CV velocity noise from two fixes (σ 1.5 m, 0.2 s) | 1.5·√2 / 0.2 ≈ 10.6 m/s, ~100 m after 10 s |

## Definitions

- `videoPointingLossP95_dB`: nearest-rank 95 % of the video attenuation over
  the window (a short outage peak can stay above it; maxima are in the runs).
- `timeBelowTopModulation_s`, `timeVideoOut_s`: time with capacity below the
  top step, and with capacity 0.
- `deliveredFixed_bits`, `droppedFixed_bits` (and adaptive): payload served
  (wire bits / 1.2) and wire bits dropped by the 7.2 Mbit buffer.
- `maxPositionAge_s`: largest age of the newest usable fix at a decision.
- Cell statistics: mean, nearest-rank 5/50/95 %, and the standard error of
  the mean from 10 batch means.

## Results

Appended after the run.
