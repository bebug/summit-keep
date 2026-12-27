"""Style sample by a picture AI: templates out, results back in.
Usage: python tools/ai_sheet.py export     paints the templates into art/trial/for_ai/
       python tools/ai_sheet.py import     reads art/trial/from_ai/*.png, writes art/trial/ai/

The import finds the background colour, cuts the figures out, moves and scales each one to the place
it has in the template and splits it into the layers the game tints. See art/trial/for_ai/PROMPTS.md."""
import os
import sys
from multiprocessing import Pool

import numpy as np

import trial
from cast import rgb
from paint import F, blur, mix, read_png, smooth, write_png

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "trial")
OUT, IN, DONE = (os.path.join(ROOT, d) for d in ("for_ai", "from_ai", "ai"))
W, H = 1536, 1024
CW, CH, U = 384, 512, 16  # one cell of a sheet, pixels per unit
LEFT, TOP = 10, 28  # units from the corner of a cell to the feet
KEY = rgb("ff00ff")
BLUE = rgb("2f6fe0")
SHEETS = {"dwarf_walk": [("walk", k) for k in range(8)], "dwarf_swing": [("swing", k) for k in range(8)],
          "dwarf_other": [("stand", k) for k in range(4)] + [("climb", k) for k in range(4)]}
ROOM = 3  # the forge is shown this much larger, in the middle of its sheet


def to_cell(img, fill=0.0):
    """From the canvas of a frame to a cell of the sheet."""
    x, y = (trial.OX - LEFT) * U, (TOP - trial.OY) * U
    out = np.full((CH, CW) + img.shape[2:], fill, F)
    part = img[:CH - y, x:x + CW]
    out[y:y + part.shape[0], :part.shape[1]] = part
    return out


def cell(job):
    action, k, painted = job
    s = trial.figure(trial.poses()[action][k], False, U)
    tags = {n: to_cell(np.asarray(s.tags[n], F)) for n in ("cloth", "beard", "hand")}
    if not painted:
        return tags, to_cell(s.a)
    m = s.tags["cloth"][..., None]
    s.rgb = mix(s.rgb, s.rgb.mean(2, keepdims=True) / 0.79 * BLUE, m).astype(F)
    pic = to_cell(s.oil(np.random.default_rng(21), 0.36, rough=0.12))
    return pic[..., :3] * pic[..., 3:] + KEY * (1 - pic[..., 3:])


def room_template():
    s, rng = trial.forge_room(16)
    return trial.small(s.oil(rng, 0.55, rough=0.15), 2)


def export():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(IN, exist_ok=True)
    with Pool(min(8, os.cpu_count() or 1)) as pool:
        room = pool.apply_async(room_template)
        for name, frames in SHEETS.items():
            c = pool.map(cell, [(*f, True) for f in frames])
            write_png(os.path.join(OUT, name + ".png"), np.concatenate([np.concatenate(c[:4], 1), np.concatenate(c[4:], 1)], 0))
        p = room.get()
    p = resize(np.concatenate([p[..., :3] * p[..., 3:] + KEY * (1 - p[..., 3:]), p[..., 3:]], 2), 320 * ROOM, 448 * ROOM)
    page = np.ones((H, W, 3), F) * KEY
    y, x = (H - p.shape[0]) // 2, (W - p.shape[1]) // 2
    page[y:y + p.shape[0], x:x + p.shape[1]] = p[..., :3]
    write_png(os.path.join(OUT, "forge.png"), page)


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


