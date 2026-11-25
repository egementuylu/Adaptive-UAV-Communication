"""W13-1: station-relative trajectory from a DataFlash log (read-only).

Purpose
  Turn the GPS track of a real flight (B0 00000030.BIN, B1 00000143.BIN) into
  an ENU table relative to an ASSUMED ground station at the arming point, and
  pick the analysis windows with the rule frozen in docs/weekly/WEEK13_PLAN.md.

Theory
  WGS84 geodetic -> ECEF -> local ENU at the station (exact rotation, the same
  maths as src/geometry/wgs84GeodeticToEcef.m and ecefDeltaToEnu.m).
  Azimuth clockwise from North, elevation above the local horizon.

Rules (frozen before scoring)
  * Station = first 3D-fix GPS sample (Status >= 3) at or after the start of
    the LONGEST armed interval. ASSUMED: the real ground station position was
    not logged.
  * Only 3D-fix samples inside that armed interval are used; nothing is
    interpolated, sorted or smoothed. TimeUS must strictly increase.
  * Window A "max-rate": among 120 s windows starting at every sample, the one
    with the largest 95th percentile of |d azimuth / dt| over samples with
    range > 30 m (ties: earliest).
  * Window B "closest-pass": 120 s centred on the minimum range among samples
    with range > 30 m, shifted to stay inside the armed interval.

Outputs (written OUTSIDE the repository; coordinates are never committed)
  <out>/<tag>_track.csv    time_s, E_m, N_m, U_m, range_m, az_deg, el_deg,
                           groundSpeed_m_s (time_s from the station sample)
  <out>/<tag>_summary.json windows, counts, SHA-256 and size of the log and
                           the CSV (no coordinates) - this file may be shared

Usage: python scripts/week13_extract_trajectory.py LOG.BIN OUTDIR TAG
"""
import bisect
import csv
import hashlib
import json
import math
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
A_WGS84 = 6378137.0
F_WGS84 = 1 / 298.257223563
E2 = F_WGS84 * (2 - F_WGS84)
WINDOW_S = 120.0
MIN_RANGE_M = 30.0


def ecef(lat_deg, lon_deg, h_m):
    lat, lon = math.radians(lat_deg), math.radians(lon_deg)
    n = A_WGS84 / math.sqrt(1 - E2 * math.sin(lat) ** 2)
    return ((n + h_m) * math.cos(lat) * math.cos(lon),
            (n + h_m) * math.cos(lat) * math.sin(lon),
            (n * (1 - E2) + h_m) * math.sin(lat))


def enu(point, station):
    """ENU [m] of a geodetic point relative to a geodetic station."""
    x, y, z = ecef(*point)
    x0, y0, z0 = ecef(*station)
    dx, dy, dz = x - x0, y - y0, z - z0
    lat, lon = math.radians(station[0]), math.radians(station[1])
    e = -math.sin(lon) * dx + math.cos(lon) * dy
    n = -math.sin(lat) * math.cos(lon) * dx - math.sin(lat) * math.sin(lon) * dy + math.cos(lat) * dz
    u = math.cos(lat) * math.cos(lon) * dx + math.cos(lat) * math.sin(lon) * dy + math.sin(lat) * dz
    return e, n, u


def az_el_range(e, n, u):
    h = math.hypot(e, n)
    rng = math.sqrt(h * h + u * u)
    az = math.degrees(math.atan2(e, n)) % 360 if h > 0 else float("nan")
    el = math.degrees(math.atan2(u, h)) if rng > 0 else float("nan")
    return az, el, rng


def read_log(path):
    """(gps rows, arm events) from a DataFlash log, read-only."""
    from pymavlink import mavutil  # imported here so the pure functions test without it
    import contextlib
    import io
    gps, arm = [], []
    # pymavlink prints damaged-block notices while indexing and reading
    with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
        log = mavutil.mavlink_connection(str(path), dialect="ardupilotmega")
        while True:
            m = log.recv_match(type=["GPS", "ARM"], blocking=False)
            if m is None:
                break
            if m.get_type() == "GPS":
                gps.append((m.TimeUS, m.Status, m.Lat, m.Lng, m.Alt, m.Spd))
            else:
                arm.append((m.TimeUS, m.ArmState))
    return gps, arm


