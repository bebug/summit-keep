"""The keep and its three expansions, all on the same ground: tower with a turret, second turret and banners,
golden dome, golden roofs with crystals. The archers stand in the gaps of the battlements (Raid.ARCHER_X) and the
game draws the strip from -104 to -84 again in front of them, so the battlements have to stay where they are."""
import numpy as np

import model as m
from cast import rgb
from halls import green
from homes import window_glass
from model import Ball, Cone, Model, Planes, frame, unit
from workshops import UP, bright_red

BOX = (-54, -128, 108, 136)
YAW, PITCH = 8, 6
SLOPE = 4.0
HIGH = 88.0


def ashlar(p, n, seed):
    return m.stone(p, n, seed, rgb("8292ac"))


def light_stone(p, n, seed):
    return m.stone(p, n, seed, rgb("aab4c2"))


def red_tile(p, n, seed):
    v = m.cloudy(p * 0.5, seed)
    return m.mix(rgb("a01c24"), rgb("ee4434"), v[:, None]), 0.4, 14, 0.04


def gold_tile(p, n, seed):
    v = m.cloudy(p * 0.5, seed)
    return m.mix(rgb("a85c10"), rgb("f6b030"), v[:, None]), 0.8, 20, 0.08


def grass(p, n, seed):
    v = m.cloudy(p * 0.8, seed)
    return m.mix(rgb("3a7a24"), rgb("9ad03c"), v[:, None]), 0.05, 6, 0


def gilt(p, n, seed):
    return gold_tile(p, n, seed)[0], 1.0, 26, 0.05


def seen(x, y, z):
    """Where a thing at depth z has to stand to be seen at x, y."""
    a, b = np.radians(YAW), np.radians(PITCH)
    return np.array([x - np.tan(a) * z, y + np.tan(b) * z, z])


def tower(t, stone):
    """Walls of the main tower, x -37..29 at the foot, front at z = 0."""
    t.block((-4, 44, -16), (56, 88, 28), ashlar, tone=0.4)
    y, row = 0.0, 0
    while y < HIGH - 0.5:
        h = min(t.rng.uniform(5.8, 7.4), HIGH - y)
        h = HIGH - y if HIGH - y - h < 3 else h
        out = SLOPE * (1 - (y + h / 2) / HIGH)
        x0, x1 = -33 - out, 25 + out
        x = x0
        w = t.rng.uniform(5, 8) if row % 2 else t.rng.uniform(9, 13)
        while x < x1 - 0.1:
            e = min(x + w, x1)
            e = x1 if x1 - e < 4.5 else e
            corner = x == x0 or e == x1
            stuff = light_stone if corner and row % 2 else stone
            t.block(((x + e) / 2, y + h / 2, out - 2 + t.rng.uniform(-0.3, 0.45)), (e - x - 0.35, h - 0.35, 4.0), stuff, bevel=0.65)
            x, w = e, t.rng.uniform(8, 13.5)
        z = out
        while z > -30:  # the side towards the sun
            w = t.rng.uniform(8, 13)
            t.block((x0 + 2 + t.rng.uniform(-0.3, 0.2), y + h / 2, z - w / 2 - 0.2), (4.0, h - 0.35, w - 0.35), stone, bevel=0.65)
            z -= w
        y += h
        row += 1


def crown(t, level):
    """Cornice on corbels, and five merlons with the gaps for the archers."""
    for k in range(12):
        x = -34.4 + k * 5.55
        t.block((x, 84.4, 1.0), (2.8, 4.6, 4.4), ashlar, bevel=0.6, tone=1.0)
    x = -37.0
    for k in range(6):
        w = 66 / 6
        t.block((x + w / 2, 89.0, -0.6), (w - 0.3, 4.8, 8.0), light_stone, bevel=0.6)
        x += w
    t.block((-36, 89, -16), (4, 4.8, 26), light_stone, bevel=0.6)
    wide = 64 / 9
    for k in range(5):
        x = -36 + k * 2 * wide + wide / 2
        t.block((x, 94.0, 0.6), (wide, 6.6, 5.6), ashlar, bevel=0.7, tone=1.1)
        t.block((x, 97.9, 0.6), (wide + 1.0, 1.9, 6.6), light_stone, bevel=0.6)
    if level >= 3:
        t.beam((-37.6, 86.6, 4.0), (29.6, 86.6, 4.0), 2.0, 1.2, gilt)
        for k in range(5):
            t.ball((-36 + k * 2 * wide + wide / 2, 93.6, 3.6), 1.2, gilt)


