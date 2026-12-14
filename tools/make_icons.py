#!/usr/bin/env python3
"""Generate all Pulse Pop app icons (reproducible, offline, needs only Pillow).

Usage: python3 tools/make_icons.py        (run from anywhere; paths are relative to the repo root)

Design: dark navy radial gradient, a glowing pulse ring system radiating from a bright centre dot,
three neon stones (circle, diamond, hexagon) orbiting at 120 degree spacing. Colours come from the
neon theme in scripts/data/cosmetics.gd.

Outputs (assets/icons/): icon_1024.png icon_512.png icon_192.png icon_fg_432.png icon_bg_432.png
icon_mono_432.png and ios/ (AppIcon.appiconset with Contents.json). Also rewrites icon.svg.
"""
import json
import math
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "icons")
IOS = os.path.join(OUT, "ios", "AppIcon.appiconset")

BG_EDGE = (7, 6, 26)       # 07061a
BG_CENTER = (34, 24, 84)   # a little brighter than 1a1240 so the centre glows
CYAN = (39, 225, 255)
PINK = (255, 62, 165)
ORANGE = (255, 154, 46)
PURPLE = (178, 102, 255)
GREEN = (61, 255, 138)
YELLOW = (255, 233, 77)
WHITE = (255, 255, 255)


def background(size):
    """Radial navy gradient, full bleed, RGB."""
    mask = Image.radial_gradient("L").resize((size, size), Image.BICUBIC)
    # radial_gradient is 0 in the centre and 255 at the corners of the inscribed circle; stretch so the
    # edge colour is reached a bit before the corners.
    mask = mask.point(lambda v: min(255, int(v * 1.15)))
    return Image.composite(Image.new("RGB", (size, size), BG_EDGE), Image.new("RGB", (size, size), BG_CENTER), mask)


def polygon(kind, cx, cy, r, rot=0.0):
    if kind == "diamond":
        n, k = 4, 1.12
        return [(cx + r * k * math.cos(rot + i * math.tau / n - math.pi / 2),
                 cy + r * k * math.sin(rot + i * math.tau / n - math.pi / 2)) for i in range(n)]
    if kind == "hexagon":
        return [(cx + r * math.cos(rot + i * math.tau / 6), cy + r * math.sin(rot + i * math.tau / 6)) for i in range(6)]
    if kind == "triangle":
        return [(cx + r * 1.15 * math.cos(rot + i * math.tau / 3 - math.pi / 2),
                 cy + r * 1.15 * math.sin(rot + i * math.tau / 3 - math.pi / 2)) for i in range(3)]
    raise ValueError(kind)


def glow(layer, radius, strength=1.0):
    # blur in premultiplied alpha so transparent pixels do not bleed black into the glow
    blurred = layer.convert("RGBa").filter(ImageFilter.GaussianBlur(radius)).convert("RGBA")
    if strength != 1.0:
        a = blurred.getchannel("A").point(lambda v: min(255, int(v * strength)))
        blurred.putalpha(a)
    return blurred


def lighten(c, t):
    return tuple(int(v + (255 - v) * t) for v in c)


