#!/usr/bin/env python3
"""Week 3 carry-forward: read-only DataFlash QA for the canonical B0/B1 logs.

Owner: Student B (AI-assisted, Claude). Evidence channel: executed script.

What it does (read-only; raw logs are never modified):
  1. Verifies SHA-256 against the canonical identities in docs/data/FLIGHT_LOGS.md.
  2. Decodes selected DataFlash messages with pymavlink, keeping each record's
     zero-based per-type decoded index (`idx`) and the reader byte offset after
     decode (`off`). Parser "bad header" diagnostics are captured with offsets.
  3. Reports: parser-anomaly window contents, TimeUS regressions/implausible
     times with offsets, ARM-defined armed segments, RAD sampling, GPS quality,
     GPS age at RAD timestamps, GPS-time vs log-clock drift, counter behaviour,
     raw RAD distributions and horizontal/slant range from the home location.

What it does NOT do: no RSSI->dBm decoding, no RxErrors->packet-loss
conversion, no interpolation/resampling of outputs, no model fitting.
Range uses a spherical haversine (QA only, R=6371 km) and AMSL heights; it is
NOT the project WGS84 geometry chain and must not be used as model input.

Usage (repository root; Python 3.11+, pymavlink 2.4.50, numpy):
  python scripts/week03_dataflash_qa.py \
      data/raw/flight_logs/clean_rf/00000030.BIN \
      data/raw/flight_logs/competition/00000143.BIN > report.txt
"""
import contextlib
import hashlib
import importlib.metadata
import io
import os
import sys
import tempfile
from pathlib import Path

import numpy as np
from pymavlink import DFReader

EXPECTED_SHA256 = {
    '00000030.BIN': '8B51525E6BFA1658176F1A3FAA3B1D89476D9F2494BA6604AC32A8167DB38DAB',
    '00000143.BIN': '367B968691DE9653E12844C85FCE536F0FBE3002DD6F1697EE3458D97F3E76EE',
}
TYPES = ['RAD', 'ARM', 'GPS', 'GPA', 'POS', 'ATT', 'BAT', 'ORGN', 'MSG']
KEEP = {
    'RAD': ['TimeUS', 'RSSI', 'RemRSSI', 'TxBuf', 'Noise', 'RemNoise', 'RxErrors', 'Fixed'],
    'ARM': ['TimeUS', 'ArmState'],
    'GPS': ['TimeUS', 'I', 'Status', 'GMS', 'GWk', 'NSats', 'HDop', 'Lat', 'Lng', 'Alt', 'Spd'],
    'GPA': ['TimeUS', 'HAcc', 'VAcc', 'Delta'],
    'POS': ['TimeUS', 'Lat', 'Lng', 'Alt'],
    'ATT': ['TimeUS'],
    'BAT': ['TimeUS'],
    'ORGN': ['TimeUS', 'Type', 'Lat', 'Lng', 'Alt'],
    'MSG': ['TimeUS', 'Message'],
}
EARTH_RADIUS_QA_M = 6371000.0  # spherical QA approximation only
NEAR_DUPLICATE_US = 10_000     # RAD records closer than 10 ms
IMPLAUSIBLE_MARGIN_US = 60e6   # TimeUS > last RAD time + 60 s


def pct(values, ps=(0, 5, 50, 95, 100)):
    a = np.asarray(values, float)
    a = a[np.isfinite(a)]
    return [round(float(np.percentile(a, p)), 3) for p in ps] if a.size else None


def haversine_m(lat1, lon1, lat2, lon2):
    p1, p2 = np.radians(lat1), np.radians(lat2)
    dphi, dlam = p2 - p1, np.radians(np.asarray(lon2) - lon1)
    a = np.sin(dphi / 2) ** 2 + np.cos(p1) * np.cos(p2) * np.sin(dlam / 2) ** 2
    return 2 * EARTH_RADIUS_QA_M * np.arcsin(np.sqrt(a))


