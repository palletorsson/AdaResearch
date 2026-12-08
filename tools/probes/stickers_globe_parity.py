"""stickers_globe_parity.py - a globe's map in GDScript against the contract, number for number.

A globe is a sticker board whose paper wraps a sphere (ada_encyclopedia/src/lib/stickers.ts, see Board). The game ports
the map (commons/stickers/sticker_data.gd: globe_axes, globe_point, globe_pose, globe_chart, globe_arc) and the tape's
rule (wall_to_chart, tape_frame, tape_point; the contract's is src/lib/globe-tape.ts). This writes one set of cases -
named ones (the paper's middle, its corners, the seam, both poles, a point past the poles, the sphere's centre) and
seeded random ones - runs tools/probes/stickers_globe_map.gd and tools/probes/stickers_globe_map_runner.ts over it and
compares every number: 1e-9, and EXACTLY for what is stored (globe_chart: an op's `at`), for is_globe and for the tape
drawer's copy of the rolls' colours and opacities.

  python tools/probes/stickers_globe_parity.py [--seed=7] [--random=200]

Writes ada_run/stickers/globe/parity/{cases,gd,ts,result}.json. Exit 0 when nothing differs.
"""
import json
import math
import os
import random
import subprocess
import sys

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(REPO, "ada_run", "stickers", "globe", "parity")
GODOT = os.environ.get("GODOT", "C:/Users/palle/Desktop/Godot_v4.6-stable_win64.exe")
TSX = os.path.join(REPO, "..", "ada_encyclopedia", "node_modules", ".bin", "tsx.cmd" if os.name == "nt" else "tsx")
EXACT = {"chart", "chart_back", "is_globe", "tapes", "cap_share", "ink"}


def cases(seed, n):
    rng = random.Random(seed)
    points = [[0, 0], [1, 0.5], [-5.9, 2.9], [6, 0], [-6, 0], [3, 3], [0, -3], [2.5, -2.99], [0.1234, 1.5678], [0, 3.5], [7.5, -4], [-3, 0.00005]]
    ups = [[0, 1, 0], [-0.5, 0.866, 0], [1, 0, 0], [0.7071, -0.7071, 0], [0, 0, 0]]
    sphere = [[0.3, -1.2, 0.7], [0, 0, -1], [0, 1, 0], [0, -2, 0], [0, 0, 0], [1e-12, 0, -1], [-1e-12, 0, -1], [5, 0.00001, 5], [-0.2, 0.9, -0.1]]
    pairs = [[[0, 0], [1, 0.5]], [[0, 0], [0, 0]], [[0, 0], [6, 0]], [[5.9, 1], [-5.9, 1]], [[0, 3], [0, -3]], [[1, 2.9], [-4, 2.9]], [[0, 3], [6, 0]]]
    pieces = [{"at": [6, 3], "turn": 0}, {"at": [1, 1], "turn": 30}, {"at": [11.5, 5.5], "turn": 135}, {"at": [0, 0], "turn": 270}, {"at": [6, 0.01], "turn": 359.99}]
    for _ in range(n):
        points.append([round(rng.uniform(-6.5, 6.5), 4), round(rng.uniform(-3.2, 3.2), 4)])
        v = [rng.uniform(-3, 3) for _ in range(3)]
        sphere.append(v)
        a = rng.uniform(0, 2 * math.pi)
        ups.append([round(math.cos(a), 4), round(math.sin(a), 4), 0]) if len(ups) < 12 else None
        pairs.append([[round(rng.uniform(-6, 6), 4), round(rng.uniform(-3, 3), 4)], [round(rng.uniform(-6, 6), 4), round(rng.uniform(-3, 3), 4)]])
        pieces.append({"at": [round(rng.uniform(0, 12), 4), round(rng.uniform(0, 6), 4)], "turn": round(rng.uniform(0, 360), 2)})
    return {
        "boards": [{"h": 6}, {"h": 2}, {"h": 0.2}],
        "points": points, "ups": ups, "sphere": sphere, "pairs": pairs,
        "walls": [{"w": 12, "h": 6}, {"w": 2.4, "h": 1.6}],
        "pieces": pieces,
        "uv": [[0, 0, 0], [0.1, 0.02, 0.0005], [-0.4, -0.024, 0], [1.3, 0.05, 0.001], [0, 0.036, 0.0009]],
        "flags": [{"globe": True}, {"globe": False}, {"globe": "yes"}, {"globe": 1}, {}, None],
    }


