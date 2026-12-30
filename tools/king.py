"""The last of the elves to come: a fallen king in black iron, with silver hair, one black wing and a hammer.
Built on the skeleton of the elves, a good deal smaller in his cell, for the hammer needs room above him."""
import numpy as np

from elves import BOX, PITCH, YAW, Elf, blade, merge, plank, spin, tube, _step
from goods import tinted
from model import Model, unit

SMALL = 0.76

iron, iron_light = tinted("14141e", "4c5068", 0.9, 24), tinted("282a3a", "767c98", 0.9, 24)
edge = tinted("6c7890", "dce4f4", 1.0, 26)
night, night_dark, blood = tinted("16121e", "3a3248", 0.15), tinted("0e0c14", "28222e", 0.1), tinted("5c0e1a", "b02434", 0.25)
silver_hair, silver_shade = tinted("b4bcd0", "ffffff", 0.45, 18, 0.12), tinted("8890a8", "dce2f0", 0.3)
plume, plume_edge = tinted("12101a", "3e3a54", 0.5, 18), tinted("2a2838", "6e6c90", 0.6, 20)
ember = tinted("f05018", "ffd070", 0.4, 20, 0.9)

LOOK = {"cloth": night, "leaf": night_dark, "under": blood, "cloak": (night, blood), "head": "crown", "weapon": "hammer", "plate": iron, "trim": edge, "glove": iron_light, "hose": night_dark, "wide": 1.3}


