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


ACT_RANGES = {
    "act-01": (0, 24),
    "act-02": (25, 47),
    "act-03": (48, 64),
    "act-04": (65, 90),
    "act-04a": (65, 76),
    "act-04b": (77, 90),
    "act-05": (91, 117),
}

INTENTIONAL_WINGS = {"sequence_descent", "playground_wing", "playground_spec_hall"}
STRUCTURAL_ARRAYS = {
    "random_edge_profile",
    "wave_cove_column",
    "pillar_barber_roll",
    "sine_slide",
    "ten_print_maze_3d",
    "artifact_scaffolding_stage",
}
STUDIO_ARTIFACTS = {"scaffold_workstation_display", "studio_workstation"}

# Strong keyword signals for out-of-sequence Transpose detection: (regex, expected_seq, label)
TRANSPOSE_RULES: list[tuple[re.Pattern[str], set[str], str]] = [
    (re.compile(r"colorball|color_grid|color_paint|rainbow_hallway", re.I), {"color", "tiling"}, "color (F031-F039)"),
    (re.compile(r"textile_comparison|garment|cloth_factory|jacquard|weave", re.I), {"tiling"}, "tiling/patterns (F040-F047)"),
    (re.compile(r"dna_specimen|morpho|five_finger", re.I), {"formfinding", "softbodies", "qfeplaboratory"}, "formfinding/morphology (F064/F136+)"),
    (re.compile(r"pick_up_cube|pickup_cube_placer", re.I), {"primitives", "transformation", "logic"}, "primitives/transformation (F001-F025)"),
    (re.compile(r"laser_turret|sentry_turret|ceiling_laser", re.I), {"forces", "formfinding"}, "forces (F048-F058)"),
    (re.compile(r"mandelbrot|menger|sierpinski|fractal", re.I), {"fractals"}, "fractals (F118+)"),
    (re.compile(r"game_of_life|cellular_automata|wolfram", re.I), {"cellularautomata"}, "cellularautomata (F109+)"),
    (re.compile(r"boids|swarm|flocking", re.I), {"swarmintelligence"}, "swarmintelligence (F167+)"),
]

TOWER_BINDINGS_PATH = REPO / "commons/data/opera/tower_bindings.json"


def _parse_act_range(spec: str, max_floor: int) -> tuple[int, int]:
    key = spec.strip().lower()
    if key in ACT_RANGES:
        return ACT_RANGES[key]
    m = re.match(r"^f?(\d+)\s*[-:]\s*f?(\d+)$", key)
    if m:
        lo, hi = int(m.group(1)), int(m.group(2))
        return max(0, lo), min(max_floor, hi)
    raise ValueError(f"Unrecognized --triage-act range '{spec}' (use e.g. act-04 or 65-90)")


