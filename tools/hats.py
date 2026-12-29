"""Hats, baskets and tools of the dwarves, built from the pieces of the workshops. Bodies: see figures.py.

Hats: x points to where the dwarf looks, the head has a radius of about 5 and ends at y = 0.6.
Tools: the grip is the origin, the handle runs up along y."""
import numpy as np

import model as m
from cast import rgb
from goods import bright_iron, gold, orange_copper, pick_head, tinted
from halls import barrel, black_iron, leather, soup
from model import Ball, Cone, Model, Planes, frame, unit
from workshops import UP, bright_red, chalk, coal, malachite

MIDDLE = np.array([0.4, 0, 0])


def show_hat(t, rng):
    return t.picture(rng, (-10, -15, 22, 24), 14, 2, -26, 9, 0.7, bright=1.2)


def straw(p, n, seed):
    a = np.arctan2(p[:, 2], p[:, 1])
    weave = 0.5 + 0.28 * np.sin(np.hypot(p[:, 1], p[:, 2]) * 9 + p[:, 0] * 7) + 0.22 * np.sin(a * 46)
    return m.mix(rgb("b8802c"), rgb("ffe08a"), weave[:, None]), 0.08, 8, 0


white = tinted("cfc8c0", "fffaf0", 0.05)
green_felt = tinted("2c6a2a", "6cc04a", 0.1)
teal = tinted("146050", "3cb890", 0.15)
brown_felt = tinted("6c3a20", "b8703c", 0.1)
blue_cloth = tinted("2450a4", "5c94ec", 0.12)
night = tinted("262c48", "525e88", 0.15)
purple = tinted("5c2c90", "a464dc", 0.15)
linen = tinted("a8a098", "eae2d6", 0.05)
yellow = tinted("c87408", "ffb820", 0.7, 24, 0.05)
grain_gold = tinted("c08414", "ffd854", 0.3)
teal_feather = tinted("0c8468", "44e0b0", 0.15)
red_feather = tinted("b82020", "ff5a3c", 0.1)
visor = tinted("2c62c4", "82bcff", 1.0, 26, 0.08)


def dome(t, stuff, r=5.4, high=5.2, y=0.6, tone=1.05):
    a = np.linspace(0, np.pi / 2 * 0.97, 8)
    t.turned(MIDDLE + [0, y, 0], UP, [(np.sin(k) * high, max(np.cos(k), 0.05) * r) for k in a], stuff, tone=tone)


def rim(t, stuff, r=5.8, y=0.4, thick=1.1, tone=1.0):
    t.rod(MIDDLE + [0, y, 0], MIDDLE + [0, y + thick, 0], r, stuff, r * 0.97, tone=tone)


def brim(t, stuff, r, y=0.9, droop=0.5):
    """Wide brim, a bit lower at its rim."""
    t.turned(MIDDLE + [0, y - droop, 0], UP, [(0, r), (0.5, r * 0.97), (0.5 + droop, r * 0.6), (0.9 + droop, r * 0.5)], stuff, tone=1.05)


def nape(t, stuff, long=5.4):
    """Cloth over the neck; only the side towards the eye, the rest would lie on the face."""
    t.add(Ball((-3.2, 1.4 - long * 0.42, 1.8), np.array([[2.5, 0.5, 0], [0, long * 0.68, 0], [0, 0, 2.6]])), stuff, tone=0.95)


def plume(t, foot, tip, wide, stuff):
    foot, tip = np.asarray(foot, float), np.asarray(tip, float)
    f = frame(tip - foot, (1, 0, 0))
    long = np.linalg.norm(tip - foot)
    t.add(Ball((foot + tip) / 2, f @ np.diag([long / 2, wide, 0.45])), stuff, f, foot, tone=1.05)
    t.rod(foot - f[:, 0] * 0.6, tip - f[:, 0] * long * 0.15, 0.2, chalk)


def hat_digger(rng):
    """Helmet with a lamp, light: the game tints it."""
    t = Model(501)
    dome(t, bright_iron, high=6.2)
    rim(t, bright_iron, 6.3, 0.2, 1.0, 1.1)
    for a, b in zip(np.linspace(0.05, 2.6, 9), np.linspace(0.05, 2.6, 9)[1:]):
        t.beam(MIDDLE + [np.cos(a) * 5.5, 0.6 + np.sin(a) * 6.3, 0], MIDDLE + [np.cos(b) * 5.5, 0.6 + np.sin(b) * 6.3, 0], 0.7, 1.5, gold, (0, 0, 1))
    c, d = MIDDLE + [4.6, 3.4, 0.6], unit((1, 0.1, 0.45))
    t.rod(c, c + d * 1.9, 1.75, m.oak, 1.95)
    t.rod(c + d * 1.8, c + d * 2.1, 1.45, m.spark, tone=1.0)
    return show_hat(t, rng)


