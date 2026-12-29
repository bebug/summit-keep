"""Workshop for machines: beams, irons, kettles, ropes and rocks are put together in three dimensions.
Every pixel looks for the part it meets, gets its grain, rust or shine there, light and shadow, and then
the whole is painted over with brush strokes that follow the grain.

x points right, y up, z towards the eye. The floor is y = 0. All lengths in game units."""
import numpy as np

from cast import rgb, small
from paint import F, blur, flow_from, mix, noise, paint, smooth

BRUSH = 0.44  # width of the brush, in game units
KNIFE = 0.5  # 0 = smooth shading, 1 = flat patches of colour
WOBBLE = 0.42  # how far lines stray, in game units
SUN = np.array([-0.52, 0.66, 0.54]) / np.linalg.norm([-0.52, 0.66, 0.54])  # as seen by the eye


def unit(v):
    v = np.asarray(v, float)
    return v / max(np.linalg.norm(v), 1e-9)


def turn(yaw, pitch):
    """World to eye. yaw > 0: the eye stands further left, pitch > 0: higher up."""
    a, b = np.radians(yaw), np.radians(pitch)
    ry = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    rx = np.array([[1, 0, 0], [0, np.cos(b), -np.sin(b)], [0, np.sin(b), np.cos(b)]])
    return rx @ ry


def frame(axis, up=(0, 1, 0)):
    """Columns: along the axis, up as far as possible, and across."""
    x = unit(axis)
    up = np.asarray(up, float)
    if abs(x @ unit(up)) > 0.98:
        up = np.array([0, 0, 1.0]) if abs(x[2]) < 0.9 else np.array([1.0, 0, 0])
    z = unit(np.cross(x, up))
    return np.stack([x, np.cross(z, x), z], 1)


def grain(p, seed=0):
    """Smooth random values 0..1 at the points p (n x 3)."""
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = np.zeros(len(p))
    for c in range(8):
        o = np.array([c & 1, c >> 1 & 1, c >> 2 & 1])
        j = i + o
        h = (j[:, 0] * 374761393 + j[:, 1] * 668265263 + j[:, 2] * 2147483647 + seed * 974711) & 0xFFFFFFFF
        h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
        h = h ^ (h >> 16)
        out += (h & 0xFFFF) / 65535 * np.prod(np.where(o == 1, f, 1 - f), 1)
    return out


def cloudy(p, seed=0, octaves=3):
    out, amp, total = 0.0, 1.0, 0.0
    for k in range(octaves):
        out = out + amp * grain(p * 2.03 ** k + 7.1 * k, seed + k)
        total += amp
        amp *= 0.5
    return out / total


# --- solids. hit() gives for a window of pixels: front, its normal, back, its normal. No hit: front < back

class Planes:
    """Convex block between planes n * p <= d."""

    def __init__(self, n, d, middle, size, bevel):
        self.n, self.d, self.middle, self.size, self.bevel = np.asarray(n, float), np.asarray(d, float), np.asarray(middle, float), size, bevel

    def hit(self, r, x, y):
        n = self.n @ r.T
        front, back = np.full(x.shape, 1e6), np.full(x.shape, -1e6)
        for (nx, ny, nz), d in zip(n, self.d):
            v = d - nx * x - ny * y
            if nz > 1e-6:
                front = np.minimum(front, v / nz)
            elif nz < -1e-6:
                back = np.maximum(back, v / nz)
            else:
                front = np.where(v < 0, -1e7, front)
        return front, self._normal(n, x, y, front), back, self._normal(n, x, y, back)

    def _normal(self, n, x, y, z):
        out = np.zeros(x.shape + (3,))
        z = np.clip(z, -1e3, 1e3)
        for (nx, ny, nz), d in zip(n, self.d):
            away = np.clip(d - nx * x - ny * y - nz * z, 0, 50)
            out += np.exp(-away / self.bevel)[..., None] * np.array([nx, ny, nz])
        return out / (np.linalg.norm(out, axis=-1, keepdims=True) + 1e-9)


