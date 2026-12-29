"""Fir trees. Each one grows in three dimensions, trunk, whorls of branches, twigs and needles. The light
is worked out for every needle, then all of them are painted from back to front, one stroke each."""
import numpy as np

from cast import rgb, small
from paint import F, blur, mix, noise, smooth

SCALE, FINE = 8, 2  # pixels per game unit; painted this much larger
SUN = np.array([-0.56, 0.66, 0.50])  # x right, y up, z towards the eye
TILT = 0.24  # seen a little from above
VOXEL = 1.3
NEEDLES = [(0.0, rgb("14232c")), (0.22, rgb("1d3a38")), (0.45, rgb("2f5a3c")), (0.68, rgb("587f3e")), (0.86, rgb("93a44c")), (1.0, rgb("d2c96e"))]
SNOW = [(0.0, rgb("53679a")), (0.35, rgb("8ea5cf")), (0.65, rgb("cfdcf0")), (1.0, rgb("fffdf6"))]
BARK = [(0.0, rgb("231a22")), (0.4, rgb("4e3a34")), (0.75, rgb("8a6850")), (1.0, rgb("c49c74"))]
FOOT = 10.0  # the trunk goes on this far under the ground line

# height, radius of the crown, bare trunk, whorls, droop, how ragged, lean, cones
FIRS = {
    "fir_1": (88, 17.5, 0.10, 21, 0.9, 0.16, 0.6, 10),
    "fir_2": (78, 22.0, 0.07, 18, 1.2, 0.18, -0.8, 12),
    "fir_3": (62, 16.5, 0.08, 16, 1.0, 0.20, 1.2, 6),
    "fir_4": (70, 16.0, 0.20, 15, 1.5, 0.48, -2.6, 6),
    "fir_5": (42, 12.5, 0.05, 13, 0.7, 0.16, 0.3, 0),
    "fir_6": (23, 8.2, 0.05, 9, 0.4, 0.20, -0.3, 0),
}


def area(name):
    """Left, top, width and height in game units, as in Art.AREA. Room to sway at the sides."""
    h, r = FIRS[name][:2]
    half = int(np.ceil(r * 1.25 + 5))
    return -half, -(h + 4), half * 2, h + 4 + int(FOOT)


def ramp(stops, v):
    v = np.clip(v, 0, 1)
    at = [s[0] for s in stops]
    return np.stack([np.interp(v, at, [s[1][k] for s in stops]) for k in range(3)], -1)


class Strokes:
    """Everything that gets painted, as arrays."""

    def __init__(self):
        self.parts = []

    def add(self, a, b, width, kind, tint=0.0, up=None):
        a, b = np.atleast_2d(a), np.atleast_2d(b)
        n = len(a)
        self.parts.append((a, b, np.broadcast_to(width, n), np.full(n, kind), np.broadcast_to(tint, n)))

    def join(self):
        return [np.concatenate(p) for p in zip(*self.parts)]


