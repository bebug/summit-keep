"""Rooms hewn into the rock: back wall, the arch of stones in front of it, and the forge."""
import numpy as np

from cast import Cast, rgb
from paint import F, mix, smooth

WOOD, WOOD_D, IRON, STONE = rgb("a06a38"), rgb("6a4228"), rgb("7f8ea6"), rgb("8d8088")
BEHIND = 1.7  # rooms reach this far behind the stones of their arch


def opening(s, w, h, grow=0.0, foot=0.0):
    """The arch as seen from the front. w and h: the clear opening."""
    return s.arch(0, w + 2 * grow, h + grow, foot)


def back_wall(s, rng, w, h, col=None, floor=True):
    """Rough rock and a worn floor. Returns the outline of the room, which ends behind the arch."""
    base = rgb("4a3238") if col is None else np.asarray(col, F) * 0.85 + rgb("4a3238") * 0.3
    room = opening(s, w, h, BEHIND)
    s.put(room, base, r=9, full=-0.7)
    rows = max(2, round(h / 6.5))
    for j in range(rows):
        y = -4.5 - (h - 5) * j / max(rows - 1, 1)
        n = max(2, round(w / 9.5))
        for i in range(n + 1):
            x = (i - n / 2 + (0.5 if j % 2 else 0.0)) * w / n + rng.uniform(-1.2, 1.2)
            a, b = w / n * rng.uniform(0.44, 0.56), h / rows * rng.uniform(0.46, 0.58)
            o = rng.uniform(-0.15, 0.15, 8)
            pts = [(x + np.cos(t) * a * (1 + o[k]), y + rng.uniform(-0.3, 0.3) + np.sin(t) * b * (1 + o[-k])) for k, t in enumerate(np.arange(8) * np.pi / 4)]
            s.put(np.maximum(s.blob(pts), room), base * rng.uniform(1.04, 1.26) + 0.01, r=3, melt=1.6, lift=-1.5, full=0.5)
    if floor:
        m = w / 2 + 2
        pts = [(-m, 1)] + [(-m + 2 * m * k / 6, -1.6 + rng.uniform(-0.35, 0.35)) for k in range(7)] + [(m, 1)]
        s.put(np.maximum(s.blob(pts), room), base * 0.5 + rgb("6f5a58") * 0.6, r=2, melt=0.7, lift=1, shadow=1.5)
    return room


def arch_stones(rng, s, w, h):
    """Hewn stones around the opening, light grey: the game tints them like the rock.
    They cover the rim of the room and throw their shadow into it."""
    hole = opening(s, w, h, 0, 4)
    grey = rgb("cbc6c2")
    s.put(np.maximum(s.arch(0, w + 5.0, h + 2.4, 0), -hole), grey * 0.72, r=2)
    # middle line of the stones, from the left foot over the top to the right foot
    out, r = 1.45, min(w * 0.5, h * 0.55)
    a = np.pi + np.pi * np.linspace(0, 1, 200)
    way = np.array([(-w / 2 - out, y) for y in np.linspace(0, -(h - r), 60)] + [(np.cos(v) * (w / 2 + out), -(h - r) + np.sin(v) * (r + out)) for v in a[1:-1]] + [(w / 2 + out, y) for y in np.linspace(-(h - r), 0, 60)])
    far = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(way, axis=0).T))])
    n = int(far[-1] / 4.9) // 2 * 2 + 1
    step = far[-1] / n
    at = lambda d: np.array([np.interp(d, far, way[:, 0]), np.interp(d, far, way[:, 1])])
    for k in range(n):
        c, p0, p1 = at((k + 0.5) * step), at(k * step + 0.05), at((k + 1) * step - 0.05)
        t0, t1 = at((k + 0.12) * step) - p0, p1 - at((k + 0.88) * step)
        turn = abs(np.arctan2(t0[0] * t1[1] - t0[1] * t1[0], t0 @ t1))
        t = (p1 - p0) / np.hypot(*(p1 - p0))
        nx, ny = t[1], -t[0]  # outwards
        long = np.hypot(*(p1 - p0)) / 2 * rng.uniform(0.95, 1.03)
        deep = 1.75 * rng.uniform(0.9, 1.2) * (1.4 if k == n // 2 else 1)
        wide = turn * 1.6 / step * 1.0
        pts = []
        for u, v in [(-0.8, -1), (0.1, -1.03), (0.85, -1), (1, -0.6), (1.03, 0.6), (0.9, 1), (0, 1.08), (-0.85, 1), (-1.03, 0.55), (-1, -0.6)]:
            q, d = u * long * (1 + wide * v) + rng.uniform(-0.2, 0.2), v * deep + rng.uniform(-0.16, 0.16)
            pts.append((c[0] + t[0] * q + nx * d, c[1] + t[1] * q + ny * d))
        s.put(s.blob(pts), grey * rng.uniform(0.84, 1.06), r=1.25, melt=0.3, lift=1.2, shadow=0.6, full=0.85)
    pic = s.oil(rng, 0.5, rough=0.15)
    pic[..., 3] *= np.clip(hole * s.s + 0.5, 0, 1)
    # shadow on the room, deeper on the side of the light
    off = int(1.3 * s.s), int(1.0 * s.s)
    cast = np.pad(hole, ((off[0], 0), (off[1], 0)), mode="edge")[:s.h, :s.w]
    dark = np.where(hole < 0.3, np.maximum(smooth(-3.2, 0.6, cast) * 0.72, smooth(-1.6, 0.3, hole) * 0.6), 0)
    a = pic[..., 3]
    whole = a + dark * (1 - a)
    ink = rgb("120a12")
    pic[..., :3] = (pic[..., :3] * a[..., None] + ink * (dark * (1 - a))[..., None]) / np.maximum(whole, 1e-3)[..., None]
    pic[..., 3] = whole * np.clip(-s.y * s.s + 0.5, 0, 1)
    return pic


def forge(rng):
    s = Cast(56, 40, 28, 36, 8, 2)
    room = back_wall(s, rng, 41, 28)
    # hearth with its hood, one mass of masonry
    s.put(np.maximum(s.blob([(-19.6, -13), (-17, -17), (-14.8, -22), (-14.6, -34), (-6.4, -34), (-7.0, -22), (-4.6, -17), (-2.6, -13.6), (-6, -12.6), (-16, -12.4)]), room), STONE, r=4.5, melt=0.6, lift=2, shadow=2.4)
    s.put(s.blob([(-19.4, 0), (-19.8, -6), (-18.6, -9.6), (-11, -10.4), (-3.4, -9.6), (-2.2, -6), (-2.6, 0)]), STONE, r=4, melt=0.6, lift=3, shadow=2.6)
    for x, y, w in [(-16.8, -6.8, 4.6), (-11.4, -7.2, 5.0), (-5.6, -6.8, 4.4), (-17, -2.8, 3.8), (-5.0, -2.7, 4.2), (-14.8, -15.2, 4.6), (-8.6, -15.4, 5.0), (-11, -19.4, 4.6), (-10.6, -23.4, 4.4), (-10.4, -27.2, 4.2)]:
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
    return s.finish(rng, 0.76, rough=0.25)
