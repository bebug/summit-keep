"""Style sample: forge and dwarf cast in one piece, painted into art/trial/cast/.
Usage: python tools/trial.py [forge] [dwarf]. F6 in the game switches between the styles."""
import json
import os
import sys
from multiprocessing import Pool

import numpy as np

from cast import Cast, curve, rgb
from paint import F, blur, mix, smooth, write_png

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "trial", "cast")
WOOD, WOOD_D, IRON, STONE = rgb("a06a38"), rgb("6a4228"), rgb("7f8ea6"), rgb("8d8088")


# --- forge

def forge_room(scale=8):
    rng = np.random.default_rng(5)
    s = Cast(56, 40, 28, 36, scale)
    room = s.arch(0, 41, 28)
    s.put(room, rgb("4a3238"), r=9, full=-0.7)
    # rough back wall
    for x, y, a, b in [(-13, -20, 5, 3.4), (-4, -23, 5.5, 3), (6, -22.6, 5, 3), (14, -17, 4.4, 4), (-2, -15.5, 5, 3.4), (7.5, -15, 5, 3.6), (15.5, -9, 4, 3.6), (3, -8.6, 5, 3.4)]:
        j = rng.uniform(-0.7, 0.7, 8)
        pts = [(x + np.cos(t) * a * (1 + j[k] * 0.22), y + np.sin(t) * b * (1 + j[-k] * 0.2)) for k, t in enumerate(np.arange(8) * np.pi / 4)]
        s.put(np.maximum(s.blob(pts), room), mix(rgb("5a3c3e"), rgb("6b4a44"), rng.random()), r=3, melt=1.6, lift=-1.5, full=0.5)
    # floor, worn stones
    s.put(np.maximum(s.blob([(-22, 1), (-20, -1.7), (-8, -1.3), (4, -1.9), (14, -1.3), (21, -1.8), (22, 1)]), room), rgb("6f5a58"), r=2, melt=0.7, lift=1, shadow=1.5)
    # hearth with its hood, one mass of masonry
    s.put(np.maximum(s.blob([(-19.6, -13), (-17, -17), (-14.6, -21), (-14, -26), (-8, -27), (-7.4, -21), (-4.6, -17), (-2.6, -13.6), (-6, -12.6), (-16, -12.4)]), room), STONE, r=4.5, melt=0.6, lift=2, shadow=2.4)
    s.put(s.blob([(-19.4, 0), (-19.8, -6), (-18.6, -9.6), (-11, -10.4), (-3.4, -9.6), (-2.2, -6), (-2.6, 0)]), STONE, r=4, melt=0.6, lift=3, shadow=2.6)
    for x, y, w in [(-16.8, -6.8, 4.6), (-11.4, -7.2, 5.0), (-5.6, -6.8, 4.4), (-17, -2.8, 3.8), (-5.0, -2.7, 4.2), (-14.8, -15.2, 4.6), (-8.6, -15.4, 5.0), (-11, -19.4, 4.6), (-11, -23.4, 4.0)]:
        h = 1.55
        j = rng.uniform(-0.35, 0.35, 8)
        s.put(s.blob([(x - w / 2 + j[0], y + h), (x - w / 2 + j[1], y - h + j[2]), (x + j[3], y - h - 0.2), (x + w / 2 + j[4], y - h + j[5]), (x + w / 2 + j[6], y + h), (x, y + h + 0.2)]),
              STONE * rng.uniform(0.88, 1.14) * np.array([1.04, 1.0, 0.94]), r=1.5, melt=0.7, lift=4.2, full=0.7)
    s.put(s.blob([(-14.2, -0.4), (-14.0, -3.8), (-11, -5.2), (-8.0, -3.8), (-7.8, -0.4)]), rgb("2a1518"), r=2, melt=0.4, full=-1, lift=3)
    s.put(s.ellipse(-11, -1.4, 2.6, 1.0), rgb("e0682a"), r=1, melt=0.6, lift=2.4, glow=0.55)
    # bed of coals
    s.put(s.blob([(-17.6, -10.0), (-15, -12.2), (-10.6, -12.9), (-6.2, -12.0), (-4.4, -10.0), (-11, -9.4)]), rgb("4a2422"), r=1.6, melt=0.4, lift=5, shadow=0.8)
    for k in range(13):
        x, y = -16 + k * 0.88, -10.7 - np.sin((k + 0.5) / 13 * np.pi) * 1.3 + rng.uniform(-0.4, 0.3)
        hot = rng.random()
        s.put(s.circle(x, y, rng.uniform(0.65, 1.0)), mix(rgb("6a2620"), rgb("ff9a3c"), hot), r=0.8, melt=0.3, lift=5.5, glow=0.7 * hot)
    # bellows lean on the hearth
    s.put(s.blob([(-1.4, -9.8), (0.6, -10.8), (3.4, -9.4), (4.4, -6.6), (3.0, -4.8), (0.6, -5.8), (-1.6, -8.4)]), rgb("8a4a30"), r=2, melt=0.3, lift=4, shadow=1.4)
    for k in range(3):
        s.put(s.line(0.3 + k * 1.1, -10.2 + k * 0.6, 1.2 + k * 0.9, -5.9 + k * 0.4, 0.22), rgb("4a2620"), r=0.3, melt=0.4, lift=5)
    s.put(s.line(-3.2, -10.0, -1.0, -9.3, 0.5, 0.8), IRON * 0.8, r=0.7, lift=5)
    s.put(s.line(3.6, -8.6, 6.0, -11.2, 0.5, 0.4), WOOD, r=0.5, lift=5, shadow=0.6)
    # rack with tools, everything a bit crooked
    s.put(s.line(4.0, -21.2, 17.0, -20.4, 0.95, 0.8), WOOD_D, r=0.9, lift=2, shadow=2)
    for x in (6.0, 14.8):
        s.put(s.line(x, -23.0, x + 0.2, -20.8, 0.5), WOOD_D * 0.9, r=0.5, lift=2)
    # tongs, hammer, horseshoe
    s.put(s.line(6.6, -20.4, 7.5, -15.6, 0.42, 0.36), IRON, r=0.4, lift=3, shadow=0.9)
    s.put(s.line(8.0, -20.4, 7.1, -15.6, 0.42, 0.36), IRON * 0.9, r=0.4, lift=3)
    s.put(s.blob([(6.6, -15.8), (6.3, -14.2), (7.3, -13.2), (8.3, -14.2), (8.0, -15.8), (7.3, -14.7)]), IRON, r=0.5, lift=3)
    s.put(s.line(11.0, -20.2, 11.2, -15.8, 0.42, 0.5), WOOD, r=0.5, lift=3, shadow=0.9)
    s.put(s.blob([(9.2, -15.9), (9.4, -14.0), (11.2, -13.7), (13.2, -14.1), (13.0, -16.0), (11.2, -16.3)]), IRON, r=1.0, lift=3.4, shadow=0.8)
    s.put(np.maximum(np.abs(s.ellipse(15.0, -16.8, 1.7, 2.1)) - 0.45, s.box(12, -22, 6, 6.4)), IRON * 1.05, r=0.5, lift=3, shadow=0.7)
    # water barrel in the corner
    s.put(np.maximum(s.blob([(14.6, 0), (13.9, -4), (14.6, -7.6), (17, -8.2), (19.2, -7.6), (19.9, -4), (19.2, 0)]), room), WOOD, r=2.8, lift=2.5, shadow=1.6)
    for y in (-6.1, -1.9):
        s.put(np.maximum(s.blob([(14.0, y), (17, y + 0.6), (19.9, y), (19.9, y - 0.8), (17, y - 0.25), (14.0, y - 0.8)]), room), IRON * 0.7, r=0.5, lift=4.6, melt=0.2)
    s.put(np.maximum(s.ellipse(17, -7.7, 2.3, 0.6), room), rgb("3f7f96"), r=0.6, lift=3.4)
    # anvil on its stump: the pride of the house
    s.put(s.blob([(5.4, 0.2), (5.8, -3), (5.6, -5.4), (9.4, -6.0), (13.2, -5.4), (12.9, -3), (13.6, 0.2), (9.4, 0.5)]), WOOD_D * 1.12, r=3.2, lift=4, shadow=2.2)
    for x in (7.4, 9.6, 11.6):
        s.put(s.line(x, -4.8, x + rng.uniform(-0.3, 0.3), -0.6, 0.16), WOOD_D * 0.6, r=0.3, melt=0.5, lift=5.2)
    s.put(s.blob([(6.2, -5.2), (7.4, -6.6), (7.9, -8.0), (6.4, -9.0), (3.0, -10.0), (0.4, -11.9), (4.0, -12.3), (9, -12.5), (15.2, -12.4), (15.6, -10.6), (12.4, -9.4), (11.3, -8.0), (11.9, -6.6), (13.2, -5.2), (9.6, -4.9)]),
          IRON * np.array([0.84, 0.84, 0.86]), r=2.6, lift=5, shadow=1.8)
    s.put(s.blob([(3.6, -11.8), (9, -12.1), (14.8, -12.0), (14.6, -12.7), (9, -12.9), (4.2, -12.7)]), IRON * 1.45, r=0.6, melt=0.5, lift=6.4)
    s.put(s.line(9.2, -13.2, 13.0, -13.1, 0.5, 0.42), rgb("ff8a34"), r=0.5, lift=7, glow=0.8)
    s.lamps = [(-10.5, -13.5, 15.0, np.array([1.0, 0.46, 0.14], F), 1.15), (11, -14.4, 5.0, np.array([1.0, 0.5, 0.2], F), 0.45)]
    s.a *= np.clip(0.5 - np.maximum(room, s.y) * s.s, 0, 1)
    return s, rng


