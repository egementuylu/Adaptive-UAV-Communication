"""Independent audit of a Week14 digital-twin pack (Python only, no MATLAB code).

From config/week14_twin_design.json (+ the Week13/Week12 designs it inherits)
and the written timelines it checks, scenario by scenario:
  1. scenario list, order, outage settings and the peak-start rule;
  2. timeline columns, 0.1 s grid, 120 s window;
  3. both link budgets: rx power + pointing attenuation equals the closed-form
     free-space budget at the timeline's range (telemetry 915 MHz, video
     5735 MHz), the telemetry margin, the 30 dB attenuation cap;
  4. modulation index and capacity re-derived from the video rx power
     (independent copy of the option-A table, nominal efficiency/tolerance);
  5. adaptive rate on the Week12 ladder, queue contents within the buffer;
  6. every summary metric that is a function of the timeline;
  7. experiment.json labels, manifest and the source commit-tree identity.
Queue bit counts (delivered/dropped) are internal to the exact queue and are
checked by the MATLAB tests, not here.

Usage:
  python scripts/week14_twin_audit.py FOLDER             archived pack
  python scripts/week14_twin_audit.py FOLDER --manifest  audit + write manifest
"""
import csv
import json
import math
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from week12_benchmark_audit import verify_identity, verify_manifest, write_manifest  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[1]
DESIGNS = {"W14-TWIN-V1": "week14_twin_design.json", "W14-TWIN-V2": "week14_twin_design_v2.json",
           "W14-TWIN-V3": "week14_twin_design_v3.json", "W14-TWIN-V4": "week14_twin_design_v4.json",
           "W14-TWIN-V5": "week14_twin_design_v5.json", "W14-TWIN-V6": "week14_twin_design_v6.json",
           "W14-TWIN-V7": "week14_twin_design_v7.json",
           "W14-TWIN-V7.1": "week14_twin_design_v7_1.json",
           "W14-TWIN-V7.2": "week14_twin_design_v7_2.json",
           "W14-TWIN-V7.3": "week14_twin_design_v7_3.json",
           "W14-TWIN-V7.4": "week14_twin_design_v7_4.json"}
TWIN = json.loads((ROOT / "config" / "week14_twin_design.json").read_text(encoding="utf-8"))
W13_BASE = json.loads((ROOT / "config" / "week13_interaction_design.json").read_text(encoding="utf-8"))
W13 = W13_BASE
W12 = json.loads((ROOT / "config" / "week12_benchmark_design.json").read_text(encoding="utf-8"))
C = 299792458.0


def require(ok, what):
    if not ok:
        raise ValueError(what)


def num(x):
    return math.nan if x in ("", "NaN", "nan") else float(x)


def fspl_db(d_m, f_hz):
    return 20 * math.log10(4 * math.pi * d_m * f_hz / C)


def modulation(rx_dbm):
    """Index (1..9, 0 = none) and capacity of the option-A table at nominal values."""
    m = W13["video"]["modulation"]
    eff = TWIN["nominal"]["macEfficiency"]
    off = m["sensitivityOffset_dB"] + TWIN["nominal"]["sensitivityTolerance_dB"]
    if math.isnan(rx_dbm):
        return math.nan, math.nan
    ok = [i for i, s in enumerate(m["sensitivity_dBm"]) if rx_dbm >= s + off]
    return (ok[-1] + 1, eff * m["phyRate_bps"][ok[-1]]) if ok else (0, 0.0)


def near_threshold(rx_dbm):
    m = W13["video"]["modulation"]
    off = m["sensitivityOffset_dB"] + TWIN["nominal"]["sensitivityTolerance_dB"]
    return any(abs(rx_dbm - (s + off)) < 1e-9 for s in m["sensitivity_dBm"])


def p95(x):
    x = sorted(v for v in x if not math.isnan(v))
    return x[max(1, math.ceil(0.95 * len(x))) - 1] if x else math.nan


def close(a, b, tol=1e-9):
    if math.isnan(a) or math.isnan(b):
        return math.isnan(a) and math.isnan(b)
    return abs(a - b) <= tol * max(1.0, abs(a), abs(b))


