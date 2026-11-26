"""Analyse one bench session of issue #109 (video capacity, cadence, codec, QoE).

Inputs, in SESSION_DIR (written by scripts/video_bench/sender.sh and receive.py):
  sender/session.log, sender/ref_<label>.ts   exact transport stream that was sent
  receiver/recv.ts, receiver/arrivals.csv     exact datagrams that arrived
Output: SESSION_DIR/analysis/summary.json and summary.csv.

What each number is (all MEASURED on the bench, NOT ADMITTED until reviewed;
approved measurements stay 0 until the owner admits a session):
  encoded video bitrate  sum of H.264 packet sizes in the SENT stream per 1 s
                         of presentation time (what the encoder really made)
  capture cadence        intervals between frame timestamps in the sent stream
  GOP                    frames between key frames in the sent stream
  TS loss                sent minus received 188-byte TS packets (exact, both
                         files are raw TS) and, as a cross-check, continuity-
                         counter gaps in the received stream (misses runs of
                         16 or more packets on one PID)
  arrival                largest gap between datagrams and per-second goodput
  decodability           FFmpeg decode errors on the received stream (the
                         competition server must play it in VLC/FFplay)
  frame loss             sent frames whose timestamp never decoded on the
                         receiver (shown frozen by a player)
  PSNR/SSIM              every sent frame against the received picture shown
                         at that time (the last decoded frame), so a lost frame
                         counts as a frozen frame, not as a skipped one

Not measured: one-way delay (needs per-datagram send times on synchronised
clocks) and perceptual QoE (needs a viewing test or VMAF with a reference).
Runs are matched to receiver segments by the pauses between sender runs, so
the two computers need no common clock.
"""
import argparse
import csv
import json
import math
import os
import re
import shutil
import subprocess
import sys

TS = 188
NULL_PID = 0x1FFF


def _read(path):
    with open(path, "rb") as f:
        return f.read()


# ---------------------------------------------------------------- TS level
def ts_scan(data):
    """Count 188-byte packets, sync errors and continuity-counter gaps."""
    n = len(data) // TS
    sync_err = 0
    last = {}
    gaps = 0
    for i in range(n):
        p = data[i * TS:(i + 1) * TS]
        if p[0] != 0x47:
            sync_err += 1
            continue
        pid = ((p[1] & 0x1F) << 8) | p[2]
        if pid == NULL_PID:
            continue
        afc = (p[3] >> 4) & 0x3
        cc = p[3] & 0x0F
        if afc not in (1, 3):  # no payload: CC does not advance
            continue
        if afc == 3 and p[4] > 0 and (p[5] & 0x80):  # discontinuity indicator
            last[pid] = cc
            continue
        if pid in last:
            d = (cc - last[pid]) % 16
            if d == 0:
                pass  # allowed duplicate
            else:
                gaps += d - 1
        last[pid] = cc
    return {"packets": n, "syncErrors": sync_err, "ccGapPackets": gaps, "trailingBytes": len(data) - n * TS}


def segments(arrivals, pause_s=1.5):
    """Split receiver datagrams into runs at pauses longer than pause_s."""
    segs = []
    cur = None
    prev_t = None
    for t, off, ln in arrivals:
        if cur is None or t - prev_t > pause_s:
            cur = {"t0": t, "t1": t, "start": off, "end": off + ln, "datagrams": 0, "times": []}
            segs.append(cur)
        cur["t1"] = t
        cur["end"] = off + ln
        cur["datagrams"] += 1
        cur["times"].append((t, ln))
        prev_t = t
    return segs


def arrival_stats(times):
    t = [x[0] for x in times]
    gaps = [b - a for a, b in zip(t, t[1:])]
    t0 = t[0]
    nb = int(math.floor(t[-1] - t0)) + 1
    bins = [0] * nb
    for tt, ln in times:
        bins[min(int(tt - t0), nb - 1)] += ln * 8
    full = bins[:-1] if nb > 1 else bins  # last bin is partial
    return {
        "duration_s": round(t[-1] - t0, 3),
        "maxGap_s": round(max(gaps), 4) if gaps else 0.0,
        "goodputMean_bps": round(sum(full) / len(full)) if full else None,
        "goodputMin_bps": min(full) if full else None,
    }


def read_arrivals(path):
    with open(path, newline="") as f:
        return [(float(r["t_unix_s"]), int(r["offset_bytes"]), int(r["length_bytes"])) for r in csv.DictReader(f)]


# ---------------------------------------------------------------- FFmpeg
def _run(cmd):
    return subprocess.run(cmd, capture_output=True, text=True)