def load(name):
    """A result on the size of its template."""
    img = read_png(os.path.join(IN, name + ".png"))
    h, w = img.shape[:2]
    if abs(w / h - W / H) > 0.02:
        print("  %s: %d x %d has other proportions than the template (3:2), stretched to fit" % (name, w, h))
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
        a = 1 - smooth(0.12, 0.85, (np.minimum(c[..., 0], c[..., 2]) - c[..., 1]) / most)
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
    none = np.zeros_like(a)
    return [np.dstack([body[..., :3], a * m]).astype(F) for m in (np.ones_like(a), cloth, beard, none, hand)]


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
    x, y = (trial.OX - LEFT) * U, (TOP - trial.OY) * U
    out = []
    for layer in split(p, tags):
        full = np.zeros((trial.HIGH * U, trial.WIDE * U, 4), F)
        part = layer[y:]
        full[:part.shape[0], x:x + CW] = part[:full.shape[0]]
        out.append(trial.small(full, U // trial.SCALE))
    return out, "size x%.2f, covers the template to %d %%%s" % (size, over * 100, "  <- look at this one" if over < 0.72 else "")


def import_dwarf(pool):
    names = [n for n in SHEETS if os.path.exists(os.path.join(IN, n + ".png"))]
    if not names:
        return
    own = read_png(os.path.join(trial.OUT, "dwarf.png"))
    h, w = trial.HIGH * trial.SCALE, trial.WIDE * trial.SCALE
    row = {"walk": (0, 0), "swing": (5, 0), "stand": (10, 0), "climb": (10, 4)}
    for name in names:
        page = load(name)
        jobs = [(page[k // 4 * CH:(k // 4 + 1) * CH, k % 4 * CW:(k % 4 + 1) * CW], *f) for k, f in enumerate(SHEETS[name])]
        for (layers, note), (action, k) in zip(pool.map(fit, jobs), SHEETS[name]):
            print("  %s %d: %s" % (action, k + 1, note))
            for n, p in enumerate(layers or []):
                r, c = row[action][0] + n, row[action][1] + k
                own[r * h:(r + 1) * h, c * w:(c + 1) * w] = p
    write_png(os.path.join(DONE, "dwarf.png"), own)
    print("dwarf done, taken from:", ", ".join(names))


def import_forge():
    if not os.path.exists(os.path.join(IN, "forge.png")):
        return
    own = read_png(os.path.join(trial.OUT, "forge.png"))
    p = load("forge")
    want, got = extent(resize(own, 320 * ROOM, 448 * ROOM)[..., 3]), extent(p[..., 3])
    if got is None:
        print("forge: nothing found")
        return
    step = 1.0 / ROOM
    sy, sx = (got[1] - got[0]) / (want[1] - want[0]), (got[3] - got[2]) / (want[3] - want[2])
    pre = blur(np.dstack([p[..., :3] * p[..., 3:], p[..., 3:]]), 1)
    ys = ((np.arange(320) + 0.5) / step - 0.5 - want[0]) * sy + got[0]
    xs = ((np.arange(448) + 0.5) / step - 0.5 - want[2]) * sx + got[2]
    q = sample(pre, ys, xs)
    a = q[..., 3:]
    col = np.where(a > 0.05, q[..., :3] / np.maximum(a, 0.05), own[..., :3])
    # the outline always comes from the template, it has to fit under the stones
    write_png(os.path.join(DONE, "forge.png"), np.dstack([mix(own[..., :3], col, np.clip(a * 1.5, 0, 1)), own[..., 3:]]))
    print("forge done: width x%.2f, height x%.2f%s" % (1 / sx, 1 / sy, "  <- look at it" if abs(sx / sy - 1) > 0.12 else ""))


def main():
    what = sys.argv[1] if len(sys.argv) > 1 else ""
    if what == "export":
        export()
    elif what == "import":
        os.makedirs(DONE, exist_ok=True)
        if not any(os.path.exists(os.path.join(IN, n + ".png")) for n in [*SHEETS, "forge"]):
            print("No results yet. Save them as PNG under the names of the templates into", os.path.normpath(IN))
            return
        import_forge()
        with Pool(min(8, os.cpu_count() or 1)) as pool:
            import_dwarf(pool)
        print("Start the game and press F6 until it says: sample from the picture AI")
    else:
        print(__doc__)


if __name__ == "__main__":
    main()
