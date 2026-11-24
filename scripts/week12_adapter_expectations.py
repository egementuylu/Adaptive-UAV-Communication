"""Independent W12-2 adapter replay (Python, no MATLAB code reused).

Re-implements docs/weekly/WEEK12_ADAPTER_DESIGN.md from the text alone:
  * one PROBE event per ARRIVED probe (service estimate -> budget -> kernel),
  * one EXPIRY event when a probe that left the budget known goes stale
    before the next arrival: tExp = min(arrival + maxReceiveAge,
    metric + maxMetricAge), fed to the kernel as "unknown",
  * the W12-1 kernel rule (immediate down, N qualifying events per step up,
    unknown -> 0).
It reads only config/week12_benchmark_design.json, so a disagreement with the
MATLAB adapter points to a contract or implementation difference.

Usage: python scripts/week12_adapter_expectations.py
"""
import json
import math
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[1]
CFG = json.loads((ROOT / "config" / "week12_benchmark_design.json").read_text(encoding="utf-8"))
P = CFG["inherited"]
LADDER = CFG["ladder_bps"]
N = CFG["requiredRecoveryEvents"]


def truth_bits(segments, t0, t1):
    """Bits the true link could carry over [t0, t1): piecewise-constant integral."""
    total = 0.0
    for start, end, rate in segments:
        overlap = min(t1, end) - max(t0, start)
        if overlap > 0:
            total += overlap * rate
    return total


def arrived_probes(case):
    """List of dicts for probes that reach the ground station."""
    result = []
    dt = P["interval_s"]
    for i in range(1, int(round(P["duration_s"] / dt)) + 1):
        t0, metric = (i - 1) * dt, i * dt
        probe = {
            "number": i,
            "start": t0,
            "metric": metric,
            "arrival": metric + P["probeDelay_s"],
            "served": P["probeFactors"][(i - 1) % 3] * truth_bits(case["truthSegments"], t0, metric),
            "saturated": True,
        }
        arrived = True
        for fault in case["observationFaults"]:
            if fault["metricTimeAfter_s"] < metric <= fault["metricTimeAtOrBefore_s"]:
                kind = fault["type"]
                if kind == "served_bits_NaN":
                    probe["served"] = math.nan
                elif kind == "saturated_false":
                    probe["saturated"] = False
                elif kind == "not_arrived":
                    arrived = False
                else:
                    raise ValueError("unknown fault " + kind)
        if arrived:
            result.append(probe)
    return result


def budget_of(probe, now):
    """Payload budget [bit/s] from one probe at time `now`, or NaN if unusable."""
    metric_age = now - probe["metric"]
    receive_age = now - probe["arrival"]
    usable = (
        probe["saturated"]
        and not math.isnan(probe["served"])
        and metric_age <= P["maxMetricAge_s"]
        and receive_age <= P["maxReceiveAge_s"]
    )
    if not usable:
        return math.nan
    capacity = probe["served"] / (probe["metric"] - probe["start"])
    return capacity * P["utilization"] / P["wireExpansion"]


def step(rate, count, budget):
    """W12-1 kernel: returns (new_rate, new_count, status)."""
    if math.isnan(budget):
        return 0, 0, "UNKNOWN"
    here = LADDER.index(rate)
    target = max(i for i, v in enumerate(LADDER) if v <= budget)
    new_rate, new_count, status = rate, 0, "HOLD"
    if target < here:
        new_rate, status = LADDER[target], "DECREASE"
    elif target > here:
        new_count = count + 1
        if new_count == N:
            new_rate, new_count, status = LADDER[here + 1], 0, "INCREASE"
    if new_rate == 0:
        status = "SUSPEND"
    return new_rate, new_count, status


def replay(case):
    """All adapter events for one case: (time, kind, probe number, rate, count, status)."""
    probes = arrived_probes(case)
    rate = CFG["policies"]["adaptive"]["initialPayload_bps"]
    count = CFG["policies"]["adaptive"]["initialRecoveryCount"]
    events = []
    for j, probe in enumerate(probes):
        budget = budget_of(probe, probe["arrival"])
        rate, count, status = step(rate, count, budget)
        events.append((probe["arrival"], "PROBE", probe["number"], rate, count, status))
        expiry = min(probe["arrival"] + P["maxReceiveAge_s"], probe["metric"] + P["maxMetricAge_s"])
        next_arrival = probes[j + 1]["arrival"] if j + 1 < len(probes) else math.inf
        if not math.isnan(budget) and next_arrival > expiry:
            rate, count, status = step(rate, count, math.nan)
            events.append((expiry, "EXPIRY", probe["number"], rate, count, status))
    return events


def rate_changes(case, until):
    """(time, new rate) pairs for events up to `until` that changed the rate."""
    rate = CFG["policies"]["adaptive"]["initialPayload_bps"]
    out = []
    for time, _kind, _num, new_rate, _count, _status in replay(case):
        if time <= until and new_rate != rate:
            out.append((time, new_rate))
        rate = new_rate
    return out


def rate_at(case, t):
    rate = CFG["policies"]["adaptive"]["initialPayload_bps"]
    for time, _kind, _num, new_rate, _count, _status in replay(case):
        if time <= t:
            rate = new_rate
    return rate


def main():
    end = CFG["scoringHorizon"]["end_s"]
    last = P["duration_s"] + P["probeDelay_s"]
    for case in CFG["cases"]:
        changes = rate_changes(case, last)
        print(f"## {case['caseID']}  (in force at {end:g} s: {rate_at(case, end) / 1e6:g} Mbps)")
        for time, rate in changes:
            kinds = [e[1] for e in replay(case) if e[0] == time]
            print(f"  {time:6.2f} s  {kinds[0]:6s} -> {rate / 1e6:g} Mbps")


if __name__ == "__main__":
    main()
