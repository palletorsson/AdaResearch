#!/usr/bin/env python3
"""
Ada Research — 5-Strand Helix Analyzer & Proofreader (`tools/strand_helix.py`)

Operationalizes the two structural mechanisms that hold Ada Research together across
all 214 floors:
  1. Braided-thread splice overlap: staggered fibers (sequence/map, artifacts,
     tutorials/carry-forward code, Model B void prose/opera, and modular grammar)
     crossing sequence & act seams so no single break severs the tower.
  2. DNA-like complementary base-pairing between the Constructive Backbone
     (S1 Map/Sequence + S2 Artifacts/Items + S3 Tutorial/Code + S5 Grammar) and the
     Witness Backbone (S4 Model B Prose/Actants/Opera + Live Godot Probe Receipts),
     enabling Transcription, Proofreading (REPAIR vs KEEP_MUTATION), Template
     Replication, and Queer Recombination.

Usage:
    python tools/strand_helix.py                  # compact markdown summary
    python tools/strand_helix.py --seams          # splice overlap across all 25 sequence seams
    python tools/strand_helix.py --floor 50       # full 5-strand base-pair readout for one floor
    python tools/strand_helix.py --json           # full machine-readable report
    python tools/strand_helix.py --next-act       # recombination readiness for Act IV (F065+)
"""

from __future__ import annotations

import argparse
import json
import pathlib
import re
import sys
from collections import defaultdict
from typing import Any

REPO = pathlib.Path(__file__).resolve().parent.parent
ENCYCLOPEDIA = REPO.parent / "ada_encyclopedia"

SPINE_PATH = REPO / "commons/void/spine.json"
ROOMS_PATH = REPO / "commons/void/rooms.json"
TERMS_PATH = REPO / "commons/modular/terms.json"
ITEMS_PATH = REPO / "commons/data/inventory/items.json"
ATLAS_PATH = REPO / "commons/data/tower_system_atlas.json"
MAPS_DIR = REPO / "commons/maps"
VOID_BOOK_DIR = ENCYCLOPEDIA / "src/content/void-book"

CARE_PROPS = {"wall_charger", "wall_charger_dead", "arrival_crate"}
CARE_ARTIFACTS = {
    "coin_pedestal",
    "void_care_power_cell",
    "void_origami_fold",
    "void_care_level_cup",
    "capsule_reliquary",
}

LEGACY_MARKERS = re.compile(
    r"(?:museum|exhibition\s+hall|gallery\s+wing|curatorial\s+plaque|visitor\s+walks\s+into\s+the\s+gallery)",
    re.I,
)
VOID_MARKERS = re.compile(
    r"(?:\bvoid\b|floor\s+\d+|shaft\s+[ab]|slab|concrete|student-code|box_body\.gd|care\s+unit|charge)",
    re.I,
)

# Map modular terms.json chapters to tower sequence names for cross-strand pairing
CHAPTER_TO_SEQ = {
    "point": "primitives",
    "line": "primitives",
    "association": "primitives",
    "triangle": "primitives",
    "solid": "primitives",
    "assemblage": "primitives",
    "care_unit": "primitives",
    "transformation": "transformation",
    "logic": "logic",
    "array": "array_tutorial",
    "color": "color",
    "tiling": "tiling",
    "change": "forces",
    "motion": "forces",
    "forces": "forces",
    "formfinding": "formfinding",
    "waves": "wavefunctions",
    "randomness": "randomness",
    "noise": "noise",
    "shaders": "shaders",
    "automata": "cellularautomata",
    "fractals": "fractals",
    "lsystems": "lsystems",
    "procedural": "proceduralgeneration",
    "softbodies": "softbodies",
    "isosurfaces": "isosurfaces",
    "booleans": "boolean_surfaces",
    "swarms": "swarmintelligence",
    "graphs": "graphtheory",
    "ml": "machinelearning",
    "foundations": "foundationscrisis",
    "qfep": "qfeplaboratory",
    "postcrisis": "postfoundationscrisis",
}


