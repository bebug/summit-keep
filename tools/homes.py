"""Where the dwarves live, grow and store things, built from the pieces in halls.py and workshops.py.
Mushrooms grow by hand of the game (_life in buildings_view.gd): soil and moss have to stay at their height."""
import numpy as np

import model as m
from cast import rgb
from halls import BACK, barrel, burlap, clay, cream, glaze, green, pumpkin, shell, show
from model import Ball, Cone, Model, frame, unit
from workshops import UP, bright_red, coal, gold, rock_of, slate, table, yellow_board

WIDE = (-36, -36, 72, 40)
TALL = (-28, -52, 56, 56)


def moss(p, n, seed):
    v = m.cloudy(p * 1.6, seed)
    return m.mix(rgb("3c7a1e"), rgb("a4e03c"), v[:, None]), 0.05, 6, 0.12


def gleam_moss(p, n, seed):
    """Moss that shines in the dark."""
    v = m.cloudy(p * 1.4, seed)
    return m.mix(rgb("0c8c8c"), rgb("7cffe4"), v[:, None]), 0.1, 8, 0.65


def soil(p, n, seed):
    v = m.cloudy(p * 1.5, seed)
    return m.mix(rgb("33201c"), rgb("6e4630"), v[:, None]), 0.05, 6, 0


def blue_paint(p, n, seed):
    under = m.wood(p, n, seed)[0]
    col = m.mix(rgb("1c48a8"), rgb("3c8cf0"), m.cloudy(p * [0.3, 1.4, 1.4], seed + 3)[:, None])
    chip = m.smooth(0.70, 0.76, m.cloudy(p * [0.7, 1.5, 1.5], seed + 21))
    return m.mix(col, under, chip[:, None]), 0.25, 18, 0.08


def yellow_paint(p, n, seed):
    under = m.iron(p, n, seed)[0]
    col = m.mix(rgb("f0a00c"), rgb("ffd83c"), m.cloudy(p * [0.3, 1.4, 1.4], seed + 3)[:, None])
    chip = m.smooth(0.68, 0.74, m.cloudy(p * [0.7, 1.5, 1.5], seed + 21))
    return m.mix(col, under, chip[:, None]), 0.35, 18, 0.22


def window_glass(p, n, seed):
    v = m.cloudy(p * 0.6, seed)
    return m.mix(rgb("ff8c14"), rgb("ffdf78"), m.smooth(0.3, 0.7, v)[:, None]), 0, 8, 1.0


def crate(t, x, y, z, w, turn=0.0, stuff=m.pale):
    """Open frame of laths around boards, with a cross lath; x, y: middle of the lower edge of the front."""
    c, s = np.cos(np.radians(turn)), np.sin(np.radians(turn))
    axes = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    mid = np.array([x, y + w / 2, z - w / 2])
    at = lambda q: mid + axes @ (np.asarray(q, float) * w / 2)
    t.block(mid, (w * 0.94, w * 0.94, w * 0.94), m.wood, axes, 0.2, tone=0.75)
    k = 0.88
    for a, b in [((-1, k, 1), (1, k, 1)), ((-1, -k, 1), (1, -k, 1)), ((-k, -1, 1.02), (-k, 1, 1.02)), ((k, -1, 1.02), (k, 1, 1.02)), ((-0.8, -0.8, 1), (0.8, 0.8, 1))]:
        t.beam(at(a), at(b), w * 0.13, w * 0.09, stuff, axes[:, 2], 0.15)
    for a, b in [((-1, k, -1), (-1, k, 1)), ((-1, -k, -1), (-1, -k, 1)), ((k, 1, -1), (k, 1, 1)), ((-k, 1, -1), (-k, 1, 1))]:
        t.beam(at(a), at(b), w * 0.12, w * 0.09, stuff, tone=0.9)


def gourd(t, x, y, z, r):
    t.add(Ball((x, y + r * 0.78, z), np.diag([r, r * 0.80, r])), pumpkin, at=(x, y + r * 0.78, z), tone=1.15)
    t.rod((x, y + r * 1.45, z), (x + r * 0.2, y + r * 1.95, z + 0.2), r * 0.17, green, r * 0.11)


