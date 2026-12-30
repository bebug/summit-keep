"""Lets a picture AI repaint everything in the game: templates out, results back in.
Usage: python tools/ai_sheet.py export [name ...]   paints the templates and their prompts into art/ai/templates/
       python tools/ai_sheet.py import [name ...]   reads art/ai/results/*.png, writes the pictures of the game
Names are those of the templates, for example forge or scout. Without a name all of them are done.

The import finds the background colour, cuts the pictures out, moves and scales each one to the place it has
in the template and gives them to the game. make_art.py leaves its results alone like everything painted by
hand, --force brings the old pictures back. What is on which template stands in ai_pages.py."""
import json
import os
import shutil
import sys
import zlib
from functools import lru_cache
from multiprocessing import Pool

import numpy as np

import figures
import make_art
from cast import rgb, small
from ai_pages import ORDER, PAGES, PART_TINTED, TINTED
from paint import F, blur, mix, read_png, smooth, write_png

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art")
OUT, IN = os.path.join(ROOT, "ai", "templates"), os.path.join(ROOT, "ai", "results")
GAME = os.path.join(ROOT, "sprites")
W, H = 1536, 1024
CW, CH, U = 384, 512, 14  # one cell of a sheet, pixels per unit
LEFT, TOP = 11, 31  # units from the corner of a cell to the feet
KEY = rgb("ff00ff")
BLUE = rgb("2f6fe0")
SHEETS = {"dwarf_walk": [("walk", k) for k in range(8)], "dwarf_swing": [("swing", k) for k in range(8)],
          "dwarf_other": [("stand", k) for k in range(4)] + [("climb", k) for k in range(4)],
          "dwarf_work": [("stir", k) for k in range(4)] + [("drink", k) for k in range(4)]}


def to_cell(img, fill=0.0):
    """From the canvas of a frame to a cell of the sheet."""
    x, y = (figures.OX - LEFT) * U, (TOP - figures.OY) * U
    out = np.full((CH, CW) + img.shape[2:], fill, F)
    part = img[:CH - y, x:x + CW]
    out[y:y + part.shape[0], :part.shape[1]] = part
    return out


def cell(job):
    action, k, painted = job
    s = figures.dwarf(figures.dwarf_poses()[action][k], False, U)
    if not painted:
        tags = {n: to_cell(np.asarray(s.tags[n], F)) for n in ("cloth", "beard", "hand")}
        tags["apron"] = to_cell(np.asarray(figures.dwarf(figures.dwarf_poses()[action][k], True, U).tags["apron"], F))
        return tags, to_cell(s.a)
    m = s.tags["cloth"][..., None]
    s.rgb = mix(s.rgb, s.rgb.mean(2, keepdims=True) / 0.79 * BLUE, m).astype(F)
    pic = to_cell(s.oil(np.random.default_rng(21), 0.36, rough=0.12))
    return pic[..., :3] * pic[..., 3:] + KEY * (1 - pic[..., 3:])


# --- back again

def sample(img, ys, xs):
    """Bilinear lookup at these rows and columns."""
    h, w = img.shape[:2]
    ys, xs = np.clip(ys, 0, h - 1.001), np.clip(xs, 0, w - 1.001)
    y0, x0 = ys.astype(int), xs.astype(int)
    fy, fx = (ys - y0)[:, None, None].astype(F), (xs - x0)[None, :, None].astype(F)
    y1, x1 = np.minimum(y0 + 1, h - 1), np.minimum(x0 + 1, w - 1)
    return mix(mix(img[np.ix_(y0, x0)], img[np.ix_(y0, x1)], fx), mix(img[np.ix_(y1, x0)], img[np.ix_(y1, x1)], fx), fy)


def resize(img, h, w):
    n = int(np.floor(img.shape[0] / h / 1.5))
    if n > 0:  # smooth first, so that nothing flickers
        img = blur(img, n)
    return sample(img, (np.arange(h) + 0.5) * img.shape[0] / h - 0.5, (np.arange(w) + 0.5) * img.shape[1] / w - 0.5)


@lru_cache(2)
def read_once(name):
    return read_png(os.path.join(IN, name + ".png"))


def result(name):
    return read_once(name).copy()


def load(name, size=(W, H)):
    """A result on the size of its template."""
    W, H = size
    img = result(name)
    h, w = img.shape[:2]
    if abs(w / h - W / H) > 0.02:
        print("  %s: %d x %d has other proportions than the template (%d x %d), stretched to fit" % (name, w, h, W, H))
    return cut_out(resize(img, H, W))


