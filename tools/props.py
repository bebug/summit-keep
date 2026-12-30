"""Loose things in the tunnels: crates, mushrooms, ladders, floors, lanterns, footings, the flag and the ores
in the rock. Built from the pieces of the workshops; the areas are those of Art.AREA."""
import numpy as np

import model as m
from cast import rgb
from goods import gold, orange_copper, rusty, spire, tinted
from halls import barrel, cream
from homes import crate, gourd
from model import Ball, Cone, Model, frame, unit
from workshops import UP, bright_red, chalk, coal

pale_stone = tinted("a8a4a0", "f0ece6", 0.05)
glow = tinted("ffa028", "fff0a8", 0, 8, 1.0)
ink = tinted("2c5cb0", "4a84dc", 0, 8, 0.2)
parchment = tinted("dcc088", "fbeac0", 0.05)
red_cap = tinted("b02418", "f45a3c", 0.4, 22, 0.05)
blue_cap = tinted("1c70b0", "5cc8f4", 0.4, 22, 0.1)
amber_cap = tinted("a84414", "f08c3c", 0.35, 20)


def toadstool(t, foot, high, r, cap, deep=0.72):
    """Stem with a skirt, gills and a round cap with spots."""
    f = np.asarray(foot, float)
    s = r * 0.24
    t.turned(f, UP, [(0, s * 1.5), (high * 0.15, s * 1.2), (high * 0.6, s * 0.92), (high, s * 1.05)], cream, tone=1.1)
    c = f + [0, high, 0]
    t.turned(c + [0, -r * 0.28, 0], UP, [(0, s * 1.5), (r * 0.1, s * 1.05)], cream, tone=1.0)
    t.turned(c + [0, -r * 0.05, 0], UP, [(0, r * 0.5), (r * 0.14, r * 0.95)], cream, tone=0.8)
    a = np.linspace(-0.12, np.pi / 2 * 0.97, 9)
    t.turned(c + [0, r * 0.12, 0], UP, [((np.sin(k) + 0.12) * r * deep, np.cos(k) * r) for k in a], cap, tone=1.08)
    for k in range(15):
        u, b = 0.08 + 0.9 * (k + 0.5) / 15, k * 2.4 + 0.5
        w = np.array([np.cos(b) * np.sqrt(1 - u * u) * r, (u + 0.12) * r * deep + r * 0.12, np.sin(b) * np.sqrt(1 - u * u) * r])
        t.ball(c + w * 0.97, r * (0.09 + 0.05 * (k % 3)), chalk, 1.35)


def small_mushroom(rng, cap, seed):
    t = Model(seed)
    toadstool(t, (0, 0, 0), 5.0, 4.7, cap, 0.8)
    return t.picture(rng, (-6, -11, 12, 12), 16, 2, 14, 8, 0.7, bright=1.25)


def mushroom_red(rng):
    return small_mushroom(rng, red_cap, 601)


def mushroom_blue(rng):
    return small_mushroom(rng, blue_cap, 602)


def giant(rng):
    """Giant mushroom, grown by the game. Its stem is the wood."""
    t = Model(603)
    t.turned((0, 0, 0), UP, [(0, 4.6), (2, 3.9), (7, 3.0), (16, 2.6), (23, 2.9)], m.pale, tone=1.05)
    for k in range(7):
        a = k * 0.9
        w = np.array([np.cos(a), 0, np.sin(a)])
        t.rod(w * 3.4 + [0, 2.6, 0], w * 5.4 + [0, 0, 0], 1.1, m.pale, 0.8)
    t.turned((0, 17.6, 0), UP, [(0, 4.6), (0.7, 4.3), (2.4, 2.9)], cream)
    t.turned((0, 21.6, 0), UP, [(0, 4), (1.6, 10.2)], cream, tone=0.8)
    a = np.linspace(-0.12, np.pi / 2 * 0.97, 10)
    t.turned((0, 23.2, 0), UP, [((np.sin(k) + 0.12) * 11.6, np.cos(k) * 10.8) for k in a], amber_cap, tone=1.08)
    for k in range(26):
        u, b = 0.05 + 0.92 * (k + 0.5) / 26, k * 2.4 + 0.5
        q = np.sqrt(1 - u * u) * 10.5
        t.ball((np.cos(b) * q, 23.2 + (u + 0.12) * 11.6, np.sin(b) * q), 0.8 + 0.4 * (k % 3), chalk, 1.35)
    return t.picture(rng, (-12, -38, 24, 40), 12, 2, 14, 6, 0.8, bright=1.2)


