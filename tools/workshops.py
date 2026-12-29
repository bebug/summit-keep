"""The other workshops, built from the pieces in halls.py. Each has its own colour of rock and one big thing in
a strong colour of its own, so that one can tell them apart from afar. Fire, smoke and bubbles come from the game (_life in buildings_view.gd)."""
import numpy as np

import model as m
from cast import rgb
from halls import BACK, FIRE, barrel, beaten, black_iron, bowl, burlap, clay, cream, glaze, green, shell, show, wall
from model import Ball, Cone, Model, frame, unit
from traps import keg as red_keg

UP = np.array([0, 1.0, 0])


def rock_of(colour):
    base = rgb(colour)
    return lambda p, n, seed: m.stone(p, n, seed, base)


def firebrick(p, n, seed):
    return m.stone(p, n, seed, rgb("a4503c"))


def limestone(p, n, seed):
    return m.stone(p, n, seed, rgb("b4aca4"))


def shiny(p, n, seed):
    v = m.cloudy(p * 0.8, seed)
    return m.mix(rgb("d05a24"), rgb("ffa25c"), v[:, None]), 1.0, 22, 0.1


def malachite(p, n, seed):
    v = m.cloudy(p * 0.8, seed)
    return m.mix(rgb("1c5a44"), rgb("52c090"), v[:, None]), 0.35, 16, 0


def sulphur(p, n, seed):
    v = m.cloudy(p * 1.2, seed)
    return m.mix(rgb("b88a1c"), rgb("f8dc58"), v[:, None]), 0.1, 10, 0.1


def yellow_board(p, n, seed):
    return m.wood(p, n, seed, rgb("e8bc58"), rgb("b07c34"), rgb("ffe49c"))


def sawdust(p, n, seed):
    v = m.grain(p * 3, seed)
    return m.mix(rgb("b88a50"), rgb("f0d49a"), v[:, None]), 0, 6, 0


def coal(p, n, seed):
    v = m.cloudy(p * 1.5, seed)
    return m.mix(rgb("1c1818"), rgb("564c48"), v[:, None]), 0.5, 14, 0


def verdigris(p, n, seed):
    """Copper that has turned green, bare only where it is touched."""
    v = m.cloudy(p * 0.7, seed)
    bare = m.smooth(0.66, 0.78, m.cloudy(p * 0.4 + 5, seed + 8, 4))
    col = m.mix(rgb("14807a"), rgb("5ce0c4"), v[:, None])
    return m.mix(col, rgb("c87440"), (0.8 * bare)[:, None]), 0.35, 16, 0.08


def white_hot(p, n, seed):
    v = m.cloudy(p * 0.8, seed)
    return m.mix(rgb("ff9a18"), rgb("fff2b0"), m.smooth(0.2, 0.55, v)[:, None]), 0, 8, 1.0


def rune(p, n, seed):
    return np.tile(rgb("7cf0ff"), (len(p), 1)), 0, 8, 1.0


def brew(p, n, seed):
    """Pitch that boils, purple as in the bogs of old."""
    v = m.cloudy(p * 0.9, seed)
    return m.mix(rgb("6a1fb0"), rgb("e08cff"), m.smooth(0.3, 0.75, v)[:, None]), 1.0, 26, 0.6


def green_paint(p, n, seed):
    under = m.oak(p, n, seed)[0]
    col = m.mix(rgb("1c6a34"), rgb("48b858"), m.cloudy(p * [0.3, 1.4, 1.4], seed + 3)[:, None])
    chip = m.smooth(0.68, 0.74, m.cloudy(p * [0.7, 1.5, 1.5], seed + 21))
    return m.mix(col, under, chip[:, None]), 0.25, 18, 0


def bright_red(p, n, seed):
    v = m.cloudy(p * [0.3, 1.4, 1.4], seed)
    return m.mix(rgb("a81818"), rgb("f0402c"), v[:, None]), 0.3, 20, 0.05


def gold(p, n, seed):
    v = m.cloudy(p * 1.2, seed)
    return m.mix(rgb("c88a18"), rgb("ffd850"), v[:, None]), 1.0, 26, 0.12


def slate(p, n, seed):
    return m.stone(p, n, seed, rgb("3c4660"))


def blue_brick(p, n, seed):
    return m.stone(p, n, seed, rgb("5a769c"))


def chalk(p, n, seed):
    return m.stone(p, n, seed, rgb("d8d6d2"))


def paper(p, n, seed):
    return np.tile(rgb("2c7ad8"), (len(p), 1)), 0.05, 6, 0.25


# --- pieces

def keg(t, foot, axis, r, high):
    k = len(t.parts)
    red_keg(t, foot, axis, r, high)
    for part in t.parts[k:]:
        if part.stuff is m.paintwork:
            part.stuff = bright_red


def table(t, x0, x1, y, front=-2.6, planks=3, stuff=m.wood, legs=None):
    for k in range(planks):
        t.beam((x0, y - 0.55, front - 1 - k * 2.1), (x1, y - 0.55, front - 1 - k * 2.1), 1.1, 2.0, stuff)
    back = front - planks * 2.1 + 0.8
    for x in legs or (x0 + 1.4, x1 - 1.4):
        for z in (front - 0.9, back):
            t.beam((x, 0, z), (x, y - 1.1, z), 1.3, 1.3, m.oak, (1, 0, 0))
        t.beam((x, 2.2, front - 0.9), (x, 2.2, back), 0.8, 0.8, m.oak)


def ingot(t, x, y, z, w, stuff, high=2.0, deep=3.2, tone=None):
    t.slab([(x - w / 2, y), (x + w / 2, y), (x + w / 2 - 0.7, y + high), (x - w / 2 + 0.7, y + high)], z - deep, z, stuff, 0.25, tone=tone)


def chain(t, a, b, r=0.62):
    a, b = np.asarray(a, float), np.asarray(b, float)
    n = max(2, int(np.linalg.norm(b - a) / (r * 1.45)))
    d = frame(b - a)
    for k in range(n + 1):
        t.ring(a + (b - a) * k / n, d[:, 2] if k % 2 else d[:, 1] * 0.6 + d[:, 2] * 0.4, r, 0.22, m.iron, steps=10)


