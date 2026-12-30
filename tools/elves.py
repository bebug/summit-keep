"""Elves, built and painted like the traps: long, slim and pointed, the leaf comes back everywhere.
One skeleton, every step is a picture of its own. They walk to the right and are seen almost from the side.

x points to where they go, y up, z towards the eye; the soles are at y = 0. Body and head have their own
frames: points are given for an elf who stands upright, `Elf.body` and `Elf.head` lean and lift them."""
import numpy as np

import model as m
from figures import joint
from goods import gold, tinted
from model import Ball, Cone, Model, Planes, frame, unit

BOX = (-16, -36, 40, 40)  # canvas of a frame, as for the other slim figures
YAW, PITCH = -13, 5  # almost from the side: they look where they go, not at the player
UP = (0, 1, 0)

SKIN = tinted("dca07c", "f0bc98", 0.05, 8, 0.36)
lip = tinted("b0564a", "cc7464", 0.05, 8, 0.4)
white = tinted("e8ecec", "ffffff", 0.2, 18, 0.5)
IRIS = tinted("1c7a58", "38b484", 0.3, 18, 0.6)
ink = tinted("2a1a1e", "3a262a", 0, 8, 0.8)
hair, hair_dark = tinted("b98a40", "f2d690", 0.4, 16), tinted("8c602c", "cc9e54", 0.3)
leaf, young_leaf, old_leaf = tinted("2c6a2e", "509c3c", 0.1), tinted("52882e", "8ebe4a", 0.12), tinted("1c4630", "327044", 0.08)
cloak = tinted("1f5438", "38864f", 0.08)
hose, boot, boot_dark = tinted("5a4634", "80633f", 0.05), tinted("5e361e", "9c6034", 0.22), tinted("4a2818", "7c4826", 0.2)
steel, dark_steel = tinted("77869e", "d3dcea", 0.9, 24), tinted("4c5870", "8896b2", 0.8, 24)
pearl, brass = tinted("a9b4c4", "f4f6fa", 0.9, 24), tinted("a8701c", "f2c04c", 0.95, 24)
bark, bark_light = tinted("40281e", "74503a", 0.08), tinted("6e4c2c", "a87e4a", 0.12)
green_glow, violet_glow = tinted("3cc46a", "b4ffb0", 0.5, 20, 0.75), tinted("a040e0", "f0a8ff", 0.5, 20, 0.75)
feather, silver, belt = tinted("b02424", "f05a40", 0.1), tinted("8ca4c4", "e6eefa", 1.0, 26), tinted("5a2e1a", "8e5030", 0.25)


def spline(pts, n):
    p = np.array(pts, float)
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for k in range(1, len(q) - 2):
        a, b, c, d = q[k - 1:k + 3]
        for t in np.arange(n) / n:
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [p[-1]])


def tube(t, pts, radii, stuff, n=5, tone=1.0):
    """Limb, strand or fold: every point has its own radius."""
    r = np.maximum(spline([[x] for x in radii], n)[:, 0], 0.05)
    p = spline(pts, n)
    seed = int(t.rng.integers(1, 9999))
    for a, b, x, y in zip(p, p[1:], r, r[1:]):
        t.rod(a, b, x, stuff, y, tone=tone, seed=seed)
    for q, x in zip(p, r):
        t.add(Ball(q, x), stuff, np.eye(3), p[0], tone=tone, seed=seed)


def blade(t, foot, tip, out, wide, stuff, thick=0.45, belly=0.4, tone=1.0, rib=None):
    """Pointed leaf. out: where its face looks, belly: how far up it is widest."""
    foot, tip = np.asarray(foot, float), np.asarray(tip, float)
    f = frame(tip - foot, out)
    along, face, side = f.T
    long = np.linalg.norm(tip - foot)
    u = np.linspace(0, 1, 8)
    w = np.where(u < belly, np.sin(u / belly * np.pi / 2) * 0.75 + 0.25, np.maximum(np.cos((u - belly) / (1 - belly) * np.pi / 2), 0) ** 0.8) * wide
    rim = [(a * long, b) for a, b in zip(u, w)] + [(a * long, -b) for a, b in zip(u[::-1], w[::-1])]
    c = np.mean(rim, 0)
    mid = foot + along * c[0]
    n, d = [face, -face], [face @ mid + thick / 2, -face @ mid + thick / 2]
    for a, b in zip(rim, rim[1:] + rim[:1]):
        e = np.subtract(b, a)
        if np.hypot(*e) < 1e-3:
            continue
        q = unit([e[1], -e[0]])
        q = q if q @ np.subtract(a, c) > 0 else -q
        n.append(along * q[0] + side * q[1])
        d.append(n[-1] @ (foot + along * a[0] + side * a[1]))
    t.add(Planes(n, d, mid, max(long * 0.6, wide), 0.35), stuff, f, foot, tone=tone)
    if rib:
        t.rod(foot + face * thick * 0.45, foot + along * long * 0.88 + face * thick * 0.45, 0.17, rib, 0.06, tone=1.0)


def plank(t, outline, at, across, up, thick, stuff, tone=1.0, bevel=0.25):
    """Convex plate at any angle, its outline given along across and up."""
    across, up, at = unit(across), unit(up), np.asarray(at, float)
    face = np.cross(across, up)
    p = np.asarray(outline, float)
    c = p.mean(0)
    mid = at + across * c[0] + up * c[1]
    n, d = [face, -face], [face @ at + thick / 2, -face @ at + thick / 2]
    for a, b in zip(p, np.roll(p, -1, 0)):
        if np.hypot(*(b - a)) < 1e-3:
            continue
        q = unit([b[1] - a[1], a[0] - b[0]])
        q = q if q @ (a - c) > 0 else -q
        n.append(across * q[0] + up * q[1])
        d.append(n[-1] @ (at + across * a[0] + up * a[1]))
    t.add(Planes(n, d, mid, max(np.linalg.norm(p - c, axis=1).max(), thick), bevel), stuff, frame(up, face), at, tone=tone)


def spin(a):
    return np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]])