def sack(t, x, y, z, r, stuff=cream):
    t.turned((x, y, z), UP, [(0, r * 0.85), (r * 0.3, r), (r * 0.95, r * 0.92), (r * 1.4, r * 0.55), (r * 1.6, r * 0.25), (r * 1.95, r * 0.5)], stuff)
    t.ring((x, y + r * 1.6, z), UP, r * 0.3, r * 0.10, bright_red, steps=14)


def storage(rng):
    """Shelf full of pumpkins, sacks and jars; crates, a barrel and the biggest pumpkin below."""
    t = Model(201)
    shell(t, rock_of("34467a"))
    t.beam((-20, 14.0, -11), (20, 14.0, -11), 1.2, 6.0, m.wood, UP)
    for x in (-15, 0, 15):
        t.beam((x, 9.8, BACK + 1), (x, 13.4, -8.8), 0.9, 1.0, m.oak)
    gourd(t, -14.2, 14.6, -10.2, 3.0)
    gourd(t, -8.4, 14.6, -9.8, 2.3)
    sack(t, -3.2, 14.6, -10.6, 2.5)
    crate(t, 3.4, 14.6, -8.6, 5.4)
    for dx, dz in ((-1.4, 0.4), (0.3, 1.0), (1.5, 0.2), (0, -1)):
        t.ball((3.4 + dx, 20.2, -11.2 + dz), 1.05, bright_red)
    gourd(t, 9.6, 14.6, -10.0, 2.8)
    t.turned((14.6, 14.6, -10.2), UP, [(0, 1.3), (1.0, 1.8), (2.6, 1.6), (3.4, 1.0), (4.0, 1.25)], glaze, tone=1.2)
    crate(t, -14.8, 0, -3.6, 8.8)
    crate(t, -6.2, 0, -4.6, 6.8, 8)
    sack(t, -6.4, 6.8, -7.6, 2.3)
    gourd(t, 4.4, 0, -4.2, 4.2)
    barrel(t, (15.0, 0, -6.4), 4.0, 10.0)
    for k in range(9):
        a = k * 2.4
        t.ball((15.0 + np.cos(a) * 0.42 * k ** 0.9, 10.2 + 0.5 * (k < 4), -6.4 + np.sin(a) * 0.42 * k ** 0.9), 1.25, bright_red if k % 4 else green)
    t.lamp((-2, 22, -2), (1.0, 0.72, 0.40), 20, 0.5)
    return show(t, rng)


