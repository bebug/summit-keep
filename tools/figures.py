"""Dwarves, elves and humans. Every step is a whole painted body, nothing is put together from limbs.
x points to the right, feet at y = 0. Dwarves are split into layers that the game tints,
elves and humans are finished with clothes and weapon."""
import json

import numpy as np

from cast import Cast, curve, rgb, small
from paint import F, mix, smooth

WOOD, WOOD_D, IRON = rgb("a06a38"), rgb("6a4228"), rgb("7f8ea6")
GOLD = rgb("e6b040")

# --- dwarf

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


def dwarf(pose, apron=False, scale=14):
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


def dwarf_poses():
    """Every frame: the body, where the hat sits and how the tool is held (grip, angle; 0 points up)."""
    out = {"walk": [], "swing": [], "stand": [], "climb": [], "stir": [], "drink": []}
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
    for k in range(4):  # stirs, saws, turns: the game knows how each tool is held
        c, n = np.cos(k * np.pi / 2), np.sin(k * np.pi / 2)
        grip = (4.9 + 1.1 * c, -8.6 + 0.6 * n)
        out["stir"].append({"hip": (0, -5.2), "chest": (0.6 + 0.25 * c, -9.5), "head": (1.5 + 0.35 * c, -14.0 + 0.1 * n), "tilt": 0.07, "lfar": (2.4, 0, 0), "lnear": (-2.2, 0, 0),
                            "near": grip, "nbend": 1, "far": None, "beard": 0.2 * c, "tool": (*grip, 0.14 * n)})
    for u in (0.0, 0.35, 0.7, 1.0):  # raises the mug
        grip = (3.9 + 1.5 * u, -7.2 - 4.4 * u)
        out["drink"].append({"hip": (0, -5.2), "chest": (0.1 - 0.2 * u, -9.6), "head": (0.9 - 0.5 * u, -14.2), "tilt": -0.20 * u, "lfar": (2.0, 0, 0), "lnear": (-1.9, 0, 0),
                             "near": grip, "nbend": 1, "far": None, "tool": (*grip, -0.75 * u)})
    return out


LAYERS = ["body", "cloth", "beard", "hand", "apron"]


# --- hats sit on the head at the origin; tools are held at the origin and point up

# --- elves and humans of the keep

TALL_W, TALL_H = 40, 40  # canvas of a frame in units
TX, TY = 16, 36
ELF_SKIN, BLOND = rgb("f0c8a0"), rgb("e8cc7c")
STEEL = rgb("a4b2c6")

FOLK = {
    "scout": {"cloth": rgb("6f9a4a"), "dark": rgb("3f5a34"), "cape": rgb("55703a"), "hair": rgb("c89a5a"), "head": "cap", "weapon": "spear"},
    "warrior": {"cloth": rgb("d8d0b8"), "dark": rgb("5a7a5e"), "cape": rgb("4f8a5a"), "hair": BLOND, "head": "helmet", "weapon": "spear", "shield": "leaf", "plate": STEEL},
    "druid": {"cloth": rgb("4f8a58"), "dark": rgb("6a5230"), "cape": rgb("3a6a44"), "hair": rgb("e8e4d8"), "head": "hood", "weapon": "staff", "robe": True},
    "dancer": {"cloth": rgb("c8485e"), "dark": rgb("5a2438"), "hair": rgb("3a2430"), "head": "band", "weapon": "blade", "pair": True},
    "ironclad": {"cloth": rgb("6a62a4"), "dark": rgb("3a3a58"), "hair": BLOND, "head": "visor", "weapon": "spear", "shield": "tower", "plate": rgb("8f9ab8"), "bulk": 1.18},
    "captain": {"cloth": rgb("b8342e"), "dark": rgb("5a2a24"), "cape": rgb("a82c34"), "hair": BLOND, "head": "crest", "weapon": "spear", "shield": "tower", "plate": rgb("e0ac44"), "bulk": 1.15},
    "bulwark": {"cloth": rgb("2f8f92"), "dark": rgb("2c4a5c"), "cape": rgb("1f6c78"), "hair": BLOND, "head": "wings", "weapon": "mace", "shield": "wall", "plate": rgb("dfe6ee"), "bulk": 1.45},
    "witch": {"cloth": rgb("74439a"), "dark": rgb("2e2238"), "cape": rgb("4a6a2c"), "hair": rgb("f0e6f4"), "head": "thorns", "weapon": "root", "robe": True, "bulk": 1.08},
    "guard": {"human": True, "cloth": rgb("c04034"), "dark": rgb("5a4a40"), "hair": rgb("7a4a2a"), "head": "kettle", "weapon": "sword", "bulk": 1.42},
    "archer": {"human": True, "cloth": rgb("c04034"), "dark": rgb("5a4a40"), "hair": rgb("7a4a2a"), "head": "kettle", "weapon": "bow", "bulk": 1.42},
}


def local(x, y, ang):
    """Places points of a thing held at (x, y); 0 points up."""
    c, n = np.cos(ang), np.sin(ang)
    return lambda px, py: (x + px * c - py * n, y + px * n + py * c)


