"""Rooms hewn into the rock: back wall, and the arch of stones in front of it. What stands in them comes from halls.py."""
import numpy as np

from cast import Cast, rgb
from paint import F, mix, smooth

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
