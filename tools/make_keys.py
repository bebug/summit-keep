"""Draws the buttons of an Xbox controller as a small colour font, art/ui/keys.ttf.

A font, so that they can stand in the middle of any text of the game, at any size. Each symbol is a stack
of flat shapes (tables COLR and CPAL). The characters are named in src/keys.gd.
"""
import math
import os
import struct

INK, CREAM, GREEN, RED, BLUE, YELLOW, GREY = range(7)
PALETTE = ["2a1c14", "fff4dc", "4f9a3a", "c63d34", "3a72b8", "e09a1e", "6b5648"]
MID = 350  # height of the middle of a symbol above the line, 1000 is the size of the font


def disc(x, y, r, n=40):
    return [(x + r * math.cos(-math.tau * k / n), y + r * math.sin(-math.tau * k / n)) for k in range(n)]


def turned(shape):
    """Always clockwise, so that shapes on top of each other do not cut holes."""
    area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(shape, shape[1:] + shape[:1]))
    return shape if area < 0 else shape[::-1]


def ring(x, y, r, wide):
    return [disc(x, y, r), disc(x, y, r - wide)[::-1]]


def line(points, wide):
    out = [disc(x, y, wide / 2, 14) for x, y in points]
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        far = math.hypot(bx - ax, by - ay)
        nx, ny = (ay - by) / far * wide / 2, (bx - ax) / far * wide / 2
        out.append(turned([(ax + nx, ay + ny), (bx + nx, by + ny), (bx - nx, by - ny), (ax - nx, ay - ny)]))
    return out


def rounded(x0, y0, x1, y1, low, high):
    """Box with its own radius for the lower and the upper corners."""
    pts = []
    for cx, cy, r, start in [(x1 - high, y1 - high, high, 0), (x0 + high, y1 - high, high, 1), (x0 + low, y0 + low, low, 2), (x1 - low, y0 + low, low, 3)]:
        pts += [(cx + r * math.cos((start + k / 8) * math.pi / 2), cy + r * math.sin((start + k / 8) * math.pi / 2)) for k in range(9)]
    return turned(pts)


def bow(cx, cy, rx, ry):
    return [(cx + rx * math.sin(k * math.pi / 8), cy + ry * math.cos(k * math.pi / 8)) for k in range(9)]


# strokes in a box from 0,0 to 1,1
LETTERS = {
    "A": [[(0, 0), (0.5, 1), (1, 0)], [(0.2, 0.36), (0.8, 0.36)]],
    "B": [[(0.55, 1), (0.08, 1), (0.08, 0), (0.6, 0)], [(0.08, 0.53), (0.55, 0.53)], bow(0.55, 0.765, 0.33, 0.235), bow(0.6, 0.265, 0.38, 0.265)],
    "X": [[(0.02, 0), (0.98, 1)], [(0.02, 1), (0.98, 0)]],
    "Y": [[(0, 1), (0.5, 0.48), (1, 1)], [(0.5, 0.48), (0.5, 0)]],
    "L": [[(0.12, 1), (0.12, 0), (0.92, 0)]],
    "R": [[(0.08, 0), (0.08, 1), (0.55, 1)], [(0.08, 0.46), (0.55, 0.46)], bow(0.55, 0.73, 0.35, 0.27), [(0.5, 0.46), (0.95, 0)]],
    "T": [[(0, 1), (1, 1)], [(0.5, 1), (0.5, 0)]],
}


def letter(c, x, y, w, h, wide):
    """Around its middle."""
    out = []
    for s in LETTERS[c]:
        out += line([(x + (u - 0.5) * w, y + (v - 0.5) * h) for u, v in s], wide)
    return out


def face(c, color):
    return 1080, [(INK, [disc(540, MID, 520)]), (color, [disc(540, MID, 450)]), (CREAM, letter(c, 540, MID, 400, 500, 118))]


