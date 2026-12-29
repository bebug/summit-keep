"""The traps, built from parts in model.py. All of them look to the left, where the elves are."""
import numpy as np

import model as m
from model import Ball, Cone, Model, frame, unit
from cast import rgb

TRAP = (-20, -36, 40, 40)
BRIGHT = 1.3  # the back wall of a cave is dark, and so is much of the wood
FIRE = (1.0, 0.50, 0.18)


def rockfall(rng):
    """Hopper of planks full of rocks, tilted towards a chute. A gate on a rope holds them back."""
    t = Model(11)
    for z in (-5.2, 5.2):
        t.beam((-7.5, 0, z), (-7.5, 19, z), 2.1, 2.1, m.oak)
        t.beam((13, 0, z), (13, 22, z), 2.1, 2.1, m.oak)
        t.beam((-9, 1.0, z), (15, 1.0, z), 2.0, 1.8, m.wood)
        t.beam((-6.5, 3, z + 0.3), (12.5, 13.5, z + 0.3), 1.5, 1.2, m.wood)
        t.rivets([(-7.5, 3.0, z + 1.3), (13, 13.6, z + 1.3), (-7.5, 1, z + 1.2), (13, 1, z + 1.2)], 0.45)
    # the hopper: wider at the top, its floor falls to the left
    for z, side in ((-6.0, -1), (6.0, 1)):
        for k in range(4):
            y = 12.6 + k * 3.25
            low = -9.0 - 0.75 * k
            high = 14.2 + 0.45 * k
            t.beam((low, y - 0.4, z + side * 0.42 * k), (high, y + 1.5, z + side * 0.42 * k), 3.1, 0.9, m.wood)
        for x in (-6.5, 2.6, 11.6):
            t.beam((x, 11.4, z + side * 0.5), (x, 26.2, z + side * 1.9), 1.5, 0.45, m.iron, (1, 0, 0))
            t.rivets([(x, 13 + 3.2 * k, z + side * (1.0 + 0.40 * k)) for k in range(4)], 0.42)
    t.beam((14.8, 13.5, 0), (16.2, 27, 0), 0.9, 13.5, m.wood, (1, 0, 0))
    for z in (-7.6, 7.6):
        t.beam((-11.8, 24.9, z), (16.4, 27.2, z), 1.0, 1.0, m.iron)
    t.beam((-9, 11.6, 0), (14, 13.6, 0), 1.0, 11.5, m.oak)
    for x, y, z, r in [(-7, 24.6, 3, 3.6), (-1, 26, 4.2, 3.9), (5.4, 26, 3.8, 3.5), (11, 27, 3.4, 3.7), (-5, 25.6, -3.5, 3.6), (1.6, 27.4, -2.4, 4.2),
                       (8, 28, -2.5, 4.1), (-3, 28.4, 0.6, 2.9), (4.2, 29.3, 1.2, 3.0), (13, 26.6, -3.6, 3.0), (-9.4, 23.4, 0, 2.6), (9.8, 29.4, 1.6, 2.4)]:
        t.rock((x, y - 0.6, z), r, faces=18)
    # chute with raised sides, and the gate
    t.beam((-7.4, 13.0, 0), (-18.6, 6.6, 0), 0.9, 8.6, m.wood)
    for z in (-4.6, 4.6):
        t.beam((-7.4, 14.0, z), (-18.8, 7.6, z), 2.6, 0.8, m.oak)
        t.beam((-13, 0, z), (-13, 9.6, z), 1.6, 1.6, m.oak)
    t.beam((-18.3, 7.1, -4.6), (-18.3, 7.1, 4.6), 1.2, 0.5, m.iron)
    t.rock((-11.8, 12.4, 0.6), 2.3, faces=16)
    t.beam((-10.4, 13.2, 0), (-11.2, 21.4, 0), 0.8, 8.4, m.iron, (1, 0, 0))
    t.string([(-11.2, 21.2, 0), (-11.4, 27.6, 0), (-9, 29.6, 5.6), (13.2, 23.4, 8.6), (16.2, 18.5, 8)], 0.36)
    t.crank((13.4, 11, 7.4), (17.2, 19.4, 7.4), (0.8, 1.9, 0))
    return t.picture(rng, TRAP, bright=BRIGHT)


