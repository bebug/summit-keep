"""Guard and archer of the keep. They have the skeleton of the elves, but they are short and broad:
big nose, brown beard, iron hat, red coat with a golden hem and heavy boots."""
import numpy as np

from elves import BOX, PITCH, SLASH, YAW, Elf, _step, belt, blade, bark_light, boot, boot_dark, feather, gold, ink, joint, merge, plank, silver, spin, steel, dark_steel, tube, white
from goods import tinted
from model import Ball, Model, unit

SMALL = 0.84  # against the elves
AIM = [-0.70, -0.45, -0.20, 0.05, 0.30]  # of the archer, upwards to downwards, as in guard.gd

coat, coat_dark, lining = tinted("a02420", "e04c3c", 0.12), tinted("74181c", "b0342c", 0.1), tinted("c03a2c", "f0705a", 0.12)
mail = tinted("363e50", "74809a", 0.8, 20)
leather = tinted("5c3a20", "9a6a3c", 0.2)
breeches = tinted("4a3c34", "74604e", 0.05)
face, nose = tinted("dc9c74", "f8c49c", 0.06, 8, 0.6), tinted("d88464", "f8a886", 0.12, 10, 0.55)
beard, beard_dark = tinted("80441e", "c47a40", 0.25, 14, 0.25), tinted("562c14", "8c5228", 0.2, 14, 0.15)
string = tinted("c8bc9c", "fff4d8", 0.1, 8, 0.3)


