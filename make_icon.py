#!/usr/bin/env python3
"""Generate CameraControl.app icon and build the .icns file."""

import math
import os
import shutil
from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024

def draw_icon(size):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    s = size / SIZE  # scale factor

    # ── Background: deep charcoal rounded square ──────────────────────────
    radius = int(220 * s)
    bg_box = [0, 0, size, size]
    d.rounded_rectangle(bg_box, radius=radius, fill=(28, 28, 32, 255))

    # Subtle inner gradient feel — lighter top strip
    for i in range(int(size * 0.55)):
        alpha = int(28 * (1 - i / (size * 0.55)))
        d.line([(0, i), (size, i)], fill=(255, 255, 255, alpha))

    # Re-clip to rounded rect (paint transparent corners back)
    mask = Image.new("L", (size, size), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle(bg_box, radius=radius, fill=255)
    img.putalpha(mask)

    d = ImageDraw.Draw(img)

    # ── Camera body ────────────────────────────────────────────────────────
    # Main body (wide rounded rect, lower 60% of icon)
    bx0 = int(90 * s)
    by0 = int(340 * s)
    bx1 = int(934 * s)
    by1 = int(880 * s)
    body_r = int(72 * s)
    d.rounded_rectangle([bx0, by0, bx1, by1], radius=body_r,
                         fill=(52, 52, 58, 255))

    # Body highlight top edge
    d.rounded_rectangle([bx0, by0, bx1, by0 + int(6*s)], radius=body_r,
                         fill=(90, 90, 100, 255))

    # Top plate / viewfinder hump
    hx0 = int(280 * s)
    hy0 = int(240 * s)
    hx1 = int(744 * s)
    hy1 = int(370 * s)
    d.rounded_rectangle([hx0, hy0, hx1, hy1], radius=int(36*s),
                         fill=(52, 52, 58, 255))

    # Viewfinder window
    vx0 = int(340 * s)
    vy0 = int(262 * s)
    vx1 = int(540 * s)
    vy1 = int(342 * s)
    d.rounded_rectangle([vx0, vy0, vx1, vy1], radius=int(10*s),
                         fill=(22, 22, 26, 255))

    # Mode dial (top right)
    dial_cx = int(800 * s)
    dial_cy = int(290 * s)
    dial_r  = int(68 * s)
    d.ellipse([dial_cx-dial_r, dial_cy-dial_r, dial_cx+dial_r, dial_cy+dial_r],
               fill=(62, 62, 70, 255))
    d.ellipse([dial_cx-int(48*s), dial_cy-int(48*s),
               dial_cx+int(48*s), dial_cy+int(48*s)],
               fill=(42, 42, 50, 255))

    # Shutter button
    sb_cx = int(730 * s)
    sb_cy = int(348 * s)
    sb_r  = int(36 * s)
    d.ellipse([sb_cx-sb_r, sb_cy-sb_r, sb_cx+sb_r, sb_cy+sb_r],
               fill=(200, 60, 60, 255))
    d.ellipse([sb_cx-int(20*s), sb_cy-int(20*s),
               sb_cx+int(20*s), sb_cy+int(20*s)],
               fill=(220, 80, 80, 255))

    # ── Lens barrel ───────────────────────────────────────────────────────
    lx = int(512 * s)
    ly = int(612 * s)

    def circle(cx, cy, r, color):
        d.ellipse([cx-r, cy-r, cx+r, cy+r], fill=color)

    # Outer barrel ring
    circle(lx, ly, int(248*s), (38, 38, 44, 255))
    # Chrome ring
    circle(lx, ly, int(238*s), (80, 80, 90, 255))
    # Inner barrel
    circle(lx, ly, int(218*s), (24, 24, 28, 255))
    # Focus ring texture lines
    for i in range(24):
        angle = math.radians(i * 15)
        r1, r2 = int(220*s), int(236*s)
        x1 = lx + int(r1 * math.cos(angle))
        y1 = ly + int(r1 * math.sin(angle))
        x2 = lx + int(r2 * math.cos(angle))
        y2 = ly + int(r2 * math.sin(angle))
        d.line([x1, y1, x2, y2], fill=(65, 65, 75, 255), width=max(1, int(3*s)))

    # Glass layers
    circle(lx, ly, int(196*s), (14, 18, 26, 255))
    circle(lx, ly, int(178*s), (10, 26, 52, 255))
    circle(lx, ly, int(156*s), (8,  40, 90, 255))
    circle(lx, ly, int(130*s), (10, 60, 140, 255))
    circle(lx, ly, int(100*s), (16, 80, 175, 255))
    circle(lx, ly, int(68 *s), (24,100, 210, 255))

    # Lens reflection — white arc upper-left
    ref = Image.new("RGBA", (size, size), (0,0,0,0))
    rd  = ImageDraw.Draw(ref)
    for offset, alpha in [(0,60),(4,40),(8,20)]:
        o = int(offset*s)
        rr = int(52*s)
        ref_cx = lx - int(44*s) + o
        ref_cy = ly - int(44*s) + o
        rd.ellipse([ref_cx-rr, ref_cy-rr, ref_cx+rr, ref_cy+rr],
                   fill=(255,255,255,alpha))
    ref = ref.filter(ImageFilter.GaussianBlur(radius=int(8*s)))
    img = Image.alpha_composite(img, ref)
    d = ImageDraw.Draw(img)

    # Centre catchlight
    circle(lx + int(32*s), ly - int(32*s), int(14*s), (255,255,255,180))

    # ── Wi-Fi / transfer indicator dot ────────────────────────────────────
    ind_cx = int(890 * s)
    ind_cy = int(430 * s)
    ind_r  = int(18 * s)
    circle(ind_cx, ind_cy, ind_r, (60, 200, 120, 255))
    circle(ind_cx, ind_cy, int(10*s), (120, 230, 160, 255))

    return img


def make_iconset(base_img, iconset_dir):
    os.makedirs(iconset_dir, exist_ok=True)
    sizes = [16, 32, 64, 128, 256, 512, 1024]
    for px in sizes:
        icon = base_img.resize((px, px), Image.LANCZOS)
        icon.save(os.path.join(iconset_dir, f"icon_{px}x{px}.png"))
        if px <= 512:
            icon2x = base_img.resize((px*2, px*2), Image.LANCZOS)
            icon2x.save(os.path.join(iconset_dir, f"icon_{px}x{px}@2x.png"))


if __name__ == "__main__":
    out_dir = os.path.dirname(os.path.abspath(__file__))
    iconset_dir = os.path.join(out_dir, "CameraControl.iconset")

    print("Drawing icon…")
    img = draw_icon(SIZE)

    print("Building iconset…")
    make_iconset(img, iconset_dir)

    icns_path = os.path.join(out_dir, "Sources/CameraControl/AppIcon.icns")
    print(f"Running iconutil → {icns_path}")
    ret = os.system(f'iconutil -c icns "{iconset_dir}" -o "{icns_path}"')
    if ret == 0:
        shutil.rmtree(iconset_dir)
        print("Done:", icns_path)
    else:
        print("iconutil failed — iconset left at", iconset_dir)