def thrower(rng):
    """Heavy ballista on a trestle: steel arms in bundles of twisted rope, a windlass behind."""
    t = Model(12)
    for z in (-5, 5):
        t.beam((-8, 0.8, z), (11, 0.8, z), 1.7, 1.9, m.oak)
        t.beam((-7, 1, z), (0.4, 14, z * 0.42), 1.9, 1.7, m.wood)
        t.beam((9.4, 1, z), (1.8, 14, z * 0.42), 1.9, 1.7, m.wood)
        t.rivets([(-6.6, 1.8, z + 1.1), (9, 1.8, z + 1.1)], 0.45)
    t.beam((-7, 1, -5.5), (-7, 1, 5.5), 1.4, 1.4, m.oak)
    t.beam((9.4, 1, -5.5), (9.4, 1, 5.5), 1.4, 1.4, m.oak)
    t.rod((1.1, 10, 0), (1.1, 16, 0), 2.0, m.iron)
    # everything that aims lies in this frame, nose slightly up
    f = frame((-1, 0.10, 0))
    o = np.array([1.4, 17.4, 0])
    at = lambda x, y, z: tuple(o + f[:, 0] * x + f[:, 1] * y + f[:, 2] * z)
    t.beam(at(-14.4, 0, 0), at(13.6, 0, 0), 2.7, 3.2, m.wood)
    t.beam(at(-13.4, 1.6, 0), at(13.8, 1.6, 0), 0.7, 1.7, m.oak)
    for x in (-11, -4.5, 3):
        t.block(at(x, 0, 0), (1.1, 3.1, 3.6), m.iron, f)
        t.rivets([at(x, 0, 1.9), at(x, 0, -1.9)], 0.42)
    # the bow stands upright: three layers of steel on each arm, lashed to the nose with rope
    t.block(at(9.4, 0.8, 0), (3.4, 7.6, 4.6), m.iron, f, 0.4)
    t.rivets([at(x, y, 2.4) for x in (8.4, 10.4) for y in (-2.2, 3.8)], 0.5, m.brass)
    tips = []
    for side in (-1, 1):
        arm = lambda u: np.array(at(10.4 + 1.2 * u - 9.6 * u ** 2.3, 0.8 + side * (2.6 + 10.2 * u), 0))
        for layer, (long_, wide) in enumerate([(1.0, 2.0), (0.72, 2.5), (0.45, 3.0)]):
            us = np.linspace(0, long_, 25)
            for k, u in enumerate(us[:-1]):
                p, q = arm(u), arm(us[k + 1])
                back = np.cross(unit(q - p), (0, 0, 1)) * side * -0.95 * layer
                t.beam(p + back - unit(q - p) * 0.45, q + back + unit(q - p) * 0.45, 0.95, wide - 0.8 * u, m.steel, np.cross(unit(q - p), (0, 0, 1)), 0.18, 1.0 - 0.10 * layer)
        for u in (0.12, 0.42, 0.68):
            p, q = arm(u), arm(u + 0.07)
            t.beam(p, q, 2.6 - u, 3.4 - u, m.iron, np.cross(unit(q - p), (0, 0, 1)))
        t.ball(arm(1.0), 1.0, m.brass)
        tips.append(arm(1.0))
    for k in range(5):
        t.ring(at(8.2 + 0.62 * k, 0.8, 0), tuple(f[:, 0]), 3.1, 0.36, m.rope, steps=18)
    nock = at(-7.6, 2.5, 0)
    for tip in tips:
        t.string([tip, nock], 0.36)
    t.block(at(-8.4, 2.6, 0), (2.4, 1.7, 2.3), m.iron, f)
    # the bolt in its groove
    t.rod(at(-7.4, 2.6, 0), at(14.0, 2.6, 0), 0.62, m.pale)
    t.rod(at(14.0, 2.6, 0), at(18.6, 2.6, 0), 1.35, m.steel, 0.05)
    t.rod(at(13.0, 2.6, 0), at(14.2, 2.6, 0), 0.85, m.brass)
    for a in (0.5, 2.6, 4.7):
        way = f[:, 1] * np.cos(a) + f[:, 2] * np.sin(a)
        t.beam(np.array(at(-6.6, 2.6, 0)) + way * 1.1, np.array(at(-2.8, 2.6, 0)) + way * 0.9, 1.5, 0.22, m.feather, way, 0.08)
    # windlass
    for z in (-3, 3):
        t.beam(at(-13.6, -1.0, z), at(-13.6, 3.4, z), 2.2, 0.8, m.oak, f[:, 0])
    t.rod(at(-13.6, 2.2, -4.4), at(-13.6, 2.2, 5.4), 1.0, m.wood)
    t.string([at(-13.6 + 0.0, 3.1, -1.2), at(-9.4, 2.8, -0.5)], 0.3)
    for z in (-1.8, -1.0, -0.2, 0.6, 1.4):
        t.ring(at(-13.6, 2.2, z), (0, 0, 1), 1.15, 0.36, m.rope, steps=14)
    t.gear(at(-13.6, 2.2, 4.0), (0, 0, 1), 2.5, 0.9, m.iron, 12)
    hub = np.array(at(-13.6, 2.2, 5.6))
    for a in (0.5, 2.07, 3.64, 5.21):
        way = np.array([np.cos(a), np.sin(a), 0])
        t.rod(hub, hub + way * 4.1, 0.42, m.wood)
        t.ball(hub + way * 4.2, 0.72, m.red)
    t.ball(hub, 0.9, m.brass)
    return t.picture(rng, TRAP, bright=BRIGHT)