def art(canvas, art_radius, mono=False):
    """Pulse rings + stones on a transparent RGBA canvas of canvas x canvas px.
    art_radius: the outermost extent of any shape (excluding soft glow) in canvas px.
    Rendered at 2x and downsampled for smooth edges."""
    ss = 2
    S = canvas * ss
    c = S / 2
    R = art_radius * ss              # outer extent
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    def layer():
        return Image.new("RGBA", (S, S), (0, 0, 0, 0))

    # rings: (radius fraction, width fraction of R, colour, alpha)
    rings = [(0.34, 0.060, CYAN, 255), (0.60, 0.050, PURPLE, 215), (0.84, 0.040, PINK, 150)]
    stone_orbit = 0.62 * R
    stone_r = 0.215 * R
    centre_r = 0.115 * R
    if mono:
        rings = [(0.34, 0.060, WHITE, 255), (0.60, 0.050, WHITE, 255)]
    ring_layer = layer()
    d = ImageDraw.Draw(ring_layer)
    for f, w, col, a in rings:
        rr = f * R
        d.ellipse([c - rr, c - rr, c + rr, c + rr], outline=col + (a,), width=max(1, int(w * R)))
    if mono:
        # keep rings clear of the stones so the silhouette stays readable
        cut = Image.new("L", (S, S), 255)
        cd = ImageDraw.Draw(cut)
        for i in range(3):
            ang = -math.pi / 2 + i * math.tau / 3
            sx, sy = c + stone_orbit * math.cos(ang), c + stone_orbit * math.sin(ang)
            cd.ellipse([sx - stone_r * 1.45, sy - stone_r * 1.45, sx + stone_r * 1.45, sy + stone_r * 1.45], fill=0)
        ring_layer.putalpha(ImageChops.multiply(ring_layer.getchannel("A"), cut))
    if not mono:
        out = Image.alpha_composite(out, glow(ring_layer, 0.035 * R, 1.6))
        out = Image.alpha_composite(out, glow(ring_layer, 0.012 * R, 1.0))
    out = Image.alpha_composite(out, ring_layer)

    # stones
    specs = [("circle", PINK, -math.pi / 2), ("diamond", ORANGE, -math.pi / 2 + math.tau / 3),
             ("hexagon", GREEN, -math.pi / 2 + 2 * math.tau / 3)]
    for kind, col, ang in specs:
        sx, sy = c + stone_orbit * math.cos(ang), c + stone_orbit * math.sin(ang)
        base = layer()
        bd = ImageDraw.Draw(base)
        fill = WHITE if mono else col
        if kind == "circle":
            bd.ellipse([sx - stone_r, sy - stone_r, sx + stone_r, sy + stone_r], fill=fill + (255,))
        else:
            bd.polygon(polygon(kind, sx, sy, stone_r), fill=fill + (255,))
        if not mono:
            out = Image.alpha_composite(out, glow(base, 0.07 * R, 1.8))
        out = Image.alpha_composite(out, base)
        if not mono:
            hi = layer()
            hd = ImageDraw.Draw(hi)
            k = 0.55
            if kind == "circle":
                hd.ellipse([sx - stone_r * k, sy - stone_r * k, sx + stone_r * k, sy + stone_r * k], fill=lighten(col, 0.55) + (255,))
            else:
                hd.polygon(polygon(kind, sx, sy, stone_r * k), fill=lighten(col, 0.55) + (255,))
            hi = hi.convert("RGBa").filter(ImageFilter.GaussianBlur(0.03 * R)).convert("RGBA")
            # clip the highlight to the stone
            hi.putalpha(ImageChops.multiply(hi.getchannel("A"), base.getchannel("A")))
            out = Image.alpha_composite(out, hi)

    # centre dot
    cd_layer = layer()
    ImageDraw.Draw(cd_layer).ellipse([c - centre_r, c - centre_r, c + centre_r, c + centre_r], fill=WHITE + (255,))
    if not mono:
        halo = layer()
        ImageDraw.Draw(halo).ellipse([c - centre_r * 1.5, c - centre_r * 1.5, c + centre_r * 1.5, c + centre_r * 1.5], fill=CYAN + (255,))
        out = Image.alpha_composite(out, glow(halo, 0.10 * R, 2.2))
    out = Image.alpha_composite(out, cd_layer)
    return out.resize((canvas, canvas), Image.LANCZOS)


def make_master():
    bg = background(1024).convert("RGBA")
    return Image.alpha_composite(bg, art(1024, 400)).convert("RGB")


def alpha_bbox(img, threshold=8):
    a = img.getchannel("A").point(lambda v: 255 if v > threshold else 0)
    return a.getbbox()


def save(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)
    return path


def ios_set(master):
    # (idiom, point size, scale)
    entries = [("iphone", 20, 2), ("iphone", 20, 3), ("iphone", 29, 2), ("iphone", 29, 3), ("iphone", 40, 2),
               ("iphone", 40, 3), ("iphone", 60, 2), ("iphone", 60, 3),
               ("ipad", 20, 1), ("ipad", 20, 2), ("ipad", 29, 1), ("ipad", 29, 2), ("ipad", 40, 1), ("ipad", 40, 2),
               ("ipad", 76, 1), ("ipad", 76, 2), ("ipad", 83.5, 2), ("ios-marketing", 1024, 1)]
    images = []
    for idiom, pt, sc in entries:
        px = int(round(pt * sc))
        size_s = ("%g" % pt)
        name = "Icon-%s@%dx.png" % (size_s, sc) if idiom != "ios-marketing" else "Icon-1024.png"
        if idiom == "ipad":
            name = "Icon-ipad-%s@%dx.png" % (size_s, sc)
        img = master if px == 1024 else master.resize((px, px), Image.LANCZOS)
        assert img.mode == "RGB"
        save(img, os.path.join(IOS, name))
        images.append({"filename": name, "idiom": idiom, "scale": "%dx" % sc, "size": "%gx%g" % (pt, pt)})
    contents = {"images": images, "info": {"author": "tools/make_icons.py", "version": 1}}
    with open(os.path.join(IOS, "Contents.json"), "w") as f:
        json.dump(contents, f, indent=2)
        f.write("\n")