def hat_mine(rng):
    """Yellow helmet with a wide rim and a candle."""
    t = Model(502)
    dome(t, yellow, high=5.8)
    brim(t, yellow, 7.4)
    c = MIDDLE + [3.9, 3.4, 1.0]
    t.rod(c, c + [0, 3.8, 0], 0.85, chalk, tone=1.3)
    t.rod(c - [0, 0.4, 0], c + [0, 0.5, 0], 1.3, m.iron)
    t.add(Ball(c + [0, 5.2, 0], np.diag([0.8, 1.6, 0.8])), m.ember, tone=1.2)
    t.add(Ball(c + [0, 4.9, 0.6], np.diag([0.45, 0.9, 0.45])), m.spark, tone=1.0)
    t.lamp(c + [0, 5, 2], (1.0, 0.7, 0.3), 5, 0.7)
    return show_hat(t, rng)


def hat_quarry(rng):
    """Dusty kerchief with blue dots, knotted at the back."""
    t = Model(503)
    dome(t, linen, 5.5, 4.9)
    rim(t, linen, 5.7, 0.3, 1.2, 0.85)
    for k in range(26):
        a, u = k * 2.4, (k + 0.5) / 26
        w = np.array([np.cos(a) * np.sqrt(1 - u * u) * 5.15, 0.8 + u * 4.6, np.sin(a) * np.sqrt(1 - u * u) * 5.15])
        t.ball(MIDDLE + w, 0.5, blue_cloth, 1.15)
    t.ball((-5.2, 1.0, 1.4), 1.2, linen, 1.0)
    for y in (-2.4, 0.4):
        t.beam((-5.2, 1.0, 1.4), (-8.6, y, 2.0), 1.7, 0.6, linen, tone=1.05)
    return show_hat(t, rng)


def hat_farm(rng):
    """Straw hat."""
    t = Model(504)
    dome(t, straw, 4.7, 5.2, 1.0)
    brim(t, straw, 8.8, 0.9, 0.7)
    t.rod(MIDDLE + [0, 1.5, 0], MIDDLE + [0, 3.0, 0], 5.0, bright_red, 4.75)
    return show_hat(t, rng)


def hat_grove(rng):
    """Green pointed cap with a red feather."""
    t = Model(505)
    way = [np.array(p, float) for p in [(0.4, 1, 0), (0.2, 3.6, 0), (-1.0, 6.2, 0), (-3.2, 8.0, 0), (-6.0, 8.2, 0), (-7.8, 7.0, 0)]]
    size = [5.4, 4.7, 3.3, 2.0, 1.0, 0.4]
    for a, b, ra, rb in zip(way, way[1:], size, size[1:]):
        t.rod(a, b, ra, green_felt, rb, tone=1.05, seed=4)
        t.ball(b, rb, green_felt, 1.05)
    t.rod(MIDDLE + [0, 0.4, 0], MIDDLE + [0, 2.0, 0], 5.9, green_felt, 5.7, tone=0.8)
    plume(t, (1.6, 1.6, 5.2), (3.8, 9.6, 5.4), 1.3, red_feather)
    return show_hat(t, rng)


def hat_sawmill(rng):
    """Flat cap with a pencil behind the ear."""
    t = Model(506)
    t.add(Ball((-0.2, 2.6, 0), np.array([[6.4, 0.6, 0], [-0.6, 2.7, 0], [0, 0, 5.9]])), brown_felt, tone=1.05)
    rim(t, brown_felt, 5.5, 0.4, 1.5, 0.85)
    t.add(Ball((5.4, 1.0, 0), np.array([[3.0, 0, 0], [-0.5, 0.5, 0], [0, 0, 4.0]])), brown_felt, tone=0.9)
    t.ball((-0.6, 5.4, 0), 0.7, brown_felt, 0.9)
    t.rod((-4.8, -0.2, 5.4), (2.6, 1.6, 5.8), 0.55, yellow, tone=1.1)
    t.rod((2.6, 1.6, 5.8), (3.9, 1.9, 5.9), 0.55, m.pale, 0.08)
    return show_hat(t, rng)


