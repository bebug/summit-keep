"""Makes every sound of the game from sine waves and noise: python tools/make_sound.py [--force] [name ...]

Needs Python with numpy. Files that were replaced by hand are recognised and kept; --force overwrites them.
A recipe with several takes writes name_1.wav, name_2.wav and so on; the game picks one at random.
"""
import hashlib
import json
import struct
import sys
import zlib
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "sound"
RECIPES = {}


def recipe(name, takes=1, loop=False, loud=-15.0):
    """`loud`: level of the loudest 50 ms in dB below full scale."""
    def keep(fn):
        RECIPES[name] = (fn, takes, loop, loud)
        return fn
    return keep


# --- building blocks. `r` is the random generator of the take.

def secs(t):
    return np.arange(int(t * SR)) / SR


def empty(t):
    return np.zeros(int(t * SR))


def put(out, at, x, gain=1.0, wrap=False):
    """Mixes x into out at this time. In loops the end runs on at the start."""
    i = int(at * SR)
    if wrap:
        np.add.at(out, (i + np.arange(len(x))) % len(out), x * gain)
    else:
        n = min(len(x), len(out) - i)
        if n > 0:
            out[i:i + n] += x[:n] * gain
    return out


def band(x, lo, hi, order=2):
    """Lets only lo to hi pass. Works on a circle, so filtered noise loops without a seam."""
    f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-6
    g = 1 / np.sqrt(1 + (lo / f) ** (2 * order)) / np.sqrt(1 + (f / hi) ** (2 * order))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def hiss(r, t, lo, hi, order=2):
    x = band(r.standard_normal(int(t * SR)), lo, hi, order)
    return x / (np.std(x) + 1e-9) * 0.3


def moving(r, t, gain):
    """Noise whose colour changes: gain(time, frequencies) for each short window."""
    n, size, hop = int(t * SR), 1024, 256
    x = r.standard_normal(n + 2 * size)
    out = np.zeros(n + 2 * size)
    win = np.hanning(size)
    f = np.fft.rfftfreq(size, 1 / SR) + 1.0
    for i in range(0, n + size, hop):
        out[i:i + size] += np.fft.irfft(np.fft.rfft(x[i:i + size] * win) * gain(i / SR, f), size) * win
    return out[size // 2:size // 2 + n]


def bump(f, mid, width):
    """Hump around `mid`, `width` in octaves."""
    return np.exp(-0.5 * (np.log2(f / mid) / width) ** 2)


def lower(x, by):
    """Deeper and longer, like a tape that runs slower. 0.5 is one octave."""
    return np.interp(np.arange(int(len(x) / by)) * by, np.arange(len(x)), x)


def fall(t, decay, attack=0.001):
    x = secs(t)
    return np.minimum(x / attack, 1.0) * np.exp(-x / decay)


def swell(t, up, down):
    x = secs(t)
    return np.clip(x / up, 0, 1) ** 0.7 * np.clip((t - x) / down, 0, 1) ** 1.3


def ring(r, t, parts, spread=0.012):
    """Struck thing: (frequency, strength, decay) of each of its tones."""
    x = secs(t)
    out = np.zeros(len(x))
    for f, a, d in parts:
        f *= 1 + r.uniform(-spread, spread)
        out += a * np.sin(2 * np.pi * f * x + r.uniform(0, 6.28)) * np.exp(-x / d)
    return out * np.minimum(x / 0.0008, 1.0)


def thump(t, f0, f1, decay, slide=0.03):
    """Drum-like blow that drops in pitch."""
    x = secs(t)
    f = f1 + (f0 - f1) * np.exp(-x / slide)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-x / decay) * np.minimum(x / 0.002, 1.0)


def click(r, t, lo, hi, decay):
    return hiss(r, t, lo, hi) * fall(t, decay, 0.0004)


def drive(x, much):
    return np.tanh(x * much) / np.tanh(much)


def crumbs(r, t, count, lo, hi, decay=0.012, late=1.0):
    """Many small stones, most of them early."""
    out = empty(t)
    for _ in range(count):
        at = (t - 0.06) * r.random() ** (1.0 + late)
        f = np.exp(r.uniform(np.log(lo), np.log(hi)))
        d = decay * r.uniform(0.5, 1.6)
        grain = ring(r, 0.06, [(f, 0.7, d), (f * 1.73, 0.4, d * 0.6)]) + click(r, 0.06, f * 0.7, f * 2.5, d * 0.5)
        put(out, at, grain, r.uniform(0.25, 1.0) * (1.0 - 0.7 * at / t))
    return out


def horn(r, notes, warm=1.0, voices=3):
    """Blown horn. notes: (start, length, frequency). Louder means brighter, as on a real one."""
    out = empty(max(a + n for a, n, _ in notes) + 0.3)
    for start, long, f0 in notes:
        for v in range(voices):
            x = secs(long + 0.12)
            env = np.clip(x / 0.07, 0, 1) * np.clip((long + 0.12 - x) / 0.16, 0, 1)
            wob = 1 + 0.004 * np.sin(2 * np.pi * r.uniform(4.6, 5.6) * x + r.uniform(0, 6)) * np.clip(x * 2 - 0.4, 0, 1)
            scoop = 1 - 0.05 * np.exp(-x / 0.035)
            ph = 2 * np.pi * np.cumsum(f0 * (1 + r.uniform(-0.004, 0.004)) * wob * scoop) / SR
            tone = np.zeros(len(x))
            for h in range(1, 15):
                if f0 * h < 9000:
                    tone += np.sin(ph * h) * (env ** (1 + 0.22 * h)) * np.exp(-((h - 1.5) ** 2) / (22 * warm)) / (1 + 0.12 * h)
            put(out, start + r.uniform(0, 0.02) * v, tone + hiss(r, long + 0.12, 300, 1800)[:len(x)] * env * 0.12, 1 / voices)
    return out