def weapon(s, kind, x, y, ang, dim=1.0):
    at = local(x, y, ang)
    blob = lambda pts: s.blob([at(*p) for p in pts])
    how = {"dim": dim, "shadow": 0.4}
    if kind == "spear":
        s.put(s.line(*at(0, 8.5), *at(0, -11), 0.5), rgb("c8a468"), r=0.5, lift=6, **how)
        s.put(blob([(-1.0, -10.4), (-1.5, -12.6), (0, -16.4), (1.5, -12.6), (1.0, -10.4), (0, -10.0)]), STEEL * 1.2, r=1.0, lift=6.4, **how)
        s.put(s.line(*at(-1.0, -10.2), *at(1.0, -10.2), 0.5), GOLD, r=0.5, lift=7, dim=dim)
    elif kind == "staff":
        s.put(blob([(-0.5, 12), (-0.7, 4), (-0.4, -4), (-0.8, -9.6), (0.8, -9.6), (0.6, -4), (0.6, 4), (0.5, 12)]), rgb("8a6238"), r=0.8, lift=6, **how)
        for a, b in [((-0.4, -9), (-2.6, -11.6)), ((-2.6, -11.6), (-1.6, -14.4)), ((0.4, -9), (2.4, -11.4)), ((2.4, -11.4), (1.9, -13.6))]:
            s.put(s.line(*at(*a), *at(*b), 0.6), rgb("8a6238"), r=0.6, lift=6, dim=dim)
        s.put(s.circle(*at(0, -12), 1.7), rgb("8cf08a"), r=1.4, lift=7, glow=0.5)
    elif kind == "root":  # a living root that glows where it splits
        way = [(0.4, 12), (-0.6, 7), (0.5, 2), (-0.5, -3), (0.6, -8)]
        for a, b in zip(way, way[1:]):
            s.put(s.line(*at(*a), *at(*b), 0.95, 0.85), rgb("6e4a34"), r=0.8, lift=6, **how)
        for arm in ([(0.6, -8), (-2.6, -10.4), (-3.2, -13.6), (-1.0, -15.6)], [(0.6, -8), (3.4, -10.0), (3.8, -13.2), (1.8, -15.0)]):
            for a, b in zip(arm, arm[1:]):
                s.put(s.line(*at(*a), *at(*b), 0.75, 0.5), rgb("6e4a34"), r=0.6, lift=6.4, dim=dim)
        s.put(s.circle(*at(0.3, -12), 2.0), rgb("e070ff"), r=1.6, lift=7, glow=0.55)
        for a in ((-1.6, 4), (1.6, -1), (-1.6, -5)):
            s.put(blob([(a[0] * 0.2, a[1]), (a[0], a[1] - 1.4), (a[0] * 1.3, a[1] - 0.2)]), rgb("7cc044"), r=0.5, lift=7, dim=dim)
    elif kind == "blade":
        s.put(blob([(-0.6, -1.2), (-1.0, -5.0), (0.2, -9.4), (3.0, -12.4), (2.4, -8.4), (1.2, -4.4), (0.8, -1.2)]), STEEL * 1.25, r=0.8, lift=6, **how)
        s.put(s.line(*at(-1.4, -1.2), *at(1.6, -1.2), 0.5), GOLD, r=0.5, lift=7, dim=dim)
        s.put(s.line(*at(0, -0.8), *at(0, 1.9), 0.55), rgb("6a2434"), r=0.5, lift=6, dim=dim)
    elif kind == "sword":
        s.put(blob([(-1.1, -1.6), (-1.0, -9.6), (0, -12.0), (1.0, -9.6), (1.1, -1.6)]), STEEL * 1.25, r=0.9, lift=6, **how)
        s.put(s.line(*at(0, -2.2), *at(0, -9.4), 0.15), STEEL * 0.8, r=0.2, lift=6.6, melt=0.4, dim=dim)
        s.put(s.line(*at(-2.3, -1.5), *at(2.3, -1.5), 0.65), GOLD, r=0.6, lift=7, dim=dim)
        s.put(s.line(*at(0, -1), *at(0, 2.0), 0.6), rgb("5a3420"), r=0.5, lift=6, dim=dim)
        s.put(s.circle(*at(0, 2.5), 0.8), GOLD, r=0.7, lift=7, dim=dim)
    elif kind == "mace":
        s.put(s.line(*at(0, 3.5), *at(0, -8.0), 0.7), rgb("7a4a2a"), r=0.6, lift=6, **how)
        for a in (-1, 1):
            s.put(blob([(a * 1.4, -8.0), (a * 3.6, -9.6), (a * 1.4, -11.2)]), GOLD, r=0.6, lift=6.6, dim=dim)
        s.put(blob([(-1.6, -7.4), (-2.2, -9.6), (-1.4, -11.8), (0, -13.6), (1.4, -11.8), (2.2, -9.6), (1.6, -7.4)]), STEEL * 1.15, r=1.8, lift=7, **how)
        s.put(s.line(*at(-1.6, -7.6), *at(1.6, -7.6), 0.55), GOLD, r=0.5, lift=8, dim=dim)
    elif kind == "bow":  # the string is drawn back to (-draw, 0)
        way = curve([(-3.2, -9.0), (-0.8, -7.2), (0.5, -3.4), (0.3, 0), (0.5, 3.4), (-0.8, 7.2), (-3.2, 9.0), (-0.9, 7.1), (0.3, 3.4), (0.1, 0), (0.3, -3.4), (-0.9, -7.1)])
        s.put(s.poly([at(*p) for p in way]) - 0.5, rgb("9a6434"), r=0.6, lift=6, **how)


def wall_shield(s, x, y, ang, look, lift=7.0):
    """As high as a grown elf. A golden tree on it, spikes at the rim."""
    at = local(x, y, ang)
    blob = lambda pts: s.blob([at(*p) for p in pts])
    for a, b in ((-3.2, -10.6), (3.2, -10.6), (0, -12.0)):
        s.put(blob([(a - 0.9, b + 1.2), (a, b - 2.2), (a + 0.9, b + 1.2)]), STEEL * 1.2, r=0.7, lift=lift - 0.4)
    whole = blob([(-4.6, -9.8), (-2.4, -11.0), (0, -11.4), (2.4, -11.0), (4.6, -9.8), (5.0, 0), (4.6, 9.4), (2.4, 10.8), (0, 11.4), (-2.4, 10.8), (-4.6, 9.4), (-5.0, 0)])
    s.put(whole, GOLD, r=1.1, lift=lift, shadow=1.0)
    s.put(whole + 1.15, look["cloth"] * 0.92, r=4.2, lift=lift + 0.3, melt=0.25)
    for a, b, r in [((0, 7.6), (0, -1.0), 0.75), ((0, 3.4), (-2.3, 0.6), 0.5), ((0, 2.4), (2.3, -0.4), 0.5), ((0, -0.4), (-2.1, -3.6), 0.5), ((0, -0.8), (2.0, -4.4), 0.5), ((0, -1.0), (0, -6.2), 0.55)]:
        s.put(s.line(*at(*a), *at(*b), r, r * 0.7), GOLD * 1.05, r=0.6, lift=lift + 1.6, shadow=0.2)
    for a, b in [(-2.4, 0.2), (2.5, -0.8), (-2.2, -4.0), (2.1, -4.8), (0, -7.0)]:
        s.put(s.circle(*at(a, b), 0.95), rgb("fff0b8"), r=0.8, lift=lift + 2.0, shadow=0.2)
    for a in (-1, 1):
        for b in (-8.6, 0, 8.4):
            s.put(s.circle(*at(a * (4.2 if b == 0 else 3.7), b), 0.55), rgb("fff0c0"), r=0.5, lift=lift + 1.4)


