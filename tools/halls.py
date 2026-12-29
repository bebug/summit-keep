"""Workshops hewn into the rock, built from parts in three dimensions like the traps. See model.py.

The arch of stones in front of a room comes from rooms.py. The dwarf stands in the middle, so the things worth
seeing are left and right of there. Flames, smoke and steam come from the game (_life in buildings_view.gd):
what burns or boils has to stay in its place."""
import numpy as np

import model as m
from cast import Cast, rgb
from model import Cone, Model, frame, unit
from rooms import BEHIND, opening

ROOM = (-28, -36, 56, 40)
YAW, PITCH = 7, 9
BACK = -15.0  # the back wall
FIRE = (1.0, 0.46, 0.14)
BRIGHT = 1.2


# --- what only rooms are made of

def cliff(p, n, seed):
    return m.stone(p, n, seed, rgb("7c5e5c"))


def flags(p, n, seed):
    return m.stone(p, n, seed, rgb("77686c"))


def beaten(p, n, seed):
    """Copper black with smoke, full of dents of the hammer."""
    col = m.copper(p, n, seed)[0]
    v = m.grain(p * 0.9, seed + 3)
    return col * (0.62 + 0.45 * v)[:, None], 0.22, 10, 0


def black_iron(p, n, seed):
    return m.iron(p, n, seed, rgb("4a5262"), 0.35)[0], 0.35, 18, 0


def leather(p, n, seed):
    v = m.cloudy(p * 0.9, seed)
    return m.mix(rgb("5a2c20"), rgb("a8603a"), v[:, None]), 0.25, 12, 0


def clay(p, n, seed):
    v = m.cloudy(p * 1.1, seed)
    return m.mix(rgb("8a4a30"), rgb("d08a5a"), v[:, None]), 0.25, 16, 0


def glaze(p, n, seed):
    v = m.cloudy(p * 1.1, seed)
    return m.mix(rgb("2c5a78"), rgb("6aaac4"), v[:, None]), 0.8, 28, 0


def burlap(p, n, seed):
    weave = 0.5 + 0.25 * np.sin(p[:, 0] * 11) + 0.25 * np.sin(np.arctan2(p[:, 2], p[:, 1]) * 30)
    return m.mix(rgb("7e5c3c"), rgb("c8a270"), weave[:, None]), 0.03, 6, 0


def soup(p, n, seed):
    v = m.cloudy(p * 0.9, seed)
    return m.mix(rgb("b85a1c"), rgb("f6b44c"), m.smooth(0.3, 0.7, v)[:, None]), 0.8, 26, 0.25


def crust(p, n, seed):
    v = m.cloudy(p * 0.8, seed)
    return m.mix(rgb("8e4e22"), rgb("e8ac5c"), m.smooth(0.25, 0.7, v)[:, None]), 0.12, 10, 0


def cheese(p, n, seed):
    holes = m.smooth(0.72, 0.80, m.grain(p * 1.2, seed))
    return m.mix(rgb("f0c04c"), rgb("a8701c"), holes[:, None]), 0.15, 12, 0


def cream(p, n, seed):
    v = m.cloudy(p, seed)
    return m.mix(rgb("c8b090"), rgb("f6ead0"), v[:, None]), 0.1, 10, 0


def green(p, n, seed):
    v = m.cloudy(p * 1.4, seed)
    return m.mix(rgb("2e5a2c"), rgb("86b44a"), v[:, None]), 0.1, 10, 0


def pumpkin(p, n, seed):
    ribs = 0.5 + 0.5 * np.cos(np.arctan2(p[:, 2], p[:, 0]) * 9)
    return m.mix(rgb("a8481a"), rgb("f08c34"), (ribs ** 0.6)[:, None]), 0.3, 16, 0


def water(p, n, seed):
    v = m.cloudy(p * 1.2, seed)
    return m.mix(rgb("1e4a62"), rgb("6ab4c8"), v[:, None]), 1.4, 30, 0.1


# --- pieces