def turret(t, x, y0, r, high, z, stone):
    """Round tower of blocks; x: its middle as seen."""
    c = seen(x, 0, z)
    t.rod((c[0], y0 - 4, z), (c[0], high, z), r - 1.6, ashlar, tone=0.4)
    y, row = y0 - 2.0, 0
    n = int(2 * np.pi * r / 8.5)
    while y < high - 0.5:
        h = min(t.rng.uniform(5.4, 6.8), high - y)
        out = r + 2.2 * max(0, 1 - y / high)
        for k in range(n):
            a = (k + 0.5 * (row % 2)) * 2 * np.pi / n + 0.2
            way = np.array([np.cos(a), 0, np.sin(a)])
            if way[2] < -0.35:
                continue
            t.block(np.array([c[0], y + h / 2, z]) + way * (out - 1.7 + t.rng.uniform(-0.15, 0.25)), (2 * np.pi * out / n - 0.3, h - 0.35, 3.4), stone, frame(np.cross(UP, way)), 0.6)
        y += h
        row += 1
    t.rod((c[0], high - 1.2, z), (c[0], high + 1.4, z), r + 1.6, light_stone, r + 2.2)


def roof(t, x, y, r, high, z, tile, tip=gilt):
    """Cone of shingles from y upwards, curved a little inwards."""
    c = seen(x, 0, z)
    c[1] = y + np.tan(np.radians(PITCH)) * z
    at = lambda u: r * ((1 - u) ** 1.18 * 0.96 + 0.04)
    t.turned(c, UP, [(high * u, max(at(u) - 0.7, 0.2)) for u in np.linspace(0, 1, 9)], tile, tone=0.55)
    rows = max(6, int(high / 4.0))
    for j in range(rows):
        u0, u1 = j / rows, min((j + 1.35) / rows, 1.0)
        n = max(7, int(2 * np.pi * at(u0) / 4.4))
        for k in range(n):
            a = (k + 0.5 * (j % 2)) * 2 * np.pi / n
            way = np.array([np.cos(a), 0, np.sin(a)])
            if way[2] < -0.3:
                continue
            p, q = c + UP * high * u0 + way * (at(u0) + 0.55), c + UP * high * u1 + way * (at(u1) + 0.05)
            along = unit(q - p)
            side = np.cross(UP, way)
            axes = np.stack([along, side, np.cross(along, side)], 1)
            wide = 2 * np.pi * at(u0) / n
            t.block((p + q) / 2, (np.linalg.norm(q - p), wide * 0.96, 0.9), tile, axes, 0.4, tone=t.rng.uniform(0.82, 1.16))
            t.add(Ball(p + along * 0.5, np.stack([along * wide * 0.42, side * wide * 0.48, np.cross(along, side) * 0.5], 1)), tile, axes, p, tone=t.rng.uniform(0.9, 1.16))
    top = c + UP * high
    t.rod(top - UP * 2.0, top + UP * 1.0, 0.8, tip)
    t.ball(top + UP * 1.6, 1.7, tip, 1.1)


