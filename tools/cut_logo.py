"""Cuts the name of the game out of tools/logo_source.png, which has a painted checkerboard instead of
transparency, and writes art/logo/logo.png.   python tools/cut_logo.py"""
import os
import struct
import zlib

import numpy as np

from paint import write_png

HERE = os.path.dirname(os.path.abspath(__file__))
SMALLEST_HOLE = 120  # pixels. Smaller bright spots inside the letters are paint
BETWEEN_BLADES = 5  # but in the grass the board shows through much smaller gaps


def read_png(path):
    """8 bit RGB without interlacing, as 0..255 HxWx3."""
    d = open(path, "rb").read()
    at, data = 8, b""
    while at < len(d):
        n, kind = struct.unpack(">I4s", d[at:at + 8])
        if kind == b"IHDR":
            w, h, bits, colours, _, _, lace = struct.unpack(">IIBBBBB", d[at + 8:at + 21])
            assert (bits, colours, lace) == (8, 2, 0), "only plain RGB"
        elif kind == b"IDAT":
            data += d[at + 8:at + 8 + n]
        at += n + 12
    raw = np.frombuffer(zlib.decompress(data), np.uint8).reshape(h, w * 3 + 1)
    out = np.zeros((h, w, 3), np.uint8)
    up = np.zeros((w, 3), np.uint8)
    for y in range(h):
        f, line = raw[y, 0], raw[y, 1:].reshape(w, 3)
        if f == 0:
            up = line
        elif f == 1:
            up = np.cumsum(line, axis=0, dtype=np.uint8)
        elif f == 2:
            up = line + up
        else:
            above, now, left, corner = up.tolist(), line.tolist(), [0, 0, 0], [0, 0, 0]
            for x in range(w):
                u, v = above[x], now[x]
                for c in range(3):
                    a, b, e = left[c], u[c], corner[c]
                    if f == 3:
                        p = (a + b) >> 1
                    else:
                        pa, pb, pc = abs(b - e), abs(a - e), abs(a + b - 2 * e)
                        p = a if pa <= pb and pa <= pc else b if pb <= pc else e
                    v[c] = (v[c] + p) & 255
                left, corner = v, u
            up = np.array(now, np.uint8)
        out[y] = up
    return out


def patches(mask):
    """Number of the connected patch of every pixel (0: none), and the size of each patch."""
    boss, runs, before = [0], [], []

    def find(i):
        while boss[i] != i:
            boss[i] = boss[boss[i]]
            i = boss[i]
        return i

    for y, row in enumerate(mask):
        edge = np.flatnonzero(np.diff(np.concatenate([[0], row.astype(np.int8), [0]]))).reshape(-1, 2).tolist()
        line, k = [], 0
        for a, b in edge:
            i = len(boss)
            boss.append(i)
            while k < len(before) and before[k][1] <= a:
                k += 1
            j = k
            while j < len(before) and before[j][0] < b:
                boss[find(before[j][2])] = find(i)
                j += 1
            line.append((a, b, i))
            runs.append((y, a, b, i))
        before = line
    label = np.zeros(mask.shape, np.int32)
    for y, a, b, i in runs:
        label[y, a:b] = find(i)
    return label, np.bincount(label.ravel())


def near(img, r):
    """Sum over the square with radius r around every pixel."""
    for axis in (0, 1):
        pad = [(r + 1, r) if k == axis else (0, 0) for k in range(img.ndim)]
        s = np.cumsum(np.pad(img, pad), axis=axis, dtype=np.float64)
        n = img.shape[axis]
        img = np.take(s, range(2 * r + 1, 2 * r + 1 + n), axis) - np.take(s, range(n), axis)
    return img


def main():
    img = read_png(os.path.join(HERE, "logo_source.png")).astype(np.float64)
    light, tint = img.mean(2), np.ptp(img, axis=2)
    label, size = patches((light > 180) & (tint <= 12))
    edge = np.unique(np.concatenate([label[0], label[-1], label[:, 0], label[:, -1]]))
    keep = size >= SMALLEST_HOLE
    keep[edge] = True
    keep[0] = False
    r, g, b = img[..., 0], img[..., 1], img[..., 2]
    grass = near(((g - b > 40) & (r - g < 25)).astype(float), 12)
    gaps, gap_size = patches((light > 165) & (tint <= 22) & ~keep[label])
    green = np.bincount(gaps.ravel(), grass.ravel()) / np.maximum(gap_size, 1)
    bright = np.bincount(gaps.ravel(), light.ravel()) / np.maximum(gap_size, 1)
    gap = (gap_size >= BETWEEN_BLADES) & (green > 8) & (bright > 190)
    gap[0] = False
    back = keep[label] | gap[gaps]
    print("holes:", [(int(i), int(size[i])) for i in np.flatnonzero(keep) if i not in edge])

    # colours of the board and of the letter next to each pixel
    solid = near(back.astype(float), 2) == 0
    n = near(back.astype(float), 5)
    board = near(img * back[..., None], 5) / np.maximum(n, 1)[..., None]
    paint, have = np.zeros_like(img), np.zeros(light.shape, bool)
    for r in (3, 6, 12):
        k = near(solid.astype(float), r)
        new = ~have & (k > 0)
        paint[new] = (near(img * solid[..., None], r) / np.maximum(k, 1)[..., None])[new]
        have |= new
    # a dark outline or a blade of grass is darker than the letter: then the pixel itself is the paint
    paint = np.where((have & (light > paint.mean(2)))[..., None], paint, img)
    way = board - paint
    a = np.clip(((board - img) * way).sum(2) / np.maximum((way * way).sum(2), 1), 0, 1)
    a = np.where(solid | (n == 0), 1.0, np.where(back, 0.0, a))
    a = np.where(a < 0.08, 0.0, a)
    colour = np.where((a < 1)[..., None], paint, img)

    # half as large, which also smooths the edge, and without the empty margin
    def half(x):
        return (x[::2, ::2] + x[1::2, ::2] + x[::2, 1::2] + x[1::2, 1::2]) / 4

    small = half(a)
    colour = half(colour * a[..., None]) / np.maximum(small, 1e-6)[..., None] / 255
    label, size = patches(small > 0)
    small = np.where((size >= 30)[label], small, 0)  # crumbs of the board
    ys, xs = np.flatnonzero((small > 0).any(1)), np.flatnonzero((small > 0).any(0))
    cut = np.dstack([colour, small])[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1]
    cut = np.pad(cut, ((2, 2), (2, 2), (0, 0)))
    write_png(os.path.join(HERE, "..", "art", "logo", "logo.png"), cut)
    print("art/logo/logo.png", cut.shape[1], "x", cut.shape[0])


if __name__ == "__main__":
    main()
