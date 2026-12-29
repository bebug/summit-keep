"""Paints every picture of the game into art/. Usage: python tools/make_art.py [--force] [name ...]

Files somebody has painted over are left alone unless --force is given.
"""
import hashlib
import json
import os
import sys
import zlib
from functools import partial
from multiprocessing import Pool

import numpy as np

import castle
import figures
import goods
import halls
import hats
import homes
import props
import rooms
import traps
import trees
import workshops
from cast import Cast, small
from paint import F, Sheet, blur, flow_from, mix, noise, paint, smooth, write_png

ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art")
RECORD = os.path.join(ART, "generated.json")


def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], F)


WOOD_D = rgb("6b4226")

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


# --- sky: tiles sideways
# These wide pictures only hold colours and forms. The fine strokes come from a tile that the shader lays over them.

def sky_strokes(rng, ref, big=1.0, angle=None):
    h, w, _ = ref.shape
    a = angle if angle is not None else (noise(rng, h, w, 3, 4, 2) - 0.5) * 1.6
    return paint(ref, rng, [(150 * big, 44 * big, 2.5, 0), (80 * big, 24 * big, 3.0, 0.05), (44 * big, 13 * big, 2.0, 0.10)],
                 a, wrap=True, jitter=0.022, keep=0.35, relief=0.03)


def s_strokes(rng):
    """Light and dark of fine brush strokes, grey in the middle."""
    n = 1024
    ref = np.full((n, n, 3), 0.5, F)
    a = (noise(rng, n, n, 5, 5, 2) - 0.5) * 3.4
    out = paint(ref, rng, [(64, 13, 2.5, 0), (46, 9, 2.5, 0), (30, 6, 1.2, 0)], a, wrap=True, jitter=0.10, relief=0.42)
    g = out.mean(axis=2)
    g = np.clip(0.5 + (g - blur(g, 40, True)), 0, 1)
    return np.repeat(np.round(g * 63)[..., None] / 63, 3, axis=2).astype(F)  # few shades keep the file small


def s_sky(rng):
    h, w = 1024, 1024
    y = np.linspace(0, 1, h)[:, None] + (noise(rng, h, w, 3, 4, 3) - 0.5) * 0.16
    stops = [(0.0, "2f6fa6"), (0.25, "5aa4c4"), (0.48, "a5d0c4"), (0.66, "f6dca0"), (0.82, "f4b07c"), (1.0, "d9889a")]
    ref = np.zeros((h, w, 3), F) + rgb(stops[0][1])
    for (a, _), (b, col) in zip(stops, stops[1:]):
        ref = mix(ref, rgb(col), smooth(a, b, y)[..., None])
    # the picture does not repeat downwards, so paint with a mirrored rim
    rim = 128
    pad = np.concatenate([ref[:rim][::-1], ref, ref[-rim:][::-1]]).astype(F)
    return sky_strokes(rng, pad, 0.5)[rim:-rim]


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

def cast(w, h, ox, oy, scale, wobble=0.3):
    return Cast(w, h, ox, oy, scale, 2, wobble)


def frame(rng, w, h, sheet=None):
    s = sheet or Cast(56, 40, 28, 36, 8, 2)
    return small(rooms.arch_stones(rng, s, w, h), 2)


def b_frame_room(rng):
    return frame(rng, 41, 28)


def b_frame_smelter(rng):
    return frame(rng, 27, 22)


def b_frame_house(rng):
    return frame(rng, 13, 19)


def b_frame_farm(rng):
    return frame(rng, 58, 28, Cast(72, 40, 36, 36, 8, 2))


def b_frame_grove(rng):
    return frame(rng, 41, 44, Cast(56, 56, 28, 52, 8, 2))


def b_hungry(rng):
    """Thought bubble with an empty bowl, shown over hungry dwarves. Origin at its tip."""
    s = cast(16, 18, 8, 17, 8)
    white = rgb("fff8ea")
    s.add(s.circle(0, -1.4, 0.9), white, bevel=0.5)
    s.add(s.circle(0.8, -3.6, 1.2), white, bevel=0.6)
    s.add(s.ellipse(0, -10, 6.8, 5.6), white, bevel=1.6, shadow=0.6)
    s.add(s.poly([(-4, -10.6), (4, -10.6), (2.4, -6.8), (-2.4, -6.8)]) - 0.2, rgb("b8683a"), bevel=1, shadow=0.4)
    s.add(s.ellipse(0, -10.7, 3.9, 0.9), rgb("4a2c22"), bevel=0.4, amount=0.4)
    return s.finish(rng, 0.4, rough=0.08)


def b_bubble(rng):
    """Empty thought bubble, the game puts a good into it. Origin at its tip."""
    s = cast(16, 18, 8, 17, 8)
    white = rgb("fff8ea")
    s.add(s.circle(0, -1.4, 0.9), white, bevel=0.5)
    s.add(s.circle(0.8, -3.6, 1.2), white, bevel=0.6)
    s.add(s.ellipse(0, -10, 6.8, 5.6), white, bevel=1.6, shadow=0.6)
    return s.finish(rng, 0.4, rough=0.08)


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