def bell(r, f, t=1.2, bright=1.0):
    return ring(r, t, [(f, 1.0, 0.36 * t), (f * 2.0, 0.45 * bright, 0.22 * t), (f * 2.99, 0.28 * bright, 0.13 * t), (f * 5.4, 0.14 * bright, 0.05 * t)], 0.001)


def pluck(r, f, t=0.7, dull=0.5):
    """Plucked string: noise that runs round a loop and loses its highs."""
    n = int(SR / f)
    line = band(r.uniform(-1, 1, n * 8), 60, 5000)[:n]
    out = np.zeros(int(t * SR) // n * n + n)
    for i in range(0, len(out), n):
        out[i:i + n] = line
        line = 0.996 * ((1 - dull) * line + dull * np.roll(line, 1))
    return out[:int(t * SR)] / (np.abs(out).max() + 1e-9)


def voice(r, t, f0, vowel, glide=0.0):
    """One singing or shouting throat."""
    x = secs(t)
    f = f0 * (1 + glide * x / t) * (1 + 0.012 * np.sin(2 * np.pi * r.uniform(4, 6) * x)) * (1 - 0.12 * np.exp(-x / 0.04))
    ph = np.cumsum(f) / SR + r.random()
    saw = 2 * (ph % 1) - 1
    out = np.zeros(len(x))
    for k, mid in enumerate(vowel):
        out += band(saw, mid * 0.88, mid * 1.13, 2) * [1.0, 0.75, 0.4][k]
    return out + band(saw, 60, 400) * 0.25


def crowd(r, t, count, vowel, low=95, high=190, glide=0.0, late=0.12):
    out = empty(t)
    for _ in range(count):
        n = t * r.uniform(0.6, 0.85)
        put(out, r.uniform(0, late), voice(r, n, r.uniform(low, high), [m * r.uniform(0.92, 1.1) for m in vowel], glide) * swell(n, 0.05, n * 0.55), 1 / count ** 0.6)
    return out


STONE = [(830, 0.5, 0.03), (1490, 0.45, 0.022), (2370, 0.35, 0.016), (3920, 0.2, 0.01)]
WOOD = [(310, 1.0, 0.045), (655, 0.6, 0.03), (1190, 0.35, 0.018), (2050, 0.15, 0.01)]
IRON = [(1180, 0.5, 0.28), (2210, 0.5, 0.22), (3470, 0.4, 0.16), (5230, 0.3, 0.1), (7100, 0.15, 0.06)]
AH = [700, 1150, 2500]
EH = [530, 1750, 2450]
OH = [450, 850, 2400]


def scaled(parts, by, longer=1.0):
    return [(f * by, a, d * longer) for f, a, d in parts]


# --- digging and work

@recipe("pick_soil", 4, loud=-17)
def _(r):
    out = empty(0.3)
    put(out, 0, thump(0.2, 190, 85, 0.045))
    put(out, 0, click(r, 0.2, 250, 1900, 0.035), 1.6)
    return put(out, 0.03, crumbs(r, 0.26, 9, 500, 1800, 0.008), 0.35)


@recipe("pick_stone", 5, loud=-17)
def _(r):
    k = r.uniform(0.88, 1.12)
    out = empty(0.35)
    put(out, 0, ring(r, 0.3, scaled(STONE, k)))
    put(out, 0, ring(r, 0.3, scaled(IRON, 1.5 * k, 0.22)), 0.3)
    put(out, 0, thump(0.2, 210, 120, 0.025), 0.7)
    put(out, 0, click(r, 0.1, 1500, 7000, 0.006), 1.2)
    return put(out, 0.03, crumbs(r, 0.3, 7, 1200, 4200, 0.007), 0.3)


@recipe("pick_hard", 4, loud=-17)
def _(r):
    k = r.uniform(0.94, 1.08)
    out = empty(0.5)
    put(out, 0, ring(r, 0.5, scaled(IRON, 1.25 * k, 0.45)), 0.7)
    put(out, 0, ring(r, 0.3, scaled(STONE, 1.3 * k)), 0.8)
    put(out, 0, thump(0.2, 180, 100, 0.022), 0.6)
    return put(out, 0, click(r, 0.1, 2500, 9000, 0.005), 1.3)


@recipe("crumble", 4, loud=-17)
def _(r):
    out = empty(0.9)
    put(out, 0, hiss(r, 0.5, 90, 700) * fall(0.5, 0.09, 0.01), 1.6)
    put(out, 0, crumbs(r, 0.9, 46, 350, 2600, 0.012, 0.8), 0.7)
    return put(out, 0.02, thump(0.3, 120, 60, 0.07), 0.7)


@recipe("hammer_wood", 4, loud=-17)
def _(r):
    k = r.uniform(0.86, 1.14)
    out = empty(0.3)
    put(out, 0, ring(r, 0.3, scaled(WOOD, k)))
    put(out, 0, click(r, 0.1, 900, 4500, 0.006), 0.9)
    return put(out, 0, ring(r, 0.2, scaled(IRON, 1.9, 0.12)), 0.18)


@recipe("anvil", 4, loud=-17)
def _(r):
    k = r.uniform(0.98, 1.03)
    out = empty(1.1)
    put(out, 0, ring(r, 1.1, scaled(IRON, k, 1.1), 0.004))
    put(out, 0, ring(r, 0.6, [(1190 * k, 0.4, 0.2), (2230 * k, 0.3, 0.18)], 0.004))
    put(out, 0, thump(0.2, 260, 150, 0.03), 0.8)
    put(out, 0, click(r, 0.05, 2500, 9000, 0.004), 1.0)
    return put(out, 0.19, ring(r, 0.8, scaled(IRON, k, 0.6), 0.004), r.uniform(0.1, 0.25))  # the hammer bounces


@recipe("saw", 4, loud=-20)
def _(r):
    t = r.uniform(0.42, 0.5)
    x = secs(t)
    teeth = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * np.cumsum(75 + 50 * np.sin(np.pi * x / t)) / SR))
    body = moving(r, t, lambda at, f: bump(f, 1300 + 900 * np.sin(np.pi * min(at / t, 1)), 0.7) + 0.35 * bump(f, 420, 0.4))
    return body * teeth * swell(t, 0.09, 0.16)


