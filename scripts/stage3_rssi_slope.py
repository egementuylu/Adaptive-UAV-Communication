"""CP TWIN 004 Stage 3: relative RSSI slope and scatter per RFD868x flight.

Purpose
  The first link between the twin and real data that the owner allows: inside
  ONE measured flight, how fast does the raw RSSI fall with log-distance, and
  how much does it scatter around that line? Design frozen before any value:
  config/stage3_rssi_slope_design.json (S3-RSSI-SLOPE-V1).

Theory
  Log-distance model: received power = c - n * 10 log10(d/d0) + X.
  The RSSI is a raw modem number whose scale k [raw/dB] and offset are NOT
  established for the RFD868x, so we fit the raw value directly:
      y = a + s * x,   x = 10 log10(d/d0)            (ordinary least squares)
  s = -k * n is a FITTED (RFD868x) slope in raw units per dB of log-distance;
  the residual standard deviation sigma is the scatter in raw units. Only if
  k were 1.9 (Si1000 SiK, LITERATURE, not established here) would
  n = -s / 1.9 and sigma / 1.9 be in dB; this is printed as a conditional.

Inputs   RAD (RSSI, RemRSSI), GPS, ARM, ATT records of a DataFlash log
         (read-only, pymavlink), the frozen design.
Outputs  (written to a NEW folder outside the repository, no coordinates)
  fit-results.json   per flight, field and variant: s, CI, sigma, N, R^2, span
  binned.csv         per flight and field: x bin, median y, count
  rssi-slope.png     scatter and fitted lines per flight and field
Validation  scripts/test_stage3_rssi_slope.py (hand data, filters, bootstrap).
Source   CP TWIN 004 Stage 3; owner decision 2026-11-26 (narrow scope).

Usage: python scripts/stage3_rssi_slope.py B0.BIN B1.BIN OUTDIR
"""
import bisect
import contextlib
import hashlib
import io
import json
import math
import pathlib
import random
import statistics
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
DESIGN = json.loads((ROOT / "config" / "stage3_rssi_slope_design.json").read_text(encoding="utf-8"))
sys.path.insert(0, str(ROOT / "scripts"))
from week13_extract_trajectory import armed_intervals, az_el_range, enu  # noqa: E402


# ---------------------------------------------------------------- pure maths
def ols(x, y):
    """Least squares y = a + s x. Returns (a, s, sigma, r2)."""
    n = len(x)
    if n < 3:
        raise ValueError("at least three samples needed")
    mx, my = sum(x) / n, sum(y) / n
    sxx = sum((v - mx) ** 2 for v in x)
    if sxx <= 0:
        raise ValueError("x has no spread")
    s = sum((u - mx) * (v - my) for u, v in zip(x, y)) / sxx
    a = my - s * mx
    res = [v - (a + s * u) for u, v in zip(x, y)]
    sse = sum(r * r for r in res)
    syy = sum((v - my) ** 2 for v in y)
    sigma = math.sqrt(sse / (n - 2))
    r2 = 1 - sse / syy if syy > 0 else float("nan")
    return a, s, sigma, r2


def block_bootstrap_slope(x, y, block, reps, seed):
    """Percentile 95 % CI of the slope, moving blocks of consecutive samples."""
    n = len(x)
    if n < block:
        raise ValueError("fewer samples than one block")
    rng = random.Random(seed)
    starts = n - block + 1
    k = math.ceil(n / block)
    slopes = []
    for _ in range(reps):
        idx = []
        for _ in range(k):
            b = rng.randrange(starts)
            idx.extend(range(b, b + block))
        idx = idx[:n]
        xs, ys = [x[i] for i in idx], [y[i] for i in idx]
        try:
            slopes.append(ols(xs, ys)[1])
        except ValueError:
            continue
    slopes.sort()
    lo = slopes[int(0.025 * (len(slopes) - 1))]
    hi = slopes[int(math.ceil(0.975 * (len(slopes) - 1)))]
    return lo, hi, len(slopes)


def binned_medians(x, y, width=1.0, min_count=5):
    """(bin centre, median y, count) for 1 dB bins of x with enough samples."""
    bins = {}
    for u, v in zip(x, y):
        bins.setdefault(math.floor(u / width), []).append(v)
    out = []
    for b in sorted(bins):
        if len(bins[b]) >= min_count:
            out.append(((b + 0.5) * width, statistics.median(bins[b]), len(bins[b])))
    return out


def latest(times, t):
    """Index of the latest time <= t, or -1."""
    return bisect.bisect_right(times, t) - 1