def coals(t, x, y, z, wide, deep, high, n=60, hot=0):
    """A heap of black coals; hot: every how-manieth still glimmers."""
    for k in range(n):
        a, d = k * 2.4, np.sqrt((k + 0.5) / n)
        at = (x + np.cos(a) * d * wide, y + (1 - d * d) * high, z + np.sin(a) * d * deep)
        glow = hot and k % hot == 0
        t.rock(at, t.rng.uniform(0.9, 1.4), m.ember if glow else coal, faces=9, tone=0.8 if glow else None)


def cask(t, at, r, long, stuff=m.oak, head=m.pale, hoop=m.brass):
    """Barrel lying with its head towards the eye; at: middle of the head."""
    f = np.asarray(at, float)
    z = np.array([0, 0, -1.0])
    t.turned(f + z * 0.5, z, [(0, r * 0.90), (long * 0.25, r), (long * 0.7, r), (long, r * 0.9)], stuff)
    t.rod(f + z * 0.7, f + z * 0.3, r * 0.86, m.soot)
    for k in range(5):
        x = (k - 2) * r * 0.35
        h = np.sqrt(max((r * 0.84) ** 2 - x * x, 0.1))
        t.beam(f + [x, -h, -0.35], f + [x, h, -0.35], r * 0.33, 0.5, stuff if stuff is green_paint else head, (1, 0, 0), 0.08)
    t.ring(f, z, r * 0.90, 0.42, stuff, steps=30)
    t.ring(f + z * 1.0, z, r * 0.95, 0.46, hoop, steps=30)
    t.ring(f + z * long * 0.35, z, r * 1.01, 0.46, hoop, steps=30)
    # tap
    t.rod(f + [0, -r * 0.45, -0.3], f + [0, -r * 0.45, 1.4], 0.42, m.brass)
    t.rod(f + [0, -r * 0.45, 1.2], f + [0, -r * 0.45 - 0.9, 1.3], 0.36, m.brass)
    t.rod(f + [-0.7, -r * 0.45 + 0.75, 0.9], f + [0.7, -r * 0.45 + 0.75, 0.9], 0.28, m.brass)


def mug(t, at, r=0.95, stuff=m.oak):
    at = np.asarray(at, float)
    t.rod(at, at + [0, r * 2.1, 0], r, stuff)
    t.rod(at + [0, r * 1.55, 0], at + [0, r * 1.85, 0], r * 1.08, m.iron)
    t.ball(at + [0, r * 2.2, 0], r * 0.88, cream, 1.15)
    t.string([at + [r * 0.9, r * 1.6, 0], at + [r * 1.7, r * 1.4, 0], at + [r * 1.7, r * 0.6, 0], at + [r * 0.9, r * 0.4, 0]], 0.2, stuff)


def hammer(t, top, long, head, stuff=m.iron, handle=m.pale):
    """Hangs with its head down."""
    top = np.asarray(top, float)
    t.rod(top, top - UP * long, 0.42, handle)
    t.block(top - UP * long, head, stuff, bevel=0.25)


