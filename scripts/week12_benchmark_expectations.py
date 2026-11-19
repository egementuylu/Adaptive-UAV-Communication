"""Independent W12-3 expectation reference (Python, no MATLAB code reused).

Reads the frozen config/week12_benchmark_design.json and replays the
W12-1 kernel rule from docs/weekly/WEEK12_BITRATE_DESIGN.md at KERNEL LEVEL:
one call per ARRIVED probe, no adapter freshness logic. This is a
precommitted challenge table, not a scored result. The W12-2 causal adapter
may legitimately differ where it enforces freshness (see "stale").

Usage: python scripts/week12_benchmark_expectations.py
"""
import json
import math
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[1]
CFG = json.loads((ROOT / "config" / "week12_benchmark_design.json").read_text(encoding="utf-8"))
P = CFG["inherited"]
LADDER = CFG["ladder_bps"]
N = CFG["requiredRecoveryEvents"]


def integral(segments, a, b):
    """Exact integral of piecewise-constant truth_bps over [a, b) in bits."""
    return sum(max(0.0, min(b, e) - max(a, s)) * c for s, e, c in segments)


def probes(case):
    """Arrived probes: (arrival_s, metricTime_s, served_bits, saturated)."""
    out = []
    n = int(round(P["duration_s"] / P["interval_s"]))
    for i in range(1, n + 1):
        start, metric = (i - 1) * P["interval_s"], i * P["interval_s"]
        factor = P["probeFactors"][(i - 1) % 3]
        served = factor * integral(case["truthSegments"], start, metric)
        saturated, arrived = True, True
        for f in case["observationFaults"]:
            if f["metricTimeAfter_s"] < metric <= f["metricTimeAtOrBefore_s"]:
                if f["type"] == "served_bits_NaN":
                    served = math.nan
                elif f["type"] == "saturated_false":
                    saturated = False
                elif f["type"] == "not_arrived":
                    arrived = False
        if arrived:
            out.append((metric + P["probeDelay_s"], metric, served, saturated))
    return out


def kernel(previous, count, budget):
    """W12-1 rule: immediate down, N consecutive qualifying events for one step up."""
    if math.isnan(budget):
        return 0, 0, "UNKNOWN"
    current = LADDER.index(previous)
    target = max(i for i, v in enumerate(LADDER) if v <= budget)
    rate, new_count, status = previous, 0, "HOLD"
    if target < current:
        rate, status = LADDER[target], "DECREASE"
    elif target > current:
        new_count = count + 1
        if new_count == N:
            rate, new_count, status = LADDER[current + 1], 0, "INCREASE"
    if rate == 0 and status != "UNKNOWN":
        status = "SUSPEND"
    return rate, new_count, status


def budget_status(capacity):
    """videoCapacityBudget status: UNKNOWN, FEASIBLE or OVER_BUDGET."""
    if math.isnan(capacity):
        return "UNKNOWN"
    usable = capacity * P["utilization"]
    required = CFG["inherited"]["target_bps"] * P["wireExpansion"]
    return "FEASIBLE" if usable - required >= 0 else "OVER_BUDGET"


def case_rows(case):
    """Full per-probe record, column order of config/week12_kernel_preview_schema.json.

    Returns (truth_rows, probe_rows, decision_rows) as lists of lists. Every
    probe is listed; decisions has one row per ARRIVED probe (kernel call).
    """
    cid = case["caseID"]
    horizon = CFG["scoringHorizon"]["end_s"]
    truth = [[cid, k, s, e, c] for k, (s, e, c) in enumerate(case["truthSegments"], start=1)]
    probe_rows, decisions = [], []
    rate = CFG["policies"]["adaptive"]["initialPayload_bps"]
    count = CFG["policies"]["adaptive"]["initialRecoveryCount"]
    n = int(round(P["duration_s"] / P["interval_s"]))
    for i in range(1, n + 1):
        start, metric = (i - 1) * P["interval_s"], i * P["interval_s"]
        arrival = metric + P["probeDelay_s"]
        served = P["probeFactors"][(i - 1) % 3] * integral(case["truthSegments"], start, metric)
        saturated, arrived, faults = True, True, []
        for f in case["observationFaults"]:
            if f["metricTimeAfter_s"] < metric <= f["metricTimeAtOrBefore_s"]:
                faults.append(f["type"])
                if f["type"] == "served_bits_NaN":
                    served = math.nan
                elif f["type"] == "saturated_false":
                    saturated = False
                elif f["type"] == "not_arrived":
                    arrived = False
                else:
                    raise ValueError("unknown fault " + f["type"])
        probe_rows.append([cid, i, start, metric, arrival, served, int(saturated), int(arrived),
                           "+".join(faults) or "none"])
        if not arrived:
            continue
        capacity = served / P["interval_s"] if saturated and not math.isnan(served) else math.nan
        budget = capacity * P["utilization"] / P["wireExpansion"]
        new_rate, new_count, status = kernel(rate, count, budget)
        decisions.append([cid, i, arrival, capacity, budget, budget_status(capacity), rate, count,
                          new_rate, new_count, status, int(arrival > horizon)])
        rate, count = new_rate, new_count
    return truth, probe_rows, decisions


def replay(case):
    rate = CFG["policies"]["adaptive"]["initialPayload_bps"]
    count = CFG["policies"]["adaptive"]["initialRecoveryCount"]
    events = []
    for arrival, _, served, saturated in probes(case):
        capacity = served / P["interval_s"] if saturated and not math.isnan(served) else math.nan
        # videoCapacityBudget: payload budget = capacity * utilization / wireExpansion
        budget = capacity * P["utilization"] / P["wireExpansion"]
        new_rate, count, status = kernel(rate, count, budget)
        if new_rate != rate or status in ("UNKNOWN", "DECREASE", "INCREASE"):
            events.append((arrival, status, rate, new_rate, budget))
        rate = new_rate
    return events, rate


if __name__ == "__main__":
    for case in CFG["cases"]:
        events, final = replay(case)
        horizon = CFG["scoringHorizon"]["end_s"]
        at_horizon = CFG["policies"]["adaptive"]["initialPayload_bps"]
        for t, _, _, after, _ in events:
            if t <= horizon:
                at_horizon = after
        print(f"## {case['caseID']}  (in force at {horizon:g} s: {at_horizon / 1e6:g} Mbps;"
              f" last record {final / 1e6:g} Mbps)")
        for t, status, before, after, budget in events:
            b = "NaN" if math.isnan(budget) else f"{budget / 1e6:.3f}"
            tag = "  [after horizon, not scored]" if t > horizon else ""
            print(f"  {t:6.2f} s  {status:9s} {before / 1e6:g} -> {after / 1e6:g} Mbps  (budget {b} Mbps){tag}")