def shield(s, kind, x, y, look):
    if kind == "wall":
        wall_shield(s, x + 2.0, y + 1.6, 0.03, look)
        return
    if kind == "leaf":
        pts, col = [(-3.8, -4.6), (0, -6.2), (3.8, -4.6), (3.6, 1.6), (0, 6.6), (-3.6, 1.6)], rgb("4f8a5a")
    else:
        pts, col = [(-4.2, -7.6), (0, -8.8), (4.2, -7.6), (4.3, 0), (4.0, 7.8), (0, 9.0), (-4.0, 7.8), (-4.3, 0)], look["cloth"] * 0.9
    whole = s.blob([(x + a, y + b) for a, b in pts])
    s.put(whole, look.get("plate", GOLD) if kind == "tower" else GOLD, r=1.0, lift=7, shadow=0.9)
    s.put(whole + 0.95, col, r=3.4, lift=7.2, melt=0.25)
    k = 1.0 if kind == "leaf" else 1.25
    s.put(s.blob([(x, y - 3.6 * k), (x + 1.7 * k, y), (x, y + 3.6 * k), (x - 1.7 * k, y)]), rgb("f0ead0") if kind == "leaf" else GOLD, r=1.2, lift=9, shadow=0.3)


def headgear(s, kind, h, look):
    hs = lambda pts: s.blob([h(*p) for p in pts])
    if kind == "cap":
        s.put(hs([(-3.4, -1.4), (-3.0, -3.6), (-0.4, -4.8), (2.6, -3.8), (5.2, -1.9), (2.8, -2.0), (0, -1.8)]), look["dark"] * 1.3, r=1.8, lift=8, shadow=0.5)
        s.put(hs([(-1.6, -3.0), (-5.0, -6.2), (-7.0, -5.8), (-4.4, -3.6), (-2.2, -2.2)]), rgb("d8503c"), r=0.8, lift=9, shadow=0.3)
    elif kind == "band":
        flap = look.get("flap", 0.0)
        s.put(hs([(-2.6, -2.2), (-6.0, -3.4 + flap), (-9.2, -2.2 - flap), (-8.6, -0.6 - flap), (-5.6, -1.6 + flap), (-2.6, -0.8)]), rgb("e0b040"), r=0.7, lift=6, shadow=0.3)
        s.put(hs([(-3.0, -2.6), (0.4, -3.3), (3.1, -2.6), (3.1, -1.4), (0.4, -2.0), (-3.0, -1.2)]), rgb("f0c04a"), r=0.7, lift=8.4, shadow=0.3)
    elif kind == "helmet":
        s.put(hs([(-3.4, -0.6), (-3.3, -3.0), (-1.2, -5.0), (1.6, -4.8), (3.4, -2.6), (3.2, -1.4), (0.6, -2.0), (-1.4, -1.2)]), STEEL * 1.05, r=2.4, lift=8, shadow=0.5)
        s.put(hs([(-1.0, -3.4), (-3.4, -6.0), (-7.0, -7.4), (-5.0, -4.6), (-2.6, -2.0)]), GOLD, r=0.8, lift=9, shadow=0.4)
        s.put(hs([(0.6, -4.8), (1.6, -6.4), (2.4, -4.4), (3.2, -2.0), (2.4, -2.2)]), GOLD, r=0.6, lift=9.4)
    elif kind == "hood":
        for d in (0.0, 2.0):  # antlers
            for a, b in [((-0.8 + d, -3.6), (-2.6 + d * 1.9, -7.2)), ((-1.8 + d * 1.5, -5.6), (-4.2 + d * 2.4, -6.4)), ((-2.6 + d * 1.9, -7.2), (-2.0 + d * 1.7, -9.0))]:
                s.put(s.line(*h(*a), *h(*b), 0.5, 0.36), rgb("d0b080"), r=0.5, lift=6)
        s.put(hs([(-2.0, 3.6), (-4.6, 3.2), (-4.8, -1.6), (-2.8, -4.6), (0.6, -5.2), (3.4, -3.2), (3.4, -1.8), (0.8, -2.8), (-1.2, -1.0), (-1.4, 1.6)]), look["cape"] * 1.15, r=1.8, lift=8, shadow=0.6)
        s.put(hs([(-1.8, -3.6), (0.2, -5.6), (1.0, -3.2), (-0.4, -2.4)]), rgb("8abf54"), r=0.7, lift=9, shadow=0.3)
    elif kind == "thorns":
        for a, b in [((-2.8, -2.4), (-5.6, -6.6)), ((-1.4, -3.4), (-2.4, -8.6)), ((0.4, -3.6), (1.0, -8.0)), ((2.0, -3.0), (4.4, -6.0))]:
            s.put(s.line(*h(*a), *h(*b), 0.8, 0.25), rgb("4c3040"), r=0.6, lift=8.4, shadow=0.3)
        s.put(hs([(-3.4, -1.6), (-1.6, -3.8), (0.6, -4.2), (3.2, -2.8), (3.3, -1.7), (0.8, -2.8), (-1.4, -2.4), (-3.0, -0.6)]), rgb("5c3c4c"), r=0.8, lift=9, shadow=0.5)
        for x, y in ((-1.8, -3.0), (0.6, -3.5), (2.6, -2.5)):
            s.put(s.circle(*h(x, y), 0.6), rgb("ea6cff"), r=0.5, lift=10, glow=0.35)
    elif kind in ("visor", "crest"):
        metal = look["plate"]
        s.put(hs([(-0.4, -4.4), (-3.4, -6.8), (-6.4, -5.6), (-7.0, -1.4), (-5.6, 1.4), (-4.4, -1.6), (-2.6, -3.4)]), look["cloth"] * 1.15, r=1.3, lift=7, shadow=0.4)
        s.put(hs([(-3.7, 2.6), (-3.9, -1.6), (-2.2, -4.6), (1.0, -5.0), (3.5, -2.8), (4.4, 0.4), (3.0, 3.4), (-0.4, 3.8)]), metal * 1.05, r=3.2, lift=8, shadow=0.6)
        s.put(hs([(0.6, -1.4), (4.2, -1.0), (4.4, -0.1), (0.8, -0.4)]), rgb("1c1420"), r=0.5, lift=9, full=-0.4)
        for k in range(3):
            s.put(s.line(*h(1.9 + k * 0.7, 1.0), *h(1.8 + k * 0.6, 2.3), 0.18), rgb("1c1420"), r=0.3, lift=9.6, full=0.1)
        s.put(hs([(-0.4, -4.9), (1.2, -5.2), (1.9, -3.0), (1.2, -1.4), (0.3, -3.0)]), GOLD, r=0.6, lift=10, melt=0.3)
    elif kind == "wings":
        for back, dim in (((-1.2, 0.0), 0.7), ((0.0, 0.0), 1.0)):
            s.put(hs([(a + back[0], b) for a, b in [(-0.8, -2.0), (-3.0, -4.6), (-7.6, -9.6), (-6.4, -5.4), (-6.8, -5.0), (-5.0, -2.8), (-2.4, -0.4)]]), GOLD * 1.05, r=0.9, lift=7 + dim * 3, shadow=0.4, dim=dim)
        s.put(hs([(-3.7, 2.8), (-3.9, -1.6), (-2.2, -4.6), (1.0, -5.2), (3.5, -2.8), (4.4, 0.4), (3.2, 4.2), (-0.4, 4.2)]), look["plate"], r=3.2, lift=8, shadow=0.6)
        s.put(hs([(0.4, -1.5), (4.2, -1.0), (4.4, -0.1), (0.8, -0.5)]), rgb("122a34"), r=0.5, lift=9, full=-0.4)
        s.put(s.circle(*h(2.6, -0.8), 0.42), rgb("8ff4ff"), r=0.3, lift=9.6, glow=0.6)
        s.put(hs([(-0.2, -5.0), (1.4, -5.4), (2.4, -2.8), (3.0, 2.8), (2.2, 3.0), (1.2, -1.6)]), GOLD, r=0.6, lift=9.4, melt=0.3)
        s.put(hs([(-0.6, -4.6), (0.0, -6.8), (1.0, -5.0)]), GOLD, r=0.5, lift=10)
    elif kind == "kettle":
        s.put(hs([(-3.4, -1.8), (-2.8, -4.2), (0.3, -5.6), (3.4, -4.0), (4.0, -1.8), (0.4, -2.4)]), STEEL, r=2.8, lift=8, shadow=0.4)
        s.put(hs([(-5.4, -0.7), (-3.4, -2.4), (0.4, -3.0), (4.2, -2.4), (6.2, -0.8), (3.6, -1.1), (0.4, -1.7), (-3.0, -1.0)]), STEEL * 0.86, r=0.9, lift=9, shadow=0.6)


