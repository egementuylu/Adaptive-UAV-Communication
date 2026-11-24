# W12-4/W12-5: fixed 3 Mbit/s versus causal adaptive (synthetic)

Status: DEFINITIONS FROZEN BEFORE SCORING, 2026-11-24. Results are appended
below only after the run. AI-authored (Claude) on the owner's instruction;
human review NOT RECORDED. Inputs ASSUMED, outputs DERIVED, approved
measurements 0, hardware applicability NOT ESTABLISHED. No QoE claim.

Frozen inputs: [W12-3 precommit](WEEK12_BENCHMARK_PRECOMMIT.md) and
`config/week12_benchmark_design.json` (unchanged). Adapter:
[W12-ADAPTER-V1](WEEK12_ADAPTER_DESIGN.md). Code:
`experiments/week12FixedVsAdaptive.m`, reference queue
`src/network/fluidVideoQueue.m`.

## Pipeline

For each of the eight cases and each policy:

1. Fixed: payload 3 Mbit/s for all of [0, 20] s. Adaptive: the adapter's
   recommendation in force since its latest event (actuation at event time).
2. Segment boundaries: 0 s, every probe edge (1, 2, ... 19 s), every truth
   change, every adaptive actuation time, 20 s. Inside a segment the wire
   arrival rate (payload x 1.2) and the true service rate are constant.
3. Reference: exact fluid queue on these segments (buffer 7.2 Mbit, start
   empty). All metrics below come from the reference, not from a time grid.
4. Convergence (criterion 4): the Week11 discrete queue on a grid of 1, 0.1,
   0.01 and 0.001 s with every boundary of step 2 inserted.

## Definitions the precommit left open (fixed here, before any number)

- **Discrete integrated backlog.** The Week11 step model adds a step's
  admitted bits at the step start and then serves them; the queue is taken
  to drain linearly at the service rate within the step ("batch then
  drain"). This is the Week11 model's own dynamics, not a new model.
- **Backlog criterion when the reference backlog is 0.** "Within 1 % of the
  reference" has no meaning for a zero reference (any batch model has a tiny
  positive backlog). Such rows are reported NOT_APPLICABLE_REFERENCE_ZERO
  with both absolute values; the tolerance is not changed.
- **Restoration time for recoveryDelay_s.** End of the last truth segment
  below the healthy 6 Mbit/s if healthy truth follows it (bottleneck 12.6 s,
  recovery 8.4 s, oscillatory_threshold 16.1 s). Where truth stays healthy
  but observations fail, the end of the last fault window (missing and
  unsaturated 11.6 s, stale 12.6 s). Outage never restores: censored.
  Healthy has no event: delay NaN, not censored. Recovery = first time at or
  after restoration that the policy is back at the pre-event 3 Mbit/s;
  censored if that does not happen by 20 s.
- **suspendedDuration_s** = time with known budget and rate 0;
  **unknownDuration_s** = time whose latest adapter event is UNKNOWN. Both
  are 0 for the fixed policy, which never reads the budget.
- Events after 20 s (probe 20 at 20.25 s, final expiry at 21.75 s) are kept
  in the event table with `afterHorizon = 1` and change no metric.

## Results

Run: MATLAB R2024b Update 9 (Windows), clean clone of `e089a68`
(tree `d56ee4e`). Evidence pack:
[`evidence/week12-fixed-vs-adaptive-20261124`](../../evidence/week12-fixed-vs-adaptive-20261124/),
164 events, 644 reference segments, 16 summaries, 64 convergence rows.
Two exports are byte-identical. The independent Python audit
(`scripts/week12_benchmark_audit.py`, no MATLAB code) recomputes every row and
passes; the manifest and the source commit-tree identity verify.

### Criterion 4: the Week11 queue artifact is resolved

All 16 case/policy pairs converge (finest pair within 0.1 % of offered bits;
backlog within 1 % of the reference where the reference is non-zero; 8 rows
are NOT_APPLICABLE_REFERENCE_ZERO because no queue ever forms). Only the
fixed policy drops bits, so only those rows show the artifact:

| Case | Policy | Dropped, 1 s step [Mbit] | Dropped, 0.001 s [Mbit] | Dropped, exact reference [Mbit] | Backlog check | Verdict |
|---|---|---|---|---|---|---|
| bottleneck | fixed | 2.720 | 1.2836 | 1.2800 | CHECKED | CONVERGED |
| outage | fixed | 38.520 | 38.5200 | 38.5200 | CHECKED | CONVERGED |
| recovery | fixed | 8.400 | 6.2436 | 6.2400 | CHECKED | CONVERGED |
| oscillatory_threshold | fixed | 2.640 | 0.3036 | 0.3000 | CHECKED | CONVERGED |

The 1 s step overstates drops by 2.1x (bottleneck), 1.3x (recovery) and
8.8x (oscillatory threshold); outage is exact because the link is at 0. All
numbers below therefore come from the exact reference, never from a grid.

