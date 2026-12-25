#!/usr/bin/env python3
"""Makes the Night and Spellbook versions of the 10 dragons and the wizard from the originals.
Run from ios/:  python3 tools/make_look_art.py   (needs Pillow)"""
import json
from pathlib import Path
from PIL import Image, ImageFilter
A = Path("App/Assets.xcassets")

def rgb(h): return tuple(int(h[i:i+2], 16) for i in (1, 3, 5))

def ink(im, cols, cuts):
    """Flat print look: 4 tones."""
    a = im.getchannel("A")
    bg = Image.new("RGB", im.size, "white"); bg.paste(im, mask=a)
    big = bg.resize((im.width * 2, im.height * 2), 3).filter(ImageFilter.MedianFilter(9)).convert("L")
    lut = [sum(v >= c for c in cuts) for v in range(256)]
    out = Image.merge("RGB", [big.point([rgb(cols[l])[k] for l in lut]) for k in range(3)]).filter(ImageFilter.SMOOTH).convert("RGBA")
    out.putalpha(a.resize(out.size, 3))
    return out

def night(im, warm=True):
    """Dark body lit by a low fire (dragons) or moonlight (wizard)."""
    a, L = im.getchannel("A"), im.convert("L")
    hot = L.point(lambda v: min(255, int(14 + max(0, v - 90) ** 1.15 * .36)))
    mid = L.point(lambda v: min(255, int(12 + max(0, v - 90) ** 1.05 * .17)))
    low = L.point(lambda v: min(255, int(22 + max(0, v - 90) * .10)))
    if not warm:
        hot = L.point(lambda v: min(255, int(16 + v * .34)))
        mid = L.point(lambda v: min(255, int(18 + v * .44)))
        low = L.point(lambda v: min(255, int(34 + v * .66)))
    out = Image.merge("RGB", [hot, mid, low]).convert("RGBA"); out.putalpha(a)
    return out

def save(im, name):
    d = A / f"{name}.imageset"; d.mkdir(exist_ok=True)
    im.save(d / f"{name}.png", optimize=True)
    (d / "Contents.json").write_text(json.dumps({"images": [{"idiom": "universal", "filename": f"{name}.png", "scale": "1x"}], "info": {"author": "xcode", "version": 1}}, indent=2))

def load(n): return Image.open(A / f"{n}.imageset/{n}.png").convert("RGBA")

for i in range(1, 11):
    d = load(f"dragon{i}")
    # Cut points follow each dragon's own brightness, so dark dragons keep their details too.
    px = sorted(p for p, a in zip(d.convert("L").getdata(), d.getchannel("A").getdata()) if a > 200)
    q = lambda f: px[int(len(px) * f)]
    lo, mid, hi = min(70, q(.10)), min(125, max(q(.10) + 12, q(.38))), min(195, max(q(.38) + 25, q(.74)))
    save(ink(d, ["#2A2140", "#8E2413", "#D2543A", "#F6E3C0"], (lo, mid, hi)), f"dragon{i}-ink")
    save(night(d), f"dragon{i}-night")
w = load("wizard")
save(ink(w, ["#2A2140", "#2F4BB8", "#8FA2E6", "#F6E3C0"], (55, 110, 185)), "wizard-ink")
save(night(w, warm=False), "wizard-night")