class King(Elf):
    def hammer(self, hand, angle, reach=11.5):
        """hand: near hand, reach: from there to the middle of the head. That is as big as his chest and glows from within."""
        t = self.t
        way = unit([np.sin(angle), np.cos(angle), 0.0])
        across = np.array([way[1], -way[0], 0.0])
        top = hand + way * reach
        low = top - way * 19
        t.rod(low, top, 0.55, iron_light)
        for k in (0, 3.5, 10.1, 14.5):
            t.rod(low + way * k, low + way * (k + 0.7), 0.85, edge)
        blade(t, low, low - way * 3, (0, 0, 1), 0.8, edge, 0.6, 0.3)
        plank(t, [(-3.9, -2.9), (3.9, -2.9), (3.9, 2.9), (-3.9, 2.9)], top, across, way, 5.0, iron, 1.05, 0.7)
        for s in (-1, 1):  # both faces wider, with a bright rim
            plank(t, [(-1.0, -3.6), (1.0, -3.6), (1.0, 3.6), (-1.0, 3.6)], top + across * s * 4.6, across, way, 6.4, iron_light, 1.0, 0.8)
            for z in (-3.0, 3.0):
                tube(t, [top + across * s * 5.4 + way * y + [0, 0, z] for y in (-3.2, 3.2)], [0.35, 0.35], edge, 2)
            for y in (-3.3, 3.3):
                tube(t, [top + across * s * 5.4 + way * y + [0, 0, z] for z in (-3.0, 3.0)], [0.35, 0.35], edge, 2)
        for s in (-1, 0, 1):
            blade(t, top + way * 2.6 + across * s * 2.4, top + way * (5.6 if s == 0 else 4.4) + across * s * 3.0, (0, 0, 1), 0.9, edge, 0.7, 0.3)
        face = top + [0, 0, 2.65]  # a rune on the side
        for a, b in (((-2.2, 0), (0, 2.0)), ((0, 2.0), (2.2, 0)), ((2.2, 0), (0, -2.0)), ((0, -2.0), (-2.2, 0)), ((0, -2.3), (0, 2.3))):
            t.rod(face + across * a[0] + way * a[1], face + across * b[0] + way * b[1], 0.28, ember)
        t.lamp(face + [0, 0, 2.0], (1.0, 0.45, 0.12), 8, 0.8)

    def wing(self):
        """Only one, on the near side. wing: 0 hangs down, 1 spread."""
        t, wide, sway = self.t, self.pose["wing"], self.pose["sway"]
        beat = 0.10 * np.sin(sway)
        up = -0.35 + 1.45 * wide + beat
        root = self.body(-1.9, 19.6, 2.2)
        elbow = root + 7.2 * unit([-0.75, np.sin(up), 0.35])
        tip = elbow + 7.6 * unit([-0.9 * (0.35 + 0.65 * wide), np.sin(up - 0.55 - 0.5 * (1 - wide)) * 1.1, 0.12])
        ends = [root + (elbow - root) * u for u in np.linspace(0, 1, 9)] + [elbow + (tip - elbow) * u for u in np.linspace(0, 1, 9)[1:]]
        for row, (n, reach, w, stuff) in enumerate(((12, 10.4, 1.25, plume), (11, 6.8, 1.2, plume_edge), (9, 4.0, 1.05, plume))):
            for j in range(n):
                u = 0.05 + 0.95 * j / (n - 1)
                foot = ends[int(round(u * 16))] + [0, 0, 0.35 * row]
                fan = np.clip((u - 0.35) / 0.65, 0, 1)
                way = unit(unit([-0.38, -0.92, 0.05]) * (1 - 0.68 * fan) + unit(tip - elbow) * 0.85 * fan)
                end = foot + way * reach * (0.72 + 0.3 * np.sin(np.pi * min(u * 1.15, 1))) + [0, 0.25 * np.sin(sway + j), 0]
                blade(t, foot, end, (0.12, 0.25, 1), w, stuff, 0.4, 0.6, 1.0 + 0.10 * (j % 2), plume_edge if row == 0 else None)
        tube(t, [root, elbow, tip], [1.3, 1.1, 0.4], plume_edge, 6)
        blade(t, elbow - [0, 0.4, 0], elbow + [0.6, 3.0, 0.2], (0, 0.1, 1), 0.6, edge, 0.5, 0.3)

    def long_hair(self):
        """Down to the hips and beyond."""
        t, h, blow, sway = self.t, self.head, self.pose["blow"], self.pose["sway"]
        for j in range(19):
            a = -1.5 + 3.0 * j / 18
            z, c, q = np.sin(a), np.cos(a), np.sin(j * 2.7)
            root = h(-1.0 - c * 1.6, 0.4, z * 2.3)
            pts = [root]
            for k in (1, 2, 3, 4):  # hangs by itself, whatever the head does
                wave = 0.45 * k * np.sin(sway - k * 0.9 + j * 0.25) * (0.4 + 0.6 * blow)
                pts.append(root + [-(1.0 + 3.6 * blow) * k - 0.4 * c + 0.25 * q * k, -(5.0 - 2.6 * blow) * k + wave - 0.4 * q, 0.35 * z * k + max(z + 0.35, 0) * 1.3 * min(k, 3)])
            tube(t, pts, [0.7, 0.95, 0.95, 0.7, 0.06], silver_hair if j % 4 else silver_shade, 5, 1.12 + 0.08 * q)
        for z in (-1, 1):  # two strands in front of the shoulders
            root = h(0.9, -0.2, z * 2.2)
            tube(t, [root, root + [0.5, -3.0, z * 0.5], root + [0.2 - 1.4 * blow, -6.4, z * 0.6], root + [-0.6 - 3.0 * blow, -9.4 + 0.5 * np.sin(sway), z * 0.5]], [0.4, 0.55, 0.45, 0.06], silver_hair, 5, 1.05)

    def crown(self):
        """Narrow helm without a face, only the slit glows, and seven tall spikes."""
        t, h, nod = self.t, self.head, self.nod
        self.egg(h(-0.2, 0.9, 0), (2.85, 3.1, 2.6), iron, 1.05, nod)
        self.egg(h(0.2, -1.6, 0), (2.2, 2.2, 1.95), iron, 1.0, nod)
        for z in (-1, 1):  # cheeks that run to a point below the chin
            blade(t, h(1.2, 1.4, z * 2.0), h(3.0, -5.2, z * 0.5), (0.75, 0.0, z * 0.66), 1.45, iron_light, 0.7, 0.35, 1.05)
            blade(t, h(-0.4, 0.8, z * 2.45), h(0.6, -4.6, z * 2.0), (0.1, 0, z), 1.2, iron, 0.6, 0.35, 1.1, edge)
            tube(t, [h(2.75, 0.55, z * 0.25), h(2.45, 0.85, z * 1.3), h(1.2, 1.35, z * 2.35)], [0.36, 0.5, 0.16], ember, 5)
            tube(t, [h(2.95, 1.25, z * 0.1), h(2.55, 1.6, z * 1.35), h(0.9, 2.2, z * 2.5)], [0.42, 0.45, 0.3], edge, 4)
        t.rod(h(2.75, 0.4, 0), h(3.1, -3.6, 0), 0.2, ember, 0.08)
        t.lamp(h(5.0, 0.6, 2.4), (1.0, 0.42, 0.1), 6, 1.0)
        a = np.linspace(0, 2 * np.pi, 19)
        tube(t, [h(-0.3 + 2.9 * np.cos(q), 2.2 + 0.15 * np.cos(q), 2.65 * np.sin(q)) for q in a], [0.36] * 19, edge, 1)
        for j in range(7):  # they lean outwards and come back at the tip
            q = j * 2 * np.pi / 7
            c, s = np.cos(q), np.sin(q)
            long = 9.6 if j == 0 else (6.0, 8.2, 7.0)[min(j, 7 - j) - 1]
            foot, bend, tip = (h(-0.3 + r * c, 2.0 + long * y, r * 0.92 * s) for r, y in ((2.7, 0), (4.7, 0.5), (4.5, 1.0)))
            blade(t, foot, bend + (bend - foot) * 0.12, (c, 0.2, s), 0.95, iron_light, 0.7, 0.45, 0.85, edge)
            blade(t, bend - (bend - foot) * 0.25, tip, (c, 0.05, s), 0.7, iron_light, 0.5, 0.2, 0.95, edge)
        for j in range(7):  # low ones between them
            q = (j + 0.5) * 2 * np.pi / 7
            c, s = np.cos(q), np.sin(q)
            blade(t, h(-0.3 + 2.75 * c, 1.9, 2.5 * s), h(-0.3 + 3.6 * c, 4.9, 3.3 * s), (c, 0.2, s), 0.8, iron, 0.5, 0.3, 1.1)

    def horns(self):
        """Spikes on the shoulders."""
        w = self.wide
        for side, tone in ((-1, 0.8), (1, 1.05)):
            for k, (x, up) in enumerate(((1.6, 4.4), (0.2, 5.6), (-1.2, 4.0))):
                blade(self.t, self.body(x, 20.6, side * 2.7 * w), self.body(x * 1.5, 20.6 + up, side * (2.9 * w + 2.2)), (0.2, 0.2, side), 0.85, iron_light, 0.6, 0.25, tone, edge)

    def build(self):
        p, w = self.pose, self.wide
        self.leg(p["far_foot"], -0.8 * w, 0.75)
        self.leg(p["near_foot"], 0.8 * w, 1.0)
        self.cloak()
        self.torso()
        self.skirt()
        self.girdle()
        self.t.ball(self.body(3.4, 18.6, 1.1), 0.8, ember, 1.0)
        climbs = p["arm"] is None
        if climbs:
            near, far = np.array([*p["near"], 4.3]), np.array([*p["far"], -3.3])
        else:
            a, both = p["arm"]
            near = np.array([*p["near"], 2.2 if both else 5.6])
            far = near - 3.6 * np.array([np.sin(a), np.cos(a), 0]) + [0, 0, -0.5] if both else np.array([*p["far"], -3.6])
        self.arm(far, -1, 0.8)
        self.arm(near, 1, 1.0)
        if climbs:
            self.hammer(self.body(-4.2, 15.5, 4.6), 0.10)
        else:
            self.hammer(near, a, p.get("reach", 11.5))
        self.horns()
        self.wing()
        self.long_hair()
        self.t.lamp(self.head(8, 3, 6), (0.85, 0.92, 1.0), 13, 0.5)
        tube(self.t, [self.body(1.0, 21.0), self.head(-0.3, -1.5, 0)], [1.4, 1.4], night_dark, 3, 0.8)
        self.crown()
        return self.t