def hat_stonecutter(rng):
    """Folded paper cap with a blue band."""
    t = Model(507)
    t.block((0.4, 3.6, 0), (9.4, 6.0, 9.0), white, frame((1, 0, 0)), 0.25, tone=1.1)
    t.block((0.4, 1.5, 0), (10.4, 2.6, 10.0), blue_cloth, frame((1, 0, 0)), 0.25, tone=1.1)
    t.beam((0.4, 6.7, -4.4), (0.4, 6.7, 4.4), 0.4, 9.0, white, tone=0.95)
    return show_hat(t, rng)


def goggles(t, frame_stuff, glass):
    t.rod(MIDDLE + [0, 1.4, 0], MIDDLE + [0, 2.5, 0], 5.75, m.oak, tone=0.7)
    for z in (-1.9, 2.1):
        c, d = np.array([5.0, 2.0, z]), unit((1, 0.15, 0.25 + z * 0.08))
        t.rod(c, c + d * 1.5, 1.75, frame_stuff, 1.9)
        t.rod(c + d * 1.45, c + d * 1.75, 1.35, glass, tone=1.05)


def hat_copper_smelter(rng):
    """Green hood with copper goggles."""
    t = Model(508)
    nape(t, teal)
    dome(t, teal)
    goggles(t, orange_copper, m.glass)
    return show_hat(t, rng)


def hat_smelter(rng):
    """Leather hood with goggles."""
    t = Model(509)
    nape(t, leather)
    dome(t, leather, tone=1.15)
    goggles(t, gold, m.ember)
    return show_hat(t, rng)


def hat_steelworks(rng):
    """Blue face shield, folded up, over a dark hood."""
    t = Model(510)
    nape(t, night, 6.0)
    dome(t, night)
    rim(t, bright_iron, 5.8, 1.2, 1.1)
    f = frame((0.30, 0.95, 0), (1, 0, 0))  # long side of the shield, its front, across
    c = np.array([5.3, 6.2, 0.4])
    for s in (-1, 0, 1):
        a = np.radians(32 * s)
        g = np.stack([f[:, 0], f[:, 1] * np.cos(a) + f[:, 2] * np.sin(a), f[:, 2] * np.cos(a) - f[:, 1] * np.sin(a)], 1)
        t.block(c + f[:, 2] * 3.0 * s - f[:, 1] * 0.85 * abs(s), (7.8, 0.8, 3.5), visor, g, 0.25, tone=1.05)
    t.block(c + f[:, 0] * 0.8 + f[:, 1] * 0.5, (3.2, 0.5, 4.4), gold, f, 0.2)
    t.block(c + f[:, 0] * 0.8 + f[:, 1] * 0.85, (1.9, 0.4, 3.2), m.ember, f, 0.1, tone=1.2)
    t.rod((1.4, 2.6, 4.6), (1.6, 2.6, 6.2), 1.2, gold)
    return show_hat(t, rng)


def hat_coppersmith(rng):
    """Beaten copper cap with a green feather."""
    t = Model(511)
    dome(t, orange_copper, high=5.4)
    brim(t, orange_copper, 7.2)
    for k in range(14):
        a = k * np.pi / 7
        t.ball(MIDDLE + [np.cos(a) * 5.3, 2.2, np.sin(a) * 5.3], 0.42, gold, 1.1)
    plume(t, (-2.6, 1.8, 5.0), (-6.6, 10.6, 4.2), 1.5, teal_feather)
    return show_hat(t, rng)


def hat_workshop(rng):
    """Blue cap with a brass gear."""
    t = Model(512)
    dome(t, blue_cloth, high=5.4)
    rim(t, blue_cloth, 5.6, 0.4, 1.3, 0.75)
    t.add(Ball((6.0, 0.9, 0), np.array([[3.4, 0, 0], [-0.6, 0.5, 0], [0, 0, 4.2]])), blue_cloth, tone=0.8)
    t.gear((2.9, 3.6, 4.3), (0.55, 0.35, 1), 2.1, 1.0, gold, 8, 4)
    return show_hat(t, rng)


