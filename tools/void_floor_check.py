#!/usr/bin/env python3
"""CHECK EVERY FLOOR OF THE TOWER, AND SAY WHAT TO CHANGE.
Palle, 2026-11-28: "Can we easily make a tool or process that checks all floors and in an easy way suggest changes?
Finding with 2d checking with 3d and suggesting improvement. Also find floor that are sparse or where artifact is
outside the slab?"

Three steps, each using what the tower already has:

  FIND, in 2D   every floor, in seconds, from the measured footprints (the size surveys the arranger reads):
                works whose boxes overlap, works in a column, works over the slab's edge or a shaft's edge, and how
                full the floor is. A box is an alarm, not a verdict: on floor 4, thirty overlaps were four collisions.
  CHECK, in 3D  only the floors with a suspect, a minute each: tools/probes/floor_collisions.gd gives every part a
                temporary collider from its own mesh and asks the engine what really meets. A floor is checked again
                only when its record in rooms.json has changed.
  SUGGEST       for what really intersects, the shorter of the two moves (along x or along z) that takes the smaller,
                unpinned work clear, with 5 cm to spare; for a work over an edge, the move back onto the slab. A
                suggestion is a first guess: apply it, run again, and the check says whether it held.

    python tools/void_floor_check.py                  2D over every floor; the report, with whatever 3D is on file
    python tools/void_floor_check.py 4,37,81          those floors only
    python tools/void_floor_check.py --3d             and run the 3D check on every floor with a suspect (two at a time)
    python tools/void_floor_check.py --3d --limit=20  ... the twenty most suspect floors first
    python tools/void_floor_check.py --3d=all         ... and then every other floor too: its works' real boxes,
                                                      for the edge and the sparse lists (two hours the first time)

Writes ada_run/floor-check/REPORT.md, report.json and moves.json. To take the suggestions (all, or after deleting
the rows you do not want):   python tools/void_fit.py apply ada_run/floor-check/moves.json
It moves nothing itself.

What it calls a problem:  really colliding (3D: surfaces through each other by 2 cm or more);  over the slab's edge
(a measured work more than 5 cm past it, slab extensions counted as slab);  over a shaft's edge (in the opening by
less than a third of itself: more is taken as standing there on purpose);  sparse (its works, halls and grounds
together cover under 5 % of the slab; a work never measured counts as a 1.3 m box, so read that column too).
"""
from __future__ import annotations

import concurrent.futures
import hashlib
import json
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import void_arrange as va  # noqa: E402  (Floor, inter, area: the arranger's reading of a floor)

OUT = ROOT / "ada_run/floor-check"
EDGE = 0.05          # m: less than this is not an overlap
CLEAR = 0.05         # m: the room a suggested move leaves
TOUCH = 0.02         # m: shallower is resting contact
FAR = 1.5            # m: a move longer than this is not a nudge: decide by eye
PROBE = 2            # tools/probes/floor_collisions.gd VERSION: an older result on file is run again


def floor_hash(record: dict) -> str:
    return hashlib.sha1(json.dumps(record, sort_keys=True, ensure_ascii=False).encode("utf-8")).hexdigest()[:16]