def select(samples, inc):
    """Apply the frozen inclusion rules to paired samples (dicts)."""
    out = []
    for s in samples:
        if s["gpsStatus"] < inc["gpsStatusMin"] or s["gpsAge_s"] > inc["gpsMaxAge_s"]:
            continue
        if s["range_m"] < inc["minRange_m"] or s["rssi"] <= 0 or s["remrssi"] <= 0:
            continue
        lim = inc.get("maxAbsRoll_deg")
        if lim is not None and (s["roll_deg"] is None or abs(s["roll_deg"]) > lim):
            continue
        out.append(s)
    return out


def fit(samples, field, d0, ci):
    x = [10 * math.log10(s["range_m"] / d0) for s in samples]
    y = [float(s[field]) for s in samples]
    a, slope, sigma, r2 = ols(x, y)
    lo, hi, used = block_bootstrap_slope(x, y, ci["block"], ci["reps"], ci["seed"])
    k = DESIGN["conditionalScale"]["rawPerDb"]
    return dict(N=len(x), slope_raw_per_dB=slope, slopeCI95=[lo, hi], bootstrapReps=used,
                intercept_raw_at_d0=a, sigma_raw=sigma, r2=r2,
                xSpan_dB=[min(x), max(x)], rangeSpan_m=[min(s["range_m"] for s in samples),
                                                        max(s["range_m"] for s in samples)],
                conditional_if_1p9_raw_per_dB=dict(n=-slope / k, nCI95=[-hi / k, -lo / k], sigma_dB=sigma / k,
                                                   label="CONDITIONAL on an unverified scale; not a result"),
                provenance="FITTED (RFD868x)")


# ------------------------------------------------------------- log reading
def read(path):
    """Paired RAD samples of the longest armed interval (read-only)."""
    from pymavlink import mavutil
    rad, gps, arm, att = [], [], [], []
    sink = io.StringIO()
    with contextlib.redirect_stdout(sink), contextlib.redirect_stderr(sink):
        log = mavutil.mavlink_connection(str(path), dialect="ardupilotmega")
        while True:
            m = log.recv_match(type=["RAD", "GPS", "ARM", "ATT"], blocking=False)
            if m is None:
                break
            t = m.get_type()
            if t == "RAD":
                rad.append((m.TimeUS, m.RSSI, m.RemRSSI, m.Noise, m.RemNoise))
            elif t == "GPS":
                gps.append((m.TimeUS, m.Status, m.Lat, m.Lng, m.Alt))
            elif t == "ARM":
                arm.append((m.TimeUS, m.ArmState))
            else:
                att.append((m.TimeUS, m.Roll))
    if gps:   # design inclusion.attCorruption: drop ATT records outside the GPS time span
        att = [a for a in att if gps[0][0] <= a[0] <= gps[-1][0]]
    for name, seq in (("RAD", rad), ("GPS", gps), ("ATT", att)):
        if any(b[0] <= a[0] for a, b in zip(seq, seq[1:])):
            raise ValueError(f"{name} TimeUS must strictly increase")
    fixed = [g for g in gps if g[1] >= 3]
    start, end = max(armed_intervals(arm, fixed[-1][0]), key=lambda iv: iv[1] - iv[0])
    inside = [g for g in fixed if start <= g[0] <= end]
    station = (inside[0][2], inside[0][3], inside[0][4])
    gt, at = [g[0] for g in gps], [a[0] for a in att]
    out = []
    for t, rssi, rem, noise, remnoise in rad:
        if not start <= t <= end:
            continue
        g = latest(gt, t)
        if g < 0:
            continue
        _t, status, lat, lon, alt = gps[g]
        e, n, u = enu((lat, lon, alt), station)
        _az, _el, rng = az_el_range(e, n, u)
        k = latest(at, t)
        out.append(dict(t_s=(t - start) / 1e6, rssi=rssi, remrssi=rem, noise=noise, remnoise=remnoise,
                        gpsStatus=status, gpsAge_s=(t - _t) / 1e6, range_m=rng,
                        roll_deg=att[k][1] if k >= 0 else None))
    return out


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def git(*args):
    return subprocess.run(["git", "-C", str(ROOT), *args], capture_output=True, text=True, check=True).stdout.strip()