class Human(Elf):
    def leg(self, foot, z, tone):
        t = self.t
        hip, ankle = self.at + [0, -0.4, z], np.array([foot[0], foot[1] + 0.25, z * 1.15])
        knee = np.array([*joint(hip[:2], ankle[:2], 5.1, 5.1, 1), z * 1.2])
        tube(t, [hip, (hip + knee) / 2 + [0.25, 0, 0], knee], [1.8, 1.75, 1.4], breeches, tone=tone)
        self.knees = max(getattr(self, "knees", -9), knee[0])
        down = unit(ankle - knee)
        top = knee + down * 1.0
        tube(t, [top, (top + ankle) / 2 - [0.2, 0, 0], ankle], [1.5, 1.55, 1.15], boot, tone=tone)
        tube(t, [top - down * 0.3, top + down * 0.7], [1.85, 1.75], boot_dark, 2, tone)
        sole = spin(foot[2])
        tube(t, [ankle + sole @ [-0.7, -0.6, 0], ankle + sole @ [1.4, -0.7, 0], ankle + sole @ [3.1, -0.85, 0]], [1.15, 1.2, 1.0], boot, 4, tone)

    def dress(self):
        t, p = self.t, self.pose
        blow, sway = p["blow"], p["sway"]
        for k, (y, x, r) in enumerate(((12.2, 0.1, 3.1), (15.0, 0.4, 3.3), (17.6, 0.6, 3.5), (19.5, 0.5, 3.1))):
            self.egg(self.body(x, y), (r, 2.4, r * 1.12), coat)
        tube(t, [self.body(0.8, 20.6), self.body(1.0, 22.0)], [2.3, 1.6], mail, 3)  # hood of mail around the neck
        hems = []
        for j in range(18):  # skirt of the coat
            a = j * 2 * np.pi / 18
            c, s = np.cos(a), np.sin(a)
            hem = self.body(c * 4.1 - blow * (0.6 - 0.6 * c) * 1.5, 6.6 + 0.35 * np.sin(j * 2.1 + sway) + 0.5 * blow * (c < 0), s * 4.0)
            if c > 0:
                hem[0] += c * max(self.knees * 0.9 + 0.6 - hem[0], 0)
            top = self.body(c * 2.7, 13.4, s * 2.9)
            tube(t, [top, (top + hem) / 2 + [c * 0.7, 0, s * 0.6], hem], [0.8, 1.05, 0.85], coat_dark if j % 3 == 0 else coat, 4, 0.96 + 0.08 * (j % 2))
            hems.append(hem + [c * 0.45, -0.25, s * 0.5])
        tube(t, hems + hems[:1], [0.62] * 19, gold, 1)
        tube(t, [self.body(0.1, 13.2), self.body(0.15, 14.3)], [3.4, 3.4], belt, 2)
        self.egg(self.body(2.0, 13.75, 2.9), (0.9, 0.95, 0.5), gold, 1.1)
        if self.look["weapon"] == "bow":  # leather jerkin, strap and quiver
            self.egg(self.body(0.6, 17.6), (3.65, 3.0, 3.95), leather)
            tube(t, [self.body(-1.6, 20.6, 2.3), self.body(1.4, 18.0, 3.5), self.body(2.6, 15.0, 2.2)], [0.4, 0.42, 0.4], boot_dark)
            low, high = self.body(-2.6, 11.5, 2.4), self.body(-4.4, 20.8, 1.2)
            tube(t, [low, high], [1.15, 1.45], leather, 3)
            for v in (0.12, 0.92):
                q = low + (high - low) * v
                tube(t, [q, q + unit(high - low) * 0.6], [1.35 + 0.25 * v, 1.38 + 0.25 * v], gold, 2)
            way = unit(high - low)
            for g in range(5):
                q = high + np.array([0.7 * np.cos(g * 1.3), 0, 0.7 * np.sin(g * 1.3)])
                t.rod(q, q + way * 2.0, 0.16, string)
                blade(t, q + way * 0.7, q + way * (3.2 + 0.3 * (g % 2)), (0.2 * (g - 2), 0, 1), 0.6, feather if g % 2 else white, 0.25)
        else:  # two rows of golden buttons
            for y in (15.6, 17.2, 18.8):
                self.egg(self.body(2.9, y, 2.4), (0.38, 0.38, 0.38), gold, 1.1)

    def reach(self, hand, side, tone, elbow=None):
        """Sleeve of the coat, mail below, leather glove."""
        t = self.t
        root = self.body(0.4, 19.7, 3.3 * side)
        if elbow is None:
            elbow = np.array([*joint(root[:2], hand[:2], 4.8, 5.0, -1), side * 4.6])
        wrist = hand + unit(elbow - hand) * 0.9
        self.egg(root, (1.9, 1.7, 1.6), coat, tone)
        tube(t, [root, (root + elbow) / 2 + [0, 0, 0.3 * side], elbow], [1.65, 1.6, 1.45], coat, tone=tone)
        tube(t, [elbow, (elbow + wrist) / 2, wrist], [1.2, 1.1, 0.95], mail, tone=tone)
        tube(t, [elbow + (wrist - elbow) * 0.1, elbow + (wrist - elbow) * 0.25], [1.6, 1.55], gold, 2, tone)
        tube(t, [elbow + (wrist - elbow) * 0.6, wrist], [1.4, 1.1], leather, 2, tone)
        self.egg(hand, (1.05, 1.0, 0.85), leather, tone)
        for g in range(4):
            y = 0.75 - 0.5 * g
            tube(t, [hand + [0.4, y, 0.4], hand + [0.95, y, 0.65], hand + [0.7, y, 1.15], hand + [-0.1, y - 0.1, 1.0]], [0.3, 0.33, 0.3, 0.25], leather, 3, tone * 1.05)

    def sword(self, hand, angle):
        t = self.t
        way, across = np.array([np.sin(angle), np.cos(angle), 0.04]), np.array([np.cos(angle), -np.sin(angle), 0])
        t.rod(hand - way * 1.9, hand + way * 1.3, 0.42, boot_dark)
        t.ball(hand - way * 2.3, 0.72, gold, 1.05)
        tube(t, [hand + way * 1.9 - across * 2.4, hand + way * 1.4, hand + way * 1.9 + across * 2.4], [0.42, 0.5, 0.42], gold, 3)
        for s in (-1, 1):  # two halves, folded along the ridge
            plank(t, [(0, 0), (1.15, 0), (0.95, 9.4), (0, 12.2)], hand + way * 1.6 + [0, 0, 0.12], across * s - np.array([0, 0, 0.3]), way, 0.35, silver, 1.05 if s < 0 else 0.92, 0.08)

    def buckler(self, at):
        t = self.t
        front = unit([0.50, 0.04, 0.86])
        across = unit(np.cross([0, 1, 0], front))
        up = np.cross(front, across)
        put = lambda x, y, lift=0.0: at + across * x + up * y + front * lift
        a = np.linspace(0, 2 * np.pi, 21)
        plank(t, [(3.9 * np.cos(q), 3.9 * np.sin(q)) for q in a[:-1]], at, across, up, 0.7, coat, 1.05)
        tube(t, [put(3.9 * np.cos(q), 3.9 * np.sin(q), 0.1) for q in a], [0.55] * 21, steel, 1)
        for x, y, w in ((0.0, 2.6, 2.3), (-1.7, 0.9, 1.5), (1.7, 0.7, 1.5)):  # the mountain
            plank(t, [(x - w, -1.9), (x + w, -1.9), (x, y)], put(0, 0, 0.5 if x == 0 else 0.4), across, up, 0.5, gold, 1.0 if x == 0 else 0.88, 0.15)
        plank(t, [(-1.0, 0.6), (0, 0.1), (1.0, 0.6), (0, 2.6)], put(0, 0, 0.75), across, up, 0.3, white, 1.05, 0.1)
        for q in a[:-1:5]:
            t.ball(put(3.9 * np.cos(q + 0.4), 3.9 * np.sin(q + 0.4), 0.55), 0.35, gold, 1.1)

    def bow(self, grip, hand, f, u):
        """Drawn back, the arrow lies on it."""
        t = self.t
        put = lambda x, y: grip + f * x + u * y
        for s in (-1, 1):
            tube(t, [put(0.2, 0), put(0.4, 3.0 * s), put(-0.8, 6.2 * s), put(-3.0, 8.6 * s), put(-3.5, 9.9 * s)], [0.62, 0.62, 0.52, 0.4, 0.22], bark_light)
            t.rod(put(-3.2, 9.0 * s), hand, 0.13, string)
            tube(t, [put(0.32, 1.1 * s), put(0.38, 2.0 * s)], [0.75, 0.7], gold, 2)
        tube(t, [put(0.22, -1.1), put(0.22, 1.1)], [0.75, 0.75], boot_dark, 2)
        lift = np.array([0, 0, 0.75])
        tip = grip + f * 3.2
        t.rod(hand - f * 0.4 + lift, tip + lift, 0.2, bark_light)
        blade(t, tip + lift - f * 0.2, tip + lift + f * 2.3, (0, 0, 1), 0.8, silver, 0.45, 0.25)

    def mug(self):
        """Face, beard and hat, larger than life."""
        whole, self.t = self.t, Model(9)
        t, h, nod = self.t, self.head, self.nod
        t.lamp(h(7, -3, 8), (1.0, 0.9, 0.78), 13, 1.0)
        for c, axes in (((-0.2, 0.6, 0), (2.8, 2.7, 2.6)), ((0.4, -1.0, 0), (2.4, 2.1, 2.3))):
            self.egg(h(*c), axes, face, turn=nod)
        self.egg(h(-1.2, 0.0, 0), (2.5, 2.8, 2.75), beard_dark, turn=nod)  # hair
        self.egg(h(2.75, -0.35, 0), (1.15, 0.85, 0.85), nose, 1.05, nod)
        tube(t, [h(2.0, 0.7, 0), h(2.6, 0.1, 0)], [0.45, 0.6], nose, 3)
        for z in (-1, 1):
            self.egg(h(1.65, -0.45, z * 1.35), (0.8, 0.65, 0.7), nose, 1.03, nod)
            self.egg(h(1.85, 0.6, z * 1.2), (0.65, 0.68, 0.8), white, turn=nod)
            self.egg(h(2.15, 0.56, z * 1.5), (0.4, 0.46, 0.5), ink, turn=nod)
            tube(t, [h(2.45, 1.35, z * 0.5), h(2.2, 1.6, z * 1.4), h(1.2, 1.35, z * 2.1)], [0.25, 0.36, 0.2], beard_dark, 4)
            self.egg(h(-0.3, -0.1, z * 2.6), (0.65, 0.9, 0.45), nose, 1.0, nod)
        for j in range(15):  # beard
            a = -1.6 + 3.2 * j / 14
            c, s = np.cos(a), np.sin(a)
            wave = 0.25 * np.sin(self.pose["sway"] + j)
            tube(t, [h(0.1 + 1.7 * c, -0.9 - 0.5 * c, 2.35 * s), h(0.4 + 2.2 * c, -2.4, 2.2 * s), h(0.6 + 1.8 * c - 0.4 * self.pose["blow"], -4.0 - 0.9 * c + wave, 1.4 * s)], [0.7, 0.85, 0.12], beard if j % 3 else beard_dark, 4, 1 + 0.08 * np.sin(j * 2.3))
        for z in (-1, 1):
            tube(t, [h(2.75, -1.25, z * 0.2), h(2.5, -1.5, z * 1.2), h(1.7, -2.3, z * 2.1), h(1.5, -2.5, z * 2.6)], [0.5, 0.62, 0.4, 0.08], beard, 4, 1.12)
        up = nod @ np.array([-0.06, 1, 0])
        foot = h(-0.05, 2.0, 0)
        t.turned(foot, up, [(-0.35, 5.9), (0.0, 5.95), (0.7, 4.6), (1.3, 3.3), (2.2, 3.05), (3.0, 2.4), (3.6, 1.3), (3.85, 0.1)], steel, tone=1.0)
        f = np.array([nod @ np.array([1, 0.06, 0]), [0, 0, 1]])
        ring = lambda r, y, n: [foot + up * y + f[0] * r * np.cos(q) + f[1] * r * np.sin(q) for q in np.linspace(0, 2 * np.pi, n)]
        tube(t, ring(5.9, -0.2, 27), [0.34] * 27, dark_steel, 1)
        tube(t, ring(3.35, 1.25, 23), [0.3] * 23, dark_steel, 1)
        tube(t, [foot + up * 1.4 + f[0] * 3.25, foot + up * 2.8 + f[0] * 2.65, foot + up * 3.9, foot + up * 2.8 - f[0] * 2.65, foot + up * 1.4 - f[0] * 3.25], [0.35] * 5, dark_steel)

        big = 1.22
        merge(whole, self.t, big, self.body(0.9, 21.2) * (1 - big) + self.body(0.4, 19.6) - self.body(0.9, 21.2))
        self.t = whole

    def build(self):
        p = self.pose
        self.leg(p["far_foot"], -1.3, 0.72)
        self.leg(p["near_foot"], 1.3, 1.0)
        self.dress()
        if self.look["weapon"] == "bow":
            f = np.array([np.cos(p["aim"]), -np.sin(p["aim"]), 0])
            u = np.array([-f[1], f[0], 0])
            middle = self.body(1.6, 20.2, 4.6)
            grip, hand = middle + f * 8.4, middle - f * 0.6
            self.reach(grip + [0, 0, -0.4], -1, 0.85, np.array([4.6, middle[1] - 1.4 + 4 * f[1], 0.8]))
            self.bow(grip, hand, f, u)
            self.mug()
            self.reach(hand, 1, 1.0, middle - f * 4.9 + [0, -0.6, 0.6])
        else:
            hand = np.array([*p["near"], 6.2])
            self.reach(np.array([*p["guard"], -0.8]), -1, 0.78)
            self.buckler(np.array([p["guard"][0] + 1.2, p["guard"][1], 1.6]))
            self.reach(hand, 1, 1.0)
            self.sword(hand, p["arm"])
            self.mug()
        return self.t