def house(rng):
    """Blue door with fittings of brass, two round windows with flowers, and the name of the family above.
    Between them the rock of the mountain shows."""
    t = Model(211)
    # lintel with runes
    x = -20.4
    for w in (9.4, 11.8, 10.2, 9.0):
        t.block((x + w / 2, 26.4, -1.6), (w - 0.25, 5.4, 3.0), m.stone, bevel=0.45, tone=t.rng.uniform(1.0, 1.15))
        x += w
    for k in range(7):
        x, s = -16.4 + k * 5.4, 1 if k % 2 else -1
        for a, b, c, d in [(0, 24.6, 0, 28.2)] + [[(0, 28.2, 1.5 * s, 27.0)], [(0, 26.6, 1.6, 28.0), (0, 26.4, 1.6, 24.8)], [(-1.2, 27.4, 1.2, 25.6)]][k % 3]:
            t.beam((x + a, b, 0), (x + c, d, 0), 0.62, 0.4, gold, (0, 0, 1), 0.05, 1.0)
    # door
    t.block((0.6, 5.8, -5.4), (13.4, 13.6, 1), m.soot)
    t.rod((0.6, 12.4, -5.9), (0.6, 12.4, -4.9), 6.6, m.soot)
    r = 6.1
    for k in range(5):
        x = (k - 2) * 2.44
        top = 11.8 + np.sqrt(max(r * r - (abs(x) - 0.5) ** 2, 0)) * 0.98
        t.beam((x, 0.2, -3.6), (x, top, -3.6), 2.34, 1.2, blue_paint, (1, 0, 0), 0.22)
    for y in (4.4, 12.6):
        t.beam((-5.8, y, -2.8), (3.4, y, -2.8), 1.3, 0.5, m.brass)
        t.ring((3.6, y, -2.7), (0, 0, 1), 0.9, 0.3, m.brass, steps=12)
        t.rivets([(x, y, -2.45) for x in (-4.8, -2.4, 0, 2.4)], 0.32, m.brass)
    t.ball((4.0, 8.4, -2.4), 0.95, gold)
    t.rod((0, 15.0, -3.2), (0, 15.0, -2.6), 1.7, window_glass, tone=1.0)
    t.ring((0, 15.0, -2.6), (0, 0, 1), 1.8, 0.4, m.brass, steps=20)
    # windows
    for x in (-15.5, 15.5):
        t.rod((x, 12.2, -2.6), (x, 12.2, -2.0), 3.8, window_glass, tone=1.0)
        t.beam((x, 8.6, -1.8), (x, 15.8, -1.8), 0.6, 0.6, m.oak, (1, 0, 0))
        t.beam((x - 3.6, 12.2, -1.8), (x + 3.6, 12.2, -1.8), 0.6, 0.6, m.oak)
        for k in range(12):
            a = (k + 0.5) * np.pi / 6
            out = np.array([np.cos(a), np.sin(a), 0])
            t.block(np.array([x, 12.2, -1.6]) + out * 4.5, (1.7, 2.3, 2.4), m.stone, frame(out, (0, 0, 1))[:, [0, 2, 1]], 0.3, tone=t.rng.uniform(1.0, 1.2))
        # flowers
        t.beam((x - 4.8, 5.6, -0.4), (x + 4.8, 5.6, -0.4), 2.2, 2.4, m.wood)
        for k in range(9):
            t.ball((x - 4.0 + k * 1.0, 6.9 + 0.4 * (k % 2), -0.2 + 0.5 * (k % 3 - 1)), 0.85, green)
        for k in range(7):
            t.ball((x - 3.9 + k * 1.3, 8.0 + 0.5 * (k % 2), 0.4), 0.78, (bright_red, gold, cream)[k % 3], 1.1)
        t.lamp((x, 12.0, 2.5), (1.0, 0.72, 0.34), 6.0, 0.8)
    return show(t, rng, 0)


