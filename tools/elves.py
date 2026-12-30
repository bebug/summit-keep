"""Elves, built and painted like the traps: long, slim and pointed, the leaf comes back everywhere.
One skeleton, every step is a picture of its own. They walk to the right and are seen almost from the side.

x points to where they go, y up, z towards the eye; the soles are at y = 0. Body and head have their own
frames: points are given for an elf who stands upright, `Elf.body` and `Elf.head` lean and lift them."""
import numpy as np

import model as m
from figures import joint
from goods import gold, tinted
from model import Ball, Model, Planes, frame, unit

BOX = (-16, -36, 40, 40)  # canvas of a frame, as for the other slim figures
YAW, PITCH = -13, 5  # almost from the side: they look where they go, not at the player
UP = (0, 1, 0)

skin = tinted("dca07c", "f0bc98", 0.05, 8, 0.36)
lip = tinted("b0564a", "cc7464", 0.05, 8, 0.4)
white = tinted("e8ecec", "ffffff", 0.2, 18, 0.5)
iris = tinted("1c7a58", "38b484", 0.3, 18, 0.6)
ink = tinted("2a1a1e", "3a262a", 0, 8, 0.8)
hair, hair_dark = tinted("b98a40", "f2d690", 0.4, 16), tinted("8c602c", "cc9e54", 0.3)
leaf, young_leaf, old_leaf = tinted("2c6a2e", "509c3c", 0.1), tinted("52882e", "8ebe4a", 0.12), tinted("1c4630", "327044", 0.08)
cloak = tinted("1f5438", "38864f", 0.08)
hose, boot, boot_dark = tinted("5a4634", "80633f", 0.05), tinted("5e361e", "9c6034", 0.22), tinted("4a2818", "7c4826", 0.2)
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


def spin(a):
    return np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]])