class Elf:
    """pose: hip (x, y), lean and nod (radians, forwards), feet and hands: near and far, blow: how much hair
    and cloak fly, sway: phase of their waves, spear (angle from upright, length above the hand) or None."""
    HIP, NECK = np.array([0, 11.6, 0.0]), np.array([1.0, 21.6, 0.0])

    def __init__(self, pose, look):
        self.t, self.pose, self.look = Model(77), pose, look
        self.wide = look.get("wide", 1.0)  # of shoulders and chest
        self.plate = look.get("plate")
        self.lean, self.nod = spin(-pose["lean"]), spin(-pose["lean"] - pose["nod"])
        self.at = np.array([*pose["hip"], 0.0])

    def body(self, x, y=0.0, z=0.0):
        return self.lean @ (np.array([x, y, z], float) - self.HIP) + self.at

    def head(self, x, y, z):
        """From the middle of the head."""
        return self.nod @ (np.array([0.9, 4.3, 0]) + np.array([x, y, z], float) * 1.14) + self.body(*self.NECK)

    def egg(self, c, axes, stuff, tone=1.0, turn=None):
        self.t.add(Ball(c, (self.lean if turn is None else turn) @ np.diag(axes).astype(float)), stuff, np.eye(3), c, tone=tone)

    def leg(self, foot, z, tone):
        """foot: ankle x, y and how far the toes point up."""
        t, look = self.t, self.look
        shoe = self.plate or look.get("boot", boot)
        sit = getattr(self, "astride", 0)  # legs apart around the back of the eagle
        hip, ankle = self.at + [0.1, 0, z], np.array([foot[0], foot[1], z + np.sign(z) * sit])
        knee = np.array([*joint(hip[:2], ankle[:2], 5.2, 5.2, 1), z * 1.1 + np.sign(z) * sit * 0.85])
        tube(t, [hip, (hip + knee) / 2 + [0.25, 0, 0], knee], [1.2, 1.25, 0.98], look.get("hose", hose), tone=tone)
        self.knees = max(getattr(self, "knees", -9), knee[0])
        down = unit(ankle - knee)
        top = knee + down * 0.8
        tube(t, [top, (knee + ankle) / 2 - unit(np.cross(down, [0, 0, 1])) * -0.3, ankle], [1.15, 1.12, 0.72], shoe, tone=tone)
        sole = spin(foot[2])
        tube(t, [ankle - sole @ [0.45, 0.3, 0], ankle + sole @ [1.9, -0.95, 0], ankle + sole @ [3.9, -0.5, 0]], [0.85, 0.8, 0.2], shoe, tone=tone)
        if self.plate:  # knee guard with a point
            self.egg(knee + [0.35, 0, 0], (1.15, 1.2, 1.2), self.plate, tone * 1.05, np.eye(3))
            blade(t, knee + [0.9, -0.9, 0], knee + [1.5, 2.1, 0], (1, 0.1, 0.5), 0.8, look["trim"], 0.4, tone=tone)
            return
        for g in range(5):  # cuff of leaves
            a = g * 2 * np.pi / 5 + 0.5
            s = np.array([np.cos(a), 0, np.sin(a)])
            blade(t, top + s * 1.15 - down * 0.7, top + s * 1.9 + down * 2.0, s, 0.75, boot_dark if g % 2 else look["under"], 0.3, tone=tone)

    def cloak(self):
        t, blow, sway, w = self.t, self.pose["blow"], self.pose["sway"], self.wide
        one, two = self.look["cloak"]
        for j in range(9):
            z, wave = (-2.6 + 5.2 * j / 8) * w, 0.6 * np.sin(j * 2.1)
            pts = [self.body(-0.7, 20.8, z * 0.72)]
            for k, (fly, hang, y, wide) in enumerate((((-2.5), -2.2, 17.2, 0.95), (-4.5, -2.8, 12.2, 1.05), (-7.4, -3.2, 7.4, 1.15), (-10.2, -3.8, 5.0, 1.2))):
                flap = np.sin(sway - k * 1.1 + j * 0.35) * 0.3 * k * (0.4 + 0.6 * blow)
                pts.append(self.body(hang + (fly - hang) * blow + wave * k * 0.4 - (w - 1) * 2, y + flap + 0.15 * k * np.cos(j * 1.7), z * wide))
            tube(t, pts, [0.75, 0.95, 1.1, 1.15, 0.35], one if j % 2 else two, tone=0.95 + 0.12 * (j % 3))

    def torso(self):
        look, w = self.look, self.wide
        tube(self.t, [self.body(x, y) for x, y in ((0, 11.8), (0.15, 14.4), (0.7, 17.4), (0.9, 19.8), (1.0, 21.4))], np.array([2.05, 1.65, 2.1, 2.0, 1.0]) * [1, w, w, w, 1], look["cloth"])
        self.egg(self.body(0.7, 18.2), (1.95 * w, 2.6, 2.6 * w), look["cloth"])
        if self.plate:  # breastplate with a ridge and hoops below
            self.egg(self.body(0.85, 18.3), (2.35 * w, 3.0, 2.85 * w), self.plate, 1.05)
            for k in range(3):
                self.egg(self.body(0.25, 15.9 - k * 0.8), ((2.05 - k * 0.05) * w, 0.95, (2.3 - k * 0.05) * w), self.plate, 0.95 - k * 0.04)
            blade(self.t, self.body(2.3 * w, 15.9, 1.2), self.body(2.4 * w, 20.3, 1.2), (0.8, 0, 0.6), 0.75, look["trim"], 0.5, 0.65)

    def skirt(self):
        t, blow, sway, look = self.t, self.pose["blow"], self.pose["sway"], self.look
        out = 1 + (self.wide - 1) * 0.5
        for lay, (n, r, low, top, wide, stuff) in enumerate(((9, 3.7, 7.3, 13.4, 1.55, look["cloth"]), (8, 3.3, 9.3, 13.8, 1.35, look["leaf"]))):
            for g in range(n):
                a = g * 2 * np.pi / n + 0.35 * lay
                c, s = np.cos(a), np.sin(a)
                swing = 0.35 * np.sin(sway + g * 1.9) - 0.7 * blow
                blade(t, self.body(0.05 + c * 1.45 * out, top, s * 1.45 * out), self.body(swing + c * r * out, low + 0.5 * np.sin(g * 2.3), s * r * out), (c, 0.25, s), wide * out, stuff, 0.35, 0.55, t.rng.uniform(0.9, 1.1), look["under"] if lay else None)

    def robe(self):
        """Long folds down to the feet, the steps push them forwards and backwards."""
        t, p, sway, look = self.t, self.pose, self.pose["sway"], self.look
        ahead = max(p["near_foot"][0], p["far_foot"][0]) + 0.4
        behind = min(p["near_foot"][0], p["far_foot"][0]) - 0.9 - 1.6 * p["blow"]
        up = 0.6 * (min(p["near_foot"][1], p["far_foot"][1]) - 1.75)
        for j in range(18):
            a = j * 2 * np.pi / 18
            c, s = np.cos(a), np.sin(a)
            hem = np.array([np.interp(c, [-1, 1], [behind, ahead]) + 0.3 * np.sin(sway + j), 1.9 + up + 0.45 * np.sin(j * 2.3) + 0.3 * (c < 0) * p["blow"], s * 3.3])
            top = self.body(0.05 + c * 1.6, 13.6, s * 1.6)
            upper, lower = top * 0.62 + hem * 0.38 + [c * 0.7, 0, s * 0.8], top * 0.25 + hem * 0.75 + [c * 0.3, 0, s * 0.4]
            if c > 0:  # a knee pushes the cloth forwards
                upper[0] += c * max(self.knees + 0.5 - upper[0] / max(c, 0.5), 0)
                lower[0] += c * max(self.knees + 0.3 - lower[0] / max(c, 0.5), 0)
            tube(t, [top, upper, lower, hem], [0.6, 0.95, 1.05, 0.62], look["cloth"] if j % 3 else look["fold"], tone=0.95 + 0.1 * (j % 2))
        if look.get("hem"):  # ragged leaves or thorns over the folds
            for g in range(9):
                a = g * 2 * np.pi / 9 + 0.3
                c, s = np.cos(a), np.sin(a)
                blade(t, self.body(0.05 + c * 1.7, 13.6, s * 1.7), self.body(c * 3.4 - 0.5 * p["blow"], 8.0 + np.sin(g * 2.1), s * 3.3), (c, 0.25, s), 1.15, look["hem"], 0.35, 0.5, t.rng.uniform(0.9, 1.1), look["leaf"])

    def girdle(self):
        t, out = self.t, 1 + (self.wide - 1) * 0.7
        tube(t, [self.body(0.1, 13.3), self.body(0.12, 13.8), self.body(0.15, 14.3)], np.array([1.95, 2.0, 1.9]) * out, belt, 1)
        self.egg(self.body(1.35 * out, 13.8, 1.5 * out), (0.7, 0.75, 0.45), gold, 1.1)
        if not self.plate and not self.look.get("robe"):
            tube(t, [self.body(-0.6, 20.2, 2.0), self.body(1.7, 17.6, 2.15), self.body(1.9, 14.4, 1.4)], [0.28, 0.3, 0.28], belt)

    def collar(self):
        t, look = self.t, self.look
        for lay, (n, low, r, stuff, wide) in enumerate(((10, 18.3, 4.0, look["under"], 1.35), (9, 19.5, 3.7, look["leaf"], 1.2))):
            for g in range(n):
                a = g * 2 * np.pi / n + 0.2 + 0.35 * lay
                c, s = np.cos(a) * 0.85, np.sin(a) * 1.08
                blade(t, self.body(0.8 + c, 22.1, s), self.body(0.6 + c * r, low, s * r), (c, 1.0, s), wide, stuff, 0.32, 0.5, t.rng.uniform(0.92, 1.1), look["under"] if lay else None)
        self.egg(self.body(2.6, 21.3, 1.0), (0.6, 0.65, 0.55), gold, 1.2)

    def shoulder(self, side, tone):
        """Three plates over each other, the last one pointed, each with a bright edge."""
        w = self.wide
        for k in range(3):
            c = self.body(0.55, 20.7 - k * 0.95, side * (2.5 * w + 0.35 * k))
            self.egg(c, (2.0 - 0.1 * k, 1.15, 1.6), self.plate, tone * (1.08 - 0.05 * k))
        self.egg(self.body(0.55, 21.5, side * 2.3 * w), (1.2, 0.5, 0.9), self.look["trim"], tone)
        blade(self.t, self.body(0.6, 20.0, side * (2.7 * w + 1.3)), self.body(0.4, 16.9, side * (2.7 * w + 1.7)), (0.1, 0.1, side), 1.1, self.look["trim"], 0.4, 0.35, tone)

    def arm(self, hand, side, tone):
        t, look = self.t, self.look
        root = self.body(0.6, 20.2, 2.3 * side * self.wide)
        back = 1 if look["weapon"] == "mace" and self.pose["arm"] and side > 0 and hand[1] > 17 else -1  # not into the shield
        elbow = np.array([*joint(root[:2], hand[:2], 4.8, 5.0, back), side * 3.9 * self.wide])
        wrist = hand + unit(elbow - hand) * 0.8
        tube(t, [root, (root + elbow) / 2 + [0, 0, 0.3 * side], elbow], np.array([1.1, 1.0, 0.86]) * self.wide ** 0.5, look["cloth"], tone=tone)
        tube(t, [elbow, (elbow + wrist) / 2, wrist], [0.88, 0.8, 0.6], look["cloth"], tone=tone)
        cuff = elbow + (wrist - elbow) * 0.4
        tube(t, [cuff, wrist], [1.1, 0.85] if self.plate else [0.96, 0.74], self.plate or look.get("boot", boot), tone=tone)
        if self.plate:
            self.egg(elbow, (1.05, 1.05, 1.05), self.plate, tone)
            self.shoulder(side, tone)
        glove = look.get("glove", look.get("skin", SKIN))
        tube(t, [cuff, cuff + unit(wrist - elbow) * 0.3], [1.03, 1.0], gold, 2, tone=tone)
        self.egg(hand, (0.8, 0.78, 0.65), glove, tone)
        for g in range(4):
            y = 0.62 - 0.42 * g
            tube(t, [hand + [0.35, y, 0.35], hand + [0.75, y, 0.55], hand + [0.55, y - 0.05, 0.95], hand + [-0.1, y - 0.1, 0.85]], [0.25, 0.27, 0.25, 0.2], glove, 3, tone)

    def spear(self, low, high):
        t, way = self.t, unit(high - low)
        t.rod(low, high, 0.36, m.pale, 0.32, tone=1.05)
        t.rod(low - way * 0.6, low + way * 0.5, 0.42, gold)
        t.turned(high - way * 1.3, way, [(0, 0.45), (0.35, 0.7), (0.8, 0.5), (1.4, 0.75), (1.7, 0.4)], gold, tone=1.1)
        blade(t, high + way * 0.2, high + way * 5.0, (0.2, 0, 1), 1.2, silver, 0.55, 0.32, 1.0, white)

    def sabre(self, hand, angle, tone=1.0):
        """Curved blade, its edge to the front."""
        t = self.t
        way, edge = np.array([np.sin(angle), np.cos(angle), 0.06]), np.array([np.cos(angle), -np.sin(angle), 0])
        t.rod(hand - way * 1.5, hand + way * 0.9, 0.36, boot_dark, tone=tone)
        t.ball(hand - way * 1.7, 0.5, gold, tone)
        tube(t, [hand + way * 1.0 - edge * 1.1 + way * 0.4, hand + way * 0.95, hand + way * 1.0 + edge * 1.2 - way * 0.3], [0.2, 0.36, 0.2], gold, 3, tone)
        u = np.linspace(0, 1, 7)
        mid = [hand + way * (1.1 + 10.4 * v) - edge * (2.6 * v * v - 0.5 * v) for v in u]
        for k in range(6):
            along = unit(mid[k + 1] - mid[k])
            wide = lambda v: 0.62 + 0.75 * v - 1.35 * max(v - 0.55, 0) / 0.45 * v
            size = np.linalg.norm(mid[k + 1] - mid[k])
            across = unit(np.cross(along, [0, 0, 1]))
            a, b = max(wide(u[k]), 0.05), max(wide(u[k + 1]), 0.05)
            plank(t, [(-a, 0), (a, 0), (b, size * 1.03), (-b, size * 1.03)], mid[k], across, along, 0.42, silver, tone * 1.02, 0.03)

    def mace(self, hand, angle, tone=1.0):
        t = self.t
        way = unit([np.sin(angle), np.cos(angle), 0.1])
        t.rod(hand - way * 2.4, hand + way * 7.0, 0.45, bark_light, tone=tone)
        t.ball(hand - way * 2.6, 0.7, gold, tone)
        t.turned(hand + way * 6.2, way, [(0, 0.6), (0.5, 1.0), (1.0, 0.8), (1.6, 1.5), (3.2, 1.8), (4.4, 1.1), (5.2, 0.4)], gold, tone=tone)
        f = frame(way)
        for g in range(6):
            a = g * np.pi / 3 + 0.4
            s = f[:, 1] * np.cos(a) + f[:, 2] * np.sin(a)
            blade(t, hand + way * 6.9 + s * 0.8, hand + way * 12.2 + s * 0.6, np.cross(way, s), 2.7, silver, 0.5, 0.45, tone)

    def staff(self, low, high, crooked, orb):
        """Grown wood with claws that hold a glowing orb."""
        t, way = self.t, unit(high - low)
        side = unit(np.cross(way, [0, 0, 1]))
        wood = bark if crooked else bark_light
        bend = 0.75 if crooked else 0.25
        u = np.linspace(0, 1, 7)
        tube(t, [low + (high - low) * v + side * bend * np.sin(v * 11) * (0.3 + 0.7 * v) for v in u], np.linspace(0.42, 0.62, 7) * (1.5 if crooked else 1.0), wood)
        middle = high + way * 2.3
        t.ball(middle, 1.65 if crooked else 1.45, orb, 1.1)
        t.lamp(middle + [0, 0, 1.5], (0.75, 0.35, 1.0) if crooked else (0.4, 1.0, 0.45), 9, 1.1)
        for s, z in ((-1, 0.4), (1, 0.4), (-0.3, -1.4)):
            tube(t, [high - way * 0.5, high + way * 0.7 + side * s * 1.5 + [0, 0, z], high + way * 2.6 + side * s * 2.3 + [0, 0, z], high + way * 4.6 + side * s * 1.3 + [0, 0, z]], [0.6, 0.55, 0.42, 0.1], wood)
        for v, s in ((0.55, 1), (0.72, -1), (0.9, 1)):
            q = low + (high - low) * v
            if crooked:
                tube(t, [q, q + side * s * 1.1 + way * 0.6, q + side * s * 1.5 + way * 1.7], [0.4, 0.28, 0.08], wood, 3)
            else:
                blade(t, q, q + side * s * 1.9 + way * 1.3, (0.1, 0.1, 1), 0.55, young_leaf, 0.25)

    def shield(self, kind, at, face, up=(0, 1, 0)):
        """Folded along the middle, so that both halves catch the light differently."""
        t, look = self.t, self.look
        face, up = unit(face), unit(up)
        across = unit(np.cross(up, face))
        half = {"leaf": [(0, -7.4), (1.9, -4.8), (3.5, -0.8), (3.7, 2.2), (2.5, 4.9), (0, 6.2)],
                "tower": [(0, -9.2), (3.4, -7.0), (4.2, -1.0), (4.2, 5.6), (2.8, 7.4), (0, 8.4)],
                "wall": [(0, -12.0), (4.6, -10.6), (5.7, -4.0), (5.7, 6.5), (4.4, 9.4), (0, 11.2)]}[kind]
        slope = 0.24
        put = lambda x, y, lift=0.0: at + across * x + up * y - face * (abs(x) * slope - lift)
        for s in (-1, 1):
            out = unit(across * s - face * slope)
            stretch = np.hypot(1, slope)
            plank(t, [(x * stretch * s, y) for x, y in half], at, out * s, up, 0.8, look["shield"], 1.0 if s < 0 else 0.9)
            tube(t, [put(x * s, y, 0.1) for x, y in half], [0.52] * 6, look["trim"], 2)
        t.rod(put(0, half[0][1], 0.45), put(0, half[-1][1], 0.45), 0.3, look["trim"])
        out = lambda x, y: tuple(face)
        if kind == "leaf":
            for s in (-1, 1):
                blade(t, put(0, -3.6, 0.5), put(s * 2.3, 2.9, 0.75), face + across * s * 0.25, 0.85, pearl, 0.35)
            blade(t, put(0, -4.6, 0.7), put(0, 4.4, 0.9), face, 1.15, look["trim"], 0.5)
        elif kind == "tower":
            for y in (-3.4, 0.4):
                for s in (-1, 1):
                    blade(t, put(0, y - 1.6, 0.4), put(s * 3.0, y + 2.4, 0.65), face + across * s * 0.25, 0.8, look["trim"], 0.35)
            blade(t, put(0, 0.6, 0.6), put(0, 6.6, 0.8), face, 1.2, look["trim"], 0.5)
            self.egg(put(0, -0.8, 0.7), (1.0, 1.0, 1.0), look["trim"], 1.1, np.eye(3))
        else:  # the silver tree of the elves
            tube(t, [put(0, -8.6, 0.55), put(0, -2, 0.6), put(0, 5.0, 0.6)], [0.75, 0.55, 0.3], pearl)
            for y, reach, rise in ((-3.4, 3.6, 3.6), (-0.4, 3.9, 4.0), (2.6, 2.7, 3.6)):
                for s in (-1, 1):
                    tube(t, [put(0, y, 0.6), put(s * reach * 0.6, y + rise * 0.35, 0.55), put(s * reach, y + rise, 0.55)], [0.42, 0.34, 0.2], pearl, 3)
                    blade(t, put(s * reach * 0.95, y + rise * 0.7, 0.6), put(s * reach * 1.02, y + rise + 1.9, 0.75), face + across * s * 0.25, 0.75, pearl, 0.4)
            blade(t, put(0, 4.6, 0.6), put(0, 8.8, 0.85), face, 0.95, pearl, 0.45)
            for s in (-1, 1):
                tube(t, [put(0, -8.4, 0.5), put(s * 1.6, -9.0, 0.5), put(s * 3.3, -8.7, 0.45)], [0.45, 0.35, 0.12], pearl, 3)
                for y in (-5.5, 6.8):
                    self.egg(put(s * 4.6, y, 0.6), (0.6, 0.6, 0.6), gold, 1.1, np.eye(3))
            for x, high in ((-3.4, 2.4), (0, 3.4), (3.4, 2.4)):
                tip = {0: 11.2}.get(x, 9.8)
                blade(t, put(x, tip - 0.6), put(x, tip + high), face, 0.7, silver, 0.5, 0.25)

    def face(self):
        t, h, nod = self.t, self.head, self.nod
        skin, iris, hair_dark = self.look.get("skin", SKIN), self.look.get("iris", IRIS), self.look["hair"][1]
        t.lamp(h(8, 3, 6), (1.0, 0.9, 0.78), 13, 0.8)
        tube(t, [self.body(1.0, 21.0), h(-0.3, -1.5, 0)], [0.95, 0.9], skin, 3, 0.9)
        for c, axes in (((-0.25, 0.7, 0), (2.45, 2.35, 2.15)), ((0.55, -0.75, 0), (1.75, 1.95, 1.6)), ((0.95, -1.55, 0), (1.25, 1.15, 1.15))):
            self.egg(h(*c), axes, skin, turn=nod)
        tube(t, [h(1.8, 0.8, 0), h(2.15, 0.1, 0), h(2.5, -0.5, 0)], [0.2, 0.27, 0.26], skin, 4, 1.05)
        self.egg(h(1.75, -0.3, 0), (0.9, 0.7, 0.5), skin, 1.05, nod)
        for z in (-1, 1):
            self.egg(h(1.62, 0.22, z), (0.5, 0.42, 0.66), white, turn=nod)
            self.egg(h(1.86, 0.2, z * 1.24), (0.38, 0.46, 0.5), iris, turn=nod)
            self.egg(h(1.98, 0.2, z * 1.38), (0.2, 0.3, 0.42), ink, turn=nod)
            tube(t, [h(2.12, 0.4, z * 0.42), h(2.16, 0.68, z * 1.05), h(1.4, 0.78, z * 1.98)], [0.08, 0.16, 0.08], ink, 4)
            tube(t, [h(2.15, 1.15, z * 0.42), h(2.1, 1.45, z * 1.05), h(1.5 if z > 0 else 2.0, 1.45, z * (1.8 if z > 0 else 1.2))], [0.1, 0.14, 0.06], hair_dark, 4)
        tube(t, [h(2.1, -1.42, -0.4), h(2.2, -1.42, 0.1), h(1.9, -1.3, 0.75)], [0.07, 0.13, 0.05], lip, 4)
        # the near ear, of the other one only a stray tip would show behind the cap
        blade(t, h(-0.1, -0.55, 2.15), h(-4.3, 2.9, 3.3), (0.2, 0.25, 1), 1.02, skin, 0.55, 0.3, 1.05)
        blade(t, h(-0.5, -0.2, 2.5), h(-3.4, 2.15, 3.25), (0.2, 0.25, 1), 0.5, lip, 0.4, 0.3, 1.2)

    def hair(self):
        t, h, blow, sway = self.t, self.head, self.pose["blow"], self.pose["sway"]
        hair, hair_dark = self.look["hair"]
        if self.look.get("crown"):  # nothing else covers the top of the head
            self.egg(h(-0.55, 1.1, 0), (2.75, 2.5, 2.5), hair, turn=self.nod)
        if self.look.get("tail"):  # combed back into one long tail
            for j in range(9):
                z = -1.6 + 3.2 * j / 8
                tube(t, [h(1.5, 2.0, z * 1.1), h(-0.4, 3.0 - 0.25 * z * z, z * 1.35), h(-2.6, 2.2, z * 0.5)], [0.3, 0.45, 0.4], hair if j % 3 else hair_dark, 4)
            for j in range(7):
                q, wave = np.sin(j * 2.4), 0.6 * np.sin(sway + j * 0.2)
                tube(t, [h(-2.4, 2.2, q * 0.4), h(-4.4 - blow, 1.6 + 0.4 * np.cos(j * 2.4), q * 0.9), h(-5.4 - 2.6 * blow, -2.6 + wave * 0.5, q * 1.1), h(-5.2 - 5.2 * blow + 0.4 * q, -7.2 + 1.6 * blow + wave * 1.4, q * 0.9)], [0.6, 0.85, 0.75, 0.08], hair if j % 3 else hair_dark)
            tube(t, [h(-2.2, 2.3, 0), h(-3.0, 2.2, 0)], [0.85, 0.8], gold, 2)
            tube(t, [h(1.3, 1.9, 1.3), h(0.9, 0.9, 2.1), h(0.7, -1.4, 2.2), h(0.2 - 0.6 * blow, -3.0, 2.4)], [0.3, 0.42, 0.34, 0.08], hair)
            return
        for j in range(17):
            a = -1.45 + 2.9 * j / 16
            z, c, q = np.sin(a), np.cos(a), 0.5 * np.sin(j * 2.7)
            wave = 0.35 * np.sin(sway + j * 0.3)
            tube(t, [h(0.1 - c * 0.7, 2.35, z * 1.4), h(-0.75 - c * 1.75, 0.9, z * 2.25), h(-1.6 - c * 1.7, -2.0, z * 2.3),
                     h(-1.9 - 1.7 * blow - c * 1.4 + q, -5.0 + wave * 0.5, z * 2.2 + 0.2), h(-2.2 - 4.2 * blow + q * 1.3 - c, -7.8 + 0.6 * blow + q + wave * 1.6, z * 2.0)],
                 [0.5, 0.72, 0.7, 0.6, 0.08], hair if j % 3 else hair_dark, tone=1 + 0.1 * np.sin(j * 1.9))
        back = 0.0 if self.look["head"] == "cap" else 0.55
        tube(t, [h(1.2 - back, 2.2, 0.9), h(0.6 - back, 1.4, 2.05), h(0.15 - back, -0.4, 2.3), h(0.3 - back, -2.4, 2.25), h(-0.2 - 0.6 * blow, -4.4, 2.6)], [0.4, 0.5, 0.46, 0.42, 0.1], hair, tone=1.08)
        tube(t, [h(0.25 - back, -2.9, 2.3), h(0.25 - back, -2.4, 2.3)], [0.5, 0.52], gold, 2)

    def cap(self):
        """Pointed brim, soft crown and a long red feather."""
        t, h = self.t, self.head

        def rim(a):
            c = np.cos(a)
            return h(0.1 + c * (2.75 + (1.9 if c > 0 else 0.3) * abs(c) ** 3), 2.25 + 0.1 * c + 0.55 * np.sin(a) ** 2, np.sin(a) * 2.5)
        for k in range(26):
            a = k * 2 * np.pi / 26
            t.rod(rim(a), rim(a + 2 * np.pi / 26), 0.42, young_leaf, tone=1.0)
            t.ball(rim(a), 0.42, young_leaf, 1.0)
            t.rod(h(0.3, 2.75, 0), rim(a), 0.5, young_leaf, 0.4, tone=0.92)
        self.egg(h(0, 2.6, 0), (2.75, 1.75, 2.4), leaf, 1.0, self.nod @ spin(-0.1))
        self.egg(h(-1.0, 3.35, 0), (2.2, 1.35, 1.85), leaf, 1.05, self.nod @ spin(-0.25))
        tube(t, [h(-1.3, 3.4, 0), h(-3.0, 3.9, 0), h(-4.4, 3.4, 0.2)], [1.2, 0.75, 0.12], leaf, 4, 1.05)
        blade(t, h(0.2, 2.5, 2.35), h(-6.2, 6.6 + 0.5 * np.sin(self.pose["sway"]), 2.9), (0.2, 0.1, 1), 0.95, feather, 0.4, 0.45, 1.1, gold)
        self.egg(h(0.2, 2.5, 2.4), (0.55, 0.55, 0.4), gold, 1.2)

    def band(self):
        """Gold band, its silk ends fly behind."""
        t, h, blow, sway = self.t, self.head, self.pose["blow"], self.pose["sway"]
        a = np.linspace(0, 2 * np.pi, 19)
        tube(t, [h(-0.35 + 2.75 * np.cos(q), 1.75 + 0.2 * np.cos(q), 2.45 * np.sin(q)) for q in a], [0.42] * 19, gold, 1)
        blade(t, h(2.35, 1.3, 0.5), h(2.3, 3.7, 0.5), (0.8, 0, 0.6), 0.7, gold, 0.4)
        for z, long in ((0.6, 1.0), (-0.5, 0.8)):
            tube(t, [h(-2.9, 1.7, z)] + [h(-2.9 - long * k * (1.0 + 1.5 * blow), 1.9 - k * 1.3 * (1.1 - blow) + 0.7 * np.sin(sway - k * 1.3 + z), z * (1 + k * 0.3)) for k in (1, 2, 3, 4)], [0.35, 0.6, 0.65, 0.5, 0.08], self.look["trim"])

    def sash(self):
        """Long silk from the belt."""
        blow, sway = self.pose["blow"], self.pose["sway"]
        for z, long in ((1.9, 1.0), (0.4, 1.15)):
            tube(self.t, [self.body(-1.2, 13.8, z)] + [self.body(-1.4 - long * k * (0.6 + 1.7 * blow), 13.4 - k * (2.3 - 0.9 * blow) + 0.6 * np.sin(sway - k * 1.2 + z), z + 0.2 * k) for k in (1, 2, 3, 4)], [0.45, 0.85, 1.0, 0.8, 0.1], self.look["trim"])

    def wings_of_helmet(self, long, stuff):
        t, h = self.t, self.head
        for z in (-1, 1):
            for j in range(4):  # long quills on top, short ones below
                u = j / 3
                blade(t, h(0.6 - 0.5 * j, 2.0 - 0.45 * j, z * 2.55), h(-3.0 - (3.4 - 0.7 * u) * long, 2.4 + (4.4 - 4.2 * u) * long, z * (3.0 + 0.3 * j)), (0.1, 0.1, z), 0.85, stuff, 0.4, 0.6, 1.1 - 0.12 * (j % 2))
            self.egg(h(0.5, 1.5, z * 2.6), (0.85, 0.85, 0.4), self.look["trim"], 1.1)

    def helmet(self):
        """Open in front, cheek guard and a ridge."""
        t, h, nod = self.t, self.head, self.nod
        self.egg(h(-0.35, 1.7, 0), (2.95, 2.45, 2.6), self.plate, 1.05, nod)
        a = np.linspace(0, 2 * np.pi, 19)
        tube(t, [h(-0.3 + 2.95 * np.cos(q), 1.65 + 0.1 * np.cos(q), 2.6 * np.sin(q)) for q in a], [0.4] * 19, self.look["trim"], 1)
        tube(t, [h(2.75, 1.7, 0), h(1.8, 3.6, 0), h(-0.4, 4.3, 0), h(-2.7, 3.0, 0)], [0.4, 0.5, 0.5, 0.25], self.look["trim"])
        blade(t, h(2.5, 2.4, 0.35), h(2.85, -0.1, 0.25), (0.9, 0, 0.45), 0.4, self.look["trim"], 0.4, 0.3)
        for z in (-1, 1):
            blade(t, h(-0.3, 1.8, z * 2.35), h(0.9, -2.3, z * 2.0), (0.2, 0, z), 0.8, self.plate, 0.4, 0.4)

    def visor(self):
        """Closed all around: a pointed snout with a dark slit, and pointed guards for the ears."""
        t, h, nod, trim = self.t, self.head, self.nod, self.look["trim"]
        self.egg(h(-0.2, 0.9, 0), (2.95, 3.1, 2.65), self.plate, 1.03, nod)
        self.egg(h(0.0, -1.5, 0), (2.2, 1.8, 2.1), self.plate, 0.98, nod)
        t.rod(h(0.5, -0.75, 0), h(4.1, -1.3, 0), 2.35, self.plate, 0.25, tone=1.08)  # the snout, pointed like a beak
        tube(t, [h(2.9, 0.7, 0), h(4.1, -1.25, 0), h(2.3, -2.6, 0)], [0.25, 0.3, 0.25], trim, 3)
        for z in (-1, 1):
            tube(t, [h(2.95, 0.95, z * 0.1), h(2.5, 1.0, z * 1.3), h(1.1, 1.1, z * 2.4)], [0.42, 0.5, 0.25], ink, 4)
            tube(t, [h(3.0, 1.75, z * 0.1), h(2.5, 1.85, z * 1.35), h(0.7, 1.95, z * 2.5)], [0.3, 0.34, 0.25], trim, 4)
            for j in range(3):
                t.ball(h(2.9 - 0.6 * j, -0.75 + 0.05 * j, z * (0.95 + 0.33 * j)), 0.2, ink, 1.0)
            blade(t, h(0.2, 0.0, z * 2.4), h(-3.9, 2.9, z * 3.3), (0.2, 0.25, z), 0.95, trim, 0.5, 0.3)
            self.egg(h(0.2, 0.2, z * 2.6), (0.75, 0.75, 0.4), trim, 1.1)
        tube(t, [h(2.6, 1.4, 0), h(1.6, 3.5, 0), h(-0.5, 4.1, 0), h(-2.8, 2.8, 0)], [0.35, 0.45, 0.5, 0.3], trim)

    def plume(self, big=1.0):
        """Crest of feathers that arches over the back of the head."""
        t, h, blow, sway = self.t, self.head, self.pose["blow"], self.pose["sway"]
        one, two = self.look["plume"]
        tube(t, [h(-0.3, 3.9, 0), h(-0.6, 5.0, 0)], [0.7, 0.5], self.look["trim"], 2)
        for j in range(11):
            u = j / 10
            wave = 0.35 * np.sin(sway + 2 * u)
            z = 0.7 * np.sin(j * 2.2)
            tip = h(-3.4 - (4.4 + 1.2 * blow) * big * (1 - 0.55 * u), 5.6 - 8.6 * u * big + wave, z * 1.2)
            tube(t, [h(-0.5, 4.8, z * 0.4), h(-1.6 - 0.6 * big, (4.9 + 1.4 * big) - 1.7 * u, z), h(-3.4 - 1.5 * big + 0.6 * u, (5.0 + 0.9 * big) - 4.6 * u + wave * 0.5, z * 1.2), tip], [0.45, 0.8, 0.8, 0.1], one if j % 3 else two, 4, 1.0 + 0.06 * np.sin(j * 1.7))

    def hood(self):
        """Deep hood of leaves with the antlers of a stag."""
        t, h, nod, look = self.t, self.head, self.nod, self.look
        for j in range(11):
            a = -1.35 + 2.7 * j / 10
            z, c = np.sin(a), np.cos(a)
            tube(t, [h(0.7, 1.2 + 2.0 * c, z * 2.3), h(-0.6, 0.9 + 2.75 * c, z * 2.75), h(-2.7, 0.0 + 1.9 * c, z * 2.4), h(-2.5, -3.0 + 0.5 * c, z * 2.6), h(-1.2, -4.6, z * 2.9)], [0.45, 0.85, 0.95, 1.0, 0.6], look["cloth"] if j % 2 else look["fold"], 4)
        for z in (-1, 1):
            tube(t, [h(0.8, 2.0, z * 2.1), h(-0.2, -0.2, z * 2.6), h(-0.7, -2.4, z * 2.5), h(0.0, -4.4, z * 2.0)], [0.5, 0.55, 0.6, 0.5], look["fold"], 4)
            horn = [h(-0.2, 3.2, z * 1.5), h(-0.9, 5.0, z * 2.1), h(-2.3, 6.4, z * 2.6), h(-2.4, 8.2, z * 2.8)]
            tube(t, horn, [0.5, 0.42, 0.34, 0.08], bone)
            tube(t, [horn[1], h(0.6, 5.9, z * 2.5), h(1.0, 7.3, z * 2.7)], [0.36, 0.28, 0.07], bone, 4)
            tube(t, [horn[2], h(-3.7, 6.7, z * 2.8), h(-4.6, 7.8, z * 2.9)], [0.3, 0.24, 0.07], bone, 4)
        for x, y, w in ((0.0, 5.0, 0.95), (-1.0, 4.4, 0.8)):
            blade(t, h(1.9, 2.6, 0.7), h(x, y, 1.6), (0.7, 0.3, 0.7), w, look["leaf"], 0.35, 0.45, 1.05, look["under"])

    def thorns(self):
        """Crown of black thorns with glowing berries."""
        t, h = self.t, self.head
        a = np.linspace(0, 2 * np.pi, 19)
        for lift in (0.0, 0.55):
            tube(t, [h(-0.4 + 2.8 * np.cos(q), 1.8 + lift + 0.3 * np.sin(3 * q + lift * 5), 2.5 * np.sin(q)) for q in a], [0.42] * 19, bark, 1)
        for j in range(9):
            q = j * 2 * np.pi / 9 + 0.2
            c, s = np.cos(q), np.sin(q)
            long = 5.2 if j % 2 == 0 else 3.6
            tube(t, [h(-0.4 + 2.7 * c, 2.1, 2.4 * s), h(-0.5 + 3.4 * c, 2.1 + long * 0.55, 3.1 * s), h(-0.9 + 3.5 * c, 2.1 + long, 3.2 * s)], [0.5, 0.32, 0.06], bark, 4)
            if j % 2 and s > -0.3:
                t.ball(h(-0.4 + 3.1 * c, 2.0, 2.75 * s), 0.45, violet_glow, 1.0)

    def build(self):
        p, look = self.pose, self.look
        self.leg(p["far_foot"], -0.8 * self.wide, 0.72)
        self.leg(p["near_foot"], 0.8 * self.wide, 1.0)
        if look.get("cloak"):
            self.cloak()
        if look.get("sash"):
            self.sash()
        self.torso()
        self.robe() if look.get("robe") else self.skirt()
        self.girdle()
        if not self.plate:
            self.collar()
        out = (self.wide - 1) * 3
        far, hand = np.array([*p["far"], -2.4 - out]), np.array([*p["near"], 3.4 + out + (1.2 if look.get("shield") else 0)])
        climbs, kind = p["arm"] is None, look["weapon"]
        if look.get("shield") and not climbs:
            far = np.array([*p["guard"], -0.6])
        self.arm(far, -1, 0.78)
        self.arm(hand, 1, 1.0)
        if look.get("shield"):
            if climbs:
                self.shield(look["form"], self.body(-3.6 - out, 14.5, 1.2), (-0.62, 0, 0.78), self.body(-0.6, 20) - self.body(0, 10))
            else:
                if look["form"] == "wall":  # held out ahead and turned to where they go, the arm with the mace stays behind it
                    self.shield("wall", far + [4.4, 0.4, 1.4], (0.84, 0.03, 0.54), (0.03, 1, 0))
                else:
                    self.shield(look["form"], far + [1.5, 0.4, 2.6], (0.52, 0.05, 0.85), (0.04, 1, 0))
        if climbs:  # on the back, both hands are needed
            low, high = self.body(-3.0, 4.5, 3.3 + out), self.body(-3.4, 26.5, 3.3 + out)
            if kind == "spear" and not look.get("shield"):
                self.spear(low, high)
            elif kind == "staff":
                self.staff(low + [0, 0.5, 0], high + [0, -2.5, 0], look.get("crooked"), look["orb"])
            elif kind == "sabre":
                self.sabre(self.body(-1.6, 21.5, 2.9), np.pi + 0.35)
                self.sabre(self.body(-2.2, 21.8, -2.0), np.pi + 0.75, 0.8)
        else:
            a, above = p["arm"]
            way = unit([np.sin(a), np.cos(a), -0.03])
            if kind == "spear":
                self.spear(hand + way * (above - 24), hand + way * above)
            elif kind == "staff":
                self.staff(hand + way * (above - 23), hand + way * above, look.get("crooked"), look["orb"])
            elif kind == "sabre":
                self.sabre(hand, a)
                self.sabre(far, above, 0.8)
            else:
                self.mace(hand, a)
        head = look["head"]
        if head == "visor":
            self.t.lamp(self.head(8, 3, 6), (1.0, 0.95, 0.9), 13, 0.4)
            tube(self.t, [self.body(1.0, 21.0), self.head(-0.3, -1.5, 0)], [1.3, 1.3], self.look["cloth"], 3, 0.8)
            self.visor()
        else:
            self.face()
        if look.get("hair") and head != "visor":
            self.hair()
        if head == "cap":
            self.cap()
        elif head == "helmet":
            self.helmet()
        elif head == "hood":
            self.hood()
        elif head == "thorns":
            self.thorns()
        elif head == "band":
            self.band()
        if look.get("plume"):
            self.plume(look.get("crest", 1.0))
        if look.get("wings"):
            self.wings_of_helmet(look["wings"], look.get("quill", look["trim"]))
        return self.t


