"""Independent audit of the W13-4 Monte Carlo pack (Python only, no MATLAB code).

Checks, from config/week13_interaction_design.json and the design text:
  1. every drawn input of every run equals the value regenerated from its
     seed (MATLAB 'mt19937ar' == numpy MT19937 RandomState for doubles),
     including the outage start rule;
  2. every cell statistic (mean, nearest-rank 5/50/95 %, 10-batch standard
     error) equals the value recomputed from runs.csv;
  3. design coverage: every trajectory x outage x predictor x rule cell is
     present with the configured number of runs; physical invariants hold;
  4. the stored manifest and the source commit-tree identity (archived pack).
The tracker/RF chain itself is checked by the MATLAB tests and the hand
values in docs/weekly/WEEK13_RESULT.md, not re-simulated here.

Usage:
  python scripts/week13_mc_audit.py FOLDER             archived pack
  python scripts/week13_mc_audit.py FOLDER --manifest  audit + write manifest
"""
import csv
import json
import math
import pathlib
import statistics
import sys

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from week12_benchmark_audit import verify_identity, verify_manifest, write_manifest  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[1]
CFG = json.loads((ROOT / "config" / "week13_interaction_design.json").read_text(encoding="utf-8"))
METRICS = CFG["metrics"]
FACTORS = ["outageStart_s", "beamwidth_deg", "mountOffsetAz_deg", "mountOffsetEl_deg", "noiseSigma_m",
           "observationLatency_s", "commandLatency_s", "macEfficiency", "sensitivityTolerance_dB"]


def require(ok, what):
    if not ok:
        raise ValueError(what)


def close(a, b, tol=1e-9, scale=1.0):
    """Relative match; scale sets the floor (the size of the numbers rounded)."""
    if math.isnan(a) or math.isnan(b):
        return math.isnan(a) and math.isnan(b)
    return abs(a - b) <= tol * max(scale, abs(a), abs(b))


def draws(seed, outage_s, rule, peak_s):
    """Regenerate the uniform draws of drawOptions (same order as MATLAB)."""
    rs = np.random.RandomState(seed)
    u = lambda r: r[0] + (r[1] - r[0]) * rs.random_sample()  # noqa: E731
    w = CFG["timing"]["windowDuration_s"]
    v, pos, m = CFG["video"], CFG["position"], CFG["video"]["modulation"]
    start = min(peak_s, w - outage_s) if rule == "peakRate" else u([0, w - outage_s])
    g = v["groundPattern"]
    return [start, u(g["beamwidth_deg"]["mcRange"]), u(g["mountOffset_deg"]["mcRange"]),
            u(g["mountOffset_deg"]["mcRange"]), u(pos["noiseSigma_m"]["mcRange"]),
            u(pos["observationLatency_s"]["mcRange"]), u(CFG["tracker"]["commandLatency_s"]["mcRange"]),
            u(m["macEfficiencyRange"]), u(m["sensitivityTolerance_dB"]["mcRange"])]


def summarise(x):
    n = len(x)
    s = sorted(x)
    q = lambda p: s[max(1, math.ceil(p * n)) - 1]  # noqa: E731
    b = max(1, n // 10)
    batches = [statistics.fmean(x[(k - 1) * b:min(k * b, n)]) for k in range(1, n // b + 1)]
    se = statistics.stdev(batches) / math.sqrt(len(batches)) if len(batches) > 1 else math.nan
    return {"mean": statistics.fmean(x), "p05": q(0.05), "p50": q(0.5), "p95": q(0.95), "se": se}


def read(folder, name):
    with open(pathlib.Path(folder) / name, newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def audit(folder):
    runs, cells = read(folder, "runs.csv"), read(folder, "cells.csv")
    n_runs = CFG["monteCarlo"]["runsPerCell"]
    items = [i["id"] for i in CFG["trajectories"]["items"]]
    expected = [(t, float(d), p, r) for t in items for d in CFG["telemetryOutage"]["durations_s"]
                for p in CFG["predictors"] for r in CFG["telemetryOutage"]["startRules"]]
    got = [(c["trajectory"], float(c["outage_s"]), c["predictor"], c["startRule"]) for c in cells]
    require(got == expected, "cell coverage/order")
    by_cell = {}
    for r in runs:
        by_cell.setdefault(int(r["cell"]), []).append(r)
    # peak time per trajectory is not exported: recover it from the peakRate runs
    peaks = {}
    for k, c in enumerate(cells, start=1):
        rows = sorted(by_cell[k], key=lambda r: int(r["run"]))
        require(len(rows) == n_runs and [int(r["run"]) for r in rows] == list(range(1, n_runs + 1)), f"cell {k} runs")
        d = float(c["outage_s"])
        if c["startRule"] == "peakRate":
            starts = {float(r["outageStart_s"]) for r in rows}
            require(len(starts) == 1, f"cell {k} peak start not constant")
            if d == 0:  # start = min(peak, w - 0) = peak: the first peakRate cell of each trajectory
                peaks[c["trajectory"]] = starts.pop()
        for r in rows:
            seed = CFG["monteCarlo"]["seedBase"] + 100000 * k + int(r["run"])
            want = draws(seed, d, c["startRule"], peaks.get(c["trajectory"], math.nan))
            for name, w in zip(FACTORS, want):
                require(close(float(r[name]), w, 1e-12), f"cell {k} run {r['run']} {name}: {r[name]} != {w}")
            require(float(r["droppedFixed_bits"]) >= 0 and float(r["droppedAdaptive_bits"]) >= 0, "negative drop")
            require(float(r["deliveredFixed_bits"]) <= 3e6 * CFG["timing"]["windowDuration_s"] * (1 + 1e-9), "fixed delivers more than offered")
            require(0 <= float(r["timeVideoOut_s"]) <= float(r["timeBelowTopModulation_s"]) + 1e-9, "out time <= below-top time")
        for metric in METRICS:
            s = summarise([float(r[metric]) for r in rows])
            for stat, val in s.items():
                # a standard error is a difference of batch means: its rounding
                # noise scales with the metric's size, not with the SE itself
                # (a constant metric gives MATLAB ~1e-8 where Python gives 0)
                scale = max(1.0, abs(s["mean"])) if stat == "se" else 1.0
                require(close(float(c[f"{metric}_{stat}"]), val, scale=scale),
                        f"cell {k} {metric}_{stat}: {c[f'{metric}_{stat}']} != {val}")
    meta = json.loads((pathlib.Path(folder) / "experiment.json").read_text(encoding="utf-8"))
    require(meta.get("designID") == "W13-INTERACTION-V1" and meta.get("approvedMeasurements") == 0, "meta")
    require(meta.get("runRows") == len(runs) and meta.get("cellRows") == len(cells), "row counts")
    return {"status": "PASS", "cells": len(cells), "runs": len(runs)}


def main(args):
    if not args or len(args) > 2 or (len(args) == 2 and args[1] != "--manifest"):
        print(__doc__)
        return 2
    result = audit(args[0])
    verify_identity(args[0])
    result["identity"] = "COMMIT_TREE_MATCH"
    if len(args) == 2:
        result["manifest"] = write_manifest(args[0])
    else:
        verify_manifest(args[0])
        result["manifest"] = "VERIFIED"
    print(json.dumps(result))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