def video_packets(path):
    """(pts_s, size_bytes, key) of every H.264 packet, in presentation order."""
    r = _run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "packet=pts_time,size,flags",
              "-of", "csv=p=0", path])
    out = []
    for line in r.stdout.splitlines():
        parts = line.split(",")
        if len(parts) < 3 or parts[0] in ("", "N/A"):
            continue
        out.append((float(parts[0]), int(parts[1]), "K" in parts[2]))
    out.sort()
    return out


def frame_pts(path):
    r = _run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "frame=pts_time",
              "-of", "csv=p=0", path])
    vals = (line.split(",")[0].strip() for line in r.stdout.splitlines())
    return sorted(float(x) for x in vals if x not in ("", "N/A"))


def decode_errors(path):
    r = _run(["ffmpeg", "-hide_banner", "-v", "error", "-i", path, "-f", "null", "-"])
    return len([l for l in r.stderr.splitlines() if l.strip()])


def quality(ref, recv, workdir):
    """PSNR/SSIM of every sent frame against the received picture shown then."""
    p, s = os.path.join(workdir, "psnr.log"), os.path.join(workdir, "ssim.log")
    fc = (f"[0:v]split[a][b];[1:v]split[c][d];"
          f"[a][c]psnr=stats_file={os.path.basename(p)};[b][d]ssim=stats_file={os.path.basename(s)}")
    r = subprocess.run(["ffmpeg", "-hide_banner", "-v", "error", "-copyts", "-i", ref, "-copyts", "-i", recv,
                        "-filter_complex", fc, "-f", "null", "-"], capture_output=True, text=True, cwd=workdir)
    if r.returncode != 0 or not os.path.exists(p):
        return {"error": r.stderr.strip()[-300:]}
    psnr = []
    with open(p) as f:
        plines = f.read().splitlines()
    for line in plines:
        m = re.search(r"psnr_avg:(\S+)", line)
        if m:
            psnr.append(100.0 if m.group(1) == "inf" else float(m.group(1)))
    ssim = []
    with open(s) as f:
        slines = f.read().splitlines()
    for line in slines:
        m = re.search(r"All:(\S+)", line)
        if m:
            ssim.append(float(m.group(1)))
    if not psnr:
        return {"error": "no frames compared"}
    ps = sorted(psnr)
    return {
        "framesCompared": len(psnr),
        "psnrMean_dB": round(sum(psnr) / len(psnr), 2),
        "psnrP5_dB": round(ps[max(0, int(0.05 * len(ps)) - 1)], 2),
        "identicalFrames": sum(1 for x in psnr if x >= 100.0),
        "ssimMean": round(sum(ssim) / len(ssim), 4) if ssim else None,
        "psnrCapNote": "identical frames count as 100 dB",
    }


# ---------------------------------------------------------------- per run
def encoder_stats(pk, nominal_fps=30.0):
    t0 = pk[0][0]
    nb = int(math.floor(pk[-1][0] - t0)) + 1
    bins = [0] * nb
    for t, size, _ in pk:
        bins[min(int(t - t0), nb - 1)] += size * 8
    full = sorted(bins[:-1]) if nb > 1 else bins
    iv = [b[0] - a[0] for a, b in zip(pk, pk[1:])]
    keys = [i for i, x in enumerate(pk) if x[2]]
    gop = [b - a for a, b in zip(keys, keys[1:])]
    late = sum(1 for d in iv if d > 1.5 / nominal_fps)
    return {
        "frames": len(pk),
        "duration_s": round(pk[-1][0] - t0, 3),
        "encodedMean_bps": round(sum(full) / len(full)) if full else None,
        "encodedP95_bps": full[max(0, int(0.95 * len(full)) - 1)] if full else None,
        "encodedMax_bps": max(full) if full else None,
        "frameIntervalMean_ms": round(1000 * sum(iv) / len(iv), 3) if iv else None,
        "frameIntervalMax_ms": round(1000 * max(iv), 3) if iv else None,
        "framesLate_gt1.5T": late,
        "gopMean_frames": round(sum(gop) / len(gop), 2) if gop else None,
        "gopMax_frames": max(gop) if gop else None,
    }


def run_labels(log_path):
    labels = []
    with open(log_path) as f:
        lines = f.read().splitlines()
    for line in lines:
        m = re.match(r"RUN (\S+) rate=(\d+)", line)
        if m:
            labels.append((m.group(1), int(m.group(2))))
    return labels