def slim(pose, kind, scale=12):
    """Elf or human in one piece."""
    look = dict(FOLK[kind], flap=pose.get("flap", 0.0))
    human, wide = look.get("human", False), look.get("bulk", 1.0)
    s = Cast(TALL_W, TALL_H, TX, TY, scale)
    hip, chest, head = (np.array(pose[n], float) for n in ("hip", "chest", "head"))
    cloth, dark, blow = look["cloth"], look["dark"], pose.get("blow", 0.0)
    skin = SKIN if human else ELF_SKIN
    held = pose.get("tool")
    if not held and look.get("shield") == "wall":  # climbs: it hangs from the belt and leaves the back bare
        wall_shield(s, *(hip + (-5.6, 2.6)), 0.98, look, -2)
    if "cape" in look:
        s.put(s.blob([chest + (1.4, -1.6), chest + (-2.6, -1.4), chest + (-4.2, 2.6), hip + (-5.4 - blow, 1.6), hip + (-7.0 - blow * 2, 6.4), hip + (-3.4 - blow, 7.2), hip + (0.4, 5.6), chest + (2.4, 3)]), look["cape"], r=3.2, lift=0)
        for d in (0.0, 1.9):
            s.put(s.line(*(chest + (-2.2 + d * 0.5, 2)), *(hip + (-5.0 - blow * 1.6 + d, 6.0)), 0.2, 0.4), look["cape"] * 0.62, r=0.5, melt=0.8, lift=1)
    arm = 3.7 if not human else 3.5
    if pose.get("far") is not None:
        if held and look.get("pair"):
            weapon(s, "blade", *pose["far"], pose["tool2"], 0.75)
        limb(s, chest + (1.5 * wide, -0.5), pose["far"], 1.25 * wide, 1.1 * wide, 0.9, pose.get("fbend", 1), cloth, arm, arm, dim=0.68)
        s.put(s.circle(*pose["far"], 1.15 if not human else 1.35), skin, r=1.0, lift=3, dim=0.85)
    for side, dim, off in (("lfar", 0.62, 0.8), ("lnear", 1.0, -0.8)):
        fx, fy, tip = pose[side]
        knee = limb(s, hip + (off * wide, 0), (fx - 0.1 + 3.0 * np.sin(tip), fy - 3.0), 1.6 * wide, 1.35 * wide, 1.05 * wide, -1, dark * 1.1, 4.0, 4.0, dim=dim, lift=0.5, melt=0.4)
        c, n = np.cos(tip), np.sin(tip)
        pts = [(-1.4, 0), (-1.5, -2.6), (-1.6, -4.9), (1.5, -5.0), (1.2, -2.6), (3.0, -1.5), (4.3, -0.5), (3.2, 0.05)]
        s.put(s.blob([(fx + a * min(wide, 1.2) * c - b * n, fy + a * n + b * c) for a, b in pts]), look["plate"] * 0.9 if wide > 1.1 and not human else rgb("6e4a2c"), r=1.5, lift=0.9, dim=dim, melt=0.3, shadow=0.4)
    # tunic, narrow at the waist
    mid, low = chest * 0.45 + hip * 0.55, 6.6 if look.get("robe") else (4.0 if human else 3.2)
    side = lambda p, x, y: p + np.array([x * wide, y])
    s.put(s.blob([side(chest, -2.3, -1.5), side(chest, 0.3, -2.1), side(chest, 2.5, -1.3), side(chest, 3.0, 1.4), side(mid, 2.4, 0.6), side(hip, 3.4, 1.4), side(hip, 3.9 - blow * 0.3, low), side(hip, 0.2 - blow * 0.6, low + 0.7), side(hip, -3.8 - blow, low), side(hip, -3.1, 1.2), side(mid, -2.1, 0.6), side(chest, -2.8, 1.4)]),
          cloth, r=3.2 * wide, lift=2, melt=0.35, shadow=0.9)
    for x in (-1.9, 0.6, 2.4):
        s.put(s.line(*side(hip, x * 0.8, 0.8), *side(hip, x * 1.3 - blow * 0.6, low - 0.3), 0.18, 0.36), cloth * 0.62, r=0.5, melt=0.8, lift=3)
    if "plate" in look:
        s.put(s.blob([side(chest, -2.2, -1.2), side(chest, 2.4, -1.1), side(chest, 3.2, 1.2), side(mid, 2.3, 0.2), side(mid, -2.0, 0.2), side(chest, -2.7, 1.2)]), look["plate"], r=2.8, lift=3.4, shadow=0.5)
        s.put(s.line(*side(chest, 0.9, -0.8), *side(mid, 0.7, -0.2), 0.16), look["plate"] * 0.6, r=0.3, melt=0.5, lift=4.6)
    s.put(s.blob([side(mid, -2.5, 0.2), side(mid, 0, 0.7), side(mid, 2.7, 0.2), side(mid, 2.8, 1.4), side(mid, 0, 1.9), side(mid, -2.6, 1.4)]), rgb("6a3f26"), r=0.8, lift=5, shadow=0.4, melt=0.2)
    s.put(s.circle(*side(mid, 0.9, 1.2), 0.85), GOLD, r=0.7, lift=6, shadow=0.2)
    # head
    t = pose.get("tilt", 0.0)
    big = 1.12 if not human else 1.22
    def h(x, y):
        return tuple(head + big * np.array([x * np.cos(t) - y * np.sin(t), x * np.sin(t) + y * np.cos(t)]))
    hs = lambda pts: s.blob([h(*p) for p in pts])
    s.put(s.line(*(chest + (0.4, -1.2)), *h(0, 2), 1.1), skin * 0.86, r=1.1, lift=3)
    closed = look["head"] in ("visor", "crest", "wings")
    if human:
        s.put(hs([(-3.1, 1.8), (-3.4, -1.4), (-1.6, -3.4), (1.2, -3.4), (2.6, -1.6), (1.4, 2.4), (-1.0, 3.2)]), look["hair"], r=2.4, lift=4, shadow=0.5)
        s.put(hs([(-1.2, 1.4), (-1.0, -1.8), (1.0, -2.6), (2.9, -1.8), (3.3, 0.2), (2.6, 2.2), (0.4, 2.6)]), skin, r=2.6, lift=5, melt=0.3)
        s.put(hs([(-1.6, 0.4), (-0.6, 1.0), (0.8, 1.2), (2.6, 0.9), (3.6, 1.6), (3.2, 3.6), (1.6, 4.8), (-0.4, 4.0), (-1.8, 2.2)]), look["hair"], r=1.8, lift=6.4, melt=0.3, shadow=0.4)
        s.put(hs([(2.4, 0.4), (2.6, -0.8), (3.8, -0.5), (4.4, 0.4), (3.6, 1.0)]), rgb("e08a68"), r=1.0, lift=7.6, shadow=0.3)
        s.put(s.ellipse(*h(1.9, -0.7), 0.62, 0.6), rgb("fff4e4"), r=0.6, lift=6, melt=0.15, full=0.3)
        s.put(s.circle(*h(2.15, -0.65), 0.4), rgb("2a1a20"), r=0.3, lift=6, melt=0.12, full=0.2)
    else:
        f = blow * 0.8
        s.put(hs([(1.0, -3.2), (-1.6, -3.4), (-3.4, -1.4), (-3.6 - f * 0.4, 2.4), (-4.8 - f, 6.4), (-3.2 - f, 8.0), (-1.4 - f * 0.5, 5.6), (-0.6, 2.4)]), look["hair"], r=2.2, lift=5, shadow=0.7)
        for x in (-2.6, -1.8):
            s.put(s.line(*h(x, -0.6), *h(x * 1.5 - f, 6.0), 0.3, 0.14), look["hair"] * 0.68, r=0.4, melt=0.6, lift=6.6)
        if not closed:
            s.put(hs([(-1.3, 0.6), (-1.0, -2.0), (0.8, -2.8), (2.6, -1.9), (2.9, 0.0), (2.3, 1.9), (1.2, 3.0), (-0.4, 2.0)]), skin, r=2.3, lift=6, melt=0.25)
            s.put(hs([(2.5, -0.6), (3.7, 0.7), (2.6, 1.0)]), skin, r=0.7, lift=7.2, melt=0.3)
            s.put(s.ellipse(*h(1.75, -0.45), 0.62, 0.55), rgb("fff8ec"), r=0.6, lift=7, melt=0.12, full=0.3)
            s.put(s.circle(*h(2.0, -0.4), 0.4), rgb("2f6a4a"), r=0.3, lift=7, melt=0.12, full=0.2)
            s.put(s.line(*h(0.9, -1.5), *h(2.6, -1.2), 0.22), look["hair"] * 0.55, r=0.3, lift=7.4, melt=0.15)
            s.put(s.line(*h(1.5, 1.7), *h(2.3, 1.5), 0.16), skin * 0.5, r=0.2, lift=7, melt=0.2, full=0.2)
            s.put(hs([(1.8, -2.0), (0.6, -3.4), (-1.6, -3.2), (-2.4, -1.2), (-1.0, 0.0), (-0.4, -1.4)]), look["hair"] * 1.05, r=1.1, lift=7, shadow=0.3)
        headgear(s, look["head"], h, look) if closed else None
        if not closed:  # the ear lies over the hair
            s.put(hs([(0.2, 0.8), (-0.2, -0.6), (-2.6, -2.0), (-5.4, -3.4), (-3.4, -0.6), (-1.2, 1.1)]), skin * 0.97, r=0.9, lift=8.6, melt=0.2, shadow=0.4)
    if not closed:
        headgear(s, look["head"], h, look)
    if held and "shield" in look:
        shield(s, look["shield"], *(chest + (5.0, 3.4) + np.array(pose.get("guard", (0, 0)))), look)
    if held:
        weapon(s, look["weapon"], *held)
        if look["weapon"] == "bow":
            at = local(*held)
            pull = pose["near"]
            for end in (-9.0, 9.0):
                s.put(s.line(*at(-3.2, end), *pull, 0.16), rgb("f0e4c8"), r=0.3, lift=7)
            s.put(s.line(*pull, *at(4.4, 0), 0.3), rgb("d8c08a"), r=0.3, lift=8)
            s.put(s.blob([at(4.0, -0.9), at(6.4, 0), at(4.0, 0.9)]), STEEL * 1.2, r=0.5, lift=8)
    # near arm
    root = chest + (-1.1 * wide, -0.5)
    e = limb(s, root, pose["near"], 1.4 * wide, 1.2 * wide, 1.0, pose.get("nbend", 1), cloth * 1.05, arm, arm, lift=7, melt=0.35, shadow=0.8)
    a = np.array(pose["near"], float)
    u = (a - e) / max(np.hypot(*(a - e)), 0.1)
    s.put(s.line(*(a - u * 2.6), *(a - u * 1.2), 1.15 * min(wide, 1.2)), look.get("plate", rgb("7a5230")), r=1.0, lift=8, shadow=0.3)
    s.put(s.circle(*a, 1.2 if not human else 1.45), skin, r=1.1, lift=9, shadow=0.3)
    if "plate" in look:
        s.put(s.blob([root + (-1.9, 1.5), root + (-1.8, -1.2), root + (0.2, -2.1), root + (2.0, -0.8), root + (1.9, 1.5), root + (0, 1.0)]), look["plate"] * 1.08, r=1.7, lift=9.5, shadow=0.5)
    return s