def roller(rng):
    """A boulder as big as a dwarf on two sloping rails, held by a bar on a chain."""
    t = Model(13)
    for z in (-6, 6):
        t.beam((-13, 0, z), (-13, 6.0, z), 2.2, 2.2, m.oak)
        t.beam((13, 0, z), (13, 14.6, z), 2.2, 2.2, m.oak)
        t.beam((-15, 1, z), (15.4, 1, z), 1.8, 1.8, m.oak)
        t.beam((-3, 1.4, z), (12.4, 11.4, z), 1.5, 1.3, m.wood)
        t.beam((-18.4, 5.6, z * 0.80), (16, 14.8, z * 0.80), 2.5, 2.3, m.wood)
        t.beam((-18.4, 7.1, z * 0.80), (16, 16.3, z * 0.80), 0.45, 1.6, m.iron)
        t.rivets([(-13, 6.4, z + 0.2), (13, 13.6, z + 0.2), (-3, 2.0, z + 0.9)], 0.5)
    for x in (-16.5, 14.5):
        t.beam((x, 5.4 + (x + 18.4) * 0.267, -5.6), (x, 5.4 + (x + 18.4) * 0.267, 5.6), 1.6, 1.6, m.oak)
    t.rock((1.6, 21.0, 0), 10.6, faces=70, rough=0.10, bevel=0.55, tone=1.05)
    # the bar that holds it, iron shod, hinged on the near rail
    for z in (-4.8, 4.8):
        t.beam((-10.6, 6.8, z), (-9.2, 17.6, z), 1.7, 1.5, m.wood, (1, 0, 0))
        t.block((-9.3, 16.8, z), (2.3, 2.3, 2.1), m.iron)
    t.rod((-9.2, 15.0, -6.6), (-9.2, 15.0, 6.6), 1.15, m.iron)
    for z in (-2.4, 0, 2.4):
        t.ring((-9.2, 15.0, z), (0, 0, 1), 1.15, 0.38, m.rope, steps=12)
    # chain to the gear
    a, b = np.array([-9.2, 15.0, 6.4]), np.array([10.6, 7.2, 8.2])
    n = 13
    for k in range(n):
        u = (k + 0.5) / n
        p = a + (b - a) * u - np.array([0, 4.6 * u * (1 - u), 0])
        d = unit(b - a - np.array([0, 4.6 * (1 - 2 * u), 0]))
        t.ring(p, np.cross(d, (0, 0, 1)) if k % 2 else (0, 0, 1), 0.78, 0.26, m.iron, steps=9)
    t.rod((11, 7.4, 5), (11, 7.4, 10), 0.8, m.iron)
    t.gear((11, 7.4, 8.6), (0, 0, 1), 3.5, 1.3, m.brass, 13)
    t.gear((5.8, 4.9, 8.6), (0, 0, 1), 1.7, 1.2, m.iron, 8, 0, 0.2)
    t.crank((11, 7.4, 10), (15.8, 11.6, 10), (0, 0, 2.4))
    return t.picture(rng, TRAP, bright=BRIGHT)


def trapdoor(rng):
    """Winch in a frame of beams. Two ropes run over pulleys up to the hatch, a stone pulls against them."""
    t = Model(14)
    for z in (-4.6, 4.6):
        for x in (-13.4, 13.4):
            t.beam((x, 0, z), (x, 28.4, z), 2.3, 2.1, m.oak)
            t.rivets([(x, 27.6, z + 2.2), (x, 1.2, z + 1.2)], 0.5)
            t.beam((x, 21.5, z), (x * 0.52, 28.2, z), 1.5, 1.3, m.wood)
        t.beam((-16, 29.6, z), (16, 29.6, z), 2.5, 2.3, m.wood)
        t.beam((-15.4, 0.9, z), (15.4, 0.9, z), 1.8, 1.9, m.oak)
        for x in (-9.6, 9.6):
            t.beam((x, 1, z * 0.86), (x, 13.4, z * 0.86), 1.9, 1.5, m.wood)
        for x in (-13.4, 13.4):
            t.block((x, 28.6, z), (3.0, 1.0, 2.7), m.iron)
    for x in (-15, 15):
        t.beam((x, 29.4, -5.4), (x, 29.4, 5.4), 1.6, 1.6, m.oak)
    # drum
    t.rod((-12, 11.4, 0), (15.8, 11.4, 0), 0.9, m.iron)
    t.turned((-8.4, 11.4, 0), (1, 0, 0), [(0, 3.6), (0.9, 3.6), (0.95, 2.5), (15.8, 2.5), (15.9, 3.6), (16.8, 3.6)], m.wood, sharp=True)
    for k in range(5):
        for side in (-1, 1):
            t.ring((side * (2.4 + k * 0.92), 11.4, 0), (1, 0.02, 0), 2.85, 0.46, m.rope, steps=20)
    # pulleys and ropes
    for x in (-4.4, 4.4):
        t.rod((x, 24.8, -1.3), (x, 24.8, 1.3), 2.3, m.iron, cut=[Cone((x, 24.8, -3), (x, 24.8, 3), 1.5, 1.5)])
        t.rod((x, 24.8, -1.7), (x, 24.8, 1.7), 0.75, m.brass)
        for k in range(3):
            w = np.array([np.cos(k * 2.09 + 0.5), np.sin(k * 2.09 + 0.5), 0])
            t.beam((x, 24.8, 0), np.array([x, 24.8, 0]) + w * 1.7, 0.6, 0.8, m.iron)
        t.beam((x, 24.4, 1.9), (x, 29.0, 1.9), 1.2, 0.5, m.iron, (1, 0, 0))
        side = np.sign(x)
        t.string([(side * 4.2, 13.6, 1.9), (x + side * 2.2, 24.8, 0.4)], 0.42)
        t.string([(x - side * 2.2, 24.8, 0.2), (x - side * 2.2, 31.4, 0.2)], 0.42)
    # counterweight
    t.string([(0, 14.2, 0.4), (0, 9.4, 3.0)], 0.38)
    t.ring((0, 8.3, 3.2), (0, 0, 1), 1.0, 0.32, m.iron, steps=14)
    t.rock((0, 4.6, 3.2), 3.5, flat=0.9, faces=16)
    t.beam((0, 1.2, 6.2), (0, 7.8, 4.4), 1.0, 0.4, m.iron, (1, 0, 0))
    # gears and crank
    t.gear((12.0, 11.4, 6.4), (0, 0, 1), 4.0, 1.3, m.iron, 14, 5)
    t.rod((12, 11.4, 0), (12, 11.4, 7.6), 0.9, m.iron)
    t.gear((8.0, 7.4, 6.4), (0, 0, 1), 1.6, 1.3, m.brass, 8, 0)
    t.crank((8, 7.4, 7.8), (4.6, 3.2, 7.8), (0, 0, 2.6))
    return t.picture(rng, TRAP, bright=BRIGHT)