def triage_act(spec: str) -> dict[str, Any]:
    spine = load_json(SPINE_PATH)
    floors_spine = spine if isinstance(spine, list) else spine.get("floors", [])
    rooms = load_json(ROOMS_PATH)
    rooms_by_map = {fl.get("map"): fl for fl in rooms.get("floors", [])}
    terms_dict = load_json(TERMS_PATH).get("terms", {})
    contracts = (
        load_json(VOID_BOOK_DIR / "floor-contracts.json")
        if (VOID_BOOK_DIR / "floor-contracts.json").exists()
        else {"floors": []}
    )
    contract_by_map = {fl.get("map"): fl for fl in contracts.get("floors", [])}

    # Optional opera bound encounter targets by map
    opera_ids_by_map: dict[str, set[str]] = defaultdict(set)
    if TOWER_BINDINGS_PATH.exists():
        tb = load_json(TOWER_BINDINGS_PATH)
        for b in tb.get("bindings", []) if isinstance(tb, dict) else []:
            if isinstance(b, dict) and b.get("map"):
                for fld in ("object_id", "artifact", "prop_id", "target"):
                    if b.get(fld):
                        opera_ids_by_map[b["map"]].add(str(b[fld]).lower())

    lo, hi = _parse_act_range(spec, len(floors_spine) - 1)
    # 8-floor Care charging beat anchored on F058 (and backward/forward modulo 8 -> 2 mod 8: 50, 58, 66, 74, 82, 90...)
    expected_charge_floors = [f for f in range(lo, hi + 1) if f >= 50 and (f - 50) % 8 == 0]

    fate_totals = defaultdict(int)
    floor_reports: list[dict[str, Any]] = []
    missing_chargers: list[dict[str, Any]] = []
    stale_tutorials: list[dict[str, Any]] = []
    action_items: list[dict[str, Any]] = []

    for idx in range(lo, hi + 1):
        sp = floors_spine[idx]
        m = sp.get("map", "")
        seq = str(sp.get("sequence", "")).lower()
        room = rooms_by_map.get(m, {})
        arts = room.get("artifacts", [])
        props = room.get("props", [])
        tut = scan_tutorial(m)
        tut_path = MAPS_DIR / m / "tutorial.md"
        tut_text = tut_path.read_text(encoding="utf-8", errors="replace").lower() if tut_path.exists() else ""

        if tut["status"] != "VOID_SYNCED":
            stale_tutorials.append({"floor": idx, "map": m, "status": tut["status"], "code_blocks": tut["code_blocks"]})

        # Check 8-floor Care beat
        has_charger = any(p.get("kind") in ("wall_charger", "wall_charger_dead") for p in props)
        if idx in expected_charge_floors and not has_charger:
            missing_chargers.append({"floor": idx, "map": m, "beat": f"F{idx - 8:03d} + 8"})

        contract = contract_by_map.get(m, {})
        contract_heroes = set(contract.get("tutorialRail", {}).get("tutorialHeroes", [])) | set(
            contract.get("gameTriage", {}).get("keepHeroes", [])
        )
        opera_ids = opera_ids_by_map.get(m, set())

        # Count occurrences per artifact kind on this floor
        kind_counts: dict[str, int] = defaultdict(int)
        for a in arts:
            kind_counts[str(a.get("artifact", ""))] += 1

        heroes: list[dict[str, Any]] = []
        context: list[dict[str, Any]] = []
        transposes: list[dict[str, Any]] = []
        salvage: list[dict[str, Any]] = []

        # Track props first (Care chargers always HERO)
        for p in props:
            pkind = str(p.get("kind", ""))
            if pkind in CARE_PROPS:
                heroes.append({"id": p.get("id"), "kind": pkind, "pos": p.get("position"), "reason": "care-unit-prop"})
                fate_totals["HERO"] += 1

        for a in arts:
            aid = str(a.get("id", ""))
            art = str(a.get("artifact", ""))
            art_l = art.lower()
            pos = a.get("position") or [0.0, 0.0]
            px, pz = float(pos[0]), float(pos[1])
            dist_a = ((px + 10.0) ** 2 + pz**2) ** 0.5
            dist_b = ((px - 10.0) ** 2 + pz**2) ** 0.5

            is_wing = art in INTENTIONAL_WINGS
            is_off_slab = (not is_wing) and (abs(px) > 21.0 or abs(pz) > 9.5)
            near_shaft_a = dist_a < 2.6
            near_shaft_b = dist_b < 2.6
            near_shaft = near_shaft_a or near_shaft_b

            # Determine HERO evidence
            hero_reasons: list[str] = []
            if art in contract_heroes or aid in contract_heroes:
                hero_reasons.append("contract-hero")
            if art in CARE_ARTIFACTS:
                hero_reasons.append("care-unit")
            if art in STUDIO_ARTIFACTS:
                hero_reasons.append("studio-workstation")
            if art_l in terms_dict:
                t_ch = str(terms_dict[art_l].get("chapter", "")).lower()
                t_seq = CHAPTER_TO_SEQ.get(t_ch, t_ch)
                if t_seq == seq or t_ch == "care_unit":
                    hero_reasons.append("grammar-term")
            if art_l in opera_ids or aid.lower() in opera_ids:
                hero_reasons.append("opera-bound")
            # Mentioned directly in tutorial.md (exact token or readable words >= 6 chars)
            readable = art_l.replace("_", " ")
            if tut_text and (art_l in tut_text or (len(readable) >= 8 and readable in tut_text)):
                hero_reasons.append("tutorial-named")

            # Check TRANSPOSE rule (only when NOT explicitly a hero of this floor)
            transpose_target = None
            if not hero_reasons and not is_wing:
                for pat, allowed_seqs, target_lbl in TRANSPOSE_RULES:
                    if pat.search(art_l) and seq not in allowed_seqs:
                        transpose_target = target_lbl
                        break

            # Hygiene flags
            hygiene: list[str] = []
            if is_off_slab:
                hygiene.append(f"OFF_SLAB[{px:g},{pz:g}]")
            if near_shaft:
                which = "ShaftA" if near_shaft_a else "ShaftB"
                center = (dist_a < 0.8) if near_shaft_a else (dist_b < 0.8)
                hygiene.append(f"VERIFY_SHAFT_DROP({which},{'centered' if center else 'edge'})")
            if kind_counts[art] >= 3 and art not in STRUCTURAL_ARRAYS and art not in CARE_ARTIFACTS:
                hygiene.append(f"CLUTTER_DUPS(x{kind_counts[art]})")

            entry = {"id": aid, "artifact": art, "pos": [px, pz], "hygiene": hygiene}

            if hero_reasons:
                entry["reason"] = "+".join(hero_reasons)
                heroes.append(entry)
                fate_totals["HERO"] += 1
                if hygiene:
                    action_items.append({"floor": idx, "map": m, "fate": "HERO+HYGIENE", "artifact": art, "detail": ", ".join(hygiene)})
            elif transpose_target:
                entry["target"] = transpose_target
                transposes.append(entry)
                fate_totals["TRANSPOSE"] += 1
                action_items.append(
                    {
                        "floor": idx,
                        "map": m,
                        "fate": "TRANSPOSE",
                        "artifact": art,
                        "detail": f"-> {transpose_target}" + (f" ({', '.join(hygiene)})" if hygiene else ""),
                    }
                )
            elif is_off_slab or any(h.startswith("CLUTTER_DUPS") for h in hygiene) or near_shaft:
                salvage.append(entry)
                fate_totals["SALVAGE_HYGIENE"] += 1
                action_items.append({"floor": idx, "map": m, "fate": "SALVAGE/HYGIENE", "artifact": art, "detail": ", ".join(hygiene)})
            else:
                context.append(entry)
                fate_totals["CONTEXT"] += 1

        floor_reports.append(
            {
                "floor": idx,
                "map": m,
                "sequence": seq,
                "tutorial_status": tut["status"],
                "code_blocks": tut["code_blocks"],
                "total_artifacts": len(arts),
                "care_beat_expected": idx in expected_charge_floors,
                "has_charger": has_charger,
                "heroes": heroes,
                "context_count": len(context),
                "transposes": transposes,
                "salvage": salvage,
            }
        )

    return {
        "spec": spec,
        "range": [lo, hi],
        "floors_count": hi - lo + 1,
        "fate_totals": dict(fate_totals),
        "missing_chargers": missing_chargers,
        "stale_tutorials": stale_tutorials,
        "action_items": action_items,
        "floors": floor_reports,
    }


