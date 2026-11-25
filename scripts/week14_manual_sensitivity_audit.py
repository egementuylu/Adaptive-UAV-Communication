"""Independent audit of the CP W14 003 hand-operator sensitivity pack (Python only).

The pack is written by scripts/runManualOperatorSensitivity.m:
  runs.csv         one row per run (window, visual range, wobble, seed, metrics)
  cells.csv        per window and value pair: mean, median, nearest-rank p95
  experiment.json  design ID, source commit/tree, provenance labels

This audit checks:
  1. the full grid: windows x visual ranges x wobble values x seeds, each
     run exactly once, seeds = first seed .. first seed + n - 1;
  2. every cells.csv statistic re-derived from runs.csv (mean, median,
     nearest-rank p95; the Week13 rule);
  3. physical sanity: out-of-sight time 0 for B0 (max 309 m, always in
     sight), 120 s on the 3 km line (never in sight) and independent of the
     wobble; video loss and dropped bits non-negative;
  4. experiment.json labels, manifest and the source commit-tree identity.

Usage:
  python scripts/week14_manual_sensitivity_audit.py FOLDER             archived pack
  python scripts/week14_manual_sensitivity_audit.py FOLDER --manifest  audit + write manifest
"""
import csv
import json
import math
import pathlib
import statistics
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from week12_benchmark_audit import verify_identity, verify_manifest, write_manifest  # noqa: E402

WINDOWS = ["B1_landing", "B0_maxRate", "SYN_far3km"]
RANGES = [500.0, 650.0, 800.0]
SIGMAS = [2.0, 4.0, 6.0]
METRICS = ["videoPointingLossMean_dB", "videoPointingLossP95_dB", "timeBelowTopModulation_s",
           "timeVideoOut_s", "capacityMean_bps", "droppedFixed_bits", "droppedAdaptive_bits",
           "timeOperatorOutOfSight_s"]


def require(ok, what):
    if not ok:
        raise AssertionError(what)


def p95(x):
    x = sorted(x)
    return x[max(0, math.ceil(0.95 * len(x)) - 1)]


def close(a, b, tol=1e-9):
    return abs(a - b) <= tol * max(1.0, abs(a), abs(b))


def read(path):
    with open(path, newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def audit(folder):
    folder = pathlib.Path(folder)
    meta = json.loads((folder / "experiment.json").read_text(encoding="utf-8"))
    require(meta.get("designID") == "W14-TWIN-V3" and meta.get("study") == "CP_W14_003_MANUAL_OPERATOR_SENSITIVITY"
            and meta.get("outputProvenance") == "SIMULATED" and meta.get("approvedMeasurements") == 0, "meta")
    n, first = int(meta["seedsPerCell"]), int(round(float(meta["firstSeed"])))
    runs = read(folder / "runs.csv")
    require(len(runs) == len(WINDOWS) * len(RANGES) * len(SIGMAS) * n == meta["runs"], "run count")
    groups = {}
    for r in runs:
        key = (r["window"], float(r["visualRange_m"]), float(r["wobbleSigma_deg"]))
        groups.setdefault(key, []).append(r)
    require(set(groups) == {(w, R, s) for w in WINDOWS for R in RANGES for s in SIGMAS}, "grid")
    for key, rs in groups.items():
        require(sorted(int(float(r["seed"])) for r in rs) == list(range(first, first + n)), f"{key}: seeds")
        for r in rs:
            for m in ("timeVideoOut_s", "droppedFixed_bits", "droppedAdaptive_bits", "timeBelowTopModulation_s"):
                require(float(r[m]) >= -1e-9, f"{key}: {m} negative")
            oos = float(r["timeOperatorOutOfSight_s"])
            if key[0] == "B0_maxRate":
                require(oos == 0, f"{key}: B0 is always in sight")
            if key[0] == "SYN_far3km":
                require(close(oos, 120.0), f"{key}: 3 km line is never in sight")
    for w in WINDOWS:          # out-of-sight time depends on the range only, not on the wobble
        for R in RANGES:
            vals = {round(float(r["timeOperatorOutOfSight_s"]), 9) for s in SIGMAS for r in groups[(w, R, s)]}
            require(len(vals) == 1, f"{w} {R}: out-of-sight time varies with the wobble")
    cells = read(folder / "cells.csv")
    require(len(cells) == len(groups), "cell count")
    for c in cells:
        key = (c["window"], float(c["visualRange_m"]), float(c["wobbleSigma_deg"]))
        rs = groups[key]
        require(int(c["runs"]) == n, f"{key}: runs")
        for m in METRICS:
            x = [float(r[m]) for r in rs]
            for stat, val in (("mean", statistics.fmean(x)), ("median", statistics.median(x)), ("p95", p95(x))):
                require(close(float(c[f"{m}_{stat}"]), val, 1e-7), f"{key} {m}_{stat}: {c[f'{m}_{stat}']} != {val}")
    return {"status": "PASS", "runs": len(runs), "cells": len(cells)}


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