def _step(q):
    """Foot in the phase q of a step: 0..pi through the air to the front, then on the ground to the back."""
    q = q % (2 * np.pi)
    if q < np.pi:
        toes = -0.85 + 1.15 * (0.5 - 0.5 * np.cos(q))
    else:
        toes = np.interp(q / np.pi, [1.0, 1.2, 1.6, 2.0], [0.3, 0.0, 0.0, -0.85])
    return -np.cos(q) * 4.1, 1.75 + max(np.sin(q), 0) * 2.3 + max(-toes, 0) * 1.8, toes


THRUST = [(0.06, (6.0, 15.8), (0.95, 10.5)), (-0.08, (2.4, 16.0), (1.30, 11.5)), (0.16, (7.2, 16.0), (1.50, 10.0)), (0.28, (9.2, 15.6), (1.54, 9.0)), (0.20, (8.2, 15.8), (1.50, 9.5)), (0.10, (6.6, 15.8), (1.15, 10.0))]
SLASH = [(0.05, (4.6, 19.0), 0.10), (-0.10, (1.6, 22.0), -0.70), (0.08, (4.8, 21.6), 0.25), (0.26, (8.4, 17.6), 1.25), (0.28, (8.0, 14.6), 1.90), (0.14, (6.2, 15.4), 1.00)]
OVER = [(0.02, (0.6, 20.0), -0.35), (-0.10, (-1.2, 22.4), -0.80), (0.00, (0.8, 24.0), -0.10), (0.12, (3.4, 24.2), 0.75), (0.16, (4.0, 23.6), 1.05), (0.08, (2.4, 22.0), 0.30)]  # mace, over the rim of the shield
CAST = [(0.02, (7.4, 17.0), (0.13, 8.8)), (-0.06, (7.2, 19.0), (0.08, 8.8)), (-0.08, (7.2, 19.8), (0.10, 8.8)), (0.04, (7.8, 18.6), (0.20, 8.8)), (0.08, (8.2, 17.2), (0.26, 8.8)), (0.05, (7.8, 16.6), (0.20, 8.8))]


