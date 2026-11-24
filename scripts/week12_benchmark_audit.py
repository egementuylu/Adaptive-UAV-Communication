"""Independent all-row audit of the W12-4 fixed-vs-adaptive pack (Python only).

Recomputes, from config/week12_benchmark_design.json and the design texts
(WEEK12_ADAPTER_DESIGN.md, WEEK12_W4_RESULT.md), WITHOUT any MATLAB code:
  events.csv            adapter replay (week12_adapter_expectations.replay)
  segments.csv          boundaries, rates and the exact fluid queue per segment
  summary.csv           every metric
  convergence.csv       the Week11 discrete queue at 1/0.1/0.01/0.001 s
  convergence_verdict.csv
and compares every numeric field (abs 1e-6 + rel 1e-9) and every text/flag
field exactly. Then, like week12_kernel_preview_audit.py, it verifies the
stored manifest and the source commit-tree identity of an archived pack.

Usage:
  python scripts/week12_benchmark_audit.py FOLDER             archived pack
  python scripts/week12_benchmark_audit.py FOLDER --manifest  audit + write manifest
"""
import bisect
import csv
import hashlib
import json
import math
import pathlib
import re
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import week12_adapter_expectations as adapter  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[1]
CFG = adapter.CFG
P = CFG["inherited"]
T_END = CFG["scoringHorizon"]["end_s"]
X = P["wireExpansion"]
B = P["buffer_bits"]
LADDER = CFG["ladder_bps"]
PRE = CFG["policies"]["adaptive"]["initialPayload_bps"]
FILES = ["events.csv", "segments.csv", "summary.csv", "convergence.csv", "convergence_verdict.csv", "experiment.json"]


def require(ok, what):
    if not ok:
        raise ValueError(what)


# ---------------------------------------------------------------- queue models
def fluid(edges, lam, mu, q):
    """Exact piecewise-linear fluid tail-drop queue (WEEK12_W4_RESULT.md)."""
    rows = []
    for k in range(len(lam)):
        tau = edges[k + 1] - edges[k]
        if lam[k] > mu[k]:
            g = lam[k] - mu[k]
            t_full = min(tau, (B - q) / g)
            q_end = q + g * t_full
            served, dropped = mu[k] * tau, g * (tau - t_full)
            backlog = (q + q_end) / 2 * t_full + q_end * (tau - t_full)
            peak, over = q_end, tau
        else:
            d = mu[k] - lam[k]
            t_empty = min(tau, q / d) if d > 0 else tau
            q_end = q - d * t_empty
            served, dropped = lam[k] * tau + (q - q_end), 0.0
            backlog = (q + q_end) / 2 * t_empty
            peak, over = q, 0.0
        rows.append(dict(queueStart_bits=q, arrived_bits=lam[k] * tau, dropped_bits=dropped,
                         served_bits=served, queueEnd_bits=q_end, backlog_bit_s=backlog,
                         peak_bits=peak, overload_s=over))
        q = q_end
    return rows


def discrete(edges, lam, mu, q):
    """Week11 step model: admit the step's arrivals first, then serve."""
    dropped = served = backlog = 0.0
    for k in range(len(lam)):
        dt = edges[k + 1] - edges[k]
        a, cap = lam[k] * dt, mu[k] * dt
        admit = min(a, B - q)
        top = q + admit
        s = min(top, cap)
        end = top - s
        dropped += a - admit
        served += s
        if mu[k] > 0 and top <= cap:
            backlog += top * top / (2 * mu[k])
        else:
            backlog += (top + end) / 2 * dt
        q = end
    return dropped, served, q, backlog


# ---------------------------------------------------------------- run model
def truth_at(segs, t):
    return next(c for s, e, c in segs if s <= t < e)


def restoration(case):
    """Frozen definition (WEEK12_W4_RESULT.md): (time or None, restored?)."""
    segs = case["truthSegments"]
    bad = [i for i, (_s, _e, c) in enumerate(segs) if c < P["healthyCapacity_bps"]]
    if bad:
        i = bad[-1]
        return (segs[i][1], True) if i < len(segs) - 1 else (segs[i][0], False)
    faults = case["observationFaults"]
    if faults:
        return max(f["metricTimeAtOrBefore_s"] for f in faults), True
    return None, False


