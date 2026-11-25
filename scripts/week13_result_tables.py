"""Print the W13 result tables (markdown) from the archived Monte Carlo pack.

Reads only evidence/week13-interaction-20261124 (cells.csv, runs.csv); the
numbers in docs/weekly/WEEK13_RESULT.md are this script's output, so a
reviewer can regenerate them. Nothing is fitted or tuned here.

Usage:
  python scripts/week13_result_tables.py [PACK]
"""
import csv
import pathlib
import statistics
import sys

import numpy as np

PACK = pathlib.Path(__file__).resolve().parent.parent / "evidence" / "week13-interaction-20261124"
FACTORS = ["beamwidth_deg", "mountOffsetAz_deg", "mountOffsetEl_deg", "noiseSigma_m",
           "observationLatency_s", "commandLatency_s", "macEfficiency",
           "sensitivityTolerance_dB", "outageStart_s"]


def read(pack, name):
    with open(pathlib.Path(pack) / name, newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def fmt(x, digits=1):
    return f"{x:.{digits}f}"


def loss_table(cells, rule):
    """Video pointing loss (95 % of window, cell mean) and time below the top
    modulation step, per trajectory window, outage D and predictor."""
    out = [f"| Window | D [s] | hold P95 loss / below-top | cv | kalman |",
           "| --- | --- | --- | --- | --- |"]
    keys = sorted({(c["trajectory"], float(c["outage_s"])) for c in cells},
                  key=lambda k: ([c["trajectory"] for c in cells].index(k[0]), k[1]))
    for traj, d in keys:
        row = [traj, fmt(d, 0)]
        for p in ("hold", "cv", "kalman"):
            c = next(c for c in cells if c["trajectory"] == traj and float(c["outage_s"]) == d
                     and c["predictor"] == p and c["startRule"] == rule)
            row.append(f"{fmt(float(c['videoPointingLossP95_dB_mean']))} dB / "
                       f"{fmt(float(c['timeBelowTopModulation_s_mean']))} s")
        out.append("| " + " | ".join(row) + " |")
    return "\n".join(out)


def global_checks(cells):
    """Whole-pack maxima of the video outage and drop metrics."""
    worst = {m: max(float(c[f"{m}_p95"]) for c in cells) for m in
             ("timeVideoOut_s", "droppedFixed_bits", "droppedAdaptive_bits")}
    worst["minDeliveredFixed_bits"] = min(float(c["deliveredFixed_bits_p05"]) for c in cells)
    worst["maxAdaptiveMinusFixed_bits"] = max(abs(float(c["deliveredAdaptive_bits_mean"]) -
                                                  float(c["deliveredFixed_bits_mean"])) for c in cells)
    worst["maxTelemetryLossP95_dB"] = max(float(c["telemetryPointingLossP95_dB_p95"]) for c in cells)
    return worst


def rank(x):
    return np.argsort(np.argsort(x, kind="stable"), kind="stable").astype(float)


def sensitivity_table(runs):
    """Spearman rank correlation of each drawn input with the run's mean video
    pointing loss, computed inside every cell (fixed geometry, outage and
    predictor); median and range over the cells where both vary."""
    by_cell = {}
    for r in runs:
        by_cell.setdefault(int(r["cell"]), []).append(r)
    out = ["| Input | cells | median ρ | min | max |", "| --- | --- | --- | --- | --- |"]
    for f in FACTORS:
        rho = []
        for rows in by_cell.values():
            x = np.array([float(r[f]) for r in rows])
            y = np.array([float(r["videoPointingLossMean_dB"]) for r in rows])
            if x.std() > 0 and y.std() > 0:
                rho.append(float(np.corrcoef(rank(x), rank(y))[0, 1]))
        out.append(f"| {f} | {len(rho)} | {statistics.median(rho):.2f} | {min(rho):.2f} | {max(rho):.2f} |")
    return "\n".join(out)


def main(args):
    pack = args[0] if args else PACK
    cells, runs = read(pack, "cells.csv"), read(pack, "runs.csv")
    print("### Outage at the peak azimuth rate (worst case)\n")
    print(loss_table(cells, "peakRate"))
    print("\n### Outage at a random time\n")
    print(loss_table(cells, "uniform"))
    print("\n### Whole-pack checks\n")
    for k, v in global_checks(cells).items():
        print(f"- {k}: {v:.6g}")
    print("\n### Sensitivity (rank correlation with mean video loss)\n")
    print(sensitivity_table(runs))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
