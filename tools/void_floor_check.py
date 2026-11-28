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

Writes ada_run/floor-check/REPORT.md, report.json and moves.json, and for every floor with a suggestion a picture,
plans/fNNN.png: the floor as it stands above, as suggested below. It moves nothing until asked:

    python tools/void_floor_check.py --apply          take the suggestions in moves.json that rest on the 3D check
    python tools/void_floor_check.py --apply=all      and those that rest only on the size surveys
                                                      (delete the rows you do not want from moves.json first)
--apply writes through tools/rooms_door.py (a snapshot first), stages the same rows on HEAD's copy, and leaves a
record in applied.json. Then run --3d again: the floors that changed are checked again, and that is the proof.

Two things that run into each other ON PURPOSE (a chair put up on a couch) are named once in
commons/void/floor_check_meant.json, {"<Map>": [["<id>", "<id>", "why"]]}, and are not reported again.

What it calls a problem:  really colliding (3D: surfaces through each other by 2 cm or more);  over the slab's edge
(a measured work more than 5 cm past it, slab extensions counted as slab);  over a shaft's edge (in the opening by
less than a third of itself: more is taken as standing there on purpose);  sparse (its works, halls and grounds
together cover under 5 % of the slab; a work never measured counts as a 1.3 m box, so read that column too).
"""
from __future__ import annotations

import concurrent.futures
import hashlib
import json
import re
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
FAR_HIT = 1.0        # m: the same for two works that intersect (an edge may ask for more than a collision may)
ANKLE = 0.15         # m: a contact below this is two bases overlapping on the floor
ROOM = 25.0          # m2: a work with a footprint over this is a room-scale piece; it is not slid for a contact
ASTRIDE = 6.0        # a way out over this many times the contact's depth (+10 cm): one stands astride the other
SEAT = 0.06          # m: a thing sunk no deeper than this into what it stands on is lifted out; deeper is not a seat
OBJECT = 4.0         # m2: a footprint under this is an object that can be lifted; above it, a floor or a build
KIT_NOT = ("museum", "stage", "candidate", "prefab", "association")      # name stems that many unrelated works share
PROBE = 3            # tools/probes/floor_collisions.gd VERSION: an older result on file is run again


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
    out["boxes"] = {it["id"]: [round(v, 2) for v in it["box"]] for it in items}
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


def lands_badly(found: dict, fl: va.Floor, wid: str, at: list, to: list) -> str:
    """what a work would run into where a straight move puts it: a shaft, a column, the edge, another work.
    Compared with where it stands now, so a move that only makes an old overlap smaller is not refused."""
    b = found["boxes"].get(wid)
    if b is None:
        return ""
    dx, dz = to[0] - at[0], to[1] - at[1]
    new = (b[0] + dx, b[1] + dz, b[2] + dx, b[3] + dz)
    main = (-fl.W, -fl.D, fl.W, fl.D)
    for name, hole, top, opening in fl.fixed:
        if opening and name.startswith("shaft") and va.inter(new, hole) > va.inter(b, hole) + 0.02:
            return "would put it %.1f m2 into %s" % (va.inter(new, hole), name)
        if name == "column" and va.inter(new, hole) > va.inter(b, hole) + 0.01:
            return "would put it on the column at (%g, %g)" % ((hole[0] + hole[2]) / 2, (hole[1] + hole[3]) / 2)
    slab = [main] + [o for k, o in found["boxes"].items() if found["rows"].get(k, {}).get("artifact") == "void_slab_extension"]
    if va.area(new) - sum(va.inter(new, r) for r in slab) > va.area(b) - sum(va.inter(b, r) for r in slab) + 0.02:
        return "would put it over the slab's edge"
    for other, o in found["boxes"].items():
        if other == wid or va.area(o) >= va.wl.ENCLOSURE:
            continue
        if va.inter(new, o) > va.inter(b, o) + 0.05:
            return "would put it %.1f m2 into the box of %s" % (va.inter(new, o), other)
    return ""


def suggest(found: dict, solid3d: dict | None, record: dict, fl: va.Floor) -> list:
    """decisions for tools/void_fit.py apply, each with what it is for. A straight move is offered only if the
    place it leads to is free; otherwise the problem is listed with what stood in the way."""
    rows, out = found["rows"], []

    def offer(what: str, wid: str, at: list, to: list, sure: str) -> None:
        trouble = lands_badly(found, fl, wid, at, to)
        if trouble:
            out.append({"problem": what, "why_no_move": "the straight move to (%g, %g) %s: it needs a place, not a nudge" % (to[0], to[1], trouble), "tried": {"id": wid, "from": at, "to": to}})
        else:
            out.append({"problem": what, "move": {"id": wid, "from": at, "to": to}, "how_sure": sure})
    props = {p["id"]: p for p in record.get("props", []) if p.get("id") and p.get("position")}

    def place(wid):
        return rows[wid]["home"] if wid in rows else list(props[wid]["position"]) if wid in props else None

    def in_shaft(wid):
        """a third of it or more is in a shaft's opening, or it is named for one: it was put there, the way down"""
        b = found["boxes"].get(wid)
        return wid.startswith("shaft-") or (b is not None and any(
            va.inter(b, hole) >= 0.3 * max(va.area(b), 0.01) for name, hole, top, opening in fl.fixed if opening and name.startswith("shaft")))

    def built_in(wid):
        """a hall whatever its size, or a thing mounted on a wall: not nudged for any reason"""
        if wid in rows and str(rows[wid].get("artifact", "")).endswith("_hall"):
            return "a hall"
        if wid in props and str(props[wid].get("kind", "")).startswith("wall_"):
            return "mounted on a wall"
        return ""

    def movable(wid):
        fixed = rows[wid]["pinned"] if wid in rows else ""
        if built_in(wid):
            return False
        if in_shaft(wid) or wid.startswith("stage-"):
            return False      # a shaft's own piece; or staging (a bay, a bench, a mural), which carries or frames other works
        return (wid in rows and not (fixed == "a hall or a ground" or fixed.startswith("one of a set") or fixed.startswith("stands in a shaft"))) or wid in props

    def kit(a, b):
        """sky-slide-deck and sky-slide-single: two parts of one build, joined where they meet"""
        ta, tb = a.split("-"), b.split("-")
        return len(ta) > 2 and len(tb) > 2 and ta[:2] == tb[:2] and ta[0] not in KIT_NOT

    def area(wid):
        return va.area(found["boxes"][wid]) if wid in found["boxes"] else 1e9

    for e in (solid3d or {}).get("pairs", []):
        if e["verdict"] != "intersecting" or not e.get("clear_a"):
            continue
        a, b = e["a"], e["b"]
        if frozenset((a, b)) in found.get("meant", {}):
            continue      # looked at and kept: commons/void/floor_check_meant.json
        size = lambda w: rows[w]["area"] if w in rows else 1.0 if w in props else 1e9
        who = [w for w in sorted((a, b), key=size) if movable(w)]
        what = "%s is %.0f cm into %s at (%.1f, %.1f), %.1f m up" % (a, e["depth_m"] * 100, b, e["where"][0], e["where"][2], e["where"][1])
        if not who:
            out.append({"problem": what, "why_no_move": "neither is a thing to nudge (the building, a hall, or one of a set of copies): decide by eye"})
            continue
        if "(columns)" in (a, b) and e.get("where") and e["where"][1] < 0.0:
            out.append({"problem": what, "why_no_move": "it meets the building under the floor's surface, where nobody sees it: left"})
            continue
        if kit(a, b):
            out.append({"problem": what, "why_no_move": "two parts of one build (%s-...): taken as a joint. Name the pair in floor_check_meant.json, or move it by eye" % "-".join(a.split("-")[:2])})
            continue
        up = e["clear_a"].get("y")
        small = min((a, b), key=area)
        if "(columns)" not in (a, b) and e.get("plan_overlap_m2", 0.0) >= 0.4 * area(small):
            # one stands ON or IN the other. Sliding it off its support is not a nudge. If it is an object sunk a
            # little into what carries it, lift it out; a thing standing on the floor is never lifted off the floor
            upper = a if (up or 0.0) >= 0 else b
            row = next((r for r in record.get("artifacts", []) + record.get("copies", []) if r.get("id") == upper), None)
            if up is not None and abs(up) <= SEAT and upper == small and row is not None and movable(upper) and area(upper) < OBJECT:
                out.append({"problem": what, "raise": {"id": upper, "from": float(row.get("height", 0)), "to": round(float(row.get("height", 0)) + abs(up) + 0.005, 3)},
                            "how_sure": "3D: first guess, run the check again"})
            else:
                out.append({"problem": what, "why_no_move": "%s stands on or in the other (%.0f%% of its footprint): not a nudge, decide by eye" % (
                    small, min(100.0, 100.0 * e.get("plan_overlap_m2", 0.0) / max(area(small), 0.01)))})
            continue
        mover = who[0]
        sign = 1.0 if mover == a else -1.0
        dx, dz = e["clear_a"]["x"] * sign, e["clear_a"]["z"] * sign
        axis, step = ("x", dx) if abs(dx) <= abs(dz) else ("z", dz)
        # the probe (VERSION 3) gives the way OUT along each axis for every pair of parts that cross. The first pass
        # used the depth of the contact and half again, to move things less: 11 of 47 such moves did not clear
        # their pair (a part inside another has further to go than it is deep) and were put back.
        first = abs(step) + CLEAR
        boxed = [q for q in e.get("parts", [])[:3] if str(q[0]).endswith("~") or str(q[1]).endswith("~")]
        if e.get("parts") and len(boxed) == len(e["parts"][:3]):
            out.append({"problem": what, "why_no_move": "the contact is with a boxed stand-in (a part drawn in lines, or too dense to give a surface): look before moving"})
            continue
        if "(columns)" not in (a, b) and e.get("where") and e["where"][1] < ANKLE and e["depth_m"] <= 0.12:
            out.append({"problem": what, "why_no_move": "their bases overlap on the floor, %.0f cm deep: nothing meets above the ankle. Left" % (e["depth_m"] * 100)})
            continue
        if area(mover) > ROOM:
            out.append({"problem": what, "why_no_move": "%s is a room-scale piece (%.0f m2 of floor): where it stands is a staging decision, not a nudge" % (mover, area(mover))})
            continue
        if first > ASTRIDE * e["depth_m"] + 0.1:
            out.append({"problem": what, "why_no_move": "the contact is %.0f cm deep but the way out is %.2f m: one stands astride the other. Decide by eye" % (e["depth_m"] * 100, first)})
            continue
        if first > FAR_HIT:
            out.append({"problem": what, "why_no_move": "it would have to go %.1f m to be clear: a staging decision, not a nudge" % first})
            continue
        step = first if step >= 0 else -first
        at = place(mover)
        to = [round(at[0] + (step if axis == "x" else 0), 2), round(at[1] + (step if axis == "z" else 0), 2)]
        offer(what, mover, at, to, "3D: first guess, run the check again")
    for e in found["edge"]:
        if e["pinned"] or built_in(e["id"]):
            out.append({"problem": "%s is over the slab's edge (%s) and is %s" % (e["id"], ", ".join("%s %.2f m" % kv for kv in e["over"].items() if kv[1] > EDGE), e["pinned"] or built_in(e["id"])), "why_no_move": "pinned"})
            continue
        at = place(e["id"])
        o = e["over"]
        if at is None:
            continue
        to = [round(at[0] + max(o["west"], 0) + (CLEAR if o["west"] > EDGE else 0) - max(o["east"], 0) - (CLEAR if o["east"] > EDGE else 0), 2),
              round(at[1] + max(o["north"], 0) + (CLEAR if o["north"] > EDGE else 0) - max(o["south"], 0) - (CLEAR if o["south"] > EDGE else 0), 2)]
        offer("%s (%s) is over the slab's edge: %s" % (e["id"], e["artifact"], ", ".join("%s %.2f m" % kv for kv in o.items() if kv[1] > EDGE)),
              e["id"], at, to, "its box, measured by " + found["measured_by"])
    for e in found["shaft"]:
        b, h, at = e["box"], e["hole"], place(e["id"])
        ways = [(h[0] - b[2], "x"), (h[2] - b[0], "x"), (h[1] - b[3], "z"), (h[3] - b[1], "z")]      # out to the west, east, north, south
        step, axis = min(ways, key=lambda s: abs(s[0]))
        step += CLEAR if step >= 0 else -CLEAR
        if e["pinned"] or built_in(e["id"]) or in_shaft(e["id"]) or abs(step) > FAR or at is None:
            out.append({"problem": "%s reaches %.2f m2 into shaft %s" % (e["id"], e["in_the_opening_m2"], e["shaft"]),
                        "why_no_move": e["pinned"] or built_in(e["id"]) or ("stands in the shaft: taken as meant" if in_shaft(e["id"]) else "more than a nudge")})
            continue
        to = [round(at[0] + (step if axis == "x" else 0), 2), round(at[1] + (step if axis == "z" else 0), 2)]
        offer("%s (%s) reaches %.2f m2 into shaft %s" % (e["id"], e["artifact"], e["in_the_opening_m2"], e["shaft"]),
              e["id"], at, to, "its box, measured by " + found["measured_by"])
    return out