def poses(look):
    """8 steps, 6 pictures of a blow, 4 of climbing."""
    out, kind = [], look["weapon"]
    for k in range(8):
        p = k / 8 * 2 * np.pi
        bob, swing = -0.35 * np.cos(2 * p), np.cos(p)
        near, arm = (6.6 + 0.5 * swing, 16.0 + bob), (0.27 + 0.03 * swing, 11.6)
        far = (3.4 - 2.6 * swing, 14.2 + bob + 0.4 * abs(swing))
        if kind == "staff":
            near, arm = (7.8 + 0.4 * swing, 15.6 + bob), (0.17 + 0.03 * swing, 9.0)
        elif kind == "sabre":
            near, arm = (3.4 + 2.8 * swing, 14.6 + bob), (1.05 + 0.08 * swing, 0.85 - 0.08 * swing)
        elif kind == "mace":  # low behind the shield
            near, arm = (-2.4 + 0.9 * swing, 13.4 + bob), (-0.72 + 0.05 * swing, 0)
        out.append({"hip": (0, 11.6 + bob), "lean": 0.10, "nod": -0.05, "near_foot": _step(p), "far_foot": _step(p + np.pi), "blow": 0.9 + 0.1 * np.sin(2 * p), "sway": p,
                    "near": near, "far": far, "guard": (5.2, 14.0 + bob), "arm": arm})
    for k in range(6):
        lean, near, arm = {"spear": THRUST, "staff": CAST, "mace": OVER}.get(kind, SLASH)[k]
        far = (5.6 - lean * 8.0, 17.0 - lean * 6.0)
        if kind in ("sabre", "mace"):
            _, far, other = SLASH[(k + 3) % 6]
            arm = (arm, other)
        out.append({"hip": (lean * 4.0, 10.6 - max(lean, 0) * 2.0), "lean": lean, "nod": -lean * 0.6, "near_foot": (-3.6, 1.75, 0), "far_foot": (3.8 + lean * 3.0, 1.75, 0), "blow": 0.45 + lean, "sway": k * np.pi / 3,
                    "near": near, "far": far, "guard": (5.0 + lean * 3.0, 13.6), "arm": arm})
    for k in range(4):
        c = np.cos(k * np.pi / 2)
        out.append({"hip": (-0.8, 11.2 + 0.2 * np.sin(k * np.pi)), "lean": 0.02, "nod": -0.22, "near_foot": (2.0, 3.9 - 2.0 * c, 0.35), "far_foot": (2.4, 3.9 + 2.0 * c, 0.35), "blow": 0.12, "sway": k * np.pi / 2,
                    "near": (5.4, 23.0 + 2.4 * c), "far": (5.8, 23.0 - 2.4 * c), "arm": None})
    return out


