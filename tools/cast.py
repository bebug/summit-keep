"""Figures and rooms cast in one piece: all shapes melt into one relief, which gets its light and
its brush strokes as a whole."""
import numpy as np

from paint import F, Sheet, blur, flow_from, mix, noise, paint, smooth


def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], F)


def curve(pts, steps=7):
    """Closed soft outline through these points."""
    p = np.array(pts, float)
    out = []
    for k in range(len(p)):
        a, b, c, d = p[k - 1], p[k], p[(k + 1) % len(p)], p[(k + 2) % len(p)]
        for t in np.arange(steps) / steps:
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return out


def small(img, n):
    """Averages n x n pixels, colours weighted with their opacity."""
    if n == 1:
        return img
    h, w = img.shape[0] // n, img.shape[1] // n
    a = img[:h * n, :w * n, 3:]
    p = np.concatenate([img[:h * n, :w * n, :3] * a, a, img[:h * n, :w * n, :3]], 2).reshape(h, n, w, n, 7).mean((1, 3))
    col = np.where(p[..., 3:4] > 0.004, p[..., :3] / np.maximum(p[..., 3:4], 0.004), p[..., 4:])
    seen = blur(p[..., 3], 2) > 0.001
    return np.concatenate([np.where(seen[..., None], col, 0), p[..., 3:4]], 2)