def spout(rng):
    """Iron cauldron of pitch over glowing coals, tipped so that it runs out of the long beak."""
    t = Model(15)
    for z in (-8.6, 8.6):
        t.beam((-7, 0, z), (1.6, 19.4, z * 0.96), 2.0, 1.7, m.oak)
        t.beam((10.4, 0, z), (2.4, 19.4, z * 0.96), 2.0, 1.7, m.wood)
        t.beam((-5.4, 5, z), (8.8, 5, z), 1.4, 1.2, m.wood)
        t.block((2, 19.2, z * 0.96), (3.6, 3.0, 2.3), m.iron)
        t.rivets([(-5, 5, z + 0.9), (8.4, 5, z + 0.9)], 0.45)
    # cauldron, its axis leans to the left
    tip = unit((-0.36, 1, 0))
    foot = np.array([4.9, 10.2, 0])
    shape = [(0, 1.5), (0.5, 3.6), (1.4, 5.4), (3.0, 7.0), (5.2, 7.9), (7.6, 8.0), (9.8, 7.5), (11.2, 7.1), (11.8, 7.6), (12.9, 7.7)]
    hollow = [Cone(foot + tip * 9.2, foot + tip * 16, 6.5, 6.6)]
    t.turned(foot, tip, shape, m.iron, hollow, 0.82)
    t.rod(foot + tip * 6.6, foot + tip * 7.7, 8.25, m.iron, tone=1.2)
    f = frame(tip)
    for k in range(20):
        a = k * np.pi / 10
        t.rivets([foot + tip * 7.15 + (f[:, 1] * np.cos(a) + f[:, 2] * np.sin(a)) * 8.25], 0.42)
    t.ring(foot + tip * 12.9, tip, 7.1, 0.75, m.iron, steps=36)
    # the pitch in it, with bubbles
    t.rod(foot + tip * 9.0, foot + tip * 11.4, 6.55, m.pitch, tone=1.0)
    for x, z, r in [(1.5, 2.6, 1.1), (-1.6, 3.8, 0.8), (3.2, -1.2, 0.9), (-2.8, 0.6, 1.2), (0.4, -3.4, 0.8)]:
        t.ball(foot + tip * 11.3 + f[:, 1] * x + f[:, 2] * z, r, m.pitch, 1.6)
    t.rod((2.0, 19.2, -9.4), (2.0, 19.2, -7), 1.2, m.brass)
    t.rod((2.0, 19.2, 7), (2.0, 19.2, 10.4), 1.2, m.brass)
    # beak: an open gutter with pitch in it
    a, b = np.array([-6.6, 20.6, 0]), np.array([-17.4, 16.4, 0])
    g = frame(b - a)
    for z in (-1, 1):
        t.beam(a + g[:, 2] * z * 2.0, b + g[:, 2] * z * 1.4, 2.4, 0.6, m.iron)
    t.beam(a - g[:, 1] * 1.1, b - g[:, 1] * 1.1, 0.7, 4.2, m.iron)
    t.rod(a, b + unit(b - a) * 0.6, 1.35, m.pitch, 1.05, tone=1.0)
    t.string([b + [-0.4, 0, 0], b + [-1.2, -1.4, 0], b + [-1.35, -5.0, 0]], 0.75, m.pitch)
    t.ball(b + [-1.35, -5.6, 0], 1.0, m.pitch)
    t.ball(b + [-1.2, -9.0, 0], 0.62, m.pitch)
    t.string([foot + tip * 8.4 + [-7.6, 0, 7.0 * 0.4], foot + tip * 6 + [-8.6, 0, 3.2], foot + tip * 3.6 + [-7.4, 0, 3.4]], 0.5, m.pitch)
    # brazier
    t.turned((2.4, 0, 0), (0, 1, 0), [(0, 3.6), (0.7, 3.2), (1.6, 3.4), (4.4, 6.0), (5.2, 6.2)], m.iron, [Cone((2.4, 2.4, 0), (2.4, 6, 0), 3.4, 5.9)], 0.8)
    for k in range(26):
        q = t.rng.uniform(-1, 1, 2) * 4.4
        t.rock((2.4 + q[0], 4.6 + 0.12 * (4 - abs(q[0])), q[1]), t.rng.uniform(1.0, 1.6), m.ember if k % 3 else m.soot, faces=10, tone=1.0)
    t.lamp((2.4, 7.0, 3.0), FIRE, 9.0, 1.7)
    # chain and lever to tip it
    t.crank((2.0, 19.2, 10.2), (13.6, 13.4, 10.2), (2.2, -1.1, 0))
    return t.picture(rng, TRAP, bright=BRIGHT)