def load_json(path: pathlib.Path) -> Any:
    return json.loads(path.read_text(encoding="utf-8"))


def scan_tutorial(map_name: str) -> dict[str, Any]:
    tut = MAPS_DIR / map_name / "tutorial.md"
    if not tut.exists():
        return {"status": "MISSING", "words": 0, "code_blocks": 0, "carry_forward": []}
    text = tut.read_text(encoding="utf-8", errors="replace")
    words = len(text.split())
    code_blocks = len(re.findall(r"<!--\s*student-code:", text))
    # Fallback fenced gdscript count if no explicit student-code marker
    gd_blocks = len(re.findall(r"```gdscript", text))
    legacy_hits = len(LEGACY_MARKERS.findall(text))
    void_hits = len(VOID_MARKERS.findall(text))
    if code_blocks > 0 or (void_hits >= 2 and legacy_hits == 0):
        status = "VOID_SYNCED"
    elif legacy_hits > void_hits:
        status = "STALE_MUSEUM"
    elif void_hits >= 3:
        status = "VOID_SYNCED"
    else:
        status = "STALE_MUSEUM"

    carry: list[str] = []
    m = re.search(r"##\s+Carry forward\s*\n+(.+?)(?:\n##|\Z)", text, re.I | re.S)
    if m:
        block = m.group(1)
        carry = sorted(set(re.findall(r"`([A-Za-z0-9_.-]+\.(?:gd|tscn|json))`", block)))
        if not carry:
            refs = re.findall(r"\.\./([A-Za-z0-9_]+)/tutorial\.md", block)
            carry = [f"from:{r}" for r in refs]
    return {
        "status": status,
        "words": words,
        "code_blocks": code_blocks,
        "gd_blocks": gd_blocks,
        "carry_forward": carry,
    }


