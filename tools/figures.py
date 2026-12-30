"""Dwarves, and the sheets of all figures. Every step is a whole painted body, nothing is put together from limbs.
x points to the right, feet at y = 0. Dwarves are split into layers that the game tints,
elves and humans (elves.py, humans.py) are finished with clothes and weapon."""
import json

import numpy as np

from cast import Cast, rgb, small
from paint import F, smooth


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

# --- sheets: 8 pictures in a row

SHEETS = {"sprites/dwarf/body.png": ("dwarf", False), "sprites/dwarf/body_apron.png": ("dwarf", True)}
SHEETS.update({"sprites/human/%s.png" % k: ("human", k) for k in ("guard", "archer")})
ELVES = ("scout", "warrior", "druid", "dancer", "ironclad", "captain", "bulwark", "rider", "witch", "king")
SHEETS.update({"sprites/elf/%s.png" % k: ("elf", k) for k in ELVES})  # built in three dimensions, see elves.py
ROWS = [("walk",), ("swing",), ("stand", "climb"), ("stir", "drink")]  # of the dwarves, each once per layer


def jobs(rel):
    kind, what = SHEETS[rel]
    if kind in ("elf", "human"):
        return [(kind, what, None, k) for k in range({"guard": 14, "archer": 5, "king": 32}.get(what, 18))]
    return [(kind, what, action, k) for row in ROWS for action in row for k in range(len(dwarf_poses()[action]))]


def paint_frame(job):
    """One picture, for dwarves all layers. They are cut out of the same painting, so that they fit seamlessly."""
    kind, what, action, k = job
    rng = np.random.default_rng(21)
    if kind == "elf":
        import elves  # needs the joints from here
        return [elves.paint_elf(what, k)]
    if kind == "human":
        import humans
        return [humans.paint_human(what, k)]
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