def steam(rng):
    """Copper boiler on a hearth of bricks. The horn to the left is as wide as an elf."""
    t = Model(16)
    c = np.array([5.0, 0, 0])
    # hearth
    for row in range(3):
        for k in range(18):
            a = (k + 0.5 * (row % 2)) * np.pi / 9
            if row < 2 and np.cos(a - 1.35 * np.pi) > 0.93:
                continue  # the door of the fire
            way = np.array([np.cos(a), 0, -np.sin(a)])
            t.block(c + way * 7.4 + [0, 1.1 + row * 2.15, 0], (2.5, 2.0, 2.4), m.brick if (k * 7 + row) % 3 else m.stone, frame(np.cross((0, 1, 0), way)), 0.3)
    t.rod(c + [0, 0.1, 0], c + [0, 5, 0], 6.6, m.soot)
    door = np.array([np.cos(1.35 * np.pi), 0, -np.sin(1.35 * np.pi)])
    for k in range(16):
        q = t.rng.uniform(-1, 1, 2)
        t.rock(c + door * (7.0 + 0.6 * q[1]) + np.cross((0, 1, 0), door) * q[0] * 1.9 + [0, 0.8 + 0.7 * abs(q[1]), 0], 0.9, m.ember, faces=9, tone=1.0)
    t.ball(c + door * 6.0 + [0, 2.2, 0], 2.3, m.ember, 1.0)
    t.lamp(c + door * 9.0 + [0, 2.4, 0], FIRE, 6.0, 1.8)
    # boiler
    body = [(0, 6.6), (0.8, 7.3), (2.4, 7.6), (9.6, 7.6), (11.4, 7.2), (13.0, 6.2), (14.4, 4.6), (15.3, 2.7), (15.6, 1.6)]
    base = c + [0, 6.4, 0]
    t.turned(base, (0, 1, 0), body, m.copper)
    for y in (1.6, 8.6):
        t.rod(base + [0, y, 0], base + [0, y + 1.3, 0], 7.95, m.brass, tone=0.85)
        for k in range(22):
            a = k * np.pi / 11
            t.rivets([base + [np.cos(a) * 7.95, y + 0.65, np.sin(a) * 7.95]], 0.40, m.brass)
    t.beam(base + [7.0, 2, 3.2], base + [7.0, 9, 3.2], 0.5, 0.8, m.copper, (0, 0, 1))
    # steam pipe and horn
    top = base + [0, 15.2, 0]
    bend = [top + [0, 0, 0], top + [0, 2.0, 0]] + [top + [-3 + 3 * np.cos(a), 2 + 3 * np.sin(a), 0] for a in np.linspace(0.3, np.pi / 2, 6)] + [top + [-7.2, 5, 0]]
    turn2 = bend[-1]
    bend += [turn2 + [-2.6 * np.sin(a), -2.6 + 2.6 * np.cos(a), 0] for a in np.linspace(0.3, 1.1, 4)]
    bend.append(bend[-1] + unit((-1, -1.1, 0)) * 2.0)
    t.string(bend, 1.75, m.copper)
    t.rod(top + [0, 0.2, 0], top + [0, 1.5, 0], 2.5, m.brass)
    t.rod(top + [-5.4, 5, 0], top + [-4.2, 5, 0], 2.35, m.brass)
    nose = bend[-1]
    way = unit((-1, -0.42, 0))
    horn = [(-1.4, 1.9), (0.6, 2.0), (2.4, 2.5), (4.2, 3.5), (5.8, 5.0), (7.0, 6.5)]
    t.turned(nose, way, horn, m.copper, [Cone(nose + way * 2.2, nose + way * 5.2, 1.6, 4.0), Cone(nose + way * 5.0, nose + way * 7.3, 3.8, 6.4)], 1.05)
    t.ring(nose + way * 7.0, way, 6.4, 0.55, m.brass, steps=32)
    t.beam(nose + way * 2.6 + [0, -2, 0], (-6.8, 0, 0), 1.3, 1.3, m.iron, (1, 0, 0))
    t.beam((-9, 0.5, 0), (-4.6, 0.5, 0), 1.0, 5, m.iron)
    # gauge
    g = base + [-2.6, 5.7, 7.6]
    look = unit((-0.33, 0.05, 1))
    t.rod(g - look * 0.6, g + look * 0.9, 2.5, m.brass)
    t.rod(g + look * 0.5, g + look * 1.05, 2.0, m.cloth, tone=1.1)
    f = frame(look)
    for k in range(7):
        a = np.radians(-120 + 40 * k)
        d = f[:, 1] * np.cos(a) + f[:, 2] * np.sin(a)
        t.beam(g + look * 1.05 + d * 1.35, g + look * 1.05 + d * 1.85, 0.22, 0.2, m.red if k > 4 else m.soot, look, 0.05)
    d = f[:, 1] * 0.75 - f[:, 2] * 0.65
    t.beam(g + look * 1.15 - d * 0.4, g + look * 1.15 + d * 1.5, 0.32, 0.25, m.red, look, 0.05)
    # valve wheel and a small safety valve
    v = base + [4.6, 12.4, 4.4]
    t.rod(v, v + unit((0.55, 0.5, 0.7)) * 3.0, 0.6, m.brass)
    e = v + unit((0.55, 0.5, 0.7)) * 3.0
    t.ring(e, (0.55, 0.5, 0.7), 2.3, 0.46, m.red, steps=24)
    f = frame((0.55, 0.5, 0.7))
    for k in range(3):
        a = k * np.pi / 3
        d = (f[:, 1] * np.cos(a) + f[:, 2] * np.sin(a)) * 2.2
        t.rod(e - d, e + d, 0.28, m.red)
    t.ball(e, 0.7, m.brass)
    return t.picture(rng, TRAP, bright=BRIGHT)


