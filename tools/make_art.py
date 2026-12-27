"""Paints every picture of the game into art/. Usage: python tools/make_art.py [--force] [name ...]

Files somebody has painted over are left alone unless --force is given.
"""
import hashlib
import json
import os
import sys
import zlib
from multiprocessing import Pool

import numpy as np

from paint import F, Sheet, blur, flow_from, mix, noise, paint, smooth, write_png

ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art")
RECORD = os.path.join(ART, "generated.json")


def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], F)


STONE, STONE_D = rgb("a89c94"), rgb("6f6670")
WOOD, WOOD_D = rgb("a8703a"), rgb("6b4226")
STEEL, GOLD = rgb("9fb0c4"), rgb("f0b83c")
DARK, GLOW = rgb("2a1d2a"), rgb("ffc864")
SKIN = rgb("eab08a")

# --- terrain: 1024 px = 16 cells, tileable

SIZE = 1024


def boulders(rng, n, sx, sy):
    """Tileable Voronoi stones: distance to the seam, stone id, position inside the stone."""
    pts = rng.random((n, 2)).astype(F)
    warp = 0.035
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(F) / SIZE
    x = x + (noise(rng, SIZE, SIZE, 6, 6) - 0.5) * warp
    y = y + (noise(rng, SIZE, SIZE, 6, 6) - 0.5) * warp
    f1 = np.full((SIZE, SIZE), 9, F)
    f2, ident, dx1, dy1 = f1.copy(), np.zeros((SIZE, SIZE), int), f1.copy(), f1.copy()
    for k, (py, px) in enumerate(pts):
        dx, dy = (x - px + 0.5) % 1 - 0.5, (y - py + 0.5) % 1 - 0.5
        d = np.hypot(dx * sx, dy * sy)
        near = d < f1
        f2 = np.where(near, f1, np.minimum(f2, d))
        f1 = np.where(near, d, f1)
        ident = np.where(near, k, ident)
        dx1, dy1 = np.where(near, dx * sx, dx1), np.where(near, dy * sy, dy1)
    return (f2 - f1) * np.sqrt(n), ident, dx1 * np.sqrt(n), dy1 * np.sqrt(n)


def rock(rng, base, shadow, light, n=40, sx=1.0, sy=1.0, relief=1.0, vary=0.12, seam=0.55, strokes=1.0):
    gap, ident, dx, dy = boulders(rng, n, sx, sy)
    round_ = smooth(0, seam, gap)
    big = noise(rng, SIZE, SIZE, 3, 3, 5)
    lit = 0.5 + relief * (-dx * 0.42 - dy * 0.62) * (0.5 + 0.5 * round_) + (big - 0.5) * 0.7
    lit = lit + rng.normal(0, vary, n)[ident]
    # planes, like a palette knife would set them
    lit = mix(lit, np.floor(lit * 5 + noise(rng, SIZE, SIZE, 12, 12, 2)) / 5, 0.45)
    c = mix(base, light, smooth(0.5, 1.15, lit)[..., None])
    c = mix(c, shadow, smooth(0.5, -0.15, lit)[..., None])
    c = mix(shadow * 0.62, c, (0.25 + 0.75 * smooth(0, 0.22, gap))[..., None])
    hue = noise(rng, SIZE, SIZE, 4, 4, 3)[..., None] - 0.5
    c = c * (1 + hue * np.array([0.22, 0.0, -0.22]))
    return np.clip(c, 0, 1).astype(F), strokes


def oil_tile(rng, ref, strokes=1.0, angle=None, jitter=0.06, relief=0.55):
    flow = flow_from(ref, rng, True, 7) if angle is None else angle
    s = strokes
    return paint(ref, rng, [(90 * s, 30 * s, 2.5, 0), (52 * s, 17 * s, 3.0, 0.08), (28 * s, 9 * s, 3.0, 0.13)],
                 flow, wrap=True, jitter=jitter, keep=0.10, relief=relief)


def t_soil(rng):
    ref, _ = rock(rng, rgb("8a5a34"), rgb("4c2c28"), rgb("c08a4a"), n=26, sy=1.7, relief=0.5, seam=0.9)
    ref = mix(ref, rgb("8a5a34"), 0.35)
    y, x = np.mgrid[0:SIZE, 0:SIZE] / SIZE
    for _ in range(46):  # pebbles
        px, py, r = rng.random(), rng.random(), rng.uniform(0.006, 0.02)
        dx, dy = (x - px + 0.5) % 1 - 0.5, (y - py + 0.5) % 1 - 0.5
        d = np.hypot(dx, dy * 1.4) / r
        col = mix(rgb("b59a80"), rgb("6d5650"), np.clip(0.5 + (dx + dy) / r * 0.5, 0, 1)[..., None])
        ref = mix(ref, col, smooth(1.0, 0.8, d)[..., None]).astype(F)
    return oil_tile(rng, ref)


def t_limestone(rng):
    return oil_tile(rng, rock(rng, rgb("d2ab70"), rgb("8a6058"), rgb("f8e2a8"), n=44, sx=0.6, sy=1.5)[0])


def t_granite(rng):
    ref = rock(rng, rgb("99727a"), rgb("4f3d58"), rgb("dcb0a4"), n=34)[0]
    spots = noise(rng, SIZE, SIZE, 90, 90, 1)
    ref = mix(ref, rgb("e8c4bc"), (smooth(0.8, 0.88, spots) * 0.5)[..., None])
    return oil_tile(rng, ref.astype(F), 0.9)


def t_basalt(rng):
    return oil_tile(rng, rock(rng, rgb("4d6482"), rgb("232c4c"), rgb("8fb2c4"), n=46, sx=1.7, sy=0.55, vary=0.16)[0], 0.9)


def t_deep(rng):
    ref = rock(rng, rgb("553a70"), rgb("22163c"), rgb("9a6cae"), n=30, vary=0.18)[0]
    vein = np.abs(noise(rng, SIZE, SIZE, 5, 5, 4) - 0.5)
    ref = mix(ref, rgb("4fb0b8"), (smooth(0.018, 0.0, vein) * 0.55)[..., None])
    return oil_tile(rng, ref.astype(F))


def t_mantle(rng):
    ref = rock(rng, rgb("7f8580"), rgb("464a5e"), rgb("c9c8a8"), n=38)[0]
    moss = noise(rng, SIZE, SIZE, 7, 7, 4)
    ref = mix(ref, rgb("6f8a4a"), (smooth(0.56, 0.72, moss) * 0.55)[..., None])
    return oil_tile(rng, ref.astype(F))


def t_tunnel(rng):
    ref = rock(rng, rgb("6e4430"), rgb("3a2230"), rgb("96643e"), n=60, relief=0.7, vary=0.08)[0]
    return oil_tile(rng, ref, 0.85, relief=0.4)


def t_cave(rng):
    ref = rock(rng, rgb("67617a"), rgb("2f2a48"), rgb("a39cab"), n=36, sx=1.5, sy=0.7)[0]
    return oil_tile(rng, ref)


def t_grass(rng):
    n = noise(rng, SIZE, SIZE, 6, 6, 4)
    ref = mix(rgb("3f7038"), rgb("a8c44a"), smooth(0.3, 0.7, n)[..., None])
    ref = mix(ref, rgb("e6d860"), (smooth(0.66, 0.8, noise(rng, SIZE, SIZE, 14, 14, 3)) * 0.6)[..., None]).astype(F)
    angle = np.pi / 2 + (noise(rng, SIZE, SIZE, 8, 8, 2) - 0.5) * 1.4
    return oil_tile(rng, ref, 0.6, angle, jitter=0.10)


def t_water(rng):
    """Long, calm strokes along the water. The game lets them drift."""
    n = noise(rng, SIZE, SIZE, 14, 4, 4)
    ref = mix(rgb("1d4a6e"), rgb("3f93a8"), smooth(0.28, 0.66, n)[..., None])
    ref = mix(ref, rgb("a4dcd8"), (smooth(0.66, 0.82, noise(rng, SIZE, SIZE, 26, 7, 3)) * 0.75)[..., None])
    ref = mix(ref, rgb("1c2c58"), (smooth(0.62, 0.8, noise(rng, SIZE, SIZE, 9, 3, 3)) * 0.6)[..., None]).astype(F)
    angle = (noise(rng, SIZE, SIZE, 6, 4, 2) - 0.5) * 0.7
    return oil_tile(rng, ref, 0.8, angle, jitter=0.08)