def pipe(t, a, b, r):
    """Open copper tube, its mouth at a."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    d = unit(b - a)
    t.rod(a, b, r, m.copper, cut=[Cone(a - d, a + d * 2.5, r * 0.72, r * 0.72)])
    t.rod(a + d * 2.0, a + d * 2.4, r * 0.8, m.soot)


def over(back, front):
    a, b = front[..., 3:], back[..., 3:]
    whole = a + b * (1 - a)
    return np.concatenate([(front[..., :3] * a + back[..., :3] * b * (1 - a)) / np.maximum(whole, 1e-3), whole], 2).astype(np.float32)


# --- fire and metal

def smelter(rng):
    """Vault of sooty fire bricks with a bed of coals, a chimney of masonry, iron bars beside it."""
    t = Model(61)
    shell(t, rock_of("6a3a34"))
    wall(t, -16, 16, 0, 26, -10.5, 2.3, 4.6, firebrick)
    wall(t, -13.4, 13.4, 0, 4.2, -3.0, 2.1, 4.6)
    for k in range(4):
        t.block((-9.9 + k * 6.6, 4.5, -4.0), (6.4, 1.0, 2.6), m.stone, bevel=0.35)
    t.block((0, 3.8, -8), (27, 1, 7), m.soot)
    coals(t, 0, 4.4, -6.6, 11.5, 3.2, 1.7, 90, 11)
    for x in (-12.6, 12.6):  # irons that hold the vault
        t.beam((x, 0, -4.0), (x, 17, -4.0), 1.5, 1.0, m.iron, (1, 0, 0))
        t.rivets([(x, y, -3.4) for y in range(2, 17, 3)], 0.36)
    t.beam((-13, 16.4, -4.0), (13, 16.4, -4.0), 1.7, 1.1, black_iron)
    t.rivets([(x, 16.4, -3.3) for x in np.linspace(-11, 11, 8)], 0.4)
    t.lamp((0, 8, -3), FIRE, 11, 0.55)
    o = Model(62)
    wall(o, -4.0, 4.8, 18, 31.6, -5.0, 2.2, 3.4, m.stone, 5.0)
    for k in range(3):
        o.block((-3.3 + k * 3.7, 32.6, -7.0), (3.6, 2.0, 7.0), m.stone, bevel=0.4, tone=1.15)
    f = Model(63)
    for j, row in enumerate([(19.6, 23.4), (21.4,)]):
        for x in row:
            ingot(f, x, j * 2.1, -2.4, 3.9, m.iron, tone=0.95)
        ingot(f, 26.2, 0, -5.6, 2.8, m.iron)
    return over(over(show(o, rng, 0), show(t, rng, 27, 22)), show(f, rng, 0))


def copper_smelter(rng):
    """Riveted dome of copper with a wide mouth, a copper chimney, green ore on one side, bars on the other."""
    t = Model(71)
    shell(t, rock_of("4c5a54"))
    wall(t, -14.5, 14.5, 0, 4.2, -2.2, 2.1, 4.8)
    c = np.array([0.8, 3.2, -10.0])
    mouth = [Cone((0.4, 6.0, -12), (0.4, 6.0, 4), 7.4, 7.4)]
    t.turned(c, UP, [(0, 11.8), (3, 12.4), (8, 12.2), (11, 11.2), (14, 9.0), (16.4, 6.0), (17.8, 3.4), (18.4, 2.6), (24, 2.6)], verdigris, mouth, 1.0)
    t.rod(c + UP * 9.6, c + UP * 11.4, 12.35, m.copper, 11.6, mouth, 1.0)
    for k in range(34):
        a = k * np.pi / 17
        t.rivets([c + [np.cos(a) * 12.2, 10.4, np.sin(a) * 12.2]], 0.42, m.brass)
    for a in np.radians([50, 130]):
        for k in range(5):
            q = [(12.1, 1.2), (12.4, 3.4), (12.5, 5.6), (12.3, 7.8), (9.8, 13.6)][k]
            t.rivets([c + [np.cos(a) * q[0], q[1], np.sin(a) * q[0]]], 0.38, m.brass)
    t.ring((0.4, 6.0, 0.2), (0, 0, 1), 7.6, 0.75, m.copper, -112, 112, 36)
    t.block((0, 5, -11), (22, 16, 1), m.soot)
    coals(t, 0, 4.2, -5.4, 8.5, 3.6, 1.8, 70, 13)
    t.lamp((0, 8, -2), FIRE, 9, 0.5)
    o = Model(72)
    o.turned((1.0, 16, -7), UP, [(0, 3.4), (3.4, 2.5), (15.6, 2.3)], verdigris)
    o.turned((1.0, 31.4, -7), UP, [(0, 2.4), (0.6, 3.2), (2.4, 3.4)], m.copper, tone=1.0)
    for y in (20.6, 26.2):
        o.rod((1.0, y, -7), (1.0, y + 1.1, -7), 2.8, m.brass)
    f = Model(73)
    for x, y, z, r in [(-24.0, 1.7, -3.4, 2.1), (-20.2, 1.5, -2.8, 1.9), (-22.2, 1.3, -1.6, 1.6), (-22.4, 4.3, -3.4, 1.8), (-25.6, 1.0, -1.8, 1.2)]:
        f.rock((x, y, z), r, malachite, faces=16, rough=0.22)
    for j, row in enumerate([(19.8, 23.9), (21.8,)]):
        for x in row:
            ingot(f, x, j * 2.1, -2.4, 4.0, m.copper, tone=1.15)
    return over(over(show(o, rng, 0), show(t, rng, 27, 22)), show(f, rng, 0))


def steelworks(rng):
    """Round furnace of bricks with iron bands. Steel runs over a gutter into a trough; a ladle hangs from a chain."""
    t = Model(81)
    shell(t, rock_of("40608e"))
    c = np.array([-9.2, 0, -9.0])
    rows, high = 9, 1.86
    radius = lambda y: 8.4 - 2.9 * (y / 17.5) ** 0.8
    for j in range(rows):
        y = (j + 0.5) * high
        r = radius(y)
        n = 18
        for k in range(n):
            a = (k + 0.5 * (j % 2)) * 2 * np.pi / n
            way = np.array([np.cos(a), 0, np.sin(a)])
            if way[2] < -0.4 or (j < 3 and np.cos(a - np.pi / 2) > 0.93):
                continue
            t.block(c + way * (r - 1.1) + UP * y, (2 * np.pi * r / n - 0.18, high - 0.16, 2.4), blue_brick if (j * 5 + k) % 6 else slate, frame(np.cross(UP, way)), 0.28)
    t.rod(c, c + UP * 15.8, 6.6, m.soot, 4.0)
    for y in (6.2, 12.6):
        t.rod(c + UP * y, c + UP * (y + 1.4), radius(y) + 0.45, m.iron, radius(y + 1.4) + 0.45)
        for k in range(16):
            a = k * np.pi / 8
            r = radius(y + 0.7) + 0.5
            t.rivets([c + [np.cos(a) * r, y + 0.7, np.sin(a) * r]], 0.36)
    t.rod(c + UP * 16.6, c + UP * 17.9, 6.3, m.stone, 6.1, cut=[Cone(c + UP * 16, c + UP * 19, 4.4, 4.4)])
    t.rod(c + UP * 16.0, c + UP * 17.0, 4.3, m.ember, tone=0.9)
    door = c + [0, 0, 7.0]
    for k in range(14):
        q = t.rng.uniform(-1, 1, 2)
        t.rock(door + [q[0] * 1.7, 0.9 + abs(q[1]) * 1.6, -0.8], 1.0, m.ember, faces=9, tone=1.0)
    t.beam(door + [-3.0, 5.9, 0.9], door + [3.0, 5.9, 0.9], 1.0, 1.0, m.iron)
    t.lamp(door + [0, 2.6, 2.4], FIRE, 6.5, 1.3)
    # gutter and running steel
    t.beam((-4.4, 9.4, -4.4), (0.6, 8.0, -4.4), 0.7, 2.6, m.iron)
    for z in (-3.2, -5.6):
        t.beam((-4.4, 10.0, z), (0.6, 8.6, z), 1.4, 0.45, m.iron)
    t.string([(-4.4, 10.0, -4.4), (0.4, 8.7, -4.4), (1.1, 7.6, -4.4), (1.3, 4.4, -4.4)], 0.75, white_hot)
    # trough
    for z in (-1.9, -6.6):
        t.slab([(0.2, 4.4), (13.6, 4.4), (12.4, 0.8), (1.4, 0.8)], z - 0.5, z + 0.5, black_iron, 0.25, tone=1.2)
    for x0, x1 in ((0.2, 1.4), (13.6, 12.4)):
        t.beam((x0, 4.4, -4.2), (x1, 0.8, -4.2), 0.9, 5.0, black_iron, (1, 0, 0), tone=1.2)
    t.block((6.9, 4.5, -4.2), (12.4, 1.0, 4.4), white_hot, bevel=0.4, tone=1.0)
    for k in range(9):
        t.ball((1.6 + k * 1.3, 5.0, -3.4 - k % 3), 0.8 + 0.2 * (k % 2), white_hot, 1.0)
    t.lamp((7, 7.6, -3.0), (1.0, 0.80, 0.42), 9.0, 1.7)
    # hoist with a ladle
    t.beam((-1.5, 24.4, -8), (18, 24.4, -8), 1.6, 1.4, black_iron, tone=1.2)
    chain(t, (9.4, 23.4, -8), (9.4, 18.6, -8))
    t.ring((9.4, 14.6, -8), (0, 0, 1), 3.4, 0.35, m.iron, -90, 90, 14)
    t.turned((9.4, 10.6, -8), UP, [(0, 2.3), (0.6, 2.7), (4.4, 3.3), (4.9, 3.6)], black_iron, [Cone((9.4, 14.6, -8), (9.4, 17, -8), 2.9, 3.1)], 1.15)
    t.rod((9.4, 14.0, -8), (9.4, 14.7, -8), 2.8, white_hot, tone=1.0)
    # finished bars
    for j in range(3):
        for k in range(3 - j):
            t.block((15.9 + k * 1.9 + j * 0.95, 0.85 + j * 1.55, -4.6), (1.7, 1.45, 6.0), m.steel, bevel=0.2, tone=0.72)
    return show(t, rng)


def coppersmith(rng):
    """Coils of pipe on the wall, a bench with a bent pipe, pipes in a heap, a kettle."""
    t = Model(91)
    shell(t, rock_of("1f6468"))
    for x, y, r in ((-12.2, 19.0, 4.7), (-2.6, 21.8, 3.9)):
        for k in range(4):
            if r - k * 1.15 > 0.6:
                t.ring((x, y, BACK + 2.8), (0, 0, 1), r - k * 1.15, 0.6, shiny, steps=34)
        t.rod((x, y + r + 0.2, BACK + 1.5), (x, y + r + 0.4, BACK + 4.4), 0.35, m.iron)
    table(t, -18.6, -2.2, 8.4)
    # pipe bent around a block
    t.string([(-17.6, 9.4, -4.0), (-12.0, 9.4, -4.0)] + [(-12.0 + 3.0 * np.sin(a), 12.4 - 3.0 * np.cos(a), -4.0) for a in np.linspace(0.25, 1.9, 8)] + [(-10.2, 16.6, -4.0)], 0.95, shiny)
    t.block((-13.4, 11.2, -4.4), (2.4, 2.0, 2.0), m.oak, bevel=0.25)
    t.rod((-6.4, 8.8, -3.0), (-3.0, 8.8, -4.6), 0.36, m.pale)
    t.block((-6.7, 9.0, -2.9), (1.4, 1.2, 2.4), m.iron, bevel=0.2)
    t.rod((-5.6, 8.4, -6.4), (-5.6, 9.2, -6.4), 1.7, m.brass)
    # sheet under the bench, rolled up
    t.rod((-15.6, 1.9, -4.2), (-6.2, 1.9, -4.2), 1.8, shiny, cut=[Cone((-16, 1.9, -4.2), (-13, 1.9, -4.2), 1.35, 1.35)])
    t.rod((-15.4, 1.9, -4.2), (-6.4, 1.9, -4.2), 0.9, shiny, tone=0.8)
    # heap of pipes, mouths to the front
    for j in range(3):
        for k in range(3 - j):
            pipe(t, (10.4 + k * 3.9 + j * 1.95, 1.9 + j * 3.3, -2.0), (10.4 + k * 3.9 + j * 1.95, 1.9 + j * 3.3, -11), 1.85)
    # kettle on a hook, bends beside it
    k = np.array([7.4, 14.6, BACK + 5])
    t.turned(k, UP, [(0, 1.8), (0.8, 2.9), (2.6, 3.2), (4.0, 2.5), (4.8, 1.3), (5.2, 0.5)], shiny, tone=1.1)
    t.ball(k + UP * 5.5, 0.6, m.brass)
    t.rod(k + [2.6, 2.0, 0.6], k + [5.0, 4.2, 1.0], 0.75, shiny, 0.45)
    t.ring(k + UP * 4.4, (0, 0, 1), 2.6, 0.32, m.brass, -80, 80, 14)
    t.rod(k + UP * 7.2 - [0, 0, 3], k + UP * 7.2 + [0, 0, 1], 0.4, m.iron)
    for d in (0.0, 2.6):
        p = np.array([14.4 + d, 20.2 - d * 0.6, BACK + 3.2])
        t.string([p, p - UP * 2.6, p + [0.8, -3.7, 0], p + [1.6, -4.8, 0], p + [1.6, -7.0, 0]], 0.62, shiny)
    return show(t, rng)


# --- wood and stone

def sawmill(rng):
    """Bench with a blade as tall as a dwarf, a log half cut, boards and logs, sawdust everywhere."""
    t = Model(101)
    shell(t, rock_of("7a6248"))
    for k in range(13):
        t.beam((-25 + k * 4.1, 0, BACK + 1.6), (-25 + k * 4.1, 30, BACK + 1.6), 3.9, 0.8, yellow_board, (1, 0, 0), 0.2, 0.86 + 0.07 * (k * 5 % 4))
    table(t, -19.4, 1.8, 8.2, -1.8, 1, legs=(-18, 0.2))
    table(t, -19.4, 1.8, 8.2, -7.4, 1, legs=(-18, 0.2))
    c = np.array([-5.4, 9.4, -5.6])
    t.rod(c + [0, 0, -0.22], c + [0, 0, 0.22], 7.0, m.steel, tone=1.05)
    for k in range(22):
        a = k * 2 * np.pi / 22
        way, side = np.array([np.cos(a), np.sin(a), 0]), np.array([-np.sin(a), np.cos(a), 0])
        t.beam(c + way * 6.7 - side * 0.3, c + way * 8.1 + side * 0.5, 1.15, 0.4, m.steel, (0, 0, 1), 0.08, 1.15)
    t.rod(c + [0, 0, 0.1], c + [0, 0, 1.0], 3.0, bright_red, tone=1.1)
    t.rod(c + [0, 0, 0.5], c + [0, 0, 1.6], 1.0, m.brass)
    # log on its way into the blade
    t.rod((-19.0, 10.4, -5.2), (-10.4, 10.4, -5.2), 2.3, m.oak, tone=1.05)
    t.rod((-10.5, 10.4, -5.2), (-10.3, 10.4, -5.2), 2.05, m.pale)
    for x in (-17, -13):
        t.block((x, 8.5, -3.0), (1.6, 1.2, 1.6), m.oak, bevel=0.2)
    # sawdust
    t.turned((-5.8, 0, -4.0), UP, [(0, 5.2), (0.7, 4.0), (1.7, 2.0), (2.6, 0.3)], sawdust, tone=1.05)
    for k in range(16):
        t.ball((-6 + t.rng.normal(0, 4.4), 0.15, -1.4 - t.rng.random() * 2), t.rng.uniform(0.2, 0.45), sawdust)
    # boards
    for k in range(5):
        dx = t.rng.uniform(-0.5, 0.5)
        t.beam((6.4 + dx, 0.75 + k * 1.15, -9.6), (19.6 + dx, 0.75 + k * 1.15, -9.6), 0.95, 4.6, m.pale)
    # logs in front of them
    for x, y in ((12.4, 1.9), (16.4, 1.9), (14.4, 5.2)):
        t.rod((x, y, -6.6), (x, y, -1.8), 1.95, m.oak, tone=1.1)
        t.rod((x, y, -1.9), (x, y, -1.7), 1.7, m.pale, tone=1.1)
        t.rod((x, y, -1.8), (x, y, -1.62), 0.9, m.wood, tone=1.1)
    # bow saw and axe on the wall
    z = BACK + 3.4
    t.rod((1.0, 20.4, z), (9.8, 21.6, z), 0.45, m.pale)
    for x, y in ((1.2, 20.4), (9.6, 21.6)):
        t.beam((x + 0.3, y + 1.8, z), (x - 0.3 + 0.8, y - 3.2, z), 0.9, 0.7, m.wood, (1, 0, 0))
    t.beam((1.6, 17.6, z), (10.0, 18.8, z), 0.75, 0.2, m.steel, tone=1.25)
    t.rod((16.2, 20.4, z), (16.2, 11.8, z), 0.45, m.pale)
    t.slab([(16.0, 19.9), (16.0, 17.9), (13.4, 16.9), (13.0, 18.9), (13.4, 20.7)], z - 0.4, z + 0.5, m.steel, 0.35, tone=1.2)
    return show(t, rng)


def quarry(rng):
    """Steps of pale rock split by wedges, a crane with a block, broken stone on a pallet."""
    t = Model(111)
    shell(t, rock_of("8c98a4"))
    for x0, x1, y0, y1, z in [(-22, -10.4, 0, 9.4, -3.0), (-22, -10.8, 9.5, 17.6, -5.0), (-10.2, -0.6, 0, 6.6, -2.6), (-10.4, -1.4, 6.7, 11.8, -5.6), (-22, -13.6, 17.7, 23.0, -8.0)]:
        t.block(((x0 + x1) / 2, (y0 + y1) / 2, z - 4.5), (x1 - x0, y1 - y0, 9.0), chalk, bevel=0.6, tone=t.rng.uniform(1.0, 1.15))
    # wedges and the cracks they drive
    for x, y, z, long in [(-15.0, 17.6, -6.8, 5.6), (-12.4, 17.6, -6.8, 0), (-17.4, 17.6, -6.8, 0), (-5.8, 11.8, -7.2, 4.4), (-3.4, 11.8, -7.2, 0), (-8.2, 11.8, -7.2, 0)]:
        t.beam((x, y - 0.7, z), (x, y + 1.7, z), 0.95, 0.8, m.iron, (1, 0, 0), tone=1.2)
        t.rod((x, y + 1.5, z), (x, y + 2.0, z), 0.8, m.iron, tone=1.3)
        if long:
            way = [(x, y, 0)]
            while way[-1][1] > y - long:
                way.append((way[-1][0] + t.rng.uniform(-0.5, 0.5), way[-1][1] - 1.1, 0))
            for a, b in zip(way, way[1:]):
                face = z + 1.86 if x < -10 else z + 1.66
                t.beam((a[0], a[1], face), (b[0], b[1], face), 0.42, 0.3, m.soot, (1, 0, 0), 0.05)
    # crane
    t.beam((17.6, 0, -9), (15.0, 23.4, -9), 1.5, 1.5, m.wood, (1, 0, 0))
    t.beam((17.4, 17.4, -9), (4.0, 23.6, -9), 1.4, 1.4, m.wood)
    t.beam((16.4, 10.4, -9), (10.2, 20.6, -9), 1.0, 1.0, m.oak)
    t.rod((5.4, 22.2, -9.8), (5.4, 22.2, -8.2), 1.5, m.iron)
    t.rod((5.4, 22.2, -8.3), (5.4, 22.2, -8.0), 0.6, m.brass)
    t.string([(6.6, 22.4, -9), (6.7, 15.6, -9)], 0.34)
    t.string([(6.7, 15.8, -9), (4.6, 13.4, -8)], 0.3)
    t.string([(6.7, 15.8, -9), (8.8, 13.4, -8)], 0.3)
    t.block((6.7, 11.4, -9), (5.4, 4.2, 4.4), chalk, bevel=0.35, tone=1.15)
    for x in (4.9, 8.5):
        t.block((x, 11.4, -9), (0.6, 4.5, 4.7), m.rope, bevel=0.15)
    # pallet with broken stone
    for k in range(4):
        t.beam((6.6 + k * 3.6, 0.1, -1.8), (6.6 + k * 3.6, 0.1, -6.8), 1.2, 1.0, m.oak)
    for k in range(3):
        t.beam((5.2, 1.4, -2.4 - k * 1.9), (19.0, 1.4, -2.4 - k * 1.9), 0.7, 1.7, m.wood)
    for k in range(34):
        a, d = k * 2.4, np.sqrt((k + 0.5) / 34)
        t.rock((12.2 + np.cos(a) * d * 5.6, 2.5 + (1 - d) * 4.2, -4.4 + np.sin(a) * d * 2.0), t.rng.uniform(1.0, 1.7), chalk, faces=12, rough=0.24, tone=t.rng.uniform(0.9, 1.2))
    return show(t, rng)


def stonecutter(rng):
    """A boulder that turns into a block, a rune stone, finished blocks and hammers on the wall."""
    t = Model(121)
    shell(t, rock_of("4a5068"))
    for x in (-17.0, -7.6):
        t.block((x, 1.2, -5.0), (2.2, 2.4, 6.4), m.oak, bevel=0.3)
    t.beam((-19.2, 3.1, -5.0), (-5.4, 3.1, -5.0), 1.4, 7.2, m.wood)
    t.rock((-13.6, 9.0, -5.6), 5.8, m.stone, faces=30, rough=0.16, tone=1.15)
    t.block((-9.0, 7.8, -4.8), (6.2, 7.8, 5.6), limestone, bevel=0.35, tone=1.1)
    # chisel and mallet
    t.rod((-12.8, 13.2, -2.6), (-10.6, 16.6, -1.8), 0.45, m.steel, tone=1.2)
    t.rod((-10.6, 16.6, -1.8), (-10.3, 17.1, -1.7), 0.75, m.steel, tone=1.2)
    for k in range(18):
        t.rock((-11 + t.rng.normal(0, 4.6), 0.35, -1.0 - t.rng.random() * 1.6), t.rng.uniform(0.35, 0.8), limestone, faces=8, rough=0.3)
    # rune stone as high as the room, right of where the dwarf stands
    t.slab([(8.4, 0), (17.8, 0), (17.8, 12.6), (16.2, 16.0), (13.1, 17.4), (10.0, 16.0), (8.4, 12.6)], -11.0, -8.0, slate, 0.5, tone=1.1)
    for a, b, c, d in [(10.4, 13.6, 10.4, 8.8), (10.4, 13.6, 12.2, 12.0), (12.2, 12.0, 10.4, 10.6), (14.2, 13.8, 14.2, 8.8), (14.2, 11.4, 16.2, 13.4), (14.2, 11.4, 16.2, 9.2),
                       (10.2, 7.4, 12.0, 4.6), (12.0, 4.6, 12.0, 7.4), (14.4, 7.4, 14.4, 4.4), (13.4, 6.4, 16.0, 7.2)]:
        t.beam((a, b, -7.9), (c, d, -7.9), 0.95, 0.5, rune, (0, 0, 1), 0.05, 1.0)
    t.lamp((13.1, 10.0, -1.5), (0.16, 0.60, 1.0), 10.0, 0.8)
    # finished blocks
    for x, y, z in ((-0.6, 2.0, -9.4), (4.0, 2.0, -9.0), (1.8, 6.0, -9.2), (17.0, 1.9, -3.6)):
        t.block((x, y, z), (4.4, 3.8, 4.4), limestone, bevel=0.32, tone=t.rng.uniform(1.0, 1.2))
    # rack
    z = BACK + 3.6
    t.beam((-3.6, 23.4, z - 1), (9.4, 22.1, z - 1), 1.4, 0.9, m.wood)
    for x, long, head, stuff in ((-1.8, 5.2, (3.0, 2.0, 1.8), m.iron), (2.6, 5.8, (3.4, 2.6, 2.4), m.oak), (6.6, 4.6, (2.6, 1.6, 1.5), m.steel)):
        hammer(t, (x, 23.0, z + 0.4), long, head, stuff)
    return show(t, rng)


def workshop(rng):
    """Gears that mesh on the wall, a drawing, a bench with a vice and a half-built machine."""
    t = Model(131)
    shell(t, rock_of("5a4a80"))
    z = BACK + 3.6
    t.gear((-11.6, 19.2, z), (0.08, 0, 1), 5.4, 1.4, gold, 16, 5)
    t.gear((-2.0, 21.8, z), (0.08, 0, 1), 3.3, 1.2, m.steel, 11, 4, 0.2)
    t.gear((-4.4, 15.2, z + 0.2), (0.08, 0, 1), 2.5, 1.2, m.copper, 9, 3, 0.1)
    # drawing
    t.block((8.0, 19.2, BACK + 2.2), (8.6, 7.0, 0.3), paper, bevel=0.1, tone=1.15)
    t.ring((7.0, 19.4, BACK + 2.4), (0, 0, 1), 1.9, 0.17, cream, steps=20)
    t.ring((7.0, 19.4, BACK + 2.4), (0, 0, 1), 0.7, 0.15, cream, steps=12)
    for a, b in [((10.0, 21.4), (10.0, 17.4)), ((9.4, 21.4), (11.6, 21.4)), ((9.4, 17.4), (11.6, 17.4)), ((4.6, 17.0), (9.0, 17.0))]:
        t.beam((*a, BACK + 2.4), (*b, BACK + 2.4), 0.28, 0.12, cream, (0, 0, 1), 0.03)
    t.rod((3.4, 22.8, BACK + 2.4), (12.6, 22.8, BACK + 2.4), 0.45, m.pale)
    # wrenches
    for x, s in ((14.6, 1.0), (17.2, 0.8)):
        t.beam((x, 19.4 - x * 0.05, z), (x, 19.4 - 6 * s, z), 0.8 * s, 0.4, m.steel, (1, 0, 0), tone=1.2)
        t.ring((x, 19.0 - 6.4 * s, z), (0, 0, 1), 0.95 * s, 0.36, m.steel, steps=14)
    # bench
    table(t, -19.2, 19.2, 8.4, legs=(-17.4, 17.4))
    # machine: a frame with gears, spring and a crank
    t.block((-13.4, 9.0, -4.6), (9.4, 1.1, 4.6), m.oak, bevel=0.2)
    for x in (-17.0, -9.8):
        t.beam((x, 9.2, -5.2), (x, 14.0, -5.2), 1.0, 1.0, m.brass, (1, 0, 0))
    t.rod((-18.2, 12.6, -5.2), (-8.0, 12.6, -5.2), 0.4, m.steel)
    t.gear((-13.4, 12.6, -4.4), (0.25, 0, 1), 2.6, 0.9, gold, 12, 4)
    t.gear((-9.0, 11.6, -3.4), (0.25, 0, 1), 1.6, 0.8, m.steel, 9, 3)
    t.crank((-8.0, 12.6, -5.2), (-7.2, 15.0, -4.8), (0, 0, 2.0))
    # vice
    t.block((10.6, 9.4, -3.8), (2.6, 1.8, 3.0), black_iron, bevel=0.25, tone=1.3)
    for x in (9.4, 12.6):
        t.block((x, 11.4, -3.6), (1.2, 2.8, 3.2), m.iron, bevel=0.2, tone=1.15)
    t.rod((13.0, 10.8, -3.6), (16.4, 10.8, -3.6), 0.5, m.steel)
    t.rod((16.0, 9.4, -3.2), (16.0, 12.4, -4.0), 0.32, m.steel)
    t.gear((11.0, 13.4, -3.6), (0.1, 0, 1), 1.7, 0.7, gold, 9, 3)
    # under the bench: red box with tools, a crate with springs and rods
    t.block((-11.6, 2.2, -3.6), (7.6, 3.8, 4.0), m.paintwork, bevel=0.3, tone=1.05)
    t.string([(-14, 4.1, -3.6), (-13.6, 5.4, -3.6), (-9.6, 5.4, -3.6), (-9.2, 4.1, -3.6)], 0.36, m.iron)
    t.block((-11.6, 3.0, -1.5), (1.4, 1.3, 0.3), m.brass, bevel=0.1)
    for k in range(3):
        t.beam((7.4, 0.9 + k * 1.5, -2.2), (15.4, 0.9 + k * 1.5, -2.2), 1.3, 0.6, m.wood)
    for x in (7.8, 15.0):
        t.beam((x, 0, -1.8), (x, 4.6, -1.8), 1.0, 0.5, m.oak, (1, 0, 0))
    for k in range(5):
        x = 8.6 + k * 1.5
        t.rod((x, 2, -3.6), (x + t.rng.uniform(-0.5, 0.5), 5.8 + t.rng.uniform(-0.8, 0.8), -4), 0.42, (m.steel, m.copper, m.brass)[k % 3])
    return show(t, rng)


# --- kettles and barrels

def brewery(rng):
    """Copper still with a swan's neck, three casks with taps, mugs on a shelf, hops above."""
    t = Model(141)
    shell(t, rock_of("6a6a48"))
    c = np.array([-11.4, 0, -7.0])
    for j in range(2):
        for k in range(16):
            a = (k + 0.5 * j) * np.pi / 8
            way = np.array([np.cos(a), 0, np.sin(a)])
            if j == 0 and way[2] > 0.93:
                continue
            t.block(c + way * 5.4 + UP * (1.1 + j * 2.1), (2.25, 2.0, 2.2), m.brick, frame(np.cross(UP, way)), 0.3)
    t.rod(c, c + UP * 4.1, 4.8, m.soot)
    for k in range(6):
        t.rock(c + [k * 0.7 - 1.8, 0.7, 4.6], 0.7, m.ember if k % 2 else m.soot, faces=9, tone=0.8)
    body = [(0, 4.6), (0.8, 6.0), (2.6, 6.9), (4.6, 6.9), (6.6, 6.0), (8.2, 4.0), (9.0, 2.5), (11.0, 1.9)]
    b = c + UP * 4.2
    t.turned(b, UP, body, m.copper)
    t.rod(b + UP * 3.2, b + UP * 4.2, 7.15, m.brass, tone=0.9)
    for k in range(20):
        a = k * np.pi / 10
        t.rivets([b + [np.cos(a) * 7.1, 3.7, np.sin(a) * 7.1]], 0.36, m.brass)
    top = b + UP * 11
    t.rod(top - UP * 0.6, top + UP * 0.6, 2.4, m.brass)
    neck = [top, top + UP * 1.6] + [top + [2.6 - 2.6 * np.cos(a), 1.6 + 2.6 * np.sin(a), 0] for a in np.linspace(0.3, 1.45, 5)] + [top + [7.6, 3.0, 1.0], top + [9.0, 1.8, 1.4], top + [9.4, -0.6, 1.6]]
    t.string(neck, 1.25, m.copper)
    # worm in its tub
    w = np.array([-1.8, 0, -5.2])
    for k in range(4):
        t.ring(w + UP * (8.0 + k * 1.7), UP, 1.9, 0.5, m.copper, steps=20)
    barrel(t, w, 2.9, 7.0)
    t.rod(w + UP * 5.8, w + UP * 6.5, 2.4, glaze)
    # casks
    for x in (6.0, 14.2):
        t.beam((x - 3.2, 0.5, -4), (x + 3.2, 0.5, -4), 1.0, 2.0, m.oak)
    for x, y in ((6.0, 4.8), (14.4, 4.8), (10.2, 11.8)):
        cask(t, (x, y, -3.0), 4.0, 8.0, green_paint)
    # mugs above
    t.beam((1.6, 18.8, BACK + 3.2), (17.4, 18.8, BACK + 3.2), 0.9, 3.0, m.wood)
    for x in (3.4, 6.6, 14.6):
        mug(t, (x, 19.2, BACK + 3.6), 1.15)
    # hops
    a, b2 = np.array([-7, 26.4, BACK + 4]), np.array([12.0, 24.6, BACK + 4])
    line = [a + (b2 - a) * q - UP * 3.6 * q * (1 - q) for q in np.linspace(0, 1, 15)]
    t.string(line, 0.2)
    for k, p in enumerate(line):
        t.ball(p + [0, -0.7 - 0.5 * (k % 2), 0.4], 0.78, green, 1.1)
        t.ball(p + [0.5, -1.7 - 0.5 * (k % 2), 0.4], 0.5, green, 1.25)
    return show(t, rng)