def grow(rng, height, radius, bare, whorls, droop, ragged, lean, cones):
    out = Strokes()

    def axis(y):  # the trunk is never quite straight
        u = np.clip(np.asarray(y) / height, 0, 1)
        return np.stack([lean * np.sin(u * 2.6) + 0.35 * np.sin(u * 9 + lean), np.asarray(y, float), 0.0 * u], -1)

    thick = 0.5 + height * 0.018
    girth = lambda y: thick * np.clip(1 - np.asarray(y) / height, 0, 1) ** 0.8 + 0.14 + 0.35 * thick * np.exp(-np.maximum(y, 0) / 2.5)

    # the trunk, and bark in short strokes around it
    y = np.linspace(-FOOT, height * 0.97, int(height))
    out.add(axis(y[:-1]), axis(y[1:]) + [0, 0.4, 0], girth(y[:-1]) * 2.3, 1, -0.22)
    n = int(height * 40)
    y = rng.uniform(-FOOT, height * 0.97, n)
    phi = rng.uniform(-0.2, np.pi + 0.2, n)
    r = girth(y)[:, None]
    p = axis(y) + np.stack([np.cos(phi), 0 * phi, np.sin(phi)], -1) * r
    out.add(p, p + np.stack([rng.normal(0, 0.12, n), rng.uniform(0.7, 2.0, n), 0 * y], -1), rng.uniform(0.22, 0.5, n), 1, rng.normal(0, 0.10, n))

    crown = height * (1 - bare)
    turn = rng.uniform(0, 6.28)
    tips = []
    for w in range(whorls * 2):
        t = (w + rng.uniform(-0.3, 0.3)) / (whorls * 2 - 1)  # 0 at the top
        t = np.clip(t, 0.015, 1)
        y0 = height - 0.045 * height - 0.955 * crown * t ** 1.08
        reach = radius * min(t * 1.12 + 0.02, 1.0) ** 0.86 * (1 - 0.22 * smooth(0.86, 1.0, t))
        main = w % 2 == 0
        young = 0.45 + 0.55 * smooth(0.0, 0.16, t)  # everything is finer at the top
        count = rng.integers(6, 9) if main else rng.integers(4, 6)
        for _ in range(count):
            turn += 2.39996 + rng.normal(0, 0.25)
            long_ = reach * (1.0 if main else 0.72) * rng.uniform(1 - ragged * 1.6, 1 + ragged * 0.55)
            dead = ragged > 0.3 and t > 0.45 and rng.random() < 0.28 or t > 0.93 and rng.random() < 0.25
            long_ = max(long_ * (0.75 if dead else 1.0), 0.8)
            out_ = np.array([np.cos(turn), 0, np.sin(turn)])
            side = np.array([-out_[2], 0, out_[0]])
            pitch = mix(1.25, -0.22 * droop, smooth(0.0, 0.62, t) ** 0.7) + rng.normal(0, 0.07)
            sag = mix(0.15, 0.42 * droop, t)
            sway = rng.normal(0, 0.10)

            def on(u):
                u = np.asarray(u, float)[..., None]
                return axis(y0) + out_ * u * long_ + side * sway * long_ * u * u + np.array([0, 1, 0]) * long_ * (pitch * u - sag * u ** 1.7 + 0.42 * sag * u ** 4 + 0.05 * u ** 3)

            steps = max(4, int(long_ / 1.2))
            u = np.linspace(0, 1, steps + 1)
            pts = on(u)
            out.add(pts[:-1], pts[1:], 0.16 + (0.10 + 0.018 * long_) * (1 - u[:-1]), 1, -0.12 if not dead else 0.06)
            tone = rng.normal(0, 0.05)
            if dead:  # grey and bare, only thin twigs
                for u1 in rng.uniform(0.3, 1.0, int(long_ * 0.8) + 2):
                    b = on(u1)
                    out.add(b, b + (out_ * 0.6 + side * rng.choice([-1, 1]) * 0.7) * rng.uniform(0.8, 2.4) + np.array([0, rng.uniform(-0.8, 0.3), 0]), 0.17, 1, 0.08)
                continue
            # twigs lie flat to both sides and hang a little, shorter towards the tip
            k = max(3, int(long_ * 1.25))
            u1 = np.clip(np.linspace(0.10, 0.97, k) + rng.normal(0, 0.02, k), 0.06, 1)
            twigs = [(on(0.12), on(1.0), 0.0)]
            for i in range(k):
                for s in (-1, 1):
                    far = (0.40 * long_ * (1 - u1[i]) ** 0.75 * smooth(-0.15, 0.35, u1[i]) + 0.75 * young) * rng.uniform(0.75, 1.2)
                    d = out_ * 0.72 + side * s * rng.uniform(0.6, 0.95)
                    d = d / np.linalg.norm(d) * far + np.array([0, -far * rng.uniform(0.10, 0.34) * droop, 0])
                    b = on(u1[i])
                    twigs.append((b, b + d, rng.normal(0, 0.05)))
            for i, (a, b, hue) in enumerate(twigs):
                d = b - a
                far = np.linalg.norm(d)
                if i:
                    out.add(a, b, 0.15, 1, -0.2)
                m = max(4, int(far * 7.0))
                v = rng.random(m) ** 0.85
                base = (on(0.12 + 0.88 * v) if i == 0 else a + d * v[:, None])
                along = d / max(far, 0.01)
                # needles stand off all around and point forwards
                off = rng.normal(0, 1, (m, 3)) * np.array([1, 0.65, 1])
                off -= (off @ along)[:, None] * along
                off /= np.linalg.norm(off, axis=1)[:, None] + 1e-6
                size = rng.uniform(0.75, 1.45, m) * (0.72 if height < 30 else 1.0) * young
                go = (along * 0.80 + off * 0.62) * size[:, None]
                fresh = 0.10 * smooth(0.75, 1.0, v)  # young shoots are lighter
                out.add(base, base + go, rng.uniform(0.20, 0.34, m), 0, tone + hue + fresh + rng.normal(0, 0.05, m))
                out.add(b - along * 0.3, b + along * 0.9, 0.34, 0, tone + hue + 0.13)
            if 0.10 < t < 0.5 and abs(out_[0]) > 0.45:
                tips.append(on(rng.uniform(0.72, 0.95)))
    # the leader at the very top
    top = axis(height)
    m = 90
    v = rng.random(m)
    ang = rng.uniform(0, 6.28, m)
    base = top - np.array([0, 1, 0]) * (v * height * 0.09)[:, None]
    out.add(base, base + np.stack([np.cos(ang) * 0.6, 0.75 + 0 * v, np.sin(ang) * 0.6], -1) * (0.55 + 0.9 * v)[:, None], 0.22, 0, 0.05)
    out.add(top - [0, height * 0.08, 0], top + [0, 1.6, 0], 0.36, 0, 0.12)
    # cones hang under the outer ends of the upper branches
    for k in rng.permutation(len(tips))[:cones]:
        c = tips[k] + np.array([0, -0.5, 0.6])
        size = rng.uniform(2.0, 2.9)
        out.add(c, c - [0, size, 0], 0.95, 2, -0.15)
        for row in range(5):
            for s in (-1, 0, 1):
                q = c + np.array([s * 0.26, -size * (0.08 + row * 0.18), 0.1])
                out.add(q, q + np.array([s * 0.12, -0.42, 0.02]), 0.24, 2, rng.normal(0.16 - 0.13 * s, 0.05))
    return out.join()


