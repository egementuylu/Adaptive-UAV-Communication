"""Read the LBE-5AC-Gen2 polar plots of the datasheet (SRC-013, page 5).

Purpose
  Replace the ASSUMED 30 dB pattern floor of the LiteBeam 5AC in the twin by
  a value read from the vendor's own radiation plots (CP TWIN 004 item 1b
  follow-up, twin V7.2).

Method (pixel digitising, reproducible)
  1. Render page 5 at 220 dpi with pdftoppm (poppler).
  2. Each of the four plots (vertical / horizontal polarisation, azimuth /
     elevation cut) has its centre where the grey axis lines meet; the grey
     rings are 5 dB apart, the outer ring is 0 dB and the centre is -30 dB
     (ring radius r -> level -30 + 30 r / R0, R0 = outer ring radius).
  3. For every 1 deg the outermost coloured (pattern) pixel gives the level.
  4. Main lobe = from 0 deg to the first rise after a minimum on each side;
     report the highest level outside it, the back lobe (150-210 deg) and
     the -3 dB width.
  Reading resolution about 0.1 dB per pixel; with the line width, +-1 dB.
  Levels below -30 dB cannot be read: the plot is clipped at its centre.

Usage: python scripts/litebeam_pattern_readout.py OUTDIR
Output: OUTDIR/readout.json and OUTDIR/page5.png (the rendered page)
"""
import json
import math
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
PDF = ROOT / "literature" / "ubiquiti" / "Ubiquiti_LiteBeam_5AC_Gen2_Datasheet.pdf"
CUTS = {"verticalAzimuth": (0, 0), "verticalElevation": (0, 1),
        "horizontalAzimuth": (1, 0), "horizontalElevation": (1, 1)}


def levels(img, cy, cx, r0, coloured):
    lev = [-30.0] * 360
    h, w = len(img), len(img[0])
    for y in range(max(0, cy - int(r0) - 3), min(h, cy + int(r0) + 4)):
        for x in range(max(0, cx - int(r0) - 3), min(w, cx + int(r0) + 4)):
            if not coloured(img[y][x]):
                continue
            r = math.hypot(x - cx, cy - y)
            if r > r0 + 3:
                continue
            k = int(round(math.degrees(math.atan2(cy - y, x - cx)))) % 360
            lev[k] = max(lev[k], -30 + 30 * min(r, r0) / r0)
    return lev


def summarise(lev):
    def first_rise(direction):
        prev = lev[0]
        for step in range(1, 180):
            v = lev[(direction * step) % 360]
            if step > 3 and v > prev + 0.5:
                return step - 1
            prev = min(prev, v)
        return 180
    p, m = first_rise(1), first_rise(-1)
    outside = [(lev[k % 360], (k + 180) % 360 - 180) for k in range(p + 1, 360 - m)]
    top, ang = max(outside)
    hp = [k for k in range(-60, 61) if lev[k % 360] >= lev[0] - 3]
    return dict(peak_dB=round(lev[0], 1), mainLobe_deg=[-m, p], highestOutsideMain_dB=round(top, 1),
                angleOfHighest_deg=ang, backLobeMax_dB=round(max(lev[k] for k in range(150, 211)), 1),
                halfPowerWidth_deg=max(hp) - min(hp) + 1)


def main(args):
    if len(args) != 1:
        print(__doc__)
        return 2
    from PIL import Image
    out = pathlib.Path(args[0]).resolve()
    out.mkdir(parents=True, exist_ok=False)
    subprocess.run(["pdftoppm", "-r", "220", "-f", "5", "-l", "5", "-png", "-singlefile", str(PDF),
                    str(out / "page5")], check=True)
    im = Image.open(out / "page5.png").convert("RGB")
    W, H = im.size
    px = im.load()
    img = [[px[x, y] for x in range(W)] for y in range(H)]

    def grey(p):
        r, g, b = p
        return abs(r - g) < 8 and abs(g - b) < 8 and 150 < r < 215

    def coloured(p):
        r, g, b = p
        return (g > 100 and r < 80 and b < 90) or (b > 120 and r < 100 and g < 110)

    result = dict(source="SRC-013 Ubiquiti LiteBeam 5AC Gen2 datasheet, page 5 (LBE-5AC-Gen2 plots)",
                  sha256=__import__("hashlib").sha256(PDF.read_bytes()).hexdigest(),
                  method="pixel digitising, see scripts/litebeam_pattern_readout.py", resolution_dB=1.0,
                  clippedBelow_dB=-30, cuts={})
    for name, (qy, qx) in CUTS.items():
        y0, y1, x0, x1 = qy * H // 2, (qy + 1) * H // 2, qx * W // 2, (qx + 1) * W // 2
        rows = [sum(grey(img[y][x]) for x in range(x0, x1)) for y in range(y0, y1)]
        cols = [sum(grey(img[y][x]) for y in range(y0, y1)) for x in range(x0, x1)]
        cy, cx = y0 + rows.index(max(rows)), x0 + cols.index(max(cols))
        # outer ring: first dark (black) pixel to the right of the centre beyond 200 px
        r0 = next(r for r in range(200, 400) if sum(img[cy][cx + r]) < 180)
        lev = levels(img, cy, cx, float(r0), coloured)
        result["cuts"][name] = dict(centre_px=[cx, cy], outerRing_px=r0, **summarise(lev))
    (out / "readout.json").write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    for k, v in result["cuts"].items():
        print(k, v["highestOutsideMain_dB"], v["backLobeMax_dB"], v["halfPowerWidth_deg"])
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