def analyze() -> dict[str, Any]:
    spine = load_json(SPINE_PATH)
    floors_spine = spine if isinstance(spine, list) else spine.get("floors", [])
    rooms = load_json(ROOMS_PATH)
    rooms_by_map = {fl.get("map"): fl for fl in rooms.get("floors", [])}

    terms_data = load_json(TERMS_PATH)
    terms_dict: dict[str, Any] = terms_data.get("terms", {})
    items_data = load_json(ITEMS_PATH)
    items_list = items_data.get("items", [])
    items_by_floor: dict[int, list[dict[str, Any]]] = defaultdict(list)
    for it in items_list:
        if isinstance(it.get("floor"), int):
            items_by_floor[it["floor"]].append(it)

    atlas = load_json(ATLAS_PATH)
    atlas_floors = atlas.get("floors", {})

    book = load_json(VOID_BOOK_DIR / "book.json") if (VOID_BOOK_DIR / "book.json").exists() else {"acts": []}
    canon = load_json(VOID_BOOK_DIR / "canon.json") if (VOID_BOOK_DIR / "canon.json").exists() else {}
    contracts = (
        load_json(VOID_BOOK_DIR / "floor-contracts.json")
        if (VOID_BOOK_DIR / "floor-contracts.json").exists()
        else {"floors": []}
    )

    # Index Void Book units, grammar_terms, actants, and floor contracts by map
    unit_by_map: dict[str, dict[str, Any]] = {}
    act_by_map: dict[str, dict[str, Any]] = {}
    for act in book.get("acts", []):
        for unit in act.get("units", []):
            prose_file = VOID_BOOK_DIR / unit.get("file", "")
            drafted = prose_file.exists() and len(prose_file.read_text(encoding="utf-8").strip()) > 0
            u_rec = {
                "act_id": act.get("id"),
                "act_numeral": act.get("numeral"),
                "unit_id": unit.get("id"),
                "unit_num": unit.get("num"),
                "title": unit.get("title"),
                "verb": unit.get("verb"),
                "drafted": drafted,
                "grammar_terms": unit.get("grammar_terms", []),
                "carried_in": unit.get("carried_in", []),
                "carried_out": unit.get("carried_out", []),
            }
            for m in unit.get("maps", []):
                unit_by_map[m] = u_rec
                act_by_map[m] = act

    contract_by_map = {fl.get("map"): fl for fl in contracts.get("floors", [])}

    actants_by_map: dict[str, list[dict[str, Any]]] = defaultdict(list)
    for a in canon.get("actants", []):
        if a.get("map"):
            actants_by_map[a["map"]].append(a)

    # Index grammar terms by sequence (via chapter mapping) + explicit book unit links
    terms_by_seq: dict[str, list[str]] = defaultdict(list)
    cross_chapter_edges: list[tuple[str, str, str, str]] = []
    for tname, tdef in terms_dict.items():
        ch = str(tdef.get("chapter", "")).lower()
        seq = CHAPTER_TO_SEQ.get(ch, ch)
        terms_by_seq[seq].append(tname)
        for src in tdef.get("from", []):
            src_def = terms_dict.get(src)
            if src_def:
                src_ch = str(src_def.get("chapter", "")).lower()
                if src_ch != ch:
                    cross_chapter_edges.append((src, src_ch, tname, ch))

    # Build per-floor 5-strand base-pair table
    floor_rows: list[dict[str, Any]] = []
    repair_queue: list[dict[str, Any]] = []
    keep_mutations: list[dict[str, Any]] = []
    seq_ranges: list[dict[str, Any]] = []

    for idx, sp in enumerate(floors_spine):
        m = sp.get("map", "")
        seq = str(sp.get("sequence", "")).lower()
        room = rooms_by_map.get(m, {})
        arts = room.get("artifacts", [])
        props = room.get("props", [])
        care_hw = [p["kind"] for p in props if p.get("kind") in CARE_PROPS] + [
            a["artifact"] for a in arts if a.get("artifact") in CARE_ARTIFACTS
        ]
        tut = scan_tutorial(m)
        unit = unit_by_map.get(m)
        contract = contract_by_map.get(m)
        actants = actants_by_map.get(m, [])
        atlas_cur = atlas_floors.get(m, {})
        ev_tier = atlas_cur.get("evidenceTier", "planned")
        has_receipt = ev_tier in ("desktop", "quest", "human-witnessed", "frozen-edition")

        # Grammar tokens bound to this floor (items.json + book grammar_terms + sequence grammar)
        fl_items = [it["id"] for it in items_by_floor.get(idx, [])]
        fl_unit_terms = unit["grammar_terms"] if unit else []
        seq_terms = terms_by_seq.get(seq, [])

        # 5 Strand presence flags
        s1_map = True
        s2_artifacts = len(arts) > 0 or len(props) > 0 or len(fl_items) > 0
        s3_tutorial = tut["status"] == "VOID_SYNCED"
        s4_void_book = bool(unit and unit["drafted"])
        s5_grammar = len(fl_unit_terms) > 0 or len(fl_items) > 0 or len(seq_terms) > 0

        constructive_score = int(s1_map) + int(s2_artifacts) + int(s3_tutorial) + int(s5_grammar)
        witness_score = int(s4_void_book) + int(has_receipt) + int(len(actants) > 0)

        if s3_tutorial and s4_void_book and has_receipt and s2_artifacts and s5_grammar:
            helix_state = "DOUBLE_HELIX"
        elif s3_tutorial and s4_void_book:
            helix_state = "PAIRED_UNPROBED"
        elif s3_tutorial and s2_artifacts:
            helix_state = "HALF_DUPLEX_BUILD"
        else:
            helix_state = "UNPAIRED_STALE"

        # Mismatch classification (Proofreading: REPAIR vs KEEP_MUTATION)
        if contract:
            br = contract.get("bookRail", {})
            if br.get("hermetic") is True:
                keep_mutations.append(
                    {
                        "floor": idx,
                        "map": m,
                        "kind": "hermetic_observation",
                        "detail": br.get("bookHero", "Visitor watches/paces; deliberate non-interactive resistance"),
                    }
                )
            coord = br.get("tutorialCoordination") or br.get("openFlags")
            if coord:
                repair_queue.append(
                    {
                        "floor": idx,
                        "map": m,
                        "kind": "contract_coordination",
                        "detail": str(coord)[:160],
                    }
                )
        if "wall_charger_dead" in care_hw:
            keep_mutations.append(
                {
                    "floor": idx,
                    "map": m,
                    "kind": "intentional_infrastructure_break",
                    "detail": "NO MAINS dead floor-plate stand: place kept, current withheld (proves 8-floor count while forcing portable-cell urgency)",
                }
            )
        if m == "FormFinding_Annealing":
            keep_mutations.append(
                {
                    "floor": idx,
                    "map": m,
                    "kind": "honest_stochastic_resistance",
                    "detail": "Three live shaken-ball releases ended MIDDLE/SHALLOW/MIDDLE (never DEEP); prose refuses to fake convergence",
                }
            )
        if m == "VFM_05_Launch":
            keep_mutations.append(
                {
                    "floor": idx,
                    "map": m,
                    "kind": "displacement_cost_discovery",
                    "detail": "Catapult throws body 10.96 m and battery still drops 1.1% — charge counts displacement over floor, not bodily effort",
                }
            )

        if not seq_ranges or seq_ranges[-1]["sequence"] != seq:
            seq_ranges.append({"sequence": seq, "start": idx, "end": idx, "maps": [m]})
        else:
            seq_ranges[-1]["end"] = idx
            seq_ranges[-1]["maps"].append(m)

        floor_rows.append(
            {
                "floor": idx,
                "map": m,
                "sequence": seq,
                "helix_state": helix_state,
                "strands": {
                    "S1_map": s1_map,
                    "S2_artifacts": s2_artifacts,
                    "S3_tutorial_synced": s3_tutorial,
                    "S4_void_prose": s4_void_book,
                    "S5_grammar": s5_grammar,
                },
                "constructive_score": constructive_score,
                "witness_score": witness_score,
                "evidence_tier": ev_tier,
                "artifacts_count": len(arts),
                "props_count": len(props),
                "care_hardware": care_hw,
                "items": fl_items,
                "tutorial": tut,
                "unit": unit,
                "actants_count": len(actants),
                "seq_grammar_terms": len(seq_terms),
            }
        )

    # Measure Braided Splice Overlap across every sequence seam
    seams: list[dict[str, Any]] = []
    # Precompute artifact/prop kinds per sequence for recurring hardware splice detection
    hw_by_seq: dict[str, set[str]] = defaultdict(set)
    carry_by_seq: dict[str, set[str]] = defaultdict(set)
    for row in floor_rows:
        seq = row["sequence"]
        room = rooms_by_map.get(row["map"], {})
        for p in room.get("props", []):
            if p.get("kind") in CARE_PROPS or p.get("kind") == "work_light":
                if p.get("kind") in CARE_PROPS:
                    hw_by_seq[seq].add(p["kind"])
        for a in room.get("artifacts", []):
            art_kind = a.get("artifact", "")
            if art_kind in CARE_ARTIFACTS or "workstation" in art_kind or "scaffold" in art_kind:
                hw_by_seq[seq].add(art_kind)
        for cf in row["tutorial"]["carry_forward"]:
            carry_by_seq[seq].add(cf)

    # Grammar edges mapped to sequence pairs
    grammar_edges_by_seqpair: dict[tuple[str, str], list[str]] = defaultdict(list)
    for src, src_ch, dst, dst_ch in cross_chapter_edges:
        s_a = CHAPTER_TO_SEQ.get(src_ch, src_ch)
        s_b = CHAPTER_TO_SEQ.get(dst_ch, dst_ch)
        if s_a != s_b:
            grammar_edges_by_seqpair[(s_a, s_b)].append(f"{src}->{dst}")

    for i in range(len(seq_ranges) - 1):
        a = seq_ranges[i]
        b = seq_ranges[i + 1]
        last_row = floor_rows[a["end"]]
        first_row = floor_rows[b["start"]]

        # 1. Book Zero prose seam (same chapter or drafted carry_out -> carry_in)
        prose_bridges: list[str] = []
        if last_row["unit"] and first_row["unit"]:
            if last_row["unit"]["unit_id"] == first_row["unit"]["unit_id"]:
                prose_bridges.append(f"shared-chapter:{last_row['unit']['unit_num']}")
            elif last_row["unit"]["drafted"] and first_row["unit"]["drafted"]:
                prose_bridges.append(
                    f"continuous-charge-route:ch.{last_row['unit']['unit_num']}->ch.{first_row['unit']['unit_num']}"
                )

        # 2. Recurring Care / Studio hardware crossing the seam
        shared_hw = sorted(hw_by_seq[a["sequence"]] & hw_by_seq[b["sequence"]])

        # 3. Grammar derivation edges linking earlier sequences into B
        seen_seqs = {sr["sequence"] for sr in seq_ranges[: i + 1]}
        g_edges: list[str] = []
        for s_prev in seen_seqs:
            g_edges.extend(grammar_edges_by_seqpair.get((s_prev, b["sequence"]), []))

        # 4. Tutorial carry-forward scripts entering B
        t_carry = sorted(carry_by_seq[b["sequence"]])

        overlap_fibers = (
            (1 if prose_bridges else 0)
            + (1 if shared_hw else 0)
            + (1 if g_edges else 0)
            + (1 if t_carry else 0)
            + (1 if last_row["strands"]["S3_tutorial_synced"] and first_row["strands"]["S3_tutorial_synced"] else 0)
        )
        seams.append(
            {
                "from_seq": a["sequence"],
                "from_floor": a["end"],
                "to_seq": b["sequence"],
                "to_floor": b["start"],
                "overlap_fibers": overlap_fibers,
                "prose_bridges": prose_bridges,
                "shared_hardware": shared_hw,
                "grammar_edges_count": len(g_edges),
                "grammar_sample": g_edges[:3],
                "tutorial_carry": t_carry,
            }
        )

    # Summary counts
    counts = defaultdict(int)
    for r in floor_rows:
        counts[r["helix_state"]] += 1

    return {
        "total_floors": len(floor_rows),
        "total_sequences": len(seq_ranges),
        "terms_total": len(terms_dict),
        "terms_cross_chapter_edges": len(cross_chapter_edges),
        "items_total": len(items_list),
        "helix_states": dict(counts),
        "double_helix_acts_1_3": sum(
            1 for r in floor_rows[:65] if r["helix_state"] == "DOUBLE_HELIX"
        ),
        "acts_1_3_paired_or_better": sum(
            1 for r in floor_rows[:65] if r["helix_state"] in ("DOUBLE_HELIX", "PAIRED_UNPROBED")
        ),
        "repair_queue": repair_queue,
        "keep_mutations": keep_mutations,
        "seams": seams,
        "floors": floor_rows,
    }