class Elf:
    """pose: hip (x, y), lean and nod (radians, forwards), feet and hands: near and far, blow: how much hair
    and cloak fly, sway: phase of their waves, spear (angle from upright, length above the hand) or None."""
    HIP, NECK = np.array([0, 11.6, 0.0]), np.array([1.0, 21.6, 0.0])

    def __init__(self, pose):
        self.t, self.pose = Model(77), pose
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
        t = self.t
        hip, ankle = self.at + [0.1, 0, z], np.array([foot[0], foot[1], z])
        knee = np.array([*joint(hip[:2], ankle[:2], 5.2, 5.2, 1), z * 1.1])
        tube(t, [hip, (hip + knee) / 2 + [0.25, 0, 0], knee], [1.2, 1.25, 0.98], hose, tone=tone)
        down = unit(ankle - knee)
        top = knee + down * 0.8
        tube(t, [top, (knee + ankle) / 2 - unit(np.cross(down, [0, 0, 1])) * -0.3, ankle], [1.15, 1.12, 0.72], boot, tone=tone)
        sole = spin(foot[2])
        tube(t, [ankle - sole @ [0.45, 0.3, 0], ankle + sole @ [1.9, -0.95, 0], ankle + sole @ [3.9, -0.5, 0]], [0.85, 0.8, 0.2], boot, tone=tone)
        for g in range(5):  # cuff of leaves
            a = g * 2 * np.pi / 5 + 0.5
            s = np.array([np.cos(a), 0, np.sin(a)])
            blade(t, top + s * 1.15 - down * 0.7, top + s * 1.9 + down * 2.0, s, 0.75, boot_dark if g % 2 else old_leaf, 0.3, tone=tone)

    def cloth(self):
        t, blow, sway = self.t, self.pose["blow"], self.pose["sway"]
        for j in range(9):  # folds of the cloak
            z, wave = -2.6 + 5.2 * j / 8, 0.6 * np.sin(j * 2.1)
            pts = [self.body(-0.7, 20.8, z * 0.72)]
            for k, (fly, hang, y, wide) in enumerate((((-2.5), -2.2, 17.2, 0.95), (-4.5, -2.8, 12.2, 1.05), (-7.4, -3.2, 7.4, 1.15), (-10.2, -3.8, 5.0, 1.2))):
                flap = np.sin(sway - k * 1.1 + j * 0.35) * 0.3 * k * (0.4 + 0.6 * blow)
                pts.append(self.body(hang + (fly - hang) * blow + wave * k * 0.4, y + flap + 0.15 * k * np.cos(j * 1.7), z * wide))
            tube(t, pts, [0.75, 0.95, 1.1, 1.15, 0.35], cloak if j % 2 else old_leaf, tone=0.95 + 0.12 * (j % 3))
        tube(t, [self.body(x, y) for x, y in ((0, 11.8), (0.15, 14.4), (0.7, 17.4), (0.9, 19.8), (1.0, 21.4))], [2.05, 1.65, 2.1, 2.0, 1.0], leaf)
        self.egg(self.body(0.7, 18.2), (1.95, 2.6, 2.6), leaf)
        for lay, (n, r, low, top, wide, stuff) in enumerate(((9, 3.7, 7.3, 13.4, 1.55, leaf), (8, 3.3, 9.3, 13.8, 1.35, young_leaf))):
            for g in range(n):
                a = g * 2 * np.pi / n + 0.35 * lay
                c, s = np.cos(a), np.sin(a)
                swing = 0.35 * np.sin(sway + g * 1.9) - 0.7 * blow
                blade(t, self.body(0.05 + c * 1.45, top, s * 1.45), self.body(swing + c * r, low + 0.5 * np.sin(g * 2.3), s * r), (c, 0.25, s), wide, stuff, 0.35, 0.55, t.rng.uniform(0.9, 1.1), old_leaf if lay else None)
        tube(t, [self.body(0.1, 13.3), self.body(0.12, 13.8), self.body(0.15, 14.3)], [1.95, 2.0, 1.9], belt, 1)
        self.egg(self.body(1.35, 13.8, 1.5), (0.7, 0.75, 0.45), gold, 1.1)
        tube(t, [self.body(-0.6, 20.2, 2.0), self.body(1.7, 17.6, 2.15), self.body(1.9, 14.4, 1.4)], [0.28, 0.3, 0.28], belt)
        for lay, (n, low, r, stuff, wide) in enumerate(((10, 18.3, 4.0, old_leaf, 1.35), (9, 19.5, 3.7, young_leaf, 1.2))):  # collar
            for g in range(n):
                a = g * 2 * np.pi / n + 0.2 + 0.35 * lay
                c, s = np.cos(a) * 0.85, np.sin(a) * 1.08
                blade(t, self.body(0.8 + c, 22.1, s), self.body(0.6 + c * r, low, s * r), (c, 1.0, s), wide, stuff, 0.32, 0.5, t.rng.uniform(0.92, 1.1), old_leaf if lay else None)
        self.egg(self.body(2.6, 21.3, 1.0), (0.6, 0.65, 0.55), gold, 1.2)

    def arm(self, hand, side, tone):
        t = self.t
        root = self.body(0.6, 20.2, 2.3 * side)
        elbow = np.array([*joint(root[:2], hand[:2], 4.8, 5.0, -1), side * 3.9])
        wrist = hand + unit(elbow - hand) * 0.8
        tube(t, [root, (root + elbow) / 2 + [0, 0, 0.3 * side], elbow], [1.1, 1.0, 0.86], leaf, tone=tone)
        tube(t, [elbow, (elbow + wrist) / 2, wrist], [0.88, 0.8, 0.6], leaf, tone=tone)
        cuff = elbow + (wrist - elbow) * 0.4
        tube(t, [cuff, wrist], [0.96, 0.74], boot, tone=tone)
        tube(t, [cuff, cuff + unit(wrist - elbow) * 0.3], [1.03, 1.0], gold, 2, tone=tone)
        self.egg(hand, (0.8, 0.78, 0.65), skin, tone)
        for g in range(4):
            y = 0.62 - 0.42 * g
            tube(t, [hand + [0.35, y, 0.35], hand + [0.75, y, 0.55], hand + [0.55, y - 0.05, 0.95], hand + [-0.1, y - 0.1, 0.85]], [0.25, 0.27, 0.25, 0.2], skin, 3, tone)

    def spear(self, low, high):
        t, way = self.t, unit(high - low)
        t.rod(low, high, 0.36, m.pale, 0.32, tone=1.05)
        t.rod(low - way * 0.6, low + way * 0.5, 0.42, gold)
        t.turned(high - way * 1.3, way, [(0, 0.45), (0.35, 0.7), (0.8, 0.5), (1.4, 0.75), (1.7, 0.4)], gold, tone=1.1)
        blade(t, high + way * 0.2, high + way * 5.0, (0.2, 0, 1), 1.2, silver, 0.55, 0.32, 1.0, white)

    def face(self):
        t, h, nod = self.t, self.head, self.nod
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
        for j in range(17):
            a = -1.45 + 2.9 * j / 16
            z, c, q = np.sin(a), np.cos(a), 0.5 * np.sin(j * 2.7)
            wave = 0.35 * np.sin(sway + j * 0.3)
            tube(t, [h(0.1 - c * 0.7, 2.35, z * 1.4), h(-0.75 - c * 1.75, 0.9, z * 2.25), h(-1.6 - c * 1.7, -2.0, z * 2.3),
                     h(-1.9 - 1.7 * blow - c * 1.4 + q, -5.0 + wave * 0.5, z * 2.2 + 0.2), h(-2.2 - 4.2 * blow + q * 1.3 - c, -7.8 + 0.6 * blow + q + wave * 1.6, z * 2.0)],
                 [0.5, 0.72, 0.7, 0.6, 0.08], hair if j % 3 else hair_dark, tone=1 + 0.1 * np.sin(j * 1.9))
        tube(t, [h(1.2, 2.2, 0.9), h(0.6, 1.4, 2.05), h(0.15, -0.4, 2.3), h(0.3, -2.4, 2.25), h(-0.2 - 0.6 * blow, -4.4, 2.6)], [0.4, 0.5, 0.46, 0.42, 0.1], hair, tone=1.08)
        tube(t, [h(0.25, -2.9, 2.3), h(0.25, -2.4, 2.3)], [0.5, 0.52], gold, 2)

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

    def picture(self, rng, scale=6, fine=3):
        p = self.pose
        self.leg(p["far_foot"], -0.8, 0.72)
        self.leg(p["near_foot"], 0.8, 1.0)
        self.cloth()
        self.arm(np.array([*p["far"], -2.4]), -1, 0.78)
        hand = np.array([*p["near"], 3.4])
        self.arm(hand, 1, 1.0)
        if p["spear"]:
            a, above = p["spear"]
            way = unit([np.sin(a), np.cos(a), -0.03])
            self.spear(hand + way * (above - 24), hand + way * above)
        else:  # on the back, both hands are needed
            self.spear(self.body(-3.0, 4.5, 3.3), self.body(-3.4, 26.5, 3.3))
        self.face()
        self.hair()
        self.cap()
        return self.t.picture(rng, BOX, scale, fine, YAW, PITCH, 0.6, 0.5, bright=1.12)


