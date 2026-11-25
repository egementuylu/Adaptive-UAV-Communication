# W13: telemetry → tracker → video interaction (SIMULATED)

Status: DEFINITIONS AND HAND VALUES FROZEN BEFORE SCORING, 2026-11-24;
RESULTS APPENDED 2026-11-25 from the archived pack. AI-authored (Claude) under the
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

Run 2026-11-24 22:51 → 2026-11-25 00:44 (6751 s), MATLAB R2024b, source
`f673ef8` (tree `c998c0f`), 120 cells × 200 runs = 24 000 runs. Pack:
[evidence/week13-interaction-20261124](../../evidence/week13-interaction-20261124)
(runs, cells, tracks with log and table SHA-256, experiment.json, manifest).
Every value SIMULATED.

Independent audit (`python scripts/week13_mc_audit.py <pack>`): PASS. All
24 000 runs' drawn inputs regenerate exactly from their seeds in numpy
(first draw: beamwidth 11.7394917°), every cell statistic recomputes from
`runs.csv`, coverage and invariants hold, commit-tree identity matches,
manifest verified. The tables below are the output of
`python scripts/week13_result_tables.py` on the same pack.

### Deviations recorded during the run (no result had been seen)

1. **Window start on a stored sample (`f673ef8`).** The first full run
   (`6829e44`) stopped at its fourth window after ~1 h 45 min without
   writing anything: the closest-pass rule moves B1's window to end at the
   track end, 653.360314 s is not a sample time, starting at the next sample
   left 119.999936 s and the coverage check refused it. The start is now the
   last sample at or before the rule's start, and all windows are checked
   before the first run. Effect: B0 closest pass starts at 162.380 s
   (was 162.580 s); **B1's closest-pass window is now the same 120 s as its
   max-rate window (653.160 s)**, because B1's closest pass lies inside the
   landing approach where the azimuth rate also peaks. The two B1 rows are
   therefore two independent 200-run replicates of one window (different
   seeds); their differences are Monte Carlo noise.
2. **Audit tolerance for standard errors.** A constant metric (delivered
   payload, 3.6·10⁸ bit in every run) gives MATLAB a batch-mean SE of
   ~2·10⁻⁸ bit and Python 0. The SE comparison now uses the metric's own size
   as the rounding floor (test added); all other comparisons unchanged.
3. Before the full run, a 1-run-per-cell smoke export of the same source
   (123 s) passed the same audit (SE convention aside), so the full run's
   inputs and export path were exercised end to end first.

### Hand values against the run

Received power at the farthest B1 point (921 m) is −61.9 dBm on boresight
and −91.9 dBm at the 30 dB attenuation cap, still above the QPSK ½ threshold
(−95 − 3 + 2 = −96 dBm worst case). QPSK ½ gives at least 0.5 × 13 =
6.5 Mbit/s, above the 3.6 Mbit/s wire rate of 3 Mbit/s video. So under the
ASSUMED 30 dB cap the video link cannot starve in these windows; the run
confirms it (below).

#### Outage at the peak azimuth rate (worst case)

| Window | D [s] | hold P95 loss / below-top | cv | kalman |
| --- | --- | --- | --- | --- |
| B0_maxRate | 0 | 9.8 dB / 0.0 s | 7.6 dB / 0.0 s | 5.3 dB / 0.0 s |
| B0_maxRate | 1 | 10.8 dB / 0.8 s | 8.3 dB / 0.3 s | 4.9 dB / 0.0 s |
| B0_maxRate | 2 | 12.4 dB / 2.3 s | 8.9 dB / 0.6 s | 4.9 dB / 0.0 s |
| B0_maxRate | 5 | 30.0 dB / 7.8 s | 16.3 dB / 3.5 s | 5.6 dB / 0.2 s |
| B0_maxRate | 10 | 30.0 dB / 15.2 s | 27.5 dB / 9.1 s | 24.8 dB / 6.0 s |
| B0_closestPass | 0 | 30.0 dB / 0.1 s | 30.0 dB / 0.2 s | 28.3 dB / 0.0 s |
| B0_closestPass | 1 | 30.0 dB / 0.1 s | 30.0 dB / 0.3 s | 28.4 dB / 0.0 s |
| B0_closestPass | 2 | 30.0 dB / 0.1 s | 30.0 dB / 0.3 s | 29.2 dB / 0.0 s |
| B0_closestPass | 5 | 30.0 dB / 0.1 s | 30.0 dB / 0.2 s | 27.8 dB / 0.0 s |
| B0_closestPass | 10 | 30.0 dB / 0.1 s | 30.0 dB / 0.2 s | 30.0 dB / 0.0 s |
| B1_maxRate | 0 | 3.6 dB / 0.0 s | 2.9 dB / 0.0 s | 2.2 dB / 0.0 s |
| B1_maxRate | 1 | 3.5 dB / 0.0 s | 3.0 dB / 0.0 s | 2.1 dB / 0.0 s |
| B1_maxRate | 2 | 3.8 dB / 0.0 s | 2.9 dB / 0.0 s | 2.2 dB / 0.0 s |
| B1_maxRate | 5 | 3.5 dB / 0.0 s | 2.9 dB / 0.0 s | 2.1 dB / 0.0 s |
| B1_maxRate | 10 | 27.8 dB / 0.0 s | 24.7 dB / 0.1 s | 2.4 dB / 0.0 s |
| B1_closestPass | 0 | 3.4 dB / 0.0 s | 2.7 dB / 0.0 s | 2.2 dB / 0.0 s |
| B1_closestPass | 1 | 3.7 dB / 0.0 s | 2.9 dB / 0.0 s | 2.1 dB / 0.0 s |
| B1_closestPass | 2 | 3.5 dB / 0.0 s | 2.8 dB / 0.0 s | 2.2 dB / 0.0 s |
| B1_closestPass | 5 | 3.5 dB / 0.0 s | 2.8 dB / 0.0 s | 2.1 dB / 0.0 s |
| B1_closestPass | 10 | 27.2 dB / 0.0 s | 24.5 dB / 0.1 s | 2.3 dB / 0.0 s |