def poses(kind):
    """Guard: 8 steps, 6 pictures of a blow, the last one also stands still. Archer: 5 ways to aim."""
    if kind == "archer":
        return [{"hip": (0, 11.4), "lean": -0.03 - 0.10 * (ang < -0.3), "nod": 0.35 * ang, "near_foot": (-2.8, 1.75, 0), "far_foot": (2.8, 1.75, 0), "blow": 0.1, "sway": 0.0, "aim": ang} for ang in AIM]
    out = []
    for k in range(8):
        p = k / 8 * 2 * np.pi
        bob, swing = -0.4 * np.cos(2 * p), np.cos(p)
        near, far = _step(p), _step(p + np.pi)
        out.append({"hip": (0, 11.3 + bob), "lean": 0.08, "nod": -0.04, "near_foot": near, "far_foot": far, "blow": 0.6 + 0.2 * np.sin(2 * p), "sway": p,
                    "near": (5.4 + 0.8 * swing, 14.6 + bob), "guard": (4.8 - 0.5 * swing, 13.4 + bob), "arm": 0.62 + 0.06 * swing})
    for k, (lean, near, angle) in enumerate(SLASH):
        out.append({"hip": (lean * 3.0, 10.8 - max(lean, 0) * 1.5), "lean": lean * 0.8, "nod": -lean * 0.5, "near_foot": (-3.2, 1.75, 0), "far_foot": (3.4 + lean * 2.5, 1.75, 0), "blow": 0.2 + max(lean, 0), "sway": k * np.pi / 3,
                    "near": near, "guard": (4.6 + lean * 2.5, 13.4), "arm": angle})
    return out


def paint_human(kind, k, fine=3):
    t = Model(5)
    merge(t, Human(poses(kind)[k], {"weapon": "bow" if kind == "archer" else "sword"}).build(), SMALL, (0, 0, 0))
    return t.picture(np.random.default_rng(21), BOX, 6, fine, YAW, PITCH, 0.6, 0.5, bright=1.12)