def print_summary(rep: dict[str, Any]) -> None:
    print("# Ada Research — 5-Strand Helix & Braided Splice Report")
    print(
        f"- **Tower:** {rep['total_floors']} floors across {rep['total_sequences']} sequences | "
        f"Grammar: {rep['terms_total']} modular terms ({rep['terms_cross_chapter_edges']} cross-chapter derivation edges) | "
        f"Inventory: {rep['items_total']} items"
    )
    hs = rep["helix_states"]
    print(
        f"- **Base-Pair Coupling (all 214 floors):** "
        f"`DOUBLE_HELIX`={hs.get('DOUBLE_HELIX', 0)} · "
        f"`PAIRED_UNPROBED`={hs.get('PAIRED_UNPROBED', 0)} · "
        f"`HALF_DUPLEX_BUILD`={hs.get('HALF_DUPLEX_BUILD', 0)} · "
        f"`UNPAIRED_STALE`={hs.get('UNPAIRED_STALE', 0)}"
    )
    print(
        f"- **Acts I–III (`F000–F064`, 65 floors):** "
        f"**{rep['double_helix_acts_1_3']}/65** full `DOUBLE_HELIX` (5 strands + desktop/human receipt) | "
        f"**{rep['acts_1_3_paired_or_better']}/65** paired across Constructive + Witness backbones"
    )
    print(
        f"- **Proofreading Split:** `{len(rep['keep_mutations'])}` intentional/honest `KEEP_MUTATION` records | "
        f"`{len(rep['repair_queue'])}` open `REPAIR` / coordination flags in floor contracts"
    )

    print("\n## Key Sequence Seams (Acts I–III -> Act IV Frontier)")
    for s in rep["seams"][:10]:
        hw = ", ".join(s["shared_hardware"]) or "none"
        pb = ", ".join(s["prose_bridges"]) or "unbridged"
        ge = f"{s['grammar_edges_count']} edges" + (
            f" ({', '.join(s['grammar_sample'])})" if s["grammar_sample"] else ""
        )
        status = "STRONG" if s["overlap_fibers"] >= 3 else ("MODERATE" if s["overlap_fibers"] == 2 else "WEAK")
        print(
            f"- `F{s['from_floor']:03d} {s['from_seq']}` -> `F{s['to_floor']:03d} {s['to_seq']}`: "
            f"**{s['overlap_fibers']}/5 fibers [{status}]** | prose={pb} | hw={hw} | grammar={ge}"
        )

    print("\n## Proofreading: Productive Drift Kept (`KEEP_MUTATION`)")
    for km in rep["keep_mutations"]:
        print(f"- `F{km['floor']:03d} {km['map']}` [{km['kind']}]: {km['detail']}")