def shell(t, cliff=cliff, columns=8, rows=5, floor=True):
    """Boulders of the mountain at the back, worn flags on the floor."""
    t.block((0, rows * 3, BACK - 4), (columns * 7, rows * 6 + 14, 4), cliff, tone=0.35)
    for j in range(rows):
        for k in range(columns):
            x = (k - (columns - 1) / 2 + (0.5 if j % 2 else 0)) * 6.6 + t.rng.uniform(-0.9, 0.9)
            y = 3 + j * 6.0 + t.rng.uniform(-0.7, 0.7)
            t.rock((x, y, BACK - 2.0), t.rng.uniform(3.5, 4.3), cliff, faces=22, rough=0.14, bevel=0.7, tone=t.rng.uniform(0.62, 0.95))
    side = columns * 3.4
    for j in range(4 if floor else 0):
        z, x = -1.6 - j * 3.9, -side + t.rng.uniform(-2, 0)
        while x < side:
            w = t.rng.uniform(4.5, 8)
            t.block((x + w / 2, -0.75 + t.rng.uniform(-0.12, 0.12), z), (w - 0.3, 1.5, 3.6), flags, bevel=0.35, tone=t.rng.uniform(0.7, 1.0))
            x += w


def wall(t, x0, x1, y0, y1, z, high, long, stuff=m.stone, deep=2.0, hole=None):
    """Courses of hewn blocks, their front at z. hole(x, y) is left open."""
    rows = max(1, round((y1 - y0) / high))
    h = (y1 - y0) / rows
    for j in range(rows):
        x = x0
        w = long * (0.55 if j % 2 else 1.0)
        while x < x1 - 0.2:
            e = min(x + w * t.rng.uniform(0.85, 1.15), x1)
            e = x1 if x1 - e < long * 0.35 else e
            if hole is None or not hole((x + e) / 2, y0 + (j + 0.5) * h):
                t.block(((x + e) / 2, y0 + (j + 0.5) * h, z - deep / 2 + t.rng.uniform(-0.12, 0.2)), (e - x - 0.16, h - 0.16, deep), stuff, bevel=0.3)
            x, w = e, long


def fireplace(t, x, w, z, high, stones, lit=True):
    """Mouth of a fire: arch of wedges, soot inside and embers on the ground."""
    t.block((x, high / 2 + 0.6, z - 3.4), (w + 1, high + 1.4, 0.6), m.soot)
    r = w / 2
    y = high - r
    for a in np.linspace(0, np.pi, 8)[:-1] + np.pi / 14:
        out = np.array([np.cos(a), np.sin(a), 0])
        t.block(np.array([x, y, z - 0.6]) + out * (r + 0.95), (1.9, (r + 0.6) * np.pi / 7 * 1.05, 2.4), stones, frame(out, (0, 0, 1))[:, [0, 2, 1]], 0.25)
    for k in range(18):
        q = t.rng.uniform(-1, 1, 2)
        t.rock((x + q[0] * (r - 0.7), 0.7 + 0.5 * abs(q[1]), z - 1.3 + q[1]), 0.8, m.ember if k % 4 and (lit or k % 5 == 1) else m.soot, faces=9, tone=1.0 if lit else 0.6)
    t.lamp((x, high * 0.45, z + 1.4), FIRE, 6.5, 1.3 if lit else 0.5)


def barrel(t, foot, r, high, stuff=m.oak):
    f = np.asarray(foot, float)
    for k in range(14):
        a = k * np.pi / 7
        way = np.array([np.cos(a), 0, np.sin(a)])
        side = np.cross((0, 1, 0), way)
        pts = [f + way * r * 0.86, f + way * r + [0, high * 0.3, 0], f + way * r + [0, high * 0.7, 0], f + way * r * 0.88 + [0, high, 0]]
        for a0, b0 in zip(pts, pts[1:]):
            d = unit(b0 - a0)
            t.beam(a0 - d * 0.05, b0 + d * 0.05, 0.7, r * 0.445, stuff, np.cross(side, d), 0.12, 0.85 + 0.07 * (k * 5 % 4))
    for y, q in [(0.12, 0.96), (0.32, 1.06), (0.70, 1.06), (0.90, 0.99)]:
        c = f + [0, high * y, 0]
        t.rod(c, c + [0, high * 0.075, 0], r * q + 0.2, m.iron, cut=[Cone(c - [0, 1, 0], c + [0, 2, 0], r * q - 0.3, r * q - 0.3)], tone=1.0)


def bowl(t, at, r, stuff, inside):
    at = np.asarray(at, float)
    t.turned(at, (0, 1, 0), [(0, r * 0.45), (r * 0.25, r * 0.75), (r * 0.6, r * 0.96), (r * 0.8, r)], stuff, [Cone(at + [0, r * 0.7, 0], at + [0, r, 0], r * 0.86, r * 0.9)])
    t.rod(at + [0, r * 0.72, 0], at + [0, r * 0.86, 0], r * 0.86, inside, tone=1.15)