def draw(index: int, name: str, fl: va.Floor, found: dict, solid3d: dict | None, ideas: list, path: Path) -> None:
    """One picture a floor: as it stands above, as suggested below. Red: what is wrong and where. Green: where the
    work would stand; a thin red outline stays where it stood. Shafts white, columns dark, halls as outlines."""
    from PIL import Image, ImageDraw
    S, pad, head = 22, 26, 44      # pixels a metre
    reach = 3.0                    # metres drawn beyond the slab: what hangs over the edge is the point
    w, h = int((2 * fl.W + 2 * reach) * S), int((2 * fl.D + 2 * reach) * S)
    notes = [("%d. " % (n + 1)) + idea["problem"] + "  ->  " + (
        "move %s to (%g, %g)" % (idea["move"]["id"], *idea["move"]["to"]) if idea.get("move") else
        "raise %s to %g m" % (idea["raise"]["id"], idea["raise"]["to"]) if idea.get("raise") else "no move: " + idea["why_no_move"]) for n, idea in enumerate(ideas)]
    img = Image.new("RGB", (w + 2 * pad, head + 2 * (h + 30) + 16 * len(notes) + 20), (243, 242, 238))
    d = ImageDraw.Draw(img, "RGBA")
    d.text((pad, 10), "floor %d  %s      measured by %s      red: the problem   green: the suggestion   amber outline: a move tried and refused" % (index, name, found["measured_by"]), fill=(20, 20, 20))
    moved = {}      # id -> (dx, dz, n)
    lifted = {}
    for n, idea in enumerate(ideas):
        if idea.get("move"):
            moved[idea["move"]["id"]] = (idea["move"]["to"][0] - idea["move"]["from"][0], idea["move"]["to"][1] - idea["move"]["from"][1], n + 1)
        if idea.get("raise"):
            lifted[idea["raise"]["id"]] = (idea["raise"]["to"] - idea["raise"]["from"], n + 1)
    tried = {idea["tried"]["id"]: (idea["tried"]["to"][0] - idea["tried"]["from"][0], idea["tried"]["to"][1] - idea["tried"]["from"][1], n + 1)
             for n, idea in enumerate(ideas) if idea.get("tried")}
    stuck = {wid: n + 1 for n, idea in enumerate(ideas) if not idea.get("move") and not idea.get("raise") and not idea.get("tried")
             for wid in found["boxes"] if idea["problem"].startswith(wid + " ")}
    marks = [(e["where"], e["a"], e["b"]) for e in (solid3d or {}).get("pairs", []) if e["verdict"] == "intersecting" and e.get("where")]
    shafts = [f[1] for f in fl.fixed if f[3] and f[0].startswith("shaft")]
    columns = [f[1] for f in fl.fixed if f[0] == "column"]
    props = [f[1] for f in fl.fixed if not f[3] and f[0] != "column" and not f[0].startswith("work ")]
    for panel, title in enumerate(("as it stands", "as suggested")):
        top = head + panel * (h + 30)
        px = lambda x, z: (pad + (x + fl.W + reach) * S, top + 14 + (z + fl.D + reach) * S)      # north (-z) up
        box = lambda b: [px(b[0], b[1]), px(b[2], b[3])]
        d.text((pad, top), title, fill=(60, 60, 60))
        d.rectangle(box((-fl.W, -fl.D, fl.W, fl.D)), fill=(231, 228, 221), outline=(110, 110, 110))
        for wid, b in found["boxes"].items():
            if found["rows"].get(wid, {}).get("artifact") == "void_slab_extension":
                d.rectangle(box(b), fill=(231, 228, 221), outline=(110, 110, 110))
        for hole in shafts:
            d.rectangle(box(hole), fill=(250, 250, 250), outline=(140, 140, 140))
        for c in columns:
            d.rectangle(box(c), fill=(120, 112, 104))
        if found["measured_by"] == "the size surveys":      # the 3D check measures props itself
            for b in props:
                d.rectangle(box(b), fill=(198, 186, 166, 160), outline=(150, 140, 120))
        for wid, b in found["boxes"].items():
            if found["rows"].get(wid, {}).get("artifact") == "void_slab_extension":
                continue
            if va.area(b) >= va.wl.ENCLOSURE:
                d.rectangle(box(b), outline=(150, 150, 175))
                continue
            if wid in moved and panel == 1:
                dx, dz, n = moved[wid]
                d.rectangle(box(b), outline=(205, 60, 60))      # where it stood
                nb = (b[0] + dx, b[1] + dz, b[2] + dx, b[3] + dz)
                d.rectangle(box(nb), fill=(70, 160, 95, 210), outline=(30, 110, 55), width=2)
                a0, a1 = px((b[0] + b[2]) / 2, (b[1] + b[3]) / 2), px((nb[0] + nb[2]) / 2, (nb[1] + nb[3]) / 2)
                d.line([a0, a1], fill=(30, 110, 55), width=2)
                d.text((a1[0] + 4, a1[1] - 12), "%d  %s  %.2f m" % (n, wid[:26], (dx * dx + dz * dz) ** 0.5), fill=(20, 90, 45))
            elif wid in tried or wid in stuck:
                # a problem with no straight way out: red in both panels, and where the move would have led, in amber
                n = tried[wid][2] if wid in tried else stuck[wid]
                d.rectangle(box(b), fill=(205, 60, 60, 200), outline=(150, 30, 30), width=2)
                c = px((b[0] + b[2]) / 2, (b[1] + b[3]) / 2)
                d.text((c[0] + 6, c[1] - 12), "%d  %s%s" % (n, wid[:26], "  no straight move" if panel == 1 else ""), fill=(150, 30, 30))
                if wid in tried and panel == 1:
                    dx, dz, _ = tried[wid]
                    d.rectangle(box((b[0] + dx, b[1] + dz, b[2] + dx, b[3] + dz)), outline=(225, 150, 30), width=2)
            elif wid in moved or wid in lifted:
                n = moved[wid][2] if wid in moved else lifted[wid][1]
                colour = (205, 60, 60) if panel == 0 else (70, 160, 95)
                d.rectangle(box(b), fill=colour + (200,), outline=(150, 30, 30) if panel == 0 else (30, 110, 55), width=2)
                c = px((b[0] + b[2]) / 2, (b[1] + b[3]) / 2)
                label = "%d  %s" % (n, wid[:26]) + ("  up %.1f cm" % (lifted[wid][0] * 100) if wid in lifted and panel == 1 else "")
                d.text((c[0] + 6, c[1] - 12), label, fill=(150, 30, 30) if panel == 0 else (20, 90, 45))
            else:
                d.rectangle(box(b), fill=(170, 168, 160, 150), outline=(95, 95, 95))
        if panel == 0:
            for where, a, b in marks:
                x, y = px(where[0], where[2])
                d.ellipse([x - 8, y - 8, x + 8, y + 8], outline=(205, 30, 40), width=3)
    y = head + 2 * (h + 30) + 4
    for line in notes:
        d.text((pad, y), line[:230], fill=(40, 40, 40)); y += 16
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)