def print_next_act(rep: dict[str, Any]) -> None:
    print("# Round 5 / Act IV Recombination Readiness (`F065–F090`)")
    for r in rep["floors"][65:91]:
        care = ", ".join(r["care_hardware"]) or "-"
        items = ", ".join(r["items"]) or "-"
        print(
            f"- `F{r['floor']:03d} {r['map']:32s}` ({r['sequence']:14s}) | "
            f"{r['helix_state']:17s} | tut={r['tutorial']['status']:12s} (code={r['tutorial']['code_blocks']}) | "
            f"arts={r['artifacts_count']:2d} | grammar_seq={r['seq_grammar_terms']:2d} | items={items} | care={care}"
        )


def print_floor(rep: dict[str, Any], target: str) -> None:
    match = None
    for r in rep["floors"]:
        if str(r["floor"]) == target or r["map"].lower() == target.lower():
            match = r
            break
    if not match:
        print(f"Floor not found: {target}", file=sys.stderr)
        sys.exit(1)
    print(json.dumps(match, indent=2))


def main() -> None:
    ap = argparse.ArgumentParser(description="Ada Research 5-Strand Helix Analyzer & Proofreader")
    ap.add_argument("--json", action="store_true", help="Output full JSON report")
    ap.add_argument("--seams", action="store_true", help="List all 25 sequence seams")
    ap.add_argument("--next-act", action="store_true", help="Inspect Act IV (F065-F090) readiness")
    ap.add_argument("--floor", type=str, help="Inspect one floor by number or map name")
    args = ap.parse_args()

    rep = analyze()
    if args.json:
        print(json.dumps(rep, indent=2))
    elif args.floor:
        print_floor(rep, args.floor)
    elif args.next_act:
        print_next_act(rep)
    elif args.seams:
        for s in rep["seams"]:
            print(
                f"F{s['from_floor']:03d} {s['from_seq']:22s} -> F{s['to_floor']:03d} {s['to_seq']:22s} | "
                f"fibers={s['overlap_fibers']}/5 | prose={s['prose_bridges']} | hw={s['shared_hardware']} | "
                f"grammar={s['grammar_edges_count']}"
            )
    else:
        print_summary(rep)


if __name__ == "__main__":
    main()