def shoulder(words, low, high):
    return 1400, [(INK, [rounded(30, MID - 420, 1370, MID + 420, low, high)]), (GREY, [rounded(90, MID - 360, 1310, MID + 360, low - 50, high - 60)]),
                  (CREAM, letter(words[0], 430, MID, 330, 440, 108) + letter(words[1], 965, MID, 340, 440, 108))]


def stick(c):
    return 1080, [(INK, [disc(540, MID, 520)]), (CREAM, ring(540, MID, 440, 60)), (GREY, [disc(540, MID, 340)]), (CREAM, letter(c, 540, MID, 230, 330, 96))]


def pushed(c):
    """A stick that is pressed down."""
    y = MID - 130
    arrow = [turned([(540, MID + 270), (330, MID + 530), (750, MID + 530)])]
    return 1080, [(INK, [disc(540, y, 390)] + arrow), (CREAM, ring(540, y, 325, 50)), (GREY, [disc(540, y, 250)]), (CREAM, letter(c, 540, y, 180, 260, 84))]


def cross():
    a, b = 175, 500
    m = 540
    arms = [rounded(m - a, MID - b, m + a, MID + b, 70, 70), rounded(m - b, MID - a, m + b, MID + a, 70, 70)]
    tips = []
    for dx, dy in [(0, 1), (1, 0), (0, -1), (-1, 0)]:
        x, y = m + dx * 400, MID + dy * 400
        tips.append(turned([(x, y), (x - dx * 120 + dy * 95, y - dy * 120 + dx * 95), (x - dx * 120 - dy * 95, y - dy * 120 - dx * 95)]))
    return 1080, [(INK, arms), (CREAM, tips)]


def small(shapes):
    return 1080, [(INK, [disc(540, MID, 520)]), (GREY, [disc(540, MID, 450)])] + shapes


def frame(x0, y0, x1, y1):
    return line([(x0, y0), (x1, y0), (x1, y1), (x0, y1), (x0, y0)], 66)


SIGNS = [
    face("A", GREEN), face("B", RED), face("X", BLUE), face("Y", YELLOW),
    shoulder("LB", 130, 300), shoulder("RB", 130, 300), shoulder("LT", 110, 400), shoulder("RT", 110, 400),
    stick("L"), stick("R"), cross(),
    small([(CREAM, frame(330, MID - 60, 620, MID + 210)), (GREY, [rounded(440, MID - 220, 760, MID + 80, 10, 10)]), (CREAM, frame(460, MID - 200, 750, MID + 70))]),
    small([(CREAM, sum((line([(330, MID + d), (750, MID + d)], 80) for d in (-170, 0, 170)), []))]),
    pushed("R"), pushed("L"),
]


def outline(shapes):
    pts = [(round(x), round(y)) for s in shapes for x, y in s]
    if not pts:
        return b"", (0, 0, 0, 0)
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    box = (min(xs), min(ys), max(xs), max(ys))
    out = struct.pack(">h4h", len(shapes), *box)
    end = -1
    for s in shapes:
        end += len(s)
        out += struct.pack(">H", end)
    out += struct.pack(">H", 0) + b"\x01" * len(pts)
    for axis in (xs, ys):
        out += b"".join(struct.pack(">h", b - a) for a, b in zip([0] + axis, axis))
    return out + b"\0" * (-len(out) % 4), box