def analyse(session, pause_s=1.5, with_quality=True):
    snd, rcv = os.path.join(session, "sender"), os.path.join(session, "receiver")
    out = os.path.join(session, "analysis")
    os.makedirs(out, exist_ok=True)
    runs = run_labels(os.path.join(snd, "session.log"))
    data = _read(os.path.join(rcv, "recv.ts"))
    segs = segments(read_arrivals(os.path.join(rcv, "arrivals.csv")), pause_s)
    plain = [r for r in runs if not r[0].startswith("switch_")]
    switch = [r for r in runs if r[0].startswith("switch_")]
    groups = [[r] for r in plain] + ([switch] if switch else [])
    if switch and len(segs) == len(runs):
        # the restart between switch_a and switch_b was longer than the pause:
        # join the two receiver segments back into one switch run
        tail = segs[len(plain):]
        segs = segs[:len(plain)] + [{**tail[0], "end": tail[-1]["end"], "t1": tail[-1]["t1"],
                                     "datagrams": sum(s["datagrams"] for s in tail),
                                     "times": sum((s["times"] for s in tail), [])}]
    if len(segs) != len(groups):
        raise SystemExit(f"{len(runs)} sender runs but {len(segs)} receiver segments "
                         f"(pause {pause_s} s); check that the receiver ran for the whole session")

    rows = []
    for g, seg in zip(groups, segs):
        label = "switch" if g[0][0].startswith("switch_") else g[0][0]
        rdir = os.path.join(out, label)
        os.makedirs(rdir, exist_ok=True)
        recv = os.path.join(rdir, "recv.ts")
        with open(recv, "wb") as f:
            f.write(data[seg["start"]:seg["end"]])
        refs = [os.path.join(snd, f"ref_{lab}.ts") for lab, _ in g]
        sent = sum(len(_read(r)) // TS for r in refs)
        rb = _read(recv)
        if len(g) == 1:
            scan = ts_scan(rb)
        else:
            # the sender restarted its muxer between the switch runs, so the
            # continuity counters restart: scan the two halves on either side
            # of the longest arrival pause separately
            tm = seg["times"]
            k = max(range(1, len(tm)), key=lambda i: tm[i][0] - tm[i - 1][0])
            cut = sum(ln for _, ln in tm[:k])
            a, b = ts_scan(rb[:cut]), ts_scan(rb[cut:])
            scan = {key: a[key] + b[key] for key in a}
        row = {
            "run": label,
            "targetBitrate_bps": g[0][1] if len(g) == 1 else "/".join(str(x[1]) for x in g),
            "tsPacketsSent": sent,
            "tsPacketsReceived": scan["packets"],
            "tsLostExact": sent - scan["packets"],
            "tsLossRate": round((sent - scan["packets"]) / sent, 6) if sent else None,
            "ccGapPackets": scan["ccGapPackets"],
            "syncErrors": scan["syncErrors"],
            **{f"arrival_{k}": v for k, v in arrival_stats(seg["times"]).items()},
            "decodeErrors": decode_errors(recv),
        }
        if len(g) == 1:
            refpk = video_packets(refs[0])
            if refpk:
                row.update({f"sent_{k}": v for k, v in encoder_stats(refpk).items()})
            ref_f, recv_f = frame_pts(refs[0]), frame_pts(recv)
            got = set(round(x, 3) for x in recv_f)
            row["framesSent"] = len(ref_f)
            row["framesDecoded"] = len(recv_f)
            row["framesMissing"] = sum(1 for x in ref_f if round(x, 3) not in got)
            if with_quality:
                row.update({f"q_{k}": v for k, v in quality(refs[0], recv, rdir).items()})
        rows.append(row)

    meta = {
        "session": os.path.basename(os.path.abspath(session)),
        "provenance": "MEASURED on the bench; NOT ADMITTED. Approved measurements stay 0 until the owner admits this session (issue #109).",
        "notMeasured": ["one-way delay", "perceptual QoE"],
        "pauseSplit_s": pause_s,
        "runs": rows,
    }
    with open(os.path.join(out, "summary.json"), "w") as f:
        json.dump(meta, f, indent=1)
    keys = sorted({k for r in rows for k in r}, key=lambda k: (k != "run", k))
    with open(os.path.join(out, "summary.csv"), "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=keys)
        w.writeheader()
        w.writerows(rows)
    return meta


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("session")
    ap.add_argument("--pause", type=float, default=1.5, help="pause between runs used to split the receiver file [s]")
    ap.add_argument("--no-quality", action="store_true")
    a = ap.parse_args()
    for tool in ("ffmpeg", "ffprobe"):
        if not shutil.which(tool):
            sys.exit(f"{tool} not found on PATH")
    m = analyse(a.session, a.pause, not a.no_quality)
    for r in m["runs"]:
        print(r["run"], "loss", r["tsLossRate"], "decodeErrors", r["decodeErrors"],
              "encoded", r.get("sent_encodedMean_bps"), "PSNR", r.get("q_psnrMean_dB"))


if __name__ == "__main__":
    main()