# --- who they are. Each has an outline and a colour of its own

BLOND = (hair, hair_dark)
WHITE_HAIR = (tinted("a8a4b4", "f8f4fc", 0.3, 16), tinted("8884a0", "d4d0e0", 0.2))
BLACK_HAIR = (tinted("2a1826", "5e3c50", 0.6, 16), tinted("1c1018", "3e2636", 0.5))
bone = tinted("a88c60", "f0dcb0", 0.25)
green_robe, green_fold = tinted("2c6a48", "54a068", 0.08), tinted("1e4c38", "3c7c52", 0.08)
violet_robe, violet_fold = tinted("4c2478", "8c4cc0", 0.12), tinted("341854", "643490", 0.1)
moss, moss_dark = tinted("3c5a1e", "7c9a38", 0.08), tinted("26381a", "4c6428", 0.08)
crimson, rose, wine = tinted("a01c3c", "e04868", 0.25), tinted("c83c50", "ff8478", 0.25), tinted("601430", "98284c", 0.2)
cream, linen = tinted("b4aa8c", "f0e8d0", 0.1), tinted("8c8468", "ccc4a4", 0.1)
violet, violet_dark, lilac = tinted("4c3e94", "8272cc", 0.2), tinted("322860", "5a4c9c", 0.2), tinted("6e5cc0", "b8a6f4", 0.2)
red, red_dark, scarlet = tinted("9c1c20", "dc4038", 0.2), tinted("641418", "a02c2c", 0.15), tinted("c42a20", "ff6a48", 0.2)
teal, teal_dark, sea = tinted("146a74", "36a8a8", 0.2), tinted("0e4452", "22747e", 0.15), tinted("1c848c", "58ccc4", 0.2)