SVG = """<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  <!-- Pulse Pop app icon source. Same design as tools/make_icons.py (rings, centre dot, three stones). -->
  <defs>
    <radialGradient id="bg" cx="50%" cy="50%" r="72%"><stop offset="0" stop-color="#221854"/><stop offset="1" stop-color="#07061a"/></radialGradient>
    <filter id="gl" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="9" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
    <filter id="gs" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="5" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
  </defs>
  <rect width="512" height="512" rx="112" fill="url(#bg)"/>
  <g fill="none" filter="url(#gs)">
    <circle cx="256" cy="256" r="68" stroke="#27e1ff" stroke-width="12"/>
    <circle cx="256" cy="256" r="120" stroke="#b266ff" stroke-width="10" opacity="0.85"/>
    <circle cx="256" cy="256" r="168" stroke="#ff3ea5" stroke-width="8" opacity="0.6"/>
  </g>
  <g filter="url(#gl)">
    <circle cx="256" cy="124" r="43" fill="#ff3ea5"/>
    <polygon points="@D@" fill="#ff9a2e"/>
    <polygon points="@H@" fill="#3dff8a"/>
    <circle cx="256" cy="256" r="23" fill="#ffffff"/>
  </g>
  <circle cx="256" cy="124" r="23" fill="#ff9ad0"/>
</svg>
"""


def write_svg():
    # stones at 120 degree spacing on radius 0.62 * 200 = 124 px (art radius 200 of 512)
    R, orbit, sr = 200.0, 124.0, 43.0
    cx = cy = 256.0
    pts = lambda kind, ang: " ".join("%.1f,%.1f" % p for p in polygon(
        kind, cx + orbit * math.cos(ang), cy + orbit * math.sin(ang), sr))
    svg = SVG.replace("@D@", pts("diamond", -math.pi / 2 + math.tau / 3)).replace(
        "@H@", pts("hexagon", -math.pi / 2 + 2 * math.tau / 3))
    with open(os.path.join(ROOT, "icon.svg"), "w") as f:
        f.write(svg)


def main():
    master = make_master()
    save(master, os.path.join(OUT, "icon_1024.png"))
    # Google Play wants a 32-bit PNG with alpha for the 512 icon (fully opaque here; Play applies its own mask)
    save(master.resize((512, 512), Image.LANCZOS).convert("RGBA"), os.path.join(OUT, "icon_512.png"))
    save(master.resize((192, 192), Image.LANCZOS), os.path.join(OUT, "icon_192.png"))

    # Android adaptive icon layers: 432 px canvas = 108 dp, safe zone = central 66 dp = 288 px.
    safe = 288
    fg = art(432, safe / 2 - 3)     # shapes end ~0.86 R; glow stays inside the safe zone (asserted below)
    save(fg, os.path.join(OUT, "icon_fg_432.png"))
    save(background(432), os.path.join(OUT, "icon_bg_432.png"))
    mono = art(432, safe / 2 + 10, mono=True)
    save(mono, os.path.join(OUT, "icon_mono_432.png"))

    ios_set(master)
    write_svg()

    # self checks
    lo, hi = (432 - safe) // 2, (432 + safe) // 2
    for name, im in (("fg", fg), ("mono", mono)):
        bb = alpha_bbox(im)
        assert bb and bb[0] >= lo and bb[1] >= lo and bb[2] <= hi and bb[3] <= hi, (name, bb)
        print("icon_%s_432 alpha bbox %s inside safe zone [%d,%d]" % (name, bb, lo, hi))
    big = Image.open(os.path.join(IOS, "Icon-1024.png"))
    assert big.mode == "RGB" and big.size == (1024, 1024)
    print("ios 1024 mode:", big.mode, big.size)
    print("done")


if __name__ == "__main__":
    sys.exit(main())