def run_case(case):
    events = adapter.replay(case)
    acts = [e[0] for e in events if e[0] < T_END]
    changes = [s for s, _e, _c in case["truthSegments"] if 0 < s < T_END]
    edges = sorted(set([0.0] + [float(i) for i in range(1, int(T_END))] + changes + acts + [float(T_END)]))
    out = {}
    for policy in ("fixed", "adaptive"):
        mids = [(a + b) / 2 for a, b in zip(edges, edges[1:])]
        rate, status = [], []
        for m in mids:
            if policy == "fixed":
                rate.append(CFG["policies"]["fixed"]["payload_bps"]); status.append("FIXED")
                continue
            last = [e for e in events if e[0] <= m]
            rate.append(last[-1][3] if last else PRE)
            status.append(last[-1][5] if last else "INITIAL")
        lam = [r * X for r in rate]
        mu = [truth_at(case["truthSegments"], m) for m in mids]
        ref = fluid(edges, lam, mu, P["initialQueue_bits"])
        out[policy] = dict(edges=edges, rate=rate, status=status, lam=lam, mu=mu, ref=ref)
    return events, out


def metrics(case, run):
    edges, rate, status, ref = run["edges"], run["rate"], run["status"], run["ref"]
    dt = [b - a for a, b in zip(edges, edges[1:])]
    diffs = [b - a for a, b in zip(rate, rate[1:])]
    restore, ok = restoration(case)
    delay, censored = math.nan, 0
    if ok:
        spanning = [k for k in range(len(dt)) if edges[k] < restore < edges[k + 1]]
        later = [k for k in range(len(dt)) if edges[k] >= restore - 1e-12 and rate[k] == PRE]
        if spanning and rate[spanning[0]] == PRE:
            delay = 0.0
        elif later:
            delay = edges[later[0]] - restore
        else:
            censored = 1
    elif restore is not None:
        censored = 1
    m = {
        "offeredPayload_bits": sum(r * d for r, d in zip(rate, dt)),
        "deliveredPayload_bits": sum(x["served_bits"] for x in ref) / X,
        "dropped_bits": sum(x["dropped_bits"] for x in ref),
        "residualQueue_bits": ref[-1]["queueEnd_bits"],
        "integratedBacklog_bit_s": sum(x["backlog_bit_s"] for x in ref),
        "peakQueue_bits": max(x["peak_bits"] for x in ref),
        "overloadDuration_s": sum(x["overload_s"] for x in ref),
        "bitrateSwitchCount": sum(1 for d in diffs if d != 0),
        "decreaseCount": sum(1 for d in diffs if d < 0),
        "increaseCount": sum(1 for d in diffs if d > 0),
        "suspendedDuration_s": sum(d for d, r, s in zip(dt, rate, status) if r == 0 and s != "UNKNOWN"),
        "unknownDuration_s": sum(d for d, s in zip(dt, status) if s == "UNKNOWN"),
        "restoration_s": math.nan if restore is None else restore,
        "recoveryDelay_s": delay,
        "censored": censored,
        "horizon_s": edges[-1],
    }
    for v in LADDER:
        m[f"timeAt_{v}_bps_s"] = sum(d for d, r in zip(dt, rate) if r == v)
    return m


def convergence(case, run):
    rows, prev = [], None
    edges, rate = run["edges"], run["rate"]
    ref = run["ref"]
    ref_tot = (sum(x["dropped_bits"] for x in ref), sum(x["served_bits"] for x in ref),
               ref[-1]["queueEnd_bits"], sum(x["backlog_bit_s"] for x in ref))
    offered = sum(x["arrived_bits"] for x in ref)
    for h in CFG["queueReference"]["refinementSteps_s"]:
        n = int(round(T_END / h))
        grid = sorted(set([round(i) * h for i in range(n + 1)] + edges))
        e = [grid[0]]
        for t in grid[1:]:
            if t - e[-1] > 1e-12:
                e.append(t)
        mids = [(a + b) / 2 for a, b in zip(e, e[1:])]
        lam = [rate[bisect.bisect_right(edges, m) - 1] * X for m in mids]
        mu = [truth_at(case["truthSegments"], m) for m in mids]
        tot = discrete(e, lam, mu, P["initialQueue_bits"])
        pair = [math.nan] * 3 if prev is None else [abs(tot[i] - prev[i]) for i in range(3)]
        rows.append(dict(step_s=h, segments=len(e) - 1, dropped_bits=tot[0], served_bits=tot[1],
                         residual_bits=tot[2], backlog_bit_s=tot[3], refDropped_bits=ref_tot[0],
                         refServed_bits=ref_tot[1], refResidual_bits=ref_tot[2], refBacklog_bit_s=ref_tot[3],
                         offered_bits=offered, pairDiffDropped_bits=pair[0], pairDiffServed_bits=pair[1],
                         pairDiffResidual_bits=pair[2]))
        prev = tot
    return rows


