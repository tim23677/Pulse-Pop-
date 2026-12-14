#!/usr/bin/env python3
"""Generate store graphics that are NOT gameplay screenshots (needs only Pillow, no network).

Usage: python3 tools/make_store_assets.py

Writes store/google-play/feature_graphic_1024x500.png (24-bit PNG, no alpha, exactly 1024x500).
Real gameplay screenshots are captured from the actual game with tests/shots.gd, not drawn here.

Font: Inter (ExtraBold), SIL Open Font License 1.1, https://github.com/rsms/inter . It is looked up on the
machine (Debian/Ubuntu package fonts-inter) and not bundled in this repository. If it is missing the script
falls back to DejaVu Sans Bold (Bitstream Vera / public-domain-like licence), so the output still builds.
The font only shapes pixels at build time; the PNG contains no font software.
"""
import math
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_icons as mi  # noqa: E402  (shared palette and helpers)

ROOT = mi.ROOT
OUT = os.path.join(ROOT, "store", "google-play", "feature_graphic_1024x500.png")
W, H = 1024, 500

FONT_CANDIDATES = [
    "/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf",
    "/usr/share/fonts/opentype/inter/Inter-Black.otf",
    "/usr/share/fonts/truetype/inter/Inter-ExtraBold.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf",
]
TAG_CANDIDATES = [
    "/usr/share/fonts/opentype/inter/Inter-Medium.otf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    "/usr/share/fonts/dejavu/DejaVuSans.ttf",
]


def load_font(cands, size):
    for p in cands:
        if os.path.exists(p):
            return ImageFont.truetype(p, size), p
    return ImageFont.load_default(), "PIL default"


def star(cx, cy, r, rot=0.0):
    pts = []
    for i in range(10):
        rr = r if i % 2 == 0 else r * 0.45
        a = rot + i * math.pi / 5 - math.pi / 2
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    return pts


def stone(layer_size, kind, cx, cy, r, col, rot=0.0):
    """Returns an RGBA layer with one glowing stone."""
    base = Image.new("RGBA", layer_size, (0, 0, 0, 0))
    d = ImageDraw.Draw(base)
    if kind == "circle":
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col + (255,))
    elif kind == "star":
        d.polygon(star(cx, cy, r * 1.2, rot), fill=col + (255,))
    elif kind == "rounded":
        d.rounded_rectangle([cx - r, cy - r, cx + r, cy + r], radius=r * 0.3, fill=col + (255,))
    else:
        d.polygon(mi.polygon(kind, cx, cy, r, rot), fill=col + (255,))
    hi = Image.new("RGBA", layer_size, (0, 0, 0, 0))
    hd = ImageDraw.Draw(hi)
    k = 0.5
    if kind == "circle":
        hd.ellipse([cx - r * k, cy - r * k, cx + r * k, cy + r * k], fill=mi.lighten(col, 0.55) + (255,))
    elif kind == "star":
        hd.polygon(star(cx, cy, r * 1.2 * k, rot), fill=mi.lighten(col, 0.55) + (255,))
    elif kind == "rounded":
        hd.rounded_rectangle([cx - r * k, cy - r * k, cx + r * k, cy + r * k], radius=r * 0.2, fill=mi.lighten(col, 0.55) + (255,))
    else:
        hd.polygon(mi.polygon(kind, cx, cy, r * k, rot), fill=mi.lighten(col, 0.55) + (255,))
    hi = hi.convert("RGBa").filter(ImageFilter.GaussianBlur(r * 0.2)).convert("RGBA")
    hi.putalpha(ImageChops.multiply(hi.getchannel("A"), base.getchannel("A")))
    out = mi.glow(base, r * 0.55, 1.8)
    out = Image.alpha_composite(out, base)
    return Image.alpha_composite(out, hi)