class Cast(Sheet):
    """fine: painted this much larger and scaled down at the end. wobble: bends all straight lines, in units."""

    def __init__(self, w, h, ox, oy, scale, fine=1, wobble=0.0):
        super().__init__(w, h, ox, oy, scale * fine)
        self.fine = fine
        if wobble > 0:
            rng = np.random.default_rng(int(w * 7 + h))
            n = max(3, int(h / 5)), max(3, int(w / 5))
            still = smooth(0.0, -3.0, self.y) if oy < h else 1.0  # the floor stays level
            self.x = self.x + (noise(rng, self.h, self.w, *n, 2) - 0.5) * 3.2 * wobble
            self.y = self.y + (noise(rng, self.h, self.w, *n, 2) - 0.5) * 3.2 * wobble * still
        self.z = np.zeros((self.h, self.w), F)
        self.shade = np.zeros((self.h, self.w), F)  # shadows of what lies on top
        self.glow = np.zeros((self.h, self.w), F)
        self.lamps = []
        self.tags = {}

    def blob(self, pts):
        return self.poly(curve(pts))

    def _view(self, sd, reach):
        rows, cols = np.flatnonzero((sd < reach).any(1)), np.flatnonzero((sd < reach).any(0))
        return (slice(rows[0], rows[-1] + 1), slice(cols[0], cols[-1] + 1)) if len(rows) > 1 and len(cols) > 1 else None

    def put(self, sd, col, r=2.0, lift=0.0, melt=0.25, shadow=0.0, dim=1.0, tag=None, glow=0.0, full=1.0, alpha=1.0):
        """r: how far the form rounds off. melt: width of the transition to what is below."""
        v = self._view(sd, max(melt, shadow * 1.6) + 3 / self.s)
        if v is None:
            return
        sd = sd[v]
        col = np.asarray(col, F) * dim
        shade, a = self.shade[v], self.a[v]
        if shadow > 0:
            off = int(shadow * 0.5 * self.s)
            cast = np.pad(sd, ((off, 0), (off, 0)), mode="edge")[:sd.shape[0], :sd.shape[1]]
            shade = np.maximum(shade, smooth(shadow, -shadow * 0.4, cast))
        t = np.clip(-sd / r, 0, 1)
        form = lift + np.sin(t * np.pi / 2) * r * 0.8 * full
        w = np.clip(0.5 - sd / max(melt, 1.0 / self.s), 0, 1).astype(F) * alpha
        first = a < 0.01
        self.z[v] = np.where(sd < melt + 1, mix(self.z[v], form, np.where(first, 1.0, w)), self.z[v])
        k = np.maximum(np.where(first, (sd < 2 / self.s) * 1.0, 0), w).astype(F)
        self.rgb[v] = mix(self.rgb[v], col, k[..., None])
        self.shade[v] = shade * (1 - k)
        self.glow[v] = mix(self.glow[v], glow, k)
        for name in self.tags:
            self.tags[name][v] *= 1 - k
        if tag:
            if tag not in self.tags:
                self.tags[tag] = np.zeros((self.h, self.w), F)
            self.tags[tag][v] = np.maximum(self.tags[tag][v], k)
        self.a[v] = np.maximum(a, np.clip(0.5 - sd * self.s, 0, 1))

    # the three calls of Sheet, so that its recipes can be cast as well

    def add(self, sd, col, bevel=2.0, amount=1.0, shadow=0.0, clip=None, alpha=1.0):
        if alpha <= 0:
            return
        if clip is not None:
            sd = np.maximum(sd, clip)
        v = self._view(sd, 3.0)
        if v is None:
            return
        part = blur(np.clip(sd[v], -9, 9), min(1.3, bevel * 0.3) * self.s * 0.55)  # no sharp corners
        sd = np.full(sd.shape, 1e3, F)
        sd[v] = part
        on = (sd < 0) & (self.a > 0.5)
        under = float(self.z[on].mean()) if on.any() else 0.0
        col = np.asarray(col, F)
        high = amount >= 0.5
        hot = 0.5 if amount <= 0.5 and col[0] > 0.9 and col[0] - col[2] > 0.3 else 0.0
        self.put(sd, col, r=max(bevel * 1.5, 0.3), lift=under + (0.35 * min(bevel, 2.5) if high else -0.15), full=min(max(amount, 0.1), 1.0),
                 melt=min(max(bevel * 0.2, 0.12), 0.4), shadow=max(shadow * 1.25, 0.6 if high and bevel > 0.6 else 0), glow=hot, alpha=alpha)

    def tone(self, sd, col, strength, soft):
        """Glaze. A warm one is the light of a fire and shines on everything around it."""
        super().tone(sd, col, strength * 0.6, soft)
        col = np.asarray(col, F)
        if col[0] > 0.8 and col[0] - col[2] > 0.25 and sd.min() < 0 and soft >= 6:
            j, i = np.unravel_index(np.argmin(sd), sd.shape)
            self.lamps.append((float(self.x[j, i]), float(self.y[j, i]), soft * 1.25, col * np.array([1.0, 0.72, 0.45], F), strength * 2.4))

    def finish(self, rng, stroke=1.0, rough=0.5, keep=0.25, jitter=0.045, relief=0.4):
        return small(self.oil(rng, stroke * 0.5 + 0.17, rough=rough * 0.6, keep=keep, jitter=jitter, relief=min(relief, 0.4)), self.fine)

    def lit(self, rng, vary=1.0):
        """One light for everything: warm from the upper left, cool in the shadows."""
        s = self.s
        inside = self.a > 0.5
        z = blur(self.z, max(1, 0.12 * s))
        gy, gx = np.gradient(z)
        gx, gy = gx * s, gy * s
        norm = np.sqrt(gx * gx + gy * gy + 1)
        key = (gx * 0.52 + gy * 0.66 + 0.54) / norm
        # hollows between the forms
        deep = np.clip((blur(self.z * self.a, 1.1 * s) / np.maximum(blur(self.a, 1.1 * s), 0.05) - self.z) * 0.42, 0, 0.6)
        n = noise(rng, self.h, self.w, 9, 9, 4) - 0.5
        v = key + n * 0.34 * vary - deep - self.shade * 0.42
        v = mix(v, np.floor(v * 6 + n * 1.5) / 6 + 0.08, 0.4)  # planes of a palette knife
        up, dn = smooth(0.5, 1.12, v)[..., None], smooth(0.56, -0.25, v)[..., None]
        c = self.rgb
        hue = noise(rng, self.h, self.w, 7, 7, 3)[..., None] - 0.5
        c = c * (1 + hue * np.array([0.30, 0.05, -0.30]) * vary)
        out = mix(c, np.minimum(c * 1.28 + np.array([0.16, 0.12, 0.05]), 1), up)
        out = mix(out, c * np.array([0.27, 0.25, 0.42]) + np.array([0.02, 0.01, 0.04]), dn)
        # light that comes back from the right, from below
        back = np.clip((-gx * 0.7 - gy * 0.2) / norm - 0.35, 0, 1)[..., None]
        out = out + c * np.array([0.30, 0.36, 0.50]) * back * 0.38
        for x, y, reach, col, power in self.lamps:
            dx, dy = x - self.x, y - self.y
            d = np.hypot(dx, dy)
            facing = np.clip((-gx * dx - gy * dy) / (norm * (d + 1)) + 0.45, 0, 1.3)
            out = out + (c * 0.85 + 0.12) * col * (facing * power * np.exp(-(d / reach) ** 2) * (1 - 0.6 * self.shade))[..., None]
        out = mix(out, self.rgb, np.clip(self.glow, 0, 1)[..., None])
        return np.where(inside[..., None], out, self.rgb)

    def oil(self, rng, stroke=0.45, rough=0.2, keep=0.25, jitter=0.045, relief=0.4):
        ref = np.clip(self.lit(rng), 0, 1)
        rgb_, a = ref * self.a[..., None], self.a
        filled, have = rgb_.copy(), a.copy()
        for r in (2, 6, 18, 50):  # carry the colours outwards so that edges never turn dark
            b, m = blur(rgb_, r), blur(a, r)
            new = np.clip(m * 40, 0, 1) * (1 - have)
            filled += b / np.maximum(m, 1e-4)[..., None] * new[..., None]
            have += new
        ref = np.where(have[..., None] > 0.01, filled / np.maximum(have, 0.01)[..., None], 0.4).astype(F)
        px = self.s * stroke
        flow = flow_from(ref, rng, False, max(2, px * 0.5))
        out = paint(ref, rng, [(px * 7, px * 2.4, 3.0, 0), (px * 4.2, px * 1.3, 3.5, 0.08), (px * 2.2, px * 0.7, 4.0, 0.10)],
                    flow, jitter=jitter, keep=keep, relief=relief, mask=blur(a, px * 2))
        n = noise(rng, self.h, self.w, max(2, int(self.h / px / 1.5)), max(2, int(self.w / px / 1.5)), 3)
        edge = smooth(0.30, 0.70, blur(a, max(1, self.s * 0.1)) + (n - 0.5) * rough)
        return np.concatenate([out, edge[..., None]], axis=2).astype(F)