def differ(a, b, exact, path, found):
    if len(found) >= 20:
        return
    if isinstance(a, dict) and isinstance(b, dict):
        for k in sorted(set(a) | set(b)):
            if k not in a or k not in b:
                found.append((path + "/" + k, "missing on one side"))
            else:
                differ(a[k], b[k], exact, path + "/" + k, found)
    elif isinstance(a, list) and isinstance(b, list):
        if len(a) != len(b):
            found.append((path, "lengths %d and %d" % (len(a), len(b))))
            return
        for i, (x, y) in enumerate(zip(a, b)):
            differ(x, y, exact, "%s/%d" % (path, i), found)
    elif isinstance(a, bool) or isinstance(b, bool) or isinstance(a, str) or isinstance(b, str):
        if a != b:
            found.append((path, "%r and %r" % (a, b)))
    elif isinstance(a, (int, float)) and isinstance(b, (int, float)):
        if (a != b) if exact else (abs(a - b) > 1e-9):
            found.append((path, "%r and %r" % (a, b)))
    elif a != b:
        found.append((path, "%r and %r" % (a, b)))


def count(v):
    if isinstance(v, dict):
        return sum(count(x) for x in v.values())
    if isinstance(v, list):
        return sum(count(x) for x in v)
    return 1


def main():
    seed, n = 7, 200
    for a in sys.argv[1:]:
        if a.startswith("--seed="):
            seed = int(a[7:])
        elif a.startswith("--random="):
            n = int(a[9:])
    os.makedirs(OUT, exist_ok=True)
    paths = {k: os.path.join(OUT, k + ".json") for k in ("cases", "gd", "ts", "result")}
    for k in ("gd", "ts", "result"):
        if os.path.exists(paths[k]):
            os.remove(paths[k])
    with open(paths["cases"], "w", encoding="utf-8") as f:
        json.dump(cases(seed, n), f)
    subprocess.run([sys.executable, os.path.join(REPO, "tools", "godot_watchdog.py"), "--expect=" + paths["gd"], "--", GODOT, "--headless", "--path", REPO,
                    "--xr-mode", "off", "--script", "res://tools/probes/stickers_globe_map.gd", "--", "--cases=" + paths["cases"], "--out=" + paths["gd"]],
                   cwd=REPO, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=180)
    subprocess.run([TSX, os.path.join(REPO, "tools", "probes", "stickers_globe_map_runner.ts"), paths["cases"], paths["ts"]], cwd=REPO, check=True, timeout=180)
    if not os.path.exists(paths["gd"]):
        print("FAIL: the game's half wrote nothing (%s)" % paths["gd"])
        return 2
    gd = json.load(open(paths["gd"], encoding="utf-8"))
    ts = json.load(open(paths["ts"], encoding="utf-8"))
    found, numbers = [], 0
    for key in sorted(set(gd) | set(ts)):
        if key not in gd or key not in ts:
            found.append(("/" + key, "missing on one side"))
            continue
        numbers += count(ts[key])
        differ(gd[key], ts[key], key in EXACT, "/" + key, found)
    result = {"seed": seed, "random": n, "values": numbers, "differences": [{"at": p, "what": w} for p, w in found]}
    json.dump(result, open(paths["result"], "w", encoding="utf-8"), indent=1)
    print("globe parity: %d values compared, %d differ" % (numbers, len(found)))
    for p, w in found:
        print("  ", p, w)
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