def _object(text: str, at: int) -> tuple:
    """the span of the {...} that holds position `at` (strings respected going forward)"""
    i, depth = at, 0
    while True:
        i -= 1
        if text[i] == "}":
            depth += 1
        elif text[i] == "{":
            if depth == 0:
                break
            depth -= 1
    j, depth, ins, esc = i, 0, False, False
    while True:
        c = text[j]
        if ins:
            esc = (c == "\\" and not esc)
            if c == '"' and not esc:
                ins = False
        elif c == '"':
            ins = True
        elif c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return i, j + 1
        j += 1


def _number(v) -> str:
    return json.dumps(int(v) if float(v) == int(v) and isinstance(v, int) else round(float(v), 4))


def set_in_text(raw: str, rows: list, only_if_from: dict | None = None) -> tuple:
    """Change the position or height of these rows and NOTHING else: not a space of any other row, of this floor or
    another. rows: moves.json's. only_if_from: {(map, id): {key: value}}; a row whose present value differs is left
    (HEAD's copy of a row another session has since moved). Returns (text, done, skipped)."""
    import void_fit
    done, skipped = [], []
    for r in rows:
        try:
            s0, e0 = void_fit._span(raw, r["map"])
        except AssertionError:
            skipped.append((r, "the floor is not in this copy"))
            continue
        block = raw[s0:e0]
        hits = [m.start() for m in re.finditer(r'"id":\s*"%s"' % re.escape(r["id"]), block)]
        spans = []
        for h in hits:
            o0, o1 = _object(block, h)
            try:
                obj = json.loads(block[o0:o1])
            except ValueError:
                continue
            if obj.get("id") == r["id"] and "position" in obj and (o0, o1) not in [(x[0], x[1]) for x in spans]:
                spans.append((o0, o1, obj))
        if len(spans) != 1:
            skipped.append((r, "the row is not in this copy" if not spans else "%d rows with this id" % len(spans)))
            continue
        o0, o1, obj = spans[0]
        text, before = block[o0:o1], {}
        wanted = (only_if_from or {}).get((r["map"], r["id"]))
        if wanted is not None and any(obj.get(k) != v for k, v in wanted.items()):
            skipped.append((r, "this copy has it at %s, not %s" % ({k: obj.get(k) for k in wanted}, wanted)))
            continue
        ok = True
        for key, value in r["set"].items():
            pattern = r'"%s":\s*(\[[^\]]*\]|-?[0-9.eE+-]+)' % key
            top = [m for m in re.finditer(pattern, text) if text[:m.start()].count("{") - text[:m.start()].count("}") == 1]
            if len(top) != 1:
                ok = False
                break
            m = top[0]
            before[key] = obj.get(key)
            if isinstance(value, list):
                parts = m.group(1)[1:-1].split(",")
                if len(parts) != len(value):
                    ok = False
                    break
                new = "[" + ",".join(re.sub(r"-?[0-9.eE+-]+", _number(v).replace("\\", "\\\\"), part, count=1) for part, v in zip(parts, value)) + "]"
            else:
                new = _number(value)
            text = text[:m.start(1)] + new + text[m.end(1):]
        if not ok or json.loads(text) != {**obj, **r["set"]}:
            skipped.append((r, "its text did not take the change cleanly"))
            continue
        block = block[:o0] + text + block[o1:]
        raw = raw[:s0] + block + raw[e0:]
        done.append({"map": r["map"], "id": r["id"], "from": before, "to": r["set"], "why": r.get("note", "")})
    return raw, done, skipped