def text_layer(txt, font, xy, fill_top, fill_bottom):
    """Vertical-gradient text on a transparent layer."""
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).text(xy, txt, font=font, fill=255)
    bbox = mask.getbbox()
    grad = Image.new("RGB", (W, H))
    gd = ImageDraw.Draw(grad)
    y0, y1 = bbox[1], bbox[3]
    for y in range(H):
        t = min(1.0, max(0.0, (y - y0) / max(1, (y1 - y0))))
        gd.line([(0, y), (W, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip(fill_top, fill_bottom)))
    layer = grad.convert("RGBA")
    layer.putalpha(mask)
    return layer, bbox


def main():
    img = mi.background(W).resize((W, W)).crop((0, 0, W, H)).convert("RGBA")
    # wide soft gradient: tint the right half with the ring colours
    bgv = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(bgv).ellipse([560, 20, 960, 480], fill=mi.PURPLE + (70,))
    img = Image.alpha_composite(img, bgv.convert("RGBa").filter(ImageFilter.GaussianBlur(70)).convert("RGBA"))

    # pulse rings centred right of the middle (centre of the graphic stays calm for the title)
    cx, cy = 770, 250
    rings = [(70, 7, mi.CYAN, 255), (135, 6, mi.PURPLE, 215), (205, 5, mi.PINK, 170), (285, 4, mi.ORANGE, 90)]
    rl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(rl)
    for r, w, col, a in rings:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=col + (a,), width=w)
    img = Image.alpha_composite(img, mi.glow(rl, 14, 1.6))
    img = Image.alpha_composite(img, rl)
    # centre dot
    dot = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(dot).ellipse([cx - 26, cy - 26, cx + 26, cy + 26], fill=mi.WHITE + (255,))
    halo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse([cx - 40, cy - 40, cx + 40, cy + 40], fill=mi.CYAN + (255,))
    img = Image.alpha_composite(img, mi.glow(halo, 24, 2.2))
    img = Image.alpha_composite(img, dot)

    # stones on and between the rings (all six shapes of the game appear)
    placements = [
        ("circle", mi.PINK, 135, -100, 34, 0), ("diamond", mi.ORANGE, 205, 20, 36, 0),
        ("hexagon", mi.GREEN, 70, 135, 32, 0.2), ("star", mi.YELLOW if hasattr(mi, "YELLOW") else (255, 233, 77), 205, 145, 30, 0),
        ("triangle", mi.PURPLE, 70, -25, 30, 0.3), ("rounded", mi.CYAN, 205, -62, 28, 0),
    ]
    for kind, col, rr, ang_deg, r, rot in placements:
        a = math.radians(ang_deg)
        img = Image.alpha_composite(img, stone((W, H), kind, cx + rr * math.cos(a), cy + rr * math.sin(a), r, col, rot))

    # title: PULSE / POP, left aligned, vertically centred
    f_big, used = load_font(FONT_CANDIDATES, 150)
    f_tag, used_tag = load_font(TAG_CANDIDATES, 28)
    x = 62
    lay1, b1 = text_layer("PULSE", f_big, (x, 70), (150, 245, 255), (39, 225, 255))
    lay2, b2 = text_layer("POP", f_big, (x, 70 + (b1[3] - b1[1]) + 22), (255, 150, 215), (255, 62, 165))
    for lay, col in ((lay1, mi.CYAN), (lay2, mi.PINK)):
        gl = Image.new("RGBA", (W, H), col + (0,))
        gl.putalpha(lay.getchannel("A"))
        img = Image.alpha_composite(img, mi.glow(gl, 16, 1.7))
        img = Image.alpha_composite(img, lay)
    tag = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(tag).text((x + 4, b2[3] + 26), "One tap. One pulse. A chain reaction.", font=f_tag, fill=(214, 206, 255, 255))
    img = Image.alpha_composite(img, tag)

    out = img.convert("RGB")
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    out.save(OUT, optimize=True)
    chk = Image.open(OUT)
    assert chk.size == (W, H) and chk.mode == "RGB", (chk.size, chk.mode)
    print("wrote %s %s %s; fonts: %s | %s" % (os.path.relpath(OUT, ROOT), chk.size, chk.mode, used, used_tag))


if __name__ == "__main__":
    main()
