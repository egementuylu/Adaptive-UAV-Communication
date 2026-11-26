"""Tests of the #109 bench analyser on synthetic sessions with known losses.

A synthetic H.264/MPEG-TS stream stands in for the sender's reference; the
"received" file is the same bytes cut into 1316-byte datagrams (7 TS packets,
as udpsink sends them) with chosen datagrams removed. The analyser must
report exactly the removed packets and the effect on the decoded picture.
Skipped when FFmpeg with libx264 is not installed.
"""
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(__file__))
import video_bench_analyse as vb  # noqa: E402


def have_x264():
    if not (shutil.which("ffmpeg") and shutil.which("ffprobe")):
        return False
    r = subprocess.run(["ffmpeg", "-hide_banner", "-encoders"], capture_output=True, text=True)
    return "libx264" in r.stdout


def make_ref(path, rate, secs=4, seed=0):
    subprocess.run(["ffmpeg", "-hide_banner", "-v", "error", "-y", "-f", "lavfi",
                    "-i", f"testsrc2=size=1280x720:rate=30:duration={secs}", "-vf", f"hue=h={seed * 40}",
                    "-c:v", "libx264", "-preset", "ultrafast", "-bf", "0", "-g", "15", "-keyint_min", "15",
                    "-sc_threshold", "0", "-b:v", str(rate), "-maxrate", str(rate), "-bufsize", str(rate),
                    "-f", "mpegts", path], check=True)


@unittest.skipUnless(have_x264(), "FFmpeg with libx264 not available")
class BenchAnalyser(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.dir = tempfile.mkdtemp(prefix="vbench-")
        cls.runs = [("r1000000", 1000000), ("r2000000", 2000000), ("switch_a", 2000000), ("switch_b", 1000000)]
        snd = os.path.join(cls.dir, "refs")
        os.makedirs(snd)
        for i, (lab, rate) in enumerate(cls.runs):
            make_ref(os.path.join(snd, f"ref_{lab}.ts"), rate, seed=i)

    def session(self, drops, switch_gap):
        """Build a session; drops = {label: set of datagram indices to remove}."""
        s = tempfile.mkdtemp(dir=self.dir)
        snd, rcv = os.path.join(s, "sender"), os.path.join(s, "receiver")
        os.makedirs(snd)
        os.makedirs(rcv)
        t, off = 1000.0, 0
        with open(os.path.join(snd, "session.log"), "w") as log, \
                open(os.path.join(rcv, "recv.ts"), "wb") as ts, open(os.path.join(rcv, "arrivals.csv"), "w") as arr:
            arr.write("t_unix_s,offset_bytes,length_bytes\n")
            for lab, rate in self.runs:
                shutil.copy(os.path.join(self.dir, "refs", f"ref_{lab}.ts"), snd)
                log.write(f"RUN {lab} rate={rate} start_utc=0 tx_before=0 0\n")
                data = open(os.path.join(snd, f"ref_{lab}.ts"), "rb").read()
                dg = [data[i:i + 1316] for i in range(0, len(data), 1316)]
                for k, d in enumerate(dg):
                    t += 0.002
                    if k in drops.get(lab, ()):
                        continue
                    ts.write(d)
                    arr.write(f"{t:.6f},{off},{len(d)}\n")
                    off += len(d)
                t += switch_gap if lab == "switch_a" else 3.0
        return s

    def test_lossless_run_is_exact(self):
        m = vb.analyse(self.session({}, 0.5))
        r = {x["run"]: x for x in m["runs"]}
        a = r["r1000000"]
        self.assertEqual((a["tsLostExact"], a["ccGapPackets"], a["decodeErrors"], a["framesMissing"]), (0, 0, 0, 0))
        self.assertEqual(a["framesSent"], 120)
        self.assertEqual(a["q_identicalFrames"], a["framesSent"])
        self.assertAlmostEqual(a["sent_frameIntervalMean_ms"], 1000 / 30, places=2)
        self.assertEqual(a["sent_gopMax_frames"], 15)
        self.assertEqual(set(r), {"r1000000", "r2000000", "switch"})
        self.assertIn("NOT ADMITTED", m["provenance"])

    def test_isolated_drops_counted_exactly(self):
        drops = {"r2000000": {40, 90, 140, 190, 240}}
        m = vb.analyse(self.session(drops, 0.5))
        b = {x["run"]: x for x in m["runs"]}["r2000000"]
        self.assertEqual(b["tsLostExact"], 5 * 7)  # 7 TS packets per datagram
        self.assertEqual(b["ccGapPackets"], 5 * 7)  # isolated gaps: CC agrees
        self.assertLess(b["q_psnrMean_dB"], 100)
        self.assertGreater(b["decodeErrors"] + b["framesMissing"], 0)

    def test_burst_aliasing_only_undercounts_cc(self):
        drops = {"r2000000": set(range(60, 100))}  # 280 packets in one burst
        b = {x["run"]: x for x in vb.analyse(self.session(drops, 0.5), with_quality=False)["runs"]}["r2000000"]
        self.assertEqual(b["tsLostExact"], 40 * 7)
        self.assertLessEqual(b["ccGapPackets"], b["tsLostExact"])  # CC wraps every 16 packets

    def test_switch_run_joined_for_either_restart_gap(self):
        for gap in (0.5, 2.5):
            r = {x["run"]: x for x in vb.analyse(self.session({}, gap), with_quality=False)["runs"]}
            self.assertEqual(r["switch"]["tsLostExact"], 0, gap)
            self.assertEqual(r["switch"]["decodeErrors"], 0, gap)
            self.assertEqual(r["switch"]["ccGapPackets"], 0, gap)  # muxer restart is not a loss
            self.assertEqual(r["switch"]["targetBitrate_bps"], "2000000/1000000")


class TsScan(unittest.TestCase):
    def pkt(self, pid, cc, payload=True):
        return bytes([0x47, (pid >> 8) & 0x1F, pid & 0xFF, (0x10 if payload else 0x20) | cc]) + bytes(184)

    def test_gap_duplicate_and_null(self):
        d = b"".join([self.pkt(256, 0), self.pkt(256, 1), self.pkt(256, 1), self.pkt(256, 4),
                      self.pkt(0x1FFF, 9), self.pkt(256, 7, payload=False), self.pkt(256, 5)])
        s = vb.ts_scan(d)
        self.assertEqual(s["packets"], 7)
        self.assertEqual(s["ccGapPackets"], 2)  # 1 -> 4 misses 2; duplicate, null and no-payload ignored

    def test_segments_split_on_pause(self):
        arr = [(0.0, 0, 10), (0.5, 10, 10), (3.0, 20, 10), (3.1, 30, 10)]
        s = vb.segments(arr, 1.5)
        self.assertEqual([(x["start"], x["end"], x["datagrams"]) for x in s], [(0, 20, 2), (20, 40, 2)])


if __name__ == "__main__":
    unittest.main()