def apply(which: str) -> int:
    """Write the suggestions into the floor file, through its door (a snapshot first, the result parsed and read
    back), and stage the same rows on HEAD's copy so that a commit carries these and nobody else's.
    which: "3d" (the default) takes the decisions that rest on the 3D check; "all" also those from the size surveys."""
    import rooms_door
    every = json.loads((OUT / "moves.json").read_text(encoding="utf-8"))
    rows = [r for r in every if which == "all" or r.get("basis") == "3D"]
    held = [r for r in every if r not in rows]
    kept = {}

    def on_working(raw):
        text, kept["done"], kept["skipped"] = set_in_text(raw, rows)
        return text
    how = rooms_door.edit(on_working)
    done = kept.get("done", [])
    was = {(d["map"], d["id"]): d["from"] for d in done}

    def on_head(raw):
        text, kept["staged"], kept["unstaged"] = set_in_text(raw, [r for r in rows if (r["map"], r["id"]) in was], was)
        return text
    try:
        rooms_door.stage_from_head(on_head)
        staged = "%d of them staged on HEAD's copy" % len(kept.get("staged", []))
    except Exception as error:
        staged = "NOT staged (%s: %s)" % (type(error).__name__, str(error)[:160])
    say = lambda pairs: [{"map": r["map"], "id": r["id"], "set": r["set"], "why_not": why} for r, why in pairs]
    (OUT / "applied.json").write_text(json.dumps({
        "when": time.strftime("%Y-%m-%d %H:%M"), "written": how, "staged": staged, "applied": done,
        "not_applied": say(kept.get("skipped", [])), "in_the_working_file_only": say(kept.get("unstaged", [])), "held": held}, indent=1, ensure_ascii=False), encoding="utf-8")
    print("floor file %s: %d changes on %d floors; %s; %d not applied; %d decisions held back (they rest on the size surveys only)" % (
        how, len(done), len({d["map"] for d in done}), staged, len(kept.get("skipped", [])), len(held)))
    for r, why in kept.get("skipped", []):
        print("   not applied: %s %s: %s" % (r["map"], r["id"], why))
    for r, why in kept.get("unstaged", []):
        print("   in the working file only: %s %s: %s" % (r["map"], r["id"], why))
    print("-> ada_run/floor-check/applied.json")
    return 0