# lean, hip, near hand, angle of the hammer, wing: he lifts it over his head and brings it down on the ground
SLAM = [(0.00, 10.8, (3.4, 21.0), -0.75, 0.55), (-0.16, 10.9, (0.8, 26.6), -1.05, 0.80), (-0.06, 11.2, (3.2, 28.6), -0.20, 1.00), (0.26, 10.2, (9.0, 21.4), 1.15, 0.85), (0.58, 8.2, (9.4, 8.2), 1.76, 0.55), (0.52, 8.4, (9.2, 8.0), 1.74, 0.50)]
# lean, nod, hip, near hand, wing, foot behind: struck, sinking, on his knee, a breath, looks up, gets up
KNEEL = [(-0.10, -0.25, 10.6, (6.6, 16.6), 0.75, -3.6), (0.30, 0.25, 8.4, (8.2, 13.6), 0.35, -4.4), (0.42, 0.60, 6.4, (9.2, 13.2), 0.05, -5.0), (0.46, 0.66, 6.2, (9.2, 13.2), 0.00, -5.0), (0.26, -0.20, 6.5, (9.8, 13.2), 0.45, -5.0), (0.16, -0.12, 9.2, (9.6, 16.4), 0.95, -4.4)]


def _run(q):
    """Longer and higher than a step."""
    x, y, toes = _step(q)
    return x * 1.45 + 0.4, 1.75 + (y - 1.75) * 1.45, toes