def flags(items: list, fl: va.Floor) -> dict:
    """over the slab's edge, over a shaft's edge, and how full: from boxes, whoever measured them.
    items: {id, artifact, box (x0, z0, x1, z1), pinned, measured}"""
    main = (-fl.W, -fl.D, fl.W, fl.D)
    hall = lambda it: va.area(it["box"]) >= va.wl.ENCLOSURE
    slab = [main] + [it["box"] for it in items if it["artifact"] == "void_slab_extension"]
    shafts = [(f[0], f[1]) for f in fl.fixed if f[3] and f[0].startswith("shaft")]
    # a work whose middle is beyond the slab stands out there on purpose (a cave, an exterior bay): named, not moved
    outside = lambda it: abs((it["box"][0] + it["box"][2]) / 2) > fl.W or abs((it["box"][1] + it["box"][3]) / 2) > fl.D
    solid = [it for it in items if not hall(it) and not outside(it) and it["artifact"] != "void_slab_extension"]
    halls = [it for it in items if hall(it) and it["artifact"] != "void_slab_extension"]
    out = {"edge": [], "shaft": [], "exterior": [{"id": it["id"], "artifact": it["artifact"]} for it in items if outside(it) and not hall(it) and it["artifact"] != "void_slab_extension"]}
    for it in solid:
        if not it["measured"]:
            continue
        t = it["box"]
        on = sum(va.inter(t, r) for r in slab)
        over = [round(v, 2) for v in (-fl.W - t[0], -fl.D - t[1], t[2] - fl.W, t[3] - fl.D)]      # west, north, east, south
        if max(over) > EDGE and on < va.area(t) - 0.01:
            out["edge"].append({"id": it["id"], "artifact": it["artifact"], "over": dict(zip(("west", "north", "east", "south"), over)),
                                "off_the_slab_m2": round(va.area(t) - min(on, va.area(t)), 2), "pinned": it["pinned"]})
        for name, hole in shafts:
            part = va.inter(t, hole)
            if 0.02 < part <= 0.3 * va.area(t):
                out["shaft"].append({"id": it["id"], "artifact": it["artifact"], "shaft": name, "in_the_opening_m2": round(part, 2),
                                     "box": [round(v, 2) for v in t], "hole": list(hole), "pinned": it["pinned"]})
    area_slab = va.area(main) - sum(va.area(h) for _, h in shafts)
    cover = sum(va.inter(it["box"], main) for it in solid) / area_slab
    filled = min(1.0, cover + sum(va.inter(it["box"], main) for it in halls) / area_slab)      # a hall or a ground fills what it stands on
    bare, cells = 0, 0
    for k in range(int(2 * fl.D / 3)):      # the slab in 3 m cells, the shafts' own cells left out
        for i in range(int(2 * fl.W / 3)):
            c = (-fl.W + 3 * i, -fl.D + 3 * k, -fl.W + 3 * i + 3, -fl.D + 3 * k + 3)
            if any(va.inter(c, h) > 0 for _, h in shafts):
                continue
            cells += 1
            bare += 0 if any(va.inter(c, it["box"]) > 0 for it in items) else 1
    out["density"] = {"works": len(solid), "halls": len(halls), "cover": round(cover, 3), "filled": round(filled, 3), "bare_cells": bare, "cells": cells,
                      "unmeasured": len([it for it in items if not it["measured"]]), "sparse": filled < 0.05}
    return out


def find_2d(fl: va.Floor, record: dict) -> dict:
    """the plan's alarms on one floor, from the size surveys"""
    works = [(w, fl.trunk(w, w["home"])) for w in fl.works]
    columns = [f[1] for f in fl.fixed if f[0] == "column"]
    out = {"pairs": [], "columns": []}
    solid = [(w, t) for w, t in works if not w["enclosure"] and w["key"] != "void_slab_extension"]
    for n, (a, ta) in enumerate(solid):
        for b, tb in solid[n + 1:]:
            ox, oz = min(ta[2], tb[2]) - max(ta[0], tb[0]), min(ta[3], tb[3]) - max(ta[1], tb[1])
            if ox > EDGE and oz > EDGE:
                out["pairs"].append({"a": a["id"], "b": b["id"], "m2": round(ox * oz, 2), "measured": a["measured"] and b["measured"]})
        for c in columns:
            ox, oz = min(ta[2], c[2]) - max(ta[0], c[0]), min(ta[3], c[3]) - max(ta[1], c[1])
            if ox > EDGE and oz > EDGE and a["measured"]:
                out["columns"].append({"id": a["id"], "column": [round((c[0] + c[2]) / 2, 2), round((c[1] + c[3]) / 2, 2)], "m2": round(ox * oz, 2)})
    out["rows"] = {w["id"]: {"artifact": w["key"], "home": list(w["home"]), "pinned": w["pinned"], "box": [round(v, 2) for v in t], "area": round(va.area(t), 2)} for w, t in works}
    out |= flags([{"id": w["id"], "artifact": w["key"], "box": t, "pinned": w["pinned"], "measured": w["measured"]} for w, t in works], fl)
    out["measured_by"] = "the size surveys"
    return out


