"""Icons of the goods and orders, built from the pieces of the workshops. They are small on the screen:
few big parts in one strong colour each. Middle of the picture = origin, x and y from -8 to 8."""
import numpy as np

import model as m
from cast import rgb
from halls import barrel, black_iron, bowl, clay, cream, green, mushroom, soup
from model import Ball, Cone, Model, Planes, frame, unit
from workshops import UP, bright_red, chalk, coal, malachite


def icon(t, rng, yaw=24, pitch=20, small=False, x=0.0, y=0.0):
    """small: from further away, for things that are too big otherwise. x, y: moves the picture."""
    w = 128 / 7 if small else 16
    return t.picture(rng, (-w / 2 - x, -w / 2 + y, w + 0.001, w + 0.001), 7 if small else 8, 3, yaw, pitch, 0.62, bright=1.25)


def tinted(dark, light, shine=0.3, sharp=18, own=0.0):
    dark, light = rgb(dark), rgb(light)

    def stuff(p, n, seed):
        return m.mix(dark, light, m.cloudy(p * 0.7, seed)[:, None]), shine, sharp, own
    return stuff


gold = tinted("c06c08", "ffbe2c", 0.9, 26, 0.1)
dark_rock = tinted("4a3a3a", "7a625c", 0.1)
lemon = tinted("a4ac1c", "eef650", 0.2, 14, 0.1)
grey_rock = tinted("7c7674", "c8bfb6", 0.1)
rusty = tinted("8c3a1e", "ee8248", 0.35)  # the veins in the rock
iron_red = tinted("b83c16", "ff7838", 0.4, 18, 0.08)  # the same for the small icon, which needs more colour
violet = tinted("4c2c84", "ae80ec", 0.7)
blue_steel = tinted("143c9c", "3c84f0", 0.6, 26, 0.12)
raw_iron = tinted("77716c", "c4beb4", 0.7, 26)
bright_iron = tinted("7c8ba2", "d4deec", 1.0, 26)
orange_copper = tinted("bc5424", "ff9e5a", 0.9, 24)
skin = tinted("d08a68", "f2bc94", 0.15)
beard = tinted("9a4018", "e88038", 0.15)
ivory = tinted("c4aa80", "fbf0d2", 0.5, 22)
ruby = tinted("b41c22", "f4483a", 0.9, 26, 0.05)


def heap(rng, stuff, seed, faces=18, rough=0.2, speck=None):
    """Three lumps, the biggest on top."""
    t = Model(seed)
    for c, r in [((-3.3, -3.1, 0.6), 3.5), ((3.5, -3.3, 1.0), 3.2), ((0.2, 2.2, -0.6), 3.9)]:
        t.rock(c, r, stuff, faces=faces, rough=rough, bevel=0.3, tone=t.rng.uniform(0.95, 1.1))
        for _ in range(7 if speck else 0):
            way = unit(t.rng.normal(0, 1, 3) * [1, 1, 0.5] + [-0.2, 0.2, 0.9])
            t.rock(np.array(c) + way * r * 0.86, r * t.rng.uniform(0.18, 0.3), speck, faces=8, tone=1.1)
    return icon(t, rng)


def stone(rng):
    return heap(rng, grey_rock, 401)


def lump_coal(rng):
    return heap(rng, coal, 402, 12, 0.24)


def iron_ore(rng):
    return heap(rng, iron_red, 403, speck=dark_rock)


def copper_ore(rng):
    return heap(rng, malachite, 404, speck=orange_copper)


def wolfram(rng):
    return heap(rng, violet, 405, 10, 0.24)


def nuggets(rng):
    return heap(rng, gold, 406, 30, 0.22)


def brimstone(rng):
    return heap(rng, lemon, 407, 9, 0.22)


def cobble(rng):
    """One round boulder with cracks."""
    t = Model(408)
    t.rock((0, -0.2, 0), 6.9, m.stone, faces=46, rough=0.10, bevel=0.6, tone=1.25)
    return icon(t, rng)