class Shade:
    """How much of the tree lies between a point and the light."""

    def __init__(self, pts, weight):
        self.low = pts.min(0) - VOXEL * 2
        n = ((pts.max(0) - self.low) / VOXEL).astype(int) + 4
        self.d = np.zeros(n, F)
        i = ((pts - self.low) / VOXEL).astype(int)
        np.add.at(self.d, (i[:, 0], i[:, 1], i[:, 2]), weight)

    def through(self, pts, way, steps, first=1.4):
        way = np.asarray(way, float) / np.linalg.norm(way)
        total = np.zeros(len(pts))
        for k in range(steps):
            q = (pts + way * (first + k * VOXEL * 1.15) - self.low) / VOXEL - 0.5
            i = np.floor(q).astype(int)
            f = q - i
            for c in range(8):
                o = np.array([c & 1, c >> 1 & 1, c >> 2 & 1])
                j = i + o
                ok = np.all((j >= 0) & (j < self.d.shape), 1)
                g = np.prod(np.where(o == 1, f, 1 - f), 1)
                total[ok] += self.d[j[ok, 0], j[ok, 1], j[ok, 2]] * g[ok]
        return total


def draw(rng, box, a, b, width, col):
    """Tapering strokes, the far ones first. Returns colour, opacity and thickness of the paint."""
    s = SCALE * FINE
    w, h = box[2] * s, box[3] * s
    paint, cover, bump = np.zeros((h, w, 3), F), np.zeros((h, w), F), np.zeros((h, w), F)
    order = np.argsort(a[:, 2] + b[:, 2] + rng.normal(0, 0.5, len(a)), kind="stable")
    ax, bx = (a[:, 0] - box[0]) * s, (b[:, 0] - box[0]) * s
    ay, by = (-(a[:, 1] - TILT * a[:, 2]) - box[1]) * s, (-(b[:, 1] - TILT * b[:, 2]) - box[1]) * s
    rad = np.maximum(width * s * 0.5, 0.8)
    col = col.astype(F)
    for n in order:
        x0, y0, x1, y1, r = ax[n], ay[n], bx[n], by[n], rad[n]
        l, t = int(max(min(x0, x1) - r - 1, 0)), int(max(min(y0, y1) - r - 1, 0))
        e, f = int(min(max(x0, x1) + r + 2, w)), int(min(max(y0, y1) + r + 2, h))
        if e <= l or f <= t:
            continue
        xx = np.arange(l, e, dtype=F)[None, :] + 0.5 - x0
        yy = np.arange(t, f, dtype=F)[:, None] + 0.5 - y0
        dx, dy = x1 - x0, y1 - y0
        u = np.clip((xx * dx + yy * dy) / (dx * dx + dy * dy + 1e-6), 0, 1)
        d = np.hypot(xx - u * dx, yy - u * dy)
        r_here = r * (1 - 0.62 * u)
        k = np.clip(r_here - d + 0.5, 0, 1)
        view = (slice(t, f), slice(l, e))
        paint[view] += (col[n] * (0.90 + 0.22 * u)[..., None] - paint[view]) * k[..., None]
        cover[view] += (1 - cover[view]) * k
        bump[view] += (np.clip(1 - d / (r_here + 0.5), 0, 1) * min(r, 6) - bump[view]) * k
    return paint, cover, bump