def decode(path: Path):
    digest = hashlib.sha256(path.read_bytes()).hexdigest().upper()
    if EXPECTED_SHA256.get(path.name) != digest:
        raise SystemExit(f'HASH MISMATCH or unknown file: {path.name} {digest}')
    captured = io.StringIO()
    rec = {t: [] for t in TYPES}
    # pymavlink may write parser diagnostics directly to file descriptor 2,
    # bypassing sys.stderr; capture at fd level so they stay out of the report.
    with tempfile.TemporaryFile(mode='w+b') as fd_capture, \
            contextlib.redirect_stdout(captured), contextlib.redirect_stderr(captured):
        saved_fd2 = os.dup(2)
        os.dup2(fd_capture.fileno(), 2)
        try:
            reader = DFReader.DFReader_binary(str(path))
            counters = {t: 0 for t in TYPES}
            while True:
                m = reader.recv_match(type=TYPES)
                if m is None:
                    break
                t = m.get_type()
                d = m.to_dict()
                row = {k: d.get(k) for k in KEEP[t]}
                row['idx'], row['off'] = counters[t], reader.offset
                counters[t] += 1
                rec[t].append(row)
        finally:
            sys.stderr.flush()
            os.dup2(saved_fd2, 2)
            os.close(saved_fd2)
        fd_capture.seek(0)
        diag_text = fd_capture.read().decode('utf-8', 'replace') + captured.getvalue()
    bad = [int(line.rsplit(' ', 1)[1]) for line in diag_text.splitlines()
           if line.startswith('bad header')]
    return digest, rec, bad


def armed_segments(arm_rows, t_end):
    out, t0 = [], None
    for r in arm_rows:
        if r['ArmState'] == 1 and t0 is None:
            t0 = r['TimeUS']
        elif r['ArmState'] == 0 and t0 is not None:
            out.append((t0, r['TimeUS'], 'closed'))
            t0 = None
    if t0 is not None:
        out.append((t0, t_end, 'OPEN_END_last_RAD'))
    return out