@recipe("chisel", 4, loud=-19)
def _(r):
    out = empty(0.4)
    for k in range(2):
        g = [0.55, 1.0][k]
        at = 0.13 * k
        put(out, at, ring(r, 0.25, scaled(IRON, 2.0 * r.uniform(0.95, 1.05), 0.16)), 0.45 * g)
        put(out, at, ring(r, 0.2, scaled(STONE, 1.25)), 0.8 * g)
        put(out, at, click(r, 0.05, 2500, 8000, 0.004), g)
    return put(out, 0.16, crumbs(r, 0.24, 6, 1800, 5000, 0.006), 0.25)


@recipe("chop", 3, loud=-17)
def _(r):
    out = empty(0.4)
    put(out, 0, thump(0.25, 230, 110, 0.05))
    put(out, 0, ring(r, 0.25, scaled(WOOD, 0.72 * r.uniform(0.9, 1.1))), 0.8)
    return put(out, 0, click(r, 0.15, 500, 3500, 0.018), 1.1)


@recipe("dig_bed", 3, loud=-20)
def _(r):
    out = empty(0.4)
    put(out, 0, hiss(r, 0.3, 400, 2600) * swell(0.3, 0.04, 0.22), 1.0)
    return put(out, 0.04, crumbs(r, 0.35, 12, 400, 1500, 0.007), 0.6)


@recipe("ratchet", 3, loud=-20)
def _(r):
    out = empty(0.45)
    n = r.integers(4, 7)
    for k in range(n):
        at = 0.055 * k + r.uniform(0, 0.006)
        put(out, at, ring(r, 0.12, scaled(IRON, 1.6 + 0.03 * k, 0.09)), 0.5)
        put(out, at, ring(r, 0.1, scaled(WOOD, 1.8, 0.5)), 0.6)
        put(out, at, click(r, 0.03, 2000, 7000, 0.003), 0.7)
    return out


@recipe("stir", 4, loud=-21)
def _(r):
    out = empty(0.7)
    for _ in range(r.integers(4, 7)):
        f = r.uniform(230, 560)
        x = secs(0.12)
        blub = np.sin(2 * np.pi * np.cumsum(f * (1 + 5 * x)) / SR) * fall(0.12, 0.03, 0.006)
        put(out, r.uniform(0, 0.55), blub, r.uniform(0.4, 1))
    return put(out, 0, hiss(r, 0.6, 350, 1500) * swell(0.6, 0.2, 0.35), 0.25)


@recipe("grind", 3, loud=-21)
def _(r):
    t = 0.7
    x = secs(t)
    rough = 0.6 + 0.4 * np.sin(2 * np.pi * 23 * x + r.uniform(0, 6)) * np.sin(2 * np.pi * 9.1 * x)
    return (hiss(r, t, 160, 900) + 0.4 * hiss(r, t, 1500, 3800)) * rough * swell(t, 0.18, 0.3)


@recipe("quench", 2, loud=-20)
def _(r):
    t = 1.0
    return moving(r, t, lambda at, f: bump(f, 5200 - 2200 * at, 0.8)) * fall(t, 0.28, 0.03)


# --- goods and dwarves

@recipe("drop", 4, loud=-20)
def _(r):
    out = empty(0.35)
    for k in range(r.integers(2, 4)):
        at = 0.05 * k + r.uniform(0, 0.02)
        put(out, at, ring(r, 0.2, scaled(WOOD, r.uniform(0.7, 1.2), 0.8)), 0.8)
        put(out, at, crumbs(r, 0.15, 4, 700, 2600, 0.008), 0.6)
    return put(out, 0, thump(0.2, 160, 90, 0.04), 0.6)


@recipe("munch", 2, loud=-23)
def _(r):
    out = empty(0.6)
    for k in range(3):
        put(out, 0.17 * k, moving(r, 0.12, lambda at, f: bump(f, 900 + 5000 * at, 0.7)) * fall(0.12, 0.03, 0.008), r.uniform(0.6, 1))
    return out


@recipe("cheers", 2, loud=-21)
def _(r):
    """Two mugs meet."""
    out = empty(0.6)
    for at, g in [(0, 1.0), (0.035, 0.6)]:
        put(out, at, ring(r, 0.4, [(1650, 0.5, 0.07), (2790, 0.4, 0.05), (4300, 0.2, 0.03)], 0.05), g)
        put(out, at, ring(r, 0.2, scaled(WOOD, 1.3)), 0.7 * g)
    return out


@recipe("thud", 2, loud=-18)
def _(r):
    out = empty(0.35)
    put(out, 0, thump(0.35, 130, 55, 0.07))
    return put(out, 0, hiss(r, 0.2, 200, 1400) * fall(0.2, 0.03), 0.7)


@recipe("bonk", 1, loud=-18)
def _(r):
    out = empty(1.1)
    put(out, 0, ring(r, 0.4, scaled(WOOD, 1.5, 1.6)))
    for k in range(4):
        put(out, 0.2 + 0.16 * k, bell(r, [2093, 2637, 2349, 2794][k], 0.4), 0.16)
    return out