def mushroom(t, at, r, cap):
    at = np.asarray(at, float)
    t.rod(at + [0, -r * 1.5, 0], at, r * 0.42, cream, r * 0.34)
    t.turned(at + [0, -r * 0.25, 0], (0, 1, 0), [(0, r), (r * 0.3, r * 0.95), (r * 0.65, r * 0.68), (r * 0.9, r * 0.2)], cap)
    for a in (-0.7, 0.35, 1.2):
        t.ball(at + [np.sin(a) * r * 0.62, r * 0.32, np.cos(a) * r * 0.62], r * 0.17, cream, 1.15)


def show(t, rng, w=41, h=28, box=ROOM):
    """w, h: clear opening of the arch. 0: nothing is cut off but what lies under the floor."""
    pic = t.picture(rng, box, 8, 2, YAW, PITCH, 0.72, bright=BRIGHT)
    s = Cast(box[2], box[3], -box[0], -box[1], 8, 1)
    pic[..., 3] *= np.clip(0.5 - (np.maximum(opening(s, w, h, BEHIND), s.y) if w else s.y) * s.s, 0, 1)
    return pic


# --- the workshops

def forge(rng):
    """Hearth of hewn stones under a copper hood, bellows, the anvil on its stump, a rack of tools."""
    t = Model(31)
    shell(t)
    # hearth
    x0, x1, z = -19.6, -2.6, -3.0
    wall(t, x0, x1, 0, 7.6, z, 2.5, 4.4, hole=lambda x, y: abs(x + 11) < 3.4 and y < 5.0)
    for k in range(3):
        t.block((x1 - 1.0, 1.3 + k * 2.5, z - 5.5), (2.0, 2.35, 7.0), m.stone, bevel=0.3)
    fireplace(t, -11, 5.2, z, 4.6, m.brick)
    t.block((-11.1, 4, z - 7.5), (16, 7, 6), m.soot)
    for k in range(4):  # rim of the bed
        t.block((x0 + 1.9 + k * 4.35, 8.3, z - 0.9), (4.2, 1.6, 2.9), m.stone, bevel=0.35)
    for x in (x0 + 0.9, x1 - 0.9):
        t.block((x, 8.3, z - 6.2), (2.0, 1.6, 7.6), m.stone, bevel=0.35)
    t.block((-11, 7.9, z - 6), (14.5, 1.2, 8), m.soot)
    for k in range(70):
        a, d = k * 2.4, np.sqrt((k + 0.5) / 70)
        at = (-10.6 + np.cos(a) * d * 6.4, 8.6 + (1 - d * d) * 1.5, z - 5.4 + np.sin(a) * d * 3.6)
        hot = d < 0.62 or k % 3 == 0
        t.rock(at, t.rng.uniform(0.75, 1.15), m.ember if hot else m.soot, faces=9, tone=1.0 if hot else 2.2)
    t.lamp((-10.5, 12.5, z - 2.0), FIRE, 13.0, 1.5)
    # hood of beaten copper, hung from two irons
    h = np.array([-10.6, 17.4, z - 6.0])
    t.turned(h, (0, 1, 0), [(0, 7.7), (1.4, 7.5), (3.4, 5.9), (5.6, 4.1), (7.4, 3.0), (8.6, 2.6)], beaten, [Cone(h - [0, 1, 0], h + [0, 4, 0], 7.7, 4.7)])
    t.ring(h + [0, 0.5, 0], (0, 1, 0), 7.7, 0.45, m.brass, steps=36)
    t.turned(h + [0, 8.4, 0], (0, 1, 0), [(0, 2.6), (9, 2.6)], beaten, tone=0.9)
    t.rod(h + [0, 8.3, 0], h + [0, 9.4, 0], 3.1, m.brass)
    for k in range(26):
        a = k * np.pi / 13
        t.rivets([h + [np.cos(a) * 7.05, 2.3, np.sin(a) * 7.05]], 0.28, m.brass)
    for x in (-17.6, -3.6):
        t.rod((x, 8.6, z - 3.0), (x, 18.0, z - 3.0), 0.45, m.iron)
    # bellows on a trestle, their nose in the coals
    nose, back = np.array([-3.4, 9.4, -4.6]), np.array([5.2, 7.6, -7.0])
    d = unit(back - nose)
    up = frame(d)[:, 1]
    for side, lift in ((1, 0.46), (-1, 0.40)):
        for k in range(5):
            q = 0.22 + 0.19 * k
            wide = 5.0 * np.sin(np.pi * min(0.18 + k * 0.17, 0.72))
            t.block(nose + (back - nose) * q + up * side * (0.5 + 2.5 * q * lift * 2), (2.0, 0.55, wide), m.oak, frame(d + up * side * 0.20), 0.15, tone=1.0)
    for k in range(6):
        q = 0.2 + 0.15 * k
        axes = np.stack([d * 0.75, up * (0.7 + 2.4 * q), frame(d)[:, 2] * (1.0 + 1.6 * min(q * 1.6, 1))], 1)
        t.add(m.Ball(nose + (back - nose) * q, axes), leather, frame(d), nose, tone=0.95 + 0.1 * (k % 2))
    t.rod(nose - d * 2.2, nose + d * 2.0, 0.55, m.iron, 0.95)
    t.rod(back + up * 2.2 - d, back + up * 3.0 + d * 3.6, 0.42, m.pale)
    for x in (0.6, 4.4):
        t.beam((x - 1.2, 0, -5.4), (x, 6.0, -6.4), 0.9, 0.9, m.oak)
        t.beam((x + 1.2, 0, -7.4), (x, 6.0, -6.4), 0.9, 0.9, m.oak)
    # the anvil on its stump
    c = np.array([10.2, 0, -4.2])
    t.turned(c, (0, 1, 0), [(0, 4.5), (0.7, 3.9), (2.4, 3.55), (5.2, 3.5), (5.6, 3.35)], m.oak)
    t.rod(c + [0, 5.5, 0], c + [0, 5.75, 0], 3.2, m.pale)
    for a in np.arange(7) * 0.9:
        way = np.array([np.cos(a), 0, np.sin(a)])
        t.beam(c + way * 3.1 + [0, 1.6, 0], c + way * 5.3 + [0, 0.0, 0], 1.4, 1.5, m.oak)
    t.ring(c + [0, 4.3, 0], (0, 1, 0), 3.55, 0.35, m.iron, steps=24)
    t.slab([(6.8, 5.7), (13.6, 5.7), (12.8, 7.0), (7.6, 7.0)], -6.4, -2.0, black_iron, 0.3)
    t.slab([(8.3, 6.8), (12.1, 6.8), (11.7, 9.4), (8.7, 9.4)], -5.6, -2.8, black_iron, 0.3)
    t.slab([(6.6, 10.0), (8.6, 8.9), (13.4, 8.9), (15.4, 10.0), (15.4, 11.9), (6.6, 11.9)], -6.0, -2.4, black_iron, 0.3)
    t.block((11.0, 12.1, -4.2), (8.9, 0.5, 3.8), m.iron, bevel=0.15, tone=1.35)
    t.turned((6.9, 10.9, -4.2), (-1, 0.10, 0), [(0, 1.45), (1.6, 1.25), (3.4, 0.85), (4.9, 0.3), (5.2, 0.05)], black_iron, tone=1.15)
    t.beam((8.4, 12.65, -3.2), (13.2, 12.65, -4.6), 0.55, 0.8, m.ember, tone=1.1)
    t.rod((12.9, 12.65, -4.5), (17.2, 13.1, -5.6), 0.35, m.iron)
    t.lamp((10.6, 14.4, -2.6), FIRE, 4.5, 0.9)
    # rack: tongs, hammer, a finished pickaxe
    t.beam((3.4, 21.6, BACK + 2.6), (17.6, 21.0, BACK + 2.6), 1.5, 0.9, m.wood)
    for x in (4.6, 7.8, 11.0, 14.6):
        t.rod((x, 21.6, BACK + 3), (x, 22.1, BACK + 5), 0.35, m.pale)
    zz = BACK + 4.2
    for s in (-1, 1):
        t.rod((4.6 + s * 0.8, 21.2, zz), (4.6 - s * 0.35, 16.6, zz), 0.30, m.iron, tone=1.3)
        t.string([(4.6 - s * 0.35, 16.6, zz), (4.6 - s * 1.1, 15.4, zz), (4.6 - s * 0.2, 14.0, zz)], 0.36, m.iron)
    t.rod((7.8, 21.8, zz), (7.8, 16.0, zz), 0.42, m.pale)
    t.block((7.8, 15.8, zz), (3.6, 1.8, 1.7), m.steel, bevel=0.25)
    t.rod((12.0, 21.8, zz), (12.0, 13.2, zz), 0.46, m.pale)
    arc = [(12.0 + 4.3 * np.sin(a), 14.9 + 5.0 * np.cos(a), zz + 0.2) for a in np.linspace(-0.95, 0.95, 9)]
    for k, (a, b) in enumerate(zip(arc, arc[1:])):
        w = 1.45 - 0.26 * abs(k - 3.5)
        t.beam(a, np.asarray(b) + (np.asarray(b) - a) * 0.12, w, w * 0.9, m.steel, (0, 1, 0), 0.12, 1.35)
    # barrel to quench the iron in, with new bolts
    b = np.array([17.6, 0, -10.6])
    barrel(t, b, 3.2, 8.4)
    t.rod(b + [0, 7.2, 0], b + [0, 7.8, 0], 2.7, water)
    for dx, dz in ((-1.2, 0.5), (0.2, 1.2), (1.0, -0.4)):
        t.rod(b + [dx, 6, dz], b + [dx * 1.9, 12.6, dz], 0.27, m.steel)
    return show(t, rng)