class Cone:
    """Round piece from a to b. slopes: change of the radius at both ends, for soft joints."""

    def __init__(self, a, b, ra, rb, slopes=None, bevel=0.15):
        self.a, self.b, self.ra, self.rb = np.asarray(a, float), np.asarray(b, float), ra, rb
        self.len = max(np.linalg.norm(self.b - self.a), 1e-6)
        k = (rb - ra) / self.len
        self.k, self.slopes, self.bevel = k, slopes or (k, k), bevel
        self.middle, self.size = (self.a + self.b) / 2, np.hypot(self.len / 2, max(ra, rb))

    def hit(self, r, x, y):
        a, d = r @ self.a, r @ unit(self.b - self.a)
        if abs(d[2]) < 1e-4:
            d = unit(d + [0, 0, 2e-4])
        if 1 - d[2] ** 2 * (1 + self.k ** 2) < 1e-3:  # looks straight into it
            d = unit(d * [1, 1, 0.98] + [0.03, 0, 0])
        qx, qy, qz = x - a[0], y - a[1], -a[2]
        h0 = qx * d[0] + qy * d[1] + qz * d[2]
        kk = 1 + self.k ** 2
        aa = 1 - d[2] ** 2 * kk
        bb = qz - h0 * d[2] * kk - self.ra * self.k * d[2]
        cc = qx * qx + qy * qy + qz * qz - h0 * h0 * kk - 2 * self.ra * self.k * h0 - self.ra ** 2
        disc = bb * bb - aa * cc
        root = np.sqrt(np.maximum(disc, 0)) / aa
        hi, lo = -bb / aa + root, -bb / aa - root
        s0, s1 = -h0 / d[2], (self.len - h0) / d[2]
        s0, s1 = np.minimum(s0, s1), np.maximum(s0, s1)
        front, back = np.minimum(hi, s1), np.maximum(lo, s0)
        front = np.where(disc < 0, -1e7, front)
        ends = d * np.sign(d[2])
        return front, self._normal(d, a, x, y, front, hi <= s1, ends, s1 - front), back, self._normal(d, a, x, y, back, lo >= s0, -ends, back - s0)

    def _normal(self, d, a, x, y, z, side, cap, room):
        q = np.stack([x - a[0], y - a[1], np.clip(z, -1e3, 1e3) - a[2]], -1)
        h = q @ d
        out = q - h[..., None] * d
        out /= np.linalg.norm(out, axis=-1, keepdims=True) + 1e-9
        k = mix(self.slopes[0], self.slopes[1], np.clip(h / self.len, 0, 1))[..., None]
        out = out - k * d
        out /= np.linalg.norm(out, axis=-1, keepdims=True)
        return np.where(side[..., None], out, cap)


class Ball:
    """axes: 3 x 3, the half axes as columns."""

    def __init__(self, c, axes):
        self.middle = np.asarray(c, float)
        self.axes = np.diag([axes] * 3) if np.isscalar(axes) else np.asarray(axes, float)
        self.size = np.linalg.norm(self.axes, axis=0).max()

    def hit(self, r, x, y):
        c = r @ self.middle
        inv = np.linalg.inv(r @ self.axes)
        q0 = np.stack([x - c[0], y - c[1], np.full(x.shape, -c[2])], -1) @ inv.T
        e = inv[:, 2]
        aa, bb, cc = e @ e, q0 @ e, (q0 * q0).sum(-1) - 1
        disc = bb * bb - aa * cc
        root = np.sqrt(np.maximum(disc, 0)) / aa
        out = []
        for z in (-bb / aa + root, -bb / aa - root):
            n = (q0 + z[..., None] * e) @ inv
            out += [np.where(disc < 0, -1e7 if not out else 1e7, z), n / (np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9)]
        return tuple(out)


# --- materials: points in the frame of the part (x along the grain) -> colour, shine, sharpness, light of its own

def _dust(col, p, seed, much=0.10):
    return col * (1 + much * 2 * (cloudy(p * 0.9, seed) - 0.5))[:, None]