def mine(rng):
    """Frame of timber with lanterns, rails, and a yellow cart full of gold and crystals. The vein shows through."""
    t = Model(221)
    for k in range(9):
        t.beam((-21.6 + k * 5.4, 0.1, 0.4), (-21.6 + k * 5.4, 0.1, -6.4), 0.9, 2.2, m.oak, UP)
    for z in (-0.8, -5.2):
        t.beam((-23.4, 1.0, z), (23.4, 1.0, z), 0.9, 0.7, m.steel)
    for s in (-1, 1):
        foot, head = np.array([s * 20.6, 0, -3.4]), np.array([s * 19.0, 26.4, -3.4])
        t.rod(foot, head, 2.1, m.wood, 1.9, tone=1.05)
        t.rod(np.array([s * 19.4, 17.6, -3.2]), np.array([s * 11.6, 26.2, -3.2]), 1.15, m.oak, tone=1.15)
        for y in (5.6, 21.4):
            for d in range(3):
                q = foot + (head - foot) * (y + d * 0.95) / 26.4
                t.ring(q, head - foot, 2.15, 0.5, m.rope, steps=22)
    t.rod((-24.4, 28.2, -3.4), (24.4, 28.2, -3.4), 2.3, m.wood, tone=1.1)
    for x in (-24.4, 24.4):
        t.rod((x, 28.2, -3.4), (x + np.sign(x) * 0.15, 28.2, -3.4), 2.0, m.pale)
    t.rivets([(x, 28.6, -1.0) for x in (-19, 19)], 0.8)
    # helmet and pick at the post, a sign of the guild above
    t.block((0, 27.8, -0.6), (9.0, 4.6, 0.7), m.pale, bevel=0.3)
    for s in (-1, 1):
        t.rod((s * 2.4, 26.4, 0), (-s * 1.8, 29.2, 0), 0.32, m.oak)
        for a, b in (((-s * 3.2, 28.3, 0.1), (-s * 1.8, 29.2, 0.1)), ((-s * 1.8, 29.2, 0.1), (-s * 0.6, 29.6, 0.1))):
            t.rod(a, b, 0.36, m.steel, tone=1.2)
    # cart
    c = np.array([10.4, 0, -3.0])
    for z in (-0.9, -5.1):
        for x in (6.8, 14.0):
            t.rod((x, 2.7, z - 0.4), (x, 2.7, z + 0.4), 1.9, m.iron, tone=0.9)
            t.rod((x, 2.7, z + 0.3), (x, 2.7, z + 0.7), 0.7, m.brass)
    t.slab([(3.6, 10.6), (17.2, 10.6), (15.4, 3.8), (5.4, 3.8)], -6.0, -0.4, yellow_paint, 0.35, tone=1.05)
    for a, b in (((3.4, 10.6), (17.4, 10.6)), ((5.2, 4.0), (15.6, 4.0))):
        t.beam((*a, -0.1), (*b, -0.1), 1.2, 0.7, m.iron)
    for a, b in (((7.6, 10.4), (8.2, 4.0)), ((13.2, 10.4), (12.6, 4.0))):
        t.beam((*a, -0.1), (*b, -0.1), 1.1, 0.5, m.iron, (0, 0, 1))
        t.rivets([(a[0] + (b[0] - a[0]) * q, a[1] + (b[1] - a[1]) * q, 0.25) for q in (0.2, 0.5, 0.8)], 0.3)
    for k in range(26):
        a, d = k * 2.4, np.sqrt((k + 0.5) / 26)
        at = c + [np.cos(a) * d * 5.8, 10.8 + (1 - d) * 3.0, np.sin(a) * d * 2.2]
        t.rock(at, t.rng.uniform(1.0, 1.7), (gold, m.stone, gold, m.crystal, m.stone)[k % 5], faces=11, rough=0.25, tone=1.1)
    # lanterns
    for x in (-13.0,):
        t.rod((x, 26.2, -2), (x, 22.6, -2), 0.25, m.iron)
        t.rod((x, 18.8, -2), (x, 22.0, -2), 1.3, window_glass, tone=1.0)
        t.turned((x, 22.0, -2), UP, [(0, 1.8), (1.2, 0.4)], m.iron)
        t.rod((x, 18.2, -2), (x, 18.9, -2), 1.7, m.iron)
        for a in np.arange(4) * np.pi / 2 + 0.5:
            t.rod((x + np.cos(a) * 1.5, 18.6, -2 + np.sin(a) * 1.5), (x + np.cos(a) * 1.5, 22.2, -2 + np.sin(a) * 1.5), 0.2, m.iron)
        t.lamp((x, 20.4, 1.5), (1.0, 0.70, 0.32), 9, 1.3)
    return show(t, rng, 0)


def wall_moss(t, spots, stuff=gleam_moss):
    for x, y, r in spots:
        for k in range(int(9 * r)):
            a, d = k * 2.4, np.sqrt((k + 0.5) / (9 * r)) * r
            t.ball((x + np.cos(a) * d * 1.7 + t.rng.normal(0, 0.5), y + np.sin(a) * d * 1.0 + t.rng.normal(0, 0.4), BACK + 1.9 + t.rng.uniform(-0.3, 0.5)), t.rng.uniform(0.35, 0.85), stuff, t.rng.uniform(0.85, 1.15))


def bed(t, w, y, front, deep):
    """Trough of boards with soil up to y."""
    t.block((0, y - 0.9, front - deep / 2), (w - 1.6, 1.8, deep - 1), soil)
    for k in range(int(w * 1.6)):
        t.rock((t.rng.uniform(-w / 2 + 1.2, w / 2 - 1.2), y - 0.1, front - 1.0 - t.rng.random() * (deep - 2)), t.rng.uniform(0.5, 1.0), soil, faces=9, rough=0.3)
    for j in range(2):
        t.beam((-w / 2, y - 0.9 - j * 1.75, front), (w / 2, y - 0.9 - j * 1.75, front), 1.65, 0.8, m.wood)
    for x in np.linspace(-w / 2 + 1, w / 2 - 1, 6):
        t.beam((x, y + 0.4, front + 0.5), (x, y - 3.8, front + 0.5), 1.1, 0.5, m.oak, (1, 0, 0))