def slim_poses(kind):
    """8 steps, 6 pictures of a blow, 4 of climbing. The archer: 5 ways to aim, upwards to downwards."""
    look = FOLK[kind]
    human = look.get("human", False)
    hy, cy, ny = (-7.9, -14.4, -20.0) if human else (-8.4, -15.6, -22.0)
    out = []
    if kind == "archer":
        for ang in ARCHER_AIM:
            d = np.array([np.cos(ang), np.sin(ang)])
            chest = np.array([0.0, cy])
            out.append({"hip": (0, hy), "chest": chest, "head": (0.6, ny), "tilt": ang * 0.4, "lfar": (2.4, 0, 0), "lnear": (-2.0, 0, 0),
                        "far": chest + (0.6, -0.8) + d * 6.6, "fbend": 1, "near": chest + (0.4, -0.8) + d * 0.6, "nbend": 1, "tool": (*(chest + (0.6, -0.8) + d * 6.6), ang)})
        return out
    for k in range(8):
        p = k / 8 * 2 * np.pi
        def foot(q):
            up = max(np.sin(q), 0.0)
            return (-np.cos(q) * 4.2, -up * 2.4, 0.6 * np.sin(q) * (1 if np.cos(q) > 0 else -0.6))
        bob = 0.5 * np.cos(2 * p)
        swing = np.cos(p)
        near = (5.6 + 0.6 * swing, cy + 4.4 + bob)
        if look.get("pair"):
            near = (2.6 + 3.0 * swing, cy + 5.2 + bob)
        if look["weapon"] == "mace":  # carried low behind the shield
            near = (-3.0 + 1.2 * swing, cy + 6.4 + bob)
        out.append({"hip": (0, hy + bob * 0.6), "chest": (1.2, cy + bob * 0.8), "head": (2.2, ny + bob), "tilt": 0.05, "lnear": foot(p), "lfar": foot(p + np.pi), "blow": 1.2 + 0.7 * np.sin(2 * p), "flap": 0.6 * np.sin(2 * p),
                    "near": near, "nbend": 1, "far": (3.2 - 3.0 * swing, cy + 5.2 + bob), "fbend": 1,
                    "tool": (*near, {"sword": 0.65, "blade": 1.0, "mace": -0.75}.get(look["weapon"], 0.12) + 0.05 * swing), "tool2": 0.9})
    thrust = [(-0.4, (1.6, 3.2), 1.05), (-1.0, (-0.2, 2.6), 1.30), (0.8, (5.0, 2.4), 1.46), (1.8, (7.0, 2.2), 1.50), (1.4, (6.0, 2.6), 1.46), (0.4, (3.4, 3.2), 1.25)]
    slash = [(-0.4, (3.0, 0.6), 0.10), (-1.2, (0.6, -3.0), -0.70), (-0.4, (3.2, -2.6), 0.20), (1.6, (6.6, 1.0), 1.25), (2.0, (6.6, 3.4), 1.85), (0.8, (4.8, 3.0), 0.95)]
    beat = [(0.0, (4.6, 2.6), 0.10), (-0.6, (4.2, 0.6), -0.10), (-0.6, (4.4, 0.2), -0.05), (0.6, (5.4, 2.0), 0.35), (1.0, (5.8, 3.2), 0.50), (0.4, (5.0, 3.0), 0.25)]
    for k, (lean, g, ang) in enumerate({"spear": thrust, "staff": beat, "root": beat}.get(look["weapon"], slash)):
        o = {"spear": thrust}.get(look["weapon"], slash)[(k + 3) % 6]
        near = (g[0] + lean * 0.3, cy + g[1])
        out.append({"hip": (lean * 0.3, hy + 0.3), "chest": (0.8 + lean, cy + 0.3), "head": (1.6 + lean * 1.3, ny + 0.4), "tilt": lean * 0.06, "lfar": (3.6, 0, 0), "lnear": (-3.2, 0, 0), "blow": 0.4 - lean * 0.4, "flap": lean * 0.3,
                    "near": near, "nbend": 1, "far": (o[1][0], cy + o[1][1]) if look.get("pair") else (4.6 + lean, cy + 4.6), "fbend": 1, "tool": (*near, ang), "tool2": o[2], "guard": (0.4 if lean < 0 else -0.6, 0)})
    if not human:
        for k in range(4):
            c = np.cos(k * np.pi / 2)
            out.append({"hip": (-0.6, hy - 0.2), "chest": (0.2, cy - 0.3), "head": (1.0, ny - 0.3), "tilt": -0.14, "blow": 0.2, "lnear": (1.6, -2.0 - 2.0 * c, -0.3), "lfar": (2.2, -2.0 + 2.0 * c, -0.3),
                        "near": (5.2, cy - 3.4 + 2.8 * c), "nbend": 1, "far": (5.8, cy - 3.4 - 2.8 * c), "fbend": 1, "tool": None})
    return out