LOOKS = {
    "scout": {"cloth": leaf, "leaf": young_leaf, "under": old_leaf, "cloak": (cloak, old_leaf), "hair": BLOND, "head": "cap", "weapon": "spear"},
    "warrior": {"cloth": cream, "leaf": linen, "under": leaf, "cloak": (cloak, old_leaf), "hair": BLOND, "head": "helmet", "wings": 1.0, "weapon": "spear", "plate": steel, "trim": gold, "shield": leaf, "form": "leaf"},
    "druid": {"cloth": green_robe, "fold": green_fold, "leaf": young_leaf, "under": old_leaf, "hem": leaf, "cloak": (cloak, old_leaf), "hair": WHITE_HAIR, "head": "hood", "weapon": "staff", "orb": green_glow, "robe": True},
    "dancer": {"cloth": crimson, "leaf": rose, "under": wine, "trim": rose, "hose": wine, "hair": BLACK_HAIR, "crown": True, "tail": True, "head": "band", "sash": True, "weapon": "sabre"},
    "ironclad": {"cloth": violet, "leaf": violet_dark, "under": lilac, "cloak": None, "head": "visor", "plume": (lilac, violet), "weapon": "spear", "plate": dark_steel, "trim": steel, "glove": dark_steel, "shield": violet, "form": "tower", "wide": 1.22},
    "captain": {"cloth": red, "leaf": red_dark, "under": scarlet, "cloak": (red, red_dark), "head": "visor", "plume": (scarlet, red), "crest": 1.3, "weapon": "spear", "plate": brass, "trim": pearl, "glove": brass, "shield": red, "form": "tower", "wide": 1.2},
    "bulwark": {"cloth": teal, "leaf": teal_dark, "under": sea, "cloak": (teal, teal_dark), "head": "visor", "wings": 1.12, "weapon": "mace", "plate": pearl, "trim": gold, "glove": pearl, "shield": teal, "form": "wall", "wide": 1.4},
    "witch": {"cloth": violet_robe, "fold": violet_fold, "leaf": moss, "under": moss_dark, "hem": moss_dark, "cloak": (moss, moss_dark), "hair": WHITE_HAIR, "crown": True, "head": "thorns", "weapon": "staff", "crooked": True, "orb": violet_glow, "robe": True,
              "skin": tinted("b8b494", "e2e0bc", 0.05, 8, 0.36), "iris": tinted("8a30c0", "d878ff", 0.3, 18, 0.6)},
}