def wood(p, n, seed, base=rgb("ae7540"), dark=rgb("643c24"), light=rgb("dca664")):
    lines = cloudy(p * [0.16, 2.1, 2.1], seed)
    fine = grain(p * [0.35, 6.5, 6.5], seed + 5)
    v = 0.62 * lines + 0.38 * fine
    col = mix(dark, base, smooth(0.22, 0.52, v)[:, None])
    col = mix(col, light, smooth(0.56, 0.84, v)[:, None])
    # knots, and rings where the wood is cut across
    knot = grain(p * [0.22, 0.7, 0.7] + 31, seed + 9)
    col = mix(col, dark * 0.8, (smooth(0.80, 0.90, knot) * 0.7)[:, None])
    cut = np.abs(n[:, 0]) > 0.75
    rings = 0.5 + 0.5 * np.sin(np.hypot(p[:, 1] + 0.3, p[:, 2]) * 9 + 3 * lines)
    col = np.where(cut[:, None], mix(light * 1.02, base * 0.8, rings[:, None] * 0.7), col)
    split = smooth(0.045, 0.0, np.abs(grain(p * [0.10, 1.3, 1.3], seed + 17) - 0.5)) * ~cut
    return mix(col, dark * 0.55, (0.75 * split)[:, None]), 0.07, 8, 0


def oak(p, n, seed):
    return wood(p, n, seed, rgb("8a5834"), rgb("482c24"), rgb("b88250"))


def pale(p, n, seed):
    return wood(p, n, seed, rgb("c09058"), rgb("7a5030"), rgb("e4c088"))


def paintwork(p, n, seed):
    """Red paint, chipped down to the wood."""
    under = wood(p, n, seed)[0]
    red = _dust(mix(rgb("7e1c20"), rgb("cc3c2c"), cloudy(p * [0.3, 1.4, 1.4], seed + 3)[:, None]), p, seed)
    chip = smooth(0.66, 0.72, cloudy(p * [0.7, 1.5, 1.5], seed + 21))
    return mix(red, under, chip[:, None]), 0.22, 18, 0


def red(p, n, seed):
    return _dust(np.tile(rgb("cc3a2c"), (len(p), 1)), p, seed), 0.5, 30, 0


def iron(p, n, seed, base=rgb("5c6675"), rust=0.75):
    dents = cloudy(p * 1.1, seed)
    col = mix(base * 0.62, base * 1.38, dents[:, None])
    r = smooth(0.60, 0.76, cloudy(p * 0.55 + 11, seed + 4, 4)) * rust
    col = mix(col, mix(rgb("5a3024"), rgb("a8603a"), dents[:, None]), r[:, None])
    return col, 0.60 * (1 - 0.8 * r), 22, 0


def steel(p, n, seed):
    return iron(p, n, seed, rgb("8e9fb4"), 0.25)[0], 0.95, 34, 0


def copper(p, n, seed):
    v = cloudy(p * 0.8, seed)
    col = mix(rgb("8a4024"), rgb("e08c50"), v[:, None])
    green = smooth(0.62, 0.78, cloudy(p * [0.5, 0.5, 0.5] + 5, seed + 8, 4))
    return mix(col, rgb("5aa08a"), (0.72 * green)[:, None]), 0.85 * (1 - 0.7 * green), 24, 0


def brass(p, n, seed):
    v = cloudy(p * 1.2, seed)
    return mix(rgb("8a5c20"), rgb("f0c050"), (0.25 + 0.75 * v)[:, None]), 1.0, 30, 0


def bronze(p, n, seed):
    v = cloudy(p * 0.9, seed)
    col = mix(rgb("5e3e24"), rgb("c08c48"), v[:, None])
    green = smooth(0.66, 0.80, cloudy(p * 0.6 + 5, seed + 8, 4))
    return mix(col, rgb("5a8a78"), (0.5 * green)[:, None]), 0.8, 24, 0