# --- the eagle and its rider

PLUME, PLUME_D, CREAM = rgb("b0662c"), rgb("6c3a20"), rgb("fff0d4")


def wing(s, root, up, dim, lift, long=1.0):
    """up: angle of the arm above the level."""
    root = np.array(root, float)
    arm = np.array([-0.50 * np.cos(up) - 0.12, -np.sin(up)]) * 17.0 * (0.4 + 0.6 * long)
    for row, (reach, wide, col) in enumerate(((10.0, 1.7, PLUME_D), (6.4, 1.6, PLUME), (3.4, 1.5, rgb("e09a4c")))):
        for j in range(8):
            u = 0.12 + 0.88 * j / 7
            way = np.array([-0.82 - 0.1 * u, 0.62 - 0.75 * u * np.clip(up, -0.4, 1.0)])
            end = root + arm * u + way / np.hypot(*way) * reach * long * (1.0 - 0.25 * abs(u - 0.6))
            s.put(s.line(*(root + arm * u), *end, wide, wide * 0.5), CREAM * 0.95 if row == 0 and j > 5 else col, r=1.2, lift=lift + row * 0.7, dim=dim, melt=0.2, shadow=0.35)
    s.put(s.line(*root, *(root + arm), 1.9, 0.9), PLUME * 1.1, r=1.5, lift=lift + 2.6, dim=dim, shadow=0.3)