def farm(rng):
    """Two long beds one above the other in a damp cave where the moss shines."""
    t = Model(231)
    shell(t, rock_of("245c70"), 11)
    wall_moss(t, [(-22, 14, 2.4), (-9, 24.5, 2.6), (4, 22.5, 1.6), (15, 23, 2.4), (24, 12.5, 2.2), (-17, 8.8, 1.8), (0, 9.4, 1.8), (13, 9.0, 2.0)])
    for x, y in ((-20, 14), (-4, 24), (16, 22), (22, 10), (0, 9)):
        t.lamp((x, y, -8), (0.16, 0.95, 0.86), 10, 0.8)
    bed(t, 43, 16.2, -7.0, 5.0)
    for x in (-19, -6.4, 6.4, 19):
        t.beam((x, 7.6, BACK + 1), (x, 12.6, -8), 1.0, 1.1, m.oak)
    bed(t, 54, 4.4, -1.6, 7.0)
    # little water can on a hook
    t.turned((25.0, 0.2, -11), UP, [(0, 1.8), (3.0, 1.6)], m.copper)
    return show(t, rng, 58, 28, WIDE)


def grove(rng):
    """Tall cave with a floor of moss, a chopping block and split wood."""
    t = Model(241)
    shell(t, rock_of("4a4a8c"), 8, 8, False)
    for k in range(230):
        x, z = t.rng.uniform(-23, 23), -t.rng.random() * 14
        t.add(Ball((x, 1.1 + 0.05 * -z + 0.6 * np.sin(x * 0.4), z), np.diag([t.rng.uniform(1.4, 2.6), t.rng.uniform(0.9, 1.7), 1.6])), moss, tone=t.rng.uniform(0.8, 1.15))
    t.block((0, 0, -7), (50, 2.4, 14), soil)
    wall_moss(t, [(-14, 24, 2.6), (13, 31, 2.4), (-4, 38, 2.0), (15, 15, 1.8), (-17, 11, 1.8)], moss)
    t.lamp((0, 16, -4), (0.45, 0.85, 0.45), 18, 0.35)
    # vines
    for x, y, l in ((-9, 41, 9), (4, 43, 12), (10, 40, 7), (-15, 36, 8)):
        way = [np.array([x + 0.5 * np.sin(q * 1.3 + x), y - q, BACK + 4]) for q in np.arange(0, l, 1.0)]
        t.string(way, 0.2, green)
        for k, p in enumerate(way):
            t.add(Ball(p + [0.8 * (-1) ** k, 0, 0.3], np.diag([0.85, 0.5, 0.3])), moss)
    # chopping block with the axe, split wood
    t.turned((0, 1, -3.4), UP, [(0, 3.6), (0.8, 3.1), (4.0, 3.0)], m.oak, tone=1.1)
    t.rod((0, 5.0, -3.4), (0, 5.25, -3.4), 2.75, m.pale, tone=1.1)
    t.rod((0.4, 6.4, -3.2), (6.2, 11.6, -2.6), 0.5, m.pale)
    t.slab([(-1.6, 5.2), (0.6, 4.9), (2.0, 7.0), (0.6, 8.2), (-1.0, 7.4)], -3.8, -2.8, m.steel, 0.35, tone=1.15)
    for x, y in ((-18.4, 2.2), (-15.6, 2.2), (-17.0, 4.5)):
        t.rod((x, y, -6), (x, y, -1.6), 1.35, m.oak, tone=1.1)
        t.rod((x, y, -1.7), (x, y, -1.4), 1.15, m.pale, tone=1.1)
    return show(t, rng, 41, 44, TALL)


def niche(rng):
    t = Model(251)
    shell(t)
    return show(t, rng)


ALL = {f.__name__: f for f in (storage, house, mine, farm, grove, niche)}