def stone(p, n, seed, base=rgb("8d8790")):
    v = cloudy(p * 0.55, seed, 4)
    col = mix(base * 0.62, base * 1.34, v[:, None])
    col = mix(col, col * [1.14, 1.0, 0.82], smooth(0.4, 0.7, cloudy(p * 0.25 + 3, seed + 2))[:, None])
    spots = smooth(0.80, 0.88, grain(p * 3.4, seed + 6))
    col = mix(col, base * 1.5, (0.5 * spots)[:, None])
    crack = smooth(0.030, 0.0, np.abs(cloudy(p * 0.24 + 9, seed + 12, 3) - 0.5))
    return mix(col, rgb("2c2630"), (0.85 * crack)[:, None]), 0.06, 8, 0


def brick(p, n, seed):
    return stone(p, n, seed, rgb("9a6e5e"))


def rope(p, n, seed):
    twist = np.sin(p[:, 0] * 7.0 + np.arctan2(p[:, 2], p[:, 1]) * 2)
    col = mix(rgb("6e4c30"), rgb("ecd098"), smooth(-0.9, 0.8, twist)[:, None])
    return _dust(col, p * 3, seed, 0.15), 0.05, 6, 0


def pitch(p, n, seed):
    return np.tile(rgb("1a1220"), (len(p), 1)), 1.5, 26, 0


def soot(p, n, seed):
    return np.tile(rgb("120c14"), (len(p), 1)), 0.0, 6, 0


def cloth(p, n, seed):
    return _dust(np.tile(rgb("e4d6bc"), (len(p), 1)), p, seed), 0.05, 6, 0


def feather(p, n, seed):
    return mix(rgb("8e2020"), rgb("e04c34"), smooth(-0.6, 0.7, np.sin(p[:, 0] * 9 + p[:, 1] * 6))[:, None]), 0.1, 8, 0


def ember(p, n, seed):
    v = cloudy(p * 1.3, seed)
    return mix(mix(rgb("6a1a14"), rgb("ff7a24"), smooth(0.25, 0.55, v)[:, None]), rgb("ffe48a"), smooth(0.58, 0.8, v)[:, None]), 0, 8, 0.95


def spark(p, n, seed):
    return np.tile(rgb("fff2b0"), (len(p), 1)), 0, 8, 1.0


def crystal(p, n, seed):
    v = cloudy(p * [0.35, 0.35, 0.35], seed)
    col = mix(rgb("1c86b4"), rgb("6ceaf6"), smooth(0.25, 0.75, v)[:, None])
    vein = smooth(0.04, 0.0, np.abs(cloudy(p * 0.3 + 4, seed + 3) - 0.5))
    return mix(col, rgb("d8ffff"), (0.7 * vein)[:, None]), 1.6, 40, 0.38


def glass(p, n, seed):
    return mix(rgb("58c4e0"), rgb("eaffff"), smooth(-3.0, 3.4, p[:, 1] - 0.6 * p[:, 2])[:, None]), 1.6, 40, 0.75


class Part:
    def __init__(self, solid, stuff, seed, axes, at, cut=(), tone=1.0, shift=0.0):
        self.solid, self.stuff, self.seed, self.axes, self.at, self.cut, self.tone, self.shift = solid, stuff, seed, axes, np.asarray(at, float), cut, tone, shift