def main() -> int:
    args = sys.argv[1:]
    opt = {a.split("=", 1)[0]: (a.split("=", 1)[1] if "=" in a else "") for a in args if a.startswith("--")}
    if "--apply" in opt:
        return apply(opt["--apply"] or "3d")
    rooms = json.loads((ROOT / "commons/void/rooms.json").read_text(encoding="utf-8"))["floors"]
    frame = json.loads((ROOT / "commons/void/layout.json").read_text(encoding="utf-8"))
    catalog = json.loads((ROOT / "commons/void/catalog.json").read_text(encoding="utf-8"))["props"]
    timeline = json.loads((ROOT / "commons/data/artifact_timeline.json").read_text(encoding="utf-8"))
    order = {}
    for r in timeline.get("main", []):
        if isinstance(r.get("floor"), int):
            order.setdefault(r["floor"], []).append(r["key"])
    meas = va.wl.measured()
    meant_file = ROOT / "commons/void/floor_check_meant.json"      # {map: [[a, b, "why it is meant"], ...]}
    meant_all = json.loads(meant_file.read_text(encoding="utf-8")) if meant_file.exists() else {}
    floors = [int(x) for x in args[0].split(",")] if args and not args[0].startswith("--") else list(range(len(rooms)))
    (OUT / "3d").mkdir(parents=True, exist_ok=True)
    if len(floors) == len(rooms):
        shutil.rmtree(OUT / "plans", ignore_errors=True)      # a full run redraws them all: no stale picture stays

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
        f["meant"] = {frozenset(row[:2]): (row[2] if len(row) > 2 else "") for row in meant_all.get(rooms[i]["map"], [])}
        if solid3d:
            f = found[i] = with_3d(f, solid3d, read[i])
        ideas = suggest(f, solid3d, rooms[i], read[i])
        row = {"floor": i, "map": rooms[i]["map"], "suspects_2d": len(f["pairs"]) + len(f["columns"]), "checked_3d": solid3d is not None,
               "measured_by": f["measured_by"], "density": f["density"], "suggestions": ideas}
        if solid3d:
            row["meant"] = [[e["a"], e["b"], f["meant"][frozenset((e["a"], e["b"]))]] for e in solid3d["pairs"] if e["verdict"] == "intersecting" and frozenset((e["a"], e["b"])) in f["meant"]]
            hits = [e for e in solid3d["pairs"] if e["verdict"] == "intersecting" and frozenset((e["a"], e["b"])) not in f["meant"]]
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
        if ideas:
            row["plan"] = "plans/f%03d.png" % i
            draw(i, rooms[i]["map"], read[i], f, solid3d, ideas, OUT / row["plan"])
        for idea in ideas:
            if idea.get("move") or idea.get("raise"):
                change = {"position": idea["move"]["to"]} if idea.get("move") else {"height": idea["raise"]["to"]}
                if any(m["map"] == rooms[i]["map"] and m["id"] == (idea.get("move") or idea["raise"])["id"] and m["set"] == change for m in moves):
                    continue
                moves.append({"map": rooms[i]["map"], "id": (idea.get("move") or idea["raise"])["id"], "set": change,
                              "basis": "3D" if solid3d else "survey",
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
              "Apply (after deleting the rows you do not want from `moves.json`): `python tools/void_floor_check.py --apply`, then `--3d` again: the floors that changed are checked again.", ""]
    drawn = [r for r in report if r.get("plan")]
    lines += ["Before and after, a picture a floor: " + ", ".join("[%d](%s)" % (r["floor"], r["plan"]) for r in drawn), ""] if drawn else []
    lines += ["## Really colliding (3D)", "", "| floor | pair | depth | where (x, up, z) | suggestion |", "|---|---|---|---|---|"]
    for i, e in sorted(real, key=lambda r: -r[1]["depth_m"]):
        idea = next((s for s in next(r for r in report if r["floor"] == i)["suggestions"] if s["problem"].startswith(e["a"] + " is")), None)
        lines.append("| %s | `%s` x `%s` | %.0f cm | %s | %s |" % (name(i), e["a"], e["b"], e["depth_m"] * 100, e["where"], say(idea) if idea else ""))
    kept = [(r["floor"], m) for r in report for m in r.get("meant", [])]
    if kept:
        lines += ["", "Meant, and so not listed (`commons/void/floor_check_meant.json`): " + "; ".join("%s `%s` x `%s` (%s)" % (name(i), m[0], m[1], m[2]) for i, m in kept)]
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