def finish(rng, paint, cover, bump):
    col = paint / np.maximum(cover, 1e-3)[..., None]
    gy, gx = np.gradient(blur(bump, 1))
    lit = np.clip(gx * 0.5 + gy * 0.7, -0.5, 0.5)[..., None]  # ridges of thick paint
    col = col * (1 + 0.30 * lit)
    n = noise(rng, *cover.shape, 9, 5, 4)[..., None] - 0.5
    col = col * (1 + n * np.array([0.22, 0.04, -0.20]))
    return small(np.concatenate([np.clip(col, 0, 1), np.clip(cover, 0, 1)[..., None]], 2).astype(F), FINE)


def fir(rng, name):
    """Left half: green. Right half: the same tree under snow."""
    box = area(name)
    a, b, width, kind, tint = grow(rng, *FIRS[name])
    mid = (a + b) / 2
    size = np.linalg.norm(b - a, axis=1) * width
    dense = Shade(mid, size)
    sun = np.exp(-0.62 * dense.through(mid, SUN, 9))
    sky = np.exp(-0.42 * dense.through(mid, (0.05, 1, 0.1), 8))
    eye = np.exp(-0.25 * dense.through(mid, (0, 0.2, 1), 5))
    away = mid - np.stack([0 * mid[:, 0], mid[:, 1], 0 * mid[:, 0]], -1)
    far = np.linalg.norm(away, axis=1)
    face = (away / (far[:, None] + 0.6)) @ SUN
    v = 0.07 + 0.60 * sun * (0.62 + 0.45 * face) + 0.22 * sky + 0.10 * eye - 0.10 * (mid[:, 2] < -1)
    v = v + tint * (0.35 + 0.9 * v)
    needle, bark, cone = kind == 0, kind == 1, kind == 2
    col = ramp(NEEDLES, v)
    # cool light of the sky from the right
    back = np.clip(away[:, 0] / (far + 1.0), 0, 1) * sky * (1 - sun)
    col = col + back[:, None] * np.array([0.07, 0.15, 0.19])
    col[bark] = ramp(BARK, (0.10 + 0.62 * sun * (0.6 + 0.6 * face) + 0.22 * sky + tint)[bark])
    col[cone] = ramp([(0.0, rgb("3a2220")), (0.5, rgb("8a5230")), (1.0, rgb("e0a060"))], (0.30 + 0.45 * sun + 0.2 * sky + tint * 1.4)[cone])
    green = finish(rng, *draw(rng, box, a, b, width, col))

    # snow: needles that see the sky turn white, and thick pads lie on them
    open_ = np.exp(-0.75 * dense.through(mid, (0.0, 1, 0.0), 8, 1.0))
    white = smooth(0.04, 0.55, open_ + rng.normal(0, 0.10, len(mid)))
    cold = col * np.array([0.80, 0.90, 1.10])
    shine = 0.30 + 0.62 * sun * (0.75 + 0.35 * face) + 0.18 * sky
    dusted = mix(cold, ramp(SNOW, shine), (0.80 * white * (needle | cone))[:, None])
    lies = np.flatnonzero(needle & (open_ > 0.15) & (rng.random(len(mid)) < 0.20 + 0.35 * open_))
    spot = mid[lies] + np.array([0, 0.38, 0.25])
    d = b[lies] - a[lies]
    d[:, 1] *= 0.35
    wide = rng.uniform(0.45, 1.05, len(lies)) * (0.45 + 0.75 * open_[lies]) * (0.75 if box[3] < 45 else 1.0)
    pads = ramp(SNOW, shine[lies] + rng.normal(0, 0.06, len(lies)))
    snowy = finish(rng, *draw(rng, box, np.concatenate([a, spot - d * 0.6]), np.concatenate([b, spot + d * 0.6]), np.concatenate([width, wide]), np.concatenate([dusted, pads])))
    return np.concatenate([green, snowy], 1)