def pitch(rng):
    """Big black kettle on chains in a frame of beams, wood below, barrels full of pitch."""
    t = Model(151)
    shell(t, rock_of("4c3a60"))
    z = -6.0
    for x in (-15.6, 6.8):
        t.beam((x, 0, z), (x, 21.4, z), 1.8, 1.8, m.wood, (1, 0, 0))
        t.beam((x, 0.6, z + 3.8), (x, 9.0, z + 0.4), 1.0, 1.0, m.oak, (1, 0, 0))
        t.ring((x, 20.6, z), UP, 1.25, 0.35, m.rope, steps=14)
        t.ring((x, 19.9, z), UP, 1.25, 0.35, m.rope, steps=14)
    t.beam((-18.6, 21.8, z), (9.6, 21.8, z), 2.0, 2.0, m.wood)
    c = np.array([-3.4, 5.6, z])
    r = 6.9
    prof = [(0, 2.0), (0.7, 3.9), (2.0, 5.6), (4.0, 6.8), (6.2, 7.1), (7.8, 6.8), (8.6, 6.7)]
    t.turned(c, UP, prof, black_iron, [Cone(c + UP * 7.6, c + UP * 10, 6.1, 6.2)], 1.35)
    t.ring(c + UP * 8.6, UP, r, 0.6, m.iron, steps=40)
    t.rod(c + UP * 7.2, c + UP * 8.0, 6.2, brew, tone=1.0)
    for k in range(7):
        a = k * 2.4
        t.ball(c + [np.cos(a) * k * 0.7, 8.0, np.sin(a) * k * 0.7], 0.8 + 0.2 * (k % 3), brew, 1.15)
    t.lamp(c + UP * 13.5, (0.72, 0.30, 1.0), 9.5, 1.7)
    for y in (3.6,):
        t.rivets([c + [np.cos(a) * 6.75, y, np.sin(a) * 6.75] for a in np.arange(20) * np.pi / 10], 0.36)
    for s in (-1, 1):
        t.ring(c + [s * 6.9, 7.0, 0], (0, 0, 1), 1.1, 0.35, m.iron, steps=16)
        chain(t, c + [s * 6.9, 8.6, 0], (c[0] + s * 5.4, 20.6, z), 0.7)
    # pitch runs down the side
    for x, l in ((-6.6, 3.2), (-5.4, 1.8), (0.4, 2.4)):
        zz = z + np.sqrt(7.2 ** 2 - (x - c[0]) ** 2)
        t.rod((x, c[1] + 8.6, zz), (x, c[1] + 8.4 - l, zz + 0.1), 0.6, brew, tone=1.0)
        t.ball((x, c[1] + 8.4 - l, zz + 0.1), 0.85, brew, 1.0)
    # wood
    for k in range(6):
        x = -8.6 + k * 2.1
        t.rod((x, 0.8 + 0.7 * (k % 2), z + 3.6), (x + 1.6 * (1 if k % 2 else -1), 0.9 + 0.6 * (k % 2), z - 2), 0.85, m.oak)
        t.rod((x, 0.8 + 0.7 * (k % 2), z + 3.55), (x, 0.8 + 0.7 * (k % 2), z + 3.75), 0.68, m.pale)
    # barrels
    for x, zz, h in ((12.0, -4.4, 7.4), (17.4, -7.4, 8.2)):
        barrel(t, (x, 0, zz), 2.7, h)
        t.rod((x, h - 1.0, zz), (x, h - 0.3, zz), 2.35, brew, tone=1.0)
    t.rod((12.0, 7.0, -4.4), (14.6, 13.6, -5.0), 0.42, m.pale)
    t.string([(10.0, 7.2, -2.4), (10.0, 4.6, -1.9)], 0.6, brew)
    # torches on the wall
    for k, x in enumerate((11.4, 13.4, 15.4)):
        t.rod((x, 13.6, BACK + 3), (x + 0.4, 18.4, BACK + 3), 0.42, m.pale)
        t.rod((x + 0.35, 17.8, BACK + 3), (x + 0.55, 20.4, BACK + 3), 0.85, m.pitch, 0.7, tone=2.2)
    return show(t, rng)