def hat_thrower(rng):
    """War helmet with a red crest."""
    t = Model(513)
    dome(t, bright_iron, 5.5, 5.8)
    rim(t, gold, 6.0, 0.3, 1.3)
    for k, a in enumerate(np.linspace(0.5, 3.0, 17)):
        out = np.array([np.cos(a), np.sin(a) * 1.05, 0])
        foot, tip = MIDDLE + [0, 0.6, 0] + out * 5.0, MIDDLE + [0, 0.6, 0] + out * (8.0 + 0.9 * np.sin(a)) + [-0.8, 0, 0]
        t.beam(foot, tip, 1.55, 1.7, red_feather, bevel=0.3, tone=1.1 if k % 2 else 0.92)
    t.beam((5.9, 1.4, 1.2), (6.3, -2.8, 1.2), 1.1, 0.7, bright_iron, (0, 0, 1))
    return show_hat(t, rng)


def hat_pitch(rng):
    """Dark hood against the splashes, with a purple hem."""
    t = Model(514)
    nape(t, night, 7.0)
    dome(t, night, 5.8, 6.2, 0.4)
    for k in range(9):
        t.ball((-1.4 - k * 0.72, 4.6 + 2.2 * np.sin(k * 0.34), 0), 2.7 - k * 0.28, night, 1.05)
    rim(t, purple, 6.1, 0.2, 1.4, 1.15)
    t.ball((-2.0, 0.6, 5.6), 0.95, orange_copper, 1.1)
    return show_hat(t, rng)


def hat_powder(rng):
    """Tall purple hat, a bit singed."""
    t = Model(515)
    t.turned(MIDDLE + [0, 0.8, 0], UP, [(0, 5.0), (3, 4.5), (8.0, 4.8)], purple, tone=1.05)
    t.turned(MIDDLE + [0, 8.6, 0], UP, [(0, 4.85), (1.0, 4.9)], coal, tone=0.9)
    for k in range(9):
        a = k * 0.7
        t.rock(MIDDLE + [np.cos(a) * 3.9, 9.6 + 0.5 * (k % 3), np.sin(a) * 3.9], 1.1, m.ember if k % 4 == 1 else coal, faces=9)
    brim(t, purple, 7.4)
    t.rod(MIDDLE + [0, 1.6, 0], MIDDLE + [0, 3.3, 0], 5.1, yellow, 4.75, tone=1.05)
    return show_hat(t, rng)


def hat_kitchen(rng):
    """Tall white cook's hat."""
    t = Model(516)
    for k in range(7):
        a = k * 2 * np.pi / 7
        t.ball(MIDDLE + [np.cos(a) * 3.4, 6.4, np.sin(a) * 3.4], 3.0, white, 1.1)
    t.ball(MIDDLE + [0, 8.0, 0], 3.6, white, 1.15)
    t.rod(MIDDLE + [0, 0.5, 0], MIDDLE + [0, 5.0, 0], 5.2, white, 4.9, tone=1.05)
    rim(t, bright_red, 5.35, 0.7, 0.9)
    return show_hat(t, rng)


def hat_brewery(rng):
    """Green cap with a golden ear of grain."""
    t = Model(517)
    dome(t, green_felt)
    brim(t, green_felt, 7.2)
    t.rod(MIDDLE + [0, 1.4, 0], MIDDLE + [0, 2.4, 0], 5.55, gold, 5.4)
    foot, tip = np.array([-2.6, 1.6, 5.2]), np.array([-5.0, 10.0, 4.6])
    t.rod(foot, tip, 0.3, grain_gold)
    for k in range(9):
        c = foot + (tip - foot) * (0.42 + 0.07 * k)
        s = 1 if k % 2 else -1
        t.add(Ball(c + [s * 0.75, 0.3, 0.2], frame((s * 0.55, 1, 0)) @ np.diag([1.15, 0.62, 0.62])), grain_gold, tone=1.1)
    return show_hat(t, rng)


def hat_forge(rng):
    """Red bandana, knotted at the back."""
    t = Model(518)
    dome(t, bright_red, 5.4, 5.0)
    rim(t, bright_red, 5.65, 0.3, 1.5, 0.8)
    t.ball((-5.0, 1.0, 1.6), 1.25, bright_red, 0.95)
    for y in (-3.0, -0.4):
        t.beam((-5.2, 1.0, 1.6), (-8.0, y, 2.2), 1.8, 0.6, bright_red, tone=1.05)
    return show_hat(t, rng)


def pack(t, rng):
    return t.picture(rng, (-14, -24, 28, 28), 14, 2, 14, 14, 0.7, bright=1.2)