@recipe("hello", 3, loud=-19)
def _(r):
    """A dwarf moves in: a short "Hey-ho" with a little bell above it."""
    f = r.uniform(120, 160)
    out = empty(0.9)
    put(out, 0, voice(r, 0.2, f, EH, 0.1) * swell(0.2, 0.03, 0.1))
    put(out, 0.23, voice(r, 0.42, f * 1.26, OH, -0.12) * swell(0.42, 0.04, 0.3))
    return put(out, 0.23, bell(r, 1319, 0.6), 0.12)


# --- voices of the elves

def throat(r, f, shape, rasp=0.0, breath=0.1):
    """A voice that follows a curve of pitch. `shape` holds the vowel over time: rows of three formants.
    `rasp` roughens it, `breath` is the air in it."""
    n = len(f)
    t = n / SR
    x = np.arange(n) / SR
    rough = band(r.standard_normal(n), 20, 90)
    rough /= np.std(rough) + 1e-9
    ph = np.cumsum(f * (1 + 0.006 * np.sin(2 * np.pi * 5.3 * x + r.uniform(0, 6)) + 0.03 * rasp * rough)) / SR
    source = (2 * (ph % 1) - 1) * (1 + 0.45 * rasp * rough) + breath * r.standard_normal(n)
    out = np.zeros(n)
    rows = len(shape)
    for k, vowel in enumerate(shape):  # from one vowel into the next
        mix = np.clip(1 - np.abs(x / t * max(rows - 1, 1) - k), 0, 1) if rows > 1 else 1.0
        for mid, gain in zip(vowel, (1.0, 0.7, 0.35)):
            out += band(source, mid * 0.86, mid * 1.16, 2) * gain * mix
    return out + band(source, f.min() * 0.7, f.max() * 1.4) * 0.3


def glide(t, *points):
    """Curve through (time from 0 to 1, value)."""
    a, b = zip(*points)
    return np.interp(np.linspace(0, 1, int(t * SR)), a, b)


def higher(vowel, by):
    return [m * by for m in vowel]


@recipe("elf_dies", 6, loud=-23)
def _(r):
    """A short cry that sinks and fades. Elves have light voices."""
    t = r.uniform(0.32, 0.5)
    f = r.uniform(250, 400)
    vowels = [[AH, OH], [EH, AH], [OH, [350, 750, 2300]]][int(r.integers(3))]
    cry = throat(r, glide(t, (0, f * 0.95), (0.12, f * 1.18), (0.45, f * 0.95), (1, f * 0.58)), [higher(v, 1.15) for v in vowels], 0.25, 0.22)
    return np.append(cry * swell(t, 0.025, t * 0.8), empty(0.05))


@recipe("boss_dies", 2, loud=-17)
def _(r):
    """A long groan that sinks, then the heavy fall."""
    t = 1.25
    f = r.uniform(125, 150)
    out = empty(2.0)
    put(out, 0, drive(throat(r, glide(t, (0, f), (0.1, f * 1.35), (0.4, f * 1.05), (1, f * 0.5)), [AH, AH, OH, [350, 700, 2200]], 0.6, 0.2) * swell(t, 0.03, 0.95), 1.6))
    put(out, 1.12, thump(0.6, 95, 42, 0.16), 0.55)
    put(out, 1.13, crumbs(r, 0.6, 14, 400, 1800), 0.2)
    return out


@recipe("cry_bulwark", 2, loud=-15)
def _(r):
    """"Haaa-ruh!" from a big chest, then the fist on the shield."""
    out = empty(2.1)
    f = r.uniform(98, 108)
    for k in range(3):  # one chest, but wide
        g = f * [1.0, 1.006, 0.5][k]
        a = throat(r, glide(0.78, (0, g * 0.8), (0.15, g * 1.3), (0.8, g * 1.42), (1, g * 1.3)), [AH, AH, EH], 0.5, 0.25) * swell(0.78, 0.05, 0.12)
        b = throat(r, glide(0.42, (0, g * 1.5), (0.3, g * 1.4), (1, g * 0.85)), [AH, OH], 0.6, 0.2) * swell(0.42, 0.02, 0.3)
        put(out, 0, a, [1.0, 0.8, 0.45][k])
        put(out, 0.8, b, [1.2, 0.95, 0.5][k])
    out = drive(out / (np.abs(out).max() + 1e-9), 2.2)
    for at in (1.2, 1.42):
        put(out, at, ring(r, 0.6, scaled(IRON, 0.36, 0.9), 0.03), 0.4)
        put(out, at, thump(0.3, 150, 62, 0.07), 0.6)
    return out


@recipe("cry_rider", 2, loud=-22)
def _(r):
    """The scream of the eagle: high, hoarse, and falling."""
    out = empty(1.75)
    for at, t, top, g in [(0, 0.24, 2350, 0.6), (0.3, 1.2, 2750, 1.0)]:
        top *= r.uniform(0.96, 1.04)
        x = secs(t)
        flutter = band(r.standard_normal(len(x)), 25, 110)
        flutter /= np.std(flutter) + 1e-9
        f = glide(t, (0, top * 0.72), (0.09, top), (0.4, top * 0.93), (1, top * 0.62)) * (1 + 0.012 * flutter)
        ph = 2 * np.pi * np.cumsum(f) / SR
        tone = np.sin(ph) + 0.5 * np.sin(2 * ph + 0.4) + 0.22 * np.sin(3 * ph) + 0.35 * np.sin(0.5 * ph)
        air = moving(r, t, lambda now, q, f=f, t=t: bump(q, f[min(int(now * SR), len(f) - 1)], 0.16))[:len(x)]
        put(out, at, (tone * (1 + 0.3 * flutter) * 0.4 + air / (np.std(air) + 1e-9) * 0.16) * swell(t, 0.03, t * 0.6), g)
    return out + 0.16 * np.append(empty(0.17), out)[:len(out)]  # thrown back by the rock