def window(t, x, y, z):
    """Pointed window with light behind it, in a surround of pale stone; z: the wall it sits in."""
    c = seen(x, y, z)
    c[2] = z
    way = np.array([c[0], c[1], z])
    t.slab([(way[0] - 2.9, way[1] - 5.2), (way[0] + 2.9, way[1] - 5.2), (way[0] + 2.9, way[1] + 2.6), (way[0], way[1] + 6.0), (way[0] - 2.9, way[1] + 2.6)], z - 1, z + 0.7, window_glass, 0.1, tone=1.0)
    for s in (-1, 1):
        for k in range(3):
            t.block(way + [s * 3.9, -4.0 + k * 2.9, 0.7], (2.1, 2.75, 2.6), light_stone, bevel=0.45, tone=1.1)
        t.beam(way + [s * 4.0, 3.8, 0.7], way + [s * 0.3, 7.6, 0.7], 2.1, 2.6, light_stone, (0, 0, 1), 0.45, 1.12)
    t.block(way + [0, -6.4, 1.0], (11.0, 1.9, 3.8), light_stone, bevel=0.5, tone=1.1)
    t.beam(way + [0, -5.2, 1.0], way + [0, 5.6, 1.0], 0.7, 0.6, m.oak, (1, 0, 0))
    for d in (-1.8, 1.8):
        t.beam(way + [-2.9, d, 1.0], way + [2.9, d, 1.0], 0.6, 0.5, m.oak)
    t.lamp(way + [0, 0, 5.0], (1.0, 0.66, 0.28), 8.5, 0.9)


def gate(t, level):
    """Oak door under an arch of wedges, x -4."""
    z = SLOPE
    r, y = 9.3, 19.0
    t.block((-4, 12, z - 1.4), (20, 26, 2.2), m.soot)
    for k in range(7):
        x = -4 + (k - 3) * 2.66
        top = y + np.sqrt(max(r * r - (abs(x + 4) - 0.4) ** 2, 0))
        t.beam((x, 0, z), (x, top, z), 2.56, 1.6, m.wood, (1, 0, 0), 0.25)
    for h in (8, 21):
        t.beam((-12.4, h, z + 1.0), (2.4, h, z + 1.0), 1.9, 0.7, m.iron)
        t.ring((2.8, h, z + 1.1), (0, 0, 1), 1.3, 0.45, m.iron, steps=14)
        t.rivets([(x, h, z + 1.5) for x in (-11, -7.6, -4.2, -0.8)], 0.5, m.steel)
    t.ring((2.4, 13.6, z + 1.6), (0, 0, 1), 1.4, 0.45, gilt, steps=16)
    t.ball((2.4, 15.0, z + 1.4), 0.8, gilt)
    for a in (np.arange(9) + 0.5) * np.pi / 9:
        out = np.array([np.cos(a), np.sin(a), 0])
        t.block(np.array([-4, y, z + 0.4]) + out * (r + 2.2), (4.0, (r + 1.4) * np.pi / 9, 5.0), light_stone, frame(out, (0, 0, 1))[:, [0, 2, 1]], 0.55, tone=t.rng.uniform(1.0, 1.2))
    for s in (-1, 1):
        for k in range(3):
            t.block((-4 + s * (r + 2.2), 3.1 + k * 6.2, z + 0.4), (4.2, 6.0, 5.0), light_stone, bevel=0.55, tone=t.rng.uniform(1.0, 1.2))
    if level >= 3:
        t.ring((-4, y, z + 3.2), (0, 0, 1), r + 4.6, 0.8, gilt, -90, 90, 30)
        for s in (-1, 1):
            t.rod((-4 + s * (r + 4.6), 1, z + 3.2), (-4 + s * (r + 4.6), y, z + 3.2), 0.8, gilt)