def _step(q):
    """Foot in the phase q of a step: 0..pi through the air to the front, then on the ground to the back."""
    q = q % (2 * np.pi)
    if q < np.pi:
        toes = -0.85 + 1.15 * (0.5 - 0.5 * np.cos(q))
    else:
        toes = np.interp(q / np.pi, [1.0, 1.2, 1.6, 2.0], [0.3, 0.0, 0.0, -0.85])
    return -np.cos(q) * 4.1, 1.75 + max(np.sin(q), 0) * 2.3 + max(-toes, 0) * 1.8, toes


def scout_poses():
    """8 steps, 6 pictures of a thrust, 4 of climbing."""
    out = []
    for k in range(8):
        p = k / 8 * 2 * np.pi
        bob, swing = -0.35 * np.cos(2 * p), np.cos(p)
        out.append({"hip": (0, 11.6 + bob), "lean": 0.10, "nod": -0.05, "near_foot": _step(p), "far_foot": _step(p + np.pi), "blow": 0.9 + 0.1 * np.sin(2 * p), "sway": p,
                    "near": (6.6 + 0.5 * swing, 16.0 + bob), "far": (3.4 - 2.6 * swing, 14.2 + bob + 0.4 * abs(swing)), "spear": (0.27 + 0.03 * swing, 11.6)})
    for k, (lean, x, y, a, above) in enumerate([(0.06, 6.0, 15.8, 0.95, 10.5), (-0.08, 2.4, 16.0, 1.30, 11.5), (0.16, 7.2, 16.0, 1.50, 10.0), (0.28, 9.2, 15.6, 1.54, 9.0), (0.20, 8.2, 15.8, 1.50, 9.5), (0.10, 6.6, 15.8, 1.15, 10.0)]):
        out.append({"hip": (lean * 4.0, 10.6 - max(lean, 0) * 2.0), "lean": lean, "nod": -lean * 0.6, "near_foot": (-3.6, 1.75, 0), "far_foot": (3.8 + lean * 3.0, 1.75, 0), "blow": 0.45 + lean, "sway": k * np.pi / 3,
                    "near": (x, y), "far": (5.6 - lean * 8.0, 17.0 - lean * 6.0), "spear": (a, above)})
    for k in range(4):
        c = np.cos(k * np.pi / 2)
        out.append({"hip": (-0.8, 11.2 + 0.2 * np.sin(k * np.pi)), "lean": 0.02, "nod": -0.22, "near_foot": (2.0, 3.9 - 2.0 * c, 0.35), "far_foot": (2.4, 3.9 + 2.0 * c, 0.35), "blow": 0.12, "sway": k * np.pi / 2,
                    "near": (5.4, 23.0 + 2.4 * c), "far": (5.8, 23.0 - 2.4 * c), "spear": None})
    return out


KINDS = {"scout": scout_poses}


def paint_elf(kind, k):
    return Elf(KINDS[kind]()[k]).picture(np.random.default_rng(21))
