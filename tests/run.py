"""Runs the tests of the game, several at once.

Usage: python tests/run.py [name ...]     without a name: all
Godot is taken from the environment variable GODOT, else from the path.
Pictures and the full output of every test land in a folder of the system for temporary files.
"""
import os
import shutil
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(tempfile.gettempdir(), "summit-keep-tests")
AT_ONCE = 6
ALONE = ["places", "controller", "weight"]  # they need the pointer, or the time of the clock on the wall
LIMIT = 110  # seconds for one test
W10, W10_AUTO, W14, OLD = [os.path.join(HERE, "saves", n + ".dat") for n in ("wave10", "wave10_auto", "wave14", "old_version")]
O = OUT + os.sep
SEED = ["--seed=7"]
# name: (needs a window, arguments, checks that have to pass)
TESTS = {
    # longest first
    "places": (True, [], 30), "controller": (True, [W10_AUTO, O], 54), "king_end": (False, [W10_AUTO], 23), "plans": (False, SEED, 22), "defence": (False, SEED, 20),
    "pages": (True, [W10, O], 39), "music": (True, [], 12), "walks": (False, [], 5), "crews": (True, [W14, O], 26), "eagle_rider": (True, [W14, O], 6), "title": (True, [], 5),
    "springs": (True, [W10_AUTO, O], 17), "weight": (True, [W10_AUTO, O], 16), "grey": (True, [W10_AUTO, O], 7), "pause": (True, [O], 5),
    "lightning_flash": (True, [], 1), "king": (False, [W10_AUTO], 16), "old_save": (False, [OLD], 8), "levels": (False, SEED, 22),
    "traps_special": (False, SEED, 28), "rules": (False, SEED, 49), "crafts": (False, SEED, 1), "picks": (False, SEED, 20),
    "buttons": (False, SEED, 11), "pace": (False, SEED, 20), "snow": (False, SEED, 16), "bosses": (False, SEED, 38), "bulwark": (False, SEED, 20), "cries": (False, SEED, 9), "march": (False, SEED, 12),
    "humans": (False, SEED, 12), "pockets": (False, SEED, 32), "smoke": (False, SEED, 8), "seat": (False, SEED, 7), "hold": (False, SEED, 6), "swap": (False, SEED, 7), "gate": (False, SEED, 4), "lead": (True, [W14], 10), "tip": (False, SEED, 10), "fare": (False, SEED, 9), "stages": (False, SEED, 21), "falls": (False, SEED, 5),
    "shun": (False, SEED, 11), "storm": (False, SEED, 11), "lightning": (False, SEED, 20),
}


def new_home(name):
    """An empty folder that stands in for the one of the user, so that no saved game or setting of the player is touched."""
    home = os.path.join(OUT, "home", name)
    shutil.rmtree(home, ignore_errors=True)
    where = os.path.join(home, "Godot", "app_userdata", "Summit Keep")
    os.makedirs(where, exist_ok=True)
    with open(os.path.join(where, "settings.cfg"), "w") as f:
        f.write("[boxes]\n\nclan=true\nwave=true\ngoods=true\nkeep=false\n")  # as most tests expect it
    return home


def run(name):
    window, args, want = TESTS[name]
    how = ["--audio-driver", "Dummy"] if window else ["--headless", "--fixed-fps", "60"]
    cmd = [GODOT] + how + ["--path", os.path.dirname(HERE), "--script", os.path.join(HERE, name + ".gd"), "--"] + args
    began, log = time.time(), O + name + ".txt"
    env = dict(os.environ, OUTD=O, SAVES=os.path.join(HERE, "saves") + os.sep)
    env.update(dict.fromkeys(["APPDATA", "LOCALAPPDATA", "XDG_DATA_HOME", "XDG_CONFIG_HOME"], new_home(name)))
    note = ""
    with open(log, "w", encoding="utf-8") as f:
        try:
            subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, timeout=LIMIT, env=env)
        except subprocess.TimeoutExpired:
            note = "stopped after %d s" % LIMIT
    with open(log, encoding="utf-8", errors="replace") as f:
        lines = [line.strip() for line in f]
    good = sum(line.startswith("ok ") for line in lines)
    bad = [line for line in lines if line.startswith("FAIL") or "SCRIPT ERROR" in line]
    fine = good == want and not bad and not note
    print("%-4s %-16s %2d of %2d checks  %3d s  %s" % ("ok" if fine else "FAIL", name, good, want, time.time() - began, note), flush=True)
    for line in bad[:6]:
        print("       " + line, flush=True)
    return fine


if __name__ == "__main__":
    GODOT = os.environ.get("GODOT") or shutil.which("godot")
    if not GODOT:
        sys.exit("Godot not found. Set the environment variable GODOT to its program file.")
    unknown = [n for n in sys.argv[1:] if n not in TESTS]
    if unknown:
        sys.exit("No such test: %s. There are: %s" % (", ".join(unknown), ", ".join(sorted(TESTS))))
    todo = sys.argv[1:] or list(TESTS)
    results = [run(n) for n in todo if n in ALONE]
    with ThreadPoolExecutor(AT_ONCE) as pool:
        results += pool.map(run, [n for n in todo if n not in ALONE])
    print("%d of %d tests passed. Output: %s" % (sum(results), len(results), OUT))
    sys.exit(0 if all(results) else 1)