def bar(t, x, y, z, stuff, w=6.4, high=3.6, deep=8.0):
    """Ingot, narrower towards the top on all sides."""
    c, k = np.array([x, y, z]), 0.30
    n, d = [[0, 1, 0], [0, -1, 0]], [y + high, -y]
    for way, half in [((1, 0, 0), w / 2), ((-1, 0, 0), w / 2), ((0, 0, 1), deep / 2), ((0, 0, -1), deep / 2)]:
        q = unit(np.array(way) + [0, k, 0])
        n.append(q)
        d.append(q @ (c + np.array(way) * half))
    t.add(Planes(n, d, c + [0, high / 2, 0], np.linalg.norm([w, high, deep]) / 2, 0.22), stuff, frame((0, 0, 1)), c, tone=t.rng.uniform(0.98, 1.08))


def ingots(rng, stuff, seed):
    t = Model(seed)
    for x, y in [(-3.7, -5.0), (3.5, -5.0), (-0.1, -0.9)]:
        bar(t, x, y, 0, stuff)
    return icon(t, rng, 32, 24)


def iron(rng):
    return ingots(rng, raw_iron, 411)


def steel(rng):
    return ingots(rng, blue_steel, 412)


def copper(rng):
    return ingots(rng, orange_copper, 413)


def pipes(rng):
    """Bent pipe with flanges of brass, a short piece in front of it."""
    t = Model(414)
    bend = [(-4.2 + 2.4 - 2.4 * np.cos(a), 2.2 + 2.4 * np.sin(a), -1) for a in np.linspace(0, np.pi / 2, 7)]
    t.string([(-4.2, -6, -1), *bend, (6, 4.6, -1)], 2.0, orange_copper)
    for a, b in [((-4.2, -6.8, -1), (-4.2, -5.2, -1)), ((5.2, 4.6, -1), (6.8, 4.6, -1)), ((-4.2, 1.0, -1), (-4.2, 2.0, -1))]:
        t.rod(a, b, 2.8, gold)
    a, b = np.array([3.4, -3.0, -3.0]), np.array([2.2, -3.6, 4.4])
    t.rod(a, b, 3.0, orange_copper, cut=[Cone(a, b + (b - a), 2.1, 2.1)])
    t.rod(b - (b - a) * 0.14, b, 3.4, gold, cut=[Cone(a, b + (b - a), 2.1, 2.1)])
    t.rod(a, a + (b - a) * 0.5, 2.15, m.soot)
    return icon(t, rng, 14, 14, True)


def spire(t, foot, tip, r, stuff=m.crystal, tone=1.1):
    foot, tip = np.asarray(foot, float), np.asarray(tip, float)
    axis = unit(tip - foot)
    f = frame(axis, (0, 0, 1))
    n, d = [-axis], [-axis @ foot]
    for k in range(6):
        a = k * np.pi / 3 + 0.35
        way = f[:, 1] * np.cos(a) + f[:, 2] * np.sin(a)
        n.append(way)
        d.append(r + way @ foot)
        q = unit(way + axis * 0.6)
        n.append(q)
        d.append(q @ tip)
    t.add(Planes(n, d, (foot + tip) / 2, np.linalg.norm(tip - foot) * 0.6 + r, 0.22), stuff, f, foot, tone=tone)


def crystals(rng):
    t = Model(415)
    for foot, tip, r in [((0, -6.6, -0.5), (0.4, 7.6, -0.5), 2.7), ((-2.4, -6.6, 1), (-6.2, 2.4, 1.4), 2.0), ((2.6, -6.6, 1), (6.2, 3.6, 0.8), 2.0), ((-0.8, -6.6, 3), (-2.0, -0.6, 4.2), 1.5), ((1.8, -6.6, 3), (3.0, -1.6, 4.2), 1.3)]:
        spire(t, foot, tip, r, tone=t.rng.uniform(1.0, 1.15))
    return icon(t, rng, 10, 10)


def food(rng):
    t = Model(416)
    mushroom(t, (1.0, 0.6, 0), 6.3, bright_red)
    mushroom(t, (-5.0, -5.2, 4), 2.6, bright_red)
    return icon(t, rng, 10, 8, True, 0.6, 1.0)


def meals(rng):
    """Bowl of stew with a spoon."""
    t = Model(417)
    bowl(t, (0, -6.4, 0), 7.0, clay, soup)
    for k, stuff in enumerate([bright_red, cream, green, bright_red, cream, bright_red, green]):
        a, d = k * 2.4, 1.0 + 0.62 * k
        t.ball((np.cos(a) * d, -0.7, np.sin(a) * d), 1.25, stuff, 1.1)
    t.rod((1.2, -1, -1.0), (6.4, 7.0, -3.0), 0.75, m.pale, tone=1.15)
    return icon(t, rng, 10, 30, True, 0, 0.6)