PLUMAGE = tinted("7a3c18", "c87c3c", 0.12), tinted("4a2614", "7e4a2a", 0.12), tinted("b87434", "f0b468", 0.12), tinted("d8c8a8", "fffaf0", 0.15)  # brown, dark, tips, white
beak, claw = tinted("e0941c", "ffd050", 0.6, 22), tinted("2c2024", "584048", 0.5)
RIDER = {"cloth": tinted("b8c4d8", "f8faff", 0.15), "leaf": tinted("2c70c4", "64b0f8", 0.15), "under": tinted("1c4c98", "3c84dc", 0.15), "cloak": (tinted("2468c0", "5cb0fc", 0.15), tinted("1a4c9c", "3c88e0", 0.15)),
         "hair": (tinted("8c2814", "ec6838", 0.35, 16), tinted("641a10", "ac4022", 0.3)), "head": "helmet", "wings": 0.9, "quill": pearl, "weapon": "spear", "plate": steel, "trim": gold, "hose": tinted("30405c", "566c90", 0.1)}


def merge(t, other, scale, shift):
    """Puts a finished model into another one, smaller and somewhere else."""
    shift = np.asarray(shift, float)
    for part in other.parts:
        q = part.solid
        if isinstance(q, Planes):
            part.solid = Planes(q.n, np.asarray(q.d) * scale + np.asarray(q.n) @ shift, q.middle * scale + shift, q.size * scale, q.bevel * scale)
        elif isinstance(q, Cone):
            part.solid = Cone(q.a * scale + shift, q.b * scale + shift, q.ra * scale, q.rb * scale, q.slopes)
        else:
            part.solid = Ball(q.middle * scale + shift, q.axes * scale)
        part.at = np.asarray(part.at) * scale + shift
        t.parts.append(part)
    for at, col, reach, power in other.lamps:
        t.lamp(at * scale + shift, col, reach * scale, power)


def eagle_poses():
    """8 beats of the wings, 6 pictures of a fight on the ground, 4 of a rest there."""
    out = []
    for k in range(8):
        p = k / 8 * 2 * np.pi
        out.append({"at": (0, 13.0 - 1.3 * np.cos(p)), "beat": 0.25 + 0.95 * np.sin(p), "trail": 0.5 * np.cos(p), "peck": 0.0, "blow": 0.95, "sway": p, "air": True})
    for k in range(6):
        q = k / 6 * 2 * np.pi
        out.append({"at": (0.6 * np.sin(q), 10.5), "beat": 0.75 + 0.35 * np.sin(q), "trail": 0.35 * np.cos(q), "peck": 0.5 - 0.5 * np.cos(q), "blow": 0.5, "sway": q, "air": False})
    for k in range(4):
        q = k / 4 * 2 * np.pi
        out.append({"at": (0, 10.5 + 0.3 * np.sin(q)), "beat": None, "trail": 0, "peck": 0.06 * np.sin(q), "blow": 0.15, "sway": q, "air": False})
    return out