def make(path):
    glyphs, wide, layers, bases = [[]], [500], [], []
    first = 1 + len(SIGNS)
    parts = []
    for n, (w, stack) in enumerate(SIGNS):
        glyphs.append(sum((s for _, s in stack), []))  # what a program without colours would show
        wide.append(w)
        bases.append((1 + n, len(layers), len(stack)))
        for color, shapes in stack:
            layers.append((first + len(parts), color))
            parts.append((shapes, w))
    glyphs += [p[0] for p in parts]
    wide += [p[1] for p in parts]
    glyf, loca, boxes = b"", [0], []
    for g in glyphs:
        data, box = outline(g)
        glyf += data
        loca.append(len(glyf))
        boxes.append(box)
    n = len(glyphs)
    whole = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
    most = max(sum(len(s) for s in g) for g in glyphs)
    code = 0xE000
    cmap = struct.pack(">HHHHI", 0, 1, 3, 1, 12) + struct.pack(">7H", 4, 32, 0, 4, 4, 1, 0)
    cmap += struct.pack(">2HH2H2H2H", code + len(SIGNS) - 1, 0xFFFF, 0, code, 0xFFFF, (1 - code) & 0xFFFF, 1, 0, 0)
    names = [(1, "Summit Keep Keys"), (2, "Regular"), (4, "Summit Keep Keys"), (6, "SummitKeepKeys")]
    words, records = b"", b""
    for k, t in names:
        t = t.encode("utf-16-be")
        records += struct.pack(">6H", 3, 1, 0x409, k, len(t), len(words))
        words += t
    colr = struct.pack(">HHIIH", 0, len(bases), 14, 14 + 6 * len(bases), len(layers))
    colr += b"".join(struct.pack(">3H", *b) for b in bases) + b"".join(struct.pack(">2H", *l) for l in layers)
    cpal = struct.pack(">4HIH", 0, len(PALETTE), 1, len(PALETTE), 14, 0)
    for c in PALETTE:
        cpal += bytes([int(c[4:6], 16), int(c[2:4], 16), int(c[0:2], 16), 255])
    os2 = struct.pack(">HhHHH", 4, 1000, 400, 5, 0) + struct.pack(">10h", *[0] * 10) + struct.pack(">h", 0) + bytes(10) + bytes(16) + b"SKEP"
    os2 += struct.pack(">3H", 64, code, code + len(SIGNS) - 1) + struct.pack(">3h2H", 800, -200, 0, 900, 200) + bytes(8) + struct.pack(">2h3H", 500, 700, 0, 32, 1)
    tables = {
        "OS/2": os2, "cmap": cmap, "glyf": glyf, "COLR": colr, "CPAL": cpal,
        "loca": struct.pack(">%dI" % len(loca), *loca),
        "head": struct.pack(">IIIIHHQQ4hHHhhh", 0x10000, 0x10000, 0, 0x5F0F3CF5, 0, 1000, 0, 0, *whole, 0, 8, 2, 1, 0),
        "hhea": struct.pack(">I3hH3h3h4hhH", 0x10000, 800, -200, 0, max(wide), 0, 0, whole[2], 1, 0, 0, 0, 0, 0, 0, 0, n),
        "hmtx": b"".join(struct.pack(">Hh", w, b[0]) for w, b in zip(wide, boxes)),
        "maxp": struct.pack(">I14H", 0x10000, n, most, max(len(g) for g in glyphs), 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0),
        "name": struct.pack(">3H", 0, len(names), 6 + len(records)) + records + words,
        "post": struct.pack(">IIhhIIIII", 0x30000, 0, 0, 0, 0, 0, 0, 0, 0),
    }

    def total(b):
        b += b"\0" * (-len(b) % 4)
        return sum(struct.unpack(">%dI" % (len(b) // 4), b)) & 0xFFFFFFFF

    def build(tabs):
        count = len(tabs)
        power = 2 ** int(math.log2(count))
        out = struct.pack(">I4H", 0x10000, count, power * 16, int(math.log2(power)), (count - power) * 16)
        at = 12 + 16 * count
        body = b""
        for tag in sorted(tabs):
            d = tabs[tag]
            out += tag.encode() + struct.pack(">3I", total(d), at + len(body), len(d))
            body += d + b"\0" * (-len(d) % 4)
        return out + body

    fix = (0xB1B0AFBA - total(build(tables))) & 0xFFFFFFFF
    tables["head"] = tables["head"][:8] + struct.pack(">I", fix) + tables["head"][12:]
    with open(path, "wb") as f:
        f.write(build(tables))


if __name__ == "__main__":
    make(os.path.join(os.path.dirname(__file__), "..", "art", "ui", "keys.ttf"))