def basket(rng):
    """Carried on the back."""
    t = Model(531)
    c = np.array([-6.8, 5.0, 0])
    t.turned(c, UP, [(0, 2.1), (6.2, 2.9)], m.oak, [Cone(c + [0, 5, 0], c + [0, 8, 0], 2.3, 2.5)], tone=0.8)
    for k in range(6):
        t.ring(c + [0, 0.4 + k * 1.05, 0], UP, 2.15 + 0.135 * k, 0.46, straw, steps=18)
    for k in range(12):
        a = k * np.pi / 6
        way = np.array([np.cos(a), 0, np.sin(a)])
        t.rod(c + way * 2.5, c + way * 3.3 + [0, 6.2, 0], 0.24, m.wood)
    t.ring(c + [0, 6.4, 0], UP, 3.0, 0.55, m.rope, steps=20)
    return pack(t, rng)


def load(rng):
    """What lies in the basket. Light grey, tinted by the goods."""
    t = Model(532)
    for x, y, z, r in [(-8.5, 12.4, 0.8, 1.5), (-5.2, 12.4, 0.9, 1.5), (-6.8, 13.4, 0, 1.8), (-6.9, 12.2, 1.6, 1.4)]:
        t.rock((x, y, z), r, chalk, faces=14, rough=0.2, tone=1.2)
    return pack(t, rng)


# --- tools

def show_tool(t, rng, yaw=16):
    return t.picture(rng, (-10, -16, 20, 20), 14, 2, yaw, 0, 0.7, bright=1.2)


def handle(t, top, low=-3.4, r=0.72):
    t.turned((0, low, 0), UP, [(0, r * 1.2), (0.8, r * 1.15), (3.0, r * 0.95), (top - low, r)], m.wood, tone=1.1)


def pickaxe(rng, head, band, seed):
    t = Model(seed)
    handle(t, 11.4)
    pick_head(t, (0, 0.4, 0), 10.0, np.pi / 2, 0.92, 1.25, head)
    t.block((0, 10.3, 0), (2.7, 2.7, 2.6), band, bevel=0.3, tone=1.05)
    return show_tool(t, rng)


def pickaxe_0(rng):
    return pickaxe(rng, tinted("6c5e54", "b8a698", 0.2), m.rope, 541)


def pickaxe_1(rng):
    return pickaxe(rng, bright_iron, black_iron, 542)


def pickaxe_2(rng):
    return pickaxe(rng, visor, gold, 543)


def pickaxe_3(rng):
    return pickaxe(rng, tinted("14a0c0", "7cf8ff", 1.2, 30, 0.25), gold, 544)


def hammer(rng):
    t = Model(545)
    handle(t, 9.6)
    t.block((0, 8.7, 0), (7.2, 3.0, 3.0), bright_iron, bevel=0.3, tone=0.95)
    for s in (-1, 1):
        t.block((s * 3.7, 8.7, 0), (1.3, 3.7, 3.6), bright_iron, bevel=0.35, tone=1.15)
    t.block((0, 8.7, 0), (1.8, 3.4, 3.4), m.iron, bevel=0.2)
    return show_tool(t, rng)


def axe(rng):
    t = Model(546)
    handle(t, 11.4)
    t.block((0.2, 9.2, 0), (2.6, 3.4, 2.3), black_iron, bevel=0.3, tone=1.2)
    t.slab([(1.0, 7.8), (1.0, 10.6), (5.6, 13.0), (6.6, 11.4), (6.9, 9.2), (6.5, 7.0), (5.4, 5.4)], -0.6, 0.6, bright_iron, 0.35, tone=1.0)
    t.slab([(5.7, 13.0), (6.9, 11.4), (7.3, 9.2), (6.9, 6.9), (5.5, 5.3), (6.0, 9.2)], -0.35, 0.35, chalk, 0.2, tone=1.4)
    return show_tool(t, rng)


def hoe(rng):
    t = Model(547)
    handle(t, 11.4)
    t.string([(0, 10.6, 0), (2.6, 10.8, 0), (4.6, 9.8, 0)], 0.75, black_iron)
    t.slab([(3.2, 9.8), (5.6, 10.2), (6.8, 5.6), (5.4, 5.2)], -2.0, 2.0, bright_iron, 0.3)
    t.rod((0, 9.9, 0), (0, 11.3, 0), 1.05, black_iron)
    return show_tool(t, rng, 24)