#### Outage at a random time

| Window | D [s] | hold P95 loss / below-top | cv | kalman |
| --- | --- | --- | --- | --- |
| B0_maxRate | 0 | 9.6 dB / 0.0 s | 8.2 dB / 0.0 s | 5.0 dB / 0.0 s |
| B0_maxRate | 1 | 9.9 dB / 0.1 s | 8.1 dB / 0.0 s | 4.6 dB / 0.0 s |
| B0_maxRate | 2 | 10.8 dB / 0.8 s | 8.4 dB / 0.3 s | 5.0 dB / 0.0 s |
| B0_maxRate | 5 | 19.0 dB / 4.9 s | 12.0 dB / 2.1 s | 5.8 dB / 0.5 s |
| B0_maxRate | 10 | 30.0 dB / 11.8 s | 24.3 dB / 6.6 s | 17.6 dB / 4.2 s |
| B0_closestPass | 0 | 30.0 dB / 0.1 s | 30.0 dB / 0.2 s | 28.5 dB / 0.0 s |
| B0_closestPass | 1 | 30.0 dB / 0.2 s | 30.0 dB / 0.2 s | 28.7 dB / 0.0 s |
| B0_closestPass | 2 | 30.0 dB / 0.4 s | 30.0 dB / 0.4 s | 28.6 dB / 0.0 s |
| B0_closestPass | 5 | 30.0 dB / 2.5 s | 30.0 dB / 1.7 s | 28.7 dB / 0.6 s |
| B0_closestPass | 10 | 30.0 dB / 7.2 s | 30.0 dB / 5.3 s | 29.5 dB / 3.5 s |
| B1_maxRate | 0 | 3.7 dB / 0.0 s | 3.0 dB / 0.0 s | 2.2 dB / 0.0 s |
| B1_maxRate | 1 | 3.7 dB / 0.0 s | 3.2 dB / 0.0 s | 2.2 dB / 0.0 s |
| B1_maxRate | 2 | 3.8 dB / 0.0 s | 3.6 dB / 0.0 s | 2.2 dB / 0.0 s |
| B1_maxRate | 5 | 6.0 dB / 0.1 s | 7.8 dB / 0.5 s | 2.3 dB / 0.0 s |
| B1_maxRate | 10 | 13.5 dB / 1.8 s | 15.9 dB / 2.6 s | 3.9 dB / 0.1 s |
| B1_closestPass | 0 | 3.6 dB / 0.0 s | 2.9 dB / 0.0 s | 2.0 dB / 0.0 s |
| B1_closestPass | 1 | 3.7 dB / 0.0 s | 3.1 dB / 0.0 s | 2.2 dB / 0.0 s |
| B1_closestPass | 2 | 4.0 dB / 0.0 s | 3.5 dB / 0.0 s | 2.3 dB / 0.0 s |
| B1_closestPass | 5 | 5.9 dB / 0.1 s | 8.2 dB / 0.6 s | 2.3 dB / 0.0 s |
| B1_closestPass | 10 | 13.3 dB / 2.0 s | 15.4 dB / 2.5 s | 3.6 dB / 0.1 s |

#### Whole-pack checks