def beer(rng):
    t = Model(418)
    for a, b in [((3.4, 2.6, 0), (6.6, 2.2, 0)), ((6.6, 2.2, 0), (6.6, -3.0, 0)), ((6.6, -3.0, 0), (3.4, -3.6, 0))]:
        t.beam(a, b, 1.5, 1.6, m.oak, (0, 0, 1))
    barrel(t, (-1.4, -6.8, 0), 4.6, 9.6, m.wood)
    for k in range(13):
        a, d = k * 2.4, 1.05 * np.sqrt(k)
        t.ball((-1.4 + np.cos(a) * d, 3.8 + 1.2 * (1 - d / 4), np.sin(a) * d), 1.8, chalk, 1.35)
    t.turned((-5.0, 0.6, 2.6), UP, [(0, 0.5), (1.0, 0.9), (3.4, 0.9)], chalk, tone=1.35)
    return icon(t, rng, 4, 14, True, 0, 0.4)


def log(t, x, y, z, r, long):
    t.rod((x, y, z - long / 2), (x, y, z + long / 2), r, m.oak, tone=1.05)
    t.rod((x, y, z + long / 2 - 0.1), (x, y, z + long / 2 + 0.12), r * 0.80, m.pale, tone=1.2)


def wood(rng):
    t = Model(419)
    for x, y in [(-3.4, -3.2), (3.4, -3.2), (0, 2.5)]:
        log(t, x, y, 0, 3.3, 9)
    return icon(t, rng, -26, 16)


def beams(rng):
    t = Model(420)
    for k, (x, y) in enumerate([(-3.3, -4.2), (0.6, -4.2), (4.5, -4.2), (-1.4, -0.4), (2.5, -0.4), (0.6, 3.4)]):
        t.beam((x, y, -5), (x, y, 5), 3.5, 3.6, m.pale, tone=0.95 + 0.05 * (k * 2 % 4), bevel=0.3)
    return icon(t, rng, -36, 22, True, 0.6, 0.6)


def blocks(rng):
    t = Model(421)
    for x, y, tone in [(-3.6, -3.6, 1.05), (3.6, -3.6, 1.15), (0.2, 2.4, 1.2)]:
        t.block((x, y, 0), (6.8, 5.7, 6.4), grey_rock, bevel=0.4, tone=tone)
    return icon(t, rng, -26, 20, True)


def gears(rng):
    t = Model(422)
    t.gear((-1.8, -1.6, 0), (0, 0, 1), 4.9, 2.2, gold, 10, 5)
    t.gear((4.5, 4.4, -0.8), (0, 0, 1), 2.6, 1.8, m.steel, 8, 4, 0.2)
    return icon(t, rng, 22, 10, True)


def bolts(rng):
    """Three bolts with red feathers."""
    t = Model(423)
    for x, z in [(-4.4, 0), (4.4, 0), (0, 2)]:
        t.rod((x, -5.6, z), (x, 3.6, z), 0.8, m.pale, tone=1.05)
        t.slab([(x - 2.0, 2.4), (x, 7.6), (x + 2.0, 2.4), (x, 3.4)], z - 0.6, z + 0.6, bright_iron, 0.3, (0, 1, 0), 1.2)
        for s in (-1, 1):
            t.slab([(x, -3.0), (x + s * 1.7, -4.6), (x + s * 1.7, -7.2), (x, -5.8)], z - 0.3, z + 0.3, bright_red, 0.1, (0, 1, 0), 1.1)
    return icon(t, rng, 0, 0)


def pitch(rng):
    """Keg that runs over with pitch."""
    t = Model(424)
    barrel(t, (0, -7.0, 0), 5.2, 11.4, m.wood)
    t.rod((0, 3.6, 0), (0, 4.9, 0), 4.7, m.pitch)
    for a, low, r in [(0.15, -2.6, 1.15), (0.75, 0.6, 1.0), (-0.65, 1.2, 0.9)]:
        out = np.array([np.sin(a), 0, np.cos(a)])
        t.string([out * 3.6 + [0, 4.8, 0], out * 5.3 + [0, 4.2, 0], out * 5.9 + [0, low, 0]], r, m.pitch)
        t.ball(out * 5.9 + [0, low - 0.3, 0], r * 1.25, m.pitch)
    return icon(t, rng, 10, 24, True, 0, 0.8)