def king_poses():
    """8 steps, 6 of the hammer, 4 of climbing, 6 on his knee and up again, 8 of a run."""
    out = []
    for k in range(8):
        p = k / 8 * 2 * np.pi
        bob, swing = -0.35 * np.cos(2 * p), np.cos(p)
        out.append({"hip": (0, 11.4 + bob), "lean": 0.07, "nod": 0.02, "near_foot": _step(p), "far_foot": _step(p + np.pi), "blow": 0.45 + 0.08 * np.sin(2 * p), "sway": p,
                    "near": (3.6 + 0.4 * swing, 16.2 + bob), "far": (2.6 - 3.2 * swing, 13.4 + bob + 0.4 * abs(swing)), "arm": (-0.62 + 0.04 * swing, False), "wing": 0.62 + 0.06 * swing})
    for k, (lean, hip, near, a, wing) in enumerate(SLAM):
        out.append({"hip": (lean * 5.0, hip), "lean": lean, "nod": -lean * 0.4, "near_foot": (-4.2, 1.75, 0), "far_foot": (4.4 + lean * 2.0, 1.75, 0), "blow": 0.35 + max(lean, 0) * 0.5, "sway": k * np.pi / 3, "near": near, "arm": (a, True), "wing": wing})
    for k in range(4):
        c = np.cos(k * np.pi / 2)
        out.append({"hip": (-0.8, 11.2 + 0.2 * np.sin(k * np.pi)), "lean": 0.02, "nod": -0.22, "near_foot": (2.0, 3.9 - 2.0 * c, 0.35), "far_foot": (2.4, 3.9 + 2.0 * c, 0.35), "blow": 0.12, "sway": k * np.pi / 2,
                    "near": (5.4, 23.0 + 2.4 * c), "far": (5.8, 23.0 - 2.4 * c), "arm": None, "wing": 0.35 + 0.1 * c})
    for k, (lean, nod, hip, near, wing, behind) in enumerate(KNEEL):
        low = np.clip((10.6 - hip) / 4.2, 0, 1)
        out.append({"hip": (lean * 2.0, hip), "lean": lean, "nod": nod, "near_foot": (behind, 1.75 - 0.5 * low, -0.9 * low), "far_foot": (4.6, 1.75, 0), "blow": 0.10, "sway": k * 0.8, "near": (near[0], near[1] - 1.2 + 1.2 * (k in (0, 5))), "reach": 9.2 if 0 < k < 5 else 11.5, "arm": (np.pi, True), "wing": wing})
    for k in range(8):
        p = k / 8 * 2 * np.pi
        bob, swing = -0.6 * np.cos(2 * p), np.cos(p)
        out.append({"hip": (0, 10.6 + bob), "lean": 0.42, "nod": -0.36, "near_foot": _run(p), "far_foot": _run(p + np.pi), "blow": 0.95, "sway": p,
                    "near": (-1.6 + 0.9 * swing, 13.6 + bob), "far": (7.6 - 3.0 * swing, 15.6 + bob), "arm": (-1.80 + 0.06 * swing, False), "wing": 0.92 + 0.10 * swing})
    return out


def paint_king(k, fine=3):
    t = Model(31)
    merge(t, King(king_poses()[k], LOOK).build(), SMALL, (2.6, 0.3, 0))
    return t.picture(np.random.default_rng(21), BOX, 6, fine, YAW, PITCH, 0.6, 0.5, bright=1.15)