def saw(rng):
    t = Model(548)
    t.slab([(-1.8, 2.0), (1.6, 2.0), (1.0, 13.0), (-0.7, 13.0)], -0.3, 0.3, bright_iron, 0.15, UP, 1.05)
    for k in range(9):
        x, y = 1.5 - k * 0.055, 3.0 + k * 1.1
        t.slab([(x, y), (x + 1.0, y + 0.75), (x, y + 1.05)], -0.25, 0.25, bright_iron, 0.1, UP, 1.15)
    t.ring((0, 0, 0), (0, 0, 1), 2.1, 0.75, m.wood, steps=24)
    t.block((0, 2.3, 0), (3.4, 1.3, 1.2), gold, bevel=0.2)
    return show_tool(t, rng, 0)


def tongs(rng):
    t = Model(549)
    for s in (-1, 1):
        t.string([(s * 1.2, -3.4, s * 0.2), (s * 0.4, 3.8, s * 0.3), (-s * 1.7, 6.6, s * 0.3), (-s * 1.5, 10.0, 0)], 0.5, black_iron)
    t.rod((0, 4.2, -0.9), (0, 4.2, 1.1), 0.9, m.iron, tone=1.3)
    t.block((0, 9.6, 0), (2.8, 3.8, 2.4), m.ember, bevel=0.3, tone=1.15)
    return show_tool(t, rng)


def wrench(rng):
    t = Model(550)
    t.beam((0, -3.6, 0), (0, 8.4, 0), 1.6, 1.1, bright_iron, (1, 0, 0), 0.35, 1.0)
    gap = Planes([[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]], [1.25, 1.25, 20, -9.6, 5, 5], (0, 12, 0), 8, 0.1)
    t.rod((0, 9.9, -0.8), (0, 9.9, 0.8), 3.1, bright_iron, cut=[gap], tone=1.05)
    t.rod((0, -2.6, -0.8), (0, -2.6, 0.8), 1.3, bright_red)
    return show_tool(t, rng)


def ladle(rng):
    t = Model(551)
    handle(t, 9.4, -3.8, 0.6)
    c = np.array([0, 8.6, 0.6])
    t.turned(c, UP, [(0, 1.3), (0.9, 2.3), (2.2, 2.9), (3.0, 3.0)], bright_iron, [Cone(c + [0, 2.4, 0], c + [0, 5, 0], 2.5, 2.6)])
    t.rod(c + [0, 2.0, 0], c + [0, 2.6, 0], 2.5, soup, tone=1.1)
    return t.picture(rng, (-10, -16, 20, 20), 14, 2, 10, 24, 0.7, bright=1.2)


def mug(rng):
    t = Model(552)
    t.string([(1.4, 1.6, 0), (-1.0, 1.4, 0), (-1.2, -1.4, 0), (1.4, -1.6, 0)], 0.55, m.oak)
    barrel(t, (3.0, -2.6, 0), 2.4, 5.4, m.wood)
    for k in range(9):
        a, d = k * 2.4, 0.72 * np.sqrt(k)
        t.ball((3.0 + np.cos(a) * d, 3.3 + 0.4 * (1 - d / 2), np.sin(a) * d), 1.0, chalk, 1.35)
    return show_tool(t, rng)


ALL = {"hat_digger": hat_digger, "hat_mine": hat_mine, "hat_quarry": hat_quarry, "hat_farm": hat_farm, "hat_grove": hat_grove, "hat_sawmill": hat_sawmill,
       "hat_stonecutter": hat_stonecutter, "hat_copper_smelter": hat_copper_smelter, "hat_smelter": hat_smelter, "hat_steelworks": hat_steelworks,
       "hat_coppersmith": hat_coppersmith, "hat_workshop": hat_workshop, "hat_thrower": hat_thrower, "hat_pitch": hat_pitch, "hat_powder": hat_powder,
       "hat_kitchen": hat_kitchen, "hat_brewery": hat_brewery, "hat_forge": hat_forge, "basket": basket, "load": load, "pickaxe_0": pickaxe_0, "pickaxe": pickaxe_1,
       "pickaxe_2": pickaxe_2, "pickaxe_3": pickaxe_3, "hammer": hammer, "axe": axe, "hoe": hoe, "saw": saw, "tongs": tongs, "wrench": wrench, "ladle": ladle, "mug": mug}