def cut_out(img):
    """Background to transparency, and its colour out of the soft edges."""
    if img[:6, :, 3].mean() < 0.1:
        return img  # is transparent already
    rim = np.concatenate([img[:6].reshape(-1, 4), img[-6:].reshape(-1, 4), img[:, :6].reshape(-1, 4), img[:, -6:].reshape(-1, 4)])
    back = np.median(rim[:, :3], 0)
    c = img[..., :3]
    if min(back[0], back[2]) - back[1] > 0.4:  # magenta, as asked for
        most = min(back[0], back[2]) - back[1]
        m = (np.minimum(c[..., 0], c[..., 2]) - c[..., 1]) / most
        # Only the rim of a figure may be half transparent, violet cloth in the middle of it is not.
        # How much magenta the figure has by itself shows a little further in.
        near = blur((m > 0.55).astype(F), 3)
        inner = (near < 0.01).astype(F)
        have = blur(inner, 5)
        base = np.clip(blur(np.clip(m, 0, 1).astype(F) * inner, 5) / np.maximum(have, 0.01), 0, 0.6) * smooth(0.0, 0.05, have)
        a = 1 - np.clip((m - base) / (1 - base), 0, 1) * smooth(0.0, 0.05, near)
        a = np.clip((a - 0.06) / 0.90, 0, 1)
    else:
        a = smooth(0.06, 0.22, np.sqrt(((c - back) ** 2).sum(2)))
    a = a[..., None].astype(F)
    col = np.clip((c - back * (1 - a)) / np.maximum(a, 0.08), 0, 1)
    return np.concatenate([np.where(a > 0.02, col, 0), a], 2).astype(F)


def extent(a):
    """Box around the figure; single specks do not count."""
    solid = blur(a, 2) > 0.5
    ys, xs = np.flatnonzero(solid.sum(1) > 5), np.flatnonzero(solid.sum(0) > 5)
    return None if len(ys) < 20 or len(xs) < 20 else (ys[0], ys[-1] + 1, xs[0], xs[-1] + 1)


def split(pic, tags):
    """Layers for the game: everything, coat and beard in grey to be tinted, hands."""
    c, a = pic[..., :3], pic[..., 3]
    most, least = c.max(2), c.min(2)
    sat = (most - least) / np.maximum(most, 0.05)
    grey = c @ np.array([0.30, 0.45, 0.25], F)
    blue = smooth(0.02, 0.12, c[..., 2] - np.maximum(c[..., 0], c[..., 1] * 0.96)) * smooth(0.22, 0.42, sat)
    near = {n: smooth(0.02, 0.3, blur(tags[n], 10)) for n in tags}
    cloth = blue * smooth(0.0, 0.05, blur(tags["cloth"], 26))
    beard = smooth(0.42, 0.25, sat) * smooth(0.16, 0.32, most) * near["beard"] * (1 - cloth)
    skin = smooth(0.02, 0.10, c[..., 0] - c[..., 2]) * smooth(0.3, 0.45, most)
    hand = skin * near["hand"]
    body = pic.copy()
    for m, light in ((cloth, 0.92), (beard, 0.95)):
        sure = (m > 0.6) & (a > 0.6)
        level = np.percentile(grey[sure], 93) if sure.sum() > 50 else 0.8  # the light parts stay below white
        tone = np.clip(grey / max(level, 0.05) * light, 0, 1)[..., None] * np.ones(3, F)
        body[..., :3] = mix(body[..., :3], tone, m[..., None])
    out = [np.dstack([body[..., :3], a * m]).astype(F) for m in (np.ones_like(a), cloth, beard, hand)]
    # the apron is cut out of the coat
    apron = smooth(0.1, 0.8, tags["apron"]) * (1 - beard) * (1 - hand)
    on = (apron > 0.6) & (a > 0.6)
    tone = np.clip(grey / max(float(np.percentile(grey[on], 85)) if on.sum() > 50 else 0.5, 0.05) * 0.85, 0, 1)[..., None] * np.ones(3, F)
    return out + [np.dstack([mix(body[..., :3], tone, cloth[..., None]), a * apron]).astype(F)]


def fit(job):
    """Puts one figure where the template has it."""
    pic, action, k = job
    tags, want = cell((action, k, False))
    t, g = extent(want), extent(pic[..., 3])
    if g is None:
        return None, "nothing found"
    size = np.clip((t[1] - t[0]) / (g[1] - g[0]), 0.5, 2.0)
    ys = (np.arange(CH) - t[1]) / size + g[1]
    xs = (np.arange(CW) - (t[2] + t[3]) / 2) / size + (g[2] + g[3]) / 2
    pre = np.dstack([pic[..., :3] * pic[..., 3:], pic[..., 3:]])
    inside = ((ys >= 0) & (ys < CH))[:, None, None] & ((xs >= 0) & (xs < CW))[None, :, None]
    p = sample(pre, ys, xs) * inside
    p = np.dstack([np.where(p[..., 3:] > 0.01, p[..., :3] / np.maximum(p[..., 3:], 0.01), 0), p[..., 3:]]).astype(F)
    over = np.minimum(p[..., 3], want).sum() / max(np.maximum(p[..., 3], want).sum(), 1)
    x, y = (figures.OX - LEFT) * U, (TOP - figures.OY) * U
    out = []
    for layer in split(p, tags):
        full = np.zeros((figures.HIGH * U, figures.WIDE * U, 4), F)
        part = layer[y:]
        full[:part.shape[0], x:x + CW] = part[:full.shape[0]]
        out.append(small(full, 2))
    return out, "size x%.2f, covers the template to %d %%%s" % (size, over * 100, "  <- look at this one" if over < 0.72 else "")