def main(args):
    if len(args) != 3:
        print(__doc__)
        return 2
    logs, out = [pathlib.Path(a) for a in args[:2]], pathlib.Path(args[2]).resolve()
    if out == ROOT or ROOT in out.parents:
        raise SystemExit("Refusing to write inside the repository.")
    if git("status", "--porcelain"):
        raise SystemExit("Source tree must be clean and committed.")
    out.mkdir(parents=True, exist_ok=False)
    inc0, m = DESIGN["inclusion"], DESIGN["model"]
    ci = dict(block=10, reps=2000, seed=20261126)
    variants = [("nominal", dict(inc0))]
    for v in DESIGN["sensitivity"]:
        if v["name"] == "binnedMedian":
            continue
        inc = dict(inc0)
        inc.update({k: v[k] for k in v if k != "name"})
        variants.append((v["name"], inc))
    result = dict(designID=DESIGN["designID"], sourceSHA=git("rev-parse", "HEAD"),
                  sourceTree=git("rev-parse", "HEAD^{tree}"), outputProvenance="FITTED (RFD868x)",
                  rssiToDbm="NOT_ESTABLISHED", transferToRfd900x="NOT_ALLOWED", flights={})
    binned_rows, plot = ["flight,field,x_dB,medianRaw,count"], {}
    for flight, path in zip(DESIGN["flights"], logs):
        digest = sha256(path)
        if digest != flight["sha256"]:
            raise SystemExit(f"{path.name}: SHA-256 does not match the design")
        paired = read(path)
        r = dict(file=flight["file"], sha256=digest, radInArmedInterval=len(paired), variants={})
        for name, inc in variants:
            sel = select(paired, inc)
            r["variants"][name] = dict(selected=len(sel), inclusion=inc,
                                       rssi=fit(sel, "rssi", m["d0_m"], ci),
                                       remrssi=fit(sel, "remrssi", m["d0_m"], ci))
        sel = select(paired, inc0)
        bm = {}
        for field in ("rssi", "remrssi"):
            x = [10 * math.log10(s["range_m"] / m["d0_m"]) for s in sel]
            y = [float(s[field]) for s in sel]
            b = binned_medians(x, y)
            a, s, sigma, r2 = ols([c for c, _, _ in b], [v for _, v, _ in b])
            bm[field] = dict(bins=len(b), slope_raw_per_dB=s, sigmaOfMedians_raw=sigma, r2=r2)
            binned_rows += [f"{flight['tag']},{field},{c:.3f},{v:g},{n}" for c, v, n in b]
            plot[(flight["tag"], field)] = (x, y, r["variants"]["nominal"][field])
        r["variants"]["binnedMedian"] = bm
        r["noiseCheck"] = dict(
            minRssiMinusNoise_raw=min(s["rssi"] - s["noise"] for s in sel),
            minRemRssiMinusRemNoise_raw=min(s["remrssi"] - s["remnoise"] for s in sel))
        result["flights"][flight["tag"]] = r
    (out / "fit-results.json").write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    (out / "binned.csv").write_text("\n".join(binned_rows) + "\n", encoding="utf-8")
    try:
        draw(plot, out / "rssi-slope.png")
    except ImportError:
        pass
    for tag, r in result["flights"].items():
        v = r["variants"]["nominal"]
        for field in ("rssi", "remrssi"):
            f = v[field]
            print(f"{tag} {field:8s} N={f['N']:4d} s={f['slope_raw_per_dB']:+.3f} "
                  f"[{f['slopeCI95'][0]:+.3f},{f['slopeCI95'][1]:+.3f}] raw/dB  sigma={f['sigma_raw']:.2f} raw  "
                  f"R2={f['r2']:.2f}")
    return 0


def draw(plot, path):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    fig, axes = plt.subplots(2, 2, figsize=(10, 7), sharex=True)
    for ax, ((tag, field), (x, y, f)) in zip(axes.flat, sorted(plot.items())):
        ax.scatter(x, y, s=4, alpha=0.4, color="#4a6fa5")
        xs = [min(x), max(x)]
        ax.plot(xs, [f["intercept_raw_at_d0"] + f["slope_raw_per_dB"] * u for u in xs], color="#c0392b")
        ax.set_title(f"{tag} {field}: s = {f['slope_raw_per_dB']:+.2f} raw/dB, sigma = {f['sigma_raw']:.1f} raw",
                     fontsize=9)
        ax.set_ylabel("raw RSSI [-]")
        ax.grid(alpha=0.3)
    for ax in axes[1]:
        ax.set_xlabel("10 log10(d / 100 m) [dB]")
    fig.suptitle("RFD868x relative RSSI vs log-distance, FITTED (RFD868x), not RFD900x", fontsize=10)
    fig.tight_layout()
    fig.savefig(path, dpi=110)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