def eagle(p):
    t = Model(31)
    brown, dark, light, white_ = PLUMAGE
    at = lambda x, y, z=0.0: np.array([x + p["at"][0] + 2.6, y + p["at"][1], z], float)

    def spread(side, tone):
        """Arm and hand of the wing, three rows of feathers hang from them."""
        up, lag = p["beat"], p["trail"]
        root = at(1.6, 2.6, side * 3.2)
        elbow = root + 6.0 * unit([-0.28, np.sin(up + 0.25 * lag), 0.62 * np.cos(up) * side])
        tip = elbow + 8.2 * unit([-0.62, np.sin(up - 0.45 * lag) * 0.95, 0.42 * np.cos(up) * side])
        arm = spline([root, elbow, tip], 8)
        for row, (n, reach, wide, stuff) in enumerate(((11, 8.8, 1.15, dark), (10, 5.7, 1.15, brown), (9, 3.3, 1.05, light))):
            for j in range(n):
                u = 0.04 + 0.96 * j / (n - 1)
                foot = arm[int(round(u * 16))]
                fan = np.clip((u - 0.45) / 0.55, 0, 1)
                out = unit(tip - elbow)
                way = unit(np.array([-0.86, -0.62 + 0.3 * np.sin(up), 0.10 * side]) * (1 - 0.72 * fan) + out * 0.95 * fan)
                long = reach * (0.8 + 0.25 * np.sin(np.pi * min(u * 1.1, 1)))
                end = foot + way * long
                look = unit([0.15, 0.35 * np.cos(up), side])
                blade(t, foot + [0, 0, side * 0.35 * row], end + [0, 0, side * 0.35 * row], look, wide, stuff, 0.35, 0.6, tone * (1.0 + 0.07 * (j % 2)))
                if row == 0:
                    blade(t, foot + (end - foot) * 0.62 + [0, 0, side * 0.12], end + way * 0.3 + [0, 0, side * 0.12], look, wide * 0.85, white_ if j % 2 else light, 0.35, 0.35, tone)
        tube(t, [root, elbow, tip], [1.7, 1.25, 0.5], brown, 6, tone * 1.05)

    def folded(side, tone):
        for row, (n, reach, wide, stuff) in enumerate(((6, 13.0, 1.3, dark), (6, 9.0, 1.4, brown), (6, 5.0, 1.3, light))):
            for j in range(n):
                foot = at(4.4 - 0.75 * j, 2.6 - 0.85 * j, side * (4.7 + 0.35 * row))
                blade(t, foot, foot + [-reach * (1 - 0.05 * j), -reach * (0.34 - 0.035 * j), -0.6 * side], (0, 0.25, side), wide, stuff, 0.4, 0.55, tone * (1 + 0.08 * (j % 2)))
        t.add(Ball(at(4.2, 1.2, side * 3.5), spin(-0.4) @ np.diag([2.4, 2.9, 1.4])), brown, np.eye(3), at(4, 1), tone=tone)

    spread(-1, 0.72) if p["beat"] is not None else folded(-1, 0.72)
    for j in range(7):  # tail
        z = -2.4 + 0.8 * j
        blade(t, at(-6.0, 0.4, z * 0.5), at(-15.0 + 0.4 * z * z, -1.2 - 1.5 * z + 0.4 * np.sin(p["sway"]), z * 1.2), (0.05, 0.55, 0.85), 1.3, dark if j % 2 else brown, 0.4, 0.75, 1.0)
        blade(t, at(-12.2 + 0.4 * z * z, -0.9 - 1.15 * z + 0.4 * np.sin(p["sway"]), z * 1.1 + 0.25), at(-15.3 + 0.4 * z * z, -1.25 - 1.55 * z + 0.4 * np.sin(p["sway"]), z * 1.2 + 0.25), (0.05, 0.55, 0.85), 1.1, white_, 0.4, 0.4, 1.0)
    for z, x, tone in ((-1.9, 1.6, 0.72), (1.9, 0.4, 1.0)):  # feathered thighs, scaly shanks and claws
        hip = at(x, -2.4, z)
        if p["air"]:
            heel, toes = at(x - 4.4, -6.2, z), unit([-0.7, -0.6, 0])
        else:
            heel, toes = np.array([hip[0] + 0.9, 1.4, z]), unit([1, -0.12, 0])
        knee = (hip + heel) / 2 + [0.4, 0.3, 0]
        tube(t, [hip, (hip + knee) / 2, knee], [2.3, 1.9, 1.0], brown, 4, tone)
        for g in range(5):
            a = g * 2 * np.pi / 5
            s = np.array([np.cos(a), 0, np.sin(a)])
            blade(t, knee + s * 0.9 + unit(hip - knee) * 1.6, knee + s * 1.0 - unit(hip - knee) * 1.2, s, 0.8, light, 0.3, tone=tone)
        tube(t, [knee, heel], [0.62, 0.55], beak, 3, tone)
        for k, a in enumerate((-0.6, 0.0, 0.6, np.pi)):
            way = np.array([toes[0] * np.cos(a), toes[1], np.sin(a) + 0.05]) if a < 3 else np.array([-0.6 * toes[0], toes[1], 0])
            end = heel + unit(way) * (2.3 if a < 3 else 1.4) - [0, 0.45, 0]
            tube(t, [heel, (heel + end) / 2 + [0, 0.25, 0], end], [0.5, 0.45, 0.35], beak, 3, tone)
            tube(t, [end, end + unit(way) * 0.6 - [0, 0.1, 0], end + unit(way) * 1.0 - [0, 0.5, 0]], [0.32, 0.22, 0.05], claw, 3, tone)
    lean = spin(0.12)
    for c, axes in (((0.4, 0, 0), (8.6, 4.2, 4.0)), ((4.6, 0.3, 0), (5.0, 4.6, 4.1))):
        t.add(Ball(at(*c), lean @ np.diag(axes)), brown, np.eye(3), at(*c), tone=1.0)
    for ring in range(6):  # small feathers over the breast
        for j in range(7):
            a = -1.9 + 2.2 * j / 6 + 0.16 * (ring % 2)
            x = 8.4 - 2.0 * ring
            r_ = 4.35 * np.sqrt(max(1 - ((x - 3.4) / 6.6) ** 2, 0.05))
            s = np.array([0.25, np.sin(a), np.cos(a)])
            foot = at(x, 0.35 + s[1] * r_ * 1.02, s[2] * r_ * 0.96)
            blade(t, foot, foot + [-2.4, -0.35, 0.1] + s * 0.25, s, 0.85, light if (ring + j) % 2 == 0 else brown, 0.6, 0.6, t.rng.uniform(0.92, 1.12))
    # neck and head stoop to peck
    n = np.array([2.4, -5.4, 0]) * p["peck"]
    head = lambda x, y, z=0.0, w=1.0: at(x, y, z) + n * w
    tube(t, [at(5.6, 1.8), head(8.0, 5.4, 0, 0.5), head(10.2, 8.4)], [3.5, 2.8, 2.3], white_, 5)
    for j in range(16):  # ruff
        a = -1.7 + 3.4 * (j % 8) / 7 + 0.2 * (j // 8)
        lay = j // 8
        s = np.array([0.35, np.sin(a) * 0.8, np.cos(a)])
        foot = head(8.6 - 1.3 * lay, 6.4 - 2.0 * lay, 0, 0.6 - 0.25 * lay) + s * (2.2 + 0.5 * lay)
        blade(t, foot, foot + [-1.5, -3.2, 0], s, 0.95, white_, 0.4, 0.55, 1.0 + 0.06 * (j % 2))
    t.add(Ball(head(11.0, 9.2), spin(-0.15) @ np.diag([2.9, 2.25, 2.0])), white_, np.eye(3), head(11, 9.2), tone=1.05)
    for j in range(4):
        blade(t, head(10.4 - 0.5 * j, 10.6 - 0.4 * j, 0.5), head(7.4 - 0.4 * j, 11.0 - 1.4 * j, 0.7), (0, 0.4, 1), 0.7, white_, 0.4, 0.4, 1.05)
    tube(t, [head(12.8, 9.3), head(14.8, 9.2), head(16.3, 8.1), head(16.5, 6.6)], [1.35, 1.15, 0.75, 0.1], beak, 5)
    tube(t, [head(12.8, 8.3), head(14.6, 7.9), head(15.3, 7.5)], [0.85, 0.6, 0.2], beak, 4, 0.85)
    tube(t, [head(12.6, 8.55, 1.35), head(14.0, 8.3, 0.95), head(15.2, 7.9, 0.5)], [0.2, 0.18, 0.1], claw, 3)
    for z in (-1, 1):
        t.ball(head(12.0, 9.7, z * 1.55), 0.72, beak, 1.1)
        t.ball(head(12.25, 9.72, z * 1.85), 0.5, ink, 1.0)
        t.ball(head(12.4, 9.95, z * 2.2), 0.17, white, 1.0)
        tube(t, [head(10.8, 10.5, z * 1.7), head(12.2, 10.6, z * 1.75), head(13.4, 9.9, z * 1.3)], [0.3, 0.42, 0.2], dark, 4)
    # saddle and reins
    t.add(Ball(at(1.0, 3.7), lean @ np.diag([3.4, 1.2, 2.7])), belt, np.eye(3), at(1, 3.7), tone=1.0)
    a = np.linspace(-0.3, np.pi + 0.3, 12)
    tube(t, [at(3.0 + 0.1 * np.sin(q), 0.4 + 4.7 * np.sin(q), 4.35 * np.cos(q)) for q in a], [0.4] * 12, belt, 1)
    for z in (-1, 1):
        tube(t, [head(12.3, 8.5, z * 1.9), head(9.0, 7.0, z * 2.7, 0.7), at(5.2, 8.0, z * 1.6)], [0.16, 0.16, 0.16], belt, 5)
    if p["beat"] is not None:
        spread(1, 1.0)
    else:
        folded(1, 1.0)
    # she sits on it, the same skeleton at two thirds
    small = 0.70
    drive = p["peck"]
    pose = {"hip": (0, 11.6), "lean": 0.16 + 0.10 * drive, "nod": -0.12, "near_foot": (4.4, 4.6, 0.25), "far_foot": (4.4, 4.6, 0.25), "blow": p["blow"], "sway": p["sway"],
            "near": (7.0 + 1.6 * drive, 17.0), "far": (6.6, 17.4), "guard": (6, 16), "arm": (0.72 + 0.80 * drive, 11.0)}
    her = Elf(pose, RIDER)
    her.astride = 4.6
    merge(t, her.build(), small, at(0.6, 4.9 - 11.6 * small + 0.6))
    return t


def paint_elf(kind, k, fine=3):
    if kind == "king":
        import king  # built from the parts in here
        return king.paint_king(k, fine)
    if kind == "rider":
        return eagle(eagle_poses()[k]).picture(np.random.default_rng(21), BOX, 6, fine, YAW, PITCH, 0.6, 0.5, bright=1.12)
    look = LOOKS[kind]
    return Elf(poses(look)[k], look).build().picture(np.random.default_rng(21), BOX, 6, fine, YAW, PITCH, 0.6, 0.5, bright=1.12)