def crates(rng):
    """Drop-off point in the hall."""
    t = Model(604)
    crate(t, -8.8, 0, 0, 8.4)
    crate(t, -0.2, 0, -0.6, 7.2, -8)
    crate(t, -5.4, 8.6, -1.2, 6.2, 10)
    barrel(t, (8.8, 0, -3.6), 3.7, 9.2)
    gourd(t, 4.6, 0, 0.6, 1.7)
    for k in range(5):
        t.ball((8.8 + np.cos(k * 1.4) * 1.7, 9.6, -3.6 + np.sin(k * 1.4) * 1.7), 1.2, bright_red)
    return t.picture(rng, (-15, -18, 30, 20), 12, 2, 7, 9, 0.8, bright=1.2)


def over(pic, wide, n, axis):
    """Middle piece of a picture that goes on: its last pixels fade into those before the first. Border: wide."""
    p = np.moveaxis(pic, axis, 0)
    mid, before = p[wide:wide + n].copy(), p[:wide]
    q = m.smooth(0, 1, (np.arange(wide) + 0.5) / wide)[:, None, None]
    tail = mid[-wide:]
    a = tail[..., 3:] * (1 - q) + before[..., 3:] * q
    c = (tail[..., :3] * tail[..., 3:] * (1 - q) + before[..., :3] * before[..., 3:] * q) / np.maximum(a, 1e-4)
    mid[-wide:] = np.concatenate([np.where(a > 1e-3, c, tail[..., :3]), a], -1)
    return np.moveaxis(mid, 0, axis)


def ladder(rng):
    """One cell, continues seamlessly above and below."""
    t = Model(605)
    for x in (3.4, 12.6):
        t.rod((x, 24, 0), (x, -40, 0), 1.2, m.wood, tone=1.0)
    tones = [1.0, 1.12, 0.94]
    for k in range(-3, 7):
        y = -(k + 0.5) * 16 / 3
        t.rod((2.0, y, 0.7), (14.0, y, 0.7), 0.85, m.pale, tone=tones[k % 3], seed=60 + k % 3)
        for x in (3.4, 12.6):
            for s in (-1, 1):
                t.string([(x - 1.35, y - 0.9 * s, 0.2), (x, y, 1.75), (x + 1.35, y + 0.9 * s, 0.2)], 0.36)
    pic = t.picture(rng, (0, -4, 16, 24), 16, 2, 0, 0, 0.7, bright=1.15)
    return over(pic, 64, 256, 0)


def plank(rng):
    t = Model(606)
    t.block((8, -1.2, -1), (20, 2.4, 4), m.wood, bevel=0.3, tone=1.1)
    for x in (0.4, 15.6):
        t.block((x, -1.2, -0.9), (1.4, 2.7, 4.3), m.iron, bevel=0.2)
        t.ball((x, -1.3, 1.3), 0.5, m.iron, 1.4)
    return t.picture(rng, (-3, -2, 22, 6), 16, 2, 0, 12, 0.7, bright=1.15)