def keg(t, foot, axis, r, high):
    """Powder keg: red staves with iron hoops."""
    foot, axis = np.asarray(foot, float), unit(axis)
    f = frame(axis)
    prof = lambda u: r * (0.80 + 0.20 * np.sin(np.pi * u))
    n = 12
    for k in range(n):
        a = k * 2 * np.pi / n
        out = f[:, 1] * np.cos(a) + f[:, 2] * np.sin(a)
        tone = t.rng.uniform(0.82, 1.12)
        for j in range(5):
            u0, u1 = j / 5, (j + 1) / 5
            p, q = foot + axis * high * u0 + out * (prof(u0) - 0.35), foot + axis * high * u1 + out * (prof(u1) - 0.35)
            t.beam(p, q + unit(q - p) * 0.1, 0.7, 2 * np.pi * r / n * 1.02, m.paintwork, out, 0.16, tone)
    t.rod(foot + axis * high * 0.05, foot + axis * high * 0.93, r * 0.76, m.wood)
    for u in (0.13, 0.36, 0.64, 0.87):
        t.rod(foot + axis * high * (u - 0.035), foot + axis * high * (u + 0.035), prof(u) + 0.22, m.iron, cut=[Cone(foot - axis, foot + axis * (high + 1), prof(u) - 0.3, prof(u) - 0.3)], tone=0.9)


def blast(rng):
    """Bronze mortar on a sledge, its mouth to the left, kegs of powder behind and a burning fuse."""
    t = Model(17)
    for z in (-5.4, 5.4):
        t.beam((-15.4, 1.3, z), (17, 1.3, z), 2.6, 2.4, m.oak)
        t.slab([(-10, 2.4), (3.4, 2.4), (1.6, 9.6), (-3.4, 11.4), (-7.6, 9.4)], z - 1.0, z + 1.0, m.wood)
        t.beam((-9, 3.0, z + 1.2), (2.6, 3.0, z + 1.2), 1.0, 0.4, m.iron)
        t.rivets([(-8, 3, z + 1.5), (-3, 3, z + 1.5), (1.8, 3, z + 1.5)], 0.45)
    for x in (-12.5, -1, 14.5):
        t.beam((x, 1.5, -6), (x, 1.5, 6), 1.6, 2.2, m.oak)
    # barrel
    way = unit((-1, 0.20, 0))
    foot = np.array([2.6, 11.0, 0])
    prof = [(-1.6, 1.2), (-1.0, 3.2), (0, 4.6), (1.2, 5.2), (5, 5.0), (9.6, 5.5), (13.6, 6.5), (17.0, 8.2), (18.0, 8.6)]
    bore = [Cone(foot + way * 5, foot + way * 15.2, 4.4, 4.7), Cone(foot + way * 15, foot + way * 18.6, 4.7, 7.6)]
    t.turned(foot, way, prof, m.bronze, bore)
    for a, r in ((1.4, 5.6), (7.4, 5.7), (13.0, 6.8)):
        t.rod(foot + way * a, foot + way * (a + 1.3), r, m.iron, cut=bore)
    f = frame(way)
    for a, r in ((2.05, 5.6), (8.05, 5.7), (13.65, 6.8)):
        t.rivets([foot + way * a + (f[:, 1] * np.cos(k * np.pi / 7) + f[:, 2] * np.sin(k * np.pi / 7)) * r for k in range(14)], 0.42, m.brass)
    t.ring(foot + way * 17.8, way, 8.0, 0.85, m.bronze, steps=36)
    t.ball(foot - way * 2.4, 1.5, m.bronze)
    t.rod((-3.2, 10.6, -7.4), (-3.2, 10.6, 7.4), 1.5, m.bronze)
    t.block((-3.2, 11.6, 5.4), (4.2, 1.0, 2.6), m.iron)
    t.rod(foot + way * 5.0, foot + way * 13.4, 4.55, m.soot, tone=1.0)
    # kegs
    keg(t, (11.8, 2.6, 2.6), (0, 1, 0), 4.3, 9.6)
    keg(t, (13.4, 2.6, -4.2), (0, 1, 0), 4.0, 9.2)
    keg(t, (12.2, 12.2, 0.2), (0.05, 1, 0), 3.9, 8.8)
    # fuse from the upper keg into the barrel
    top = np.array([12.4, 21.2, 0.2])
    t.string([top, top + [0.2, 2.2, 0.4], top + [-1.6, 4.0, 1.0], top + [-4.4, 3.4, 1.4], top + [-6.6, 0.8, 1.4], top + [-8.0, -2.6, 1.0], foot + way * 0.8 + [0, 4.8, 0.6]], 0.42)
    end = top + [-1.6, 4.0, 1.0]
    t.ball(end + [0, 0.3, 0.4], 0.95, m.spark)
    for k in range(9):
        a = k * 0.7 + 0.2
        d = np.array([np.cos(a), np.sin(a), 0.2]) * (1.9 + 1.2 * (k % 2))
        t.rod(end + [0, 0.3, 0.6] + d * 0.45, end + [0, 0.3, 0.6] + d, 0.26, m.spark, 0.05)
    t.lamp(end + [0, 0.4, 2.0], (1.0, 0.75, 0.35), 8.0, 1.5)
    return t.picture(rng, TRAP, bright=BRIGHT)