class Model:
    def __init__(self, seed=1):
        self.parts, self.lamps = [], []
        self.rng = np.random.default_rng(seed)

    def add(self, solid, stuff, axes=np.eye(3), at=(0, 0, 0), cut=(), tone=None, shift=0.0, seed=None):
        tone = self.rng.uniform(0.86, 1.12) if tone is None else tone
        cut = list(cut)
        self.parts.append(Part(solid, stuff, int(self.rng.integers(1, 9999)) if seed is None else seed, axes, at, cut, tone, shift))

    # --- pieces

    def block(self, middle, size, stuff, axes=None, bevel=0.22, cut=(), tone=None):
        """size along the three axes; the grain runs along the first."""
        axes = np.eye(3) if axes is None else axes
        m = np.asarray(middle, float)
        half = np.asarray(size, float) / 2
        n = np.concatenate([axes.T, -axes.T])
        self.add(Planes(n, np.concatenate([half + axes.T @ m, half - axes.T @ m]), m, np.linalg.norm(half), bevel), stuff, axes, m, cut, tone)

    def beam(self, a, b, high, deep, stuff, up=(0, 1, 0), bevel=0.25, tone=None):
        a, b = np.asarray(a, float), np.asarray(b, float)
        self.block((a + b) / 2, (np.linalg.norm(b - a), high, deep), stuff, frame(b - a, up), bevel, tone=tone)

    def rod(self, a, b, r, stuff, r2=None, cut=(), tone=None, shift=0.0, seed=None):
        self.add(Cone(a, b, r, r if r2 is None else r2), stuff, frame(np.subtract(b, a)), a, cut, tone, shift, seed)

    def turned(self, foot, axis, profile, stuff, cut=(), tone=None, sharp=False):
        """Turned on a lathe: profile = (way along the axis, radius) from one end to the other."""
        foot, axis = np.asarray(foot, float), unit(axis)
        tone = self.rng.uniform(0.92, 1.08) if tone is None else tone
        seed = int(self.rng.integers(1, 9999))
        steep = [(q[1] - p[1]) / max(q[0] - p[0], 1e-3) for p, q in zip(profile, profile[1:])]
        for k, (p, q) in enumerate(zip(profile, profile[1:])):
            if q[0] - p[0] < 1e-6:
                continue
            soft = None if sharp else ((steep[max(k - 1, 0)] + steep[k]) / 2, (steep[k] + steep[min(k + 1, len(steep) - 1)]) / 2)
            self.add(Cone(foot + axis * p[0], foot + axis * q[0], p[1], q[1], soft), stuff, frame(axis), foot, cut, tone, seed=seed)

    def string(self, pts, r, stuff=rope):
        """Rope, pipe or chain of rods through these points."""
        way = 0.0
        tone, seed = self.rng.uniform(0.92, 1.05), int(self.rng.integers(1, 9999))
        pts = [np.asarray(p, float) for p in pts]
        for a, b in zip(pts, pts[1:]):
            self.rod(a, b, r, stuff, tone=tone, shift=way, seed=seed)
            way += np.linalg.norm(b - a)
        for p, q in zip(pts[1:-1], pts[2:]):
            self.add(Ball(p, r), stuff, frame(q - p), p, tone=tone, seed=seed)

    def ring(self, middle, axis, big, thin, stuff, start=0.0, end=360.0, steps=40):
        f = frame(axis)
        a = np.radians(np.linspace(start, end, steps + 1))
        self.string([np.asarray(middle, float) + f[:, 1] * np.cos(k) * big + f[:, 2] * np.sin(k) * big for k in a], thin, stuff)

    def ball(self, c, r, stuff, tone=None):
        self.add(Ball(c, r), stuff, np.eye(3), c, tone=tone)

    def rivets(self, pts, r=0.32, stuff=iron):
        for p in pts:
            self.add(Ball(p, r), stuff, np.eye(3), p, tone=1.25)

    def rock(self, c, r, stuff=stone, flat=1.0, faces=26, rough=0.16, bevel=None, tone=None):
        n = self.rng.normal(0, 1, (faces, 3))
        n /= np.linalg.norm(n, axis=1)[:, None]
        n = np.concatenate([n, np.eye(3), -np.eye(3)])
        d = r * np.where(np.arange(len(n)) < faces, self.rng.uniform(1 - rough, 1.0, len(n)), 1.0) * np.sqrt(n[:, 0] ** 2 + (n[:, 1] * flat) ** 2 + n[:, 2] ** 2)
        c = np.asarray(c, float)
        self.add(Planes(n, d + n @ c, c, r * 1.3, bevel or r * 0.055), stuff, np.eye(3), c, tone=tone)

    def slab(self, outline, z0, z1, stuff, bevel=0.2, axis=(1, 0, 0), tone=None):
        """Convex outline in the plane of the picture, running clockwise or not, as thick as z0..z1."""
        p = np.asarray(outline, float)
        m = p.mean(0)
        n, d = [[0, 0, 1], [0, 0, -1]], [z1, -z0]
        for a, b in zip(p, np.roll(p, -1, 0)):
            q = unit([b[1] - a[1], a[0] - b[0]])
            q = q if q @ (a - m) > 0 else -q
            n.append([q[0], q[1], 0])
            d.append(q @ a)
        c = np.array([m[0], m[1], (z0 + z1) / 2])
        self.add(Planes(n, d, c, np.hypot(np.linalg.norm(p - m, axis=1).max(), (z1 - z0) / 2), bevel), stuff, frame(axis), c, tone=tone)

    def gear(self, middle, axis, r, thick, stuff, teeth=12, spokes=4, phase=0.0):
        f = frame(axis)
        m = np.asarray(middle, float)
        half = f[:, 0] * thick / 2
        self.rod(m - half, m + half, r, stuff, cut=[Cone(m - half * 3, m + half * 3, r * 0.70, r * 0.70)], tone=1.0)
        self.rod(m - half * 1.5, m + half * 1.5, r * 0.26, stuff, tone=1.1)
        for k in range(spokes):
            a = np.pi * 2 * k / spokes + 0.4 + phase
            way = f[:, 1] * np.cos(a) + f[:, 2] * np.sin(a)
            self.beam(m, m + way * r * 0.8, thick * 0.7, r * 0.17, stuff, f[:, 0], 0.1, 1.0)
        for k in range(teeth):
            a = np.pi * 2 * k / teeth + phase
            way = f[:, 1] * np.cos(a) + f[:, 2] * np.sin(a)
            self.beam(m + way * r * 0.92, m + way * r * 1.2, thick * 0.95, r * 0.26, stuff, f[:, 0], 0.1, 1.0)

    def crank(self, a, b, grip, stuff=iron):
        """Lever from a to b with a red grip on it."""
        self.rod(a, b, 0.55, stuff)
        self.ball(a, 0.85, stuff)
        d = np.asarray(grip, float)
        self.rod(np.asarray(b, float) - d * 0.2, np.asarray(b, float) + d, 0.85, red)
        self.ball(np.asarray(b, float) + d, 0.9, red)

    def lamp(self, at, col, reach, power):
        self.lamps.append((np.asarray(at, float), np.asarray(col, F), reach, power))

    # --- camera

    def _trace(self, r, left, top, w, h, s, full=True):
        """left, top: corner of the picture in units, y up."""
        z = np.full((h, w), -1e5)
        n = np.zeros((h, w, 3))
        who = np.full((h, w), -1)
        for k, part in enumerate(self.parts):
            m = r @ part.solid.middle
            size = part.solid.size + 0.2
            x0, x1 = int((m[0] - size - left) * s), int((m[0] + size - left) * s) + 2
            y0, y1 = int((top - m[1] - size) * s), int((top - m[1] + size) * s) + 2
            x0, x1, y0, y1 = max(x0, 0), min(x1, w), max(y0, 0), min(y1, h)
            if x0 >= x1 or y0 >= y1:
                continue
            x = np.tile(left + (np.arange(x0, x1) + 0.5) / s, (y1 - y0, 1))
            y = np.tile((top - (np.arange(y0, y1) + 0.5) / s)[:, None], (1, x1 - x0))
            front, fn, back, _ = part.solid.hit(r, x, y)
            there = front >= back
            for c in part.cut * 2:  # twice: behind one hollow another one may go on
                cf, _, cb, cn = c.hit(r, x, y)
                gone = (cf >= cb) & (cf >= front) & (cb < front)
                front = np.where(gone, cb, front)
                fn = np.where(gone[..., None], -cn, fn)
                there &= front >= back
            v = (slice(y0, y1), slice(x0, x1))
            new = there & (front > z[v])
            z[v] = np.where(new, front, z[v])
            who[v] = np.where(new, k, who[v])
            if full:
                n[v] = np.where(new[..., None], fn, n[v])
        return z, n, who

    def picture(self, rng, box, scale=8, fine=2, yaw=24, pitch=13, strokes=1.0, line=0.55, bright=1.0):
        """box: left, top, width and height as in Art.AREA, y down. bright: for what stands in dark caves."""
        r = turn(yaw, pitch)
        s = scale * fine
        w, h = int(box[2] * s), int(box[3] * s)
        z, n, who = self._trace(r, box[0], -box[1], w, h, s)
        on = who >= 0
        yy, xx = np.nonzero(on)
        eye = np.stack([box[0] + (xx + 0.5) / s, -box[1] - (yy + 0.5) / s, z[on]], -1)
        world = eye @ r
        nn = n[on]
        # what the parts are made of
        col, shine, sharp, own = np.zeros((len(yy), 3)), np.zeros(len(yy)), np.ones(len(yy)), np.zeros(len(yy))
        grain_way = np.zeros((h, w))
        has_way = np.zeros((h, w), bool)
        ids = who[on]
        order = np.argsort(ids, kind="stable")
        bounds = np.flatnonzero(np.diff(ids[order])) + 1
        for group in np.split(order, bounds):
            part = self.parts[ids[group[0]]]
            p = (world[group] - part.at) @ part.axes
            p[:, 0] += part.shift
            c, shine[group], sharp[group], own[group] = part.stuff(p, (nn[group] @ r) @ part.axes, part.seed)
            col[group] = c * part.tone
            way = r @ part.axes[:, 0]
            if part.stuff in (wood, oak, pale, rope, paintwork) and np.hypot(way[0], way[1]) > 0.3:
                grain_way[yy[group], xx[group]] = np.arctan2(-way[1], way[0])
                has_way[yy[group], xx[group]] = True
        # shadows: the same model seen from the sun
        sun = r.T @ SUN
        side = unit(np.cross([0, 1, 0], sun))
        rl = np.stack([side, np.cross(sun, side), sun])
        q = world @ rl.T
        ls = 7
        reach = max(np.abs(q[:, :2]).max(), 5) + 3
        lz = self._trace(rl, -reach, reach, int(reach * 2 * ls), int(reach * 2 * ls), ls, False)[0]
        lit = np.zeros(len(yy))
        spots = [(0, 0)] + [(np.cos(a) * d, np.sin(a) * d) for a, d in zip(np.arange(12) * 2.4, np.linspace(0.12, 0.65, 12))]
        for dx, dy in spots:
            i = np.clip(((q[:, 0] + dx + reach) * ls).astype(int), 0, lz.shape[1] - 1)
            j = np.clip(((reach - q[:, 1] - dy) * ls).astype(int), 0, lz.shape[0] - 1)
            lit += lz[j, i] < q[:, 2] + 0.45
        lit /= len(spots)
        # corners get less light from around
        shut = np.zeros(len(yy))
        count = 0
        for k in range(28):
            a, d = k * 2.4, 0.35 + 4.2 * (k / 28) ** 1.6
            dx, dy = np.cos(a) * d, np.sin(a) * d
            i, j = np.clip((xx + dx * s).astype(int), 0, w - 1), np.clip((yy - dy * s).astype(int), 0, h - 1)
            v = np.stack([np.full(len(yy), dx), np.full(len(yy), dy), z[j, i] - eye[:, 2]], -1)
            far = np.linalg.norm(v, axis=1)
            shut += np.clip((v * nn).sum(1) / far - 0.12, 0, 1) * smooth(9.0, 3.0, far)
            count += 1
        ao = np.clip(1 - 2.1 * shut / count, 0.12, 1)
        key = np.clip(nn @ SUN, 0, 1) * lit
        half = unit(SUN + [0, 0, 1])
        gleam = np.clip(nn @ half, 0, 1) ** sharp * lit * shine
        glance = np.clip(1 - nn[:, 2], 0, 1) ** 3 * shine * 0.35 * ao  # smooth things mirror the room at their rims
        light = np.array([0.40, 0.38, 0.55]) * (0.62 + 0.38 * nn[:, 1:2]) * ao[:, None]
        light = light + np.array([1.16, 1.02, 0.80]) * key[:, None]
        light = light + np.array([0.20, 0.27, 0.42]) * (np.clip(nn @ unit([0.85, -0.1, 0.35]), 0, 1) * ao)[:, None] * 0.6
        out = col * light + np.array([1.0, 0.94, 0.80]) * gleam[:, None] * (0.25 + 0.75 * col / (col.max(1, keepdims=True) + 0.05))
        out = out + np.array([0.55, 0.60, 0.80]) * glance[:, None]
        for at, c, far, power in self.lamps:
            to = r @ at - eye
            d = np.linalg.norm(to, axis=1)
            hit = np.clip((to * nn).sum(1) / (d + 0.3) + 0.25, 0, 1.2) * np.exp(-(d / far) ** 2) * power * (0.35 + 0.65 * ao)
            out = out + (col * 0.85 + 0.08) * c * hit[:, None]
        out = np.maximum(out, 0) ** (1 / (0.6 + 0.4 * bright)) * bright
        grey = out.mean(1, keepdims=True)
        out = np.maximum(grey + (out - grey) * (1 + 0.8 * (bright - 1)), 0)  # brighter, but not paler
        out = mix(out, col, own[:, None])
        out = np.where(out > 0.75, 0.75 + 0.25 * np.tanh((out - 0.75) / 0.25), out)
        ref, a = np.zeros((h, w, 3), F), on.astype(F)
        # planes of a palette knife instead of smooth shading, and a hue that wanders
        level = out.mean(1, keepdims=True)
        blot = noise(rng, h, w, 11, 11, 3)[on][:, None] - 0.5
        steps = (np.floor(level * 7 + blot * 1.6) + 0.5) / 7
        out = out * mix(1.0, np.clip(steps / np.maximum(level, 0.04), 0.6, 1.5), KNIFE * (1 - own[:, None]))
        out = out * (1 + (noise(rng, h, w, 7, 7, 3)[on][:, None] - 0.5) * np.array([0.26, 0.04, -0.26]))
        ref[on] = out
        # thin dark paint where one thing ends in front of another
        deep = np.where(on, z, -60.0)
        jump = np.zeros((h, w))
        for dy, dx in [(0, 1), (1, 0), (0, -1), (-1, 0)]:
            jump = np.maximum(jump, np.roll(deep, (dy * fine, dx * fine), (0, 1)) - deep)
        ref = ref * (1 - line * smooth(0.5, 2.2, blur(np.clip(jump, 0, 3).astype(F), 1)) * on)[..., None]
        # no line of a painter is quite straight
        big = max(3, int(box[2] / 5)), max(3, int(box[3] / 5))
        dx, dy = ((noise(rng, h, w, big[1], big[0], 2) - 0.5) * 2 * WOBBLE * strokes * s for _ in range(2))
        jj, ii = np.mgrid[0:h, 0:w]
        at = np.clip((jj + dy).astype(int), 0, h - 1), np.clip((ii + dx).astype(int), 0, w - 1)
        return small(self._oil(rng, ref[at].astype(F), a[at], grain_way[at], has_way[at], s, strokes), fine)

    @staticmethod
    def _oil(rng, ref, a, way, has_way, s, strokes):
        inside, have = ref * a[..., None], a.copy()
        filled = inside.copy()
        for k in (2, 6, 18, 50):  # carry the colours outwards so that edges never turn dark
            b, m = blur(inside, k), blur(a, k)
            new = np.clip(m * 40, 0, 1) * (1 - have)
            filled += b / np.maximum(m, 1e-4)[..., None] * new[..., None]
            have += new
        ref = np.where(have[..., None] > 0.01, filled / np.maximum(have, 0.01)[..., None], 0.3).astype(F)
        flow = np.where(has_way, way, flow_from(ref, rng, False, max(2, s // 4)))
        px = s * BRUSH * strokes
        out = paint(ref, rng, [(px * 5, px * 1.5, 2.5, 0), (px * 3, px * 0.8, 3.5, 0.06), (px * 1.6, px * 0.5, 4.0, 0.08)],
                    flow, jitter=0.045, keep=0.16, relief=0.42, mask=blur(a, max(1, int(px))))
        n = noise(rng, *a.shape, max(2, int(a.shape[0] / px / 1.5)), max(2, int(a.shape[1] / px / 1.5)), 3)
        edge = smooth(0.30, 0.70, blur(a, max(1, s * 0.10)) + (n - 0.5) * 0.22)
        return np.concatenate([out, edge[..., None]], 2).astype(F)