def armed_intervals(arm, end_us):
    out, on = [], None
    for t, state in arm:
        if state == 1 and on is None:
            on = t
        elif state == 0 and on is not None:
            out.append((on, t))
            on = None
    if on is not None:
        out.append((on, end_us))
    return out


def track(gps, arm):
    """Station-relative samples of the longest armed interval."""
    fixed = [g for g in gps if g[1] >= 3]
    if any(b[0] <= a[0] for a, b in zip(fixed, fixed[1:])):
        raise ValueError("TimeUS must strictly increase")
    start, end = max(armed_intervals(arm, fixed[-1][0]), key=lambda iv: iv[1] - iv[0])
    inside = [g for g in fixed if start <= g[0] <= end]
    station = (inside[0][2], inside[0][3], inside[0][4])
    rows = []
    for t, _st, lat, lon, alt, spd in inside:
        e, n, u = enu((lat, lon, alt), station)
        az, el, rng = az_el_range(e, n, u)
        rows.append(dict(time_s=(t - inside[0][0]) / 1e6, E_m=e, N_m=n, U_m=u,
                         range_m=rng, az_deg=az, el_deg=el, groundSpeed_m_s=spd))
    return rows


def az_rates(rows):
    """(time_s, |d az/dt| [deg/s]) between consecutive samples, range > 30 m."""
    out = []
    for a, b in zip(rows, rows[1:]):
        if a["range_m"] > MIN_RANGE_M and b["range_m"] > MIN_RANGE_M:
            d = (b["az_deg"] - a["az_deg"] + 180) % 360 - 180
            out.append((b["time_s"], abs(d) / (b["time_s"] - a["time_s"])))
    return out


def p95(values):
    v = sorted(values)
    return v[min(len(v) - 1, int(math.ceil(0.95 * len(v))) - 1)] if v else float("nan")


def windows(rows):
    """Frozen window rule; returns dict name -> (start_s, end_s, statistic)."""
    t_end = rows[-1]["time_s"]
    rates = az_rates(rows)
    rate_t = [t for t, _ in rates]
    best = None
    for r in rows:
        s = r["time_s"]
        if s + WINDOW_S > t_end:
            break
        lo, hi = bisect.bisect_left(rate_t, s), bisect.bisect_right(rate_t, s + WINDOW_S)
        stat = p95([x for _, x in rates[lo:hi]])
        if best is None or stat > best[2]:
            best = (s, s + WINDOW_S, stat)
    far = [r for r in rows if r["range_m"] > MIN_RANGE_M]
    closest = min(far, key=lambda r: (r["range_m"], r["time_s"]))
    s = min(max(0.0, closest["time_s"] - WINDOW_S / 2), t_end - WINDOW_S)
    return {"maxRate": best, "closestPass": (s, s + WINDOW_S, closest["range_m"])}


def sha256(path):
    return hashlib.sha256(pathlib.Path(path).read_bytes()).hexdigest()


def main(args):
    if len(args) != 3:
        print(__doc__)
        return 2
    log, out, tag = pathlib.Path(args[0]), pathlib.Path(args[1]).resolve(), args[2]
    if out == ROOT or ROOT in out.parents:
        raise SystemExit("Refusing to write coordinates inside the repository.")
    out.mkdir(parents=True, exist_ok=True)
    rows = track(*read_log(log))
    csv_path = out / f"{tag}_track.csv"
    with open(csv_path, "x", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
        w.writeheader()
        for r in rows:
            w.writerow({k: (f"{v:.6f}" if isinstance(v, float) else v) for k, v in r.items()})
    win = windows(rows)
    summary = {
        "designID": "W13-TRAJECTORY-V1", "tag": tag, "stationAssumption": "first 3D fix of the longest armed interval",
        "samples": len(rows), "duration_s": rows[-1]["time_s"],
        "maxRange_m": max(r["range_m"] for r in rows),
        "windows": {k: {"start_s": v[0], "end_s": v[1], "statistic": v[2]} for k, v in win.items()},
        "log": {"name": log.name, "sha256": sha256(log), "bytes": log.stat().st_size},
        "track": {"name": csv_path.name, "sha256": sha256(csv_path), "bytes": csv_path.stat().st_size},
    }
    (out / f"{tag}_summary.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(summary["windows"]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