@recipe("laugh_witch", 3, loud=-18)
def _(r):
    """"Hee-hee-hee-heh": each one shorter than a breath, sinking to the end."""
    count = int(r.integers(5, 7))
    out = empty(0.17 * count + 0.75)
    f = r.uniform(390, 440)
    at = 0.0
    for k in range(count):
        last = k == count - 1
        n = 0.34 if last else 0.125
        g = f * (1.12 if k == 1 else 1.0) * 0.93 ** k
        put(out, at, hiss(r, 0.05, 1200, 4500) * swell(0.05, 0.015, 0.035), 0.35)  # the h
        ha = throat(r, glide(n, (0, g * 1.12), (0.3, g * 1.2), (1, g * (0.6 if last else 0.86))), [higher(EH, 1.12), higher(AH, 1.1) if last else higher(EH, 1.05)], 0.55, 0.2)
        put(out, at + 0.03, ha * swell(n, 0.018, n * 0.7), 1.0 - 0.07 * k)
        at += 0.158 + 0.012 * k + r.uniform(-0.01, 0.01)
    return out + 0.2 * np.append(empty(0.11), out)[:len(out)]


# --- news

@recipe("done", 1, loud=-19)
def _(r):
    out = empty(1.4)
    for k, f in enumerate([523, 659, 784]):
        put(out, 0.09 * k, pluck(r, f, 0.8), 0.7)
        put(out, 0.09 * k, bell(r, f * 2, 0.9), 0.22)
    return out


@recipe("level", 1, loud=-19)
def _(r):
    out = empty(1.5)
    for k, f in enumerate([392, 523, 659, 1047]):
        put(out, 0.075 * k, pluck(r, f, 0.8), 0.6)
        put(out, 0.075 * k, bell(r, f * 2, 1.0), 0.25)
    return out


@recipe("vein", 1, loud=-20)
def _(r):
    out = empty(1.8)
    for k, f in enumerate([1568, 1976, 2349, 2637, 3136, 3951]):
        put(out, 0.065 * k + r.uniform(0, 0.015), bell(r, f, 1.0, 0.6), 0.5 - 0.04 * k)
    return out


@recipe("chest", 1, loud=-18)
def _(r):
    """An old hall opens: heavy lid, then coins and a chord."""
    out = empty(2.4)
    x = secs(0.7)
    creak = np.sign(np.sin(2 * np.pi * np.cumsum(38 + 46 * x + 12 * np.sin(9 * x)) / SR))
    put(out, 0, band(creak * r.uniform(0.6, 1.0, len(x)), 420, 1500) * swell(0.7, 0.12, 0.2), 0.7)
    put(out, 0.66, ring(r, 0.4, scaled(WOOD, 0.55, 1.6)), 0.9)
    for _ in range(16):
        put(out, 0.75 + 0.8 * r.random(), ring(r, 0.2, [(r.uniform(3400, 5200), 0.5, 0.05), (r.uniform(6000, 8000), 0.3, 0.03)]), r.uniform(0.1, 0.35))
    for k, f in enumerate([294, 440, 587, 740]):
        put(out, 0.8 + 0.07 * k, pluck(r, f, 1.4, 0.35), 0.45)
    return out


@recipe("save", 1, loud=-22)
def _(r):
    out = empty(0.5)
    put(out, 0, hiss(r, 0.18, 1800, 6500) * swell(0.18, 0.05, 0.1), 0.5)
    return put(out, 0.17, ring(r, 0.25, scaled(WOOD, 0.9)), 0.9)


# --- hand of the player

@recipe("click", 2, loud=-23)
def _(r):
    out = empty(0.12)
    put(out, 0, ring(r, 0.12, scaled(WOOD, 2.3, 0.5)))
    return put(out, 0, click(r, 0.03, 1500, 5000, 0.003), 0.5)


@recipe("mark", 3, loud=-24)
def _(r):
    """Chalk on rock."""
    t = 0.16
    return moving(r, t, lambda at, f: bump(f, 2600 + 6000 * at, 0.5)) * swell(t, 0.02, 0.09)


@recipe("unmark", 2, loud=-24)
def _(r):
    t = 0.2
    return moving(r, t, lambda at, f: bump(f, 2200 - 5500 * at, 0.6)) * swell(t, 0.05, 0.1)


@recipe("place", 2, loud=-20)
def _(r):
    out = empty(0.4)
    for at, g in [(0, 0.8), (0.1, 1.0)]:
        put(out, at, ring(r, 0.25, scaled(WOOD, 0.8 * r.uniform(0.95, 1.05))), g)
        put(out, at, thump(0.2, 150, 85, 0.035), 0.6 * g)
    return out


@recipe("deny", 1, loud=-21)
def _(r):
    out = empty(0.35)
    for k in range(2):
        put(out, 0.11 * k, ring(r, 0.2, [(196 / (1 + 0.12 * k), 1, 0.05), (415, 0.4, 0.03), (790, 0.15, 0.02)]))
    return out


# --- dangers in the rock

@recipe("gas", 1, loud=-18)
def _(r):
    t = 1.6
    return moving(r, t, lambda at, f: bump(f, 3000 + 1500 * at, 0.9) + 0.3 * bump(f, 700, 0.5)) * swell(t, 0.08, 0.8)


@recipe("flood", 1, loud=-16)
def _(r):
    t = 2.2
    x = secs(t)
    out = moving(r, t, lambda at, f: bump(f, 500 + 700 * np.exp(-at * 2), 1.3)) * fall(t, 0.8, 0.05)
    out = out / np.abs(out).max() * (1 + 0.3 * np.interp(x, np.arange(0, t + 0.1, 0.05), r.uniform(-1, 1, int(t / 0.05) + 2)[:len(np.arange(0, t + 0.1, 0.05))]))
    put(out, 0, crumbs(r, 0.7, 22, 300, 1700, 0.014), 0.4)
    return put(out, 0, thump(0.6, 95, 42, 0.18), 0.7)