def powder(rng):
    """Red keg with a burning fuse."""
    t = Model(425)
    barrel(t, (-0.4, -7.2, 0), 5.0, 11.0, bright_red)
    t.rod((-0.4, 3.0, 0), (-0.4, 3.6, 0), 4.3, m.oak)
    t.string([(-0.4, 3.4, 0), (0.2, 5.4, 0), (2.4, 6.0, 0), (4.0, 5.4, 0)], 0.55)
    t.ball((4.4, 5.4, 0.2), 1.5, m.ember, 1.3)
    t.ball((4.4, 5.4, 1.0), 0.95, m.spark, 1.0)
    t.lamp((4.4, 5.4, 3), (1.0, 0.6, 0.2), 6, 0.9)
    return icon(t, rng, 8, 16, True, 0, 0.6)


def horn(rng):
    t = Model(426)
    way = [np.array([5.9 * np.cos(a) - 0.4, 3.4 + 6.8 * np.sin(a), 0]) for a in np.linspace(np.pi * 1.02, np.pi * 2.02, 15)]
    size = np.linspace(0.8, 3.1, 15)
    for k in range(14):
        d = unit(way[k + 1] - way[k])
        t.rod(way[k] - d * 0.1, way[k + 1] + d * 0.25, size[k], ivory, size[k + 1], tone=1.05, seed=5)
    for k, over in [(4, 0.35), (9, 0.4), (13, 0.5)]:
        d = unit(way[k + 1] - way[k])
        t.rod(way[k], way[k] + d * 1.5, size[k] + over, gold)
    d = unit(way[14] - way[13])
    t.rod(way[14], way[14] + d * 0.35, 2.7, m.soot)
    t.rod(way[0] - unit(way[1] - way[0]) * 1.3, way[0], 1.05, gold, 1.05)
    return icon(t, rng, 12, 22, True, -0.8, -0.4)


def heart(rng):
    t = Model(427)
    for s in (-1, 1):
        lobe, d = np.array([s * 2.9, 2.5, 0]), unit((-s * 2.9, -9.1, 0))
        t.ball(lobe, 3.9, ruby, 1.05)
        t.rod(lobe + d * 1.4, (0, -6.6, 0), 3.64, ruby, 0.4, tone=1.05)
    return icon(t, rng, 0, 0)


def pick_head(t, c, r, middle, half, thick, stuff, steps=18):
    """Bow of iron with two points, around c."""
    c = np.asarray(c, float)
    turn = np.linspace(-1, 1, steps + 1)
    at = [c + r * np.array([np.cos(middle - u * half), np.sin(middle - u * half), 0]) for u in turn]
    size = [thick * max(1 - abs(u) ** 2.2, 0.06) for u in turn]
    for a, b, ra, rb in zip(at, at[1:], size, size[1:]):
        t.rod(a, b, ra, stuff, rb, tone=1.05, seed=3)


def dig(rng):
    t = Model(428)
    t.rod((-5.4, -6.6, 0), (4.0, 5.0, 0), 1.05, m.wood, 0.95, tone=1.1)
    pick_head(t, (-3.2, -3.6, 0), 10.4, np.pi * 0.25, 0.86, 1.55, bright_iron)
    t.block((4.1, 3.9, 0), (3.6, 3.4, 3.4), m.iron, frame((1, 1.2, 0)), 0.3, tone=1.0)
    return icon(t, rng, 8, 0, True)


def build(rng):
    t = Model(429)
    t.rod((-5.6, -6.6, 0), (2.4, 2.6, 0), 1.2, m.wood, 1.0, tone=1.1)
    f = frame((1.0, -1.1, 0))
    t.block((2.6, 2.8, 0), (8.6, 5.0, 4.8), bright_iron, f, 0.4, tone=1.05)
    for s in (-1, 1):
        t.block(np.array([2.6, 2.8, 0]) + f[:, 0] * s * 4.0, (1.4, 5.7, 5.5), bright_iron, f, 0.35, tone=1.15)
    t.block((2.6, 2.8, 0), (2.2, 5.5, 5.3), gold, f, 0.3)
    return icon(t, rng, 18, 8, True)


