"""Small oil-paint engine: shaded shapes, brush strokes, impasto light, PNG output. Needs numpy only."""
import struct
import zlib

import numpy as np

F = np.float32


def write_png(path, img):
    """img: float array HxWx3 or HxWx4, 0..1."""
    a = (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)
    h, w, c = a.shape
    raw = np.concatenate([np.zeros((h, 1), np.uint8), a.reshape(h, w * c)], axis=1).tobytes()

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

    head = struct.pack(">IIBBBBB", w, h, 8, 6 if c == 4 else 2, 0, 0, 0)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", head) + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


def read_png(path):
    """8 bit PNG as float array HxWx4, 0..1."""
    with open(path, "rb") as f:
        raw = f.read()
    if raw[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("%s is not a PNG file, save it as PNG first" % path)
    at, data, palette, clear = 8, b"", None, b""
    while at < len(raw):
        size, kind = struct.unpack(">I4s", raw[at:at + 8])
        body = raw[at + 8:at + 8 + size]
        if kind == b"IHDR":
            w, h, depth, mode, _, _, laced = struct.unpack(">IIBBBBB", body)
        elif kind == b"IDAT":
            data += body
        elif kind == b"PLTE":
            palette = np.frombuffer(body, np.uint8).reshape(-1, 3)
        elif kind == b"tRNS":
            clear = body
        at += size + 12
    if depth not in (8, 16) or laced:
        raise ValueError("%s: save it as a plain 8 bit PNG" % path)
    c = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[mode]
    n = c * depth // 8
    rows = np.frombuffer(zlib.decompress(data), np.uint8).reshape(h, w * n + 1)
    out = np.zeros((h, w * n), np.uint8)
    last = np.zeros(w * n, np.uint8)
    for y in range(h):
        kind, line = rows[y, 0], rows[y, 1:].copy()
        if kind == 1:
            line = np.cumsum(line.reshape(w, n), 0, dtype=np.uint8).reshape(-1)
        elif kind == 2:
            line += last
        elif kind in (3, 4):
            cur, up = line.tolist(), last.tolist()
            for i in range(w * n):
                a, b = cur[i - n] if i >= n else 0, up[i]
                if kind == 3:
                    cur[i] = (cur[i] + (a + b) // 2) & 255
                else:
                    d = up[i - n] if i >= n else 0
                    pa, pb, pc = abs(b - d), abs(a - d), abs(a + b - 2 * d)
                    cur[i] = (cur[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else d)) & 255
            line = np.array(cur, np.uint8)
        out[y] = last = line
    img = out.reshape(h, w, n)[..., ::depth // 8]
    if mode == 3:
        a = np.full(256, 255, np.uint8)
        a[:len(clear)] = np.frombuffer(clear, np.uint8)
        img = np.dstack([palette[img[..., 0]], a[img[..., 0]]])
    elif c < 3:
        img = np.dstack([img[..., :1]] * 3 + [img[..., 1:] if c == 2 else np.full((h, w, 1), 255, np.uint8)])
    elif c == 3:
        img = np.dstack([img, np.full((h, w, 1), 255, np.uint8)])
    return img.astype(F) / 255


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return a + (b - a) * t


def blur(img, r, wrap=False):
    """Three box blurs, close to a gaussian of radius r."""
    r = int(r)
    if r < 1:
        return img
    out = img
    mode = "wrap" if wrap else "edge"
    for _ in range(3):
        for ax in (0, 1):
            pad = [(0, 0)] * out.ndim
            pad[ax] = (r + 1, r)
            c = np.cumsum(np.pad(out, pad, mode=mode), axis=ax, dtype=np.float64)
            n = out.shape[ax]
            hi = np.take(c, np.arange(2 * r + 1, 2 * r + 1 + n), axis=ax)
            lo = np.take(c, np.arange(0, n), axis=ax)
            out = ((hi - lo) / (2 * r + 1)).astype(F)
    return out


def noise(rng, h, w, fy, fx, octaves=4):
    """Tileable value noise, 0..1. fy, fx: lattice cells over the image."""
    out = np.zeros((h, w), F)
    amp, total = 1.0, 0.0
    for _ in range(octaves):
        g = rng.random((fy, fx)).astype(F)
        y = np.arange(h) * fy / h
        x = np.arange(w) * fx / w
        y0, x0 = y.astype(int), x.astype(int)
        ty, tx = smooth(0, 1, y - y0)[:, None], smooth(0, 1, x - x0)[None, :]
        y1, x1 = (y0 + 1) % fy, (x0 + 1) % fx
        row0 = mix(g[np.ix_(y0, x0)], g[np.ix_(y0, x1)], tx)
        row1 = mix(g[np.ix_(y1, x0)], g[np.ix_(y1, x1)], tx)
        out += (amp * mix(row0, row1, ty)).astype(F)
        total += amp
        amp *= 0.5
        fy, fx = min(fy * 2, h), min(fx * 2, w)
    return out / total


# --- brush strokes

ANGLES = 32


def make_brush(rng, length, width):
    """Stamps for all angles: list of (alpha, height)."""
    n = 64
    bristle = np.convolve(np.pad(rng.random(n), 2, mode="wrap"), [0.2, 0.6, 0.2], "same")[2:-2]
    ends = 0.62 + 0.38 * np.convolve(np.pad(rng.random(n), 2, mode="wrap"), [0.3, 0.4, 0.3], "same")[2:-2]
    r = int(np.ceil(np.hypot(length, width) / 2)) + 1
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1].astype(F)
    bend = rng.uniform(-0.25, 0.25)
    stamps = []
    for k in range(ANGLES):
        a = 2 * np.pi * k / ANGLES
        u = (xx * np.cos(a) + yy * np.sin(a)) / (length / 2)
        v = (-xx * np.sin(a) + yy * np.cos(a)) / (width / 2) + bend * (u * u - 0.4)
        i = np.clip(((v + 1) * 0.5 * (n - 1)).astype(int), 0, n - 1)
        soft_u, soft_v = 3.0 / length, 2.4 / width
        alpha = smooth(0, soft_u * 2, ends[i] - np.abs(u)) * smooth(0, soft_v * 2, 1 - np.abs(v))
        alpha = alpha * (0.72 + 0.28 * smooth(0.25, 0.6, bristle[i] - 0.25 * np.clip(u, 0, 1)))
        height = alpha * (0.35 + 0.65 * bristle[i]) * (0.8 + 0.35 * np.abs(v) + 0.25 * u)
        stamps.append((alpha.astype(F), height.astype(F)))
    return r, stamps


def flow_from(ref, rng, wrap, size=6, fine=1):
    """Strokes follow the forms: along edges where there are some, else along a slow noise."""
    lum = blur(ref.mean(axis=2), size, wrap)
    gy, gx = np.gradient(lum, 1.0 / fine)
    h, w = lum.shape
    wander = noise(rng, h, w, 3, 3, 2) * 4.0 * np.pi
    strength = smooth(0.0008, 0.005, np.hypot(gx, gy))
    a = np.arctan2(gy, gx) + np.pi / 2
    # blend as doubled angles, a stroke has no direction
    c = mix(np.cos(wander), np.cos(2 * a), strength)
    s = mix(np.sin(wander), np.sin(2 * a), strength)
    return np.arctan2(s, c) / 2


def paint(ref, rng, layers, angle, wrap=False, jitter=0.05, keep=0.0, relief=0.5, mask=None):
    """Repaints ref with strokes. layers: (length, width, coverage, error threshold) from coarse to fine."""
    h, w, _ = ref.shape
    canvas = blur(ref, layers[0][1] / 2, wrap).copy()
    bump = np.zeros((h, w), F)
    for length, width, cover, limit in layers:
        brushes = [make_brush(rng, length * rng.uniform(0.8, 1.2), width * rng.uniform(0.8, 1.2)) for _ in range(5)]
        src = blur(ref, width / 5, wrap)
        count = int(cover * h * w / (length * width))
        xs, ys = rng.integers(0, w, count), rng.integers(0, h, count)
        if limit > 0:
            err = blur(np.abs(canvas - ref).sum(axis=2), max(1, width / 4), wrap)
            ok = err[ys, xs] > limit * rng.uniform(0.6, 1.4, count)
            xs, ys = xs[ok], ys[ok]
        if mask is not None:
            ok = mask[ys, xs] > 0.02
            xs, ys = xs[ok], ys[ok]
        cols = src[ys, xs] * (1 + rng.normal(0, jitter, (len(xs), 1))) + rng.normal(0, jitter * 0.35, (len(xs), 3))
        turn = angle[ys, xs] + rng.normal(0, 0.22, len(xs))
        ks = np.round(turn / (2 * np.pi) * ANGLES).astype(int) % ANGLES
        flip = rng.random(len(xs)) < 0.5
        ks = np.where(flip, (ks + ANGLES // 2) % ANGLES, ks)
        for n in range(len(xs)):
            r, stamps = brushes[n % 5]
            al, hi = stamps[ks[n]]
            col = cols[n].astype(F)
            px = [xs[n]]
            py = [ys[n]]
            if wrap:
                px += [xs[n] + w] if xs[n] < r else ([xs[n] - w] if xs[n] >= w - r else [])
                py += [ys[n] + h] if ys[n] < r else ([ys[n] - h] if ys[n] >= h - r else [])
            for cx in px:
                for cy in py:
                    x0, x1, y0, y1 = max(cx - r, 0), min(cx + r + 1, w), max(cy - r, 0), min(cy + r + 1, h)
                    if x0 >= x1 or y0 >= y1:
                        continue
                    sl = (slice(y0 - cy + r, y1 - cy + r), slice(x0 - cx + r, x1 - cx + r))
                    a = al[sl]
                    part = canvas[y0:y1, x0:x1]
                    part += (col - part) * a[..., None]
                    b = bump[y0:y1, x0:x1]
                    b += (hi[sl] - b) * a
    out = mix(canvas, ref, keep)
    if relief > 0:
        if wrap:
            gx = np.roll(bump, -1, 1) - np.roll(bump, 1, 1)
            gy = np.roll(bump, -1, 0) - np.roll(bump, 1, 0)
        else:
            gy, gx = np.gradient(bump)
            gx, gy = gx * 2, gy * 2
        lit = np.clip(gx * 0.6 + gy * 0.8, -0.5, 0.5)
        out = out * (1 + relief * lit[..., None]) + np.clip(lit - 0.12, 0, 1)[..., None] * relief * 0.18
    return np.clip(out, 0, 1).astype(F)


# --- shapes as signed distances

LIGHT = np.array([-0.5, -0.68, 0.54])


class Sheet:
    """Canvas in game units with the origin at (ox, oy); y points down."""

    def __init__(self, w, h, ox, oy, scale):
        self.s = scale
        self.w, self.h = int(w * scale), int(h * scale)
        yy, xx = np.mgrid[0:self.h, 0:self.w].astype(F)
        self.x = (xx + 0.5) / scale - ox
        self.y = (yy + 0.5) / scale - oy
        self.rgb = np.zeros((self.h, self.w, 3), F)
        self.a = np.zeros((self.h, self.w), F)

    def _local(self, x0, y0, x1, y1, fn):
        """Evaluates a distance only around the shape; far away it is simply large."""
        ox, oy = self.x[0, 0], self.y[0, 0]
        m = 7.0
        i0, i1 = (int(np.clip((v - ox) * self.s, 0, self.w)) for v in (x0 - m, x1 + m))
        j0, j1 = (int(np.clip((v - oy) * self.s, 0, self.h)) for v in (y0 - m, y1 + m))
        out = np.full(self.x.shape, 1e3, F)
        if i1 > i0 and j1 > j0:
            out[j0:j1, i0:i1] = fn(self.x[j0:j1, i0:i1], self.y[j0:j1, i0:i1])
        return out

    def circle(self, cx, cy, r):
        return self._local(cx - r, cy - r, cx + r, cy + r, lambda x, y: np.hypot(x - cx, y - cy) - r)

    def ellipse(self, cx, cy, rx, ry):
        return self._local(cx - rx, cy - ry, cx + rx, cy + ry,
                           lambda x, y: (np.hypot((x - cx) / rx, (y - cy) / ry) - 1) * min(rx, ry))

    def line(self, ax, ay, bx, by, r, r2=None):
        def fn(x, y):
            dx, dy = bx - ax, by - ay
            t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy + 1e-9), 0, 1)
            return np.hypot(x - ax - t * dx, y - ay - t * dy) - (r if r2 is None else mix(r, r2, t))
        return self._local(min(ax, bx) - r, min(ay, by) - r, max(ax, bx) + r, max(ay, by) + r, fn)

    def poly(self, pts):
        def fn(x, y):
            d = np.full(x.shape, 1e9, F)
            inside = np.zeros(x.shape, bool)
            for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
                dx, dy = bx - ax, by - ay
                t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy + 1e-9), 0, 1)
                d = np.minimum(d, np.hypot(x - ax - t * dx, y - ay - t * dy))
                if ay != by:
                    inside ^= ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / (by - ay) + ax)
            return np.where(inside, -d, d)
        xs, ys = [p[0] for p in pts], [p[1] for p in pts]
        return self._local(min(xs), min(ys), max(xs), max(ys), fn)

    def box(self, x, y, w, h, r=0.0):
        def fn(gx, gy):
            qx = np.abs(gx - x - w / 2) - w / 2 + r
            qy = np.abs(gy - y - h / 2) - h / 2 + r
            return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r
        return self._local(x, y, x + w, y + h, fn)

    def arch(self, cx, w, h, foot=0.0):
        r = min(w * 0.5, h * 0.55)
        pts = [(cx - w / 2, foot)]
        for k in range(17):
            a = np.pi + np.pi * k / 16
            pts.append((cx + np.cos(a) * w / 2, -(h - r) + np.sin(a) * r))
        pts.append((cx + w / 2, foot))
        return self.poly(pts)

    def add(self, sd, col, bevel=2.0, amount=1.0, shadow=0.0, clip=None, alpha=1.0):
        """Rounded, lit shape. shadow: size of the soft shadow it throws on what is below."""
        if clip is not None:
            sd = np.maximum(sd, clip)
        col = np.asarray(col, F)
        reach = max(shadow * 1.6, bevel) + 3 / self.s
        rows, cols = np.flatnonzero((sd < reach).any(1)), np.flatnonzero((sd < reach).any(0))
        if len(rows) < 2 or len(cols) < 2:
            return
        view = (slice(rows[0], rows[-1] + 1), slice(cols[0], cols[-1] + 1))
        sd, under = sd[view], self.rgb[view]
        if shadow > 0:
            off = int(shadow * 0.45 * self.s)
            cast = np.pad(sd, ((off, 0), (off, 0)), mode="edge")[:sd.shape[0], :sd.shape[1]]
            under = under * (1 - 0.55 * smooth(shadow, -shadow * 0.3, cast))[..., None]
        t = np.clip(-sd / bevel, 0, 1)
        dome = np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1)) * bevel * 0.9
        gy, gx = np.gradient(blur(dome.astype(F), 0.1 * bevel * self.s))
        gx, gy = gx * self.s, gy * self.s
        lit = (-gx * LIGHT[0] - gy * LIGHT[1] + LIGHT[2]) / np.sqrt(gx * gx + gy * gy + 1)
        flat = LIGHT[2]
        up = np.clip((lit - flat) / (1 - flat), 0, 1)[..., None] * amount
        dn = np.clip((flat - lit) / (1 + flat), 0, 1)[..., None] * amount
        shade = mix(col, np.minimum(col * 1.35 + np.array([0.13, 0.10, 0.04]), 1), up)
        shade = mix(shade, col * np.array([0.30, 0.28, 0.42]), np.clip(dn * 1.5, 0, 1))
        cover = (np.clip(0.5 - sd * self.s, 0, 1) * alpha)[..., None].astype(F)
        self.rgb[view] = mix(under, shade, cover)
        self.a[view] = np.maximum(self.a[view], cover[..., 0])

    def tone(self, sd, col, strength, soft):
        """Glaze: tints what is already painted, without adding a shape."""
        k = (smooth(soft, -soft * 0.2, sd) * strength)[..., None]
        self.rgb = mix(self.rgb, np.asarray(col, F), k).astype(F)

    def finish(self, rng, stroke=1.0, rough=0.5, keep=0.22, jitter=0.05, relief=0.5):
        """Oil version with transparent background."""
        rgb, a = self.rgb * self.a[..., None], self.a
        filled, have = self.rgb * self.a[..., None], self.a.copy()
        for r in (2, 6, 18, 50):  # carry the colours outwards so that edges never turn dark
            b, m = blur(rgb, r), blur(a, r)
            c = b / np.maximum(m, 1e-4)[..., None]
            new = np.clip(m * 40, 0, 1) * (1 - have)
            filled += c * new[..., None]
            have += new
        ref = np.where(have[..., None] > 0.01, filled / np.maximum(have, 0.01)[..., None], rgb.sum((0, 1)) / max(a.sum(), 1)).astype(F)
        px = self.s * stroke
        flow = flow_from(ref, rng, False, max(2, px * 0.4))
        out = paint(ref, rng, [(px * 6, px * 2.2, 3.0, 0), (px * 3.4, px * 1.2, 3.5, 0.10), (px * 1.9, px * 0.7, 4.0, 0.12)],
                    flow, jitter=jitter, keep=keep, relief=relief, mask=blur(a, px * 2))
        n = noise(rng, self.h, self.w, max(2, int(self.h / px / 1.3)), max(2, int(self.w / px / 1.3)), 3)
        edge = smooth(0.32, 0.68, blur(a, max(1, self.s * 0.12)) + (n - 0.5) * rough)
        return np.concatenate([out, edge[..., None]], axis=2)