### Fixed 3 Mbit/s versus adaptive, every metric (exact reference)

Delivered payload = served wire bits / 1.2. "censored" = the policy is not
back at 3 Mbit/s by 20 s.

| Case | Policy | Offered payload [Mbit] | Delivered payload [Mbit] | Dropped wire [Mbit] | Residual [Mbit] | Backlog [Mbit·s] | Peak [Mbit] | Overload [s] | Switches (down/up) | Suspended [s] | Unknown [s] | Recovery delay [s] |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| healthy | fixed | 60.00 | 60.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0 (0/0) | 0.00 | 0.00 | – |
| healthy | adaptive | 60.00 | 60.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0 (0/0) | 0.00 | 0.00 | – |
| bottleneck | fixed | 60.00 | 58.93 | 1.28 | 0.00 | 32.76 | 7.20 | 5.30 | 0 (0/0) | 0.00 | 0.00 | 0.00 |
| bottleneck | adaptive | 44.00 | 44.00 | 0.00 | 0.00 | 4.75 | 1.92 | 1.95 | 4 (2/2) | 0.00 | 0.00 | 5.65 |
| outage | fixed | 60.00 | 21.90 | 38.52 | 7.20 | 84.24 | 7.20 | 12.70 | 0 (0/0) | 0.00 | 0.00 | censored |
| outage | adaptive | 25.75 | 21.90 | 0.00 | 4.62 | 55.31 | 4.62 | 1.95 | 2 (2/0) | 10.75 | 0.00 | censored |
| recovery | fixed | 60.00 | 54.80 | 6.24 | 0.00 | 55.08 | 7.20 | 8.40 | 0 (0/0) | 0.00 | 0.00 | 0.00 |
| recovery | adaptive | 37.00 | 37.00 | 0.00 | 0.00 | 3.75 | 2.00 | 1.25 | 3 (1/2) | 0.00 | 0.00 | 5.85 |
| missing | fixed | 60.00 | 60.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0 (0/0) | 0.00 | 0.00 | 0.00 |
| missing | adaptive | 29.00 | 29.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 3 (1/2) | 2.00 | 4.00 | censored |
| stale | fixed | 60.00 | 60.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0 (0/0) | 0.00 | 0.00 | 0.00 |
| stale | adaptive | 29.50 | 29.50 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 3 (1/2) | 2.00 | 4.50 | censored |
| unsaturated | fixed | 60.00 | 60.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0 (0/0) | 0.00 | 0.00 | 0.00 |
| unsaturated | adaptive | 29.00 | 29.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 3 (1/2) | 2.00 | 4.00 | censored |
| oscillatory_threshold | fixed | 60.00 | 59.75 | 0.30 | 0.00 | 56.28 | 7.20 | 12.00 | 0 (0/0) | 0.00 | 0.00 | 0.00 |
| oscillatory_threshold | adaptive | 33.25 | 33.25 | 0.00 | 0.00 | 1.29 | 1.03 | 1.15 | 3 (2/1) | 0.00 | 0.00 | censored |

### What this shows (and does not)

1. **Real link degradation (bottleneck, outage, recovery, oscillatory):** the
   adaptive policy never drops a bit and keeps the queue small (bottleneck
   backlog 4.75 vs 32.76 Mbit·s, peak 1.92 vs 7.20 Mbit). The price is less
   payload: bottleneck delivers 44.0 vs 58.9 Mbit, recovery 37.0 vs 54.8,
   oscillatory 33.3 vs 59.8. In outage both deliver the same 21.9 Mbit.
2. **Recovery is slow by design:** one ladder step per three qualifying
   probes gives 5.65 s (bottleneck) and 5.85 s (recovery) to return to
   3 Mbit/s; oscillatory threshold is still at 2 Mbit/s at 20 s (censored).
3. **Observation faults with a healthy link (missing, stale, unsaturated):**
   the fixed policy loses nothing, while the adaptive policy halves the
   offered payload (29.0 to 29.5 vs 60 Mbit) and is still at 1 Mbit/s at 20 s.
   This is the frozen W12-1 rule "unknown resets to 0" (finding 1), not a
   tuning choice. It is the main weakness of the current adaptive design.
4. **No winner is declared.** Fixed delivers more payload in 6 of 8 cases;
   adaptive avoids queue overflow in the 4 cases where the link really
   degrades. Which matters more depends on video quality, which is NOT
   modelled: a dropped wire bit in an H.264 stream (I-frame period 15) can
   corrupt many frames, while a lower bitrate degrades every frame a little.
   Converting these service metrics into perceptual quality needs the codec
   evidence of #109 (see [QoE limitations](WEEK12_QOE_LIMITATIONS.md)).

Scope: synthetic service proxy only. Inputs ASSUMED, outputs DERIVED,
approved measurements 0, hardware applicability NOT ESTABLISHED.