def with_3d(found: dict, data: dict, fl: va.Floor) -> dict:
    """the same flags from the boxes the 3D check measured: every work's real parts below 3.2 m"""
    items = []
    for w in data["works"]:
        if w["kind"] == "building" or not w["parts"]:
            continue
        row = found["rows"].get(w["id"], {})
        items.append({"id": w["id"], "artifact": row.get("artifact") or w.get("artifact") or w["kind"], "box": tuple(w["box"]),
                      "pinned": row.get("pinned", ""), "measured": True})
        if w["id"] in found["rows"]:
            found["rows"][w["id"]]["area"] = round(va.area(tuple(w["box"])), 2)
    found |= flags(items, fl)
    found["measured_by"] = "the 3D check"
    return found


def run_3d(index: int, name: str) -> dict | None:
    folder = "fc_f%03d" % index
    subprocess.run([sys.executable, str(ROOT / "tools/run_floor_probe.py"), name, "floor_collisions.gd", "collisions.json", folder, "--no-opening", "--opera-quiet"],
                   cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")
    result = ROOT / "ada_run/improve" / folder / "collisions.json"
    if not result.exists():
        return None
    data = json.loads(result.read_text(encoding="utf-8"))
    shutil.rmtree(result.parent, ignore_errors=True)      # the runner's folder is scratch; the copy below is what is kept
    return data if data.get("map") == name else None


def suggest(found: dict, solid3d: dict | None, record: dict) -> list:
    """decisions for tools/void_fit.py apply, each with what it is for"""
    rows, out = found["rows"], []
    props = {p["id"]: p for p in record.get("props", []) if p.get("id") and p.get("position")}

    def place(wid):
        return rows[wid]["home"] if wid in rows else list(props[wid]["position"]) if wid in props else None

    def movable(wid):
        return (wid in rows and not rows[wid]["pinned"]) or wid in props

    for e in (solid3d or {}).get("pairs", []):
        if e["verdict"] != "intersecting" or not e.get("clear_a"):
            continue
        a, b = e["a"], e["b"]
        size = lambda w: rows[w]["area"] if w in rows else 1.0 if w in props else 1e9
        who = [w for w in sorted((a, b), key=size) if movable(w)]
        what = "%s is %.0f cm into %s at (%.1f, %.1f), %.1f m up" % (a, e["depth_m"] * 100, b, e["where"][0], e["where"][2], e["where"][1])
        if not who:
            out.append({"problem": what, "why_no_move": "neither can be moved by a nudge (the building, a hall, a set of copies, or unmeasured): decide by eye"})
            continue
        up = e["clear_a"].get("y")
        if up is not None and abs(up) < min(abs(e["clear_a"]["x"]), abs(e["clear_a"]["z"])):
            # one stands IN the other from above: lift the upper one out, do not slide it off
            upper = a if up >= 0 else b
            row = next((r for r in record.get("artifacts", []) + record.get("copies", []) if r.get("id") == upper), None)
            if row is None or not movable(upper):
                out.append({"problem": what, "why_no_move": "%s sits %.1f cm into the other from above and has no height of its own to raise" % (upper, abs(up) * 100)})
            else:
                out.append({"problem": what, "raise": {"id": upper, "from": float(row.get("height", 0)), "to": round(float(row.get("height", 0)) + abs(up) + 0.005, 3)},
                            "how_sure": "3D: first guess, run the check again"})
            continue
        mover = who[0]
        sign = 1.0 if mover == a else -1.0
        dx, dz = e["clear_a"]["x"] * sign, e["clear_a"]["z"] * sign
        axis, step = ("x", dx) if abs(dx) <= abs(dz) else ("z", dz)
        if abs(step) > FAR:
            out.append({"problem": what, "why_no_move": "they are %.1f m into each other's parts: a staging decision, not a nudge" % abs(step)})
            continue
        step += CLEAR if step >= 0 else -CLEAR
        at = place(mover)
        to = [round(at[0] + (step if axis == "x" else 0), 2), round(at[1] + (step if axis == "z" else 0), 2)]
        out.append({"problem": what, "move": {"id": mover, "from": at, "to": to}, "how_sure": "3D: first guess, run the check again"})
    for e in found["edge"]:
        if e["pinned"]:
            out.append({"problem": "%s is over the slab's edge (%s) and is %s" % (e["id"], ", ".join("%s %.2f m" % kv for kv in e["over"].items() if kv[1] > EDGE), e["pinned"]), "why_no_move": "pinned"})
            continue
        at = place(e["id"])
        o = e["over"]
        if at is None:
            continue
        to = [round(at[0] + max(o["west"], 0) + (CLEAR if o["west"] > EDGE else 0) - max(o["east"], 0) - (CLEAR if o["east"] > EDGE else 0), 2),
              round(at[1] + max(o["north"], 0) + (CLEAR if o["north"] > EDGE else 0) - max(o["south"], 0) - (CLEAR if o["south"] > EDGE else 0), 2)]
        out.append({"problem": "%s (%s) is over the slab's edge: %s" % (e["id"], e["artifact"], ", ".join("%s %.2f m" % kv for kv in o.items() if kv[1] > EDGE)),
                    "move": {"id": e["id"], "from": at, "to": to}, "how_sure": "its box, measured by " + found["measured_by"]})
    for e in found["shaft"]:
        b, h, at = e["box"], e["hole"], place(e["id"])
        ways = [(h[0] - b[2], "x"), (h[2] - b[0], "x"), (h[1] - b[3], "z"), (h[3] - b[1], "z")]      # out to the west, east, north, south
        step, axis = min(ways, key=lambda s: abs(s[0]))
        step += CLEAR if step >= 0 else -CLEAR
        if e["pinned"] or abs(step) > FAR or at is None:
            out.append({"problem": "%s reaches %.2f m2 into shaft %s" % (e["id"], e["in_the_opening_m2"], e["shaft"]), "why_no_move": e["pinned"] or "more than a nudge"})
            continue
        to = [round(at[0] + (step if axis == "x" else 0), 2), round(at[1] + (step if axis == "z" else 0), 2)]
        out.append({"problem": "%s (%s) reaches %.2f m2 into shaft %s" % (e["id"], e["artifact"], e["in_the_opening_m2"], e["shaft"]),
                    "move": {"id": e["id"], "from": at, "to": to}, "how_sure": "its box, measured by " + found["measured_by"]})
    return out


def main() -> int:
    args = sys.argv[1:]
    opt = {a.split("=", 1)[0]: (a.split("=", 1)[1] if "=" in a else "") for a in args if a.startswith("--")}
    rooms = json.loads((ROOT / "commons/void/rooms.json").read_text(encoding="utf-8"))["floors"]
    frame = json.loads((ROOT / "commons/void/layout.json").read_text(encoding="utf-8"))
    catalog = json.loads((ROOT / "commons/void/catalog.json").read_text(encoding="utf-8"))["props"]
    timeline = json.loads((ROOT / "commons/data/artifact_timeline.json").read_text(encoding="utf-8"))
    order = {}
    for r in timeline.get("main", []):
        if isinstance(r.get("floor"), int):
            order.setdefault(r["floor"], []).append(r["key"])
    meas = va.wl.measured()
    floors = [int(x) for x in args[0].split(",")] if args and not args[0].startswith("--") else list(range(len(rooms)))
    (OUT / "3d").mkdir(parents=True, exist_ok=True)

    found, read = {}, {}
    for i in floors:
        try:
            read[i] = va.Floor(i, rooms[i], frame, catalog, meas, order.get(i, []))
            found[i] = find_2d(read[i], rooms[i])
        except Exception as error:      # a floor the arranger cannot read is said, not skipped in silence
            found[i] = {"error": "%s: %s" % (type(error).__name__, error)}
    suspects = sorted((i for i in floors if "error" not in found[i] and (found[i]["pairs"] or found[i]["columns"])),
                      key=lambda i: -(len(found[i]["pairs"]) + len(found[i]["columns"])))

    def on_file(i):
        p = OUT / "3d" / ("f%03d.json" % i)
        if p.exists():
            d = json.loads(p.read_text(encoding="utf-8"))
            if d.get("record") == floor_hash(rooms[i]) and d.get("probe") == PROBE:
                return d
        return None

    if "--3d" in opt:
        # the floors with a suspect first, the most suspect of them first; with --3d=all the rest follow
        todo = [i for i in suspects + ([i for i in floors if i not in suspects and "error" not in found[i]] if opt["--3d"] == "all" else []) if on_file(i) is None]
        todo = todo[:int(opt["--limit"])] if opt.get("--limit") else todo
        print("3D: %d floors to check (%d already on file and unchanged), two at a time" % (len(todo), len([i for i in suspects if on_file(i)])), flush=True)

        def job(n_i):
            n, i = n_i
            time.sleep(4.0 * (n % 2))      # never two launches in the same second
            data = run_3d(i, rooms[i]["map"])
            if data is None:
                print("  floor %d %s: no result" % (i, rooms[i]["map"]), flush=True)
                return
            data["record"] = floor_hash(rooms[i])
            (OUT / "3d" / ("f%03d.json" % i)).write_text(json.dumps(data, indent=1, ensure_ascii=False), encoding="utf-8")
            c = data.get("counts", {})
            print("  floor %d %s: %d intersecting, %d touching, %d boxes only" % (i, data["map"], c.get("intersecting", 0), c.get("touching", 0), c.get("boxes only", 0)), flush=True)
        with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
            list(pool.map(job, enumerate(todo)))

    report, moves, lines = [], [], []
    real, cleared, unchecked, edges, shaft, sparse = [], 0, [], [], [], []
    for i in floors:
        f = found[i]
        if "error" in f:
            report.append({"floor": i, "map": rooms[i]["map"], "error": f["error"]})
            continue
        solid3d = on_file(i)
        if solid3d:
            f = found[i] = with_3d(f, solid3d, read[i])
        ideas = suggest(f, solid3d, rooms[i])
        row = {"floor": i, "map": rooms[i]["map"], "suspects_2d": len(f["pairs"]) + len(f["columns"]), "checked_3d": solid3d is not None,
               "measured_by": f["measured_by"], "density": f["density"], "suggestions": ideas}
        if solid3d:
            hits = [e for e in solid3d["pairs"] if e["verdict"] == "intersecting"]
            row["intersecting"] = [{k: e[k] for k in ("a", "b", "depth_m", "where")} | {"parts": e.get("parts", [])[:3]} for e in hits]
            row["touching"] = len([e for e in solid3d["pairs"] if e["verdict"] == "touching"])
            cleared += len([e for e in solid3d["pairs"] if e["verdict"] in ("boxes only", "apart in height", "nested")])
            real += [(i, e) for e in hits]
        elif row["suspects_2d"]:
            unchecked.append(i)
        edges += [(i, e) for e in f["edge"]]
        shaft += [(i, e) for e in f["shaft"]]
        if f["density"]["sparse"]:
            sparse.append(i)
        for idea in ideas:
            if idea.get("move") or idea.get("raise"):
                change = {"position": idea["move"]["to"]} if idea.get("move") else {"height": idea["raise"]["to"]}
                moves.append({"map": rooms[i]["map"], "id": (idea.get("move") or idea["raise"])["id"], "set": change,
                              "note": "%s tools/void_floor_check.py: %s (%s)" % (time.strftime("%Y-%m-%d"), idea["problem"], idea["how_sure"])})
        report.append(row)

    name = lambda i: "%d %s" % (i, rooms[i]["map"])
    say = lambda idea: ("move `%s` (%g, %g) -> (%g, %g)" % (idea["move"]["id"], *idea["move"]["from"], *idea["move"]["to"])) if idea.get("move") else \
        ("raise `%s` from %g to %g m" % (idea["raise"]["id"], idea["raise"]["from"], idea["raise"]["to"])) if idea.get("raise") else "no move: " + idea["why_no_move"]
    lines += ["# Floor check, %s" % time.strftime("%Y-%m-%d %H:%M"), "",
              "%d floors read in 2D. %d have a suspect (boxes that overlap, or a work in a column); %d of those are checked in 3D and %d are not yet." % (
                  len(floors), len(suspects), len([i for i in suspects if on_file(i)]), len(unchecked)),
              "In 3D: **%d pairs really intersect**; %d box overlaps turned out to be nothing." % (len(real), cleared),
              "**%d works over the slab's edge, %d over a shaft's edge, %d sparse floors.** %d moves suggested in `moves.json`." % (len(edges), len(shaft), len(sparse), len(moves)), "",
              "Apply (after deleting the rows you do not want): `python tools/void_fit.py apply ada_run/floor-check/moves.json`, then run this again.", ""]
    lines += ["## Really colliding (3D)", "", "| floor | pair | depth | where (x, up, z) | suggestion |", "|---|---|---|---|---|"]
    for i, e in sorted(real, key=lambda r: -r[1]["depth_m"]):
        idea = next((s for s in next(r for r in report if r["floor"] == i)["suggestions"] if s["problem"].startswith(e["a"] + " is")), None)
        lines.append("| %s | `%s` x `%s` | %.0f cm | %s | %s |" % (name(i), e["a"], e["b"], e["depth_m"] * 100, e["where"], say(idea) if idea else ""))
    lines += ["", "## Over the slab's edge", "", "| floor | work | over by | suggestion |", "|---|---|---|---|"]
    for i, e in edges:
        idea = next((s for s in next(r for r in report if r["floor"] == i)["suggestions"] if s["problem"].startswith(e["id"] + " ")), None)
        lines.append("| %s | `%s` (%s) | %s | %s |" % (name(i), e["id"], e["artifact"], ", ".join("%s %.2f m" % kv for kv in e["over"].items() if kv[1] > EDGE), say(idea) if idea else ""))
    lines += ["", "## Over a shaft's edge", "", "| floor | work | in the opening | suggestion |", "|---|---|---|---|"]
    for i, e in shaft:
        idea = next((s for s in next(r for r in report if r["floor"] == i)["suggestions"] if s["problem"].startswith(e["id"] + " ")), None)
        lines.append("| %s | `%s` (%s) | %.2f m2 of shaft %s | %s |" % (name(i), e["id"], e["artifact"], e["in_the_opening_m2"], e["shaft"], say(idea) if idea else ""))
    lines += ["", "## Sparse floors", "", "| floor | works | halls | covered | bare 3 m cells | measured by | never measured |", "|---|---|---|---|---|---|---|"]
    for i in sorted(sparse, key=lambda i: found[i]["density"]["filled"]):
        d = found[i]["density"]
        lines.append("| %s | %d | %d | %.1f %% | %d of %d | %s | %d |" % (name(i), d["works"], d["halls"], d["filled"] * 100, d["bare_cells"], d["cells"], found[i]["measured_by"], d["unmeasured"]))
    lines += ["", "## Suspect in 2D, not yet checked in 3D", "", ", ".join("%s (%d)" % (name(i), len(found[i]["pairs"]) + len(found[i]["columns"])) for i in unchecked) or "none", "",
              "Run `python tools/void_floor_check.py --3d` (about a minute a floor, two at a time; a floor already checked is skipped until its record changes).", ""]
    beyond = [(i, e) for i in floors if "error" not in found[i] for e in found[i]["exterior"]]
    if beyond:
        lines += ["## Standing beyond the slab (taken as meant)", "", ", ".join("%s `%s`" % (name(i), e["id"]) for i, e in beyond), ""]
    errors = [r for r in report if r.get("error")]
    if errors:
        lines += ["## Floors that could not be read", ""] + ["- %d %s: %s" % (r["floor"], r["map"], r["error"]) for r in errors] + [""]
    (OUT / "REPORT.md").write_text("\n".join(lines), encoding="utf-8")
    (OUT / "report.json").write_text(json.dumps(report, indent=1, ensure_ascii=False), encoding="utf-8")
    (OUT / "moves.json").write_text(json.dumps(moves, indent=1, ensure_ascii=False), encoding="utf-8")
    print("\n".join(lines[:6]))
    print("-> ada_run/floor-check/REPORT.md, report.json, moves.json")
    return 0


if __name__ == "__main__":
    sys.exit(main())