def banner(t, x, level):
    z = 4.2
    t.rod((x - 5, 45.4, z), (x + 5, 45.4, z), 0.7, m.pale)
    for s in (-1, 1):
        t.ball((x + s * 5.2, 45.4, z), 1.1, gilt)
    for k in range(6):  # folds
        d = (k - 2.5) * 1.35
        low = 22 + abs(d) * 1.5 - 3
        t.beam((x + d, 44.8, z + 0.25 * np.sin(k * 2.2)), (x + d, low, z + 0.7 + 0.35 * np.sin(k * 2.2)), 1.5, 0.7, bright_red, (1, 0, 0), 0.3, 0.9 + 0.12 * (k % 2))
    for s in (-1, 1):
        t.beam((x + s * 3.9, 44.8, z + 0.6), (x + s * 3.9, 24.6, z + 1.1), 0.7, 0.6, gilt, (1, 0, 0))
        t.beam((x + s * 4.1, 24.8, z + 1.1), (x, 18.6, z + 1.1), 0.8, 0.6, gilt, (0, 0, 1))
    # hammer
    t.beam((x, 28, z + 1.6), (x, 36, z + 1.6), 0.9, 0.5, gilt, (1, 0, 0))
    t.block((x, 36.4, z + 1.6), (4.8, 2.8, 0.7), gilt, bevel=0.3)


def spike(t, x, high, r, lean, z):
    """Crystal that grows out of the plinth."""
    axis = unit((lean, 1, 0.15))
    f = frame(axis, (0, 0, 1))
    n, d = [], []
    foot = np.array([x, 2.0, z])
    for k in range(6):
        a = k * np.pi / 3 + 0.3
        way = f[:, 1] * np.cos(a) + f[:, 2] * np.sin(a)
        n.append(way)
        d.append(r + way @ foot)
        tip = unit(way + axis * 0.62)
        n.append(tip)
        d.append(tip @ (foot + axis * (high - 2)))
    n.append(-axis)
    d.append(-axis @ foot + 3)
    t.add(Planes(n, d, foot + axis * high / 2, high * 0.75, 0.3), m.crystal, f, foot, tone=1.05)


def ivy(t, x, z, high, wide, n):
    for s in range(3):
        way = [np.array([x + (s - 1) * wide * 0.4 + 1.2 * np.sin(q * 0.35 + s * 2), q, z]) for q in np.arange(0, high * (0.6 + 0.2 * s), 2.0)]
        t.string(way, 0.4, m.oak)
    for k in range(n):
        u = t.rng.random() ** 1.3
        at = np.array([x + np.clip(t.rng.normal(0, 0.42), -0.75, 0.75) * wide * (1.15 - 0.7 * u), high * u + 1, z + t.rng.uniform(0.2, 1.8)])
        a = t.rng.uniform(0, 6.3)
        axes = np.stack([np.array([np.cos(a), np.sin(a), 0.2]) * 1.5, np.array([-np.sin(a), np.cos(a), 0.1]) * 1.05, np.array([0, 0.25, 0.9]) * 0.45], 1)
        t.add(Ball(at, axes * t.rng.uniform(0.6, 1.1)), grass if k % 3 else green, tone=t.rng.uniform(0.75, 1.2))


def plinth(t, level):
    x = -47.0
    while x < 49:
        w = min(t.rng.uniform(9, 14), 50 - x)
        t.block((x + w / 2, 1.6 + t.rng.uniform(-0.2, 0.2), 6.0), (w - 0.35, 6.4, 9.0), light_stone, bevel=0.9, tone=t.rng.uniform(0.85, 1.05))
        t.block((x + w / 2 + 2, -4.4, 6.6), (w - 0.35, 5.6, 9.6), ashlar, bevel=0.9, tone=t.rng.uniform(0.8, 1.0))
        x += w
    for k in range(3):  # steps to the gate
        t.block((-4, 3.0 - k * 2.6, 11.4 + k * 1.8), (21 + k * 3.0, 2.6, 3.0), light_stone, bevel=0.5, tone=1.15)
    for k in range(80):
        x = t.rng.uniform(-49, 49)
        if abs(x + 4) < 14:
            continue
        t.beam((x, -7.6, 12), (x + t.rng.normal(0, 1.0), -6 + t.rng.uniform(0.5, 4.0), 12.4), 0.8, 0.4, grass, (1, 0, 0), 0.1)