def prism(rng):
    """Cut crystal that glows from within, hung in rings of brass, with a lens in front."""
    t = Model(18)
    c = np.array([0.8, 18.0, 0])
    # plinth: two steps and a carved block
    t.block((1, 1.1, 0), (22, 2.2, 13), m.stone, bevel=0.35)
    t.block((1, 3.0, 0), (17.6, 1.8, 10.4), m.stone, bevel=0.35)
    t.turned((1, 3.8, 0), (0, 1, 0), [(0, 4.8), (0.7, 4.8), (1.1, 3.6), (2.0, 2.9), (2.8, 3.4), (3.1, 3.7), (3.6, 3.7)], m.brass)
    for x in (-8.2, 10.2):
        t.rivets([(x, 1.2, 6.6), (x, 3.0, 5.4)], 0.5, m.brass)
    for x in (-5.6, -1.2, 3.2, 7.6):  # runes
        t.beam((x, 0.6, 6.55), (x + 0.4, 1.8, 6.55), 0.4, 0.2, m.glass, (1, 0, 0), 0.05)
        t.beam((x + 0.4, 1.8, 6.55), (x + 1.4, 1.2, 6.55), 0.4, 0.2, m.glass, (0, 0, 1), 0.05)
    # the stone: a double cone with eight sides, a girdle and a flat face to the left
    n, d = [], []
    for k in range(8):
        a = (k + 0.5) * np.pi / 4
        for lift, far in ((0.62, 6.1), (-0.72, 6.0), (0.0, 6.7), (1.55, 7.2), (-1.8, 7.4)):
            q = unit((np.cos(a + 0.2 * lift), lift, np.sin(a + 0.2 * lift)))
            n.append(q)
            d.append(far * (1.0 if lift else 0.98))
    n, d = np.array(n), np.array(d)
    t.add(m.Planes(n, d + n @ c, c, 11, 0.09), m.crystal, np.eye(3), c, tone=1.0)
    for a in ((0.5, 2.6), (2.4, 1.9), (4.2, 2.3)):  # smaller ones at its foot
        at = np.array([1 + np.cos(a[0]) * 6.4, 3.8, np.sin(a[0]) * 3.8])
        up = unit((np.cos(a[0]) * 0.5, 1, 0.3))
        t.turned(at, up, [(0, 0.9), (a[1] * 0.9, 1.0), (a[1] * 1.7, 0.05)], m.crystal, sharp=True)
    # rings: one fixed, one that turns
    t.ring(c, (0.10, 0, 1), 11.0, 0.95, m.brass, steps=56)
    t.ring(c, (1, 0.25, 0.55), 9.5, 0.62, m.brass, steps=48)
    for k in range(12):
        a = k * np.pi / 6
        t.rivets([c + [np.cos(a) * 11.0, np.sin(a) * 11.0, 0.9]], 0.5, m.brass)
    for a in (40, 140, 220, 320):  # claws
        a = np.radians(a)
        w = np.array([np.cos(a), np.sin(a), 0])
        t.rod(c + w * 11.0, c + w * 6.6, 0.85, m.brass, 0.35)
        t.ball(c + w * 6.7, 0.65, m.brass)
    t.rod(c + [0, -11.6, 0], c + [0, -10, 0], 1.7, m.brass)
    # lens on an arm
    l = np.array([-14.4, 18.4, 0])
    t.ring(l, (1, 0, 0), 4.6, 0.75, m.brass, steps=32)
    t.add(Ball(l, np.diag([1.1, 4.3, 4.3])), m.glass, np.eye(3), l, tone=0.95)
    t.string([l + [0, -5.0, 0], l + [0.6, -8.4, 0], l + [4, -11.2, 0], (-3, 5.6, 0)], 0.8, m.brass)
    t.gear((-4.6, 6.6, 3.6), (0, 0, 1), 2.1, 0.9, m.brass, 11)
    t.gear((8.0, 7.0, 4.2), (0, 0, 1), 2.7, 0.9, m.iron, 12)
    t.crank((8.0, 7.0, 5.2), (11.8, 9.8, 5.2), (0, 0, 2.0))
    t.lamp(c + [-1, 0, 9], (0.35, 0.85, 1.0), 9.0, 0.6)
    t.lamp(c + [0, -7, 5], (0.35, 0.85, 1.0), 6.5, 0.7)
    return t.picture(rng, TRAP, bright=BRIGHT)


def hatch(rng):
    """Closed hatch, lies on the path. Origin at the middle of its upper edge."""
    t = Model(21)
    for k in range(6):
        x = -9.0 + k * 3.6
        t.block((x, -0.6, 0), (7.4, 1.9, 3.45), m.wood, frame((0, 0, 1)))
    for z in (-2.2, 2.6):
        t.block((0, 0.45, z), (21.6, 0.4, 1.1), m.iron)
        t.rivets([(-9 + k * 3.6, 0.7, z) for k in range(6)], 0.36)
    for x in (-11.6, 11.6):
        t.block((x, -0.8, 0), (2.5, 3.0, 8.4), m.stone, bevel=0.4)
        t.rod((x * 0.93, 0.7, -3.4), (x * 0.93, 0.7, 3.9), 0.55, m.iron)
    t.ring((0, 0.9, 0.3), (0, 1, 0.2), 1.3, 0.3, m.brass, steps=18)
    return t.picture(rng, (-14, -4, 28, 10), 16, 2, 0, 24, 0.8)


