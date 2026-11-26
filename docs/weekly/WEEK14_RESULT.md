# W14: integrated digital twin, one command (SIMULATED)

> **Reading guide (added 2026-11-25).** This report has ten parts. The main
> body below is design V1 (8 scenarios). The [V2 appendix](#appendix-twin-v2-the-old-system-and-a-video-degradation-case-cp-w14-002)
> adds the old system and a video-degradation case (13 scenarios). The
> [V3 appendix](#appendix-twin-v3-a-realistic-hand-operator-for-the-old-system-cp-w14-003)
> adds a modelled hand operator (16 scenarios); V3 was the default until
> 2026-11-26. The
> [V4 appendix](#appendix-twin-v4-three-corrected-inputs-cp-twin-004-stage-1)
> corrects three inputs (CP TWIN 004 Stage 1). The
> [V5 appendix](#appendix-twin-v5-a-channel-beyond-free-space-cp-twin-004-stage-2a2c)
> adds two-ray ground reflection and Rician fading (Stage 2a–2c). The
> [V6 appendix](#appendix-twin-v6-a-closed-telemetry-loop-cp-twin-004-item-2d)
> lets the telemetry margin decide which position fixes arrive (item 2d). The
> [V7 appendix](#appendix-twin-v7-the-lqe-drives-the-video-bitrate-cp-twin-004-item-2e)
> decides the video bitrate from the radio's report and the LQE instead of
> an oracle (item 2e). The
> [V7.1 appendix](#appendix-twin-v71-the-lqe-gate-on-bad-only-owner-decision-after-the-v7-study)
> relaxes its LQE gate to BAD only. The
> [V7.2 appendix](#appendix-twin-v72-the-litebeam-floor-from-its-datasheet-and-the-video-delay)
> reads the LiteBeam floor from its datasheet (17 dB) and adds the video
> delay. The
> [V7.3/V7.4 appendix](#appendix-twin-v73-and-v74-a-calmer-hand-and-wrong-aircraft-spells-cp-twin-005)
> calms the hand operator and adds wrong-aircraft spells; V7.4 is what
> `runDigitalTwin` runs by default now. The limits found by the 2026-11-25 project analysis
> are listed under [Limitations](#limitations), each marked with what V4
> corrected.

2026-11-25. Design `W14-TWIN-V1` frozen before any output
([plan](WEEK14_PLAN.md), `config/week14_twin_design.json`). AI-authored
(Claude); human review NOT RECORDED. Every value SIMULATED; approved RF
measurements 0; real trajectories USER_RECORDED, station ASSUMED.

## How to run

```matlab
% from a clean checkout; the output folder must be new and outside the repo
addpath('scripts');
runDigitalTwin('C:\path\twin-out')                          % 3 synthetic scenarios
runDigitalTwin('C:\path\twin-out','C:\path\week13-tracks')   % all 8 (needs the coordinate tables)
```
```
python scripts/week14_twin_audit.py <output folder>          # independent check
```

One run of all eight scenarios takes about 45 s.

## Pack

[evidence/week14-twin-20261125](../../evidence/week14-twin-20261125): source
`b02d035`, eight 0.1 s timelines (22 columns, station-relative only), eight
four-panel figures, `scenarios.csv`, `experiment.json`, manifest. The same
numbers came out of two earlier runs at `59cd7d5` and `a5e5c4a` (only the
figure styling changed). Independent Python audit: **PASS**: both link budgets
re-derived from range at every sample (|error| < 1e-6 dB), modulation and
capacity re-derived from the received power, every timeline-based summary
metric recomputed, ladder and buffer bounds, the peak-start rule, manifest and
commit-tree identity.

## Results

| Scenario | Range [m] | Max position age [s] | Video P95 loss [dB] | Below top [s] | Capacity mean [Mbit/s] | Dropped (fixed / adaptive) [bit] | Telemetry margin min [dB] | Telemetry LQE GOOD / UNKNOWN |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| B0_fast_hold_out5 | 81–309 | 5.4 | 30.0 | 8.4 | 46.3 | 0 / 0 | 48.4 | 91 % / 4 % |
| B0_fast_kalman_out5 | 81–309 | 5.4 | 4.6 | 0.0 | 46.8 | 0 / 0 | 52.4 | 91 % / 4 % |
| B0_closepass_kalman | 22–432 | 0.2 | 30.0 | 0.0 | 46.8 | 0 / 0 | 49.5 | 97 % / 1 % |
| B1_landing_hold_out10 | 32–921 | 10.2 | 30.0 | 0.0 | 46.8 | 0 / 0 | 38.1 | 90 % / 8 % |
| B1_landing_kalman_out10 | 32–921 | 10.2 | 3.0 | 0.0 | 46.8 | 0 / 0 | 43.0 | 90 % / 8 % |
| SYN_orbit_hold_out10 | 306 | 10.2 | 25.3 | 6.9 | 46.0 | 0 / 0 | 49.3 | 88 % / 9 % |
| SYN_overhead_kalman | 60–1201 | 0.2 | 30.0 | 4.7 | 46.5 | 0 / 0 | 37.3 | 97 % / 1 % |
| SYN_far_hold_out10 | 2004–2335 | 10.2 | 1.8 | 3.1 | 46.6 | 0 / 0 | 34.9 | 88 % / 9 % |

"Below top" = seconds of the 120 s window with capacity below the top
modulation step. No scenario had a capacity of 0 or a dropped bit, and the
adaptive policy stayed at 3 Mbit/s in all eight; as in Week13, the
adaptation was not exercised.

## What the twin shows that the separate weeks did not

1. **The cost of an outage outlasts it.** In `B0_fast_hold_out5` the dish
   stays at the 30 dB cap for 8.7 s although telemetry was lost for 5 s
   (72.8–77.8 s); pointing is back under 3 dB only at 83.5 s, because the
   tracker then slews at 20°/s to the new line of sight. With Kalman the same
   outage costs 4.6 dB (P95) and recovers by 80.7 s.
2. **The link-quality estimate sees the outage, not the pointing loss.**
   Telemetry LQE goes UNKNOWN 1.5 s after the last report (W10 receive-age
   rule), passes MARGINAL on the partly received seconds at the outage edges,
   and is GOOD again 3.1–4.3 s after the outage. It is never BAD: the
   telemetry margin stays ≥ 34.9 dB in every scenario, even where the Yagi
   itself reaches its 30 dB cap (B1 landing, hold) or 25.8 dB (overhead pass).
   The video LQE score never falls below 0.82 (GOOD threshold 0.75) even when
   the dish is at the cap, because its signal proxy (margin over the BPSK ½
   threshold) sits above the W10 normalisation ceiling of 30 dB at these
   ranges. With the frozen W10 ranges the LQE is therefore an availability
   detector for these links, not a pointing-quality detector.
3. **Short range hides pointing loss.** B0's close pass and B1's landing
   sit at the cap for 6–7 s and still never leave the top modulation;
   the 2 km synthetic pass loses only 1.8 dB (P95) yet spends 3.1 s below top.
   Range sets the margin; pointing spends it.
4. **Consistency.** The video chain equals the Week13 chain exactly
   (test), and every sample satisfies rx power + pointing loss = closed-form
   free-space budget (L0 check < 1e-9 dB in MATLAB, < 1e-6 dB from the CSV in
   Python).

## Limitations

- Same model limits as Week13: ASSUMED attenuation shape and 30 dB cap, free
  space only, imposed (not caused) telemetry outage, ground station at the
  arming point, no hardware measurement. *(Later designs: free space ended
  with V5, the imposed outage is decided by the margin from V6, the
  LiteBeam cap is 17 dB from its datasheet plots in V7.2; the station
  position and the missing measurements remain.)*
- Telemetry RF: 30 dBm and 2 dBi are ASSUMED (P-155, P-156); −96 dBm is the
  datasheet sensitivity at the recorded 200 kbit/s air rate (P-157). The
  margins are therefore model values, not field values.
- LQE input mappings are ASSUMED (config `lqeInputs`) and observational; the
  W10 normalisation range was not changed (finding 2 is a property of that
  frozen design, a candidate for a change proposal).
- Eight scenarios, one seed each: illustrations of the chain, not
  statistics (those are the Week13 Monte Carlo).

Found by the 2026-11-25 project analysis (model changes need an accepted
change proposal and a new frozen design; the DERIVED numbers are this
analysis's arithmetic, to be re-checked). **Corrected in V4** marks the
items CP TWIN 004 Stage 1 fixed; the others wait for Stage 2:

- **Two spatial streams** (corrected in V4). The video PHY rates are taken as "10 MHz × 2 SS
  (ASSUMED 2 streams)" (`config/week13_interaction_design.json`,
  `phyRateClass`), but the airborne Bullet AC has a single N-type antenna
  connector, i.e. one RF chain and one spatial stream. With 1 SS the top rate
  is 39 Mbit/s × 0.6 = **23.4 Mbit/s** (DERIVED) instead of 46.8. Still far
  above the 3 Mbit/s stream, so no conclusion above changes, but the capacity
  numbers are about 2× too high.
- **30.0 dB rows are the floor, not a loss** (Yagi floor corrected in V4;
  LiteBeam floor still ASSUMED, see the V4 floor sensitivity). Every "Video P95 loss" of
  exactly 30.0 dB is the ASSUMED `maxAtten_dB` floor: the UAV was outside the
  main lobe, the real depth is unknown. The ground Yagi datasheet only gives a
  front/back ratio of "> 13 dB", so the same floor for both antennas is not
  supported by a source.
- **Adaptation and LQE are not exercised.** Free space leaves 35–50 dB of
  margin. The W10 signal range is −10…30 dB, so the LQE signal term is always
  saturated and the LQE only sees outages (finding 2); the adaptive policy
  never left 3 Mbit/s. These scenarios therefore do not test the adaptive
  part of the chain.
- **Open loop at both ends.** The telemetry outage is imposed (ASSUMED start
  and length), not caused by the telemetry margin; the bitrate adapter reads
  an oracle probe of the modelled capacity (`probeFactor` 1).
- **Tilt limit vs keyhole** (corrected in V4: pan-hold from 80°). The tilt limit is ±80° but the keyhole pan-hold
  starts at 85°; between 80° and 85° the pan keeps chasing the azimuth while
  the tilt is saturated (CP-L1-002 is still OPEN).
- **Small items.** In the legacy configurations `observationLatency_s`
  (1 s, the operator's reaction time) is also used as the telemetry LQE
  report delay; the Kalman filter assumes R = 4 m² while the injected GPS
  noise is σ = 1.5 m, i.i.d. (real GNSS error is correlated in time).

## Appendix: twin V2, the old system and a video-degradation case (CP W14 002)

2026-11-25. Accepted by the owner the same day. Design `W14-TWIN-V2` was
frozen before any V2 output ([CP](../architecture/CHANGE_PROPOSAL_W14_002.md),
`config/week14_twin_design_v2.json`, P-160..P-167, SRC-042). The default of
`runDigitalTwin` is now V2. Pack
[evidence/week14-twin-v2-20261125](../../evidence/week14-twin-v2-20261125):
source `212b0a0`, 13 scenarios. The audit is **PASS** and applies the legacy
gains and frequency to the budgets. The eight V1 timelines are
byte-identical to the V1 pack.

The **legacy** configuration uses the old competition system as the owner
described it:
- RFD868x stock antennas on both ends: omni, 2 dBi, no pointing loss.
- A LiteBeam turned by hand: an ASSUMED operator with a 1.0 s reaction
  time, 30°/s pan and 10°/s tilt, following the UAV by eye.
- A Bullet AC with a Foxeer Lollipop of 2.6 dBi.

Circular-to-linear polarisation loss is not modelled, by owner choice.

| Scenario | System | Video P95 loss [dB] | Below top [s] | Video out [s] | Dropped wire bits (fixed / adaptive) | Telemetry margin min [dB] |
| --- | --- | --- | --- | --- | --- | --- |
| LEGACY_B1_landing | legacy | 3.5 | 0.0 | 0.0 | 0 / 0 | 39.5 |
| LEGACY_B0_fast | legacy | 15.4 | 0.0 | 0.0 | 0 / 0 | 49.0 |
| LEGACY_SYN_far3km | legacy | 0.0 | 120.0 | 0.0 | 0 / 0 | 28.6 |
| SYN_far3km_hold_out60 | proposed | 30.0 | 120.0 | 19.0 | 61 Mbit / 0 | 30.5 |
| SYN_far3km_kalman_out60 | proposed | 0.6 | 120.0 | 0.0 | 0 / 0 | 32.1 |

At 3 km even a perfectly pointed dish sits one step below the top
modulation (39 Mbit/s), so "below top" is 120 s in all three 3 km rows.

Findings (SIMULATED):

1. **The old system on the logged flights closes both links in free space.**
   - The hand-turned dish lags the fast B0 pass (15.4 dB P95) but never
     leaves the top modulation.
   - The omni telemetry keeps ≥ 39.5 dB of margin on the logged flights.
   - So pointing and free-space loss cannot explain the competition
     problems. The likelier causes, interference in a dense RF
     environment, multipath and polarisation, are outside the model.
2. **Video can be starved, but only by a long outage at long range.**
   - On the 3 km line, a 60 s hold sweeps the dish off the UAV. The video
     is out for 19 s, and the fixed 3 Mbit/s stream drops 61 Mbit.
   - The Week12 adapter steps down and drops nothing. It delivered
     282 Mbit of the 360 Mbit offered.
   - This is the first scenario in which the adaptation acts.
   - Kalman prediction of the straight line keeps the dish on target
     (0.6 dB P95), with no outage and no drop.
3. **The dependency loop limits itself in free space.** Where the angular
   error grows fast (close in), the link margin is large; where the margin
   is small (far out), the angular error grows slowly. The amended CP shows
   the hand calculation: 10 s gives 1.2 dB, 30 s gives 10.9 dB, and 60 s
   gives the 30 dB cap.

Tests: MATLAB R2024b full suite at `9693020`, **267 PASS / 0 / 0** (incl.
`test_twin_configuration`); Python suite OK
([logs](../../evidence/week14-v2-closure-20261125/)).

Limitations: the legacy antenna gains, the operator model and the 3 km
geometry are partly ASSUMED (registry). Polarisation and interference are
not modelled. One seed per scenario.

## Appendix: twin V3, a realistic hand operator for the old system (CP W14 003)

2026-11-25. Requested by the owner the same day. Design `W14-TWIN-V3` was
frozen before any V3 output: [CP](../architecture/CHANGE_PROPOSAL_W14_003.md),
`config/week14_twin_design_v3.json`, P-168..P-174, SRC-043. The hand
calculation in CP §5 was written before the run. The default of
`runDigitalTwin` is now V3.

**Packs and checks**
- Twin pack [evidence/week14-twin-v3-20261125](../../evidence/week14-twin-v3-20261125):
  source `5ebaa64`, 16 scenarios, 52 s. Audit **PASS**; it also recomputes
  `operatorMode` independently from the range and the design.
- The 13 V2 timelines are **byte-identical** to the V2 pack once the new
  last column is removed, so V2 is reproduced exactly.
- Sensitivity pack [evidence/week14-manual-sensitivity-20261125](../../evidence/week14-manual-sensitivity-20261125):
  540 runs (3 windows × visual range 500/650/800 m × wobble 2/4/6° × 20
  seeds), 822 s. Audit **PASS**; every statistic is recomputed from `runs.csv`.

**The owner's account (USER_RECORDED, 2026-11-25)**
- With the hand-turned LiteBeam, the UAV could not be held as steadily as
  with a tracker.
- The UAV was lost from sight when it was far away, at about 500–800 m.
- Out of sight, the dish was turned on directions from the ground station.

**How V3 models this**
- **In sight:** the operator follows each GPS fix by eye, with the V2
  reaction time of 1.0 s.
- **Out of sight:** spoken GCS directions, one every 3 s, rounded to 15° in
  azimuth and 5° in elevation, acted on 3 s late.
- **Hand wobble:** a Gauss–Markov error with σ = 4° and τ = 1 s, on both
  pan and tilt.
- All values except the visual range are ASSUMED.
- The model reduces **exactly** to the V2 ideal operator when the UAV is
  always visible and there is no wobble (`test_twin_v3`).

Nominal values (one seed):

| Scenario | Operator | Out of sight [s] | Video loss mean / P95 [dB] | Below top [s] | Video out [s] | Min capacity [Mbit/s] |
| --- | --- | --- | --- | --- | --- | --- |
| LEGACY_B1_landing | ideal | 0 | 1.4 / 3.5 | 0.0 | 0.0 | 46.8 |
| MANUAL_B1_landing | real | 62.1 | 5.7 / 20.3 | 12.0 | 0.0 | 15.6 |
| LEGACY_B0_fast | ideal | 0 | 6.4 / 15.4 | 0.0 | 0.0 | 46.8 |
| MANUAL_B0_fast | real | 0 | 9.2 / 24.1 | 1.7 | 0.0 | 35.1 |
| LEGACY_SYN_far3km | ideal | 0 | 0.0 / 0.0 | 120.0 | 0.0 | 39.0 |
| MANUAL_SYN_far3km | real | 120.0 | 4.3 / 13.8 | 120.0 | 0.0 | 11.7 |

Sensitivity (median over 20 seeds; P95 loss also as the 95th percentile over seeds):

| Window | Visual range [m] | Wobble σ [°] | Out of sight [s] | P95 loss median / p95 [dB] | Below top median [s] | Video out median / max [s] |
| --- | --- | --- | --- | --- | --- | --- |
| B1 landing | 500 | 2 / 4 / 6 | 82.4 | 19.1/21.4 · 25.4/29.1 · 30/30 | 9.5 · 14.2 · 22.2 | 0 / 0 |
| B1 landing | 650 | 2 / 4 / 6 | 62.1 | 18.9/21.4 · 24.4/29.1 · 30/30 | 8.0 · 11.4 · 19.1 | 0 / 0 |
| B1 landing | 800 | 2 / 4 / 6 | 16.5 | 14.6/18.4 · 17.3/24.1 · 24.2/30 | 2.8 · 3.5 · 11.1 | 0 / 0 |
| B0 fast | any | 2 / 4 / 6 | 0 | 16.8/19.8 · 22.2/27.3 · 30/30 | 0 · 2.3 · 11.0 | 0 / 0 |
| 3 km line | any | 2 / 4 / 6 | 120 | 7.5/9.0 · 13.4/15.9 · 21.1/27.2 | 120 (one step below top even on target) | 0 · 0 · 2.9 / max 0.8 (σ 4), 7.1 (σ 6) |

Findings (SIMULATED):

1. **The V2 ideal operator flattered the old system.** With a realistic
   hand operator on the real competition landing:
   - the UAV is out of sight for 62 of 120 s (nominal 650 m);
   - the dish loss reaches 20.3 dB P95 instead of 3.5 dB;
   - the video spends 12 s below the top modulation step instead of 0 s.

   This matches the owner's experience that the dish could not be held
   steadily. The CP §5 prediction (10–20 dB, many seconds below top, no
   video loss) held.
2. **In free space, at ≤ 0.9 km, it still never cuts the video.**
   - In all 360 runs on the logged flights, the video is never cut and no
     bit is dropped.
   - The capacity stays at or above 15.6 Mbit/s in the nominal run, above
     the 3.6 Mbit/s the stream needs.

   As in V2, the competition video problems need effects outside the model
   (interference, multipath, polarisation) or longer ranges.
3. **What matters:**
   - **The wobble size matters most.** It decides how often the dish
     reaches the 30 dB cap (σ = 6° gives the cap at P95 on every window).
   - **The visual range decides how long** the dish runs on spoken
     directions: 82 s at 500 m, 16.5 s at 800 m on B1.
   - Video is lost only on the 3 km line. With σ = 6° it is cut for 2.9 s
     (median), up to 7.1 s. With σ = 4° it is cut for at most 0.8 s.
     The fixed stream drops at most 0.27 Mbit there; the adaptive stream
     drops nothing.
4. **The tracker's benefit is now measured against a realistic baseline.**
   On the same landing, the proposed system with a 10 s telemetry outage
   and Kalman prediction gives 3.0 dB P95, against 20.3 dB for the hand
   operator with no outage at all.

Tests: MATLAB R2024b full suite at `f69c9cd`, **278 PASS / 0 / 0** (incl.
`test_manual_operator`, `test_twin_v3`); Python suite OK
([logs](../../evidence/week14-v3-closure-20261125/)).

**Limitations**
- The verbal delay, callout interval, rounding steps and wobble are
  ASSUMED. The visual range is a recollection.
- Re-acquisition is instant, and callouts are evenly spaced.
- One seed per twin scenario; 20 seeds per cell in the sensitivity sweep.
- No interference, multipath or polarisation.

## Appendix: twin V4, three corrected inputs (CP TWIN 004 Stage 1)

2026-11-26. Design `W14-TWIN-V4` frozen before any V4 output
(`config/week14_twin_design_v4.json`, [CP TWIN 004](../architecture/CHANGE_PROPOSAL_TWIN_004.md),
[owner decision](../reviews/OWNER_DECISION_20261126_TWIN_004.md)). V3 is
kept unchanged (16 scenarios, same configurations); V4 corrects three
inherited Week13 inputs for every configuration through `overrides`
(`experiments/twinDesignOverrides.m`). No equation changes. Everything
SIMULATED; approved RF measurements 0.

| Item | V3 | V4 | Class |
|---|---|---|---|
| 1a video PHY rates (MCS0–8) | 10 MHz × **2** SS: 6.5 … 78 Mbit/s | 10 MHz × **1** SS: 3.25 … 39 Mbit/s (Bullet AC: one N-type connector) | LITERATURE + DATASHEET (P-175) |
| 1b ground Yagi pattern floor | 30 dB | **13 dB** (F/B > 13 dB, SRC-015), swept 13/20/30 | DATASHEET (P-176) |
| 1c keyhole pan-hold | ≥ 85° (tilt limit 80°) | ≥ **80°** = tilt limit; closes CP-L1-002 | ASSUMED policy (P-177) |

Hand check: top capacity 0.6 × 39 Mbit/s = **23.4 Mbit/s** (was 46.8).

**Pack** [evidence/week14-twin-v4-20261126](../../evidence/week14-twin-v4-20261126):
source `28c1e78`, 16 timelines and figures, `scenarios.csv`, manifest.
Independent Python audit **PASS**: the audit applies the overrides itself,
re-derives capacity from the 1 SS table and checks each antenna against
its own floor. One run of all 16 scenarios: 45 s.

**What changed**

| Scenario | Capacity mean V3 → V4 [Mbit/s] | Other changes |
|---|---|---|
| all | about halved (e.g. B0_fast_kalman 46.8 → 23.4, far 3 km Kalman 39.0 → 19.5) | none in video P95 loss, below-top time or video-out time, except below |
| SYN_far3km_hold_out60 | 29.4 → 14.7 | video out 19.0 s unchanged; fixed stream drops 62.5 Mbit (was 61.2), adaptive 0 |
| B1_landing_hold_out10 | 46.8 → 23.4 | telemetry margin min 38.1 → 43.0 dB (Yagi floor 13 dB: the hold error now costs at most 13 dB) |
| SYN_overhead_kalman | 46.5 → 23.2 | keyhole at 80°: below top 4.7 → 5.3 s, telemetry P95 loss 4.8 → 6.8 dB, margin min 37.3 → 40.7 dB |

So the corrections change the numbers but not the conclusions: even with
1 SS the capacity stays far above the 3 Mbit/s stream wherever the dish
points at the UAV, and the adaptive policy is still not exercised (Stage 2
of CP TWIN 004 is needed for that).

**Pattern-floor sensitivity** ([evidence/week14-v4-floor-sensitivity-20261126](../../evidence/week14-v4-floor-sensitivity-20261126),
`scripts/runTwinFloorSensitivity.m`, 16 scenarios × 5 floor pairs, 47 s):

- The Yagi floor (13 / 20 / 30 dB) changes only the telemetry margin
  minimum during a hold (B1 hold 43.0 / 43.0 / 38.1 dB, overhead 40.7 /
  40.6 / 32.3 dB); the telemetry link keeps more than 30 dB of margin in
  every case.
- The LiteBeam floor decides the "P95 = floor" rows (30 → 15 or 20 dB),
  and it decides the twin's **only video loss**: in `SYN_far3km_hold_out60`
  the video is cut for 19 s with the ASSUMED 30 dB floor and **not at all**
  with 15 or 20 dB. That result therefore rests on an unverified floor
  value; reading the floor from the LiteBeam datasheet polar plot
  (TO_BE_VERIFIED) is the next step before quoting it.

**Tests**: MATLAB R2024b full suite on a clean clone of `28c1e78`,
**285 PASS / 0 / 0** (278 + the 7 of `tests/unit/test_twin_v4.m`); Python
suite 293 PASS (incl. `scripts/test_week14_v4.py`: design, overrides,
registry rows P-175..P-177 / SRC-044, both packs)
([logs](../../evidence/week14-v4-closure-20261126/)).

## Appendix: twin V5, a channel beyond free space (CP TWIN 004 Stage 2a–2c)

2026-11-26. Design `W14-TWIN-V5` frozen before any V5 output
(`config/week14_twin_design_v5.json`). V4 is kept (same 16 scenarios,
configurations and overrides); V5 adds `channel`, applied in
`week13InteractionRun` after the tracker on **both** links:

  P_rx = (free-space budget) − pointing loss − **two-ray excess** − **fade** − extra loss

| Part | Model | Values (class) |
|---|---|---|
| 2a two-ray | flat ground; direct + reflected ray as phasors, F = 1 + ρ Γ (R1/R2) e^{−jk(R2−R1)}, Fresnel Γ for V/H polarisation with ε_c = ε_r − j60λσ; ρ = ground-antenna gain toward the reflected ray / toward the UAV (the same `assumedDirectionalGain` model) | station antenna 2 m (ASSUMED, P-178); ground ε_r 15, σ 0.005 S/m (ASSUMED, P-179/180); V pol. (ASSUMED) |
| 2b fading | Rician envelope, diffuse part first-order Gauss–Markov (exact discretisation), own random streams | K 12 dB at 915 MHz, 27 dB at 5.7 GHz (LITERATURE, Matolak & Sun, LIT-012; flown far higher than the project), Tc 0.2 s (ASSUMED) |
| 2c stress | `extraLoss_dB` per link (0 in V5) | swept 5…40 dB on both links (ASSUMED knob) |

New functions `src/rf/twoRayExcessLoss.m`, `src/rf/ricianFadeLoss.m`;
`tests/unit/test_two_ray_channel.m` 10/10 PASS: free-space limit (ρ = 0),
the d⁻⁴ far-field law (Γ = −1), a > 20 dB null at a one-wavelength path
difference and +6 dB at half a wavelength, the Fresnel limits at normal and
grazing incidence, Rician mean power 1, K recovered within 5 %, correlation
e^{−Δt/Tc}, and in the twin: P_rx(V5) = P_rx(V4) − channel loss exactly,
pointing unchanged, L0 consistency < 1e−9 dB with the channel included.

**Pack** [evidence/week14-twin-v5-20261126](../../evidence/week14-twin-v5-20261126):
source `0d1b40b`, 23 + 2 timeline columns (`telemetryChannelLoss_dB`,
`videoChannelLoss_dB`). Independent audit **PASS** (budgets include the
channel loss). 16 scenarios in 31 s.

**What the channel changes (V4 → V5)**
- The pointing is identical; only the received powers move.
- Telemetry margin minima drop by 3–10 dB (e.g. B1 landing 43.0 → 33.3 dB,
  overhead 40.7 → 32.6 dB): the omni/wide Yagi sees the ground ray fully.
  Still ≥ 25 dB in every scenario.
- Video: time below the top modulation grows where the geometry is long and
  low (2 km pass 3.1 → 25.5 s); the 3 km hold now cuts the video for
  25.2 s (was 19.0) and the fixed stream drops 84.8 Mbit (adaptive 0).
- **For the first time the adaptive policy acts in nominal scenarios**: on
  the 3 km hold and on the hand-operator 3 km pass. On the latter the video
  is out for 5 s; the fixed stream loses nothing (its buffer covers 5 s),
  the adaptive one delivers 295 instead of 360 Mbit — an honest cost of
  backing off.

**Channel sweep** ([evidence/week14-v5-channel-sweep-20261126](../../evidence/week14-v5-channel-sweep-20261126),
`scripts/runTwinChannelSweep.m`, 16 scenarios × 13 variants = 208 runs, 132 s).
Totals over the 16 scenarios:

| Variant | Scenarios where the adapter acts | Video out [s] | Fixed dropped [Mbit] | Adaptive dropped [Mbit] | Adaptive delivered [Mbit] | Worst telemetry margin [dB] |
|---|---|---|---|---|---|---|
| free space (= V4) | 1 | 19.0 | 62.5 | 0 | 5675.5 | 28.6 |
| ground dry / medium / wet, V | 2 / 2 / 2 | 31.1 / 30.2 / 29.1 | 88.4 / 84.8 / 82.1 | 0 | ≈ 5600 | 26.0 / 25.5 / 25.2 |
| ground medium, H pol. | 3 | 36.6 | 105.4 | 0 | 5554.8 | 14.4 |
| + 10 dB extra | 2 | 59.1 | 167.8 | 0 | 5453.8 | 15.5 |
| + 20 dB extra | 8 | 333.4 | 1262.5 | 0 | 4434.1 | 5.5 |
| + 30 dB extra | 14 | 586.2 | 1957.0 | 0 | 3656.3 | **−4.5** |
| + 40 dB extra | 16 | 993.4 | 3400.4 | 0 | 2101.9 | −14.5 |

Reading:
1. Ground constants matter little; **polarisation matters**: horizontal
   polarisation (Γ ≈ −1 at grazing) costs the telemetry about 11 dB more
   margin than vertical.
2. The adaptive policy never drops a bit; the fixed 3 Mbit/s stream drops
   more and more. The price is fewer delivered bits — adaptation trades
   rate for continuity, it does not create capacity.
3. From about +30 dB extra loss the **telemetry margin goes negative**, but
   the twin still delivers every position fix: the telemetry loss is still
   imposed, not caused by the margin. Item 2d (closed loop) is needed
   before results beyond +25 dB can be trusted.
4. The video LQE never reached BAD in any variant: its delivery input comes
   from the adaptive queue (which never drops) and its signal range was
   frozen in Week10. Item 2e (LQE drives the adapter, rescaled range) is
   the next step.

**Tests**: MATLAB R2024b full suite on a clean clone of `0d1b40b`,
**295 PASS / 0 / 0** (285 + the 10 of `test_two_ray_channel.m`); Python
suite 301 PASS (incl. `scripts/test_week14_v5.py`: design, registry rows
P-178..P-185 / SRC-045 / LIT-012, V5 pack, sweep pack)
([logs](../../evidence/week14-v5-closure-20261126/)).

**Limits**: flat smooth ground, no Earth curvature, one reflection, the air
antenna gain taken equal toward the station and its image, polarisation
ASSUMED identical at both ends; K from a high-altitude campaign; Tc is a
twin-grid choice, not a Doppler-derived value. Everything SIMULATED.

## Appendix: twin V6, a closed telemetry loop (CP TWIN 004 item 2d)

2026-11-26. Design `W14-TWIN-V6` frozen before any V6 output
(`config/week14_twin_design_v6.json`). V5 is kept unchanged (same 16
scenarios, overrides and channel); V6 adds `telemetryLoop`. Up to V5 the
telemetry loss was **imposed**: every planned position fix arrived, whatever
the margin. In V6 the margin decides.

For every fix *i* sent by the UAV, at its receive time:

  m_i = P_rx,tel(t_i) − P_threshold,  p_i = 1 / (1 + e^{−m_i / w}),  delivered ⇔ u_i < p_i

| Symbol | Meaning | Value (class) |
|---|---|---|
| P_threshold | RFD900x receiver threshold | −96 dBm at 200 kbit/s (DATASHEET, SRC-006 p. 32) |
| w | width of the transition from lost to delivered | 1 dB (ASSUMED, P-186): p(0 dB) = 0.5, p(+3 dB) = 0.95; no measured PER curve exists |
| u_i | one uniform draw per fix, fixed before the loop | own stream, nominal seed + 4 (SRC-046) |

The tracker only sees the fixes that were delivered, and those change where
the tracker points, which changes P_rx. The loop is solved by fixed-point
iteration: start with all fixes delivered, re-run the pointing chain with
the delivered set, repeat until the set stops changing. Because every
pointing decision depends only on fixes sent at least 0.25 s earlier, the
iteration reaches the same answer as stepping forward in time (proved in the
test below). A person aiming by eye (V2 old system, V3 hand operator) does
not use telemetry: there only the telemetry reception changes, the dish does
not move differently. Fixes sent outside the 120 s output window (the
tracks run up to 1 s past it) are not judged: P_rx is not computed there,
and extrapolating it turned the last fading slope into an arbitrary margin
(a first V6 run lost a few fixes at +5 dB that way; found, fixed and
tested before this pack).

New: `src/rf/telemetryDeliveryProbability.m`; step 4c of
`experiments/week13InteractionRun.m` (the pointing chain moved into a
helper so it can be re-run); summaries `telemetryFixesLostToMargin`,
`telemetryLoopIterations`; timeline column `telemetryReceivedTime_s` is
unchanged in meaning. `tests/unit/test_telemetry_loop.m` 6/6 PASS: hand
values of p, V6 equals V5 apart from the loop block, a healthy link
reproduces V5 exactly in one iteration, fixes past the window are not
judged, eye-aimed configurations do not move when fixes are lost, and with
+45 dB extra loss the converged set is a fixed point of the causal rule.

**Pack** [evidence/week14-twin-v6-20261126](../../evidence/week14-twin-v6-20261126):
source `9da19d4`, 16 scenarios in 27 s, independent audit **PASS**
(COMMIT_TREE_MATCH).

**Nominal result: nothing changes.** In all 16 scenarios 0 fixes are lost
and every timeline is byte-identical to V5. The worst nominal telemetry
margin is 25 dB, where p − 1 < 1e−10. So the V5 numbers stand, and V5's
imposed-loss shortcut was harmless in the nominal cases.

**Channel sweep under V6** ([evidence/week14-v6-channel-sweep-20261126](../../evidence/week14-v6-channel-sweep-20261126),
208 runs, 128 s). Totals over the 16 scenarios:

| Variant | Fixes lost to margin | Mean telemetry LQE BAD share | Worst telemetry margin [dB] | Video out [s] (V5) |
|---|---|---|---|---|
| free space … ground H pol. | 0 | 0.00 | ≥ 14.4 | as V5 |
| + 5 / 10 / 15 / 20 dB | 0 | 0.00 | 20.5 / 15.5 / 10.5 / 5.5 | as V5 |
| + 25 dB | 6 | 0.00 | 0.5 | 528.2 (528.2) |
| + 30 dB | 108 | 0.04 | −4.5 | 586.2 (586.2) |
| + 35 dB | 1191 | 0.20 | −9.5 | 733.1 (732.9) |
| + 40 dB | 2778 | 0.16 | −14.5 | 993.9 (993.4) |

Reading:
1. Fixes start to be lost only when the worst margin nears 0 dB (+25 dB:
   6 fixes, all on the 3 km passes), as the logistic curve says they should.
2. From +30 dB the losses cluster on the long geometries. At +30 dB the old
   system and the hand operator on the 3 km pass lose 49 fixes each; at
   +40 dB the 2 km hold loses 449 and the 3 km passes 600.
3. The video hardly moves (+0.5 s out at +40 dB): the dish is aimed by GPS
   coarse pointing and the Kalman/hold predictors bridge the gaps, so lost
   telemetry costs little pointing accuracy in these geometries. That is a
   result of the model, not a measured fact.
4. **The LQE BAD share falls from +35 to +40 dB** (e.g. 3 km pass 0.69 →
   0.01). This is not a better link: when almost no fix arrives, the LQE
   has no fresh sample and reports STALE/UNKNOWN instead of BAD (Week 10
   rule: no state is invented without data). Any controller that reads the
   LQE (item 2e) must treat a long STALE period as at least as bad as BAD.

**Tests**: MATLAB R2024b full suite on a clean clone of `9da19d4`,
**301 PASS / 0 / 0** (295 + the 6 of `test_telemetry_loop.m`); Python
suite 306 PASS (incl. `scripts/test_week14_v6.py`: design, registry rows
P-186 / SRC-046, V6 pack, sweep pack)
([logs](../../evidence/week14-v6-closure-20261126/)).

**Limits**: the delivery curve is a logistic stand-in with an ASSUMED
width, not the RFD900x PER curve; one draw per fix (no retransmission,
no MAVLink sequence/burst model); the threshold is the datasheet value
for 200 kbit/s; the eye-aimed operators ignore telemetry by construction.
Everything SIMULATED / DATASHEET-BASED; RFD868x measurements are not used.

## Appendix: twin V7, the LQE drives the video bitrate (CP TWIN 004 item 2e)

2026-11-26. Design `W14-TWIN-V7` frozen before any V7 output
(`config/week14_twin_design_v7.json`). V6 is kept unchanged (scenarios,
channel, telemetry loop, fixed 3 Mbit/s stream); V7 changes **what the
adaptive stream is decided from**. Up to V6 the Week12 adapter read a
saturated probe that measured the modelled capacity exactly over each
second: an oracle no ground station has. V7 uses only what the ground
station can read, once per second (`src/video/lqeBitrateController.m`,
step `controllerSchedule` of `week13InteractionRun`):

| Input / rule | Model | Value (class) |
|---|---|---|
| capacity report | the radio's capacity at the report instant (snapshot), × 10^(n/10), n ~ N(0, σ); arrives 0.25 s later | σ = 1 dB (ASSUMED, P-187) |
| video LQE, signal | mean margin over the lowest modulation threshold, normalised over the **27 dB ladder span** (was the W10 fixture −10…30 dB) | DERIVED from the LBE-5AC-Gen2 table (P-193) |
| video LQE, delivery | share of the 0.1 s steps of the second with capacity > 0: a radio quantity, **independent of the adapter**, so no feedback loop | ASSUMED mapping |
| down step | at once, to the highest rung ≤ budget (budget = report × 0.8 / 1.2, Week11) | inherited |
| up step | one rung, only if LQE = GOOD, budget ≥ 1.15 × next rung for 3 s, and ≥ 4 s since the last down step | 15 % and 4 s: OpenIPC adaptive-link (LITERATURE/open source, SRC-047, P-188/190); 3 s ASSUMED (P-189) |
| LQE gate | BAD → rate capped at 500 kbit/s; no VALID LQE for ≥ 2 s counts as BAD (the V6 finding); MARGINAL/UNKNOWN → no up step | ASSUMED (P-191) |
| encoder | applies a decision 1.5 s after it | ASSUMED inside the owner-reported 1–2 s, TO_BE_VERIFIED on the competition pipeline (P-192) |

Tests: `tests/unit/test_lqe_bitrate_controller.m` 8/8 PASS: hand sequences
(down at once and lagged, up after margin + hold + hold-down, 15 % margin
blocks a close pair, BAD cap, stale-as-BAD after 2 s, zero below the lowest
rung, input checks); V7 keeps every V6 block; in the twin the pointing,
powers, capacity and fixed stream equal V6 and the rate changes only at
report + lag; under heavy loss the video LQE reaches BAD (it never did up
to V6). The audit now also checks that every rate change sits on a
decision time.

**Pack** [evidence/week14-twin-v7-20261126](../../evidence/week14-twin-v7-20261126):
source `dc5bccf`, 16 scenarios in 30 s, audit **PASS** (COMMIT_TREE_MATCH).
In 14 scenarios the adaptive stream delivers exactly what it did in V6
(it stays at 3 Mbit/s; only the video LQE columns differ, because its
inputs changed). The two where it acts:

| Scenario | Adaptive delivered, V6 oracle → V7 [Mbit] | Dropped | Video LQE BAD share | Rate changes |
|---|---|---|---|---|
| 3 km hold, 60 s outage | 257.5 → 225.0 | 0 → 0 | 0 → 0.25 | 7 |
| hand operator, 3 km pass | 295.0 → 160.2 | 0 → 0 | 0 → 0.17 | 12 |

**Controller study** ([evidence/week14-v7-controller-sweep-20261126](../../evidence/week14-v7-controller-sweep-20261126),
`runTwinChannelSweep(...,'controller')`, 16 scenarios × 11 variants = 176
runs). Totals over the 16 scenarios:

| Variant | Adaptive delivered [Mbit] | Adaptive dropped [Mbit] | Time below 3 Mbit/s [s] | Rate changes | Worst adaptive queue [Mbit] |
|---|---|---|---|---|---|
| Week12 oracle, 0 dB (= V6) | 5592.5 | 0 | 78.0 | 24 | 3.77 |
| V7, 0 dB | 5425.3 | 0 | 130.2 | 18 | 4.98 |
| Week12 oracle, +20 dB | 4434.1 | 0 | 520.5 | 64 | 4.06 |
| **V7, +20 dB** | **3979.4** | **0** | 723.0 | 34 | 7.06 |
| V7 +20 dB, encoder lag 0 / 3 s | 3958.1 / 3996.0 | 0 / **5.3** | 731.2 / 715.5 | 35 / 34 | 3.24 / 7.20 |
| V7 +20 dB, report noise 0 / 3 dB | 4000.6 / **3450.7** | 0 / 0 | 717.0 / 971.0 | 30 / **99** | 7.06 / 3.40 |
| V7 +20 dB, hold-down 2 / 10 s | 3979.4 / 3973.4 | 0 / 0 | 723.0 / 728.0 | 34 / 34 | 7.06 / 7.06 |
| V7 +20 dB, no LQE gate | 4196.1 | 0 | 598.0 | 59 | 7.06 |

The fixed 3 Mbit/s stream is the same in every row: 84.8 Mbit dropped at
0 dB, 1262.5 Mbit at +20 dB. The buffer is 7.2 Mbit.

Reading:
1. **Realism costs throughput, not bits.** Without the oracle the adaptive
   stream still drops nothing at the nominal values, but it delivers 3 %
   less at 0 dB and 10 % less at +20 dB than the oracle did. The V6
   adaptive numbers were therefore an upper bound.
2. **Report noise matters most.** 3 dB of noise triples the rate changes
   (34 → 99) and costs 13 % of the delivered bits. Hold-down (2–10 s)
   hardly matters.
3. **Encoder lag costs latency first, then bits.** With 1.5 s lag the
   worst queue reaches 7.06 of 7.2 Mbit (lag 0: 3.24). That is seconds of
   video delay before any bit is dropped; at 3 s lag the queue overflows
   (5.3 Mbit dropped). The queue is the price of lag; the twin does not
   yet report latency as such.
4. **The LQE gate, as frozen, is too strict.** Without it V7 delivers 5 %
   more at +20 dB and drops nothing either. The cost comes from MARGINAL
   blocking up steps: with the W10 thresholds (GOOD ≥ 0.75) and the
   rescaled range the video LQE is GOOD only above about 64QAM, so after a
   dip the rate stays low although 3 Mbit/s fits (2 km hold: 241.5 Mbit
   with the gate, 341.5 without; hand operator on the landing: 134.9 vs
   171.4). The BAD cap itself acts where it should (3 km cases, BAD share
   0.83). A possible next change is to gate only on BAD/STALE; that would
   be a new frozen design, not an edit of V7.
5. The video LQE now reaches BAD where the link really fails, for the
   first time in the twin.

**Tests**: MATLAB R2024b full suite on a clean clone of `dc5bccf`,
**309 PASS / 0 / 0** (301 + the 8 of `test_lqe_bitrate_controller.m`);
Python suite 311 PASS (incl. `scripts/test_week14_v7.py`)
([logs](../../evidence/week14-v7-closure-20261126/)).

**Limits**: the radio report model (snapshot + log-normal noise) is not the
airOS estimator; the encoder is a pure delay (no rate-control transient,
no I-frame burst); the LQE thresholds are the Week10 fixture values;
latency is visible only as queue content. Everything SIMULATED.

## Appendix: twin V7.1, the LQE gate on BAD only (owner decision after the V7 study)

2026-11-26. Design `W14-TWIN-V7.1` frozen before any V7.1 output
(`config/week14_twin_design_v7_1.json`). V7 is kept in full except one
rule: an up step is blocked only when the video LQE is **BAD** (or has had
no VALID estimate for ≥ 2 s). MARGINAL and a short UNKNOWN no longer block
recovery (`videoController.upGate = NOT_BAD`, P-194 ASSUMED; V7 required
GOOD). Reason: reading 4 of the V7 study. The BAD cap at 500 kbit/s is
unchanged. `tests/unit/test_lqe_bitrate_controller.m` 10/10 PASS (+2: the
MARGINAL sequence that keeps V7 at 1 Mbit/s recovers at 8.25 s and
12.25 s, BAD and stale still cap; V7.1 differs from V7 only in the gate).

**Pack** [evidence/week14-twin-v7-1-20261126](../../evidence/week14-twin-v7-1-20261126):
source `e96ba52`, audit **PASS**. Adaptive delivered on the two scenarios
where the adapter acts (V6 oracle / V7 / V7.1, Mbit): 3 km hold
257.5 / 225.0 / 234.0; hand operator 3 km pass 295.0 / 160.2 / 207.5.
Nothing dropped in either.

**Controller study, V7.1**
([evidence/week14-v7-1-controller-sweep-20261126](../../evidence/week14-v7-1-controller-sweep-20261126)),
totals over 16 scenarios:

| Variant | Adaptive delivered [Mbit] | V7 [Mbit] | Dropped | Time below 3 Mbit/s [s] | Rate changes |
|---|---|---|---|---|---|
| Week12 oracle, 0 dB | 5592.5 | | 0 | 78.0 | 24 |
| V7.1, 0 dB | 5481.5 | 5425.3 | 0 | 113.0 | 23 |
| Week12 oracle, +20 dB | 4434.1 | | 0 | 520.5 | 64 |
| **V7.1, +20 dB** | **4141.4** | 3979.4 | 0 | 602.0 | 47 |
| V7.1 +20 dB, lag 0 / 3 s | 4121.2 / 4158.0 | | 0 / 5.3 | 610.2 / 594.5 | 51 / 47 |
| V7.1 +20 dB, noise 0 / 3 dB | 4155.6 / 3606.2 | | 0 / 0 | 598.0 / 932.0 | 43 / 132 |
| V7.1 +20 dB, hold-down 2 / 10 s | 4151.4 / 4104.9 | | 0 / 0 | 598.0 / 621.0 | 47 / 40 |
| no gate at all, +20 dB | 4196.1 | 4196.1 | 0 | 598.0 | 59 |

Reading: the BAD-only gate recovers most of what the V7 gate cost (+4 % at
+20 dB, now within 1.3 % of no gate) while keeping the BAD cap where the
link fails. The remaining gap to the oracle (2 % at 0 dB, 7 % at +20 dB)
is the price of a late, noisy report; noise is still the biggest lever
(3 dB: 132 rate changes, −13 %). Encoder lag ≥ 3 s still overflows the
queue. V7.1 is now the default of `runDigitalTwin`.

**Tests**: MATLAB R2024b full suite on a clean clone of `e96ba52`,
**311 PASS / 0 / 0**; Python 315 PASS
([logs](../../evidence/week14-v7-1-closure-20261126/)).

## Appendix: twin V7.2, the LiteBeam floor from its datasheet and the video delay

2026-11-26. Design `W14-TWIN-V7.2` frozen before any V7.2 output
(`config/week14_twin_design_v7_2.json`). V7.1 is kept in full except one
input, plus two output-only metrics.

**1. The LiteBeam pattern floor, read from the datasheet.** Up to V7.1 the
LiteBeam 5AC's pattern floor (`maxAtten`, the deepest loss the main-lobe
model gives off the beam) was 30 dB, ASSUMED; V4 showed that the only
nominal video outage depended on it. The LBE-5AC-Gen2 datasheet (SRC-013,
page 5) has four polar plots. `scripts/litebeam_pattern_readout.py`
digitises them from the PDF (rings 5 dB apart, centre −30 dB, ±1 dB):

| Cut | Highest level outside the main lobe | Back lobe (150–210°) | −3 dB width |
|---|---|---|---|
| vertical pol., azimuth | **−17.0 dB** (at −15°) | −28.0 dB | 11° |
| vertical pol., elevation | **−19.4 dB** | −28.0 dB | 13° |
| horizontal pol., azimuth | −17.6 dB | −29.1 dB | 12° |
| horizontal pol., elevation | −9.7 dB | −28.5 dB | 12° |

([evidence/litebeam-pattern-readout-20261126](../../evidence/litebeam-pattern-readout-20261126)).
The twin's link is vertically polarised (P-185), so V7.2 sets the floor to
**17 dB** (DATASHEET digitised, P-199): the highest vertical-polarisation
sidelobe. A flat cap is a sidelobe envelope: right at the sidelobe peaks,
optimistic in the nulls between them (which the plot clips at −30 dB). The
read −3 dB widths (11–13°) agree with the DERIVED 12° beamwidth the twin
already used.

**2. Video delay.** `src/network/fluidQueueDelay.m` turns the fluid
queue's bit accounting into the first-in first-out waiting time of each
bit at the radio buffer (accepted at A⁻¹(a), served at S⁻¹(a); 0.1 s
resolution; bits never served are counted as censored).
`digitalTwinRun` adds the maximum and the bit-weighted 95th percentile for
the fixed and the adaptive stream. No other value depends on them. Tests:
`test_fluid_queue_delay.m` 5/5 (hand cases) and `test_twin_v7_2.m` 3/3
(only the floor changes; the video attenuation reaches but never exceeds
17 dB; the tail of a queue Q waits at least Q / largest capacity).

**Pack** [evidence/week14-twin-v7-2-20261126](../../evidence/week14-twin-v7-2-20261126):
source `4ad4f25`, audit **PASS**. What the 17 dB floor changes (V7.1 → V7.2):

- Video P95 pointing loss is capped at 17 dB instead of 25–30 dB in the
  seven scenarios that reached the old cap; time below the top modulation
  falls to 0 in most of them.
- The **3 km hold** (60 s outage, position held) still loses the video,
  but for **11.5 s instead of 25.2 s**; the fixed stream drops 41.0 instead
  of 84.8 Mbit; the adaptive stream drops nothing and delivers 251.5 Mbit
  (was 234.0).
- Hand operator on the 3 km pass: 4.1 s out (was 5.0), adaptive 224.0 Mbit
  (was 207.5).

**Floor sensitivity** ([evidence/week14-v7-2-floor-sensitivity-20261126](../../evidence/week14-v7-2-floor-sensitivity-20261126),
16 scenarios × LiteBeam floor 17 / 20 / 25 / 30 dB, Yagi 13 dB):

| LiteBeam floor | Video out, all scenarios [s] | Fixed dropped [Mbit] | Adaptive delivered [Mbit] | Worst delay fixed / adaptive [s] |
|---|---|---|---|---|
| **17 dB** (datasheet, V-pol azimuth) | 15.6 | 41.0 | 5515.5 | 13.4 / 10.8 |
| 20 dB (≈ V-pol elevation, 19.4) | 31.1 | 87.6 | 5480.5 | 26.3 / 26.2 |
| 25 dB | 30.2 | 84.8 | 5481.5 | 25.6 / 25.3 |
| 30 dB (old ASSUMED) | 30.2 | 84.8 | 5481.5 | 25.6 / 25.3 |

Reading:
1. **The 3 km-hold outage sits on a threshold inside the datasheet's own
   range.** With 17 dB the dish's leftover gain keeps the lowest modulation
   for part of the hold; from about 19–20 dB it does not. The two
   vertical-polarisation cuts give 17.0 and 19.4 dB, so the honest result is
   "11.5 to 26 s" rather than one number. Above 20 dB the floor no longer
   matters.
2. **"Drops nothing" does not mean "on time".** The adaptive stream never
   drops a bit, but in the 3 km hold the worst bit waits **10.8 s** in the
   radio buffer (26 s with a 20 dB floor): bits queued when the link fails
   wait out the outage. For live video at the competition server such bits
   arrive too late to be useful. The 7.2 Mbit buffer (Week11, ASSUMED) is
   what makes this possible; a smaller buffer would turn the delay into
   drops. In every scenario without an outage the delay is 0 at 0.1 s
   resolution.
3. The fixed stream waits longer than the adaptive one (13.4 vs 10.8 s):
   after the outage its full buffer drains at capacity minus 3.6 Mbit/s.

**Tests**: MATLAB R2024b full suite on a clean clone of `4ad4f25`,
**319 PASS / 0 / 0** (311 + 5 + 3); Python 328 PASS
([logs](../../evidence/week14-v7-2-closure-20261126/)).

**Limits**: the floor is a flat envelope (no sidelobe structure, no nulls);
the plots are for one frequency and the reading is ±1 dB; the delay is
queueing at the radio buffer only (no encoder, network or decoder delay)
and assumes first-in first-out with tail drop.

## Appendix: twin V7.3 and V7.4, a calmer hand and wrong-aircraft spells (CP TWIN 005)

2026-11-26. Owner request ([CP TWIN 005](../architecture/CHANGE_PROPOSAL_TWIN_005.md),
[decision](../reviews/OWNER_DECISION_20261126_TWIN_005.md)): the modelled
hand shook far more than a real one, and in competitions the operator
sometimes followed another aircraft. Only the hand-operator configuration
(`legacy_manual`) changes.

**V7.3** (`config/week14_twin_design_v7_3.json`, frozen before any output):

- hand wobble σ 2°, τ 4 s (was 4°, 1 s), ASSUMED (P-200);
- wrong-aircraft spells while the UAV is in sight: Poisson, one per 60 s on
  average, 5 s each, the other aircraft 15–40° away in azimuth and up to
  ±5° in elevation, own random stream (P-201..P-204, ASSUMED; that it
  happened USER_RECORDED). The timeline marks them `WRONG_TARGET`.

Pack [evidence/week14-twin-v7-3-20261126](../../evidence/week14-twin-v7-3-20261126):
source `9adeb7b`, audit **PASS**. The 13 scenarios without a hand operator
are byte-identical to V7.2. The three hand-operator scenarios (V7.2 → V7.3):

| Scenario | Video P95 pointing loss [dB] | Below top modulation [s] | Video out [s] | Adaptive delivered [Mbit] | Fixed dropped [Mbit] |
|---|---|---|---|---|---|
| MANUAL_B1_landing | 17.0 → 16.2 | 11.7 → 4.8 | 0 → 0 | 360 → 360 | 0 → 0 |
| MANUAL_SYN_far3km | 13.8 → 7.3 | 120 → 120 | 4.1 → 3.1 | 224 → 285 | 0 → 4.2 |
| MANUAL_B0_fast | 17.0 → 17.0 | 0 → 0 | 0 → 0 | 360 → 360 | 0 → 0 |

Reading:
1. The calmer hand helps most where the UAV is near and slow (landing:
   the pointing error, in sight, changes at a median 2.3 °/s instead of
   6.8 °/s; 7 s less below the top modulation).
2. On the 3 km pass the video is out for less time but in **one longer
   burst** (88.9–93.0 s instead of 14 short ones): a slow drift keeps the
   dish off for longer once it has drifted. The fixed stream's 7.2 Mbit
   buffer fills and 4.2 Mbit are dropped; its worst delay rises from 1.4
   to 3.2 s. The adaptive stream drops nothing. A calmer hand is not
   uniformly better.
3. **No wrong-aircraft spell occurred** in the nominal scenarios: with the
   frozen random stream the spells fell where the UAV was out of sight or
   outside the window. The seed was not changed to make one appear. Unit
   tests (`test_twin_v7_3.m`) check that spells occur, turn the dish and
   end.

**V7.4** (`config/week14_twin_design_v7_4.json`, the default of
`runDigitalTwin` now): V7.3 plus one **demonstration** scenario,
`MANUAL_B0_fast_wrongtarget`, with one explicit spell (40 s, 5 s, 30° in
azimuth, 2° in elevation). Pack
[evidence/week14-twin-v7-4-20261126](../../evidence/week14-twin-v7-4-20261126):
source `fb00a82`, audit **PASS**, 17 scenarios; the 16 V7.3 timelines are
byte-identical. In the spell (range 240–270 m) the dish is 33–40° off our
UAV, the video attenuation sits at the 17 dB floor and the dish needs about
1 s after the spell to come back. The link still keeps the top modulation:
at this range the free-space margin is larger than the floor, and the old
system's omni telemetry antenna does not depend on the dish. The same spell
at 2–3 km would cost the video; the twin has no nominal case of that, so
the effect at long range is an open question, not a result.

**Tests**: MATLAB R2024b full suite on a clean clone of `fb00a82`,
**327 PASS / 0 / 0**; Python 334 PASS
([logs](../../evidence/week14-v7-4-closure-20261126/); V7.3 alone:
325 / 331, [logs](../../evidence/week14-v7-3-closure-20261126/)).

**Limits**: every hand and spell parameter is ASSUMED; one random
realisation per scenario (no Monte Carlo over seeds); the other aircraft is
a fixed angular offset, not a second trajectory; the operator recognises
the mistake after a fixed time.
