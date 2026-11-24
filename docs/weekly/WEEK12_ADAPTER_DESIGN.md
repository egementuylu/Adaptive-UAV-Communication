# W12-2: causal bitrate adapter (W12-ADAPTER-V1)

Status: FROZEN BEFORE TEST EXECUTION, 2026-11-24. AI-authored (Claude) on the
owner's instruction; human review NOT RECORDED. Inputs ASSUMED, outputs
DERIVED, approved measurements 0, hardware applicability NOT ESTABLISHED.

This document closes the three findings that
[W12-BENCHMARK-PRECOMMIT-V1](WEEK12_BENCHMARK_PRECOMMIT.md) left to W12-2.
It adds no new model: it wires the frozen Week11 estimator
(`estimateVideoService`), the Week11 budget (`videoCapacityBudget`) and the
frozen W12-1 kernel (`bitrateFirstStep`) into one causal event loop.

## Physical problem

The ground station only learns about the 5 GHz video link from service probes
that arrive late (delivery delay) and sometimes not at all. The encoder rate
must be decided from what has arrived so far. A probe that has not arrived
yet, or the true capacity, must never influence a decision (causality).

## Function

`out = causalBitrateAdapter(s, p)`

| Input | Meaning | Unit |
| --- | --- | --- |
| `s` | ARRIVED probes only, Week11 struct: `intervalStart_s`, `metricTime_s`, `arrivalTime_s`, `served_bits`, `saturated` (column vectors, strictly increasing times) | s, bit, logical |
| `p.maxMetricAge_s`, `p.maxReceiveAge_s` | freshness limits (Week11) | s |
| `p.wireExpansion`, `p.utilization`, `p.target_bps` | Week11 budget inputs | -, -, bit/s |
| `p.ladder_bps`, `p.requiredRecoveryEvents` | W12-1 kernel fixture | bit/s, - |
| `p.initial_bps`, `p.initialRecoveryCount` | state before the first event | bit/s, - |

A probe that never arrived is simply absent from `s`; the adapter cannot know
about it, exactly like the real ground station.

Output: one row per event, in time order:
`time_s, kind ("PROBE" or "EXPIRY"), probeIndex, available, capacity_bps,
metricAge_s, receiveAge_s, payloadBudget_bps, rateBefore_bps,
countBefore, rate_bps, recoveryCount, status`.

## Event rules (the contract)

1. **PROBE event** at every arrival time `a(j)`. The service estimate is
   `estimateVideoService(s, a(j), maxMetricAge, maxReceiveAge)`: capacity =
   served bits / probe interval, only if the probe is saturated, finite and
   fresh. Budget = `videoCapacityBudget(capacity, ...)`; `NaN` when
   unavailable. Then exactly one `bitrateFirstStep` call.
2. **EXPIRY event** (finding 2, stale). After a probe that left the budget
   KNOWN, the estimate stays valid until
   `tExp(j) = min(a(j) + maxReceiveAge, m(j) + maxMetricAge)`.
   If no newer probe has arrived by then (`a(j+1) > tExp(j)` or there is no
   next probe), the adapter emits ONE event at `tExp(j)` and calls
   `bitrateFirstStep` with `NaN` (unknown). At exactly `tExp(j)` the age equals
   the limit; it exceeds the limit immediately after, so the event is placed
   on that boundary. No expiry after a probe that was already unknown: that
   would be a repeated observation and adds no evidence (W12-1 contract).
   The probe stream supplied to the adapter is all it knows: after the final
   supplied probe an EXPIRY is emitted too (in the benchmark at 21.75 s,
   after the 20 s scoring horizon, so it changes no scored metric).
3. **Actuation** (finding 3): a recommendation takes effect at its event
   time. For the queue, the payload rate is piecewise constant between event
   times.
4. **Unknown** (finding 1): the frozen kernel resets an unknown budget to the
   explicit suspension recommendation 0 and restarts recovery from the bottom
   rung. The adapter does NOT soften this (no hold-last-value, no timeout
   tuning). W12-4 must report the cost of this rule in `missing`,
   `unsaturated` and `stale`, where the true link stayed healthy.
5. No truth input, no future probe, no decision-grid queries. Inputs are not
   mutated. Validation errors use the id `week12:InvalidInput`.

## Precommitted expectations (before execution)

Same probe model and cases as W12-3. Only `stale` differs from the kernel-level
table, because probes with metric time in (7.3, 12.6] s never arrive:

| Case | Adapter events that change the rate (time: Mbit/s) | Rate at 20 s |
| --- | --- | --- |
| healthy, bottleneck, outage, recovery, missing, unsaturated, oscillatory_threshold | identical to the W12-3 kernel-level table | as W12-3 |
| stale | 8.75 EXPIRY: 3 to 0 (UNKNOWN, probe 7 fresh until min(7.25+1.5, 7+2)); 15.25: 0 to 0.5; 18.25: 0.5 to 1 | 1 |

`stale` therefore behaves like `missing`, shifted by the delivery and
freshness timing. This is the cost described in rule 4, not a defect.

## Validation

- `tests/unit/test_causal_bitrate_adapter.m`: hand example, expiry boundary,
  no expiry after unknown, causality (removing future probes never changes
  earlier events), equality with the kernel-level replay where no expiry
  occurs, invalid inputs.
- `scripts/week12_adapter_expectations.py`: independent Python
  re-implementation (reuses no MATLAB code) that regenerates the table above
  for all eight cases; `scripts/test_week12_adapter_expectations.py` checks it.
- Full MATLAB and Python suites.

The adapter PASS does not pass Week12: W12-4 queue comparison, time-grid
convergence and the QoE limitation report remain.