def hatch_open(rng):
    """The same hatch with both flaps down, and what waits below."""
    t = Model(22)
    for row in range(4):
        for k in range(5 - row % 2):
            x0, x1 = max(-13.4 + k * 6 + 3 * (row % 2), -10.8), min(-7.5 + k * 6 + 3 * (row % 2), 10.8)
            t.block(((x0 + x1) / 2, -1.6 - row * 3.7, -4.4), (x1 - x0, 3.5, 1.2), m.stone, bevel=0.3, tone=0.42 - 0.06 * row)
    t.block((0, -8, -5.4), (21.6, 15.6, 1), m.soot, tone=1.0)
    t.block((0, -14.6, 0), (21.6, 1.6, 9), m.oak, tone=0.6)
    for side in (-1, 1):
        for k in range(2):
            t.beam((side * 10.2, 0.2, -1.9 + 3.8 * k), (side * 8.0, -10.6, -1.9 + 3.8 * k), 1.5, 3.7, m.wood, (1, 0, 0))
        for u in (0.25, 0.75):
            t.beam((side * (9.4 - 2.2 * u), -10.8 * u, -3.9), (side * (9.4 - 2.2 * u), -10.8 * u, 3.9), 1.1, 0.5, m.iron)
        t.block((side * 11.7, -0.8, 0), (2.5, 3.0, 8.4), m.stone, bevel=0.4)
        t.rod((side * 10.7, 0.7, -3.4), (side * 10.7, 0.7, 3.9), 0.6, m.iron)
    for x, z, high in [(-5.2, -2, 6.4), (-1.6, -2.4, 7.2), (2.2, -2, 6.6), (5.4, -2.4, 6.2), (-3.6, 1.8, 6.2), (0.2, 2, 6.8), (3.8, 1.8, 6.0)]:
        t.rod((x, -14, z), (x, -13.2, z), 1.25, m.iron)
        t.turned((x, -13.4, z), (0.03 * x, 1, 0), [(0, 0.95), (high * 0.5, 0.62), (high, 0.04)], m.steel, tone=0.95)
    return t.picture(rng, (-14, -4, 28, 20), 16, 2, 0, 12, 0.8)


def embrasure(rng):
    """Opening in the outer crust: a ring of dressed stones around a dark hole."""
    t = Model(23)
    cuts = np.cumsum(t.rng.uniform(0.85, 1.2, 10))
    cuts = np.concatenate([[0], cuts / cuts[-1]]) * 2 * np.pi + 0.3
    for a, b in zip(cuts, cuts[1:]):
        a, b = a + 0.035, b - 0.035
        far = t.rng.uniform(8.6, 9.3)
        ring = lambda r, w: (np.cos(w) * r, np.sin(w) * r)
        t.slab([ring(5.2, a), ring(far, a), ring(far * 1.02, (a + b) / 2), ring(far, b), ring(5.2, b)], -4, t.rng.uniform(0.6, 1.8), m.stone, 0.45, tone=t.rng.uniform(0.85, 1.2))
    t.rod((0, 0, -9), (0, 0, -2), 6.5, m.soot, tone=1.0)
    t.rod((0, 0, -3.6), (0, 0, -0.6), 8.4, m.stone, cut=[Cone((0, 0, -9), (0, 0, 3), 5.6, 5.6)], tone=0.35)
    t.ring((0, 0, 0.7), (0, 0, 1), 5.3, 0.55, m.iron, steps=36)
    for k in range(6):
        w = k * np.pi / 3 + 0.2
        t.rivets([(np.cos(w) * 5.4, np.sin(w) * 5.4, 1.3)], 0.42)
    return t.picture(rng, (-10, -10, 20, 20), 16, 2, 14, 10, 0.8)


def boulder(rng):
    t = Model(24)
    t.rock((0, 0, 0), 5.0, faces=46, rough=0.12, bevel=0.3, tone=1.1)
    return t.picture(rng, (-6, -6, 12, 12), 16, 2, 10, 10, 0.7)


def shot(t, back, front, r, head, wide, feather, fins):
    """Bolt or arrow, points to the right."""
    t.rod((back, 0, 0), (front, 0, 0), r, m.pale)
    t.turned((front - 0.6, 0, 0), (1, 0, 0), [(0, r * 1.5), (1.0, r * 1.5), (1.1, wide), (head, 0.05)], m.steel, sharp=True, tone=1.15)
    t.rod((back + fins + 0.5, 0, 0), (back + fins + 1.1, 0, 0), r * 1.3, m.rope)
    for k in range(3):
        a = k * 2.094 + 0.55
        w = np.array([0, np.cos(a), np.sin(a)])
        for j in range(14):
            u = j / 14
            t.beam(np.array([back + 0.3 + u * fins, 0, 0]) + w * r * 1.6, np.array([back - 0.5 + u * fins, 0, 0]) + w * wide * (1.35 - 0.6 * u), fins / 14 * 1.5, r * 0.35, feather, (1, 0, 0), 0.05)


def bolt(rng):
    t = Model(25)
    shot(t, -8.4, 5.4, 0.62, 4.6, 1.5, m.feather, 3.6)
    return t.picture(rng, (-10, -3, 20, 6), 16, 2, 0, 16, 0.6, 0.4)


def arrow(rng):
    t = Model(26)
    shot(t, -6.0, 4.2, 0.36, 2.7, 0.95, m.cloth, 2.8)
    return t.picture(rng, (-7, -2, 14, 4), 16, 2, 0, 16, 0.5, 0.4)


ALL = {"rockfall": rockfall, "thrower": thrower, "roller": roller, "trapdoor": trapdoor, "spout": spout, "steam": steam, "blast": blast, "prism": prism,
       "hatch": hatch, "hatch_open": hatch_open, "embrasure": embrasure, "boulder": boulder, "bolt": bolt, "arrow": arrow}