@recipe("boom", 3, loud=-11)
def _(r):
    t = 2.2
    out = moving(r, t, lambda at, f: 1 / (1 + (f / (5000 * np.exp(-at * 7) + 170)) ** 2)) * fall(t, 0.38, 0.002)
    out = drive(out / np.abs(out).max() * 1.4, 1.8)
    put(out, 0, thump(1.0, 130, 36, 0.3, 0.06), 1.0)
    return put(out, 0.12, crumbs(r, 1.8, 40, 250, 1900, 0.016, 0.6), 0.28)


@recipe("hammer", 3, loud=-12)
def _(r):
    """The hammer of the last boss: a dull blow of iron on rock, then the mountain trembles and comes to rest."""
    t = 3.2
    s = secs(t)
    out = moving(r, t, lambda at, f: 1 / (1 + (f / (900 * np.exp(-at * 10) + 85)) ** 3)) * fall(t, 0.55, 0.002)
    out = out / np.abs(out).max() * (1 + 0.35 * np.sin(2 * np.pi * (7.5 + r.uniform(-0.6, 0.6)) * s) * np.clip(s * 4, 0, 1))
    put(out, 0, thump(1.4, 88, 31, 0.42, 0.05), 1.3)
    put(out, 0.01, ring(r, 0.8, [(196, 1.0, 0.16), (311, 0.6, 0.10), (523, 0.3, 0.05)]), 0.16)
    put(out, 0.18, thump(1.0, 58, 33, 0.35, 0.08), 0.55)
    return put(out, 0.25, crumbs(r, 2.4, 34, 180, 1100, 0.02, 0.8), 0.22)


@recipe("thunder", 3, loud=-13)
def _(r):
    """Close by: a sharp crack, then a deep roll that dies away."""
    t = 4.0
    out = moving(r, t, lambda at, f: 1 / (1 + (f / (3200 * np.exp(-at * 9) + 120)) ** 2)) * fall(t, 0.75, 0.002)
    out = drive(out / np.abs(out).max() * 1.2, 1.5)
    put(out, 0, crumbs(r, 0.25, 26, 900, 4200, 0.006, 0.7), 0.5)
    for k in range(4):
        put(out, 0.25 + 0.5 * k + r.uniform(0, 0.3), thump(1.4, 70, 34, 0.4, 0.08), 0.7 * 0.7 ** k)
    return out


@recipe("thunder_far", 3, loud=-24)
def _(r):
    """Only a low roll that comes and goes."""
    t = 5.0
    out = empty(t)
    for k in range(6):
        put(out, 0.1 + 0.5 * k + r.uniform(0, 0.35), hiss(r, 1.8, 35, 150) * swell(1.8, 0.25, 0.9), r.uniform(0.4, 1.0) * 0.8 ** k)
    return out


# --- traps and fight

@recipe("rocks", 2, loud=-15)
def _(r):
    out = empty(1.4)
    for k in range(7):
        at = 0.1 * k + r.uniform(0, 0.07)
        put(out, at, thump(0.3, r.uniform(120, 200), r.uniform(60, 90), 0.05), 0.8)
        put(out, at, ring(r, 0.2, scaled(STONE, r.uniform(0.35, 0.6), 1.3)), 0.7)
    return lower(put(out, 0, crumbs(r, 1.4, 40, 300, 2000, 0.012, 0.3), 0.35), 0.62)


@recipe("roll", 1, loud=-15)
def _(r):
    t = 3.2
    x = secs(t)
    turn = 0.62 + 0.38 * np.sin(2 * np.pi * np.cumsum(3.5 + 2.8 * x / t) / SR)
    low = hiss(r, t, 40, 220) * 1.4 + hiss(r, t, 250, 900) * 0.45
    out = low * turn * swell(t, 0.25, 1.4)
    put(out, 0, ring(r, 0.4, scaled(WOOD, 0.6, 1.5)), 0.6)
    return lower(put(out, 0.1, crumbs(r, 2.8, 36, 300, 1600, 0.012, 0.0), 0.25), 0.7)


def whoosh(r, t, low, high):
    """Something quick flies past: the air rises and falls in pitch."""
    k = r.uniform(0.92, 1.08)
    return moving(r, t, lambda at, f: bump(f, k * (low + (high - low) * np.sin(np.pi * min(at / t, 1))), 0.45)) * swell(t, 0.25 * t, 0.5 * t)


@recipe("bolt", 3, loud=-23)
def _(r):
    """Like the leap of the dancers, but heavier."""
    return whoosh(r, 0.42, 420, 3300)


@recipe("arrow", 4, loud=-25)
def _(r):
    """Like the leap of the dancers, but shorter and lighter."""
    return whoosh(r, 0.25, 800, 4700)


@recipe("hit", 5, loud=-19)
def _(r):
    out = empty(0.25)
    put(out, 0, thump(0.2, 210, 95, 0.035))
    put(out, 0, click(r, 0.12, 500, 3200, 0.016), 1.1)
    return put(out, 0, ring(r, 0.2, scaled(IRON, r.uniform(0.9, 1.3), 0.12)), 0.25)


@recipe("clash", 4, loud=-19)
def _(r):
    out = empty(0.8)
    k = r.uniform(1.1, 1.5)
    put(out, 0, ring(r, 0.8, scaled(IRON, k, 0.7)), 0.7)
    put(out, 0.012, ring(r, 0.8, scaled(IRON, k * 1.19, 0.5)), 0.5)
    put(out, 0.01, moving(r, 0.18, lambda at, f: bump(f, 6500, 0.5)) * swell(0.18, 0.01, 0.15), 0.35)
    return put(out, 0, click(r, 0.05, 2000, 8000, 0.005), 0.8)