def read(path):
    with open(path, newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def overridden(base, ov, where="cfg"):
    """V4+ design "overrides" applied to the Week13 design, re-implemented
    independently of twinDesignOverrides.m: same tree, descriptive keys
    skipped, only existing keys, numeric lists keep their length."""
    out = dict(base)
    for k, v in ov.items():
        if k.endswith("Class") or k in ("class", "description"):
            continue
        require(k in base, f"override {where}.{k} does not exist")
        if isinstance(v, dict):
            require(isinstance(base[k], dict), f"override {where}.{k} replaces a section")
            out[k] = overridden(base[k], v, f"{where}.{k}")
        else:
            require(not isinstance(base[k], dict), f"override {where}.{k} replaces a section by a value")
            if isinstance(base[k], list):
                require(isinstance(v, list) and len(v) == len(base[k]), f"override {where}.{k} length")
            out[k] = v
    return out


def configuration(name):
    """One configuration with its "base" chain applied (V3: legacy_manual is
    legacy plus an operator). Each section of the derived configuration
    overrides the same section of its base, key by key."""
    confs = TWIN.get("configurations", {})
    conf = confs.get(name, {})
    if "base" not in conf:
        return conf
    require(conf["base"] != name, f"configuration {name}: base is itself")
    out = {k: (dict(v) if isinstance(v, dict) else v) for k, v in configuration(conf["base"]).items()}
    for k, v in conf.items():
        if k == "base":
            continue
        out[k] = {**out.get(k, {}), **v} if isinstance(v, dict) else v
    return out


def operator_mode(rows, scenario):
    """V3 operatorMode, recomputed independently: TRACKER (no operator),
    EYE (ideal operator, or range <= visual range), CALLOUT (out of sight)."""
    conf = configuration(scenario.get("configuration", "proposed"))
    op = conf.get("operator")
    want = []
    for r in rows:
        if op is not None:
            want.append("EYE" if num(r["range_m"]) <= op["visualRange_m"] else "CALLOUT")
        else:
            want.append(conf.get("options", {}).get("pointingSource", "TRACKER"))
    return want


def configured(scenario):
    """Telemetry link, ground telemetry gain and air video gain of the
    scenario's system configuration (V2 'legacy' replaces input values only;
    V1 and 'proposed' use the frozen V1/Week13 values)."""
    L = dict(TWIN["telemetryLink"])
    ground = W13["telemetry"]["groundPattern"]["peakGain_dBi"]
    air_video = W13["video"]["rf"]["txGain_dBi"]
    conf = configuration(scenario.get("configuration", "proposed"))
    for k, v in conf.get("telemetryLink", {}).items():
        if not k.endswith("Class"):
            L[k] = v
    ground = conf.get("telemetryGroundPattern", {}).get("peakGain_dBi", ground)
    air_video = conf.get("videoRf", {}).get("txGain_dBi", air_video)
    return L, ground, air_video


def check_timeline(rows, scenario):
    sid = scenario["id"]
    require(list(rows[0].keys()) == TWIN["timeline"], f"{sid}: columns")
    w = W13["timing"]["windowDuration_s"]
    step = W13["timing"]["outputPeriod_s"]
    n = round(w / step) + 1
    require(len(rows) == n, f"{sid}: {len(rows)} rows != {n}")
    t = [float(r["t_s"]) for r in rows]
    require(all(abs(t[k] - k * step) < 1e-9 for k in range(n)), f"{sid}: grid")
    L, ground, air_video = configured(scenario)
    v = W13["video"]
    conf = configuration(scenario.get("configuration", "proposed"))
    floors = {"videoAttenuation_dB": v["groundPattern"]["maxAtten_dB"],
              "telemetryAttenuation_dB": conf.get("telemetryGroundPattern", {}).get(
                  "maxAtten_dB", W13["telemetry"]["groundPattern"]["maxAtten_dB"])}
    tel_eirp = L["txPower_dBm"] - L["txFeedLoss_dB"] + L["txGain_dBi"] \
        + ground - L["rxFeedLoss_dB"] - L["otherLoss_dB"]
    vid_eirp = v["rf"]["txPower_dBm"] - v["rf"]["txFeedLoss_dB"] + air_video \
        + v["groundPattern"]["peakGain_dBi"] - v["rf"]["rxFeedLoss_dB"] - v["rf"]["otherLoss_dB"]
    ladder = set(W12["ladder_bps"])
    buffer_bits = W12["inherited"]["buffer_bits"]
    for k, r in enumerate(rows):
        d = num(r["range_m"])
        if math.isnan(d):
            continue
        # V5+: the channel loss (two-ray + fading + extra) is part of the budget
        ch_tel = num(r["telemetryChannelLoss_dB"]) if "telemetryChannelLoss_dB" in r else 0.0
        ch_vid = num(r["videoChannelLoss_dB"]) if "videoChannelLoss_dB" in r else 0.0
        if "videoChannelLoss_dB" in r:
            require(math.isfinite(ch_tel) and math.isfinite(ch_vid), f"{sid} row {k}: channel loss missing")
            require(ch_tel > -20 * math.log10(2) - 15 and ch_vid > -20 * math.log10(2) - 15,
                    f"{sid} row {k}: implausible channel gain")
        tel = num(r["telemetryRxPower_dBm"]) + num(r["telemetryAttenuation_dB"]) + ch_tel
        require(abs(tel - (tel_eirp - fspl_db(d, L["frequency_Hz"]))) < 1e-6, f"{sid} row {k}: telemetry budget")
        require(abs(num(r["telemetryMargin_dB"]) - (num(r["telemetryRxPower_dBm"]) - L["receiverThreshold_dBm"])) < 1e-9,
                f"{sid} row {k}: telemetry margin")
        vid = num(r["videoRxPower_dBm"]) + num(r["videoAttenuation_dB"]) + ch_vid
        require(abs(vid - (vid_eirp - fspl_db(d, v["rf"]["frequency_Hz"]))) < 1e-6, f"{sid} row {k}: video budget")
        for a, cap_db in floors.items():     # each antenna's own pattern floor
            require(-1e-12 <= num(r[a]) <= cap_db + 1e-12, f"{sid} row {k}: {a} outside [0, floor {cap_db}]")
        rx = num(r["videoRxPower_dBm"])
        idx, cap = modulation(rx)
        if not near_threshold(rx):
            require(int(float(r["modulationIndex"])) == idx, f"{sid} row {k}: modulation index")
            require(close(num(r["capacity_bps"]), cap), f"{sid} row {k}: capacity")
        require(num(r["adaptiveRate_bps"]) in ladder, f"{sid} row {k}: rate not on the ladder")
        for q in ("fixedQueue_bits", "adaptiveQueue_bits"):
            require(-1e-6 <= num(r[q]) <= buffer_bits + 1e-6, f"{sid} row {k}: {q}")
    if "operatorMode" in TWIN["timeline"]:
        got = [r["operatorMode"] for r in rows]
        want = operator_mode(rows, scenario)
        # V7.3: a wrong-aircraft spell (random, see manualOperatorObservations)
        # can only happen where the operator sees the UAV
        got = ["EYE" if g == "WRONG_TARGET" and w == "EYE" else g for g, w in zip(got, want)]
        require(got == want, f"{sid}: operatorMode")
    if "videoController" in TWIN:
        # V7: the adaptive rate may change only when a decision takes effect,
        # i.e. at report metric time k*P + probe delay + encoder lag
        c = TWIN["videoController"]
        delay = W12["inherited"]["probeDelay_s"]
        rate = [num(r["adaptiveRate_bps"]) for r in rows]
        for i in range(len(rows) - 1):
            if rate[i + 1] != rate[i]:
                lo, hi = t[i], t[i + 1]
                k = math.floor((hi - delay - c["encoderLag_s"]) / c["reportPeriod_s"] + 1e-9)
                eff = k * c["reportPeriod_s"] + delay + c["encoderLag_s"]
                require(k >= 1 and lo - 1e-9 < eff <= hi + 1e-9,
                        f"{sid} row {i + 1}: rate change outside a decision time")
    return t


def summary_of(rows, t):
    """Every summary metric that is a function of the timeline."""
    dt = [b - a for a, b in zip(t, t[1:])] + [0.0]
    inner = rows[:-1]
    top = len(W13["video"]["modulation"]["sensitivity_dBm"])
    att = [num(r["videoAttenuation_dB"]) for r in rows]
    cap = [num(r["capacity_bps"]) for r in inner]
    w = t[-1]

    def share(col, state):
        return sum(d for d, r in zip(dt, rows) if r[col] == state) / w

    return {
        "videoPointingLossMean_dB": sum(a for a in att if not math.isnan(a)) / sum(1 for a in att if not math.isnan(a)),
        "videoPointingLossP95_dB": p95(att),
        "timeBelowTopModulation_s": sum(d for d, r in zip(dt, inner) if num(r["modulationIndex"]) < top),
        "timeVideoOut_s": sum(d for d, c in zip(dt, cap) if c == 0 or math.isnan(c)),
        "capacityMean_bps": sum((0.0 if math.isnan(c) else c) * d for d, c in zip(dt, cap)) / sum(dt[:-1]),
        "telemetryPointingLossP95_dB": p95([num(r["telemetryAttenuation_dB"]) for r in rows]),
        # MATLAB max/min ignore NaN (no fix yet at the window start)
        "maxPositionAge_s": max(v for v in (num(r["positionAge_s"]) for r in rows) if not math.isnan(v)),
        "telemetryMarginMin_dB": min(v for v in (num(r["telemetryMargin_dB"]) for r in rows) if not math.isnan(v)),
        "telemetryLqeGoodShare": share("telemetryLqeState", "GOOD"),
        "telemetryLqeBadShare": share("telemetryLqeState", "BAD"),
        "telemetryLqeUnknownShare": share("telemetryLqeState", "UNKNOWN"),
        "videoLqeGoodShare": share("videoLqeState", "GOOD"),
        "videoLqeBadShare": share("videoLqeState", "BAD"),
        **({"timeOperatorOutOfSight_s": sum(d for d, r in zip(dt, rows) if r["operatorMode"] == "CALLOUT")}
           if "operatorMode" in rows[0] else {}),
        **({"telemetryChannelLossP95_dB": p95([num(r["telemetryChannelLoss_dB"]) for r in rows]),
            "videoChannelLossP95_dB": p95([num(r["videoChannelLoss_dB"]) for r in rows])}
           if "videoChannelLoss_dB" in rows[0] else {}),
    }


def audit(folder):
    global TWIN, W13
    folder = pathlib.Path(folder)
    meta = json.loads((folder / "experiment.json").read_text(encoding="utf-8"))
    require(meta.get("designID") in DESIGNS, "unknown design")
    TWIN = json.loads((ROOT / "config" / DESIGNS[meta["designID"]]).read_text(encoding="utf-8"))
    W13 = overridden(W13_BASE, TWIN.get("overrides", {}))
    summary = read(folder / "scenarios.csv")
    ids = [s["id"] for s in TWIN["scenarios"]]
    got = [s["scenario"] for s in summary]
    require(got == [i for i in ids if i in got] and got, "scenario order/subset")
    w = W13["timing"]["windowDuration_s"]
    for row in summary:
        s = next(x for x in TWIN["scenarios"] if x["id"] == row["scenario"])
        require(row["window"] == s["window"] and row["predictor"] == s["predictor"], f"{s['id']}: design")
        require(row.get("configuration", "proposed") == s.get("configuration", "proposed"), f"{s['id']}: configuration")
        conf = configuration(s.get("configuration", "proposed"))
        opts = conf.get("options", {})
        require(float(row["outage_s"]) == s["outage_s"] and row["story"] == s["story"], f"{s['id']}: outage/story")
        if "outageDuration_s" in opts:      # legacy: the operator is unaffected by outages
            require(float(row["outage_s"]) == s["outage_s"], f"{s['id']}: outage")
            want = opts["outageStart_s"]
        elif s["outageStart"] == "peak":
            want = min(TWIN["windows"][s["window"]]["peakAzRate_s"], w - s["outage_s"])
            require(abs(float(row["windowStart_s"]) - TWIN["windows"][s["window"]]["start_s"]) < 1e-9, f"{s['id']}: window start")
        else:
            want = float(s["outageStart"])
            require(row["logSha256"] == "" and row["trackSha256"] == "", f"{s['id']}: synthetic has no log")
        require(abs(float(row["outageStart_s"]) - want) < 1e-9, f"{s['id']}: outage start rule")
        rows = read(folder / f"{s['id']}_timeline.csv")
        t = check_timeline(rows, s)
        for name, val in summary_of(rows, t).items():
            require(close(float(row[name]), val, 1e-7), f"{s['id']} {name}: {row[name]} != {val}")
        require(float(row["l0MaxError_dB"]) < 1e-9, f"{s['id']}: L0 consistency")
        require((folder / f"{s['id']}.png").is_file(), f"{s['id']}: figure missing")
    require(meta.get("designID") == TWIN["designID"] and meta.get("approvedMeasurements") == 0
            and meta.get("outputProvenance") == "SIMULATED" and meta.get("scenarios") == len(summary), "meta")
    return {"status": "PASS", "scenarios": len(summary)}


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