def beam(rng):
    """Wooden floor, one cell, continues seamlessly to both sides. Dwarves walk on the upper edge."""
    t = Model(607)
    tones = [1.0, 1.12, 0.92, 1.05]
    for k in range(-3, 8):
        t.beam((k * 4 + 2, -0.9, -5), (k * 4 + 2, -0.9, 1.4), 1.9, 3.75, m.pale, tone=tones[k % 4], bevel=0.3)
        t.rivets([(k * 4 + 2, -0.9, 1.5)], 0.36)
    t.block((8, -3.0, -0.4), (60, 2.2, 2.2), m.oak, bevel=0.3, tone=1.05)
    for k in range(-1, 3):
        for x in (4.0, 12.0):
            t.beam((k * 16 + x, -1.9, 0.2), (k * 16 + x, -6.0, 0.2), 2.6, 2.4, m.wood, (1, 0, 0), 0.35, 0.95)
            t.ball((k * 16 + x, -3.2, 1.5), 0.5, m.iron, 1.3)
    pic = t.picture(rng, (-4, -1, 24, 8), 16, 2, 0, 8, 0.7, bright=1.15)
    return over(pic, 64, 256, 1)


def brace(rng):
    """Slanted support under the end of a floor; the rock is on the left."""
    t = Model(608)
    t.beam((0.4, -11.4, -0.6), (10.0, -1.8, -0.6), 2.5, 2.4, m.wood, bevel=0.35, tone=1.05)
    for a, b in [((0.6, -11.0, -0.6), (2.2, -9.4, -0.6)), ((7.6, -4.2, -0.6), (8.8, -3.0, -0.6))]:
        t.beam(a, b, 2.9, 2.8, m.iron, bevel=0.2)
    return t.picture(rng, (-1, -1, 14, 14), 16, 2, 0, 8, 0.7, bright=1.15)


def lamp(rng):
    """Lantern on its hook."""
    t = Model(609)
    t.rod((0, 6, 0), (0, 4.4, 0), 0.4, m.iron)
    t.ring((0, 3.9, 0), (0, 0, 1), 0.95, 0.3, m.iron, steps=16)
    t.turned((0, 1.3, 0), UP, [(0, 3.3), (0.5, 3.2), (1.7, 1.5), (2.0, 0.6)], gold)
    t.rod((0, -3.6, 0), (0, 1.4, 0), 2.1, glow, tone=1.0)
    for k in range(6):
        a = k * np.pi / 3 + 0.5
        t.rod((np.cos(a) * 2.45, -3.8, np.sin(a) * 2.45), (np.cos(a) * 2.45, 1.4, np.sin(a) * 2.45), 0.28, gold, tone=0.85)
    t.turned((0, -5.0, 0), UP, [(0, 2.4), (0.5, 3.0), (1.3, 2.9)], gold)
    return t.picture(rng, (-5, -6, 10, 14), 16, 2, 0, 8, 0.6, bright=1.15)


def footing(rng):
    """One cell of foundation, x -8..8, below the floor line y = 0. Light grey, tinted like the rock."""
    t = Model(610)
    for x, w, h in [(-8.4, 5.5, 3.6), (-2.7, 4.6, 4.7), (2.1, 6.3, 3.5)]:
        t.block((x + w / 2, -1.2 - h / 2, 0.8), (w - 0.15, h, 3), pale_stone, bevel=0.5, tone=t.rng.uniform(0.8, 1.02))
    t.block((0, -0.45, 0), (17.2, 2.1, 5), pale_stone, bevel=0.35, tone=1.08)
    return t.picture(rng, (-10, -2, 20, 10), 16, 2, 0, 8, 0.8, bright=1.2)


def footing_end(rng):
    """Pier under the right end of a building where the rock stops at x = 8. Mirrored for the left end."""
    t = Model(611)
    for y, h, z, parts in [(1.4, 4.2, 0, [(-2.6, 5.0), (2.4, 6.4)]), (5.4, 4.0, -0.5, [(0.0, 8.4)]), (9.2, 3.8, -1.0, [(2.2, 5.8)])]:
        for x, w in parts:
            t.block((x + w / 2, -y - h / 2, z + 0.8), (w - 0.15, h, 3), pale_stone, bevel=0.5, tone=t.rng.uniform(0.8, 1.02))
    t.slab([(4.0, -12.8), (7.8, -12.8), (6.9, -16.4), (5.4, -16.2)], -1.2, 0.8, pale_stone, 0.4, tone=0.85)
    t.block((1.7, -0.45, 0), (15.4, 2.3, 5), pale_stone, bevel=0.4, tone=1.08)
    return t.picture(rng, (-12, -2, 24, 20), 16, 2, 0, 8, 0.8, bright=1.2)