@recipe("siege", 4, loud=-15)
def _(r):
    """Blows against the gate."""
    out = empty(0.8)
    put(out, 0, thump(0.6, 110, 48, 0.13))
    put(out, 0, ring(r, 0.5, scaled(WOOD, 0.38 * r.uniform(0.93, 1.07), 2.6)), 0.9)
    put(out, 0, click(r, 0.15, 300, 2200, 0.02), 0.9)
    return put(out, 0.05, crumbs(r, 0.6, 8, 500, 2000, 0.01), 0.3)


@recipe("puff", 3, loud=-20)
def _(r):
    """An elf is gone."""
    t = 0.5
    out = moving(r, t, lambda at, f: bump(f, 900 + 2400 * at, 0.8)) * fall(t, 0.12, 0.012)
    out = out / np.abs(out).max()
    f = r.uniform(0.94, 1.06)
    for k, n in enumerate([1760, 1397, 1175]):
        put(out, 0.05 * k, bell(r, n * f, 0.4, 0.4), 0.16)
    return out


@recipe("leap", 2, loud=-22)
def _(r):
    t = 0.32
    return moving(r, t, lambda at, f: bump(f, 700 + 5200 * np.sin(np.pi * min(at / t, 1)), 0.45)) * swell(t, 0.08, 0.16)


@recipe("hatch", 1, loud=-15)
def _(r):
    out = empty(1.0)
    put(out, 0, ring(r, 0.2, scaled(IRON, 0.8, 0.3)), 0.6)
    put(out, 0.07, ring(r, 0.6, scaled(WOOD, 0.45, 2.4)), 1.1)
    put(out, 0.07, thump(0.5, 140, 55, 0.1), 1.0)
    return put(out, 0.32, ring(r, 0.4, scaled(WOOD, 0.6, 1.4)), 0.45)


@recipe("pour", 1, loud=-18)
def _(r):
    t = 1.6
    out = moving(r, t, lambda at, f: bump(f, 380, 0.9)) * swell(t, 0.12, 0.8)
    out = out / np.abs(out).max() * 0.6
    for _ in range(22):
        f = r.uniform(120, 340)
        x = secs(0.16)
        put(out, r.uniform(0, 1.2), np.sin(2 * np.pi * np.cumsum(f * (1 + 4 * x)) / SR) * fall(0.16, 0.04, 0.008), r.uniform(0.2, 0.6))
    return out


@recipe("ignite", 1, loud=-15)
def _(r):
    t = 1.2
    return moving(r, t, lambda at, f: bump(f, 260 + 1500 * np.exp(-((at - 0.18) / 0.15) ** 2), 1.2)) * swell(t, 0.14, 0.95)


# --- signals and endings. Everything stands in D, so that they fit together.

@recipe("horn", 1, loud=-16)
def _(r):
    """The horn of the keep, blown by the player."""
    return horn(r, [(0, 0.35, 147), (0.38, 1.3, 220)], 1.0)


@recipe("horn_elves", 1, loud=-15)
def _(r):
    """The elves are coming: higher, thinner, with a sour interval, and drums below."""
    out = np.append(horn(r, [(0, 0.45, 294), (0.5, 0.4, 349), (0.95, 1.5, 311)], 2.2, 2), empty(0.4))
    for at in [0, 0.5, 0.95, 1.2, 1.45, 1.95]:
        put(out, at, thump(0.6, 105, 50, 0.16), 0.55)
    return out


@recipe("wave_over", 1, loud=-15)
def _(r):
    out = np.append(horn(r, [(0, 0.16, 294), (0.19, 0.16, 294), (0.38, 0.3, 370), (0.72, 1.1, 440)], 1.4), empty(0.5))
    put(out, 0.72, horn(r, [(0, 1.1, 220), (0, 1.1, 147)], 1.2, 2), 0.5)
    return put(out, 0.85, crowd(r, 1.4, 14, EH, 100, 210, 0.12), 0.35)


@recipe("victory", 1, loud=-14)
def _(r):
    out = empty(6.5)
    tune = [(0, 0.22, 294), (0.25, 0.22, 294), (0.5, 0.22, 294), (0.75, 0.7, 392), (1.5, 0.45, 370), (2.0, 0.45, 440), (2.5, 2.4, 587)]
    put(out, 0, horn(r, tune, 1.5), 1.0)
    put(out, 0, horn(r, [(a, n, f * 0.5) for a, n, f in tune[:3]] + [(0.75, 0.7, 196), (1.5, 0.45, 185), (2.0, 0.45, 220), (2.5, 2.4, 147), (2.5, 2.4, 220), (2.5, 2.4, 370)], 1.1, 2), 0.6)
    for at in [0.75, 1.5, 2.0, 2.5, 2.75, 3.0, 3.5]:
        put(out, at, thump(0.8, 100, 48, 0.2), 0.6)
    for k in range(9):
        put(out, 2.5 + 0.12 * k, bell(r, [1175, 1480, 1760, 2349][k % 4], 1.6), 0.13)
    put(out, 2.7, crowd(r, 2.0, 22, EH, 100, 220, 0.1), 0.4)
    return put(out, 4.1, crowd(r, 2.0, 22, AH, 100, 220, -0.1), 0.3)


@recipe("defeat", 1, loud=-15)
def _(r):
    out = empty(6.0)
    put(out, 0, horn(r, [(0, 0.8, 220), (0.9, 0.8, 196), (1.8, 0.8, 175), (2.7, 2.4, 147)], 0.7), 1.0)
    put(out, 0, horn(r, [(0, 1.7, 110), (1.8, 0.8, 98), (2.7, 2.4, 73.4), (2.7, 2.4, 110)], 0.8, 2), 0.6)
    for at in [0, 1.8, 2.7]:
        put(out, at, thump(1.4, 75, 38, 0.4), 0.8)
    return put(out, 2.7, crumbs(r, 2.5, 40, 180, 900, 0.02, 0.5), 0.3)


# --- loops