# --- signs in the tunnels. Loose things: see props.py

def f_vacancy(rng):
    s = Cast(18, 22, 9, 9, 16, 1, 0.25)
    s.add(s.poly([(-3, 5), (3, 5), (0, 11)]), rgb("f4e4bc"), bevel=1)
    s.add(s.circle(0, 0, 7.2), rgb("f4e4bc"), bevel=2.5)
    s.add(s.poly([(-1.4, -4.6), (1.4, -4.6), (0.8, 1.2), (-0.8, 1.2)]) - 0.2, rgb("c43a30"), bevel=0.8)
    s.add(s.circle(0, 3.6, 1.35), rgb("c43a30"), bevel=0.9)
    return s.finish(rng, 0.5, rough=0.15)


# --- user interface: panels are stretched between their corners, signs are square. Goods: see goods.py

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
    return cast(16, 16, 8, 8, 8, 0.15)


def u_cancel(rng):
    s = icon()
    for k in (-1, 1):
        s.add(s.line(-4.6, -4.6 * k, 4.6, 4.6 * k, 1.6), rgb("c43a30"), bevel=1.4, shadow=0.5)
    return s.finish(rng, 0.6, rough=0.15)


def u_alert(rng):
    s = icon()
    s.add(s.circle(0, 0, 6.6), rgb("c8342a"), bevel=1.8)
    s.add(s.line(0, -3.6, 0, 0.6, 1.2, 0.9), rgb("fff0d0"), bevel=0.6, shadow=0.3)
    s.add(s.circle(0, 3.6, 1.2), rgb("fff0d0"), bevel=0.6, shadow=0.3)
    return s.finish(rng, 0.6, rough=0.1)


def arrows(rng, n, w, h):
    """n arrowheads in a row, for the speed of the game."""
    s = icon()
    step = w * 0.78
    x = -((n - 1) * step + w) / 2
    for k in reversed(range(n)):
        a = x + k * step
        s.add(s.poly([(a, -h), (a + w, 0), (a, h)]) - 0.4, rgb("5f9a3c"), bevel=1.5, shadow=0.7)
    return s.finish(rng, 0.6, rough=0.12)


def u_pause(rng):
    s = icon()
    for x in (-5.2, 1.2):
        s.add(s.box(x, -5.8, 4.0, 11.6, 0.9), rgb("4f7fa8"), bevel=1.4, shadow=0.7)
    return s.finish(rng, 0.6, rough=0.12)


def u_play(rng):
    return arrows(rng, 1, 10.4, 6.4)


def u_fast(rng):
    return arrows(rng, 2, 8.0, 5.8)


def u_fastest(rng):
    return arrows(rng, 3, 6.2, 5.2)


def u_menu(rng):
    s = icon()
    for y in (-4.6, 0, 4.6):
        s.add(s.box(-6, y - 1.2, 12, 2.4, 0.8), WOOD_D, bevel=1.1)
    return s.finish(rng, 0.6, rough=0.15)


JOBS = {}
for prefix, folder in {"t_": "terrain", "s_": "sky", "b_": "sprites", "k_": "sprites", "f_": "sprites", "d_": "sprites/dwarf", "u_": "ui"}.items():
    for key, fn in list(globals().items()):
        if key.startswith(prefix) and callable(fn):
            JOBS["%s/%s.png" % (folder, key[2:])] = fn


for folder, module in {"ui": goods, "sprites/dwarf": hats, "sprites": props}.items():
    for key, fn in module.ALL.items():
        JOBS["%s/%s.png" % (folder, key)] = fn
JOBS["terrain/ore.png"] = props.ore


for key, fn in {**traps.ALL, **halls.ALL, **workshops.ALL, **homes.ALL, **castle.ALL}.items():
    JOBS["sprites/%s.png" % key] = fn


for key in trees.FIRS:
    JOBS["sprites/%s.png" % key] = partial(trees.fir, name=key)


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
    for rel in [*JOBS, *figures.SHEETS]:
        if names and not any(n in rel for n in names):
            continue
        path = os.path.join(ART, rel)
        if not force and os.path.exists(path) and digest(path) != record.get(rel):
            print("kept, painted by hand:", rel)
            continue
        todo.append(rel)
    with Pool(min(8, os.cpu_count() or 1)) as pool:
        def keep_record(rel, mark):
            record[rel] = mark
            with open(RECORD, "w", encoding="utf-8", newline="\n") as f:
                json.dump(record, f, indent=1, sort_keys=True)
                f.write("\n")
            print("painted", rel, flush=True)

        # sheets of figures are painted picture by picture
        waits = [(rel, pool.map_async(figures.paint_frame, figures.jobs(rel), 1)) for rel in todo if rel in figures.SHEETS]
        for rel, mark in pool.imap_unordered(run, [rel for rel in todo if rel in JOBS]):
            keep_record(rel, mark)
        for rel, frames in waits:
            path = os.path.join(ART, rel)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            write_png(path, figures.sheet(rel, frames.get()))
            keep_record(rel, digest(path))
    figures.write_marks(os.path.join(ART, "sprites", "dwarf", "marks.json"))


if __name__ == "__main__":
    main()