def keep(rng, level, scale=8):
    t = Model(300)  # the same stones at every level
    tower(t, ashlar)
    turret(t, 31, 0, 9.6, 57, -9.0, ashlar)
    plinth(t, level)
    gate(t, level)
    for x, y in ((-20, 52), (12, 52), (-4, 72)):
        window(t, x, y, SLOPE * (1 - y / HIGH) + 0.2)
    window(t, 31.6, 41, 1.6)
    crown(t, level)
    tile = red_tile if level < 4 else gold_tile
    roof(t, 31, 58, 14.4, 35, -9.0, tile)
    ivy(t, *((-35.0, 5.4, 45, 8.0, 330) if level < 2 else (-36.4, 5.4, 27, 7.0, 230)))
    ivy(t, 41.5, 3.6, 26, 9.0, 260)
    if level >= 2:
        turret(t, -42, 0, 7.4, 43, -4.0, ashlar)
        window(t, -42.6, 28, 4.6)
        roof(t, -42, 44, 11.6, 30, -4.0, tile)
        for x in (-28, 19.5):
            banner(t, x, level)
    if level >= 3:  # golden dome
        z = -17.0
        c = seen(-4, 0, z)
        c[1] = 0
        lift = np.tan(np.radians(PITCH)) * z
        t.rod(c + UP * 84, c + UP * (101 + lift), 18.0, ashlar, tone=1.0)
        prof = [(0, 22.0), (1.4, 22.0), (5, 18.6), (10, 13.4), (15, 8.2), (20, 3.8), (23, 1.6)]
        base = c + UP * (100.4 + lift)
        t.turned(base, UP, prof, gilt)
        t.ring(base + UP * 0.6, UP, 22.0, 1.1, gilt, steps=48)
        for k in range(16):
            a = k * np.pi / 8 + 0.1
            way = np.array([np.cos(a), 0, np.sin(a)])
            t.string([base + UP * p[0] + way * p[1] for p in prof[1:]], 0.55, m.brass if level < 4 else bright_red)
        t.ball(base + UP * 24.0, 1.9, gilt)
    if level >= 4:
        for x, high, r, lean, z in ((-24, 15, 2.6, -0.25, 9), (-28.4, 10, 2.0, -0.5, 9.5), (-20.4, 9, 1.8, 0.3, 10), (18, 12, 2.2, -0.2, 9.5), (22.6, 18, 3.0, 0.15, 8.5), (27.4, 11, 2.1, 0.5, 9.5)):
            spike(t, x, high, r, lean, z)
            t.lamp((x, high * 0.6, z + 4), (0.2, 0.75, 1.0), 7, 0.5)
        c = np.array([-4, 42.5, 4.4])
        n = [unit((a, b, e)) for a in (-1, 1) for b in (-0.75, 0.75) for e in (-0.5, 1.4)]
        t.add(Planes([(1, 0.72, 0), (-1, 0.72, 0), (1, -0.72, 0), (-1, -0.72, 0), (0, 0, 1), (0, 0, -1)], [4.4 + unitless for unitless in (c[0] + 0.72 * c[1], -c[0] + 0.72 * c[1], c[0] - 0.72 * c[1], -c[0] - 0.72 * c[1])] + [c[2] - 0.2, 2 - c[2]], c, 8, 0.4), gilt, tone=1.0)
        t.add(Planes(n, [2.9 + q @ c for q in n], c, 6, 0.2), m.crystal, tone=1.15)
        t.lamp(c + [0, 0, 7], (0.2, 0.75, 1.0), 9, 0.6)
    pic = t.picture(rng, BOX, scale, 2, YAW, PITCH, 1.35, bright=1.15)
    return pic


ALL = {"keep": lambda rng: keep(rng, 1), "keep_2": lambda rng: keep(rng, 2), "keep_3": lambda rng: keep(rng, 3), "keep_4": lambda rng: keep(rng, 4)}