@recipe("loop_wind", loop=True, loud=-24)
def _(r):
    t = 16.0
    x = secs(t)
    turn = 2 * np.pi * x / t
    out = hiss(r, t, 90, 420)
    for k, (lo, hi) in enumerate([(300, 520), (520, 850), (900, 1500)]):
        gust = 0.5 + 0.5 * np.sin(turn * (k + 1) + r.uniform(0, 6)) * np.sin(turn * (k + 2) + r.uniform(0, 6))
        out += hiss(r, t, lo, hi, 3) * gust ** 2 * [1.0, 0.8, 0.35][k]
    return out


@recipe("drip", 4, loud=-31)
def _(r):
    """A drop of water far away, with its echo. Only heard where nothing goes on."""
    f = r.uniform(900, 1900)
    y = secs(0.35)
    drop = np.sin(2 * np.pi * np.cumsum(f * (1 + 1.6 * y)) / SR) * fall(0.35, 0.045, 0.002)
    out = empty(1.4)
    for k in range(4):
        put(out, 0.21 * k, drop, 0.42 ** k)
    return out


@recipe("loop_fire", loop=True, loud=-34)
def _(r):
    """Single crackles with silence between them. A bed of noise would hiss all day in the base."""
    t = 14.0
    out = empty(t)
    for _ in range(75):
        f = np.exp(r.uniform(np.log(1200), np.log(6000)))
        put(out, r.uniform(0, t), click(r, 0.03, f * 0.6, f * 1.8, r.uniform(0.001, 0.005)), r.random() ** 3 * 2.4, True)
    return out


@recipe("loop_water", loop=True, loud=-23)
def _(r):
    t = 9.0
    out = hiss(r, t, 350, 1500) * 0.7 + hiss(r, t, 1800, 5500) * 0.35
    for _ in range(260):
        f = np.exp(r.uniform(np.log(380), np.log(1500)))
        y = secs(0.07)
        put(out, r.uniform(0, t), np.sin(2 * np.pi * np.cumsum(f * (1 + 6 * y)) / SR) * fall(0.07, 0.014, 0.003), r.random() ** 2 * 0.55, True)
    return out


@recipe("loop_steam", loop=True, loud=-21)
def _(r):
    t = 4.0
    x = secs(t)
    return (hiss(r, t, 2200, 9000) + hiss(r, t, 500, 1200) * 0.35) * (0.88 + 0.12 * np.sin(2 * np.pi * 28 * x) * np.sin(2 * np.pi * 1.5 * x))


@recipe("loop_beam", loop=True, loud=-24)
def _(r):
    """The crystal beam sings."""
    t = 4.0
    x = secs(t)
    out = np.zeros(len(x))
    for f, a in [(147, 0.5), (294, 0.5), (440, 0.4), (587.25, 0.35), (881, 0.25), (1175, 0.18), (2349.5, 0.1)]:
        f = round(f * t) / t
        out += a * np.sin(2 * np.pi * f * x + 0.8 * np.sin(2 * np.pi * 5 * x) * a) * (0.8 + 0.2 * np.sin(2 * np.pi * r.integers(2, 9) / t * x))
    return out + hiss(r, t, 5000, 11000) * 0.12


# --- files

def level(x, loud):
    """Brings the loudest 50 ms to `loud` without letting any peak clip."""
    x = x - np.mean(x)
    n = SR // 20
    c = np.concatenate([[0.0], np.cumsum(x ** 2)])
    top = np.sqrt((c[n:] - c[:-n]).max() / n) if len(x) > n else np.sqrt(np.mean(x ** 2))
    x = x * 10 ** (loud / 20) / (top + 1e-12)
    over = np.abs(x) > 0.6  # soft knee for the sharpest peaks
    x[over] = np.sign(x[over]) * (0.6 + 0.35 * np.tanh((np.abs(x[over]) - 0.6) / 0.35))
    return x


def make(name, take):
    fn, _, loop, loud = RECIPES[name]
    r = np.random.default_rng(zlib.crc32(("%s/%d" % (name, take)).encode()))
    x = fn(r)
    if not loop:
        x = band(np.append(x, np.zeros(2048)), 30, 16000)[:len(x)]
        n = min(len(x) // 4, SR // 50)
        x[-n:] *= np.linspace(1, 0, n)
        x[:32] *= np.linspace(0, 1, 32)
    return level(x, loud)


def wav(x, loop):
    data = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    body = b"fmt " + struct.pack("<IHHIIHH", 16, 1, 1, SR, SR * 2, 2, 16)
    body += b"data" + struct.pack("<I", len(data)) + data
    if loop:  # tells Godot to repeat the whole file
        body += b"smpl" + struct.pack("<I9I6I", 60, 0, 0, 1000000000 // SR, 60, 0, 0, 0, 1, 0, 0, 0, 0, len(x) - 1, 0, 0)
    return b"RIFF" + struct.pack("<I", len(body) + 4) + b"WAVE" + body


def main():
    force = "--force" in sys.argv
    want = [a for a in sys.argv[1:] if not a.startswith("--")]
    OUT.mkdir(exist_ok=True)
    book = OUT / "generated.json"
    known = json.loads(book.read_text()) if book.exists() else {}
    for name, (_, takes, loop, _) in RECIPES.items():
        if want and not any(w in name for w in want):
            continue
        for k in range(1, takes + 1):
            path = OUT / ("%s_%d.wav" % (name, k))
            if path.exists() and not force and hashlib.md5(path.read_bytes()).hexdigest() != known.get(path.name):
                print("kept, made by hand:", path.name)
                continue
            data = wav(make(name, k), loop)
            path.write_bytes(data)
            known[path.name] = hashlib.md5(data).hexdigest()
    book.write_text(json.dumps(known, indent=1, sort_keys=True))


if __name__ == "__main__":
    main()