def powder(rng):
    """A millstone that runs in a dish, sulphur in a heap, charcoal, and red kegs."""
    t = Model(161)
    shell(t, rock_of("50545e"))
    c = np.array([-4.6, 0, -7.0])
    t.turned(c, UP, [(0, 8.2), (0.5, 8.6), (3.4, 8.6), (3.9, 8.3)], m.stone, [Cone(c + UP * 2.9, c + UP * 6, 7.0, 7.4)], 1.1)
    t.rod(c + UP * 2.4, c + UP * 3.1, 7.2, m.soot, tone=3.0)
    way = unit((0.35, 0, 1))
    w = c + [-1.8, 8.6, 1.6]
    t.turned(w - way * 1.6, way, [(0, 5.5), (0.4, 5.9), (2.8, 5.9), (3.2, 5.5)], limestone, [Cone(w - way * 4, w + way * 4, 1.1, 1.1)], 1.1, sharp=True)
    f = frame(way)
    for k in range(8):
        a = k * np.pi / 4 + 0.2
        d = f[:, 1] * np.cos(a) + f[:, 2] * np.sin(a)
        t.beam(w + way * 1.62 + d * 1.9, w + way * 1.62 + d * 5.2, 0.35, 0.2, m.soot, way, 0.05, 2.0)
    t.rod(w - way * 4.4, w + way * 3.0, 0.95, m.oak, tone=1.1)
    t.rod(w + way * 2.2, w + way * 2.8, 1.5, m.iron)
    # upright shaft with a long handle
    t.beam(c + [2.6, 3, -2], c + [2.6, 22, -2], 1.6, 1.6, m.wood, (1, 0, 0))
    t.beam(w - way * 4, c + [3.2, 9.4, -2.0], 1.2, 1.2, m.oak)
    t.rod(c + [2.6, 15.4, -1.4], c + [12.6, 16.6, 1.0], 0.62, m.pale)
    t.rod(c + [2.6, 14.6, -2], c + [2.6, 16.4, -2], 1.3, m.iron)
    # sulphur, charcoal
    t.turned((-16.6, 0, -3.8), UP, [(0, 4.4), (1.2, 3.4), (2.8, 1.8), (4.0, 0.4)], sulphur)
    for k in range(40):
        a, d = k * 2.4, np.sqrt((k + 0.5) / 40)
        t.rock((-16.6 + np.cos(a) * d * 4.4, 0.4 + 3.9 * (1 - d), -3.6 + np.sin(a) * d * 3.0), t.rng.uniform(0.45, 0.9), sulphur, faces=9, rough=0.25, tone=t.rng.uniform(0.9, 1.15))
    t.rod((-15.0, 3.0, -3.0), (-12.6, 8.4, -4.4), 0.4, m.pale)
    # kegs
    for x, y, z in ((8.6, 0, -5.0), (13.6, 0, -4.2), (18.6, 0, -5.4), (11.1, 5.9, -5.0), (16.1, 5.9, -5.0)):
        keg(t, (x, y, z), (0, 1, 0), 2.25, 5.7)
        t.rod((x, y + 2.9, z + 2.1), (x, y + 2.9, z + 2.75), 1.05, cream, tone=1.1)
        t.rod((x, y + 2.9, z + 2.6), (x, y + 2.9, z + 2.9), 0.45, m.soot)
    # fuses in coils, and jars on a shelf
    t.ring((10.6, 21.2, BACK + 3), (0, 0, 1), 2.3, 0.45, m.rope, steps=26)
    t.ring((10.6, 21.0, BACK + 3.6), (0, 0, 1), 1.7, 0.42, m.rope, steps=22)
    t.string([(12.8, 20.6, BACK + 3), (13.6, 18.4, BACK + 3), (13.2, 16.8, BACK + 3)], 0.36)
    t.beam((-19, 15.0, BACK + 3.2), (-10.4, 15.0, BACK + 3.2), 0.9, 3.0, m.wood)
    for x, stuff in ((-17.2, sulphur), (-14.6, glaze), (-12.2, clay)):
        t.turned((x, 15.4, BACK + 3.4), UP, [(0, 0.8), (0.7, 1.15), (1.9, 1.1), (2.5, 0.65), (3.1, 0.8)], stuff)
    return show(t, rng)


ALL = {f.__name__: f for f in (smelter, copper_smelter, steelworks, coppersmith, sawmill, quarry, stonecutter, workshop, brewery, pitch, powder)}