# ---------------------------------------------------------------- comparison
def close(a, b):
    if math.isnan(a) or math.isnan(b):
        return math.isnan(a) and math.isnan(b)
    return abs(a - b) <= 1e-6 + 1e-9 * max(abs(a), abs(b))


def num(x):
    return math.nan if x in ("NaN", "") else float(x)


def compare(rows, expected, keys_text, keys_num, what):
    require(len(rows) == len(expected), f"{what} row count {len(rows)} != {len(expected)}")
    for i, (r, e) in enumerate(zip(rows, expected)):
        for k in keys_text:
            require(str(r[k]) == str(e[k]), f"{what} row {i + 1} {k}: {r[k]} != {e[k]}")
        for k in keys_num:
            require(close(num(r[k]), float(e[k])), f"{what} row {i + 1} {k}: {r[k]} != {e[k]}")


def read(folder, name):
    with open(pathlib.Path(folder) / name, newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def audit(folder):
    ev_rows, seg_rows, sum_rows, con_rows, ver_rows = [], [], [], [], []
    for case in CFG["cases"]:
        cid = case["caseID"]
        events, runs = run_case(case)
        for i, (t, kind, num_, rate, count, status) in enumerate(events, 1):
            ev_rows.append(dict(caseID=cid, eventIndex=i, time_s=t, kind=kind, probeNumber=num_, rate_bps=rate,
                                recoveryCount=count, status=status, afterHorizon=int(t > T_END)))
        for policy in ("fixed", "adaptive"):
            run = runs[policy]
            for k, ref in enumerate(run["ref"], 1):
                seg_rows.append(dict(caseID=cid, policy=policy, segment=k, start_s=run["edges"][k - 1],
                                     end_s=run["edges"][k], payload_bps=run["rate"][k - 1],
                                     adapterStatus=run["status"][k - 1], arrival_bps=run["lam"][k - 1],
                                     service_bps=run["mu"][k - 1], **ref))
            sum_rows.append(dict(caseID=cid, policy=policy, **metrics(case, run)))
            conv = convergence(case, run)
            for c in conv:
                con_rows.append(dict(caseID=cid, policy=policy, **c))
            rule = CFG["queueReference"]["convergence"]
            f = conv[-1]
            pair_ok = all(f[k] <= rule["finestPairRelativeToOffered"] * f["offered_bits"]
                          for k in ("pairDiffDropped_bits", "pairDiffServed_bits", "pairDiffResidual_bits"))
            if f["refBacklog_bit_s"] > 0:
                note = "CHECKED"
                back_ok = abs(f["backlog_bit_s"] - f["refBacklog_bit_s"]) <= rule["integratedBacklogRelativeToReference"] * f["refBacklog_bit_s"]
            else:
                note, back_ok = "NOT_APPLICABLE_REFERENCE_ZERO", True
            ver_rows.append(dict(caseID=cid, policy=policy, finestStep_s=f["step_s"], finestPairOK=int(pair_ok),
                                 backlogCheck=note, backlogOK=int(back_ok),
                                 verdict="CONVERGED" if pair_ok and back_ok else "NOT_CONVERGED",
                                 dropped1s_bits=conv[0]["dropped_bits"], droppedFinest_bits=f["dropped_bits"],
                                 droppedReference_bits=f["refDropped_bits"]))
    compare(read(folder, "events.csv"), ev_rows, ["caseID", "kind", "status"],
            ["eventIndex", "time_s", "probeNumber", "rate_bps", "recoveryCount", "afterHorizon"], "events")
    compare(read(folder, "segments.csv"), seg_rows, ["caseID", "policy", "adapterStatus"],
            [k for k in seg_rows[0] if k not in ("caseID", "policy", "adapterStatus")], "segments")
    compare(read(folder, "summary.csv"), sum_rows, ["caseID", "policy"],
            [k for k in sum_rows[0] if k not in ("caseID", "policy")], "summary")
    pair_keys = ("pairDiffDropped_bits", "pairDiffServed_bits", "pairDiffResidual_bits")
    compare(read(folder, "convergence.csv"), con_rows, ["caseID", "policy"],
            [k for k in con_rows[0] if k not in ("caseID", "policy") + pair_keys], "convergence")
    # pairDiff = |a - b| of two sums of ~1e7..1e8 bits accumulated over up to
    # 20000 steps; summation order alone moves it by ~1e-5 bit. Compare it
    # against a tolerance scaled by the offered bits (1e-12 relative), far
    # below the precommitted 1e-3 x offered convergence threshold.
    for i, (r, e) in enumerate(zip(read(folder, "convergence.csv"), con_rows)):
        for k in pair_keys:
            got, want = num(r[k]), e[k]
            same = (math.isnan(got) and math.isnan(want)) or abs(got - want) <= 1e-6 + 1e-12 * e["offered_bits"]
            require(same, f"convergence row {i + 1} {k}: {r[k]} != {want}")
    compare(read(folder, "convergence_verdict.csv"), ver_rows, ["caseID", "policy", "backlogCheck", "verdict"],
            ["finestStep_s", "finestPairOK", "backlogOK", "dropped1s_bits", "droppedFinest_bits",
             "droppedReference_bits"], "verdict")
    meta = json.loads((pathlib.Path(folder) / "experiment.json").read_text(encoding="utf-8"))
    require(meta.get("designID") == "W12-4-FIXED-VS-ADAPTIVE-V1", "designID")
    require(meta.get("inputProvenance") == "ASSUMED" and meta.get("approvedMeasurements") == 0, "provenance")
    require(meta.get("scope") == "SYNTHETIC_SERVICE_PROXY_NO_QOE", "scope")
    for key, rows in (("eventRows", ev_rows), ("segmentRows", seg_rows), ("summaryRows", sum_rows),
                      ("convergenceRows", con_rows)):
        require(meta.get(key) == len(rows), key)
    require(meta.get("convergedPairs") == sum(r["verdict"] == "CONVERGED" for r in ver_rows), "convergedPairs")
    return dict(status="PASS", events=len(ev_rows), segments=len(seg_rows), summary=len(sum_rows),
                convergence=len(con_rows), converged=meta["convergedPairs"])


# ---------------------------------------------------------------- archive checks
def verify_manifest(folder):
    folder = pathlib.Path(folder)
    path = folder / "manifest.json"
    require(path.is_file(), "manifest missing")
    stored = json.loads(path.read_text(encoding="utf-8")).get("files")
    require(isinstance(stored, dict) and stored, "manifest format")
    present = sorted(p.name for p in folder.iterdir() if p.is_file() and p.name != "manifest.json")
    require(sorted(stored) == present, "manifest file set")
    for name in present:
        require(hashlib.sha256((folder / name).read_bytes()).hexdigest() == stored[name], "manifest hash " + name)
    return stored


def verify_identity(folder, repo=ROOT):
    m = json.loads((pathlib.Path(folder) / "experiment.json").read_text(encoding="utf-8"))
    sha, tree = m.get("sourceSHA"), m.get("sourceTree")
    for v in (sha, tree):
        require(isinstance(v, str) and re.fullmatch("[a-f0-9]{40}", v), "identity")

    def git(*args):
        r = subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True)
        return r.stdout.strip() if r.returncode == 0 else None

    require(git("cat-file", "-t", sha) == "commit", "sourceSHA is not a commit in this repository")
    require(git("rev-parse", sha + "^{tree}") == tree, "sourceTree does not match sourceSHA")


def write_manifest(folder):
    folder = pathlib.Path(folder)
    files = {p.name: hashlib.sha256(p.read_bytes()).hexdigest()
             for p in sorted(folder.iterdir()) if p.is_file() and p.name != "manifest.json"}
    (folder / "manifest.json").write_text(json.dumps({"files": files}, indent=2) + "\n", encoding="utf-8", newline="\n")
    return "WRITTEN"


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