def rubble(rng):
    t = Model(612)
    for _ in range(26):
        r = t.rng.uniform(0.9, 2.5)
        t.rock((t.rng.uniform(-20, 20), r * 0.6, t.rng.uniform(-2, 2)), r, pale_stone, faces=14, rough=0.22, flat=1.3, tone=t.rng.uniform(0.75, 1.0))
    return t.picture(rng, (-24, -7, 48, 8), 8, 3, 0, 8, 0.8, bright=1.2)


def flag(rng):
    """Red cloth in the wind with a golden border and the hammer of the clan."""
    t = Model(613)
    wave = lambda x: 1.7 * np.sin(x * 0.30 + 0.5) * min(x / 9, 1)
    step = 0.75
    for k in range(int(36 / step)):
        x = k * step
        half = 9.6 - 0.018 * x - 0.35 * np.sin(x * 0.30)
        a, b = np.array([x - 0.1, 0, wave(x)]), np.array([x + step + 0.1, 0, wave(x + step)])
        t.beam(a, b, half * 2, 0.5, bright_red, tone=1.0, bevel=0.05)
        for s in (-1, 1):
            up = np.array([0, s * (half - 1.4), 0.4])
            t.beam(a + up, b + up, 1.0, 0.3, gold, tone=1.0, bevel=0.05)
    t.beam((1.8, -8, wave(2) + 0.4), (1.8, 8, wave(2) + 0.4), 1.0, 0.4, gold, (1, 0, 0), 0.05)
    notch = lambda y: 30.0 + 0.62 * abs(y)
    for s in (-1, 1):
        t.beam((notch(0) - 1.6, 0, 1.6), (notch(8.6) - 1.6, s * 8.6, 0.8), 1.0, 0.4, gold, (0, 0, 1), 0.05)
    # the hammer
    f = frame((0.62, 0.78, 0))
    c = np.array([15.0, -0.4, 2.0])
    t.block(c, (13.6, 1.9, 0.7), gold, f, 0.2, tone=0.95)
    t.block(c + f[:, 0] * 4.2 + [0, 0, 0.3], (4.6, 9.2, 0.9), gold, f, 0.3, tone=1.1)
    pic = t.picture(rng, (-1, -12, 40, 24), 16, 2, 0, 0, 1.0, bright=1.15)
    yy, xx = np.mgrid[0:pic.shape[0], 0:pic.shape[1]] / 16.0
    pic[..., 3] *= np.clip((notch(yy - 12) - (xx - 1)) * 10, 0, 1)
    return pic


def plan(rng):
    """Old building plan on a scroll. Marks halls on the map and traps whose plan is missing."""
    t = Model(614)
    t.block((0, 0, -0.6), (10.8, 11.4, 0.6), parchment, bevel=0.1, tone=1.1)
    t.ring((0, 0, 0), (0, 0, 1), 2.7, 0.42, ink, steps=28)
    for k in range(4):
        d = np.array([np.cos(k * np.pi / 2 + 0.78), np.sin(k * np.pi / 2 + 0.78), 0])
        t.rod(d * 2.7, d * 4.6, 0.42, ink)
    for y in (-6.1, 6.1):
        t.rod((-6.4, y, 0), (6.4, y, 0), 1.3, parchment, tone=1.0)
        for s in (-1, 1):
            t.rod((s * 6.2, y, 0), (s * 7.0, y, 0), 0.8, gold)
            t.ball((s * 7.5, y, 0), 1.15, bright_red, 1.1)
    return t.picture(rng, (-9, -9, 18, 18), 8, 3, 0, 8, 0.6, bright=1.2)