def kitchen(rng):
    """Stove of bricks with a copper pot, a table with bowls, bread and cheese, a shelf with jugs."""
    t = Model(47)
    shell(t)
    # stove
    x0, x1, z = -18.4, -0.4, -3.0
    wall(t, x0, x1, 0, 9.0, z, 1.8, 3.4, m.brick, hole=lambda x, y: abs(x + 9) < 4.3 and y < 6.4)
    for k in range(5):
        t.block((x1 - 1.0, 0.9 + k * 1.8, z - 5.4), (2.0, 1.65, 7.0), m.brick, bevel=0.3)
    fireplace(t, -9, 7.0, z, 6.2, m.stone, False)  # burns only while something cooks
    t.block((-9.4, 6, z - 7.5), (16, 6, 6), m.soot)
    for k in range(3):
        t.block((x0 + 2.8 + k * 6.2, 9.8, z - 4.6), (6.1, 1.7, 10.6), m.stone, bevel=0.35)
    # logs in front of the wall of the stove
    for k, (x, y) in enumerate([(-17.4, 1.0), (-15.4, 1.0), (-16.4, 2.7)]):
        t.rod((x, y, -2.6), (x + 0.3, y, -0.3), 0.95, m.oak, tone=1.1)
        t.rod((x + 0.3, y, -0.32), (x + 0.32, y, -0.2), 0.78, m.pale)
    # pot
    c = np.array([-8.0, 10.7, -7.4])
    t.turned(c, (0, 1, 0), [(0, 4.6), (0.5, 5.5), (1.6, 6.1), (4.2, 6.2), (6.4, 5.8), (7.3, 5.75)], m.copper, [Cone(c + [0, 5.9, 0], c + [0, 9, 0], 5.25, 5.35)])
    t.ring(c + [0, 7.3, 0], (0, 1, 0), 5.75, 0.55, m.brass, steps=36)
    t.rod(c + [0, 5.6, 0], c + [0, 6.4, 0], 5.3, soup, tone=1.1)
    for k, stuff in enumerate([cream, green, m.red, cream, pumpkin, green, cream]):
        a, d = k * 2.4 + 0.6, 1.2 + 0.5 * k
        t.ball(c + [np.cos(a) * d, 6.4, np.sin(a) * d], 0.7, stuff)
    for s in (-1, 1):
        g = c + [s * 6.0, 5.2, 1.2]
        t.string([g + [0, 0.9, 0], g + [s * 1.7, 0.7, 0], g + [s * 1.7, -0.7, 0], g + [0, -0.9, 0]], 0.42, m.brass)
    t.rivets([c + [np.cos(a) * 6.1, 1.9, np.sin(a) * 6.1] for a in np.arange(20) * np.pi / 10], 0.3, m.brass)
    t.rod(c + [2.0, 5.4, 0.6], c + [5.6, 13.6, -1.0], 0.5, m.pale)
    # pans on the wall
    for x, y, r in ((-17.0, 17.6, 1.9), (-1.0, 20.6, 2.1)):
        w = np.array([x, y, BACK + 3.2])
        t.rod(w, w + [0, 0, 0.8], r, m.copper, cut=[Cone(w + [0, 0, 0.35], w + [0, 0, 2], r * 0.82, r * 0.82)])
        t.beam(w + [0, r * 0.9, 0.3], w + [0, r + 3.0, 0.3], 0.5, 0.35, m.iron, (0, 0, 1))
    # table
    for k in range(3):
        t.beam((3.4, 8.6, -2.9 - k * 2.1), (19.4, 8.6, -2.9 - k * 2.1), 1.1, 2.0, m.wood)
    for x in (4.8, 17.8):
        for zz in (-2.8, -6.8):
            t.beam((x, 0, zz), (x, 8.1, zz), 1.3, 1.3, m.oak, (1, 0, 0))
        t.beam((x, 2.4, -2.8), (x, 2.4, -6.8), 0.8, 0.8, m.oak)
    t.beam((4.8, 2.4, -4.8), (17.8, 2.4, -4.8), 0.9, 0.8, m.oak)
    for x, zz, stuff in ((6.2, -3.4, glaze), (9.4, -4.6, clay)):
        bowl(t, (x, 9.15, zz), 1.8, stuff, soup)
    # loaf on its board
    t.block((13.4, 9.35, -3.7), (5.0, 0.4, 3.4), m.pale, bevel=0.12)
    t.add(m.Ball((13.4, 10.5, -3.7), np.diag([2.3, 1.35, 1.35])), crust, tone=1.05)
    for dx in (-1.1, 0.0, 1.1):
        t.beam((13.1 + dx, 11.75, -3.4), (13.7 + dx, 11.55, -2.75), 0.22, 0.35, cream, tone=1.1)
    t.rod((17.4, 9.1, -5.6), (17.4, 11.0, -5.6), 1.9, cheese, cut=[Cone((18.2, 8, -3.4), (18.2, 12, -3.4), 1.2, 1.2)], tone=1.05)
    # under the table: a pumpkin and a sack
    t.add(m.Ball((8.4, 1.9, -4.0), np.diag([2.5, 1.9, 2.3])), pumpkin, at=(8.4, 1.9, -4.0), tone=1.05)
    t.rod((8.4, 3.5, -4.0), (8.8, 4.7, -3.8), 0.4, green, 0.28)
    t.turned((14.2, 0, -5.0), (0, 1, 0), [(0, 2.4), (0.8, 2.8), (2.6, 2.6), (4.0, 1.5), (4.6, 0.7), (5.6, 1.4)], burlap, tone=0.95)
    t.ring((14.2, 4.6, -5.0), (0, 1, 0), 0.8, 0.28, m.rope, steps=14)
    # shelf with jugs and plates
    t.beam((5.0, 15.2, BACK + 3.4), (19.0, 15.2, BACK + 3.4), 0.9, 3.4, m.wood, (0, 1, 0))
    for x in (6.6, 17.2):
        t.beam((x, 12.4, BACK + 2.0), (x, 14.9, BACK + 4.4), 0.7, 0.8, m.oak)
    for x, r, stuff in ((6.6, 1.35, clay), (15.6, 1.2, glaze)):
        at = np.array([x, 15.6, BACK + 3.6])
        t.turned(at, (0, 1, 0), [(0, r * 0.8), (r * 0.7, r * 1.15), (r * 1.6, r), (r * 2.2, r * 0.62), (r * 2.7, r * 0.8)], stuff)
        t.string([at + [r * 0.8, r * 2.3, 0], at + [r * 1.7, r * 1.9, 0], at + [r * 1.6, r * 1.0, 0], at + [r * 1.05, r * 0.7, 0]], 0.26, stuff)
    for k in range(2):
        w = np.array([9.6 + k * 2.6, 17.4, BACK + 2.5])
        t.rod(w, w + [0, 0.1, 0.5], 1.8, cream if k else glaze, 1.5)
        t.rod(w + [0, 0.1, 0.45], w + [0, 0.12, 0.6], 1.05, glaze if k else cream)
    # string of mushrooms and garlic under the vault
    a, b = np.array([2.6, 25.2, BACK + 3.4]), np.array([16.8, 21.0, BACK + 3.4])
    line = [a + (b - a) * q - [0, 4 * 1.1 * q * (1 - q), 0] for q in np.linspace(0, 1, 13)]
    t.string(line, 0.24)
    for k, p in enumerate(line[1:-1]):
        if k % 2 == 0:
            mushroom(t, p + [0, -0.7, 0.5], 1.15, (m.red, clay, glaze)[k // 2 % 3])
        else:
            t.ball(p + [0, -1.0, 0.4], 0.72, cream)
            t.rod(p + [0, -0.6, 0.4], p + [0, 0.1, 0.2], 0.3, cream, 0.12)
    return show(t, rng)


ALL = {"forge": forge, "kitchen": kitchen}