def forge_frame(scale=8):
    """Stones around the opening, light grey: the game tints them like the rock."""
    rng = np.random.default_rng(8)
    s = Cast(56, 40, 28, 36, scale)
    hole = s.arch(0, 41, 28, 4)
    w, h, r = 41, 28, 28 * 0.55
    grey = rgb("cbc6c2")
    s.put(np.maximum(s.arch(0, w + 5.0, h + 2.4, 0), -hole), grey * 0.72, r=2)
    way = [(-w / 2, y) for y in (-1.9, -6.0, -9.9)]
    way += [(np.cos(a) * w / 2, -(h - r) + np.sin(a) * r) for a in np.pi + np.pi * np.array([0.03, 0.12, 0.21, 0.30, 0.395, 0.5, 0.605, 0.70, 0.79, 0.88, 0.97])]
    way += [(w / 2, y) for y in (-9.9, -6.0, -1.9)]
    for k, (x, y) in enumerate(way):
        side = abs(x) > w / 2 - 0.1
        nx, ny = (np.sign(x), 0.0) if side else (x / (w / 2), (y + h - r) / r)
        ln = np.hypot(nx, ny)
        nx, ny = nx / ln, ny / ln
        long = 2.05 * rng.uniform(0.94, 1.04) if side else 2.8 * rng.uniform(0.97, 1.04)
        deep = 1.75 * rng.uniform(0.9, 1.25) * (1.4 if k == len(way) // 2 else 1)
        cx, cy = x + nx * 1.45, y + ny * 1.45
        pts = []
        wide = 1.12 if not side else 1.0  # wedges in the arch
        for a, b in [(-0.8, -1), (0.1, -1.03), (0.85, -1), (1, -0.6), (1.03 * wide, 0.6), (0.9 * wide, 1), (0, 1.08), (-0.85 * wide, 1), (-1.03 * wide, 0.55), (-1, -0.6)]:
            u, v = a * long + rng.uniform(-0.2, 0.2), b * deep + rng.uniform(-0.16, 0.16)
            pts.append((cx - ny * u + nx * v, cy + nx * u + ny * v))
        s.put(s.blob(pts), grey * rng.uniform(0.84, 1.06), r=1.25, melt=0.3, lift=1.2, shadow=0.6, full=0.85)
    cut = np.clip(hole * s.s + 0.5, 0, 1) * np.clip(-s.y * s.s + 0.5, 0, 1)
    return s, rng, cut


# --- dwarf: x to the right, feet at y = 0

WIDE, HIGH = 32, 30  # canvas of a frame in units
OX, OY = 15, 26
SKIN, HAIR, GREY = rgb("e6a47c"), rgb("d8d2cc"), rgb("cfcac6")
BOOT, PANTS = rgb("6e4229"), rgb("5a4a66")


def joint(a, b, l1, l2, bend):
    """Elbow or knee between two points."""
    a, b = np.array(a, float), np.array(b, float)
    d = max(np.hypot(*(b - a)), 0.01)
    k = np.clip((l1 * l1 - l2 * l2 + d * d) / (2 * d), -l1, l1)
    h = np.sqrt(max(l1 * l1 - k * k, 0.0))
    u = (b - a) / d
    return a + u * k + np.array([-u[1], u[0]]) * h * bend


def limb(s, a, b, r0, r1, r2, bend, col, l1, l2, **how):
    m = joint(a, b, l1, l2, bend)
    d = np.minimum(s.line(*a, *m, r0, r1), s.line(*m, *b, r1, r2))
    s.put(d, col, r=max(r0, r2) * 1.15, **how)
    return m


def boot(s, x, y, tip, dim, lift):
    c, n = np.cos(tip), np.sin(tip)
    pts = [(-1.9, 0), (-2.0, -2.0), (-1.7, -4.0), (1.2, -4.1), (1.5, -2.7), (3.3, -2.2), (3.9, -0.8), (3.4, 0.05), (0.8, 0.1)]
    s.put(s.blob([(x + px * c - py * n, y + px * n + py * c) for px, py in pts]), BOOT, r=1.9, lift=lift, dim=dim, melt=0.3, shadow=0.5)
    s.put(s.line(x - 1.6 * c + 3.7 * n, y - 1.6 * n - 3.7 * c, x + 1.2 * c + 3.8 * n, y + 1.2 * n - 3.8 * c, 0.7), rgb("a8784c"), r=0.7, lift=lift + 0.8, dim=dim)


def hand(s, x, y, dim=1.0, lift=6.0, tag=None):
    s.put(s.blob([(x - 1.5, y + 0.2), (x - 1.1, y - 1.3), (x + 0.5, y - 1.5), (x + 1.6, y - 0.5), (x + 1.3, y + 1.0), (x - 0.4, y + 1.4)]), SKIN * 0.98, r=1.4, lift=lift, dim=dim, melt=0.25, shadow=0.5, tag=tag)
    for k in range(2):
        s.put(s.line(x + 0.1 + k * 0.1, y - 0.55 + k * 0.85, x + 1.3, y - 0.5 + k * 0.8, 0.1), SKIN * 0.6, r=0.2, melt=0.25, lift=lift + 0.6, dim=dim, tag=tag)


def figure(pose, apron=False, scale=16):
    s = Cast(WIDE, HIGH, OX, OY, scale)
    hip, chest, head = np.array(pose["hip"]), np.array(pose["chest"]), np.array(pose["head"])
    # far side, in the shade
    if pose.get("far") is not None:
        limb(s, chest + (2.4, -1.0), pose["far"], 1.5, 1.35, 1.1, pose.get("fbend", 1), GREY, 3.2, 3.2, dim=0.68, tag="cloth")
        hand(s, *pose["far"], dim=0.92, lift=0, tag="hand")
    for side, dim, off in (("lfar", 0.62, 1.3), ("lnear", 1.0, -1.3)):
        fx, fy, tip = pose[side]
        limb(s, hip + (off, -0.3), (fx - 0.2 + 3.2 * np.sin(tip), fy - 3.4), 2.0, 1.8, 1.5, -1, PANTS, 1.8, 1.8, dim=dim, lift=0.5, melt=0.5)
        boot(s, fx, fy, tip, dim, 0.8)
    # coat: one bell from the shoulders to the hem
    lean = chest - hip
    def at(x, y):
        """y: 0 at the hip, 1 at the chest"""
        return tuple(hip + lean * y + np.array([x, 0]))
    sway = pose.get("sway", 0.0)
    hem = [at(-5.0 + sway, -0.42), at(-1.6 + sway * 0.6, -0.52), at(2.2 + sway * 0.4, -0.50), at(5.4 + sway, -0.36)]
    s.put(s.blob(hem + [at(5.8, 0.1), at(5.0, 0.62), at(3.4, 1.12), at(0.2, 1.36), at(-3.2, 1.14), at(-4.7, 0.6), at(-5.3, 0.05)]), GREY, r=5.2, lift=1, melt=0.35, shadow=1.0, tag="cloth")
    for x0, x1 in ((-3.0, -3.5), (-0.6, -0.5), (3.4, 3.9)):
        s.put(s.line(*at(x0, 0.02), *at(x1 + sway * 0.6, -0.38), 0.22, 0.4), GREY * 0.66, r=0.6, melt=0.9, lift=2.4, tag="cloth")
    if apron:
        s.put(s.blob([at(0.2, 0.95), at(4.4, 0.9), at(5.5, 0.1), at(5.0 + sway, -0.46), at(-1.6 + sway * 0.6, -0.56), at(-2.2, 0.05)]), GREY * 0.97, r=3.6, lift=2.6, melt=0.3, shadow=0.5, tag="apron")
    s.put(s.blob([at(-5.4, 0.04), at(0, -0.10), at(5.9, 0.06), at(5.75, 0.34), at(0, 0.18), at(-5.2, 0.32)]), rgb("6a3f26"), r=1.0, lift=4.6, melt=0.25, shadow=0.5)
    s.put(s.blob([at(1.4, 0.33), at(3.8, 0.35), at(4.0, -0.08), at(1.5, -0.12)]), rgb("f0b43a"), r=0.8, lift=5.4, shadow=0.35)
    s.put(s.blob([at(2.1, 0.20), at(3.2, 0.21), at(3.3, 0.04), at(2.1, 0.03)]), rgb("6a3f26"), r=0.4, lift=5.2)
    # head: skull, ear, face
    t = pose.get("tilt", 0.0)
    ct, st = np.cos(t), np.sin(t)
    def h(x, y):
        return (head[0] + x * ct - y * st, head[1] + x * st + y * ct)
    def hs(pts):
        return s.blob([h(*p) for p in pts])
    s.put(hs([(-4.1, 1.8), (-4.6, -1.0), (-3.0, -3.6), (0.4, -4.5), (3.4, -3.3), (4.2, -0.6), (3.6, 2.4), (0, 3.4)]), HAIR * 0.92, r=3.6, lift=3, melt=0.3, shadow=0.9, tag="beard")
    s.put(hs([(-1.6, 1.6), (-1.5, -1.8), (0.8, -3.0), (3.5, -2.5), (4.3, -0.4), (3.8, 2.2), (0.8, 2.8)]), SKIN, r=3.4, lift=3.6, melt=0.4)
    s.put(hs([(-2.8, 0.6), (-3.2, -0.9), (-2.1, -1.5), (-1.2, -0.6), (-1.6, 0.8)]), SKIN * 0.95, r=0.9, lift=5, melt=0.3, shadow=0.4)
    s.put(s.circle(*h(1.7, 0.9), 1.5), rgb("e07a5c"), r=1.5, lift=5, melt=1.3, full=0.6)
    # beard: one mass that flows over the coat, its strands only hinted at
    b = pose.get("beard", 0.0)
    s.put(hs([(-2.3, 0.2), (-2.7, 3.0), (-1.6 - b * 0.5, 6.2), (0.8 - b, 9.0), (3.0 - b * 1.3, 9.6), (4.5 - b, 7.4), (5.3 - b * 0.5, 4.2), (4.6, 1.6), (2.4, 1.0), (0.2, 1.5), (-1.0, 0.4)]), HAIR, r=3.2, lift=5, melt=0.35, shadow=0.9, tag="beard")
    for x0, x1, y1 in ((-0.9, 0.0, 6.8), (1.0, 1.8, 8.4), (3.0, 3.4, 7.8)):
        s.put(s.line(*h(x0, 2.6), *h(x1 - b * 0.9, y1), 0.42, 0.16), HAIR * 0.66, r=0.5, melt=0.7, lift=6.6, tag="beard")
    s.put(hs([(0.6, 2.4), (1.2, 1.0), (3.4, 0.7), (5.4, 1.3), (6.1, 2.6), (4.4, 2.5), (2.6, 2.9)]), HAIR * 1.06, r=1.1, lift=7, melt=0.25, shadow=0.45, tag="beard")
    s.put(hs([(2.6, 0.2), (3.0, -1.0), (4.4, -1.2), (6.0, -0.2), (6.2, 1.1), (5.0, 1.8), (3.4, 1.5)]), rgb("e58a68"), r=1.7, lift=7.4, melt=0.3, shadow=0.5)
    s.put(s.ellipse(*h(2.55, -1.15), 0.86, 0.78), rgb("fff4e4"), r=0.7, lift=6, melt=0.2, full=0.4)
    s.put(s.circle(*h(2.9, -1.05), 0.5), rgb("2a1a20"), r=0.4, lift=6, melt=0.15, full=0.2)
    s.put(hs([(0.9, -1.9), (2.4, -2.9), (4.6, -2.3), (4.4, -1.6), (2.6, -1.9), (1.3, -1.3)]), HAIR * 0.88, r=0.6, lift=7, melt=0.2, shadow=0.35, tag="beard")
    # near arm on top
    if pose.get("near") is not None:
        limb(s, chest + (-1.5, -0.7), pose["near"], 2.05, 1.75, 1.45, pose.get("nbend", 1), GREY * 1.03, 3.3, 3.3, lift=6.4, melt=0.45, shadow=1.0, tag="cloth")
        a = np.array(pose["near"], float)
        e = joint(chest + (-1.5, -0.7), a, 3.3, 3.3, pose.get("nbend", 1))
        u = (a - e) / max(np.hypot(*(a - e)), 0.1)
        s.put(s.line(*(a - u * 1.5 - u[::-1] * (0.9, -0.9)), *(a - u * 1.5 + u[::-1] * (0.9, -0.9)), 0.75), GREY * 0.86, r=0.7, lift=8, shadow=0.3, tag="cloth")
        hand(s, *pose["near"], lift=8, tag="hand")
    return s


def poses():
    """Every frame: the body, where the hat sits and how the tool is held (grip, angle; 0 points up)."""
    out = {"stand": [], "walk": [], "swing": [], "climb": []}
    for k in range(4):
        up = np.sin(k * np.pi / 2) * 0.22
        out["stand"].append({"hip": (0, -5.2), "chest": (0.1, -9.6 - up), "head": (0.9, -14.2 - up * 1.4), "lfar": (2.0, 0, 0), "lnear": (-1.9, 0, 0),
                             "near": (3.4, -6.9 - up), "nbend": 1, "far": None, "tool": (3.4, -6.9 - up, 0.30)})
    for k in range(8):
        p = k / 8 * 2 * np.pi
        def foot(q):
            swing = max(np.sin(q), 0.0)
            return (-np.cos(q) * 3.5, -swing * 2.0, 0.55 * np.sin(q) * (1 if np.cos(q) > 0 else -0.6))
        bob = 0.55 * np.cos(2 * p)
        out["walk"].append({"hip": (0, -5.3 + bob * 0.6), "chest": (0.7, -9.7 + bob * 0.8), "head": (1.7, -14.2 + bob), "tilt": 0.05 + 0.04 * np.sin(2 * p),
                            "lnear": foot(p), "lfar": foot(p + np.pi), "sway": -0.5 * np.cos(p), "beard": 0.7 + 0.5 * np.sin(2 * p),
                            "near": (3.0, -8.0 + bob * 0.8), "nbend": 1, "far": (3.9 + 2.0 * np.cos(p), -5.6 + bob - 0.6 * abs(np.cos(p))), "fbend": 1,
                            "tool": (3.0, -8.0 + bob * 0.8, -0.95 + 0.05 * np.sin(2 * p))})
    # wind up slowly, strike fast, stay for a moment. Each: lean, crouch, grip, angle of the tool
    keys = [(-0.2, 0.3, (3.6, -9.6), 0.10), (-0.9, 0.0, (2.4, -11.4), -0.45), (-1.4, -0.3, (1.4, -12.6), -0.95), (-1.6, -0.4, (1.0, -13.0), -1.15),
            (0.2, 0.0, (4.4, -11.4), 0.35), (1.9, 0.7, (6.0, -7.4), 1.55), (2.2, 0.9, (5.8, -6.6), 1.80), (1.2, 0.6, (5.2, -7.8), 1.10)]
    for lean, low, grip, ang in keys:
        d = np.array([np.sin(ang), -np.cos(ang)])
        out["swing"].append({"hip": (-0.2 + lean * 0.25, -5.2 + low * 0.5), "chest": (0.2 + lean, -9.6 + low), "head": (1.0 + lean * 1.35, -14.1 + low * 1.3), "tilt": lean * 0.10,
                             "lfar": (3.5, 0, 0), "lnear": (-3.0, 0, 0), "beard": lean * -0.5 + 0.2, "sway": -lean * 0.3,
                             "near": grip, "nbend": 1, "far": tuple(np.array(grip) + d * 2.7), "fbend": 1, "tool": (*grip, ang)})
    for k in range(4):
        q = k / 4 * 2 * np.pi
        c = np.cos(q)
        out["climb"].append({"hip": (-0.4, -5.6), "chest": (0.2, -10.0), "head": (0.9, -14.4), "tilt": -0.16,
                             "lnear": (1.4, -1.6 - 1.6 * c, -0.25), "lfar": (1.9, -1.6 + 1.6 * c, -0.25), "near": (4.9, -14.2 + 2.6 * c), "nbend": 1,
                             "far": (5.7, -14.2 - 2.6 * c), "fbend": 1, "beard": 0.3, "tool": None})
    return out


LAYERS = ["body", "cloth", "beard", "apron", "hand"]


def frame(job):
    """All layers of one frame are cut out of the same painting, so that they fit seamlessly."""
    action, k, apron, scale = job
    s = figure(poses()[action][k], apron, scale)
    pic = s.oil(np.random.default_rng(21), 0.36, rough=0.12)
    out = [pic]
    for name in LAYERS[1:]:
        m = s.tags.get(name)
        out.append(np.dstack([pic[..., :3], pic[..., 3] * (smooth(0.15, 0.85, m) if m is not None else 0)]).astype(F))
    return job, out


def small(img, n):
    """Averages n x n pixels, colours weighted with their opacity."""
    h, w = img.shape[0] // n, img.shape[1] // n
    a = img[..., 3:]
    p = np.concatenate([img[..., :3] * a, a, img[..., :3]], 2).reshape(h, n, w, n, 7).mean((1, 3))
    col = np.where(p[..., 3:4] > 0.004, p[..., :3] / np.maximum(p[..., 3:4], 0.004), p[..., 4:])
    seen = blur(p[..., 3], 2) > 0.001
    return np.concatenate([np.where(seen[..., None], col, 0), p[..., 3:4]], 2)


# --- hats and tools. The hat sits on the head at the origin; tools are held at the origin and point up.

def helmet():
    s = Cast(16, 12, 7, 9, 16)
    s.put(s.blob([(-5.0, -0.7), (-4.9, -3.4), (-2.8, -6.4), (0.4, -7.3), (3.6, -6.2), (5.3, -3.4), (5.6, -0.9), (0.4, -1.7)]), rgb("c4ccd6"), r=4.4, lift=1)
    s.put(s.blob([(-1.0, -7.4), (0.6, -8.0), (1.9, -7.2), (2.4, -4.4), (2.2, -1.7), (0.6, -1.8), (0.4, -4.6)]), rgb("d9a94a"), r=0.9, lift=4.2, melt=0.3)
    s.put(s.blob([(-5.9, -0.3), (-5.4, -1.8), (0.2, -2.5), (6.0, -1.9), (7.0, -0.8), (5.6, -0.3), (0.4, -1.1)]), rgb("aab4c2"), r=0.9, lift=3.4, melt=0.25, shadow=0.6)
    s.put(s.circle(4.0, -3.9, 1.6), rgb("8a5f34"), r=1.1, lift=5, shadow=0.5)
    s.put(s.circle(4.35, -3.9, 1.05), rgb("fff0a8"), r=0.8, lift=6, glow=0.85, melt=0.2)
    return s


def headband():
    s = Cast(16, 12, 7, 9, 16)
    s.put(s.blob([(-4.7, -0.4), (-5.0, -3.2), (-3.0, -5.9), (0.2, -6.4), (3.2, -5.4), (4.5, -3.0), (4.2, -1.4), (0, -1.8)]), rgb("6a3c26"), r=3.6, lift=1)
    s.put(s.blob([(-4.4, -5.2), (-5.4, -6.9), (-3.8, -8.4), (-2.0, -7.6), (-2.2, -5.8)]), rgb("6a3c26"), r=1.6, lift=1.4, shadow=0.4)
    s.put(s.blob([(-4.8, -1.4), (-6.9, -0.6), (-6.4, 1.8), (-5.0, 0.6), (-4.2, -0.4)]), rgb("b8342a"), r=0.9, lift=2)
    s.put(s.blob([(-5.0, -1.0), (-5.1, -2.9), (0.2, -3.7), (4.6, -3.2), (4.7, -1.4), (0.2, -1.9)]), rgb("d2402e"), r=1.1, lift=4, melt=0.25, shadow=0.5)
    return s


def pick(head, band):
    s = Cast(20, 20, 10, 16, 16)
    s.put(s.blob([(-0.7, 3.2), (-0.5, -4), (-0.75, -10.4), (0.75, -10.4), (0.6, -4), (0.85, 3.2), (0, 3.6)]), WOOD, r=0.8, lift=1)
    s.put(s.blob([(-8.4, -6.9), (-5.4, -9.6), (-1.6, -11.2), (1.6, -11.2), (5.4, -9.6), (8.4, -6.9), (4.6, -8.2), (1.4, -8.9), (-1.4, -8.9), (-4.6, -8.2)]), head, r=1.2, lift=2, shadow=0.5)
    s.put(s.blob([(-1.5, -8.4), (-1.6, -11.5), (0, -11.9), (1.6, -11.5), (1.5, -8.4), (0, -8.1)]), band, r=1.1, lift=3, shadow=0.4)
    return s


def smith_hammer():
    s = Cast(20, 20, 10, 16, 16)
    s.put(s.blob([(-0.7, 2.6), (-0.5, -3), (-0.7, -8.4), (0.7, -8.4), (0.6, -3), (0.85, 2.6), (0, 3.0)]), WOOD, r=0.8, lift=1)
    s.put(s.blob([(-3.8, -7.2), (-4.0, -10.0), (-1.4, -10.4), (1.6, -10.3), (4.0, -9.6), (4.1, -7.9), (1.4, -7.1), (-1.4, -7.0)]), IRON * 1.1, r=1.6, lift=2, shadow=0.5)
    s.put(s.blob([(-1.0, -7.0), (-1.1, -10.5), (1.0, -10.5), (1.0, -7.0)]), IRON * 0.75, r=0.8, lift=3, melt=0.3)
    return s


PARTS = {"hat_digger": helmet, "hat_forge": headband, "hammer": smith_hammer,
         "pickaxe_0": lambda: pick(rgb("9a8c80"), rgb("7a5638")), "pickaxe": lambda: pick(rgb("8f9db2"), rgb("5a6478")),
         "pickaxe_2": lambda: pick(rgb("5684cc"), rgb("e0a83c")), "pickaxe_3": lambda: pick(rgb("44c8d8"), rgb("e8b640"))}
SCALE = 8  # pixels per unit in the game


def part(name):
    write_png(os.path.join(OUT, name + ".png"), small(PARTS[name]().oil(np.random.default_rng(4), 0.34, rough=0.12), 2))
    return name


def room(_):
    s, rng = forge_room(16)
    write_png(os.path.join(OUT, "forge.png"), small(s.oil(rng, 0.55, rough=0.15), 2))
    s, rng, cut = forge_frame(16)
    pic = s.oil(rng, 0.5, rough=0.15)
    pic[..., 3] *= cut
    write_png(os.path.join(OUT, "frame_forge.png"), small(pic, 2))
    return "forge"


def marks():
    """Where hat and tool sit in every frame, for the game."""
    out = {"size": [WIDE, HIGH], "foot": [OX, OY], "layers": LAYERS, "actions": {}}
    for action, list_ in poses().items():
        out["actions"][action] = [{"hat": [round(float(v), 3) for v in (*p["head"], p.get("tilt", 0.0))], "tool": [round(float(v), 3) for v in p["tool"]] if p["tool"] else None} for p in list_]
    return out


def dwarf_sheets(pool):
    pics = {}
    jobs = [(a, k, ap, 16) for a, l in poses().items() for k in range(len(l)) for ap in (False, True)]
    for job, layers in pool.imap_unordered(frame, jobs):
        pics[job[:3]] = [small(p, 16 // SCALE) for p in layers]
    for ap in (False, True):
        rows = []
        for a, l in poses().items():
            for n in range(len(LAYERS)):
                if a == "stand" or a == "climb":
                    continue
                rows.append(np.concatenate([pics[(a, k, ap)][n] for k in range(8)], 1))
        for n in range(len(LAYERS)):
            rows.append(np.concatenate([pics[(a, k, ap)][n] for a in ("stand", "climb") for k in range(4)], 1))
        write_png(os.path.join(OUT, "dwarf_apron.png" if ap else "dwarf.png"), np.concatenate(rows, 0))
    with open(os.path.join(OUT, "dwarf.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(marks(), f, indent=1)


def main():
    want = sys.argv[1:] or ["forge", "dwarf"]
    os.makedirs(OUT, exist_ok=True)
    with Pool(min(8, os.cpu_count() or 1)) as pool:
        waits = []
        if "forge" in want:
            waits.append(pool.map_async(room, [0]))
        if "dwarf" in want:
            waits.append(pool.map_async(part, list(PARTS)))
            dwarf_sheets(pool)
        for w in waits:
            print("painted", *w.get())


if __name__ == "__main__":
    main()