def rider(k):
    """8 beats of the wings, 6 pictures of a fight on the ground, 4 of a rest there."""
    s = Cast(TALL_W, TALL_H, TX, TY, 12)
    peck, near, far = 0.0, 0.0, 0.0
    if k < 8:
        p = k / 8 * 2 * np.pi
        b = np.array([0.0, -13.0 + 1.3 * np.cos(p)])
        near = far = 0.25 + 0.95 * np.sin(p)
    elif k < 14:
        q = (k - 8) / 6 * 2 * np.pi
        b, peck = np.array([0.6 * np.sin(q), -10.5]), 0.5 - 0.5 * np.cos(q)
        near = far = 0.75 + 0.35 * np.sin(q)
    else:
        q = (k - 14) / 4 * 2 * np.pi
        b = np.array([0.0, -10.5 + 0.3 * np.sin(q)])
        near = far = -0.30 + 0.06 * np.sin(q)
    at = lambda x, y: tuple(b + (x, y))
    blob = lambda pts: s.blob([at(*q) for q in pts])
    fold = 1.0 if k < 14 else 0.62
    wing(s, at(4.6, -3.6), far + 0.12, 0.6, 0, fold)
    for j in range(4):
        s.put(s.line(*at(-6, 0.4), *at(-15.0 + abs(j - 1.5) * 1.2, 0.2 + j * 1.5), 1.5, 1.0), CREAM * 0.95 if j % 2 else PLUME_D, r=1.1, lift=1, shadow=0.4)
    for x, dim in ((2.8, 0.7), (-0.6, 1.0)):  # talons
        foot = (at(x, 0)[0] + 1.0, -0.6) if k >= 8 else at(x - 3.0, 7.4)
        s.put(s.line(*at(x, 2.6), *foot, 1.5, 0.8), rgb("e8b038"), r=1.0, lift=1, dim=dim)
        for a in (-1.6, 1.2, 2.8):
            s.put(s.line(*foot, foot[0] + a, foot[1] + (0.6 if k >= 8 else 1.6), 0.55, 0.3), rgb("d89c2c"), r=0.5, lift=2, dim=dim)
    s.put(blob([(-8.4, 0.2), (-4, -3.6), (2, -4.8), (7.4, -4.6), (9.4, -0.8), (6.0, 3.6), (0, 4.6), (-5.6, 3.0)]), PLUME, r=4.4, lift=2, shadow=0.7)
    for x, y in ((6.6, 0.4), (4.4, 2.2), (2.0, 3.0), (6.4, -1.8), (4.0, 0.0)):
        s.put(s.line(*at(x, y - 0.8), *at(x - 1.8, y + 0.6), 0.6, 0.3), rgb("e8b070"), r=0.5, melt=0.6, lift=6)
    n = np.array([1.5, 4.6]) * peck
    head = lambda pts: s.blob([at(x + n[0] * w, y + n[1] * w) for x, y, w in pts])
    s.put(head([(4.6, -3.0, 0), (7.0, -7.6, 0.6), (10.0, -10.4, 1), (13.2, -10.0, 1), (14.0, -7.4, 1), (11.6, -4.6, 0.8), (9.6, -0.4, 0.1), (6.4, 0.2, 0)]), CREAM, r=2.8, lift=5, shadow=0.6)
    s.put(head([(12.6, -9.2, 1), (15.4, -9.0, 1), (17.4, -7.0, 1), (17.0, -4.8, 1), (15.8, -6.2, 1), (12.8, -6.6, 1)]), rgb("f4b428"), r=1.2, lift=7, shadow=0.4)
    s.put(s.circle(*at(12.0 + n[0], -8.6 + n[1]), 0.75), rgb("2a1a20"), r=0.4, lift=8, melt=0.12, full=0.2)
    s.put(s.line(*at(10.6 + n[0], -9.9 + n[1]), *at(13.2 + n[0], -9.2 + n[1]), 0.4), PLUME_D, r=0.3, lift=9)
    # the rider, in white and sky blue
    hip, chest = np.array(at(-0.6, -5.4)), np.array(at(0.4, -11.4))
    top = chest + (1.0, -5.0)
    sky, white = rgb("3c8ee0"), rgb("f0f4fa")
    s.put(s.blob([chest + (0.6, -1.2), chest + (-1.8, -1.2), chest + (-6.6, 3.0), chest + (-10.0, 5.6), chest + (-6.6, 6.8), hip + (-1.6, 0.6), chest + (1.0, 3.0)]), sky, r=2.4, lift=5, shadow=0.5)
    s.put(s.blob([chest + (-2.0, -1.4), chest + (1.9, -1.4), chest + (2.4, 1.2), hip + (2.2, 0.8), hip + (-2.4, 0.8), chest + (-2.2, 1.4)]), white, r=2.4, lift=7, shadow=0.6)
    s.put(s.line(*(hip + (-1.9, -0.8)), *(hip + (2.0, -0.8)), 0.6), GOLD, r=0.5, lift=9)
    limb(s, hip + (0.4, 0.4), hip + (3.4, 5.6), 1.6, 1.35, 1.1, -1, rgb("44546e"), 3.4, 3.4, lift=8, shadow=0.4)
    s.put(s.blob([hip + (2.6, 4.6), hip + (4.4, 4.6), hip + (6.8, 6.6), hip + (2.6, 6.8)]), rgb("6e4a2c"), r=0.9, lift=9)
    s.put(s.blob([top + (0.8, -2.8), top + (-2.2, -2.2), top + (-3.2, 0.8), top + (-3.6, 4.4), top + (-5.2, 8.0), top + (-2.2, 7.4), top + (-0.8, 3.2)]), rgb("b8442a"), r=1.4, lift=7, shadow=0.4)
    s.put(s.circle(*(top + (0.5, 0)), 2.35), ELF_SKIN, r=2.0, lift=8, shadow=0.4)
    s.put(s.blob([top + (-0.4, 0.4), top + (-1.4, -0.9), top + (-4.0, -2.4), top + (-2.2, 0.6)]), ELF_SKIN, r=0.7, lift=10)
    s.put(s.circle(*(top + (1.7, -0.2)), 0.42), rgb("20405a"), r=0.3, lift=10, melt=0.12, full=0.2)
    s.put(s.blob([top + (-2.0, -0.8), top + (-1.2, -2.8), top + (1.0, -3.2), top + (3.0, -1.4), top + (1.0, -1.7)]), STEEL * 1.2, r=1.0, lift=10, shadow=0.3)
    s.put(s.blob([top + (-0.4, -2.2), top + (-3.4, -5.4), top + (-1.6, -5.0), top + (0.6, -2.6)]), white, r=0.6, lift=11)
    hand_ = chest + (5.2, 3.0 + peck)
    weapon(s, "spear", *hand_, 1.25 + 0.25 * peck)
    limb(s, chest + (0.2, -0.4), hand_, 1.25, 1.1, 0.9, 1, sky, 3.3, 3.3, lift=9, shadow=0.5)
    s.put(s.circle(*hand_, 1.1), ELF_SKIN, r=0.9, lift=11)
    wing(s, at(2.0, -2.8), near, 1.0, 9) if k < 14 else wing(s, at(-1.8, -2.4), near, 1.0, 4, fold)
    return s


