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

Appended after the run.