def dwarf(rng):
    """Face under a helmet, the beard in two braids."""
    t = Model(430)
    t.add(Ball((0, 0.2, 0), np.diag([4.6, 4.4, 4.2])), skin)
    for x, y, r in [(0, -4.0, 3.6), (-2.6, -3.2, 2.8), (2.6, -3.2, 2.8), (0, -5.6, 2.2), (-4.0, -1.0, 1.7), (4.0, -1.0, 1.7)]:
        t.add(Ball((x, y, 1.2), np.diag([r, r * 1.05, r * 0.95])), beard, tone=1.0)
    for s in (-1, 1):
        t.add(Ball((s * 1.7, -1.5, 4.4), frame((1, -0.35 * s, 0)) @ np.diag([2.1, 1.0, 1.0])), beard, tone=1.2)
        t.ball((s * 1.9, 1.1, 3.9), 0.75, m.soot)
        t.ball((s * 1.9 - 0.25, 1.35, 4.45), 0.26, m.spark)
    t.ball((0, 0.0, 4.7), 1.5, skin, 1.12)
    t.turned((0, 2.0, 0), UP, [(0, 5.7), (1.6, 5.5), (3.2, 4.6), (4.6, 3.0), (5.5, 0.9)], bright_iron, tone=1.0)
    t.rod((0, 1.7, 0), (0, 3.1, 0), 6.3, gold)
    t.beam((0, 2.8, 5.4), (0, 6.6, 2.6), 1.5, 1.0, gold, (1, 0, 0))
    t.ball((0, 7.4, 0), 0.8, gold)
    return icon(t, rng, 8, 4)


def goal(rng):
    """Red pennant on a pole."""
    t = Model(431)
    t.rod((-4.6, -7.4, 0), (-4.6, 6.8, 0), 0.85, m.wood, tone=1.1)
    t.ball((-4.6, 6.8, 0), 1.35, gold)
    t.slab([(-4.4, 6.2), (7.2, 5.4), (4.0, 2.0), (-4.4, 2.0)], -0.4, 0.5, bright_red, 0.2, tone=1.1)
    t.slab([(-4.4, 2.1), (4.0, 2.1), (7.2, -1.6), (-4.4, -2.2)], -0.8, 0.1, bright_red, 0.2, tone=0.95)
    for y0, y1, z in [(5.4, 4.7, 0.6), (-1.4, -0.9, 0.2)]:
        t.beam((-4.2, y0, z), (5.6, y1, z), 0.6, 0.3, gold, tone=1.05)
    return icon(t, rng, 8, 6)


def lightning(rng):
    t = Model(432)
    fire = tinted("ff9c10", "fff07c", 0.3, 18, 0.45)
    t.slab([(-1.4, 7.4), (4.8, 7.4), (1.4, 0.8), (-4.6, -0.8)], -1.1, 1.1, fire, 0.35, tone=1.05)
    t.slab([(-0.6, 0.0), (1.6, 2.0), (5.2, 2.0), (-3.4, -7.6)], -1.1, 1.1, fire, 0.35, tone=1.05)
    return icon(t, rng, 16, 8)


def star(rng):
    """Badge of a dwarf who knows a weapon."""
    t = Model(433)
    r = [(7.6 if k % 2 == 0 else 3.5) for k in range(10)]
    pts = [(r[k] * np.sin(k * np.pi / 5), r[k] * np.cos(k * np.pi / 5)) for k in range(10)]
    fire = tinted("ffa814", "fff2a0", 0.4, 18, 0.45)
    for k in range(0, 10, 2):  # slabs are convex: one for each point
        t.slab([(0.0, 0.0), pts[k - 1], pts[k], pts[k + 1]], -1.2, 1.2, fire, 0.3, tone=1.1)
    return icon(t, rng, 10, 6)


ALL = {"star": star, "lightning": lightning, "stone": stone, "coal": lump_coal, "iron_ore": iron_ore, "copper_ore": copper_ore, "wolfram": wolfram, "gold": nuggets, "sulphur": brimstone,
       "boulders": cobble, "iron": iron, "steel": steel, "copper": copper, "pipes": pipes, "crystal": crystals, "food": food, "meals": meals, "beer": beer,
       "wood": wood, "beams": beams, "blocks": blocks, "gears": gears, "bolts": bolts, "pitch": pitch, "powder": powder, "horn": horn, "heart": heart,
       "dig": dig, "build": build, "dwarf": dwarf, "goal": goal}