def format_triage_md(t: dict[str, Any]) -> str:
    lo, hi = t["range"]
    ft = t["fate_totals"]
    total = sum(ft.values())
    lines = [
        f"# 4-Fate Genomic Triage — `{t['spec']}` (`F{lo:03d}–F{hi:03d}`, {t['floors_count']} floors)",
        "",
        f"- **Total triaged placements:** `{total}` → "
        f"**`HERO`={ft.get('HERO', 0)}** (Coding Exons) · "
        f"**`CONTEXT`={ft.get('CONTEXT', 0)}** (Quiet Scaffold — leave untouched in prose/tutorials!) · "
        f"**`TRANSPOSE`={ft.get('TRANSPOSE', 0)}** (Grammar-Order Jumps) · "
        f"**`SALVAGE/HYGIENE`={ft.get('SALVAGE_HYGIENE', 0)}** (Off-Slab / Shaft / Clutter)",
        f"- **8-Floor Care Unit Charging Beat:** "
        + (
            ", ".join(f"`F{c['floor']:03d} {c['map']}` ({c['beat']})" for c in t["missing_chargers"]) + " **MISSING**"
            if t["missing_chargers"]
            else "All expected 8-floor charging stands present"
        ),
        f"- **Tutorial Sync Check:** "
        + (
            ", ".join(f"`F{s['floor']:03d} {s['map']}` [{s['status']}, code={s['code_blocks']}]" for s in t["stale_tutorials"])
            if t["stale_tutorials"]
            else "100% VOID_SYNCED across this range!"
        ),
        "",
        "## Floor-by-Floor 4-Fate Table",
        "",
        "| Floor | Map | Tut | Arts | `HERO` (Double Helix) | `CONTEXT` (Quiet) | `TRANSPOSE` | `SALVAGE / HYGIENE` |",
        "|---|---|---|---:|---|---:|---|---|",
    ]

    for fl in t["floors"]:
        hero_names = []
        seen_h = set()
        for h in fl["heroes"]:
            nm = h.get("artifact") or h.get("kind")
            if nm not in seen_h:
                seen_h.add(nm)
                tag = " ⚠️" if h.get("hygiene") else ""
                hero_names.append(f"`{nm}`{tag}")
        hero_str = ", ".join(hero_names[:5]) + (f" (+{len(hero_names)-5})" if len(hero_names) > 5 else "")
        if not hero_str:
            hero_str = "_(pick 1-2 from room)_"

        tr_uniq = []
        seen_t = set()
        for tr in fl["transposes"]:
            k = (tr["artifact"], tr["target"])
            if k not in seen_t:
                seen_t.add(k)
                tr_uniq.append(f"`{tr['artifact']}` → {tr['target']}")
        tr_str = "; ".join(tr_uniq) if tr_uniq else "—"

        sv_uniq = []
        seen_s = set()
        for sv in fl["salvage"]:
            k = (sv["artifact"], tuple(sv["hygiene"]))
            if k not in seen_s:
                seen_s.add(k)
                sv_uniq.append(f"`{sv['artifact']}` ({', '.join(sv['hygiene'])})")
        sv_str = "; ".join(sv_uniq[:3]) + (f" (+{len(sv_uniq)-3})" if len(sv_uniq) > 3 else "") if sv_uniq else "—"

        tut_badge = f"SYNC({fl['code_blocks']})" if fl["tutorial_status"] == "VOID_SYNCED" else f"**{fl['tutorial_status']}**"
        beat = " ⚡" if fl["care_beat_expected"] and not fl["has_charger"] else ""
        lines.append(
            f"| `F{fl['floor']:03d}`{beat} | `{fl['map']}` | {tut_badge} | {fl['total_artifacts']} | {hero_str} | {fl['context_count']} | {tr_str} | {sv_str} |"
        )

    lines.append("")
    lines.append("## Focused Action Queue (Only Touch What Breaks Hygiene or Grammar)")
    dedup_actions = []
    seen_a = set()
    for a in t["action_items"]:
        k = (a["floor"], a["fate"], a["artifact"], a["detail"])
        if k not in seen_a:
            seen_a.add(k)
            dedup_actions.append(a)
    for a in dedup_actions:
        lines.append(f"- `F{a['floor']:03d} {a['map']}` **[{a['fate']}]** `{a['artifact']}`: {a['detail']}")

    return "\n".join(lines) + "\n"