def t_ore(rng):
    """Four ores in quarters: coal, iron / gold, crystal. Each quarter covers one cell."""
    full = np.zeros((SIZE, SIZE, 4), F)
    for k, (col, hard) in enumerate([("3a3444", 1), ("c8643a", 0), ("ffc53a", 0), ("6fe4ee", 2)]):
        s = Sheet(16, 16, 8, 8, SIZE // 32)
        c = rgb(col)
        for px, py, r in [(-2.6, -1.8, 3.0), (2.8, -2.4, 2.2), (0.6, 2.8, 2.7), (-3.6, 3.2, 1.6), (4.2, 1.8, 1.7)]:
            if hard == 2:
                lean = px * 0.16
                sd = s.poly([(px - r * 0.45, py + r), (px + r * 0.45, py + r), (px + r * 0.5 + lean, py - r * 0.7), (px + lean * 1.4, py - r * 1.5), (px - r * 0.5 + lean, py - r * 0.6)])
            else:
                m = 6 if hard else 9
                turn = rng.random() * 6
                sd = s.poly([(px + np.cos(turn + a * 2 * np.pi / m) * r * rng.uniform(0.78, 1.05), py + np.sin(turn + a * 2 * np.pi / m) * r * rng.uniform(0.7, 0.95)) for a in range(m)])
            s.add(sd, c, bevel=r * 0.8, shadow=0.8)
            s.add(s.ellipse(px - r * 0.3, py - r * 0.35, r * 0.26, r * 0.16), np.minimum(c * 1.3 + 0.35, 1), bevel=0.3, amount=0, alpha=0.8)
        y, x = divmod(k, 2)
        half = SIZE // 2
        full[y * half:(y + 1) * half, x * half:(x + 1) * half] = s.finish(rng, 0.5, rough=0.3)
    return full


# --- sky: tiles sideways

def sky_strokes(rng, ref, big=1.0, angle=None):
    h, w, _ = ref.shape
    a = angle if angle is not None else (noise(rng, h, w, 3, 4, 2) - 0.5) * 1.6
    return paint(ref, rng, [(150 * big, 44 * big, 2.5, 0), (80 * big, 24 * big, 3.0, 0.05), (44 * big, 13 * big, 2.0, 0.10)],
                 a, wrap=True, jitter=0.022, keep=0.2, relief=0.14)


def s_sky(rng):
    h, w = 1024, 1024
    y = np.linspace(0, 1, h)[:, None] + (noise(rng, h, w, 3, 4, 3) - 0.5) * 0.16
    stops = [(0.0, "2f6fa6"), (0.25, "5aa4c4"), (0.48, "a5d0c4"), (0.66, "f6dca0"), (0.82, "f4b07c"), (1.0, "d9889a")]
    ref = np.zeros((h, w, 3), F) + rgb(stops[0][1])
    for (a, _), (b, col) in zip(stops, stops[1:]):
        ref = mix(ref, rgb(col), smooth(a, b, y)[..., None])
    # the picture does not repeat downwards, so paint with a mirrored rim
    pad = np.concatenate([ref[:128][::-1], ref, ref[-128:][::-1]]).astype(F)
    return sky_strokes(rng, pad, 0.5)[128:-128]


def s_clouds(rng):
    h, w = 768, 2048
    dens = np.zeros((h, w), F)
    lit = np.zeros((h, w), F)
    y, x = np.mgrid[0:h, 0:w].astype(F)
    for _ in range(9):
        cx, cy, size = rng.uniform(0, w), rng.uniform(170, h - 150), rng.uniform(0.6, 1.25)
        for _ in range(16):
            u = np.clip(rng.normal(0, 0.42), -1, 1)
            r = rng.uniform(46, 96) * size * (1.1 - 0.55 * abs(u))
            px, py = cx + u * 230 * size, cy - rng.uniform(0, 60) * size * (1 - abs(u))
            dx = (x - px + w / 2) % w - w / 2
            d = np.hypot(dx, (y - py) * 1.15) / r
            puff = np.clip(1 - d * d, 0, 1)
            top = puff * np.clip(0.62 - dx / r * 0.35 - (y - py) / r * 0.6, 0, 1.2)
            lit = np.where(puff > dens * 0.8, np.maximum(top, lit * 0.6), lit)
            dens = np.maximum(dens, puff)
    n = noise(rng, h, w, 9, 24, 4)
    lit = blur(lit, 5, True)
    ref = mix(rgb("8d9cc4"), rgb("fff4d8"), smooth(0.05, 0.62, lit + (n - 0.5) * 0.25)[..., None])
    ref = mix(ref, rgb("f6c8a4"), (smooth(0.35, 0.1, lit) * 0.35)[..., None]).astype(F)
    out = sky_strokes(rng, ref, 0.42, flow_from(ref, rng, True, 9))
    a = smooth(0.10, 0.34, blur(dens, 4, True) + (n - 0.5) * 0.42)
    return np.concatenate([out, a[..., None]], axis=2)


def ridge(rng, top, body, foot, snow, rough):
    h, w = 768, 2048
    line = np.zeros(w)
    x = np.arange(w) / w
    for k in range(8):  # peaks
        c, r, p = (k + rng.uniform(0, 0.8)) / 8, rng.uniform(0.15, 0.27), rng.uniform(0.5, 1.0)
        d = np.abs((x - c + 0.5) % 1 - 0.5) / r
        line = np.maximum(line, p * np.clip(1 - d, 0, 1) ** 1.25)
    line = line * 0.72 + noise(rng, 4, w, 1, 26, 5)[0] * rough
    ridge_y = (0.92 - line / line.max() * 0.84) * h
    y = np.arange(h)[:, None]
    depth = (y - ridge_y[None, :]) / h
    fold = noise(rng, h, w, 6, 26, 5)
    slope = np.gradient(blur(ridge_y[None, :].repeat(3, 0).astype(F), 6, True)[1])[None, :]
    light = 0.5 - slope * 0.35 + (fold - 0.5) * 1.5 + np.sin(depth * 26 + fold * 9) * 0.08
    c = mix(body * 0.68, top, smooth(0.15, 0.95, light)[..., None])
    c = mix(c, foot, smooth(0.12, 0.62, depth)[..., None])
    if snow:
        cap = smooth(0.17, 0.05, depth + (fold - 0.5) * 0.24) * smooth(0.62, 0.42, ridge_y / h)[None, :]
        c = mix(c, mix(rgb("a9bfe0"), rgb("fffaf0"), smooth(0.3, 0.7, light)[..., None]), cap[..., None])
    c = c.astype(F)
    out = sky_strokes(rng, c, 0.4, flow_from(c, rng, True, 8))
    a = smooth(-2.0, 2.5, y - ridge_y[None, :] + (noise(rng, h, w, 60, 160, 2) - 0.5) * 9)
    return np.concatenate([out, a[..., None]], axis=2)


def s_ridge_far(rng):
    return ridge(rng, rgb("b7c4dc"), rgb("8fa6cc"), rgb("e8d0b8"), True, 0.22)


def s_ridge_mid(rng):
    return ridge(rng, rgb("8fa8c0"), rgb("5f7ba6"), rgb("c4b8b4"), True, 0.30)


def s_ridge_near(rng):
    return ridge(rng, rgb("6f9a86"), rgb("3f6672"), rgb("93a698"), False, 0.45)


# --- buildings: origin at the middle of the floor line, 8 px per unit

def building(w=56):
    return Sheet(w, 40, w / 2, 36, 8)


def niche(s, w, h, col=DARK):
    s.add(s.arch(0, w, h), col, bevel=1, amount=0)
    s.add(s.arch(0.8, w * 0.86, h * 0.89), mix(col, rgb("6a4a50"), 0.32), bevel=5, amount=0.5)
    s.tone(s.arch(0, w, h) * -1, rgb("120c18"), 0.75, 3.0)


def frame(rng, w, h, rim=3.4, canvas=56, sheet=None):
    """Dressed stones around an opening. Painted light grey, the game tints it like the rock."""
    s = sheet or building(canvas)
    hole = s.arch(0, w, h, 4)
    r = min(w * 0.5, h * 0.55)
    col = rgb("d8d4d0")
    n = 11
    for k in range(n):
        a0, a1 = np.pi + np.pi * k / n, np.pi + np.pi * (k + 1) / n
        out = rim * rng.uniform(0.85, 1.2) * (1.35 if k == n // 2 else 1)
        pts = []
        for a, ex in [(a0, 0), (a1, 0), (a1, out), (a0, out)]:
            pts.append((np.cos(a) * (w / 2 + ex), -(h - r) + np.sin(a) * (r + ex)))
        s.add(s.poly(pts) + 0.12, col * rng.uniform(0.85, 1.05), bevel=1.3)
    y = -(h - r)
    while y < -0.5:
        step = min(rng.uniform(3.2, 5), -y)
        for side in (-1, 1):
            x = side * (w / 2) - (rim if side < 0 else 0)
            s.add(s.box(x, y, rim, step, 0.5) + 0.12, col * rng.uniform(0.85, 1.05), bevel=1.3)
        y += step
    s.a *= np.clip(hole * s.s + 0.5, 0, 1)
    s.a *= np.clip(-s.y * s.s + 0.5, 0, 1)
    return s.finish(rng, 0.75, rough=0.35)


def b_frame_room(rng):
    return frame(rng, 41, 28)


def b_frame_smelter(rng):
    return frame(rng, 27, 22, 5.0)


def b_frame_house(rng):
    return frame(rng, 13, 19, 3.6)


def b_frame_farm(rng):
    return frame(rng, 58, 28, canvas=72)


def tall():
    """Canvas for rooms of 3 x 3 cells."""
    return Sheet(56, 56, 28, 52, 8)


def b_frame_grove(rng):
    return frame(rng, 41, 44, sheet=tall())


def b_niche(rng):
    s = building()
    niche(s, 41, 28)
    return s.finish(rng, 1.0, rough=0.2)


def crate(s, x, y, w):
    s.add(s.box(x, y, w, w, 0.5), WOOD, bevel=1.2, shadow=1.2)
    s.add(s.line(x + 1.3, y + w - 1.3, x + w - 1.3, y + 1.3, 0.75), WOOD * 0.85, bevel=0.7, shadow=0.4)
    for a, b in [((x + 0.9, y + 0.9), (x + w - 0.9, y + 0.9)), ((x + 0.9, y + w - 0.9), (x + w - 0.9, y + w - 0.9)),
                 ((x + 0.9, y + 0.9), (x + 0.9, y + w - 0.9)), ((x + w - 0.9, y + 0.9), (x + w - 0.9, y + w - 0.9))]:
        s.add(s.line(*a, *b, 0.8), WOOD * 1.08, bevel=0.8)


def b_storage(rng):
    s = building()
    niche(s, 41, 28)
    s.add(s.box(-19, -15.4, 38, 2.2, 0.5), WOOD_D, bevel=1, shadow=1.5)
    for x, y, r, c in [(-11.5, -18.3, 3, "c9a86a"), (4, -18, 2.6, "7f9a6c"), (9.6, -17.7, 2.3, "b9654a")]:
        s.add(s.ellipse(x, y, r, r * 0.98), rgb(c), bevel=2.4, shadow=1)
        s.add(s.box(x - r * 0.4, y - r - 1.1, r * 0.8, 1.6, 0.4), rgb(c) * 0.7, bevel=0.6)
    crate(s, -4.5, -22.6, 7.3)
    crate(s, -17, -9.6, 9.6)
    crate(s, -6.6, -8.4, 8.4)
    s.add(s.ellipse(11, -6, 6.4, 6.0), WOOD_D, bevel=3, shadow=1.5)
    s.add(s.ellipse(11, -6, 4.9, 4.6), WOOD, bevel=2)
    s.add(np.abs(s.ellipse(11, -6, 5.6, 5.2)) - 0.45, STEEL * 0.8, bevel=0.4)
    s.add(s.circle(11, -5, 0.9), WOOD_D * 0.6, bevel=0.5)
    s.tone(s.circle(-6, -30, 20), rgb("ffb45a"), 0.16, 16)
    return s.finish(rng, 0.8, rough=0.25)


def window(s, x, y, r):
    s.add(s.circle(x, y, r + 1.7), STONE, bevel=1.5)
    s.add(s.circle(x, y, r), GLOW, bevel=1, amount=0.2)
    s.tone(s.circle(x - 0.4, y + 0.5, r * 0.4), rgb("fff2b8"), 0.9, r * 0.8)
    s.add(s.box(x - r, y - 0.4, r * 2, 0.8), WOOD_D, bevel=0.4)
    s.add(s.box(x - 0.4, y - r, 0.8, r * 2), WOOD_D, bevel=0.4)


def b_house(rng):
    s = building()
    s.add(s.box(-20.5, -29.3, 41, 5.6, 1.2), STONE, bevel=1.6)
    for k in range(7):  # runes
        x = -16 + k * 5.3
        s.add(s.line(x - 0.9, -25.2, x + 0.7, -28, 0.42), DARK, bevel=0.3, amount=0.3)
        s.add(s.line(x + 0.7, -28, x + (1.7 if k % 2 else 0.7), -25.2 - (k % 3) * 0.6, 0.42), DARK, bevel=0.3, amount=0.3)
    s.add(s.arch(0, 13.4, 19.4), DARK, bevel=1, amount=0)
    door = s.arch(0, 11, 17)
    s.add(door, WOOD, bevel=1.4)
    for x in (-3.4, -1.1, 1.2, 3.5):
        s.add(s.box(x - 0.2, -17, 0.4, 17), WOOD_D * 0.7, bevel=0.3, amount=0.3, clip=door)
    for y in (-12.5, -4.5):
        s.add(s.box(-5.5, y, 8.5, 1.3, 0.5), STEEL * 0.75, bevel=0.6, shadow=0.4, clip=door)
    s.add(s.circle(3.5, -8, 0.95), GOLD, bevel=0.8, shadow=0.4)
    window(s, -15.5, -12, 3.6)
    window(s, 15.5, -12, 3.6)
    for x in (-15.5, 15.5):  # flower box
        s.add(s.box(x - 4.4, -6.6, 8.8, 2.1, 0.5), WOOD_D, bevel=0.8)
        for k in range(5):
            s.add(s.circle(x - 3.3 + k * 1.65, -7.2 - (k % 2) * 0.7, 1.05), rgb(["d8584a", "6f9a4a", "f0c04a"][k % 3]), bevel=0.9)
    return s.finish(rng, 0.7, rough=0.25)


def b_farm(rng):
    s = building(72)
    niche(s, 58, 28, rgb("1c2432"))
    s.tone(s.ellipse(0, -10, 24, 9), rgb("3f8a94"), 0.35, 9)
    for y, w in ((-1.0, 53), (-14.0, 42)):
        s.add(s.box(-w / 2, y - 3.6, w, 4.6, 0.9), WOOD_D, bevel=1.3, shadow=1.6)
        s.add(s.box(-w / 2 + 1, y - 4.5, w - 2, 2.0, 0.9), rgb("4a3028"), bevel=0.9)
    return s.finish(rng, 0.85, rough=0.25)


def b_copper_smelter(rng):
    """Round copper furnace with green patina, copper ingots and green ore."""
    s = building()
    copper = rgb("c8743a")
    niche(s, 27, 22, rgb("241f22"))
    s.add(s.poly([(-2.6, -20), (2.6, -20), (1.9, -33), (-1.9, -33)]), copper * 0.85, bevel=1.1)
    s.add(s.box(-3.2, -33.4, 6.4, 1.8, 0.5), copper, bevel=0.7)
    s.add(s.ellipse(0, -13.5, 12.6, 9.0), copper, bevel=2.6, shadow=1.2)
    s.tone(s.ellipse(-6, -18, 6, 3.2), rgb("3fae8a"), 0.55, 4)
    s.tone(s.ellipse(8.5, -12, 3.5, 4.5), rgb("3fae8a"), 0.45, 4)
    s.add(s.box(-12.4, -13.6, 24.8, 1.5, 0.5), rgb("8a4a26"), bevel=0.6)
    for x in (-10, -5, 5, 10):
        s.add(s.circle(x, -12.9, 0.6), GOLD, bevel=0.4)
    s.add(s.ellipse(0, -5.6, 8.0, 5.6), rgb("341a1c"), bevel=0.8, amount=0.3)
    s.tone(s.ellipse(0, -5, 7, 4), rgb("c8481e"), 0.45, 6)
    s.add(s.poly([(-12, 0), (12, 0), (9.6, -4.2), (-9.6, -4.2)]), STONE_D, bevel=1.4)
    for k in range(5):
        s.add(s.circle(-5.6 + k * 2.8, -4.8 - (k % 2) * 0.8, 1.6), rgb("3a2c34"), bevel=1.2)
    for x, y, w in [(18.6, -2.8, 7.4), (19.8, -5.6, 5.4)]:
        s.add(s.poly([(x, y + 2.8), (x + w, y + 2.8), (x + w - 1, y), (x + 1, y)]), rgb("e08a4a"), bevel=1.1, shadow=0.7)
    for x, y, r in [(-23.4, -1.8, 2.2), (-19.8, -1.5, 1.8), (-21.6, -4.4, 1.8)]:
        s.add(s.circle(x, y, r), rgb("2fa07c"), bevel=1.1, shadow=0.6)
    return s.finish(rng, 0.8, rough=0.25)


def b_smelter(rng):
    s = building()
    s.add(s.poly([(-3.6, -19), (4.2, -19), (2.9, -32), (-1.8, -32)]), DARK, bevel=1, amount=0)
    s.add(s.poly([(4.2, -19), (6.0, -19), (4.4, -32), (2.9, -32)]), STONE, bevel=1)
    niche(s, 27, 22, rgb("341a1c"))
    s.tone(s.ellipse(0, -5, 9, 6), rgb("c8481e"), 0.45, 7)
    s.add(s.poly([(-12, 0), (12, 0), (9.6, -4.8), (-9.6, -4.8)]), STONE_D, bevel=1.4)
    for k in range(6):
        s.add(s.circle(-7 + k * 2.8, -5.4 - (k % 2) * 0.8, 1.7), rgb("3a2c34"), bevel=1.2)
    for x, y, w in [(18.6, -2.8, 7.4), (19.8, -5.6, 5.4)]:
        s.add(s.poly([(x, y + 2.8), (x + w, y + 2.8), (x + w - 1, y), (x + 1, y)]), STEEL, bevel=1.1, shadow=0.7)
    return s.finish(rng, 0.8, rough=0.25)


def b_forge(rng):
    s = building()
    niche(s, 41, 28)
    s.tone(s.circle(-10, -11, 7), rgb("d8652a"), 0.35, 9)
    s.add(s.poly([(-18.6, 0), (-2.4, 0), (-3.4, -9.6), (-17.6, -9.6)]), STONE_D * 1.15, bevel=1.8, shadow=1.4)
    for y in (-3.4, -6.6):
        s.add(s.box(-18, y, 15, 0.45), DARK, bevel=0.3, amount=0.2)
    s.add(s.box(-18.4, -11.2, 16, 2.0, 0.6), STONE, bevel=0.9)
    s.add(s.box(5.4, -6, 8.4, 6, 0.6), WOOD_D, bevel=1.4, shadow=1.2)
    s.add(s.poly([(0.6, -11.6), (3.6, -12.8), (16.6, -12.8), (16.6, -10), (12.6, -8.2), (13.2, -6), (6.4, -6), (7, -8.4), (3.6, -9.6)]), rgb("66758c"), bevel=1.3, shadow=1)
    s.add(s.box(3, -24.2, 15.5, 1.5, 0.6), WOOD_D, bevel=0.7, shadow=1)
    for x in (5.6, 10.4, 15.2):
        s.add(s.line(x, -23, x, -17, 0.55), WOOD, bevel=0.5, shadow=0.6)
        s.add(s.box(x - 1.9, -18, 3.8, 2.0, 0.5), STEEL, bevel=0.8, shadow=0.5)
    return s.finish(rng, 0.8, rough=0.25)


def b_steelworks(rng):
    """Tall crucible furnace on the left, glowing steel in a mould, ingots. The game adds fire and sparks."""
    s = building()
    niche(s, 41, 28, rgb("2a2230"))
    s.tone(s.circle(-9, -10, 13), rgb("ff8a3a"), 0.3, 10)
    s.add(s.poly([(-18.6, 0), (-1.6, 0), (-3.0, -12), (-5.4, -19), (-14.8, -19), (-17.2, -12)]) - 0.3, rgb("7c4a44"), bevel=2.6, shadow=1.4)
    for y, a, b in [(-3.6, -18.4, -1.8), (-7.4, -18.0, -2.2), (-11.2, -17.4, -2.8), (-15, -16.2, -4.0)]:
        s.add(s.box(a, y, b - a, 0.4), rgb("3a2430"), bevel=0.3, amount=0.2)
    for y in (-9.6, -18.6):
        s.add(s.box(-17.8 if y > -12 else -15.8, y, 15.6 if y > -12 else 11.6, 1.5, 0.4), STEEL * 0.72, bevel=0.7, shadow=0.5)
    s.add(s.poly([(-12.8, -1.0), (-7.4, -1.0), (-7.4, -5.4), (-8.6, -7.2), (-11.6, -7.2), (-12.8, -5.4)]) - 0.2, rgb("ffb04a"), bevel=1.2, amount=0.4)
    s.add(s.poly([(-3.6, -11.2), (2.6, -8.6), (2.6, -7.2), (-3.4, -9.4)]) - 0.1, STONE, bevel=0.8, shadow=0.6)
    s.add(s.poly([(-3.4, -11.0), (2.6, -8.6), (2.8, -5.0), (2.0, -5.0), (1.8, -8.0), (-3.4, -10.2)]), rgb("ffd070"), bevel=0.4, amount=0.3)
    s.add(s.box(0.8, -4.6, 13.6, 4.6, 0.6), STONE_D, bevel=1.2, shadow=0.9)
    s.add(s.box(2.0, -5.0, 11.2, 1.5, 0.4), rgb("ff9a34"), bevel=0.5, amount=0.4)
    for x, y in [(15.0, -2.6), (15.6, -5.2)]:
        s.add(s.poly([(x, y + 2.6), (x + 5.6, y + 2.6), (x + 4.8, y), (x + 0.8, y)]), rgb("5f8fd8"), bevel=1.0, shadow=0.6)
    s.add(s.line(5.4, -23.6, 17.6, -23.6, 0.7), WOOD_D, bevel=0.6, shadow=0.8)
    for x in (8, 12, 16):
        s.add(s.line(x, -23, x, -15.4, 0.4), STEEL * 0.8, bevel=0.35, shadow=0.5)
        s.add(np.abs(s.circle(x, -14.6, 1.2)) - 0.35, STEEL, bevel=0.4)
    return s.finish(rng, 0.8, rough=0.25)


def b_coppersmith(rng):
    """Bending bench with a copper pipe, coils on the wall and a stack of pipes."""
    s = building()
    niche(s, 41, 28)
    copper = rgb("d8803f")
    s.tone(s.circle(-6, -12, 12), rgb("ffb878"), 0.16, 10)
    for x, y, r in [(-13, -18.6, 4.2), (-3.4, -20.2, 3.2)]:
        s.add(np.abs(s.circle(x, y, r)) - 0.95, copper, bevel=0.9, shadow=0.8)
        s.add(np.abs(s.circle(x, y, r - 1.9)) - 0.6, copper * 0.8, bevel=0.6)
    s.add(s.box(-17.6, -8.6, 21, 2.0, 0.5), WOOD, bevel=1.0, shadow=1.1)
    for x in (-15.6, 0.8):
        s.add(s.box(x - 0.9, -6.6, 1.8, 6.6, 0.3), WOOD_D, bevel=0.8)
    s.add(s.box(-9.2, -11.4, 3.6, 2.9, 0.5), STEEL * 0.7, bevel=0.9, shadow=0.5)
    s.add(s.line(-16.6, -11.0, -4.6, -11.0, 1.0), copper * 1.08, bevel=0.9, shadow=0.6)
    s.add(s.line(-4.6, -11.0, 1.2, -14.6, 1.0), copper * 1.08, bevel=0.9, shadow=0.6)
    for x, y in [(8.6, -2.0), (12.6, -2.0), (16.6, -2.0), (10.6, -5.4), (14.6, -5.4), (12.6, -8.8)]:
        s.add(s.circle(x, y, 2.0), copper, bevel=1.1, shadow=0.7)
        s.add(s.circle(x, y, 1.15), rgb("3a1e20"), bevel=0.4, amount=0.3)
    s.add(s.poly([(7.4, -24.4), (17.6, -24.4), (17.6, -21), (14.6, -21), (14.6, -14), (11.4, -14), (11.4, -21), (7.4, -21)]) - 0.6, copper * 0.92, bevel=1.4, shadow=0.9)
    for x, y in [(12.9, -14.4), (12.9, -21.0)]:
        s.add(s.box(x - 2.2, y - 0.7, 4.4, 1.4, 0.3), GOLD * 0.9, bevel=0.5)
    return s.finish(rng, 0.8, rough=0.25)


def b_grove(rng):
    """Damp cave for giant mushrooms, which the game places. 3 x 3 cells."""
    s = tall()
    niche(s, 41, 44, rgb("1c2432"))
    s.tone(s.ellipse(0, -18, 15, 16), rgb("3f8a94"), 0.35, 10)
    s.add(s.poly([(-19.5, 0), (19.5, 0), (18, -3.4), (8, -4.6), (-6, -4.0), (-17, -4.8)]), rgb("4a3028"), bevel=1.8)
    for x, y, r in [(-15, -4.4, 1.3), (-3, -4.2, 1.0), (4.5, -4.8, 1.2), (16, -3.8, 1.4)]:
        s.add(s.circle(x, y, r), rgb("6f9a4a"), bevel=1)
    # chopping block with axe
    s.add(s.box(-3.4, -4.4, 6.8, 4.6, 0.8), WOOD_D * 1.2, bevel=1.2, shadow=1)
    s.add(s.ellipse(0, -4.4, 3.4, 1.0), rgb("e8cfa0"), bevel=0.7)
    s.add(s.line(0.6, -5.2, 5.4, -11, 0.5), WOOD, bevel=0.5, shadow=0.5)
    s.add(s.poly([(-1.2, -4.8), (1.6, -7.2), (2.6, -5.8), (0.4, -3.8)]), STEEL, bevel=0.8)
    return s.finish(rng, 0.85, rough=0.25)


def b_giant(rng):
    """Giant mushroom, grown by the game. Its stem is the wood."""
    s = Sheet(24, 40, 12, 38, 12)
    s.add(s.poly([(-4.2, 0), (4.4, 0), (2.8, -8), (2.4, -24), (-2.2, -24), (-2.8, -8)]) - 0.4, rgb("d8b98a"), bevel=2.6)
    for x, y, h in [(-1.4, -4, 8), (0.8, -7, 10), (-0.4, -15, 7), (1.6, -19, 4)]:
        s.add(s.line(x, y, x * 0.8, y - h, 0.25), rgb("a07a4c"), bevel=0.3, amount=0.4)
    s.add(s.ellipse(0, -22.4, 7.6, 1.9), rgb("e8d8b8"), bevel=1.2)
    pts = [(np.cos(np.pi + np.pi * k / 16) * 10.6, -22.4 + np.sin(np.pi + np.pi * k / 16) * 12.6) for k in range(17)]
    s.add(s.poly(pts + [(7, -20.8), (-7, -20.8)]), rgb("c8743c"), bevel=5, shadow=1.4)
    for x, y, r in [(-5, -27, 1.7), (0.6, -31.4, 1.5), (5.2, -26.4, 1.5), (-1.2, -25.2, 1.0), (7.8, -23.8, 0.9), (-8, -23.8, 0.9)]:
        s.add(s.circle(x, y, r), rgb("fff0cc"), bevel=0.8)
    return s.finish(rng, 0.6, rough=0.2)


def gear(s, x, y, r, col, teeth=9):
    for k in range(teeth):
        a = k * 2 * np.pi / teeth
        s.add(s.line(x + np.cos(a) * r * 0.7, y + np.sin(a) * r * 0.7, x + np.cos(a) * r * 1.12, y + np.sin(a) * r * 1.12, r * 0.17), col, bevel=r * 0.14)
    s.add(s.circle(x, y, r * 0.86), col, bevel=r * 0.24, shadow=0.5)
    s.add(s.circle(x, y, r * 0.3), DARK, bevel=0.4, amount=0.1)


def b_sawmill(rng):
    s = building()
    niche(s, 41, 28)
    s.tone(s.circle(-4, -26, 16), rgb("ffb45a"), 0.16, 14)
    for x, y in [(12.2, -2.3), (17, -2.3), (14.6, -6.2)]:  # logs
        s.add(s.circle(x, y, 2.4), WOOD_D * 1.2, bevel=1.2, shadow=0.7)
        s.add(s.circle(x, y, 1.6), rgb("e8cfa0"), bevel=0.8)
        s.add(np.abs(s.circle(x, y, 0.9)) - 0.12, rgb("b08850"), bevel=0.2, amount=0.2)
    disc = s.circle(-5, -10, 6.4)
    for k in range(16):
        a = k * np.pi / 8
        c, d = np.cos(a), np.sin(a)
        s.add(s.poly([(-5 + c * 5.8 - d * 1.1, -10 + d * 5.8 + c * 1.1), (-5 + c * 5.8 + d * 1.1, -10 + d * 5.8 - c * 1.1), (-5 + c * 7.6 - d * 0.9, -10 + d * 7.6 + c * 0.9)]), STEEL, bevel=0.5)
    s.add(disc, STEEL, bevel=1.6, shadow=0.8)
    s.add(s.circle(-5, -10, 1.3), GOLD, bevel=0.9)
    s.add(s.box(-18.5, -9.4, 27, 2.6, 0.5), WOOD, bevel=1.1, shadow=1.4)
    s.add(s.box(-17, -11.6, 11, 2.3, 0.6), rgb("e0bc80"), bevel=1, shadow=0.7)
    for x in (-16, 5):
        s.add(s.line(x, -7, x, -0.6, 1.1), WOOD_D * 1.1, bevel=0.9, shadow=0.7)
    s.add(s.ellipse(-5, -0.6, 7, 1.3), rgb("e0c088"), bevel=0.9)
    return s.finish(rng, 0.8, rough=0.25)


def b_stonecutter(rng):
    s = building()
    niche(s, 41, 28)
    s.tone(s.circle(2, -26, 16), rgb("ffb45a"), 0.14, 14)
    for x, y in [(8, -5), (13.8, -5), (10.9, -10)]:  # finished blocks
        s.add(s.box(x - 2.7, y, 5.4, 4.8, 0.5), STONE * rng.uniform(0.95, 1.12), bevel=1.2, shadow=0.8)
    s.add(s.poly([(-18, 0), (-4, 0), (-3.4, -4), (-6, -10.6), (-11, -12.4), (-16.6, -9.6), (-18.6, -4)]), STONE * 0.95, bevel=3, shadow=1.4)
    s.add(s.line(-9, -11, -7, -3, 0.25), DARK, bevel=0.3, amount=0.2)
    s.add(s.line(-8.4, -11.8, -5.4, -17.4, 0.6), STEEL, bevel=0.5, shadow=0.5)  # chisel
    s.add(s.box(-1, -23.6, 17, 1.5, 0.6), WOOD_D, bevel=0.7, shadow=1)
    for x, w in [(2.4, 4.6), (8, 3.6), (12.8, 4.0)]:
        s.add(s.line(x, -22.4, x, -16.8, 0.5), WOOD, bevel=0.45, shadow=0.5)
        s.add(s.box(x - w / 2, -17.6, w, 2.3, 0.5), STEEL * 0.9, bevel=0.8, shadow=0.5)
    for _ in range(12):
        s.add(s.circle(rng.uniform(-3, 7), -0.5, rng.uniform(0.4, 0.8)), STONE, bevel=0.4)
    return s.finish(rng, 0.8, rough=0.25)


def b_workshop(rng):
    s = building()
    niche(s, 41, 28)
    s.tone(s.circle(-2, -24, 16), rgb("ffb45a"), 0.18, 14)
    gear(s, -10, -20.4, 4.6, rgb("c89a48"))
    gear(s, -2.6, -22.4, 3.1, STEEL * 0.9, 8)
    s.add(s.box(5, -22.6, 13, 1.4, 0.5), WOOD_D, bevel=0.7, shadow=0.9)
    for k in range(4):  # bolts on the shelf
        x = 7 + k * 3
        s.add(s.line(x, -22.8, x, -26, 0.4), WOOD, bevel=0.35)
        s.add(s.poly([(x - 0.9, -25.6), (x, -27.6), (x + 0.9, -25.6)]), STEEL * 1.1, bevel=0.5)
    s.add(s.box(-17, -10.6, 32, 2.4, 0.5), WOOD, bevel=1.1, shadow=1.4)
    for x in (-15, 12.6):
        s.add(s.line(x, -8.4, x, -0.6, 1.2), WOOD_D * 1.1, bevel=1, shadow=0.7)
    s.add(s.box(-12, -5.2, 22, 1.2, 0.4), WOOD_D, bevel=0.6)
    s.add(s.box(7, -13.8, 5.6, 3.2, 0.5), rgb("66758c"), bevel=0.9, shadow=0.7)  # vice
    s.add(s.line(12.6, -12.4, 16, -12.4, 0.45), STEEL, bevel=0.4)
    gear(s, -9.4, -13, 2.2, GOLD, 8)
    s.add(s.line(-4, -11.4, 3.6, -11.6, 0.5), WOOD, bevel=0.45, shadow=0.4)
    s.add(s.poly([(3.2, -12.5), (5.4, -11.6), (3.2, -10.7)]), STEEL * 1.1, bevel=0.5)
    crate(s, -3, -4.6, 4.6)
    return s.finish(rng, 0.8, rough=0.25)


def b_roller(rng):
    """Cradle with one big boulder, tips to the left. 2 x 2 cells."""
    s = Sheet(40, 40, 20, 36, 8)
    s.add(s.line(10, -1, 6, -12, 1.5), WOOD_D * 1.2, bevel=1.2, shadow=1)
    s.add(s.line(-9, -1, -9, -8, 1.5), WOOD_D * 1.2, bevel=1.2, shadow=1)
    s.add(s.poly([(np.cos(k * 0.7) * 9.6 * rng.uniform(0.93, 1.04) + 0.6, -21.4 + np.sin(k * 0.7) * 9.6 * rng.uniform(0.93, 1.04)) for k in range(9)]), STONE, bevel=5.5, shadow=1)
    s.add(s.line(-2, -27, 1.6, -21.4, 0.3), DARK, bevel=0.3, amount=0.2)
    s.add(s.line(1.6, -21.4, 0.4, -17, 0.25), DARK, bevel=0.3, amount=0.2)
    s.add(s.line(-17.5, -7.6, 13.5, -14.4, 1.7), WOOD, bevel=1.4, shadow=1.2)
    s.add(s.line(-11.4, -8.6, -11.4, -17.4, 1.0), rgb("8a5a34"), bevel=0.9, shadow=0.8)
    gear(s, 12.4, -8, 3.4, rgb("c89a48"))
    s.add(s.line(12.4, -8, 17.4, -13, 0.7), WOOD, bevel=0.6, shadow=0.5)
    s.add(s.circle(17.4, -13, 1.3), rgb("c43a30"), bevel=1)
    return s.finish(rng, 0.75, rough=0.2)


def b_trapdoor(rng):
    """Winch and props below a hatch in the path. 2 x 2 cells."""
    s = Sheet(40, 40, 20, 36, 8)
    for x in (-13, 13):
        s.add(s.line(x, -0.6, x, -28, 1.5), WOOD_D * 1.2, bevel=1.2, shadow=1)
    s.add(s.box(-16, -31.4, 32, 3.6, 0.7), WOOD, bevel=1.4, shadow=1.3)
    for x in (-8, 0, 8):
        s.add(s.box(x - 0.2, -31.2, 0.4, 3.2), WOOD_D * 0.7, bevel=0.3, amount=0.3)
    s.add(s.line(-7, -28, 0, -12.4, 0.45), rgb("e0c890"), bevel=0.4)
    s.add(s.line(7, -28, 0, -12.4, 0.45), rgb("e0c890"), bevel=0.4)
    s.add(s.box(-10.6, -2.6, 21.2, 2.6, 0.6), WOOD_D, bevel=1)
    for x in (-7, 7):
        s.add(s.line(x, -2, x, -10.6, 1.1), WOOD_D * 1.15, bevel=0.9)
    s.add(s.box(-8.6, -13, 17.2, 4.6, 1.6), WOOD, bevel=1.8, shadow=1)
    for x in (-3.4, -1.1, 1.2, 3.5):
        s.add(s.line(x, -12.9, x - 0.4, -8.6, 0.5), rgb("e0c890"), bevel=0.4)
    gear(s, 10.4, -10.6, 3.6, STEEL * 0.85)
    s.add(s.line(10.4, -10.6, 15.6, -5.4, 0.7), STEEL * 0.7, bevel=0.5)
    s.add(s.circle(15.6, -5.4, 1.2), rgb("c43a30"), bevel=0.9)
    return s.finish(rng, 0.75, rough=0.2)


def b_hatch(rng):
    """Closed hatch, lies on the path. Origin at the middle of its upper edge."""
    s = Sheet(28, 10, 14, 4, 16)
    for k in range(5):
        s.add(s.box(-11 + k * 4.4, -0.9, 4.2, 2.6, 0.5), WOOD * rng.uniform(0.88, 1.05), bevel=0.8, shadow=0.4)
    for x in (-11.4, 11.4):
        s.add(s.box(x - 1.2, -1.4, 2.4, 4.0, 0.6), STEEL * 0.75, bevel=0.7, shadow=0.4)
    return s.finish(rng, 0.6, rough=0.15)


def b_hatch_open(rng):
    """The same hatch with both flaps down."""
    s = Sheet(28, 20, 14, 4, 16)
    s.add(s.box(-10.4, -0.8, 20.8, 14.4, 1.2), DARK, bevel=1, amount=0)
    for side in (-1, 1):
        s.add(s.poly([(10.8 * side, -0.6), (9.2 * side, -0.6), (7.2 * side, 10.6), (9.2 * side, 11)]), WOOD * 0.9, bevel=0.8, shadow=0.5)
        s.add(s.box(11.4 * side - 1.2, -1.4, 2.4, 4.0, 0.6), STEEL * 0.75, bevel=0.7, shadow=0.4)
    for x in (-4.6, -1.5, 1.6, 4.7):
        s.add(s.poly([(x - 1.1, 13.4), (x, 7.4), (x + 1.1, 13.4)]), STEEL, bevel=0.6)
    return s.finish(rng, 0.6, rough=0.15)


def b_pitch(rng):
    """Kettle of pitch over a fire pit, barrels beside it. The game adds flame and bubbles."""
    s = building()
    niche(s, 41, 28, rgb("30222c"))
    s.tone(s.circle(-4, -8, 13), rgb("ff8a3a"), 0.3, 10)
    for x in (-15, 7):
        s.add(s.line(x, -0.8, x, -21, 1.0), WOOD_D * 1.2, bevel=0.9, shadow=0.8)
    s.add(s.line(-17, -21, 9, -21, 1.1), WOOD, bevel=1, shadow=0.8)
    for x in (-10, 2):
        s.add(s.line(x, -20.5, x, -14, 0.35), STEEL * 0.7, bevel=0.3)
    s.add(s.poly([(-12.4, -14.6), (4.4, -14.6), (3.4, -8), (0, -5), (-8, -5), (-11.4, -8)]) - 0.4, STEEL * 0.55, bevel=2.6, shadow=1)
    s.add(s.ellipse(-4, -14.6, 9.2, 1.9), STEEL * 0.75, bevel=0.9, shadow=0.5)
    s.add(s.ellipse(-4, -14.8, 7.8, 1.2), rgb("1c1420"), bevel=0.6, amount=0.4)
    s.add(s.poly([(4.2, -14.6), (6.0, -14.0), (5.6, -9.6), (4.2, -8.4), (3.8, -11)]) - 0.2, rgb("1c1420"), bevel=0.8)
    for k in range(5):
        s.add(s.line(-10 + k * 2.6, -0.9, -7.4 + k * 2.4, -2.6, 0.9), WOOD_D, bevel=0.8, shadow=0.4)
    for x in (12.4, 17.6):
        s.add(s.box(x - 2.5, -6.6, 5, 6.6, 1.2), WOOD, bevel=1.5, shadow=0.7)
        for y in (-5.4, -1.8):
            s.add(s.box(x - 2.6, y, 5.2, 0.8, 0.2), STEEL * 0.7, bevel=0.4)
    s.add(s.ellipse(12.4, -6.6, 2.2, 0.6), rgb("1c1420"), bevel=0.3)
    return s.finish(rng, 0.8, rough=0.25)


def b_powder(rng):
    """Millstones, a heap of sulphur and red powder kegs."""
    s = building()
    niche(s, 41, 28)
    s.add(s.poly([(-19, 0), (-7.6, 0), (-10.4, -4.4), (-13.4, -6.4), (-16.6, -4)]) - 0.2, rgb("d8d83c"), bevel=1.8, shadow=0.7)
    s.add(s.box(-7, -4.6, 14.6, 4.6, 0.8), STONE_D * 1.2, bevel=1.4, shadow=0.8)
    s.add(s.ellipse(0.3, -4.8, 8.6, 1.8), STONE, bevel=1, shadow=0.5)
    s.add(s.circle(-0.4, -10.4, 5.8), STONE, bevel=2, shadow=1)
    s.add(np.abs(s.circle(-0.4, -10.4, 3.7)) - 0.25, STONE_D, bevel=0.3, amount=0.3)
    s.add(s.line(-0.4, -10.4, 10, -14.4, 0.8), WOOD, bevel=0.7, shadow=0.6)
    s.add(s.circle(-0.4, -10.4, 1.4), GOLD, bevel=1)
    for x, y in [(12, 0), (17.4, 0), (14.8, -7)]:
        s.add(s.box(x - 2.6, y - 6.8, 5.2, 6.8, 1.3), rgb("c43a30"), bevel=1.6, shadow=0.7)
        for d in (-5.8, -1.9):
            s.add(s.box(x - 2.7, y + d, 5.4, 0.9, 0.2), rgb("3a2a30"), bevel=0.4)
        s.add(s.circle(x, y - 3.5, 0.9), rgb("fff0d0"), bevel=0.3)
    return s.finish(rng, 0.8, rough=0.25)


def b_kitchen(rng):
    """Stove with a soup pot, a table with bowls and strings of mushrooms. The game adds the fire."""
    s = building()
    niche(s, 41, 28)
    s.tone(s.circle(-8, -8, 13), rgb("ff9a44"), 0.28, 10)
    s.add(s.box(-17.6, -9.6, 17, 9.6, 0.8), STONE * 0.92, bevel=1.5, shadow=1)
    s.add(s.box(-18.6, -11.2, 19, 2.2, 0.5), STONE_D * 1.15, bevel=0.9, shadow=0.6)
    s.add(s.box(-12.6, -7.4, 7.4, 6.4, 1.6), rgb("241820"), bevel=0.8, amount=0.3)
    s.add(s.poly([(-14.4, -19.4), (-2.6, -19.4), (-3.4, -12.6), (-5, -11.2), (-12, -11.2), (-13.6, -12.6)]) - 0.3, rgb("b8683a"), bevel=2.2, shadow=0.9)
    s.add(s.ellipse(-8.5, -19.4, 6.2, 1.3), rgb("d88a50"), bevel=0.6)
    s.add(s.ellipse(-8.5, -19.5, 5.0, 0.8), rgb("f0c878"), bevel=0.4)
    s.add(s.line(-5.6, -19.4, -2.2, -25, 0.6), WOOD, bevel=0.5, shadow=0.5)
    s.add(s.box(3, -8.4, 16.4, 1.8, 0.4), WOOD, bevel=1, shadow=1)
    for x in (4.6, 17.4):
        s.add(s.box(x - 0.8, -6.8, 1.6, 6.8, 0.3), WOOD_D, bevel=0.7)
    for x, c in [(6.6, "d8d0c0"), (11.4, "d8d0c0"), (16, "c98a5a")]:
        s.add(s.poly([(x - 2, -10.6), (x + 2, -10.6), (x + 1.1, -8.5), (x - 1.1, -8.5)]) - 0.15, rgb(c), bevel=0.8, shadow=0.4)
        s.add(s.ellipse(x, -10.7, 1.9, 0.5), rgb("e8b060"), bevel=0.3)
    s.add(s.line(2.6, -24.4, 17.6, -21.6, 0.3), WOOD_D, bevel=0.3)
    for k, c in enumerate(["d8503c", "e8d8b8", "d8503c", "5a9ac8", "e8d8b8"]):
        x, y = 4.6 + k * 2.8, -23.2 + k * 0.5
        s.add(s.box(x - 0.4, y, 0.8, 2.6, 0.2), rgb("f2e4c8"), bevel=0.4)
        s.add(s.ellipse(x, y + 0.2, 1.5, 1.1), rgb(c), bevel=0.8, shadow=0.4)
    return s.finish(rng, 0.8, rough=0.25)


def b_brewery(rng):
    """Copper still, big casks and a row of mugs."""
    s = building()
    niche(s, 41, 28)
    s.tone(s.circle(-9, -10, 12), rgb("ffb050"), 0.18, 10)
    copper = rgb("d07a3e")
    s.add(s.box(-17, -3.4, 14, 3.4, 0.5), STONE_D * 1.15, bevel=1.1, shadow=0.7)
    s.add(s.ellipse(-10, -8.6, 7.0, 6.0), copper, bevel=3.4, shadow=1.1)
    s.add(np.abs(s.ellipse(-10, -8.6, 7.0, 2.2)) - 0.3, copper * 0.7, bevel=0.3, amount=0.3)
    s.add(s.poly([(-12.6, -13.6), (-7.4, -13.6), (-8.8, -18.6), (-11.2, -18.6)]) - 0.2, copper * 1.06, bevel=1.4, shadow=0.5)
    for a, b in [((-10, -18.8), (-7.4, -21.2)), ((-7.4, -21.2), (-1.4, -18.6)), ((-1.4, -18.6), (-1.4, -6.2))]:
        s.add(s.line(*a, *b, 0.9), copper * 1.1, bevel=0.8, shadow=0.5)
    for x, y, r in [(5.6, -5.4, 5.2), (15.4, -5.4, 5.0), (10.6, -14.2, 4.8)]:
        s.add(s.circle(x, y, r), WOOD_D, bevel=2, shadow=1)
        s.add(s.circle(x, y, r * 0.8), WOOD * 1.05, bevel=1.4)
        s.add(np.abs(s.circle(x, y, r * 0.9)) - 0.35, GOLD * 0.75, bevel=0.4)
        s.add(s.circle(x, y + r * 0.45, 0.8), WOOD_D * 0.7, bevel=0.5)
    s.add(s.box(5.2, -2.2, 0.9, 2.0, 0.2), GOLD, bevel=0.5)
    return s.finish(rng, 0.8, rough=0.25)


def b_hungry(rng):
    """Thought bubble with an empty bowl, shown over hungry dwarves. Origin at its tip."""
    s = Sheet(16, 18, 8, 17, 8)
    white = rgb("fff8ea")
    s.add(s.circle(0, -1.4, 0.9), white, bevel=0.5)
    s.add(s.circle(0.8, -3.6, 1.2), white, bevel=0.6)
    s.add(s.ellipse(0, -10, 6.8, 5.6), white, bevel=1.6, shadow=0.6)
    s.add(s.poly([(-4, -10.6), (4, -10.6), (2.4, -6.8), (-2.4, -6.8)]) - 0.2, rgb("b8683a"), bevel=1, shadow=0.4)
    s.add(s.ellipse(0, -10.7, 3.9, 0.9), rgb("4a2c22"), bevel=0.4, amount=0.4)
    return s.finish(rng, 0.4, rough=0.08)


def b_spout(rng):
    """Tilting kettle that pours pitch to the left. 2 x 2 cells."""
    s = Sheet(40, 40, 20, 36, 8)
    for x in (-8, 11):
        s.add(s.line(x, -0.8, 1.5 + (x - 1.5) * 0.35, -14, 1.5), WOOD_D * 1.2, bevel=1.2, shadow=1)
    s.add(s.box(-11, -2, 24, 2, 0.6), WOOD_D, bevel=1)
    s.add(s.poly([(-8.4, -19.4), (10.4, -25.2), (11.4, -16), (6, -10.4), (-1.6, -9.6), (-6.4, -13)]) - 0.5, STEEL * 0.58, bevel=3, shadow=1.2)
    s.add(s.poly([(-9.6, -19.8), (10.6, -26.2), (11.2, -23.8), (-9.0, -17.4)]) - 0.2, STEEL * 0.85, bevel=0.9, shadow=0.6)
    s.add(s.poly([(-8, -20.6), (-16.4, -18.4), (-17.4, -15.4), (-7.6, -16.6)]) - 0.2, STEEL * 0.7, bevel=1)
    s.add(s.poly([(-8.4, -19.6), (-16.4, -17.6), (-18.4, -11), (-16.6, -7.4), (-15.4, -13.6), (-8, -17.8)]) - 0.2, rgb("1c1420"), bevel=1)
    s.add(s.circle(2, -15.4, 1.8), GOLD, bevel=1.2, shadow=0.6)
    s.add(s.line(10.6, -17, 17, -9.4, 0.8), WOOD, bevel=0.7, shadow=0.6)
    s.add(s.circle(17, -9.4, 1.4), rgb("c43a30"), bevel=1)
    return s.finish(rng, 0.7, rough=0.2)


def b_steam(rng):
    """Copper boiler with a gauge and a nozzle to the left. 2 x 2 cells."""
    s = Sheet(40, 40, 20, 36, 8)
    copper = rgb("d8803f")
    s.add(s.box(-9, -4.6, 22, 4.6, 0.6), STONE_D * 1.1, bevel=1.4, shadow=1)
    s.add(s.box(-1.6, -3.6, 7, 3.0, 0.6), rgb("ff8a34"), bevel=0.6, amount=0.4)
    s.add(s.poly([(-6.8, -5), (11, -5), (11.8, -9), (11.4, -17), (8, -21.6), (-3.8, -21.6), (-7.2, -17), (-7.6, -9)]) - 0.6, copper, bevel=3.6, shadow=1.2)
    for y in (-8.6, -16.8):
        s.add(s.box(-7.9, y, 20, 1.4, 0.3), copper * 0.62, bevel=0.5)
        for x in (-6, -1, 5, 10):
            s.add(s.circle(x, y + 0.7, 0.55), GOLD, bevel=0.4)
    s.add(s.box(-0.4, -26.2, 5, 5, 0.8), copper * 0.85, bevel=1.2, shadow=0.7)
    s.add(s.line(2.1, -26, -9, -25.4, 1.5), copper * 1.08, bevel=1.3, shadow=0.7)
    s.add(s.line(-9, -25.4, -12, -19, 1.5), copper * 1.08, bevel=1.3, shadow=0.6)
    s.add(s.poly([(-10.8, -21.2), (-10.8, -14.4), (-18.8, -12.6), (-18.8, -22.6)]) - 0.3, copper * 0.95, bevel=1.8, shadow=0.8)
    s.add(np.abs(s.ellipse(-18.4, -17.6, 1.2, 5.0)) - 0.6, GOLD, bevel=0.7)
    s.add(s.circle(3.4, -12.6, 3.1), GOLD, bevel=0.9, shadow=0.6)
    s.add(s.circle(3.4, -12.6, 2.3), rgb("fff4dc"), bevel=0.5)
    s.add(s.line(3.4, -12.6, 5.0, -14.0, 0.3), rgb("c43a30"), bevel=0.2)
    s.add(np.abs(s.circle(13.6, -21.4, 2.2)) - 0.6, rgb("c43a30"), bevel=0.6, shadow=0.5)
    s.add(s.line(11, -18.6, 13.4, -20.6, 0.6), STEEL, bevel=0.5)
    return s.finish(rng, 0.65, rough=0.15)


def scroll(s, k):
    s.add(s.box(-5.2 * k, -5.4 * k, 10.4 * k, 10.8 * k, 0.6), rgb("f0dcae"), bevel=1.1, shadow=0.8)
    ink = rgb("3f68a8")
    s.add(np.abs(s.circle(0, 0.2 * k, 2.7 * k)) - 0.35 * k, ink, bevel=0.2, amount=0.1)
    for a in range(4):
        dx, dy = np.cos(a * np.pi / 2 + 0.78), np.sin(a * np.pi / 2 + 0.78)
        s.add(s.line(dx * 2.7 * k, 0.2 * k + dy * 2.7 * k, dx * 4.0 * k, 0.2 * k + dy * 4.0 * k, 0.35 * k), ink, bevel=0.2, amount=0.1)
    for y in (-6.0, 6.0):
        s.add(s.box(-7.0 * k, (y - 1.2) * k, 14.0 * k, 2.4 * k, 1.1 * k), rgb("dcb878"), bevel=1.0 * k, shadow=0.6)
        for x in (-7.2, 7.2):
            s.add(s.circle(x * k, y * k, 1.1 * k), rgb("c43a30"), bevel=0.7 * k)


def b_plan(rng):
    """Old building plan on a scroll. Marks halls on the map and traps whose plan is missing."""
    s = Sheet(18, 18, 9, 9, 8)
    scroll(s, 1.0)
    return s.finish(rng, 0.45, rough=0.1)


def b_blast(rng):
    """Powder kegs behind an iron funnel. 2 x 2 cells."""
    s = Sheet(40, 40, 20, 36, 8)
    s.add(s.box(-13, -2.2, 28, 2.2, 0.6), WOOD_D, bevel=1)
    s.add(s.poly([(-17.4, -22.8), (-17.4, -5), (-6, -9.6), (-6, -18.4)]) - 0.4, STEEL * 0.7, bevel=2.2, shadow=1.1)
    s.add(s.box(-18.6, -24, 2.8, 20, 0.8), STEEL * 0.95, bevel=1, shadow=0.7)
    for y in (-20, -8):
        s.add(s.circle(-17.2, y, 0.7), GOLD, bevel=0.5)
    s.add(s.box(-6.4, -19.4, 3.4, 10.8, 0.5), GOLD, bevel=1.1, shadow=0.6)
    for x, y in [(1.4, -2), (9.8, -2), (5.6, -13)]:
        s.add(s.box(x - 4, y - 10.6, 8, 10.6, 1.8), rgb("c43a30"), bevel=2.2, shadow=0.9)
        for d in (-9, -3):
            s.add(s.box(x - 4.2, y + d, 8.4, 1.2, 0.3), rgb("3a2a30"), bevel=0.5)
        s.add(s.circle(x, y - 5.4, 1.3), rgb("fff0d0"), bevel=0.4)
    s.add(s.line(5.6, -23.4, 9.4, -27.4, 0.45), rgb("e0c890"), bevel=0.3)
    s.add(s.circle(9.8, -27.9, 1.3), rgb("ffb030"), bevel=0.8)
    return s.finish(rng, 0.7, rough=0.2)


def b_prism(rng):
    """Big crystal between brass rings, looks to the left. 2 x 2 cells."""
    s = Sheet(40, 40, 20, 36, 8)
    s.add(s.poly([(-9, 0), (10, 0), (6.4, -7), (-5.4, -7)]) - 0.3, STONE, bevel=2, shadow=1)
    s.add(s.box(-6.4, -8.6, 13.6, 2.4, 0.6), GOLD, bevel=1, shadow=0.7)
    s.add(np.abs(s.ellipse(0.4, -18.4, 11.4, 10.2)) - 0.9, GOLD, bevel=0.9, shadow=0.8)
    s.tone(s.circle(0.4, -18.4, 8), rgb("9ff4ff"), 0.4, 6)
    s.add(s.poly([(-8.6, -18.4), (-2.6, -25), (5.4, -24), (9.0, -18.4), (5.0, -12.6), (-2.6, -12)]) - 0.3, rgb("4fd8ec"), bevel=3.2, shadow=1)
    s.add(s.poly([(-8, -18.4), (-2.4, -24.4), (0.6, -18.6)]), rgb("b8f8ff"), bevel=0.8, alpha=0.75)
    s.add(np.abs(s.ellipse(-13.2, -18.4, 2.0, 5.2)) - 0.7, GOLD, bevel=0.8, shadow=0.6)
    s.add(s.line(-11, -18.4, 11.4, -18.4, 0.001), GOLD, bevel=0.1, alpha=0.0)
    s.add(s.line(8, -7.4, 11.6, -14.6, 0.8), GOLD * 0.85, bevel=0.6)
    return s.finish(rng, 0.65, rough=0.15)


def b_quarry(rng):
    """Stepped rock face with wedges and a sledge full of stones."""
    s = building()
    niche(s, 41, 28, rgb("4a4048"))
    steps = [(-20, 14, -21), (-7, 15, -14), (7, 13, -7.4)]
    for k, (x, w, top) in enumerate(steps):
        s.add(s.poly([(x, 0), (x + w, 0), (x + w - 0.6, top + 0.8), (x + w * 0.5, top), (x + 0.6, top + 0.6)]) - 0.2, STONE * (0.82 + 0.1 * k), bevel=2.4, shadow=1.2)
        s.add(s.line(x + 3, top * 0.55, x + w - 3, top * 0.5, 0.25), DARK, bevel=0.3, amount=0.2)
        s.add(s.line(x + w * 0.45, top + 1.5, x + w * 0.5, top * 0.55, 0.25), DARK, bevel=0.3, amount=0.2)
    for x, y in [(-10.6, -13.6), (2.4, -13.0), (-14.8, -20.4)]:
        s.add(s.poly([(x - 0.9, y - 2.6), (x + 0.9, y - 2.6), (x + 0.2, y + 1.6), (x - 0.2, y + 1.6)]), STEEL, bevel=0.5, shadow=0.5)
    s.add(s.box(6.6, -2.6, 13, 1.5, 0.6), WOOD, bevel=0.8, shadow=0.7)
    for x, y, r in [(9, -4.4, 2.0), (13, -4.8, 2.4), (16.8, -4.2, 1.8), (11.2, -7.4, 1.8)]:
        s.add(s.poly([(x + np.cos(k) * r * rng.uniform(0.85, 1.1), y + np.sin(k) * r * rng.uniform(0.85, 1.05)) for k in range(6)]), rgb("c4bcb4"), bevel=1.3, shadow=0.6)
    return s.finish(rng, 0.8, rough=0.25)


def b_mine(rng):
    """Timber portal with rails and a cart. The back stays open: the vein shows through."""
    s = building()
    s.add(s.box(-23, -1.6, 46, 1.6, 0.4), STEEL * 0.7, bevel=0.6)
    for k in range(9):
        s.add(s.box(-22 + k * 5.2, -1.0, 2.6, 1.4, 0.3), WOOD_D, bevel=0.5)
    for x, lean in ((-20, 1.6), (20, -1.6)):
        s.add(s.line(x, -1.5, x + lean, -27, 2.0), WOOD, bevel=1.7, shadow=1.4)
        s.add(s.line(x + lean, -18, x + lean * 5.2, -27, 1.1), WOOD_D * 1.2, bevel=0.9, shadow=0.8)
        for y in (-6, -22):
            s.add(s.line(x - 2, y, x + 2.4, y - 0.6, 0.7), rgb("d8b87a"), bevel=0.5)
    s.add(s.box(-24, -30.5, 48, 4.4, 1), WOOD, bevel=1.8, shadow=1.6)
    for x in (-18.4, 18.4):
        s.add(s.circle(x, -28.3, 0.9), STEEL, bevel=0.7)
    # cart
    for x, r, c in [(7.6, 2.0, 1.0), (10.6, 2.4, 0.9), (13.6, 1.9, 1.05)]:
        s.add(s.circle(x, -10.2, r), rgb("8a8088") * c, bevel=1.5)
    s.add(s.poly([(4, -10), (17.4, -10), (15.6, -3), (5.8, -3)]), WOOD_D * 1.25, bevel=1.3, shadow=1.2)
    s.add(s.box(3.6, -10.6, 14.2, 1.5, 0.5), STEEL * 0.8, bevel=0.7)
    for x in (7.4, 14):
        s.add(s.circle(x, -2.6, 1.9), STEEL * 0.62, bevel=1.1, shadow=0.5)
        s.add(s.circle(x, -2.6, 0.6), GOLD, bevel=0.5)
    return s.finish(rng, 0.75, rough=0.25)


def b_rockfall(rng):
    """Bin full of stones with a chute to the left. 2 x 2 cells."""
    s = Sheet(40, 40, 20, 36, 8)
    for x in (-10, 12):
        s.add(s.line(x, -1, x, -21, 1.6), WOOD_D * 1.2, bevel=1.3, shadow=1)
    s.add(s.line(-10, -3, 12, -13, 0.9), WOOD_D, bevel=0.8)
    for x, y, r in [(-6, -25, 3.6), (0.5, -26.5, 4.0), (7.5, -25, 3.7), (3.6, -30, 3.2), (-3, -30, 2.9)]:
        s.add(s.poly([(x + np.cos(k * 0.9) * r * rng.uniform(0.88, 1.1), y + np.sin(k * 0.9) * r * rng.uniform(0.85, 1.05)) for k in range(7)]), STONE * rng.uniform(0.85, 1.12), bevel=2, shadow=0.8)
    s.add(s.poly([(-12, -25), (14, -25), (11, -13), (-9, -16)]), WOOD, bevel=1.6, shadow=1.4)
    for x in (-6, 0, 6):
        s.add(s.line(x, -24, x + 0.4, -15.5, 0.3), WOOD_D * 0.7, bevel=0.3, amount=0.3)
    s.add(s.box(-12.6, -25.8, 27.4, 1.9, 0.6), STEEL * 0.75, bevel=0.8)
    s.add(s.poly([(-8, -18), (-8, -13.6), (-19, -8.6), (-19, -12)]), WOOD_D * 1.3, bevel=1.1, shadow=1)
    s.add(s.line(12, -12, 17, -20, 0.8), WOOD, bevel=0.7, shadow=0.6)
    s.add(s.circle(17, -20, 1.4), rgb("c43a30"), bevel=1.1)
    return s.finish(rng, 0.75, rough=0.2)


def b_thrower(rng):
    """Heavy crossbow on a stand, aims to the left. 2 x 2 cells."""
    s = Sheet(40, 40, 20, 36, 8)
    for x in (-7, 9):
        s.add(s.line(1, -11, x, -0.8, 1.5), WOOD_D * 1.2, bevel=1.2, shadow=1)
    s.add(s.box(-9, -2, 20, 2, 0.6), WOOD_D, bevel=1)
    s.add(s.line(-13, -15.5, 14, -12, 1.9), WOOD, bevel=1.6, shadow=1.2)
    s.add(s.line(-9.6, -15.3, -5, -26, 1.2, 0.7), STEEL, bevel=1, shadow=0.8)
    s.add(s.line(-9.6, -15.3, -7.2, -5, 1.2, 0.7), STEEL * 0.85, bevel=1, shadow=0.8)
    s.add(s.line(-5, -26, 6, -13.2, 0.3), rgb("f0e4c8"), bevel=0.3)
    s.add(s.line(-7.2, -5, 6, -13.2, 0.3), rgb("f0e4c8"), bevel=0.3)
    s.add(s.line(-16.5, -17.4, 6, -14.6, 0.55), rgb("d8b87a"), bevel=0.5)
    s.add(s.poly([(-19, -17.7), (-15.4, -19), (-15.8, -15.8)]), STEEL * 1.1, bevel=0.6)
    s.add(s.circle(1, -11.6, 2.1), GOLD, bevel=1.4, shadow=0.6)
    s.add(s.circle(13.4, -11.4, 2.6), WOOD_D * 1.3, bevel=1.4, shadow=0.6)
    s.add(s.circle(13.4, -11.4, 0.9), STEEL, bevel=0.7)
    return s.finish(rng, 0.65, rough=0.2)


def b_embrasure(rng):
    """Opening in the outer crust, 16 x 16 units around its middle."""
    s = Sheet(20, 20, 10, 10, 16)
    s.add(s.circle(0, 0, 6.2), DARK, bevel=1, amount=0)
    for k in range(9):
        a = k * 2 * np.pi / 9 + rng.uniform(-0.1, 0.1)
        x, y = np.cos(a) * 6.4, np.sin(a) * 6.4
        s.add(s.circle(x, y, rng.uniform(2.1, 2.6)), STONE * rng.uniform(0.82, 1.1), bevel=1.6, shadow=0.7)
    return s.finish(rng, 0.6, rough=0.2)


def b_boulder(rng):
    s = Sheet(12, 12, 6, 6, 16)
    s.add(s.poly([(np.cos(k * 0.785) * 4.4 * rng.uniform(0.88, 1.08), np.sin(k * 0.785) * 4.4 * rng.uniform(0.88, 1.08)) for k in range(8)]), STONE, bevel=3)
    return s.finish(rng, 0.6, rough=0.15)


def b_bolt(rng):
    """Points to the right."""
    s = Sheet(20, 6, 10, 3, 16)
    s.add(s.line(-8, 0, 6, 0, 0.6), WOOD, bevel=0.5)
    s.add(s.poly([(5, -1.7), (9.4, 0), (5, 1.7)]), STEEL * 1.1, bevel=0.8)
    for k in (-1, 1):
        s.add(s.poly([(-9, 1.9 * k), (-6, 0.4 * k), (-4, 0.4 * k), (-6, 1.9 * k)]), rgb("c43a30"), bevel=0.4)
    return s.finish(rng, 0.45, rough=0.1)


# --- elf: like the dwarf, all parts on one canvas with the feet at the origin, facing right

def elf():
    return Sheet(32, 36, 14, 32, 14)


def e_leg(rng):
    """Used for both legs, hip at (0, -9)."""
    s = elf()
    s.add(s.line(0, -9, 0, -2.4, 1.25, 1.0), rgb("e4dcc4"), bevel=1)
    s.add(s.poly([(-1.3, 0), (3.0, 0), (3.6, -0.9), (1.1, -4.2), (-1.3, -4.2)]) - 0.15, rgb("7a5a34"), bevel=1)
    return s.finish(rng, 0.35, rough=0.1)


def e_body(rng):
    """Light grey, tinted by the kind of elf."""
    s = elf()
    s.add(s.poly([(-2.8, -17.6), (-6.6, -9), (-7.4, -4.6), (-3.4, -6.4), (-1, -9)]) - 0.2, rgb("a8a4a8"), bevel=1.8)
    s.add(s.poly([(-2.6, -18.4), (2.6, -18.4), (3.0, -13), (3.9, -7.0), (-3.4, -7.0), (-2.6, -13)]) - 0.3, rgb("dcd8d4"), bevel=2.2, shadow=0.6)
    s.add(s.box(-3.0, -12.7, 6.2, 1.3, 0.4), GOLD, bevel=0.7)
    return s.finish(rng, 0.38, rough=0.12)


def e_head(rng):
    s = elf()
    s.add(s.poly([(-3.4, -25.6), (0.2, -27.6), (1.6, -24), (-1.4, -18), (-4.8, -14.6), (-4.6, -20)]) - 0.3, rgb("f0d890"), bevel=1.8)
    s.add(s.ellipse(0.7, -22.3, 2.6, 3.1), rgb("f4d0ac"), bevel=2.1, shadow=0.4)
    s.add(s.poly([(-0.6, -21.6), (-5.0, -25.4), (-0.2, -23.6)]), rgb("f0c49c"), bevel=0.7, shadow=0.3)
    s.add(s.poly([(-2.2, -24), (0.2, -26), (3.2, -24.6), (3.0, -23.7), (0, -24.6)]) - 0.3, rgb("f0d890"), bevel=0.9)
    s.add(s.ellipse(2.0, -22.5, 0.5, 0.65), rgb("2f6a4a"), bevel=0.2, amount=0)
    s.add(s.line(1.2, -23.8, 2.8, -23.5, 0.22), rgb("a8803c"), bevel=0.2)
    s.add(s.poly([(3.0, -22.3), (4.2, -21.2), (3.0, -20.9)]) - 0.1, rgb("f0c49c"), bevel=0.5)
    return s.finish(rng, 0.3, rough=0.1)


def e_helmet(rng):
    s = elf()
    s.add(s.poly([(-2.8, -22.4), (-2.6, -25.4), (0.2, -27.6), (3.0, -26), (3.6, -23.4), (0.8, -24.0)]) - 0.3, STEEL, bevel=1.4)
    s.add(s.poly([(-1.2, -26.4), (-5.6, -30.4), (-3.4, -25.2)]) - 0.2, GOLD, bevel=0.8)
    return s.finish(rng, 0.3, rough=0.1)


def e_arm(rng):
    """Stretched to the right from the shoulder at (0, -16.6). Light grey, tinted."""
    s = elf()
    s.add(s.line(0, -16.6, 5.0, -16.6, 1.25, 0.95), rgb("dcd8d4"), bevel=1)
    s.add(s.circle(6.2, -16.6, 1.15), rgb("f4d0ac"), bevel=0.9)
    return s.finish(rng, 0.3, rough=0.1)


def e_spear(rng):
    """Held at (6.2, -16.6), pointing up."""
    s = elf()
    s.add(s.line(6.2, -5.5, 6.2, -27, 0.45), rgb("d8c08a"), bevel=0.4)
    s.add(s.poly([(4.9, -26), (6.2, -31.2), (7.5, -26), (6.2, -25)]), STEEL * 1.1, bevel=0.8)
    return s.finish(rng, 0.3, rough=0.08)


def e_shield(rng):
    s = elf()
    s.add(s.poly([(2.2, -17.6), (6, -19), (9.8, -17.6), (9.4, -11), (6, -6.6), (2.6, -11)]) - 0.3, rgb("4f8a5a"), bevel=1.6, shadow=0.7)
    s.add(np.abs(s.poly([(2.2, -17.6), (6, -19), (9.8, -17.6), (9.4, -11), (6, -6.6), (2.6, -11)]) + 0.5) - 0.35, GOLD, bevel=0.5)
    s.add(s.poly([(6, -16.4), (7.7, -12.8), (6, -9.8), (4.3, -12.8)]), rgb("f0ead0"), bevel=0.8)
    return s.finish(rng, 0.32, rough=0.1)


def e_hood(rng):
    """Druid: leafy hood with small antlers."""
    s = elf()
    for d in (0, 2.6):
        s.add(s.line(-1.4 + d, -26, -3.2 + d * 2.2, -30.6, 0.4), rgb("c8a878"), bevel=0.35)
        s.add(s.line(-2.4 + d * 1.6, -28.6, -4.4 + d * 2.8, -28.9, 0.3), rgb("c8a878"), bevel=0.3)
    s.add(s.poly([(-5.4, -14.4), (-5.6, -21), (-3.6, -26), (0.4, -27.8), (3.6, -25.6), (3.4, -24), (0.4, -24.8), (-1.6, -22), (-2.0, -15.4)]) - 0.3, rgb("3f7a4a"), bevel=1.6, shadow=0.5)
    s.add(s.poly([(-3, -24), (-0.8, -26.8), (-0.2, -23.8)]), rgb("7ab84e"), bevel=0.6)
    return s.finish(rng, 0.3, rough=0.12)


def e_staff(rng):
    """Held at (6.2, -16.6). The game adds the glow."""
    s = elf()
    s.add(s.line(6.2, -5.0, 6.2, -26, 0.6), rgb("9a7040"), bevel=0.5)
    s.add(np.abs(s.circle(6.2, -27.6, 2.4)) - 0.45, rgb("9a7040"), bevel=0.4)
    s.add(s.circle(6.2, -27.6, 1.5), rgb("8cf08a"), bevel=1)
    return s.finish(rng, 0.3, rough=0.1)


def e_band(rng):
    """Blade dancer: red headband with flying ends."""
    s = elf()
    s.add(s.poly([(-2.6, -24.4), (-9.6, -26.4), (-8.6, -24.2), (-10.4, -22.6), (-2.6, -23)]) - 0.15, rgb("c8304a"), bevel=0.7)
    s.add(s.poly([(-2.9, -24.8), (3.2, -25.2), (3.3, -23.8), (-2.8, -23.2)]) - 0.1, rgb("e0405a"), bevel=0.7, shadow=0.3)
    return s.finish(rng, 0.3, rough=0.1)


def e_blade(rng):
    """Curved sword, held at (6.2, -16.6)."""
    s = elf()
    s.add(s.poly([(5.6, -17.4), (6.0, -23), (8.8, -28.4), (8.2, -22.8), (7.0, -17.4)]) - 0.15, STEEL * 1.15, bevel=0.8)
    s.add(s.box(4.6, -17.6, 3.6, 0.9, 0.3), GOLD, bevel=0.5)
    s.add(s.line(6.2, -16.6, 6.2, -14.4, 0.6), rgb("7a2a3a"), bevel=0.5)
    return s.finish(rng, 0.3, rough=0.08)


def e_visor(rng):
    """Ironclad: closed helmet with a crest."""
    s = elf()
    s.add(s.poly([(-1.6, -27), (-5.6, -28.6), (-6.2, -23), (-3.2, -24.4)]) - 0.2, rgb("5a4a9a"), bevel=0.9)
    s.add(s.poly([(-3.8, -18.4), (-3.8, -24.6), (-1.2, -28), (2.2, -28), (4.4, -24.8), (4.8, -20.6), (2.8, -18)]) - 0.3, STEEL * 0.95, bevel=2, shadow=0.6)
    s.add(s.line(1.2, -22.8, 4.6, -22.6, 0.5), rgb("1c1420"), bevel=0.2, amount=0)
    s.add(s.line(3.0, -21, 3.0, -18.8, 0.3), rgb("1c1420"), bevel=0.2, amount=0)
    return s.finish(rng, 0.3, rough=0.1)


def e_tower(rng):
    """Tower shield of the ironclads."""
    s = elf()
    pts = [(1.8, -20.6), (6.2, -21.8), (10.6, -20.6), (10.4, -5.4), (6.2, -3.8), (2.0, -5.4)]
    s.add(s.poly(pts) - 0.3, STEEL * 0.85, bevel=1.8, shadow=0.8)
    s.add(np.abs(s.poly(pts) + 0.6) - 0.4, GOLD, bevel=0.5)
    s.add(s.poly([(6.2, -17.4), (8.4, -12.8), (6.2, -8.2), (4.0, -12.8)]), rgb("6a58b8"), bevel=1)
    return s.finish(rng, 0.32, rough=0.1)


def b_arrow(rng):
    """Points to the right."""
    s = Sheet(14, 4, 7, 2, 16)
    s.add(s.line(-5.6, 0, 4.4, 0, 0.35), rgb("d8c08a"), bevel=0.3)
    s.add(s.poly([(3.8, -1.1), (6.6, 0), (3.8, 1.1)]), STEEL * 1.1, bevel=0.5)
    for k in (-1, 1):
        s.add(s.poly([(-6.4, 1.3 * k), (-4.6, 0.2 * k), (-2.8, 0.2 * k), (-4.4, 1.3 * k)]), rgb("f4ecd8"), bevel=0.3)
    return s.finish(rng, 0.35, rough=0.08)


# --- human of the keep: same canvas as the elf, facing right

def h_leg(rng):
    """Used for both legs, hip at (0, -8.5)."""
    s = elf()
    s.add(s.line(0, -8.5, 0, -2.4, 1.7, 1.4), rgb("6a5a4c"), bevel=1.2)
    s.add(s.poly([(-1.8, 0), (3.2, 0), (3.5, -1.3), (1.6, -4.4), (-1.8, -4.4)]) - 0.15, rgb("4a3226"), bevel=1.1)
    return s.finish(rng, 0.35, rough=0.1)


def h_body(rng):
    """Light grey, tinted by the game."""
    s = elf()
    s.add(s.poly([(-3.4, -18.2), (3.2, -18.2), (3.8, -13), (4.6, -6.0), (-4.4, -6.0), (-3.8, -13)]) - 0.4, rgb("dcd8d4"), bevel=2.6)
    s.add(s.box(-4.0, -11.4, 8.0, 1.6, 0.4), rgb("8a7a70"), bevel=0.8)
    s.add(s.circle(0.4, -10.6, 1.0), rgb("fff0c0"), bevel=0.6)
    return s.finish(rng, 0.38, rough=0.12)


def h_head(rng):
    """Round face, brown beard, iron hat with a brim."""
    s = elf()
    s.add(s.ellipse(-0.8, -21.4, 3.3, 3.5), rgb("6b4226"), bevel=1.8)
    s.add(s.ellipse(0.7, -21.4, 2.9, 3.2), SKIN, bevel=2.3)
    s.add(s.poly([(-1.8, -20.6), (0.6, -19.4), (3.6, -20.0), (3.0, -17.6), (1.0, -16.6), (-1.2, -17.8)]) - 0.2, rgb("7a4c2c"), bevel=1.2)
    s.add(s.ellipse(2.1, -21.8, 0.5, 0.65), rgb("2a2436"), bevel=0.2, amount=0)
    s.add(s.ellipse(3.6, -20.9, 0.8, 0.7), SKIN * 0.96, bevel=0.6)
    s.add(s.poly([(-3.2, -23.4), (-2.6, -25.8), (0.2, -27.2), (3.2, -25.8), (3.8, -23.4)]) - 0.3, STEEL, bevel=1.8, shadow=0.5)
    s.add(s.poly([(-5.4, -22.6), (-3.4, -24.0), (4.0, -24.0), (6.0, -22.6)]) - 0.15, STEEL * 0.85, bevel=0.8, shadow=0.5)
    return s.finish(rng, 0.3, rough=0.1)


def h_arm(rng):
    """Stretched to the right from the shoulder at (0, -16.4). Light grey, tinted."""
    s = elf()
    s.add(s.line(0, -16.4, 5.0, -16.4, 1.6, 1.25), rgb("dcd8d4"), bevel=1.2)
    s.add(s.circle(6.3, -16.4, 1.3), rgb("fff0dc"), bevel=1)
    return s.finish(rng, 0.3, rough=0.1)


def h_sword(rng):
    """Held at (6.3, -16.4), pointing up and forward."""
    s = elf()
    s.add(s.poly([(6.6, -18.6), (8.4, -18.0), (13.0, -28.6), (12.6, -30.4), (11.4, -29.2)]) - 0.1, STEEL * 1.15, bevel=0.8)
    s.add(s.line(5.0, -18.8, 9.4, -17.0, 0.6), GOLD, bevel=0.5)
    s.add(s.line(7.0, -17.8, 5.8, -14.8, 0.6), WOOD_D, bevel=0.4)
    return s.finish(rng, 0.3, rough=0.08)


def h_bow(rng):
    """Held at (6.3, -16.4), shoots to the right."""
    s = elf()
    pts = [(3.6, -25.4), (6.2, -22.4), (7.2, -18.4), (7.2, -14.4), (6.2, -10.4), (3.6, -7.4)]
    for a, b in zip(pts, pts[1:]):
        s.add(s.line(*a, *b, 0.65), WOOD, bevel=0.55)
    s.add(s.line(3.6, -25.4, 3.6, -7.4, 0.2), rgb("f0e4c8"), bevel=0.2)
    s.add(s.box(6.4, -17.8, 1.6, 2.8, 0.4), rgb("c43a30"), bevel=0.5)
    return s.finish(rng, 0.3, rough=0.08)


def b_crates(rng):
    """Drop-off point in the hall."""
    s = Sheet(30, 20, 15, 18, 12)
    for x, y, w in [(-13, 0, 9.5), (-3.2, 0, 8), (-10, -9.5, 7)]:
        s.add(s.box(x, y - w, w, w, 0.6), WOOD, bevel=1.1, shadow=1)
        s.add(s.box(x + 1.4, y - w + 1.4, w - 2.8, w - 2.8, 0.3), WOOD_D, bevel=0.7)
        s.add(s.line(x + 1.6, y - 1.6, x + w - 1.6, y - w + 1.6, 0.6), WOOD, bevel=0.5)
    s.add(s.ellipse(9, -4.6, 3.9, 4.8), WOOD_D * 1.3, bevel=3, shadow=1)
    for y in (-7.2, -2.4):
        s.add(s.box(5.3, y, 7.4, 1.0, 0.3), STEEL * 0.75, bevel=0.5)
    return s.finish(rng, 0.7, rough=0.2)


def footing_stone(s, rng, x, y, w, h):
    s.add(s.box(x + 0.15, y + 0.15, w - 0.3, h - 0.3, 0.7), rgb("d8d4d0") * rng.uniform(0.82, 1.04), bevel=1.2, shadow=0.7)


def b_footing(rng):
    """One cell of foundation, x -8..8, below the floor line y = 0. Light grey, tinted like the rock."""
    s = Sheet(20, 10, 10, 2, 16)
    for x, w, h in [(-8.4, 5.6, 3.6), (-2.6, 4.4, 4.4), (2.0, 6.4, 3.4)]:
        footing_stone(s, rng, x, 1.2, w, h)
    s.add(s.box(-8.6, -0.7, 17.2, 2.3, 0.4), rgb("e2ded8"), bevel=1.0, shadow=0.8)
    return s.finish(rng, 0.6, rough=0.22)


def b_footing_end(rng):
    """Pier under the right end of a building where the rock stops at x = 8. Mirrored for the left end."""
    s = Sheet(24, 20, 12, 2, 16)
    for y, h, parts in [(1.4, 4.2, [(-2.6, 5.0), (2.4, 6.4)]), (5.4, 4.0, [(0.0, 8.4)]), (9.2, 3.8, [(2.2, 5.8)])]:
        for x, w in parts:
            footing_stone(s, rng, x, y, w, h)
    s.add(s.poly([(4.2, 12.8), (7.6, 12.8), (6.8, 16.2), (5.4, 16.0)]) - 0.2, rgb("c8c2bc"), bevel=1.2)
    s.add(s.box(-6.0, -0.8, 15.4, 2.7, 0.5), rgb("e6e2dc"), bevel=1.1, shadow=0.9)
    return s.finish(rng, 0.6, rough=0.22)


def b_rubble(rng):
    s = Sheet(48, 8, 24, 7, 8)
    for _ in range(22):
        x, r = rng.uniform(-21, 21), rng.uniform(0.9, 2.4)
        m = 7
        s.add(s.poly([(x + np.cos(a * 2 * np.pi / m) * r * rng.uniform(0.8, 1.15), -r * 0.6 + np.sin(a * 2 * np.pi / m) * r * rng.uniform(0.6, 0.85)) for a in range(m)]), rgb("d0c8c0") * rng.uniform(0.75, 1), bevel=r * 0.7, shadow=0.5)
    return s.finish(rng, 0.6, rough=0.25)


def mushroom(rng, cap):
    s = Sheet(12, 12, 6, 11, 16)
    s.add(s.poly([(-1.1, 0), (1.3, 0), (0.9, -6), (-0.8, -6)]) - 0.3, rgb("f2e4c8"), bevel=1.4)
    pts = [(np.cos(np.pi + np.pi * k / 14) * 4.7, -5.2 + np.sin(np.pi + np.pi * k / 14) * 4.6) for k in range(15)]
    s.add(s.poly(pts + [(3, -4.3), (-3, -4.3)]), rgb(cap), bevel=3, shadow=1)
    for x, y, r in [(-2, -7.2, 0.75), (0.9, -8.2, 0.65), (2.6, -6.2, 0.6), (-3.3, -5.8, 0.45)]:
        s.add(s.circle(x, y, r), rgb("fff4d8"), bevel=0.5)
    return s.finish(rng, 0.45, rough=0.2)


def b_mushroom_red(rng):
    return mushroom(rng, "d8503c")


def b_mushroom_blue(rng):
    return mushroom(rng, "4aa0c8")


def b_flame(rng):
    """Four frames side by side, 12 x 16 units each."""
    out = []
    for k in range(4):
        s = Sheet(12, 16, 6, 15, 16)
        sway = [0.0, 1.0, 0.2, -1.0][k]
        tall = [11, 13, 12, 13.5][k]
        for scale, col in [(1.0, "e0481e"), (0.74, "ff8c28"), (0.48, "ffd050"), (0.24, "fff6c8")]:
            pts = []
            for i in range(24):
                t = i / 23 * 2 - 1
                yy = -(1 - abs(t)) * tall * scale
                wide = 4.2 * scale * np.sin(np.pi * min(1, (1 - abs(t)) ** 0.62 * 0.94 + 0.12))
                pts.append((np.sign(t) * wide + sway * (1 - abs(t)) ** 2 * 1.6, yy))
            s.add(s.poly(pts), rgb(col), bevel=1, amount=0.15)
        for x, y in [(-3.4 + k * 0.4, -8 - k), (3.2 - k * 0.5, -10 + k)]:
            s.add(s.circle(x, y, 0.45), rgb("ffb040"), bevel=0.4, amount=0)
        out.append(s.finish(rng, 0.5, rough=0.35, jitter=0.03))
    return np.concatenate(out, axis=1)


def b_smoke(rng):
    s = Sheet(12, 12, 6, 6, 16)
    for x, y, r in [(-1.4, 0.8, 3.2), (1.6, 0.2, 3.0), (0, -1.8, 2.8)]:
        s.add(s.circle(x, y, r), rgb("b8b0b8"), bevel=3)
    return s.finish(rng, 0.7, rough=0.8)


# --- keep and tunnel fittings

def keep(rng, level):
    """The keep and its three expansions, all on the same ground."""
    s = Sheet(108, 136, 54, 128, 8)

    def wall(x0, x1, top, slope, seed_col):
        body = s.poly([(x0 - slope, 0), (x1 + slope, 0), (x1, top), (x0, top)])
        s.add(body, seed_col, bevel=9, shadow=3)
        y, row = -1.0, 0
        while y > top + 1:
            h = rng.uniform(6.2, 7.6)
            x = x0 - slope - rng.uniform(0, 8)
            while x < x1 + slope:
                w = rng.uniform(8, 14)
                if rng.random() < 0.62:
                    s.add(s.box(x + 0.5, y - h + 0.5, w - 1, h - 1, 1.6), seed_col * rng.uniform(0.86, 1.12) * np.array([1 + rng.uniform(-0.04, 0.04), 1, 1 + rng.uniform(-0.06, 0.06)]), bevel=1.5, amount=0.75, clip=body + 0.4, alpha=0.8)
                x += w
            y -= h
            row += 1
        s.tone(-(s.x - mix(x0, x1, 0.62)) * 1.0, rgb("4a4070"), 0.42, (x1 - x0) * 0.42)

    def crown(x0, x1, top, n):
        s.add(s.box(x0 - 3, top - 4, x1 - x0 + 6, 5, 1), STONE, bevel=1.8, shadow=2.5)
        w = (x1 - x0 + 6) / (n * 2 - 1)
        for k in range(n):
            s.add(s.box(x0 - 3 + k * 2 * w, top - 11, w, 8, 0.9), STONE * (1.04 - 0.09 * k), bevel=1.9)

    tiles = rgb("b8452f") if level < 4 else rgb("e0a832")
    shingle = rgb("c4543a") if level < 4 else rgb("f4c04a")
    if level >= 2:  # second turret on the left
        wall(-49, -34, -44, 1.5, STONE * 0.96)
        s.add(s.box(-51, -47, 19, 4, 1), WOOD_D, bevel=1.5, shadow=2)
        cone = s.poly([(-53, -44), (-30, -44), (-36, -60), (-41.5, -74), (-47, -60)])
        s.add(cone, tiles, bevel=6, shadow=2)
        for r in range(4):
            for k in range(6):
                s.add(s.ellipse(-53 + k * 4.4 + (r % 2) * 2.2, -48 - r * 6, 2.5, 2.6), shingle * rng.uniform(0.82, 1.12), bevel=1.4, amount=0.7, clip=cone, alpha=0.7)
        s.add(s.circle(-41.5, -75, 1.7), GOLD, bevel=1.4)
    if level >= 3:  # golden roof on the main tower
        wall(-22, 14, -100, 1, STONE * 1.02)
        s.add(s.box(-25, -102, 42, 4, 1), WOOD_D, bevel=1.5, shadow=2)
        dome = s.poly([(-26, -100), (18, -100), (10, -110), (0, -119), (-4, -126), (-8, -119), (-18, -110)])
        s.add(dome, rgb("e0a832"), bevel=7, shadow=2)
        for x in (-17, -10.5, -4, 2.5, 9):
            s.add(s.line(x, -100, -4 + (x + 4) * 0.15, -122, 0.5), rgb("a8741e"), bevel=0.4, amount=0.4, clip=dome)
    # side turret with a pointed roof
    wall(22, 40, -58, 2.5, STONE * 0.94)
    s.add(s.box(19.5, -61, 23, 4, 1), WOOD_D, bevel=1.5, shadow=2)
    roof = s.poly([(17, -58), (45, -58), (37, -76), (31, -94), (25, -76)])
    s.add(roof, tiles, bevel=7, shadow=2)
    for r in range(5):
        y = -62 - r * 6
        for k in range(7):
            s.add(s.ellipse(17 + k * 4.4 + (r % 2) * 2.2, y, 2.5, 2.6), shingle * rng.uniform(0.82, 1.12), bevel=1.4, amount=0.7, clip=roof, alpha=0.7)
    s.add(s.circle(31, -95, 1.7), GOLD, bevel=1.4)
    # main tower
    wall(-33, 25, -88, 4, STONE)
    crown(-33, 25, -88, 5)
    # door
    s.add(s.arch(-4, 25, 33), STONE * 1.08, bevel=2.2, shadow=2)
    door = s.arch(-4, 18.5, 28.5)
    s.add(door, WOOD, bevel=2)
    for x in (-10, -6, -2, 2):
        s.add(s.box(x - 0.3, -29, 0.6, 29), WOOD_D * 0.7, bevel=0.4, amount=0.3, clip=door)
    for y in (-21, -8):
        s.add(s.box(-13, y, 14, 2, 0.8), STEEL * 0.7, bevel=0.9, shadow=0.6, clip=door)
    s.add(s.circle(2, -14, 1.4), GOLD, bevel=1.1, shadow=0.5)
    # windows
    for x, y in [(-20, -52), (12, -52), (-4, -72), (31, -42)] + [(-41.5, -28)] * (level >= 2):
        s.add(s.poly([(x - 4.6, y + 7), (x + 4.6, y + 7), (x + 4.6, y - 3), (x + 2.6, y - 6.8), (x, y - 8.2), (x - 2.6, y - 6.8), (x - 4.6, y - 3)]), STONE * 1.1, bevel=1.6, shadow=1.2)
        s.add(s.poly([(x - 2.7, y + 5.2), (x + 2.7, y + 5.2), (x + 2.7, y - 2.6), (x, y - 5.8), (x - 2.7, y - 2.6)]), GLOW, bevel=1, amount=0.2)
        s.tone(s.circle(x, y + 1, 1), rgb("fff4c0"), 0.8, 3)
        s.add(s.box(x - 0.4, y - 6, 0.8, 11), WOOD_D, bevel=0.4)
        s.add(s.box(x - 2.8, y - 0.6, 5.6, 0.8), WOOD_D, bevel=0.4)
    if level >= 2:  # banners
        for x in (-28, 19):
            cloth = s.poly([(x - 3.6, -44), (x + 3.6, -44), (x + 3.6, -22), (x, -17), (x - 3.6, -22)])
            s.add(cloth, rgb("c43a30"), bevel=1.2, shadow=1.2)
            s.add(np.abs(cloth + 1.0) - 0.35, GOLD, bevel=0.5)
            s.add(s.circle(x, -33, 1.7), GOLD, bevel=1.2)
            s.add(s.box(x - 4.6, -45.4, 9.2, 1.6, 0.6), WOOD_D, bevel=0.7)
    if level >= 3:  # gilded battlements
        s.add(s.box(-37, -86.4, 66, 1.9, 0.7), GOLD, bevel=0.9, shadow=0.8)
        s.add(np.abs(s.arch(-4, 25, 33)) - 0.7, GOLD, bevel=0.8, clip=s.y + 1)
    if level >= 4:  # crystals on the plinth
        for x, h in [(-40, 19), (-35, 13), (37, 15), (43, 22)]:
            s.add(s.poly([(x - 2.6, 0), (x + 2.6, 0), (x + 3, -h * 0.7), (x + 0.4, -h), (x - 2.8, -h * 0.72)]), rgb("5fd0e4"), bevel=2.2, shadow=1.5)
        s.add(s.poly([(-4, -46), (-9, -40), (-4, -34), (1, -40)]) - 0.8, GOLD, bevel=1.2, shadow=1)
        s.add(s.poly([(-4, -45), (-8, -40), (-4, -35), (0, -40)]), rgb("5fd0e4"), bevel=2)
    # plinth
    s.add(s.poly([(-46, 6), (50, 6), (46, -7), (-42, -7)]), STONE_D, bevel=3, shadow=2.5)
    for k in range(8):
        s.add(s.box(-43 + k * 11.4, -6, 10.6, 9, 1.4), STONE_D * rng.uniform(0.95, 1.2), bevel=2)
    # ivy
    for x0, top in [(-34, -44), (43, -24)]:
        for _ in range(60):
            u = rng.random()
            x, y = x0 + rng.normal(0, 3.2) * (1.2 - u * 0.7), -4 + (top + 4) * u
            s.add(s.ellipse(x, y, rng.uniform(1.3, 2.3), rng.uniform(1.0, 1.7)), rgb("5f8a3c") * rng.uniform(0.7, 1.25), bevel=1.2)
    s.tone(s.ellipse(-26, -70, 6, 26), rgb("ffe6a8"), 0.22, 12)
    return s.finish(rng, 1.15, rough=0.3, keep=0.25)


def k_keep(rng):
    return keep(rng, 1)


def k_keep_2(rng):
    return keep(rng, 2)


def k_keep_3(rng):
    return keep(rng, 3)


def k_keep_4(rng):
    return keep(rng, 4)


def k_flag(rng):
    s = Sheet(40, 24, 1, 12, 16)
    cloth = s.poly([(0, -10), (36, -9), (30, 0), (36, 9), (0, 10)])
    s.add(cloth, rgb("c43a30"), bevel=2.5)
    s.add(np.abs(cloth + 1.8) - 0.5, GOLD, bevel=0.6)
    s.add(s.box(12.4, -5, 2.4, 11, 0.6), GOLD, bevel=1, shadow=0.7)
    s.add(s.box(8, -7, 11.2, 5, 1), GOLD, bevel=1.6, shadow=0.7)
    return s.finish(rng, 0.8, rough=0.25)


def f_ladder(rng):
    """One cell, continues seamlessly above and below."""
    s = Sheet(16, 16, 0, 0, 16)
    for k in range(3):
        y = (k + 0.5) * 16 / 3
        s.add(s.line(3, y, 13, y, 0.95), WOOD, bevel=0.9)
    for x in (3.4, 12.6):
        s.add(s.box(x - 1.15, -4, 2.3, 24, 0.4), WOOD_D * 1.15, bevel=1, shadow=0.5)
    for k in range(3):
        for x in (3.4, 12.6):
            s.add(s.line(x - 1.1, (k + 0.5) * 16 / 3 - 0.7, x + 1.1, (k + 0.5) * 16 / 3 + 0.7, 0.4), rgb("d8b87a"), bevel=0.3)
    return s.finish(rng, 0.5, rough=0.15)


def f_plank(rng):
    s = Sheet(22, 6, 3, 2, 16)
    s.add(s.box(-2, 0, 20, 2.6, 0.6), WOOD, bevel=1.1)
    for x in (1.5, 14.5):
        s.add(s.circle(x, 1.2, 0.5), STEEL, bevel=0.4)
    return s.finish(rng, 0.5, rough=0.2)


def f_beam(rng):
    """Wooden floor, one cell, continues seamlessly to both sides. Dwarves walk on the upper edge."""
    s = Sheet(16, 8, 0, 1, 16)
    s.add(s.box(-6, 2.0, 28, 2.6, 0.2), WOOD_D, bevel=1.0)
    for x in (2.6, 10.6):
        s.add(s.box(x, 1.8, 2.8, 4.4, 0.5), WOOD_D * 1.15, bevel=0.9, shadow=0.5)
    for k in range(-1, 5):
        s.add(s.box(k * 4 + 0.15, -0.6, 3.7, 2.9, 0.5), WOOD * [1.0, 1.1, 0.92, 1.04][k % 4], bevel=0.8)
        s.add(s.circle(k * 4 + 2, 0.8, 0.32), STEEL * 0.8, bevel=0.3)
    return s.finish(rng, 0.5, rough=0.12)


def f_brace(rng):
    """Slanted support under the end of a floor; the rock is on the left."""
    s = Sheet(14, 14, 1, 1, 16)
    s.add(s.line(0.6, 11, 9.6, 2.4, 1.15), WOOD_D * 1.15, bevel=1, shadow=0.5)
    s.add(s.circle(1.4, 10.4, 0.5), STEEL, bevel=0.4)
    return s.finish(rng, 0.5, rough=0.15)


def f_lamp(rng):
    s = Sheet(10, 14, 5, 6, 16)
    s.add(s.line(0, -5.5, 0, -3.4, 0.45), rgb("4a4048"), bevel=0.4)
    s.add(np.abs(s.circle(0, -3.6, 1.1)) - 0.28, rgb("6a5c58"), bevel=0.3)
    s.add(s.poly([(-2.9, -1.8), (2.9, -1.8), (1.5, -3.4), (-1.5, -3.4)]), rgb("7a5a3a"), bevel=0.8)
    s.add(s.box(-2.4, -1.8, 4.8, 5.4, 0.8), GLOW, bevel=1.4, amount=0.4)
    s.tone(s.ellipse(0, 1.2, 0.7, 1.4), rgb("fffbe0"), 0.95, 1.4)
    for x in (-2.3, 2.3):
        s.add(s.box(x - 0.35, -1.8, 0.7, 5.4), rgb("6a4c30"), bevel=0.4)
    s.add(s.box(-2.9, 3.4, 5.8, 1.3, 0.4), rgb("7a5a3a"), bevel=0.6)
    return s.finish(rng, 0.4, rough=0.15, relief=0.3)


def f_vacancy(rng):
    s = Sheet(18, 22, 9, 9, 16)
    s.add(s.poly([(-3, 5), (3, 5), (0, 11)]), rgb("f4e4bc"), bevel=1)
    s.add(s.circle(0, 0, 7.2), rgb("f4e4bc"), bevel=2.5)
    s.add(s.poly([(-1.4, -4.6), (1.4, -4.6), (0.8, 1.2), (-0.8, 1.2)]) - 0.2, rgb("c43a30"), bevel=0.8)
    s.add(s.circle(0, 3.6, 1.35), rgb("c43a30"), bevel=0.9)
    return s.finish(rng, 0.5, rough=0.15)


# --- dwarf: all parts share one canvas, feet at the origin, facing right. 16 px per unit

def dwarf():
    return Sheet(28, 28, 14, 24, 16)


def leg(rng, x, dim):
    s = dwarf()
    s.add(s.line(x, -4.2, x, -1.4, 1.5), rgb("5a4a5c") * dim, bevel=1.3)
    s.add(s.poly([(x - 1.7, 0), (x + 2.7, 0), (x + 2.5, -1.5), (x + 1.1, -2.5), (x - 1.6, -2.5)]) - 0.15, rgb("6b4226") * dim, bevel=1.2)
    return s.finish(rng, 0.35, rough=0.12)


def d_leg_back(rng):
    return leg(rng, -1.9, 0.75)


def d_leg_front(rng):
    return leg(rng, 1.7, 1.0)


def d_tunic(rng):
    """Light grey, tinted per dwarf."""
    s = dwarf()
    s.add(s.poly([(-4.7, -3.2), (4.9, -3.2), (4.5, -6.5), (3.2, -9.8), (-3.2, -9.8), (-4.6, -6.5)]) - 0.4, rgb("d4d0cc"), bevel=3)
    return s.finish(rng, 0.4, rough=0.12)


def d_belt(rng):
    s = dwarf()
    s.add(s.poly([(-5.0, -4.3), (5.2, -4.3), (5.1, -6.0), (-4.9, -6.0)]), rgb("6b4226"), bevel=0.9)
    s.add(s.box(0.6, -6.3, 2.5, 2.3, 0.4), GOLD, bevel=0.8, shadow=0.3)
    s.add(s.box(1.3, -5.6, 1.1, 0.9, 0.2), rgb("6b4226"), bevel=0.3)
    return s.finish(rng, 0.35, rough=0.1)


def d_head(rng):
    """Bare head, the hats come on top."""
    s = dwarf()
    s.add(s.ellipse(-0.6, -12.6, 3.5, 3.0), rgb("8a5a38"), bevel=2)
    s.add(s.ellipse(0.7, -11.3, 3.6, 3.2), SKIN, bevel=2.8)
    s.add(s.circle(-1.9, -11, 0.95), SKIN * 0.92, bevel=0.8)
    s.add(s.ellipse(2.35, -11.7, 0.62, 0.8), rgb("fff8ec"), bevel=0.4, amount=0.3)
    s.add(s.circle(2.6, -11.6, 0.36), rgb("2a1d2a"), bevel=0.2, amount=0)
    s.add(s.ellipse(4.2, -10.6, 1.35, 1.1), rgb("e08a70"), bevel=1)
    s.add(s.line(1.5, -12.9, 3.3, -12.7, 0.38), rgb("5a3a28"), bevel=0.3)
    return s.finish(rng, 0.3, rough=0.1)


def dome(s, col, h=3.7, w=4.2, y=-12.9):
    s.add(s.poly([(0.4 + np.cos(np.pi + np.pi * k / 14) * w, y + np.sin(np.pi + np.pi * k / 14) * h) for k in range(15)]), col, bevel=2.6, shadow=0.6)


def d_hat_digger(rng):
    """Helmet with lamp, tinted by the quality of the pick."""
    s = dwarf()
    pts = [(0.4 + np.cos(np.pi + np.pi * k / 14) * 4.2, -12.9 + np.sin(np.pi + np.pi * k / 14) * 3.7) for k in range(15)]
    s.add(s.poly(pts), STEEL, bevel=2.8, shadow=0.6)
    s.add(s.box(-4.5, -13.5, 9.8, 1.2, 0.5), STEEL * 0.8, bevel=0.6)
    s.add(s.box(-0.2, -16.7, 1.2, 3.4, 0.4), GOLD, bevel=0.6)
    s.add(s.circle(3.4, -14.6, 1.25), rgb("7a5a3a"), bevel=0.8)
    s.add(s.circle(3.7, -14.6, 0.85), rgb("fff0a0"), bevel=0.5, amount=0.2)
    return s.finish(rng, 0.3, rough=0.1)


def d_hat_mine(rng):
    """Yellow helmet with a wide rim and a candle."""
    s = dwarf()
    dome(s, rgb("e8a830"), 4.0)
    s.add(s.box(-5.6, -13.6, 12.0, 1.3, 0.6), rgb("c88420"), bevel=0.6)
    s.add(s.box(2.4, -17.4, 1.5, 3.4, 0.4), rgb("fff0d0"), bevel=0.6, shadow=0.3)
    s.add(s.ellipse(3.15, -18.6, 0.8, 1.3), rgb("ffb030"), bevel=0.5, amount=0.1)
    return s.finish(rng, 0.3, rough=0.1)


def d_hat_quarry(rng):
    """Dusty kerchief knotted at the back."""
    s = dwarf()
    s.add(s.poly([(-3.4, -13.6), (-7.6, -12.6), (-6.4, -10.6), (-3.2, -12.0)]) - 0.2, rgb("a8a098"), bevel=0.8)
    dome(s, rgb("c4bcb0"), 3.5)
    s.add(s.box(-4.0, -13.7, 8.8, 1.2, 0.5), rgb("8c847c"), bevel=0.5)
    return s.finish(rng, 0.3, rough=0.15)


def d_hat_farm(rng):
    """Straw hat."""
    s = dwarf()
    dome(s, rgb("e8c868"), 3.9, 3.6)
    s.add(s.ellipse(0.5, -13.2, 7.0, 1.4), rgb("f0d47c"), bevel=0.9, shadow=0.6)
    s.add(s.box(-3.2, -14.9, 7.2, 1.1, 0.3), rgb("c44a34"), bevel=0.5)
    return s.finish(rng, 0.35, rough=0.2)


def d_hat_grove(rng):
    """Green pointed cap with a feather."""
    s = dwarf()
    s.add(s.poly([(-4.4, -12.6), (5.2, -12.6), (3.4, -16.0), (-2.6, -18.6), (-6.6, -16.8), (-3.8, -15.8)]) - 0.3, rgb("4f8a3c"), bevel=2)
    s.add(s.box(-4.6, -13.8, 10.0, 1.4, 0.6), rgb("3a6a30"), bevel=0.6)
    s.add(s.poly([(1.6, -13.8), (0.6, -18.6), (3.0, -20.6), (3.4, -16.6)]) - 0.2, rgb("e0503c"), bevel=0.6, shadow=0.4)
    return s.finish(rng, 0.3, rough=0.1)


def d_hat_sawmill(rng):
    """Flat cap with a pencil behind the ear."""
    s = dwarf()
    s.add(s.poly([(-4.4, -12.8), (3.6, -12.8), (6.8, -12.6), (6.4, -14.0), (3.4, -16.4), (-2.6, -16.8), (-5.0, -15.0)]) - 0.3, rgb("9a5a30"), bevel=1.8, shadow=0.5)
    s.add(s.line(-3.4, -11.4, 1.0, -13.0, 0.45), rgb("f0c040"), bevel=0.4)
    return s.finish(rng, 0.3, rough=0.12)


def d_hat_stonecutter(rng):
    """Square paper cap."""
    s = dwarf()
    s.add(s.poly([(-4.0, -12.6), (4.8, -12.6), (4.2, -17.6), (-3.4, -17.6)]) - 0.2, rgb("ece8e0"), bevel=1.2, shadow=0.5)
    s.add(s.box(-4.3, -14.0, 9.4, 1.6, 0.4), rgb("c8d4e0"), bevel=0.5)
    return s.finish(rng, 0.3, rough=0.1)


def d_hat_copper_smelter(rng):
    """Green hood with copper goggles."""
    s = dwarf()
    s.add(s.poly([(-4.6, -8.4), (-4.8, -13.2), (-1.0, -11.8), (-1.4, -8.6)]) - 0.2, rgb("276b56"), bevel=1.2)
    dome(s, rgb("33856a"), 3.6)
    s.add(s.box(-4.2, -14.4, 9.0, 1.0, 0.3), rgb("3a2a2a"), bevel=0.4)
    for x in (1.0, 4.0):
        s.add(s.circle(x, -14.0, 1.5), rgb("e08a4a"), bevel=0.7, shadow=0.3)
        s.add(s.circle(x, -14.0, 0.95), rgb("bfe8d8"), bevel=0.6)
    return s.finish(rng, 0.3, rough=0.1)


def d_hat_smelter(rng):
    """Leather hood with goggles."""
    s = dwarf()
    s.add(s.poly([(-4.6, -8.4), (-4.8, -13.2), (-1.0, -11.8), (-1.4, -8.6)]) - 0.2, rgb("6b4a34"), bevel=1.2)
    dome(s, rgb("7a5238"), 3.6)
    s.add(s.box(-4.2, -14.4, 9.0, 1.0, 0.3), rgb("3a2a2a"), bevel=0.4)
    for x in (1.0, 4.0):
        s.add(s.circle(x, -14.0, 1.5), GOLD, bevel=0.7, shadow=0.3)
        s.add(s.circle(x, -14.0, 0.95), rgb("e8602c"), bevel=0.6)
    return s.finish(rng, 0.3, rough=0.1)


def d_hat_steelworks(rng):
    """Iron face shield, folded up, over a dark hood."""
    s = dwarf()
    s.add(s.poly([(-4.8, -8.0), (-5.0, -13.2), (-1.0, -11.8), (-1.4, -8.2)]) - 0.2, rgb("2f3448"), bevel=1.2)
    dome(s, rgb("3a4058"), 3.7)
    s.add(s.poly([(-0.6, -14.6), (6.6, -13.8), (8.0, -18.0), (5.0, -20.4), (0.4, -18.8)]) - 0.3, rgb("6f9be0"), bevel=1.4, shadow=0.5)
    s.add(s.box(2.2, -18.2, 3.8, 1.5, 0.4), rgb("ffb04a"), bevel=0.5)
    s.add(s.circle(0, -14.2, 1.0), GOLD, bevel=0.6)
    return s.finish(rng, 0.3, rough=0.1)


def d_hat_coppersmith(rng):
    """Beaten copper cap with a green feather."""
    s = dwarf()
    dome(s, rgb("d8803f"), 3.8)
    s.add(s.ellipse(0.5, -13.0, 5.8, 1.0), rgb("b0602c"), bevel=0.7)
    s.add(s.poly([(-2.6, -14.2), (-3.8, -20.6), (-6.4, -21.4), (-6.0, -17.4)]) - 0.2, rgb("2fa07c"), bevel=0.7)
    for x, y in [(-0.8, -15.6), (1.6, -16.0), (0.4, -14.6)]:
        s.add(s.circle(x, y, 0.5), rgb("f6b070"), bevel=0.3)
    return s.finish(rng, 0.3, rough=0.1)


def d_hat_forge(rng):
    """Red headband, hair tied up."""
    s = dwarf()
    s.add(s.ellipse(-0.4, -14.0, 3.7, 2.4), rgb("5a3424"), bevel=1.6)
    s.add(s.circle(-2.6, -17.0, 1.7), rgb("5a3424"), bevel=1.2)
    s.add(s.box(-4.0, -14.0, 8.8, 1.5, 0.5), rgb("d03c2c"), bevel=0.7, shadow=0.4)
    s.add(s.poly([(-3.8, -13.6), (-7.0, -12.0), (-6.0, -10.6), (-3.6, -12.4)]) - 0.1, rgb("d03c2c"), bevel=0.6)
    return s.finish(rng, 0.3, rough=0.1)


def d_hat_workshop(rng):
    """Blue cap with a brass gear."""
    s = dwarf()
    dome(s, rgb("3f68a8"), 3.9)
    s.add(s.poly([(1.6, -13.6), (7.0, -12.9), (6.6, -12.0), (1.6, -12.6)]) - 0.2, rgb("2c4a7c"), bevel=0.6)
    gear(s, 0.8, -15.0, 1.7, GOLD, 7)
    return s.finish(rng, 0.3, rough=0.1)


def d_hat_thrower(rng):
    """War helmet with a red crest."""
    s = dwarf()
    s.add(s.poly([(-4.6, -15.4), (-3.6, -19.0), (0.6, -20.4), (4.2, -18.4), (3.6, -16.0), (0, -17.4)]) - 0.2, rgb("d03c2c"), bevel=1.0)
    dome(s, STEEL * 1.05, 4.2)
    s.add(s.box(-4.7, -13.6, 10.2, 1.3, 0.4), GOLD, bevel=0.6)
    s.add(s.box(3.4, -13.0, 1.2, 3.0, 0.4), STEEL * 0.9, bevel=0.5)
    return s.finish(rng, 0.3, rough=0.1)


def d_hat_pitch(rng):
    """Dark hood against the splashes."""
    s = dwarf()
    s.add(s.poly([(-5.2, -7.6), (-5.4, -13.0), (-2.6, -17.6), (2.4, -17.8), (5.4, -14.0), (4.6, -12.8), (0.6, -14.0), (-1.4, -11.6), (-1.4, -7.8)]) - 0.3, rgb("3c3440"), bevel=1.8, shadow=0.5)
    s.add(s.line(-1.2, -8.2, -1.2, -11.6, 0.35), rgb("c87838"), bevel=0.3)
    return s.finish(rng, 0.3, rough=0.12)


def d_hat_powder(rng):
    """Tall purple hat, a bit singed."""
    s = dwarf()
    s.add(s.poly([(-3.4, -13), (4.2, -13), (3.6, -20.6), (1.4, -19.6), (-0.4, -21.2), (-3.0, -20.0)]) - 0.2, rgb("7a4a94"), bevel=1.6, shadow=0.4)
    s.add(s.poly([(3.7, -20.6), (1.4, -19.6), (-0.4, -21.2), (-3.0, -20.0), (-2.9, -19.0), (3.6, -19.2)]), rgb("2c2430"), bevel=0.5)
    s.add(s.ellipse(0.5, -13.1, 5.6, 1.1), rgb("63397c"), bevel=0.7)
    s.add(s.box(-3.4, -15.2, 7.6, 1.2, 0.3), rgb("f0d040"), bevel=0.5)
    return s.finish(rng, 0.3, rough=0.1)


def d_hat_kitchen(rng):
    """Tall white cook's hat."""
    s = dwarf()
    for x, y, r in [(-2.4, -17.4, 2.5), (3.2, -17.4, 2.5), (0.4, -18.8, 2.9)]:
        s.add(s.circle(x, y, r), rgb("fbf6ec"), bevel=1.5, shadow=0.3)
    s.add(s.box(-3.8, -16.4, 8.4, 3.6, 0.5), rgb("f4ecdc"), bevel=1.0, shadow=0.3)
    return s.finish(rng, 0.3, rough=0.08)


def d_hat_brewery(rng):
    """Green cap with a golden ear of grain."""
    s = dwarf()
    dome(s, rgb("3f7a4a"))
    s.add(s.ellipse(0.6, -13.0, 5.6, 1.0), rgb("2f5e3a"), bevel=0.7)
    s.add(s.line(-2.4, -13.6, -3.6, -19, 0.3), GOLD * 0.8, bevel=0.3)
    for k in range(3):
        s.add(s.ellipse(-3.0 - k * 0.3, -15.8 - k * 1.5, 1.1, 0.8), GOLD, bevel=0.6)
    return s.finish(rng, 0.3, rough=0.1)


def d_apron(rng):
    """Light grey, tinted by the profession."""
    s = dwarf()
    s.add(s.poly([(-1.4, -9.4), (3.6, -9.4), (4.4, -6.2), (4.7, -2.4), (-1.8, -2.4), (-1.8, -6.2)]) - 0.2, rgb("d8d4d0"), bevel=1.2, shadow=0.5)
    s.add(s.box(0.4, -5.2, 2.8, 1.7, 0.3), rgb("b8b4b0"), bevel=0.5)
    return s.finish(rng, 0.35, rough=0.12)


def d_beard(rng):
    """Light grey, tinted per dwarf."""
    s = dwarf()
    s.add(s.poly([(-2.0, -10.6), (4.6, -10.0), (4.9, -7.6), (3.4, -5.0), (1.8, -3.9), (0.1, -5.2), (-1.4, -7.6)]) - 0.3, rgb("d8d4ce"), bevel=2, shadow=0.5)
    for x in (0.1, 1.7, 3.2):
        s.add(s.line(x - 0.6, -9, 1.7 + (x - 1.7) * 0.4, -5, 0.22), rgb("948e90"), bevel=0.2, amount=0)
    s.add(s.ellipse(3.0, -9.9, 2.0, 0.85), rgb("eae6e0"), bevel=0.8)
    return s.finish(rng, 0.3, rough=0.12)


def d_sleeve(rng):
    """Arm stretched to the right from the shoulder at (0, -8.6). Light grey, tinted."""
    s = dwarf()
    s.add(s.line(0, -8.6, 3.7, -8.6, 1.6, 1.3), rgb("d4d0cc"), bevel=1.3)
    return s.finish(rng, 0.3, rough=0.1)


def d_hand(rng):
    s = dwarf()
    s.add(s.box(3.7, -9.8, 1.0, 2.5, 0.3), rgb("6b4226"), bevel=0.5)
    s.add(s.circle(5.3, -8.6, 1.35), SKIN, bevel=1.1)
    return s.finish(rng, 0.3, rough=0.1)


def tool(rng, head):
    """Handle held at (5.3, -8.6), pointing straight up."""
    s = dwarf()
    s.add(s.line(5.3, -6.2, 5.3, -16.4, 0.62), WOOD, bevel=0.6)
    head(s)
    return s.finish(rng, 0.3, rough=0.1)


def pick_head(s, col, band):
    s.add(s.poly([(0.3, -14.4), (2.6, -16.5), (5.3, -17.4), (8.0, -16.5), (10.3, -14.4), (7.7, -15.2), (5.3, -15.6), (2.9, -15.2)]) - 0.35, col, bevel=0.8)
    s.add(s.box(4.1, -17.8, 2.4, 2.8, 0.3), band, bevel=0.6)


def d_pickaxe_0(rng):
    """Stone head, tied with cord."""
    def head(s):
        s.add(s.poly([(1.2, -14.6), (2.6, -17.0), (5.3, -17.8), (8.4, -17.0), (9.4, -14.8), (7.4, -14.6), (5.3, -15.2), (3.0, -14.6)]) - 0.2, STONE, bevel=1.2)
        for y in (-17.4, -16.4, -15.4):
            s.add(s.line(4.4, y, 6.4, y + 0.7, 0.3), rgb("e0c890"), bevel=0.3)
    return tool(rng, head)


def d_pickaxe_2(rng):
    """Steel, blue and bright with a gold band."""
    return tool(rng, lambda s: pick_head(s, rgb("5f8fd8"), GOLD))


def d_pickaxe_3(rng):
    """Crystal points on a gold socket."""
    def head(s):
        s.add(s.poly([(-0.6, -13.4), (2.4, -17.2), (5.3, -18.2), (8.2, -17.2), (11.2, -13.4), (7.7, -14.8), (5.3, -15.2), (2.9, -14.8)]) - 0.3, rgb("4fe0f0"), bevel=1.1)
        s.add(s.box(3.7, -18.4, 3.2, 3.6, 0.4), GOLD, bevel=0.8)
    return tool(rng, head)


def d_axe(rng):
    def head(s):
        s.add(s.poly([(5.0, -17.0), (8.6, -18.8), (10.2, -15.8), (8.8, -12.6), (5.0, -14.0)]) - 0.2, STEEL, bevel=1.0)
    return tool(rng, head)


def d_hoe(rng):
    def head(s):
        s.add(s.poly([(5.0, -17.2), (9.4, -16.4), (9.8, -13.2), (8.4, -13.2), (7.8, -15.2), (5.0, -15.8)]) - 0.15, STEEL * 0.9, bevel=0.7)
    return tool(rng, head)


def d_saw(rng):
    """Blade forward, grip in the hand at (5.3, -8.6)."""
    s = dwarf()
    s.add(s.poly([(5.6, -10.4), (13.4, -9.6), (13.4, -8.2), (5.6, -7.0)]) - 0.1, STEEL * 1.05, bevel=0.6)
    for k in range(7):
        s.add(s.poly([(6 + k * 1.05, -7.5), (6.5 + k * 1.05, -6.6 + k * 0.1), (7 + k * 1.05, -7.5)]), STEEL * 0.8, bevel=0.2)
    s.add(np.abs(s.ellipse(4.8, -8.6, 1.5, 1.9)) - 0.5, WOOD, bevel=0.5)
    return s.finish(rng, 0.3, rough=0.1)


def d_tongs(rng):
    """Glowing ingot in long tongs."""
    s = dwarf()
    for d in (-0.5, 0.5):
        s.add(s.line(5.3, -8.6 + d, 10.6, -9.6 + d * 2.2, 0.4), STEEL * 0.6, bevel=0.35)
    s.add(s.box(9.8, -11.0, 3.4, 2.6, 0.4), rgb("ff8a2c"), bevel=0.8, amount=0.4)
    return s.finish(rng, 0.3, rough=0.1)


def d_wrench(rng):
    def head(s):
        s.add(np.abs(s.circle(5.3, -17.2, 1.9)) - 0.75, STEEL, bevel=0.6)
        s.add(s.box(4.5, -20, 1.6, 2.0, 0.1), rgb("5a4a5c"), bevel=0.2, alpha=0.0)
    return tool(rng, head)


def d_ladle(rng):
    def head(s):
        s.add(s.ellipse(6.4, -16.8, 2.7, 1.9), STEEL * 0.6, bevel=1.2)
        s.add(s.ellipse(6.4, -17.4, 2.0, 0.9), rgb("2a2028"), bevel=0.4)
    return tool(rng, head)


def d_mug(rng):
    """Beer for the evening, held at (5.3, -8.6)."""
    s = dwarf()
    s.add(np.abs(s.ellipse(4.6, -9.4, 1.3, 1.5)) - 0.35, WOOD_D, bevel=0.4)
    s.add(s.box(5.0, -11.4, 3.6, 4.0, 0.5), WOOD, bevel=1.0)
    s.add(s.box(4.9, -8.6, 3.8, 0.6, 0.2), STEEL * 0.8, bevel=0.3)
    for x, r in [(5.6, 1.0), (6.9, 1.2), (8.1, 0.9)]:
        s.add(s.circle(x, -11.8, r), rgb("fff6e0"), bevel=0.7)
    return s.finish(rng, 0.3, rough=0.1)


def d_pickaxe(rng):
    """Iron pick."""
    def head(s):
        s.add(s.poly([(0.3, -14.4), (2.6, -16.5), (5.3, -17.4), (8.0, -16.5), (10.3, -14.4), (7.7, -15.2), (5.3, -15.6), (2.9, -15.2)]) - 0.15, STEEL, bevel=0.8)
        s.add(s.box(4.2, -17.6, 2.2, 2.4, 0.3), STEEL * 0.7, bevel=0.6)
    return tool(rng, head)


def d_hammer(rng):
    def head(s):
        s.add(s.box(2.0, -18.0, 6.6, 3.6, 0.6), STEEL, bevel=1.2)
        s.add(s.box(4.2, -18.2, 2.2, 4.0, 0.3), STEEL * 0.7, bevel=0.6)
    return tool(rng, head)


def d_basket(rng):
    """Carried on the back."""
    s = dwarf()
    s.add(s.poly([(-9.6, -10.2), (-3.9, -10.2), (-4.4, -3.6), (-8.6, -3.6)]) - 0.3, WOOD, bevel=1.6)
    for y in (-8.2, -6.4, -4.8):
        s.add(s.box(-9.5, y, 5.4, 0.45), WOOD_D, bevel=0.3, amount=0.4)
    s.add(s.box(-10, -10.9, 6.6, 1.2, 0.5), rgb("d8b87a"), bevel=0.6)
    return s.finish(rng, 0.32, rough=0.12)


def d_load(rng):
    """What lies in the basket. Light grey, tinted by the goods."""
    s = dwarf()
    for x, y, r in [(-8.4, -11.4, 1.4), (-5.0, -11.5, 1.3), (-6.7, -12.5, 1.6)]:
        s.add(s.poly([(x + np.cos(k * 1.05) * r * rng.uniform(0.85, 1.15), y + np.sin(k * 1.05) * r * rng.uniform(0.85, 1.1)) for k in range(6)]), rgb("e0dcd8"), bevel=1.0)
    return s.finish(rng, 0.3, rough=0.1)


# --- user interface: panels are stretched between their corners, icons are square

def slab(rng, w, h, face, edge, rim, relief=0.18):
    """Board with a frame, 4 px per unit."""
    s = Sheet(w, h, 0, 0, 4)
    s.add(s.box(0.5, 0.5, w - 1, h - 1, 2.4), edge, bevel=1.6)
    s.add(s.box(rim, rim, w - 2 * rim, h - 2 * rim, 1.4), face, bevel=0.8, amount=0.5)
    return s.finish(rng, 0.9, rough=0.12, relief=relief, jitter=0.025, keep=0.4)


def u_panel(rng):
    return slab(rng, 96, 40, rgb("ecdcb4"), WOOD_D, 2.2, 0.12)


def u_button(rng):
    return slab(rng, 48, 20, rgb("d8b47c"), rgb("7a5030"), 1.5)


def u_button_hover(rng):
    return slab(rng, 48, 20, rgb("eccb92"), rgb("8a5c36"), 1.5)


def u_button_on(rng):
    return slab(rng, 48, 20, rgb("d88a3c"), rgb("5c3820"), 1.9)


def icon():
    return Sheet(16, 16, 8, 8, 8)


def lumps(rng, col, sides=7):
    s = icon()
    for x, y, r in [(-3.0, 2.6, 3.3), (3.3, 2.9, 3.0), (0.4, -2.4, 3.6)]:
        turn = rng.uniform(0, 1)
        s.add(s.poly([(x + np.cos(turn + k * 2 * np.pi / sides) * r * rng.uniform(0.88, 1.12), y + np.sin(turn + k * 2 * np.pi / sides) * r * rng.uniform(0.85, 1.05)) for k in range(sides)]), rgb(col), bevel=1.8, shadow=0.8)
    return s.finish(rng, 0.6, rough=0.15)


def u_stone(rng):
    return lumps(rng, "b0a49a")


def u_coal(rng):
    return lumps(rng, "3a343e", 6)


def u_iron_ore(rng):
    return lumps(rng, "c0673a")


def u_copper_ore(rng):
    return lumps(rng, "2f9c78", 8)


def u_wolfram(rng):
    return lumps(rng, "8a78b4", 5)


def bars(rng, col):
    s = icon()
    for x, y in [(-6.6, 1.0), (0.2, 1.0), (-3.2, -4.4)]:
        s.add(s.poly([(x, y + 4.6), (x + 6.8, y + 4.6), (x + 5.6, y), (x + 1.2, y)]), col, bevel=1.4, shadow=0.7)
    return s.finish(rng, 0.6, rough=0.15)


def u_copper(rng):
    return bars(rng, rgb("e08244"))


def u_steel(rng):
    return bars(rng, rgb("4f82d8"))


def u_pipes(rng):
    s = icon()
    copper = rgb("e08a50")
    s.add(s.line(-5.6, 5.6, -5.6, -3.4, 1.7), copper, bevel=1.4, shadow=0.7)
    s.add(s.line(-5.6, -3.8, 4.6, -3.8, 1.7), copper, bevel=1.4, shadow=0.7)
    s.add(s.box(4.0, -6.4, 2.4, 5.2, 0.5), GOLD, bevel=0.8, shadow=0.4)
    s.add(s.box(-8.0, 4.6, 4.8, 2.2, 0.5), GOLD, bevel=0.8, shadow=0.4)
    s.add(s.circle(2.4, 3.4, 3.0), copper * 0.95, bevel=1.4, shadow=0.7)
    s.add(s.circle(2.4, 3.4, 1.7), rgb("3a1e20"), bevel=0.5, amount=0.3)
    return s.finish(rng, 0.55, rough=0.12)


def u_gold(rng):
    return lumps(rng, "f0b83c", 8)


def u_iron(rng):
    s = icon()
    for x, y in [(-6.6, 1.0), (0.2, 1.0), (-3.2, -4.4)]:
        s.add(s.poly([(x, y + 4.6), (x + 6.8, y + 4.6), (x + 5.6, y), (x + 1.2, y)]), STEEL, bevel=1.4, shadow=0.7)
    return s.finish(rng, 0.6, rough=0.15)


def u_crystal(rng):
    s = icon()
    for x, h, lean in [(-3.8, 7.5, -1.6), (3.8, 8.5, 1.6), (0, 12.5, 0)]:
        s.add(s.poly([(x - 1.9, 6), (x + 1.9, 6), (x + 2.2 + lean, 6 - h * 0.7), (x + lean, 6 - h), (x - 2.2 + lean, 6 - h * 0.7)]), rgb("5fd0e4"), bevel=1.7, shadow=0.7)
    return s.finish(rng, 0.6, rough=0.15)


def u_food(rng):
    s = icon()
    s.add(s.poly([(-1.8, 6.4), (2.0, 6.4), (1.5, -1), (-1.4, -1)]) - 0.4, rgb("f2e4c8"), bevel=1.6)
    s.add(s.poly([(np.cos(np.pi + np.pi * k / 14) * 6.6, 0.6 + np.sin(np.pi + np.pi * k / 14) * 6.6) for k in range(15)] + [(4, 1.9), (-4, 1.9)]), rgb("d8503c"), bevel=3, shadow=0.8)
    for x, y, r in [(-2.8, -2.6, 1.1), (1.4, -3.9, 0.95), (3.6, -1.2, 0.85)]:
        s.add(s.circle(x, y, r), rgb("fff4d8"), bevel=0.7)
    return s.finish(rng, 0.6, rough=0.15)


def u_meals(rng):
    s = icon()
    s.add(s.poly([(-6.8, -0.4), (6.8, -0.4), (4.2, 5.4), (2.4, 6.6), (-2.4, 6.6), (-4.2, 5.4)]) - 0.2, rgb("b8683a"), bevel=2.2, shadow=0.8)
    s.add(s.ellipse(0, -0.4, 6.7, 1.9), rgb("d88a50"), bevel=0.7)
    s.add(s.ellipse(0, -0.5, 5.6, 1.3), rgb("f4c468"), bevel=0.5)
    for x, c in [(-2.4, "d8503c"), (1.0, "fff4d8"), (3.0, "d8503c")]:
        s.add(s.ellipse(x, -0.8, 1.1, 0.7), rgb(c), bevel=0.5)
    for x in (-2.4, 2.2):
        s.add(s.line(x, -3.2, x + 0.9, -4.8, 0.5), rgb("fff8ea"), bevel=0.4)
        s.add(s.line(x + 0.9, -4.8, x, -6.8, 0.4), rgb("fff8ea"), bevel=0.4)
    return s.finish(rng, 0.55, rough=0.12)


def u_beer(rng):
    s = icon()
    s.add(np.abs(s.ellipse(4.2, 1.4, 2.7, 3.2)) - 0.75, WOOD_D * 1.1, bevel=0.8, shadow=0.5)
    s.add(s.box(-5.4, -3.4, 9.6, 10.2, 1.0), WOOD * 1.05, bevel=1.8, shadow=0.7)
    for y in (-1.2, 3.8):
        s.add(s.box(-5.7, y, 10.2, 1.3, 0.3), STEEL * 0.85, bevel=0.5)
    for x, y, r in [(-4.0, -3.8, 2.0), (-0.8, -4.6, 2.5), (2.6, -3.9, 2.1)]:
        s.add(s.circle(x, y, r), rgb("fff6e0"), bevel=1.3, shadow=0.3)
    return s.finish(rng, 0.55, rough=0.12)


def u_wood(rng):
    s = icon()
    for x, y in [(-3.3, 3.2), (3.3, 3.2), (0, -2.4)]:
        s.add(s.circle(x, y, 3.4), WOOD_D * 1.25, bevel=1.5, shadow=0.6)
        s.add(s.circle(x, y, 2.3), rgb("e8cfa0"), bevel=1)
        s.add(np.abs(s.circle(x, y, 1.2)) - 0.18, rgb("b08850"), bevel=0.2, amount=0.2)
    return s.finish(rng, 0.55, rough=0.12)


def u_beams(rng):
    s = icon()
    for y in (4.2, 0.4, -3.4):
        s.add(s.poly([(-7, y + 1), (5, y - 1.6), (7, y - 0.4), (7, y + 1.6), (-5, y + 4.2), (-7, y + 3)]) + 0.2, rgb("c8894a"), bevel=1.1, shadow=0.7)
        s.add(s.poly([(5, y - 1.4), (7, y - 0.4), (7, y + 1.6), (5, y + 0.6)]), rgb("f0d8a8"), bevel=0.5)
    return s.finish(rng, 0.55, rough=0.12)


def u_blocks(rng):
    s = icon()
    for x, y in [(-6.8, 0.6), (0.3, 0.6), (-3.2, -5.6)]:
        s.add(s.box(x, y, 6.6, 5.8, 0.6), rgb("c4bcb4") * rng.uniform(0.94, 1.06), bevel=1.4, shadow=0.7)
    return s.finish(rng, 0.55, rough=0.12)


def u_boulders(rng):
    s = icon()
    s.add(s.poly([(np.cos(k * 0.785) * 6.6 * rng.uniform(0.93, 1.05), np.sin(k * 0.785) * 6.6 * rng.uniform(0.93, 1.05)) for k in range(8)]), rgb("a49aa0"), bevel=4)
    s.add(s.line(-1.8, -4, 0.8, -0.4, 0.3), DARK, bevel=0.3, amount=0.2)
    s.add(s.line(0.8, -0.4, -0.2, 2.8, 0.25), DARK, bevel=0.3, amount=0.2)
    return s.finish(rng, 0.6, rough=0.12)


def u_gears(rng):
    s = icon()
    gear(s, -1.8, 1.2, 5.0, GOLD)
    gear(s, 4.4, -4.2, 2.9, STEEL, 8)
    return s.finish(rng, 0.5, rough=0.12)


def u_bolts(rng):
    s = icon()
    for k in (-1, 1, 0):
        x = k * 3.4
        s.add(s.line(x, 6, x, -3.4, 0.75), WOOD, bevel=0.6, shadow=0.4)
        s.add(s.poly([(x - 1.7, -2.8), (x, -7.2), (x + 1.7, -2.8)]), STEEL * 1.1, bevel=0.9)
        s.add(s.box(x - 1.4, 4, 2.8, 2.4, 0.3), rgb("c43a30"), bevel=0.5)
    return s.finish(rng, 0.55, rough=0.12)


def u_sulphur(rng):
    s = icon()
    for x, y, r in [(-3, 2.6, 3.4), (3.4, 2.8, 3.1), (0.2, -2.6, 3.6)]:
        s.add(s.poly([(x + np.cos(k * 1.05 + 0.3) * r * rng.uniform(0.85, 1.05), y + np.sin(k * 1.05 + 0.3) * r * rng.uniform(0.85, 1.05)) for k in range(6)]), rgb("dce03c"), bevel=2.2, shadow=0.7)
    return s.finish(rng, 0.6, rough=0.15)


def u_pitch(rng):
    s = icon()
    s.add(s.box(-5, -4, 10, 10.6, 2), WOOD, bevel=2.2)
    for y in (-2, 3):
        s.add(s.box(-5.3, y, 10.6, 1.4, 0.3), STEEL * 0.75, bevel=0.5)
    s.add(s.ellipse(0, -4.4, 5, 1.9), rgb("1c1420"), bevel=0.8, shadow=0.4)
    s.add(s.poly([(1.4, -4), (4.6, -4), (4.4, 0.6), (3.2, 2.4), (2.2, 0)]) - 0.2, rgb("1c1420"), bevel=0.8)
    return s.finish(rng, 0.55, rough=0.12)


def u_powder(rng):
    s = icon()
    s.add(s.box(-5, -4.6, 10, 11.4, 2.2), rgb("c43a30"), bevel=2.4)
    for y in (-2.8, 3.2):
        s.add(s.box(-5.3, y, 10.6, 1.4, 0.3), rgb("3a2a30"), bevel=0.5)
    s.add(s.circle(0, 1, 1.5), rgb("fff0d0"), bevel=0.5)
    s.add(s.line(0, -4.6, 2.4, -7, 0.45), rgb("e0c890"), bevel=0.3)
    s.add(s.circle(2.7, -7.1, 1.0), rgb("ffb030"), bevel=0.6)
    return s.finish(rng, 0.55, rough=0.12)


def u_horn(rng):
    s = icon()
    pts = [(-6.4, -3.4), (-3.6, -0.6), (0.4, 0.4), (3.6, -1.6), (4.6, -6.6), (7.2, -4.6), (6.4, 1.6), (2.2, 5.4), (-3.6, 4.0), (-7.2, -1.8)]
    s.add(s.poly(pts) - 0.3, rgb("e8d8b0"), bevel=1.9)
    s.add(s.line(4.2, -6.2, 7.4, -4.2, 0.9), GOLD, bevel=0.7, shadow=0.5)
    s.add(s.line(-1.6, 0.2, -2.8, 4.0, 0.7), GOLD, bevel=0.6)
    return s.finish(rng, 0.55, rough=0.12)


def u_heart(rng):
    s = icon()
    s.add(np.minimum(np.minimum(s.circle(-2.9, -2.4, 3.5), s.circle(2.9, -2.4, 3.5)), s.poly([(-6.0, -0.8), (6.0, -0.8), (0, 6.6)])), rgb("c43a30"), bevel=2.4)
    return s.finish(rng, 0.6, rough=0.12)


def u_dig(rng):
    s = icon()
    s.add(s.line(-4.8, 6.2, 3.4, -4.0, 1.0), WOOD, bevel=0.9)
    s.add(s.poly([(-4.4, -5.4), (0.4, -6.4), (4.6, -5.2), (6.6, -1.2), (6.6, 3.6), (4.6, -0.6), (1.8, -3.2)]) - 0.3, STEEL, bevel=1.1, shadow=0.8)
    return s.finish(rng, 0.55, rough=0.15)


def u_build(rng):
    s = icon()
    s.add(s.line(-4.8, 6.2, 2.6, -2.6, 1.1), WOOD, bevel=1)
    s.add(s.poly([(-2.6, -4.2), (1.2, -7.2), (6.8, -0.6), (3.0, 2.4)]) - 0.3, STEEL, bevel=1.6, shadow=0.8)
    return s.finish(rng, 0.55, rough=0.15)


def u_cancel(rng):
    s = icon()
    for k in (-1, 1):
        s.add(s.line(-4.6, -4.6 * k, 4.6, 4.6 * k, 1.6), rgb("c43a30"), bevel=1.4, shadow=0.5)
    return s.finish(rng, 0.6, rough=0.15)


def u_menu(rng):
    s = icon()
    for y in (-4.6, 0, 4.6):
        s.add(s.box(-6, y - 1.2, 12, 2.4, 0.8), WOOD_D, bevel=1.1)
    return s.finish(rng, 0.6, rough=0.15)


JOBS = {}
for prefix, folder in {"t_": "terrain", "s_": "sky", "b_": "sprites", "k_": "sprites", "f_": "sprites", "d_": "sprites/dwarf", "u_": "ui", "e_": "sprites/elf", "h_": "sprites/human"}.items():
    for key, fn in list(globals().items()):
        if key.startswith(prefix) and callable(fn):
            JOBS["%s/%s.png" % (folder, key[2:])] = fn


def digest(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def run(rel):
    path = os.path.join(ART, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img = JOBS[rel](np.random.default_rng(zlib.crc32(rel.encode())))
    write_png(path, img)
    return rel, digest(path)


def main():
    force = "--force" in sys.argv
    names = [a for a in sys.argv[1:] if not a.startswith("--")]
    record = {}
    if os.path.exists(RECORD):
        with open(RECORD, encoding="utf-8") as f:
            record = json.load(f)
    todo = []
    for rel in JOBS:
        if names and not any(n in rel for n in names):
            continue
        path = os.path.join(ART, rel)
        if not force and os.path.exists(path) and digest(path) != record.get(rel):
            print("kept, painted by hand:", rel)
            continue
        todo.append(rel)
    with Pool(min(8, os.cpu_count() or 1)) as pool:
        for rel, mark in pool.imap_unordered(run, todo):
            record[rel] = mark
            with open(RECORD, "w", encoding="utf-8", newline="\n") as f:
                json.dump(record, f, indent=1, sort_keys=True)
                f.write("\n")
            print("painted", rel, flush=True)


if __name__ == "__main__":
    main()