- timeVideoOut_s: 0
- droppedFixed_bits: 0
- droppedAdaptive_bits: 0
- minDeliveredFixed_bits: 3.6e+08
- maxAdaptiveMinusFixed_bits: 1.01328e-06
- maxTelemetryLossP95_dB: 30

#### Sensitivity (rank correlation with mean video loss)

| Input | cells | median ρ | min | max |
| --- | --- | --- | --- | --- |
| beamwidth_deg | 120 | -0.63 | -0.79 | -0.31 |
| mountOffsetAz_deg | 120 | -0.01 | -0.72 | 0.77 |
| mountOffsetEl_deg | 120 | -0.02 | -0.28 | 0.19 |
| noiseSigma_m | 120 | 0.07 | -0.14 | 0.52 |
| observationLatency_s | 120 | 0.09 | -0.19 | 0.42 |
| commandLatency_s | 120 | 0.28 | -0.05 | 0.50 |
| macEfficiency | 120 | 0.01 | -0.17 | 0.19 |
| sensitivityTolerance_dB | 120 | -0.01 | -0.20 | 0.20 |
| outageStart_s | 102 | -0.00 | -0.31 | 0.33 |

Cell values are means over 200 runs. "P95 loss" = the run's 95 % video
pointing attenuation; "below-top" = seconds of the 120 s window with capacity
below the top modulation step. Largest batch standard errors: 0.9 dB for the
P95 loss and 0.33 s for below-top time; differences smaller than about twice
these are not resolved.

### Findings

1. **Video payload was never at risk in these windows.** In all 24 000 runs
   the capacity never reached 0, neither policy dropped a bit, and both
   delivered the full 3.6·10⁸ bit (3 Mbit/s × 120 s). The adaptive policy and
   the fixed stream were identical (difference ≤ 10⁻⁶ bit). This is a
   consequence of the short ranges (≤ 921 m) and the **ASSUMED 30 dB cap**,
   not a property of the policy: the Week12 adaptation was not exercised. A
   deeper null (no cap) or longer ranges would be needed to test it.
2. **Pointing loss and modulation do depend on the outage and the
   predictor.** In the fast B0 window with the outage at the peak rate,
   hold reaches the 30 dB cap at D = 5 s and spends 7.8 s (D = 5) and
   15.2 s (D = 10) below the top modulation; Kalman keeps the P95 loss at
   5.6 dB up to D = 5 s and spends 6.0 s below top at D = 10 s. In the B1
   window with the outage at the peak, hold and CV only break at D = 10 s.
3. **Kalman was never worse than hold or CV**, in all 120 cells, on mean
   loss, P95 loss and time below top. Constant velocity, fed by two noisy
   5 Hz fixes, had a lower mean loss than hold everywhere, but a higher P95
   loss in B1 at D = 5–10 s with a random start and more time below top in
   18 cells (mostly B0's close pass): its occasional large errors are what
   the hand value (~10 m/s velocity noise) predicts.
4. **The close pass is tracker-limited, not telemetry-limited.** In B0's
   closest-pass window (range down to 22 m) the P95 loss sits at the cap for
   every predictor even with no outage: the line of sight turns faster than
   the 20°/s pan. Link quality stays at the top step anyway, because the
   range is short. An outage only adds time below top at D ≥ 5 s with a
   random start.
5. **Sensitivity.** Inside each cell, the LiteBeam beamwidth has the
   strongest rank correlation with the mean video loss (median ρ −0.63,
   always negative: narrower beam, more loss), then command latency
   (+0.28). Mount offsets change sign between cells (they help or hurt
   depending on the lag direction); noise, observation latency, MAC
   efficiency and sensitivity tolerance are near 0 for loss. Example: B0 fast
   window, D = 5 s, Kalman, peak start: mean loss 4.0 / 2.6 / 2.0 dB for
   beamwidth 9–11° / 11–13° / 13–15°.
6. **The telemetry Yagi is not immune.** With 60° × 50° it stays below ~1 dB
   in most cells, but its P95 loss reaches the 30 dB cap in the worst runs
   (CV or hold at D = 10 s in B0). The model treats the outage as given; in
   reality such a loss could prolong the outage (feedback not modelled).

### Limitations

- Attenuation shape `12·(error/θ)²` and the 30 dB cap are ASSUMED; finding 1
  depends directly on the cap.
- Two logs, four windows (three distinct); ground station ASSUMED at the
  arming point; no multipath, interference or terrain; telemetry outage
  imposed, not caused by the link.
- MAC efficiency and the 10 MHz PHY rates are ASSUMED/LITERATURE; RFD900x and
  the LiteBeam are not measured (approved measurements 0).
- 200 runs per cell (planned ≥ 1000); batch SEs above.