def main() -> None:
    ap = argparse.ArgumentParser(description="Ada Research 5-Strand Helix Analyzer & Proofreader")
    ap.add_argument("--json", action="store_true", help="Output full JSON report")
    ap.add_argument("--seams", action="store_true", help="List all 25 sequence seams")
    ap.add_argument("--next-act", action="store_true", help="Inspect Act IV (F065-F090) readiness")
    ap.add_argument("--floor", type=str, help="Inspect one floor by number or map name")
    ap.add_argument(
        "--triage-act",
        type=str,
        help="Run 4-Fate Genomic Triage (HERO/CONTEXT/TRANSPOSE/SALVAGE) on an Act (e.g. act-04 or 65-90)",
    )
    ap.add_argument("--triage-out", type=str, help="Optional file path to save the triage Markdown report")
    args = ap.parse_args()

    if args.triage_act:
        t = triage_act(args.triage_act)
        if args.json:
            print(json.dumps(t, indent=2))
        else:
            md = format_triage_md(t)
            if args.triage_out:
                out_p = pathlib.Path(args.triage_out)
                out_p.parent.mkdir(parents=True, exist_ok=True)
                out_p.write_text(md, encoding="utf-8")
                print(f"Wrote triage report to {out_p}")
            else:
                print(md)
        return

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