ARCHER_AIM = [-0.70, -0.45, -0.20, 0.05, 0.30]

# --- sheets: 8 pictures in a row

SHEETS = {"sprites/dwarf/body.png": ("dwarf", False), "sprites/dwarf/body_apron.png": ("dwarf", True)}
SHEETS.update({"sprites/%s/%s.png" % ("human" if FOLK[k].get("human") else "elf", k): ("slim", k) for k in FOLK})
SHEETS["sprites/elf/rider.png"] = ("rider", None)
ROWS = [("walk",), ("swing",), ("stand", "climb"), ("stir", "drink")]  # of the dwarves, each once per layer


def jobs(rel):
    kind, what = SHEETS[rel]
    if kind == "slim":
        return [(kind, what, None, k) for k in range(len(slim_poses(what)))]
    if kind == "rider":
        return [(kind, what, None, k) for k in range(18)]
    return [(kind, what, action, k) for row in ROWS for action in row for k in range(len(dwarf_poses()[action]))]


def paint_frame(job):
    """One picture, for dwarves all layers. They are cut out of the same painting, so that they fit seamlessly."""
    kind, what, action, k = job
    rng = np.random.default_rng(21)
    if kind == "slim":
        return [small(slim(slim_poses(what)[k], what).oil(rng, 0.36, rough=0.12), 2)]
    if kind == "rider":
        return [small(rider(k).oil(rng, 0.36, rough=0.12), 2)]
    s = dwarf(dwarf_poses()[action][k], what)
    pic = s.oil(rng, 0.36, rough=0.12)
    out = [small(pic, 2)]
    for name in LAYERS[1:5 if what else 4]:
        m = s.tags.get(name)
        out.append(small(np.dstack([pic[..., :3], pic[..., 3] * (smooth(0.15, 0.85, m) if m is not None else 0)]).astype(F), 2))
    return out


def sheet(rel, frames):
    rows = []
    for i in range(0, len(frames), 8):
        part = frames[i:i + 8]
        for n in range(len(part[0])):
            rows.append(np.concatenate([p[n] for p in part] + [np.zeros_like(part[0][n])] * (8 - len(part)), 1))
    return np.concatenate(rows, 0)


def write_marks(path):
    """Where hat and tool of a dwarf sit in every picture, for the game."""
    out = {"size": [WIDE, HIGH], "foot": [OX, OY], "actions": {}}
    p = dwarf_poses()
    for r, row in enumerate(ROWS):
        c = 0
        for action in row:
            out["actions"][action] = {"row": r, "col": c, "frames": [{"hat": [round(float(v), 3) for v in (*f["head"], f.get("tilt", 0.0))], "tool": [round(float(v), 3) for v in f["tool"]] if f["tool"] else None} for f in p[action]]}
            c += len(p[action])
    text = json.dumps(out, indent=1)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text + "\n")