def report(path: Path):
    digest, R, bad = decode(path)
    print('=' * 72)
    print(f'{path.name}  sha256={digest}  bytes={path.stat().st_size}')
    print('counts:', {t: len(v) for t, v in R.items()})
    for m in R['MSG']:
        s = m['Message'] or ''
        if s.startswith(('Ardu', 'ChibiOS', 'CubeOrange')):
            print('  firmware/board MSG:', s)

    # Parser diagnostics
    if bad:
        lo, hi = min(bad), max(bad)
        print(f'parser bad-header bytes: {len(bad)}  span [{lo}, {hi}]')
        rad = R['RAD']
        before = [r for r in rad if r['off'] < lo]
        after = [r for r in rad if r['off'] > hi]
        if before and after:
            b, a = before[-1], after[0]
            print(f'  RAD bracketing window: idx {b["idx"]} (off {b["off"]}, t={b["TimeUS"]/1e6:.3f}s) '
                  f'-> idx {a["idx"]} (off {a["off"]}, t={a["TimeUS"]/1e6:.3f}s)')
        for t in ['RAD', 'GPS', 'POS', 'ATT', 'BAT']:
            inside = [r for r in R[t] if lo <= r['off'] <= hi]
            print(f'  {t} records decoded with offset inside span: {len(inside)}')
    else:
        print('parser bad-header bytes: 0')

    t_last_rad = max(r['TimeUS'] for r in R['RAD'])
    for t in ['RAD', 'GPS', 'GPA', 'POS', 'ATT', 'BAT']:
        rows = R[t]
        for i in range(1, len(rows)):
            if rows[i]['TimeUS'] < rows[i - 1]['TimeUS']:
                a, b = rows[i - 1], rows[i]
                print(f'  TIME REGRESSION {t}: idx {a["idx"]} (off {a["off"]}, T={a["TimeUS"]}) '
                      f'-> idx {b["idx"]} (off {b["off"]}, T={b["TimeUS"]})')
        imp = [r for r in rows if r['TimeUS'] > t_last_rad + IMPLAUSIBLE_MARGIN_US]
        for r in imp:
            print(f'  IMPLAUSIBLE TimeUS {t}: idx {r["idx"]} off {r["off"]} T={r["TimeUS"]}')

    homes = [o for o in R['ORGN'] if o['Type'] == 1]
    origins = [o for o in R['ORGN'] if o['Type'] == 0]
    if homes:
        print('  first HOME   (ORGN Type 1):', {k: homes[0][k] for k in ('Lat', 'Lng', 'Alt')})
    if origins:
        print('  first ORIGIN (ORGN Type 0):', {k: origins[0][k] for k in ('Lat', 'Lng', 'Alt')})

    segs = armed_segments(R['ARM'], t_last_rad)
    print('ARM events (s, state):', [(round(r['TimeUS'] / 1e6, 3), r['ArmState']) for r in R['ARM']])
    for a, b, kind in segs:
        rr = [r for r in R['RAD'] if a <= r['TimeUS'] <= b]
        gg = [g for g in R['GPS'] if a <= g['TimeUS'] <= b]
        pa = [p for p in R['GPA'] if a <= p['TimeUS'] <= b]
        print(f'-- armed segment {a/1e6:.3f}-{b/1e6:.3f} s [{kind}] RAD n={len(rr)} GPS n={len(gg)}')
        if len(rr) < 50 or len(gg) < 50:
            print('   short segment: statistics skipped')
            continue
        tr = np.array([r['TimeUS'] for r in rr]) / 1e6
        tg = np.array([g['TimeUS'] for g in gg]) / 1e6
        print('   RAD dt [s] p0/5/50/95/100:', pct(np.diff(tr)),
              f' near-duplicates(<{NEAR_DUPLICATE_US/1e3:.0f} ms): {int((np.diff(tr) < NEAR_DUPLICATE_US/1e6).sum())}')
        print('   GPS dt [s]:', pct(np.diff(tg)), ' instances:', sorted({g['I'] for g in gg}))
        print('   GPS Status counts:', {s: sum(g['Status'] == s for g in gg) for s in sorted({g['Status'] for g in gg})})
        print('   NSats:', pct([g['NSats'] for g in gg]), ' HDop:', pct([g['HDop'] for g in gg]))
        print('   GPA HAcc [m]:', pct([p['HAcc'] for p in pa]), ' VAcc [m]:', pct([p['VAcc'] for p in pa]))
        k = np.searchsorted(tg, tr, side='right') - 1
        ok = k >= 0
        print('   age of latest GPS at each RAD time [s]:', pct(tr[ok] - tg[k[ok]]))
        gps_time = np.array([g['GWk'] * 604800 + g['GMS'] / 1e3 for g in gg])
        off = gps_time - tg
        print(f'   (GPS time - log time): spread {1e3*(off.max()-off.min()):.1f} ms, '
              f'linear drift {1e6*np.polyfit(tg, off, 1)[0]:.1f} ppm')
        for c in ['RxErrors', 'Fixed']:
            v = np.array([r[c] for r in rr], float)
            dv = np.diff(v)
            print(f'   {c}: first {v[0]:.0f} last {v[-1]:.0f} max {v.max():.0f} '
                  f'drops {int((dv < 0).sum())} sum_positive_delta {dv[dv > 0].sum():.0f}')
        for c in ['RSSI', 'RemRSSI', 'Noise', 'RemNoise', 'TxBuf']:
            v = [r[c] for r in rr]
            print(f'   {c} raw p0/5/50/95/100: {pct(v)}  ==0: {sum(x == 0 for x in v)}  >=206: {sum(x >= 206 for x in v)}')
        last = rr[-1]
        print('   last RAD in segment:', {c: last[c] for c in KEEP['RAD']})
        if homes:
            h = homes[0]
            lat = np.array([g['Lat'] for g in gg]); lon = np.array([g['Lng'] for g in gg])
            hz = haversine_m(h['Lat'], h['Lng'], lat, lon)
            dz = np.array([g['Alt'] for g in gg]) - h['Alt']
            print('   horizontal range from HOME [m] p0/50/95/100:', pct(hz, (0, 50, 95, 100)),
                  f' max slant {np.hypot(hz, dz).max():.1f} m  rel-alt p0/50/100: {pct(dz, (0, 50, 100))}')
            print('   max GPS Spd [m/s]:', round(max(g['Spd'] for g in gg), 2))


def main():
    print('python', sys.version.split()[0], 'pymavlink', importlib.metadata.version('pymavlink'),
          'numpy', np.__version__)
    for arg in sys.argv[1:]:
        report(Path(arg))
    print('READ-ONLY QA. No decoding to dBm, no PLR, no resampling, no fitting.')


if __name__ == '__main__':
    main()