def ore(rng):
    """Four ores in quarters: coal, iron / gold, crystal. Each quarter covers one cell."""
    half = 512
    full = np.zeros((half * 2, half * 2, 4), np.float32)
    lumps = [(-3.0, 2.4, 3.1), (3.2, 2.8, 2.4), (0.8, -2.4, 2.9), (-4.0, -3.6, 1.8), (4.8, -2.0, 1.9), (0.4, 5.6, 1.2), (-5.9, -0.6, 1.0), (4.4, -5.4, 1.1)]
    for k, stuff in enumerate([coal, rusty, gold, None]):
        t = Model(620 + k)
        for x, y, r in lumps:
            if stuff:
                t.rock((x, y, 0), r, stuff, faces=[13, 18, 30][k], rough=0.24, tone=t.rng.uniform(0.95, 1.15))
            elif r > 1.1:
                spire(t, (x * 0.8, y * 0.8 - r * 0.9, 0), (x * 1.15, y * 0.8 + r * 1.35, 1.0), r * 0.55, tone=t.rng.uniform(1.0, 1.15))
        y, x = divmod(k, 2)
        full[y * half:(y + 1) * half, x * half:(x + 1) * half] = t.picture(rng, (-8, -8, 16, 16), 32, 1, 10, 14, 0.7, bright=1.2)
    return full


def roots(rng):
    """Thorny vines of the witch over the opening of a trap."""
    t = Model(640)
    bark, leaf, bloom = tinted("4a3020", "8a6440", 0.1), tinted("4c8a28", "a0dc50", 0.2), tinted("b030e0", "f49cff", 0.3, 16, 0.4)
    for j, (a, off) in enumerate([(0.2, -3.6), (1.3, 3.2), (2.3, -2.6), (0.7, 4.4), (1.9, -4.8), (2.9, 0.8)]):
        way, side = np.array([np.cos(a), np.sin(a), 0]), np.array([-np.sin(a), np.cos(a), 0])
        half = np.sqrt(max(10.2 ** 2 - off * off, 4))
        pts = [way * u * half + side * (off + 1.5 * np.sin(u * 4.0 + j * 1.7)) + [0, 0, 1.5 + 1.6 * np.cos(u * 5 + j * 2.1) * (1 - u * u)] for u in np.linspace(-1, 1, 9)]
        for n in range(8):
            r = 1.35 - 0.5 * abs(n - 3.5) / 3.5
            t.rod(pts[n], pts[n + 1], r, bark, r, tone=1.15)
            t.ball(pts[n + 1], r * 0.97, bark, 1.15)
            if n in (1, 4, 6):
                k = side * (1 if (n + j) % 2 else -1)
                t.rod(pts[n], pts[n] + k * 2.6 + [0, 0, 0.8], 0.55, chalk, 0.1)
            if n in (2, 5):
                k = side * (-1 if (n + j) % 2 else 1)
                t.ball(pts[n] + k * 1.5 + [0, 0, 0.9], 1.15, leaf, 1.1)
    for x, y in ((-3.4, 2.6), (3.6, 3.8), (1.0, -4.2)):
        for n in range(5):
            w = n * 2 * np.pi / 5
            t.ball((x + np.cos(w) * 1.15, y + np.sin(w) * 1.15, 4.8), 0.95, bloom, 1.2)
        t.ball((x, y, 5.6), 0.7, gold, 1.2)
    return t.picture(rng, (-12, -12, 24, 24), 16, 2, 8, 8, 0.7, bright=1.2)


ALL = {"roots": roots, "mushroom_red": mushroom_red, "mushroom_blue": mushroom_blue, "giant": giant, "crates": crates, "ladder": ladder, "plank": plank, "beam": beam,
       "brace": brace, "lamp": lamp, "footing": footing, "footing_end": footing_end, "rubble": rubble, "flag": flag, "plan": plan}