def import_dwarf(pool, names):
    if not names:
        return
    paths = [os.path.join(GAME, "dwarf", n) for n in ("body.png", "body_apron.png")]
    own = [read_png(p) for p in paths]
    h, w = figures.HIGH * U // 2, figures.WIDE * U // 2
    place = {}
    for n, row in enumerate(figures.ROWS):
        c = 0
        for action in row:
            place[action] = n, c
            c += len(figures.dwarf_poses()[action])
    for name in names:
        page = load(name)
        jobs = [(page[k // 4 * CH:(k // 4 + 1) * CH, k % 4 * CW:(k % 4 + 1) * CW], *f) for k, f in enumerate(SHEETS[name])]
        for (layers, note), (action, k) in zip(pool.map(fit, jobs), SHEETS[name]):
            print("  %s %d: %s" % (action, k + 1, note))
            r, c = place[action]
            for img, count in zip(own, (4, 5)):
                for n, p in enumerate((layers or [])[:count]):
                    img[(r * count + n) * h:(r * count + n + 1) * h, (c + k) * w:(c + k + 1) * w] = p
    for path, img in zip(paths, own):
        write_png(path, img)
    print("dwarf done, taken from:", ", ".join(names))


# --- everything but the bodies of the dwarves

HOLE = 60, 388, 66  # left, right and top of the opening that the stones of a wide arch leave free
TILED = {"sprites/ladder": (0.0, 0.012), "sprites/beam": (0.012, 0.0)}  # runs out of its picture this much, across and down
FRAMES = {"sprites/flame": (4, 192, 256), "terrain/ore": (2, 512, 512)}  # pictures in a row, their width and height
FRAMES.update({rel[:-4]: (8, 240, 240) for rel, (kind, _) in figures.SHEETS.items() if kind in ("human", "elf")})
KNOWN = {}


def own(rel):
    """The picture as make_art.py paints it, also when the game has another one by now.
    Painting takes a while, so a copy stays beside the templates."""
    if rel not in KNOWN:
        path, copy = os.path.join(ROOT, rel + ".png"), os.path.join(OUT, "own", rel + ".png")
        with open(make_art.RECORD, encoding="utf-8") as f:
            right = json.load(f).get(rel + ".png")
        for have in (path, copy):
            if os.path.exists(have) and make_art.digest(have) == right:
                KNOWN[rel] = read_png(have)
                return KNOWN[rel]
        if rel + ".png" in figures.SHEETS:
            KNOWN[rel] = figures.sheet(rel + ".png", [figures.paint_frame(j) for j in figures.jobs(rel + ".png")])
        else:
            img = make_art.JOBS[rel + ".png"](np.random.default_rng(zlib.crc32((rel + ".png").encode()))).astype(F)
            KNOWN[rel] = np.dstack([img, np.ones(img.shape[:2], F)]) if img.shape[2] == 3 else img
        keep_own(rel, lambda: write_png(copy, KNOWN[rel]))
    return KNOWN[rel]


def keep_own(rel, write):
    os.makedirs(os.path.dirname(os.path.join(OUT, "own", rel)), exist_ok=True)
    write()


def region(rel, frame):
    """Rows and columns of one picture of a sheet."""
    n, w, h = FRAMES[rel]
    return slice(frame // n * h, (frame // n + 1) * h), slice(frame % n * w, (frame % n + 1) * w)


def picture(entry):
    img = own(entry[0])
    return img[region(entry[0], entry[2])] if len(entry) > 2 else img


def solid(rel, img):
    """What the AI sees of a picture. The arches keep their shadow on the room to themselves."""
    return smooth(0.90, 0.99, img[..., 3]) if "/frame_" in rel else img[..., 3]


def box_of(a):
    """Top, bottom, left and right of what is painted; single specks do not count."""
    on = blur(a.astype(F), 1) > 0.4
    ys, xs = np.flatnonzero(on.sum(1) > 3), np.flatnonzero(on.sum(0) > 3)
    return None if len(ys) < 8 or len(xs) < 8 else (float(ys[0]), float(ys[-1] + 1), float(xs[0]), float(xs[-1] + 1))


def layout(p):
    """For every picture of a page: its cell, and where its upper left corner lies at which scale."""
    pics = [picture(e) for e in p["cells"]]
    boxes = [box_of(solid(e[0], i)) for e, i in zip(p["cells"], pics)]
    if any(len(e) > 2 for e in p["cells"]):  # all pictures of one figure alike
        for rel in {e[0] for e in p["cells"] if len(e) > 2}:
            same = [b for e, b in zip(p["cells"], boxes) if e[0] == rel]
            whole = (min(b[0] for b in same), max(b[1] for b in same), min(b[2] for b in same), max(b[3] for b in same))
            boxes = [whole if e[0] == rel else b for e, b in zip(p["cells"], boxes)]
    out = []
    w, h = p["size"]
    for n, (pic, b) in enumerate(zip(pics, boxes)):
        r, c = n // p["cols"], n % p["cols"]
        cell = round(r * h / p["rows"]), round((r + 1) * h / p["rows"]), round(c * w / p["cols"]), round((c + 1) * w / p["cols"])
        ch, cw = cell[1] - cell[0], cell[3] - cell[2]
        room = 0.90 if len(pics) == 1 else 0.78
        s = min(room * cw / (b[3] - b[2]), room * ch / (b[1] - b[0]), 3.0 if len(pics) == 1 else 2.4)
        out.append((cell, (cell[0] + cell[1]) / 2 - (b[0] + b[1]) / 2 * s, (cell[2] + cell[3]) / 2 - (b[2] + b[3]) / 2 * s, s, pic))
    return out


def template(name):
    p = PAGES[name]
    w, h = p["size"]
    if p["mode"] in ("tile", "strip"):
        img = own(p["cells"][0][0])
        high = round(img.shape[0] * w / img.shape[1])
        img = resize(np.dstack([img[..., :3] * img[..., 3:] + KEY * (1 - img[..., 3:]), img[..., 3:]]).astype(F), high, w)[..., :3]
        out = np.ones((h, w, 3), F) * KEY
        out[(h - high) // 2:(h - high) // 2 + high] = img
        return out
    out = np.ones((h, w, 3), F) * KEY
    for e, (cell, y, x, s, pic) in zip(p["cells"], layout(p)):
        a = solid(e[0], pic)[..., None]
        flat = np.pad(np.dstack([pic[..., :3] * a, a]).astype(F), ((2, 2), (2, 2), (0, 0)))
        if s < 0.67:
            flat = blur(flat, int(1 / s / 1.5))
        rows, cols = np.arange(cell[0], cell[1]), np.arange(cell[2], cell[3])
        q = sample(flat, (rows + 0.5 - y) / s + 1.5, (cols + 0.5 - x) / s + 1.5)
        out[cell[0]:cell[1], cell[2]:cell[3]] = q[..., :3] + KEY * (1 - q[..., 3:])
    return out


def paint_template(name):
    write_png(os.path.join(OUT, name + ".png"), template(name))
    return name


STYLE = "Use the second picture only as reference for style: thick oil paint, visible palette-knife strokes, warm light from the upper left, cool violet shadows, no outlines."
FLAT = "Everything around %s stays one flat colour, pure magenta #FF00FF, without shadow, gradient, scenery or frame. No text, no grid lines."


def prompt(name):
    p = PAGES[name]
    w, h = p["size"]
    one = len(p["cells"]) == 1
    lines = ["Repaint the first picture as a finished game asset. " + STYLE, "Subject: %s." % p["says"].rstrip(".")]
    if not one and p["mode"] != "figure":
        lines.append("The %d pictures in %d columns and %d rows, row by row: %s." % (len(p["cells"]), p["cols"], p["rows"], "; ".join("%d. %s" % (k + 1, e[1].rstrip(".")) for k, e in enumerate(p["cells"]))))
    elif p["mode"] == "figure":
        lines.append("They stand in %d columns and %d rows, the empty cells stay empty." % (p["cols"], p["rows"]))
    if p["mode"] == "tile":
        lines.append("Keep the picture size, the colours, the brightness and the size of the stones and strokes." if name not in ("terrain_grass", "terrain_water") else "Keep the picture size, the colours, the brightness and the size of the strokes.")
    elif p["mode"] == "strip":
        lines.append("Keep the picture size, and the height of every shape.")
    else:
        lines.append("Keep exactly: picture size, %sposition, size and outline of %s, and the direction it faces." % ("" if one else "the grid, ", "the subject" if one else "every picture in its cell"))
    lines.append(p["rules"])
    if p["mode"] not in ("tile", "strip") or own(p["cells"][0][0])[..., 3].min() < 0.5:
        lines.append(FLAT % ("it" if one else "them"))
    lines.append("Format %d x %d." % (w, h))
    return "\n".join(l for l in lines if l)


DWARF = """Repaint the first picture as a finished animation sheet for a game. %s
Subject: the same sturdy, good-natured dwarf eight times, in 4 columns and 2 rows%%s. Big nose, bushy brows, long flowing beard, broad coat, leather belt with brass buckle, heavy boots.
Keep exactly: picture size, the grid, and in every cell the pose, size and position of the figure, its hands and its feet. All eight are the same person with the same proportions, colours and light; only the pose differs.
Colours the game needs: the coat is plain blue #2F6FE0 with its light and shadow, hair and beard are white to light grey, boots and belt are brown. Nothing else is blue.
The head is bare and the hands are empty but closed as if they held a handle. The game adds hat and tool. Do not draw them.
The background is one flat colour, pure magenta #FF00FF, without shadow, floor, grid lines or text.
Format 1536 x 1024.""" % STYLE
DOES = {"dwarf_walk": ", walking", "dwarf_swing": ", swinging a tool from above", "dwarf_other": ": four times standing, four times climbing", "dwarf_work": ": four times working in front of him, four times drinking"}


def chosen(names):
    every = [n for _, group in ORDER for n in group]
    return [n for n in every if not names or any(k in n for k in names)]


def export(names):
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(IN, exist_ok=True)
    todo = chosen(names)
    write_png(os.path.join(OUT, "style.png"), read_png(os.path.join(ROOT, "ai", "style.png")))
    with Pool(min(8, os.cpu_count() or 1)) as pool:
        waits = pool.imap_unordered(paint_template, [n for n in todo if n in PAGES])
        for name in todo:
            if name in SHEETS:
                c = pool.map(cell, [(*f, True) for f in SHEETS[name]])
                write_png(os.path.join(OUT, name + ".png"), np.concatenate([np.concatenate(c[:4], 1), np.concatenate(c[4:], 1)], 0))
        for name in waits:
            print("template", name, flush=True)
    for name in todo:
        with open(os.path.join(OUT, name + ".txt"), "w", encoding="utf-8", newline="\n") as f:
            f.write((prompt(name) if name in PAGES else DWARF % DOES[name]) + "\n")
    if not names:
        write_guide()


def write_guide():
    """All prompts once more in one file, below the manual."""
    path = os.path.join(ROOT, "ai", "PROMPTS.md")
    with open(path, encoding="utf-8") as f:
        head = f.read().split("<!-- made by ai_sheet.py -->")[0]
    out = [head + "<!-- made by ai_sheet.py -->"]
    for title, group in ORDER:
        out.append("\n# %s\n" % title)
        for n in group:
            text = prompt(n) if n in PAGES else DWARF % DOES[n]
            out.append("## %s.png\n\n%s\n" % (n, "\n".join("> " + l for l in text.split("\n"))))
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out))


def seamless(img, down):
    """Lets opposite edges fit together, so that the picture can be repeated. True if it took a lot."""
    much = False
    for axis in (1, 0) if down else (1,):
        n = img.shape[axis]
        shape = (1, n, 1) if axis == 1 else (n, 1, 1)
        side = np.moveaxis(img, axis, 0)
        jump = side[:3].mean(0) - side[-3:].mean(0)
        soft = blur(np.repeat(jump[None], 9, 0).astype(F), 4)[4]
        x = np.arange(n) + 0.5
        if np.abs(soft).mean() < 0.05:  # fits already but for a trace: share out the difference
            off = 0.5 * ((1 - smooth(0, 0.03 * n, n - x)) - (1 - smooth(0, 0.03 * n, x)))
            img = np.clip(img + off.reshape(shape) * (soft[None] if axis == 0 else soft[:, None]), 0, 1).astype(F)
        else:  # fade into the middle of the picture
            much = True
            m = smooth(0.0, 0.10, np.minimum(x, n - x) / n).reshape(shape).astype(F)
            img = mix(np.roll(img, n // 2, axis), img, m)
    return img, much


def tinted(rel, col, a, pic):
    """Takes the colour out of what the game tints, and keeps it as bright as it was."""
    if rel not in TINTED and rel not in PART_TINTED:
        return col
    m = np.ones_like(a)
    if rel in PART_TINTED:
        c = pic[..., :3]
        m = blur((((c.max(2) - c.min(2)) < 0.2 * np.maximum(c.max(2), 0.05)) & (pic[..., 3] > 0.5)).astype(F), 3)
        m = smooth(0.35, 0.65, m)
    light = np.array([0.30, 0.45, 0.25], F)
    grey, was = col @ light, pic[..., :3] @ light
    on = (a > 0.6) & (m > 0.5) & (pic[..., 3] > 0.6)
    if on.sum() > 30:
        grey = grey * float(np.clip(was[on].mean() / max(grey[on].mean(), 0.05), 0.5, 2.0))
    # a touch of the old tone, pure grey looks dead
    tone = was[on].mean() if on.sum() > 30 else 1.0
    hue = pic[..., :3][on].mean(0) / max(tone, 0.05) if on.sum() > 30 else np.ones(3, F)
    return mix(col, np.clip(grey[..., None] * hue, 0, 1), m[..., None]).astype(F)


def fit_opening(name, where, pic):
    """For a room that was painted together with the wall around it. `where` holds pixels of the result:
    left, right and top of the opening, and the height at which its sides start to bend.
    Only the opening is used; what the stones cover comes from the template."""
    img = result(name)[..., :3]
    s = (HOLE[1] - HOLE[0]) / (where["right"] - where["left"])
    ys = (np.arange(320) + 0.5 - HOLE[2]) + where["top"] * s - 0.5
    xs = (np.arange(448) + 0.5 - HOLE[0]) + where["left"] * s - 0.5
    new = sample(resize(img, round(img.shape[0] * s), round(img.shape[1] * s)), ys, xs)
    # sides straight up to the bend, half an ellipse above it
    half, bend = (HOLE[1] - HOLE[0]) / 2, HOLE[2] + (where["spring"] - where["top"]) * s
    y, x = np.mgrid[0:320, 0:448].astype(F) + 0.5
    far = np.hypot((x - HOLE[0] - half) / half, np.minimum(y - bend, 0) / (bend - HOLE[2]))
    inside = smooth(1.0, 0.96, far)[..., None]
    return np.dstack([mix(pic[..., :3] * 0.7, new, inside), pic[..., 3:]]).astype(F)


def flat_rim(name):
    """False if the AI painted scenery up to the edge instead of leaving the background."""
    img = result(name)
    if img[:6, :, 3].mean() < 0.1:
        return True
    rim = np.concatenate([img[:6].reshape(-1, 4), img[-6:].reshape(-1, 4), img[:, :6].reshape(-1, 4), img[:, -6:].reshape(-1, 4)])[:, :3]
    return float((np.abs(rim - np.median(rim, 0)).max(1) < 0.16).mean()) > 0.8


def wine_red(c):
    """The magenta as picture AIs like to paint it: deeper, with brush strokes and shadows. Strict and generous."""
    top = c.max(2)
    r, g, b = np.moveaxis(c / np.maximum(top, 0.02)[..., None], 2, 0)
    strict = (r > 0.93) & (g < 0.36) & (b > 0.40) & (b < 0.92) & (b - g > 0.22) & (top > 0.13)
    return strict, (g < 0.55) & (b > 0.28) & (b - g > 0.08) & (top > 0.05)


def painted_rim(name):
    img = blur(result(name)[..., :3], 1)
    rim = np.concatenate([img[:6].reshape(-1, 3), img[:, :6].reshape(-1, 3), img[:, -6:].reshape(-1, 3)])
    return float(wine_red(rim[None])[0].mean()) > 0.6


def inside(shape, polygons):
    """Which pixels lie in one of the polygons, given as lists of corners [x, y]."""
    out = np.zeros(shape, bool)
    y, x = np.mgrid[0:shape[0], 0:shape[1]] + 0.5
    for pts in polygons:
        one = np.zeros(shape, bool)
        for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
            if ay != by:
                one ^= ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / (by - ay) + ax)
        out |= one
    return out


def from_rim(like):
    """The part of a mask that hangs together with the edge of the picture."""
    on = np.zeros_like(like)
    on[0], on[-1], on[:, 0], on[:, -1] = like[0], like[-1], like[:, 0], like[:, -1]
    while True:
        had = on.sum()
        for axis in (0, 1):
            for step in (1, -1):
                o, l = np.moveaxis(on, axis, 0)[::step], np.moveaxis(like, axis, 0)[::step]
                for k in range(1, len(o)):
                    o[k] |= o[k - 1] & l[k]
        if on.sum() - had < 20:
            return on


def cut_painted(img, hint, sure_in=None):
    """Cuts a picture out of a painted background. `hint` may hold polygons in pixels of the result:
    shape  only what lies in them stays
    keep   belongs to the picture although it is as red as the background
    loose  here everything reddish or violet is background
    clear  goes away"""
    size = img.shape[:2]
    strict, loose = wine_red(blur(img, 1))
    like = strict | (loose & inside(size, hint.get("loose", [])))
    like &= ~inside(size, hint.get("keep", []))
    if sure_in is not None:
        like &= ~sure_in
    on = ~from_rim(like)
    if "shape" in hint:
        on = inside(size, hint["shape"])
    on &= ~inside(size, hint.get("clear", []))
    on = blur(on.astype(F), 2) > 0.5  # loose specks and frayed edges
    a = smooth(0.45, 0.95, blur(on.astype(F), 1))
    # the outermost pixels still carry the background: take their colour from further in
    sure = (blur(on.astype(F), 2) > 0.97).astype(F)
    col, have = img * sure[..., None], sure
    for r in (2, 6, 20, 60):
        m = blur(sure, r)
        new = np.clip(m * 40, 0, 1) * (1 - have)
        col = col + blur(img * sure[..., None], r) / np.maximum(m, 1e-4)[..., None] * new[..., None]
        have = have + new
    return np.dstack([col, a]).astype(F)


def import_painted(name, rel, mode, pic):
    """A result with the framing of the picture in the game, on a painted background."""
    path = os.path.join(IN, name + ".json")
    hint = {}
    if os.path.exists(path):
        with open(path) as f:
            hint = json.load(f)
    img = result(name)[..., :3]
    h, w = img.shape[:2]
    core = None
    if mode == "outline" and hint.get("edge") != "new":  # well inside the old outline nothing is background
        core = resize(np.dstack([blur(pic[..., 3], pic.shape[1] // 22)] * 4), h, w)[..., 0] > 0.97
    img = cut_painted(img, hint, core)
    sy, sx = h / pic.shape[0], w / pic.shape[1]
    ys, xs = (np.arange(pic.shape[0]) + 0.5) * sy - 0.5, (np.arange(pic.shape[1]) + 0.5) * sx - 0.5
    if mode == "outline":  # stand on the same floor
        ys += float(np.clip(box_of(img[..., 3])[1] - box_of(pic[..., 3])[1] * sy, -0.04 * h, 0.04 * h))
    pre = np.dstack([img[..., :3] * np.maximum(img[..., 3:], 0.02), np.maximum(img[..., 3:], 0.02)])
    pre = np.pad(blur(pre.astype(F), int(sx / 2)), ((2, 2), (2, 2), (0, 0)), mode="edge")
    q = sample(pre, ys + 2, xs + 2)
    col = np.clip(q[..., :3] / q[..., 3:], 0, 1)
    a = np.clip((q[..., 3] - 0.02) / 0.98, 0, 1)
    if "fade" in hint:  # melts into the ground between these two rows
        a = a * (1 - smooth(hint["fade"][0], hint["fade"][1], ys)[:, None])
    if mode == "outline" and hint.get("edge") != "new":
        a = pic[..., 3]
    return np.dstack([tinted(rel, col, a, pic), a]).astype(F)


def read_result(name):
    """The new pictures of one page: list of (picture of the game, frame or None, pixels), and remarks."""
    p = PAGES[name]
    says, out = [], []
    w, h = p["size"]
    if p["mode"] in ("tile", "strip"):
        rel = p["cells"][0][0]
        old = own(rel)
        clear = old[..., 3].min() < 0.5
        if clear and not flat_rim_of_band(name):
            return [], ["the sky behind it is not the flat background colour, skipped"]
        img = load(name, p["size"]) if clear else resize(result(name), h, w)
        high = round(old.shape[0] * w / old.shape[1])
        img = resize(img[(h - high) // 2:(h - high) // 2 + high], old.shape[0], old.shape[1])
        if not clear:
            img[..., 3] = 1
        elif "ridge" in rel:  # no holes in the land
            img[..., 3] = np.maximum.accumulate(img[..., 3], 0)
        pre, much = seamless(np.dstack([img[..., :3] * img[..., 3:], img[..., 3:]]).astype(F), p["mode"] == "tile")
        if much:
            says.append("the edges did not fit together, blended  <- look at it")
        col = pre[..., :3] / np.maximum(pre[..., 3:], 0.02)
        if p["mode"] == "tile":  # the layers must stay as bright as they were, or the light in the tunnels is off
            gain = float(np.clip(old[..., :3].mean() / max(col.mean(), 0.02), 0.6, 1.6))
            col = np.clip(col * gain, 0, 1)
            if abs(gain - 1) > 0.15:
                says.append("brightness x%.2f" % gain)
        return [(rel, None, np.dstack([col, pre[..., 3:]]).astype(F))], says
    places = layout(p)
    hint = os.path.join(IN, name + ".json")
    flat = flat_rim(name)
    if len(places) == 1 and painted_rim(name):
        img, pic = result(name), places[0][4]
        near = [abs(np.log(img.shape[1] / img.shape[0] * b / a)) for a, b in (p["size"], pic.shape[1::-1])]
        if near[1] < 0.03 and near[1] < near[0]:
            return [(p["cells"][0][0], None, import_painted(name, p["cells"][0][0], p["mode"], pic))], ["cut out of its painted background"]
    if not flat and p["mode"] == "outline" and os.path.exists(hint):
        with open(hint) as f:
            return [(p["cells"][0][0], None, fit_opening(name, json.load(f), places[0][4]))], ["opening fitted by %s.json" % name]
    if not flat and p["mode"] != "outline":
        return [], ["the background is not one flat colour, skipped. Ask the AI for plain magenta around it"]
    if flat:
        page = load(name, p["size"])
    else:
        says.append("scenery around it was left out  <- look at it")
        page = resize(result(name), h, w)
        page[..., 3] = 1
    for e, (cell, y, x, s, pic) in zip(p["cells"], places):
        rel = e[0]
        frame = e[2] if len(e) > 2 else None
        mine = solid(rel, pic)
        new = page[cell[0]:cell[1], cell[2]:cell[3]]
        b, g = box_of(mine), box_of(new[..., 3]) if flat else None
        if flat and g is None:
            says.append("%s: nothing found, kept" % e[1][:30])
            continue
        # from pixels of the game to pixels of the cell
        ys, xs = (np.arange(pic.shape[0]) + 0.5) * s + y - cell[0], (np.arange(pic.shape[1]) + 0.5) * s + x - cell[2]
        sy = sx = 1.0
        if flat:
            t = b[0] * s + y - cell[0], b[1] * s + y - cell[0], b[2] * s + x - cell[2], b[3] * s + x - cell[2]
            sy, sx = (g[1] - g[0]) / (t[1] - t[0]), (g[3] - g[2]) / (t[3] - t[2])
            if p["mode"] == "figure" or (p["mode"] == "object" and abs(np.log(sx / sy)) > 0.2):
                if abs(np.log(sx / sy)) > 0.25:
                    says.append("%s: other proportions  <- look at it" % e[1][:30])
                sy = sx = float(np.sqrt(sx * sy))
            if not 0.5 < sy < 2.0:
                says.append("%s: size x%.2f  <- look at it" % (e[1][:30], 1 / sy))
            across, down = TILED.get(rel, (0.0, 0.0))
            ys = (ys - t[1]) * sy * (1 - 2 * down) + g[1] - down * (g[1] - g[0])
            xs = (xs - (t[2] + t[3]) / 2) * sx * (1 - 2 * across) + (g[2] + g[3]) / 2
        pre = np.pad(np.dstack([new[..., :3] * new[..., 3:], new[..., 3:]]).astype(F), ((2, 2), (2, 2), (0, 0)))
        if s * max(sx, sy) > 1.5:
            pre = blur(pre, int(s * max(sx, sy) / 1.5))
        q = sample(pre, ys + 1.5, xs + 1.5)
        a = q[..., 3]
        col = np.clip(q[..., :3] / np.maximum(a[..., None], 0.03), 0, 1)
        if p["mode"] == "outline":
            m = np.clip(a * 1.5, 0, 1) * (mine if "/frame_" in rel else 1)
            if not flat:  # the rim shows the wall that was painted around it
                m = m * smooth(0.55, 0.95, blur(mine, 5))
            col = tinted(rel, mix(pic[..., :3], col, m[..., None]), mine, pic) if rel not in TINTED else mix(pic[..., :3], tinted(rel, col, a * mine, pic), m[..., None])
            a = pic[..., 3]
        else:
            col = tinted(rel, col, a, pic)
        out.append((rel, frame, np.dstack([col, a]).astype(F)))
    return out, says


def flat_rim_of_band(name):
    """Bands of sky only have background above their picture."""
    img = result(name)
    top = img[:max(4, img.shape[0] // 40), :, :]
    return top[..., 3].mean() < 0.1 or float((np.abs(top[..., :3] - np.median(top[..., :3].reshape(-1, 3), 0)).max(2) < 0.16).mean()) > 0.8


def import_page(name):
    try:
        got, says = read_result(name)
    except ValueError as err:  # not a PNG
        return name, 0, [str(err)]
    whole = {}
    for rel, frame, img in got:
        path = os.path.join(ROOT, rel + ".png")
        if frame is None:
            whole[path] = img
        else:
            if path not in whole:
                whole[path] = read_png(path)
            whole[path][region(rel, frame)] = img
    for path, img in whole.items():
        rel = os.path.relpath(path, ROOT).replace(os.sep, "/")[:-4]
        clear = own(rel)[..., 3].min() < 1
        copy = os.path.join(OUT, "own", rel + ".png")
        with open(make_art.RECORD, encoding="utf-8") as f:
            if make_art.digest(path) == json.load(f).get(rel + ".png"):
                keep_own(rel, lambda: shutil.copyfile(path, copy))
        write_png(path, img if clear else img[..., :3])
    return name, len(got), says


def bring_in(names):
    todo = [n for n in chosen(names) if os.path.exists(os.path.join(IN, n + ".png"))]
    if not todo:
        print("No results%s. Save them as PNG under the names of the templates into" % (" for " + ", ".join(names) if names else " yet"), os.path.normpath(IN))
        return
    with Pool(min(8, os.cpu_count() or 1)) as pool:
        # one after the other where two pages write into the same file
        pages = [n for n in todo if n in PAGES]
        late = [[n for n in pages if n.endswith(k)] for k in ("_act", "_climb")]
        for part in ([n for n in pages if n not in late[0] + late[1]], *late):
            for name, count, says in pool.imap(import_page, part):
                print("%s: %d of %d%s" % (name, count, len(PAGES[name]["cells"]), "".join("\n  " + s for s in says)), flush=True)
        import_dwarf(pool, [n for n in todo if n in SHEETS])
    print("Done. Open the project in Godot once, so that it reads the new pictures.")


def main():
    what = sys.argv[1] if len(sys.argv) > 1 else ""
    if what == "export":
        export(sys.argv[2:])
    elif what == "import":
        bring_in(sys.argv[2:])
    else:
        print(__doc__)


if __name__ == "__main__":
    main()
