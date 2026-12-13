"""Compile ONE shared Void Tower -> Capability Runner manifest AND Void Tower v1.0 curation sheet,
including strict Ontological Stage Gates & empirical Chromatic / Structural Anomaly Auditing.

Reads strictly from existing repo ground truth (zero premade GLB references — 100% procedural/data):
  - commons/void/layout.json            (26 spine chapters & floor order)
  - commons/void/rooms.json             (all 214 floors: artifacts, walls, props, routes)
  - commons/void/catalog.json           (1,176 artifact scene paths & native ontological categories)
  - commons/data/artifact_timeline.json (1,101 numbered main works + environment furniture list)
  - commons/data/artifact_relations.json (12,610 typed knowledge-tree edges)

Writes:
  1. commons/data/runner_capability_manifest.json
       Lightweight JSON feed for the continuous Capability Runner (Godot or WebXR).
       Re-running this script after any Void Tower floor edit keeps BOTH games 100% synced.
  2. doc/plans/2026-12-04-v1-curation-and-capability-manifest.md
       Complete chapter-by-chapter & 214-floor curation sheet with readiness tiers
       (ANCHOR / STRONG / LIGHT / CHECK), Ontological Stage Gates, Anomalies Ledger,
       unlocked capability verbs, and cross-chapter combos.
"""
from collections import Counter, defaultdict
import colorsys
import json
from pathlib import Path
import re
import time

ROOT = Path(__file__).resolve().parents[1]
LAYOUT_PATH = ROOT / "commons/void/layout.json"
ROOMS_PATH = ROOT / "commons/void/rooms.json"
CATALOG_PATH = ROOT / "commons/void/catalog.json"
TIMELINE_PATH = ROOT / "commons/data/artifact_timeline.json"
RELATIONS_PATH = ROOT / "commons/data/artifact_relations.json"
INTRO_TABLE_PATH = ROOT / "commons/data/ontological_introduction_table.json"

OUT_JSON = ROOT / "commons/data/runner_capability_manifest.json"
OUT_MD = ROOT / "doc/plans/2026-12-04-v1-curation-and-capability-manifest.md"
OUT_INTRO_MD = ROOT / "doc/plans/2026-12-04-ontological-introduction-table.md"

SIGNAL_RED_HEX = "#e52432"

# 10 escalating ontological capability verbs + strict allowance gates (100% procedural — zero GLBs!)
# Chapters 01-04 (Tiers 1-4) enforce achromatic_strict (black / grey / white, S=0).
# Chroma / Hue unlocks at Tier 5 (Chapter 05, F031 Colour / a celebration of 23 columns).
CAPABILITIES = [
    {
        "id": "POINT_TRACE",
        "tier": 1,
        "dim": "0D -> 1D",
        "verb": "Point / Trace",
        "possibility": "Exist on a rail, jump, shift lanes, and leave a solid trace/tape bridge behind your path.",
        "procedural_family": ["points", "coordinate_axes", "laser_lines", "ribbon_trace"],
        "palette": ["#0c0c0e", "#f4f4f2", "#88888d", "#26262a"],
        "allowance_gate": {
            "chroma_policy": "achromatic_strict",
            "max_saturation": 0.0,
            "signal_exception": SIGNAL_RED_HEX,
            "unlocked_here": ["luminance_bw", "points_0d", "lines_1d", "coordinates", "trace"],
            "restricted_note": "No hue/chroma (black/grey/white only; optional single red laser/hit signal anomaly), no solids, no affine transforms, no arrays, no forces/noise/shaders.",
        },
    },
    {
        "id": "SOLID_WRONG_BODY",
        "tier": 2,
        "dim": "2D -> 3D",
        "verb": "Face / Wrong Body",
        "possibility": "Close triangles into ramps/shields and read mismatched physical colliders (spheres rolling like cubes).",
        "procedural_family": ["folded_triangles", "platonic_solids", "wrong_body_marbles", "resolution_columns"],
        "palette": ["#101012", "#ecece8", "#747478", "#2f2f34"],
        "allowance_gate": {
            "chroma_policy": "achromatic_strict",
            "max_saturation": 0.0,
            "signal_exception": SIGNAL_RED_HEX,
            "unlocked_here": ["faces_2d", "solids_3d", "polyhedra", "wrong_body_colliders"],
            "restricted_note": "Still strictly achromatic (black/grey/white); no affine scale/rotate corridor transforms, no logic, no arrays, no chroma.",
        },
    },
    {
        "id": "TRANSFORM_SCALE_ROT",
        "tier": 3,
        "dim": "3D Affine",
        "verb": "Scale & Rotate Corridor",
        "possibility": "Shrink to pass low gates, rotate the corridor 90 deg so walls become floors, compose R*T vs T*R.",
        "procedural_family": ["matrix_frames", "drink_me_gates", "rotating_blades", "pivoting_walkways"],
        "palette": ["#0d0d10", "#f0f0ed", "#6c6c70", "#242428"],
        "allowance_gate": {
            "chroma_policy": "achromatic_strict",
            "max_saturation": 0.0,
            "signal_exception": SIGNAL_RED_HEX,
            "unlocked_here": ["translation", "rotation", "scale_matrices", "kinetic_frames"],
            "restricted_note": "Still strictly achromatic (monochrome architecture); no conditional logic, no periodic arrays, no chroma, no CSG.",
        },
    },
    {
        "id": "LOGIC_ARRAY",
        "tier": 4,
        "dim": "Discrete Rules",
        "verb": "Logic & Array Volley",
        "possibility": "Trigger linked AND/OR/NOT lane switches and fire repeating instanced bursts across tiled rows.",
        "procedural_family": ["logic_gates", "spring_relays", "instanced_tile_arrays", "sorting_lanes"],
        "palette": ["#0a0a0c", "#f5f5f5", "#808080", "#35353a"],
        "allowance_gate": {
            "chroma_policy": "achromatic_strict",
            "max_saturation": 0.0,
            "signal_exception": SIGNAL_RED_HEX,
            "unlocked_here": ["boolean_logic", "indexed_arrays", "regular_tilings", "clocks"],
            "restricted_note": "Final achromatic stage: pure binary high-contrast B/W right up to the Colour Gate at F031.",
        },
    },
    {
        "id": "COLOR_SYMMETRY",
        "tier": 5,
        "dim": "Spectral / Group",
        "verb": "Colour Phase & Mirror Echo",
        "possibility": "Match spectral wavelength to phase through Albers barriers; mirror your body across lanes to hit twin switches.",
        "procedural_family": ["albers_filters", "hsv_pillars", "tiling_canopies", "symmetry_mirrors"],
        "palette": ["#140d22", "#ff4d94", "#ffd24d", "#45d9ff"],
        "allowance_gate": {
            "chroma_policy": "full_chroma",
            "max_saturation": 1.0,
            "signal_exception": None,
            "unlocked_here": ["chroma_hue", "spectral_light", "albers_contrast", "wallpaper_symmetry"],
            "restricted_note": "CHROMA GATE OPENS at F031 Colour! Still deterministic & rigid — no continuous forces, waves, randomness, or custom shaders.",
        },
    },
    {
        "id": "FORCE_WAVE",
        "tier": 6,
        "dim": "Continuous Dynamics",
        "verb": "Field & Harmonic Wave",
        "possibility": "Ride gravity slingshots, sagging catenary bridges, sine-bent lanes, and zero-crossing beats.",
        "procedural_family": ["vector_fields", "catenary_arches", "sine_ribbons", "critical_line_bells"],
        "palette": ["#0d1724", "#4de2c8", "#ff785a", "#a6b8ff"],
        "allowance_gate": {
            "chroma_policy": "full_chroma",
            "max_saturation": 1.0,
            "signal_exception": None,
            "unlocked_here": ["vectors_forces", "gravity_catenary", "harmonic_waves"],
            "restricted_note": "Deterministic continuous dynamics only — no stochastic randomness, Perlin noise, or custom shaders.",
        },
    },
    {
        "id": "RANDOM_NOISE_SHADER",
        "tier": 7,
        "dim": "Stochastic Fields",
        "verb": "Turbulence & Surface Shift",
        "possibility": "Stop memorizing static patterns: surf live curl/Perlin drafts and flip what obstacle shaders answer to.",
        "procedural_family": ["random_walk_ribbons", "perlin_terrain", "curl_streams", "shader_columns"],
        "palette": ["#120f1e", "#b97aff", "#5ce6d0", "#ffad5a"],
        "allowance_gate": {
            "chroma_policy": "full_chroma",
            "max_saturation": 1.0,
            "signal_exception": None,
            "unlocked_here": ["randomness", "perlin_curl_noise", "custom_shaders"],
            "restricted_note": "No cellular automata, fractals, L-systems, soft bodies, or Marching Cubes yet.",
        },
    },
    {
        "id": "CA_FRACTAL_GROWTH",
        "tier": 8,
        "dim": "Recursive / Emergent",
        "verb": "Mutate & Branch",
        "possibility": "Flip one tile so Game of Life carves a wall 3 beats ahead; split fractal sub-lanes and extend L-system branches.",
        "procedural_family": ["ca_voxel_walls", "menger_gates", "lsystem_tubes", "procedural_mazes"],
        "palette": ["#0c1816", "#66f598", "#f763c2", "#ffe066"],
        "allowance_gate": {
            "chroma_policy": "full_chroma",
            "max_saturation": 1.0,
            "signal_exception": None,
            "unlocked_here": ["cellular_automata", "fractals", "lsystems", "procedural_worlds"],
            "restricted_note": "Still discrete/explicit — no elastic soft bodies, scalar-field Marching Cubes, or CSG carving.",
        },
    },
    {
        "id": "SOFT_ISO_BOOLEAN",
        "tier": 9,
        "dim": "Implicit / Topological",
        "verb": "Carve & Marching Cubes",
        "possibility": "Discrete lanes dissolve into a scalar-field Marching Cubes tunnel; CSG-carve passages and jump graph shortcuts.",
        "procedural_family": ["marching_cubes_tunnel", "csg_carved_slabs", "elastic_membranes", "swarm_boids", "graph_bridges"],
        "palette": ["#100b20", "#3de0fa", "#fa47db", "#ff8b42"],
        "allowance_gate": {
            "chroma_policy": "full_chroma",
            "max_saturation": 1.0,
            "signal_exception": None,
            "unlocked_here": ["soft_bodies", "isosurfaces_marching_cubes", "boolean_csg", "swarm_boids", "graph_topology"],
            "restricted_note": "Still classical/Euclidean — no adaptive ML predictors, non-Euclidean curvature, or paradoxes.",
        },
    },
    {
        "id": "ML_CRISIS_QFEP",
        "tier": 10,
        "dim": "Paradox / QFEP",
        "verb": "Q · Contextual Reorientation",
        "possibility": "Outwit adaptive predictors, cross paraconsistent gates, and fire Q to reorient the corridor's ontology mid-run (F, lambda, Q, Phi).",
        "procedural_family": ["non_euclidean_dome", "paraconsistent_loom", "markov_tube_qfep", "strange_loop_core"],
        "palette": ["#0e0918", "#3de0fa", "#fa47db", "#ff7a38", "#3df5a8"],
        "allowance_gate": {
            "chroma_policy": "full_chroma",
            "max_saturation": 1.0,
            "signal_exception": None,
            "unlocked_here": ["machine_learning", "non_euclidean_curvature", "godel_paraconsistent", "qfep_reorientation"],
            "restricted_note": "All ontological gates open — anomalies themselves become the subject (F, lambda, Q, Phi).",
        },
    },
]
CAP_BY_ID = {c["id"]: c for c in CAPABILITIES}
CAP_BY_TIER = {c["tier"]: c for c in CAPABILITIES}

# Native ontological tier for catalog.json categories (used for Structural Forward-Leak Anomaly detection)
CATEGORY_NATIVE_TIER = {
    "primitives": 1,
    "geometry": 2,
    "transforms": 3,
    "transformation": 3,
    "logic": 4,
    "arrays": 4,
    "color": 5,
    "patterns": 5,
    "symmetry": 5,
    "vectors_forces": 6,
    "vectors": 6,
    "physics": 6,
    "waves": 6,
    "wavefunctions": 6,
    "formfinding": 6,
    "randomness": 7,
    "noise": 7,
    "shaders": 7,
    "cellular_automata": 8,
    "fractals": 8,
    "lsystems": 8,
    "emergence": 8,
    "procedural": 8,
    "soft_bodies": 9,
    "softbodies": 9,
    "isosurfaces": 9,
    "boolean_surfaces": 9,
    "swarmintelligence": 9,
    "graphtheory": 9,
    "machinelearning": 10,
    "foundations": 10,
    "qfep": 10,
    "postfoundations": 10,
}

# Scene path hints that strongly identify a native tier even when catalog category is "unknown"
PATH_TIER_HINTS = [
    ("algorithms/machinelearning/", 10, "machinelearning"),
    ("algorithms/qfeplaboratory/", 10, "qfep"),
    ("algorithms/alternativegeometries/", 10, "non_euclidean"),
    ("algorithms/graphtheory/", 9, "graphtheory"),
    ("algorithms/swarmintelligence/", 9, "swarmintelligence"),
    ("algorithms/proceduralgeneration/isosurfaces/", 9, "isosurfaces"),
    ("algorithms/physicssimulation/softbody", 9, "soft_bodies"),
    ("algorithms/cellularautomata/", 8, "cellular_automata"),
    ("algorithms/fractals/", 8, "fractals"),
    ("algorithms/lsystems/", 8, "lsystems"),
    ("algorithms/randomness/", 7, "randomness"),
    ("algorithms/noise/", 7, "noise"),
    ("algorithms/shaders/", 7, "shaders"),
    ("algorithms/wavefunctions/", 6, "wavefunctions"),
    ("algorithms/vectors/", 6, "vectors"),
    ("algorithms/color/", 5, "color"),
    ("algorithms/patterns/", 5, "patterns"),
]


def capability_for_floor(chap_idx: int, floor_idx: int) -> str:
    """Deterministic mapping from spine chapter (1..26) + floor index to one of 10 capability verbs."""
    if chap_idx == 1:
        return "POINT_TRACE" if floor_idx <= 4 else "SOLID_WRONG_BODY"
    if chap_idx == 2:
        return "TRANSFORM_SCALE_ROT"
    if chap_idx in (3, 4):
        return "LOGIC_ARRAY"
    if chap_idx in (5, 6):
        return "COLOR_SYMMETRY"
    if chap_idx in (7, 8, 9):
        return "FORCE_WAVE"
    if chap_idx in (10, 11, 12):
        return "RANDOM_NOISE_SHADER"
    if chap_idx in (13, 14, 15, 16):
        return "CA_FRACTAL_GROWTH"
    if chap_idx in (17, 18, 19, 20, 21):
        return "SOFT_ISO_BOOLEAN"
    return "ML_CRISIS_QFEP"


GENERIC_FURNITURE = {
    "science_screen", "dark_sphere", "frame_counter_display", "code_display",
    "clipboard", "research_info_wall", "menu_board", "origin", "you_are_here",
    "white_block", "white_plinth", "exit_sign", "void_roof_letters",
    "tt", "exhibit_furniture", "pick_up_cube", "pickup_gate",
}

RE_COLOR_RGB = re.compile(r"Color\(\s*([0-9]*\.?[0-9]+)\s*,\s*([0-9]*\.?[0-9]+)\s*,\s*([0-9]*\.?[0-9]+)(?:\s*,\s*[0-9]*\.?[0-9]+)?\s*\)")
RE_COLOR_HEX = re.compile(r'Color\(\s*["\']#?([0-9a-fA-F]{6})(?:[0-9a-fA-F]{2})?["\']\s*\)')
RE_COLOR_HSV = re.compile(r"Color\.from_hsv\(\s*([^,]+),\s*([0-9]*\.?[0-9]+)\s*,\s*([0-9]*\.?[0-9]+)")
RE_RES_GD = re.compile(r'res://([A-Za-z0-9_./-]+\.gd)')


def base_token(raw: str) -> str:
    return re.split(r"[#@:]", str(raw or ""), 1)[0].strip()


def classify_rgb(r: float, g: float, b: float) -> tuple[str, float, float, str]:
    """Classify an RGB triplet (0..1) using perceptual Chroma C = max - min (not raw HSV S near black!).
    Charcoal/graphite/slate shades like #1f1f24 (C=0.02) or #2a2d34 (C=0.04) are perceptually achromatic.
    """
    r = max(0.0, min(1.0, r))
    g = max(0.0, min(1.0, g))
    b = max(0.0, min(1.0, b))
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    chroma = max(r, g, b) - min(r, g, b)
    hex_str = f"#{int(round(r * 255)):02x}{int(round(g * 255)):02x}{int(round(b * 255)):02x}"
    # True perceptual achromatic zone: near-neutral greys/blacks/whites (C <= 0.11 or low saturation)
    if chroma <= 0.11 or s <= 0.15:
        return "achromatic", round(chroma, 3), round(h, 3), hex_str
    # Red laser / hit signal exception zone (warm crimson/scarlet/vermilion)
    if chroma > 0.18 and (h <= 0.05 or h >= 0.94):
        return "red_signal", round(chroma, 3), round(h, 3), hex_str
    return "chromatic_anomaly", round(chroma, 3), round(h, 3), hex_str


def scan_file_colors(path: Path, cache: dict[Path, dict]) -> dict:
    """Scan a .tscn or .gd file once for literal Color(...) declarations."""
    if path in cache:
        return cache[path]
    out = {"achromatic": 0, "red_signal": [], "chromatic_anomaly": []}
    if not path.is_file():
        cache[path] = out
        return out
    try:
        txt = path.read_text(encoding="utf-8", errors="ignore")
    except OSError:
        cache[path] = out
        return out

    seen_hex = set()
    for m in RE_COLOR_RGB.finditer(txt):
        r, g, b = float(m.group(1)), float(m.group(2)), float(m.group(3))
        if r > 1.0 or g > 1.0 or b > 1.0:
            r, g, b = r / 255.0, g / 255.0, b / 255.0
        kind, sat, hue, hx = classify_rgb(r, g, b)
        if kind == "achromatic":
            out["achromatic"] += 1
        elif (kind, hx) not in seen_hex:
            seen_hex.add((kind, hx))
            out[kind].append({"hex": hx, "sat": sat, "hue": hue})

    for m in RE_COLOR_HEX.finditer(txt):
        hx_raw = m.group(1)
        r = int(hx_raw[0:2], 16) / 255.0
        g = int(hx_raw[2:4], 16) / 255.0
        b = int(hx_raw[4:6], 16) / 255.0
        kind, sat, hue, hx = classify_rgb(r, g, b)
        if kind == "achromatic":
            out["achromatic"] += 1
        elif (kind, hx) not in seen_hex:
            seen_hex.add((kind, hx))
            out[kind].append({"hex": hx, "sat": sat, "hue": hue})

    for m in RE_COLOR_HSV.finditer(txt):
        sat = float(m.group(2))
        val = float(m.group(3))
        if sat > 0.20 and val > 0.12 and ("chromatic_anomaly", "hsv_dynamic") not in seen_hex:
            seen_hex.add(("chromatic_anomaly", "hsv_dynamic"))
            out["chromatic_anomaly"].append({"hex": "hsv_dynamic", "sat": round(sat, 3), "hue": -1.0})

    cache[path] = out
    return out


def scan_artifact_colors(scene_res: str, file_cache: dict[Path, dict]) -> dict:
    """Scan an artifact's .tscn plus any .gd scripts directly referenced inside it."""
    merged = {"achromatic": 0, "red_signal": [], "chromatic_anomaly": []}
    if not scene_res or not scene_res.startswith("res://"):
        return merged
    rel = scene_res[len("res://"):]
    scene_path = ROOT / rel
    files_to_scan = [scene_path]
    if scene_path.is_file() and scene_path.suffix == ".tscn":
        try:
            txt = scene_path.read_text(encoding="utf-8", errors="ignore")
            for m in RE_RES_GD.finditer(txt):
                gd_path = ROOT / m.group(1)
                if gd_path not in files_to_scan:
                    files_to_scan.append(gd_path)
        except OSError:
            pass
    seen_red = set()
    seen_chr = set()
    for p in files_to_scan[:5]:
        res = scan_file_colors(p, file_cache)
        merged["achromatic"] += res["achromatic"]
        for item in res["red_signal"]:
            if item["hex"] not in seen_red:
                seen_red.add(item["hex"])
                merged["red_signal"].append(item)
        for item in res["chromatic_anomaly"]:
            if item["hex"] not in seen_chr:
                seen_chr.add(item["hex"])
                merged["chromatic_anomaly"].append(item)
    return merged


def native_tier_for_artifact(tok: str, cat_entry: dict | None) -> tuple[int | None, str]:
    """Infer an artifact's native ontological tier from catalog category, scene path, or explicit slug."""
    low = tok.lower()
    if cat_entry:
        cat = str(cat_entry.get("category", "")).lower().strip()
        scene = str(cat_entry.get("scene", "")).lower()
        # When catalog uses the broad catch-all "procedural" tag, prefer explicit scene-path & noise-field signals first
        # so Random/Noise exhibits (F087-F101) stay in Tier 7 instead of colliding with Tier 8 Procedural Generation.
        if cat == "procedural":
            for prefix, tier, label in PATH_TIER_HINTS:
                if prefix in scene:
                    return tier, label
            if any(k in low or k in scene for k in (
                "noise", "perlin", "simplex", "worley", "voronoi",
                "cellular_womb", "cellular_atrium", "box_shell", "box_atrium", "white_noise",
            )):
                return 7, "noise"
        if cat in CATEGORY_NATIVE_TIER:
            return CATEGORY_NATIVE_TIER[cat], cat
        for prefix, tier, label in PATH_TIER_HINTS:
            if prefix in scene:
                return tier, label
    if "boolean" in low or "csg_" in low:
        return 9, "boolean_surfaces"
    if "marching" in low or "metaball" in low or "gyroid" in low:
        return 9, "isosurfaces"
    if "softbody" in low or "jelly_" in low:
        return 9, "soft_bodies"
    if "menger" in low or "fractal" in low or "lsystem" in low:
        return 8, "fractals_lsystems"
    if "perlin" in low or "shader" in low or "random_" in low:
        return 7, "random_noise_shaders"
    if "rainbow" in low or "albers" in low or "color_space" in low:
        return 5, "color"
    return None, ""


def match_waiver(waivers: list[dict], floor_idx: int, tok: str, match_kind: str) -> dict | None:
    """Return the first declared waiver matching (floor_idx, artifact token, kind), or None."""
    for w in waivers:
        if w.get("match_kind") != match_kind:
            continue
        f_lo, f_hi = w.get("scope_floors", [0, 999])
        if not (int(f_lo) <= floor_idx <= int(f_hi)):
            continue
        arts = w.get("artifacts", [])
        if "*" in arts or tok in arts:
            return w
    return None


def main():
    layout = json.loads(LAYOUT_PATH.read_text(encoding="utf-8"))
    rooms_data = json.loads(ROOMS_PATH.read_text(encoding="utf-8"))
    catalog_arts = json.loads(CATALOG_PATH.read_text(encoding="utf-8")).get("artifacts", {})
    timeline = json.loads(TIMELINE_PATH.read_text(encoding="utf-8"))
    relations_raw = json.loads(RELATIONS_PATH.read_text(encoding="utf-8"))
    intro_table = json.loads(INTRO_TABLE_PATH.read_text(encoding="utf-8")) if INTRO_TABLE_PATH.is_file() else {}
    intro_rules = intro_table.get("introduction_rules", [])
    waiver_categories = intro_table.get("waiver_categories", {})
    declared_waivers = intro_table.get("declared_waivers", [])

    floors = rooms_data["floors"]
    spine = layout.get("spine", [])
    rel_map = relations_raw.get("artifacts", {})

    # Exclude infrastructure / environment furniture from conceptual combos & anomaly noise
    env_furniture = set(GENERIC_FURNITURE)
    for e in timeline.get("environment", []):
        k = base_token(e.get("key", ""))
        if k and k not in ("qfep_formula_3d", "lambda_slider"):
            env_furniture.add(k)

    # Index timeline main works by floor and key
    timeline_by_floor: dict[int, list[dict]] = defaultdict(list)
    timeline_by_key: dict[str, dict] = {}
    for pos, entry in enumerate(timeline.get("main", []), start=1):
        rec = {
            "num": pos,
            "key": entry["key"],
            "floor": int(entry["floor"]),
            "form": entry.get("form"),
        }
        timeline_by_floor[rec["floor"]].append(rec)
        timeline_by_key[rec["key"]] = rec

    # Map floor -> spine chapter
    floor_to_chapter: dict[int, tuple[int, str]] = {}
    ordered_floor_indices: list[int] = []
    seen_f = set()
    for ci, ch in enumerate(spine, start=1):
        ctitle = ch["title"]
        for fi in ch["floors"]:
            fi = int(fi)
            if fi not in floor_to_chapter:
                floor_to_chapter[fi] = (ci, ctitle)
            if fi not in seen_f and 0 <= fi < len(floors):
                ordered_floor_indices.append(fi)
                seen_f.add(fi)
    for fi in range(len(floors)):
        if fi not in seen_f:
            floor_to_chapter[fi] = (len(spine) + 1, "Unassigned")
            ordered_floor_indices.append(fi)
            seen_f.add(fi)

    # First pass: map every artifact token -> earliest capability tier where it lives
    token_to_cap: dict[str, tuple[str, int]] = {}
    for fi in ordered_floor_indices:
        ci, _ = floor_to_chapter[fi]
        cap_id = capability_for_floor(ci, fi)
        tier = CAP_BY_ID[cap_id]["tier"]
        f = floors[fi]
        for a in f.get("artifacts", []):
            tok = base_token(a.get("artifact", ""))
            if tok and (tok not in token_to_cap or tier < token_to_cap[tok][1]):
                token_to_cap[tok] = (cap_id, tier)
        for tw in timeline_by_floor.get(fi, []):
            tok = tw["key"]
            if tok and (tok not in token_to_cap or tier < token_to_cap[tok][1]):
                token_to_cap[tok] = (cap_id, tier)

    file_color_cache: dict[Path, dict] = {}

    # Build rich per-floor records + ontological anomaly audit
    manifest_floors = []
    tier_counts = Counter()
    cap_floor_counts = Counter()
    total_combos = 0
    total_structural_anomalies = 0
    waived_structural_count = 0
    undeclared_structural_count = 0
    waived_red_signal_count = 0
    undeclared_red_signal_count = 0
    waiver_hit_counts: Counter = Counter()
    pre_color_audit = {
        "floors_audited": 0,
        "strict_achromatic_floors": 0,
        "red_signal_only_floors": 0,
        "chromatic_leak_floors": 0,
        "total_chromatic_artifact_leaks": 0,
        "total_red_signal_artifacts": 0,
        "by_chapter": {},
    }

    for run_order, fi in enumerate(ordered_floor_indices, start=1):
        f = floors[fi]
        ci, ctitle = floor_to_chapter[fi]
        cap_id = capability_for_floor(ci, fi)
        cap_meta = CAP_BY_ID[cap_id]
        my_tier = cap_meta["tier"]
        gate = cap_meta["allowance_gate"]

        arts = f.get("artifacts", [])
        art_tokens = []
        seen_t = set()
        for a in arts:
            tok = base_token(a.get("artifact", ""))
            if tok and tok not in seen_t:
                art_tokens.append(tok)
                seen_t.add(tok)

        tworks = timeline_by_floor.get(fi, [])
        tnums = [w["num"] for w in tworks]
        n_walls = len(f.get("walls", []))
        n_props = len(f.get("props", []))
        has_route = bool(f.get("route"))
        has_construction = bool(f.get("construction"))
        n_arts = len(arts)
        n_main = len(tworks)

        # Discover cross-chapter combos linking back to EARLIER capability tiers
        combo_hits: dict[str, dict] = {}
        rel_edge_count = 0
        for tok in art_tokens:
            if tok in env_furniture:
                continue
            entry = rel_map.get(tok)
            if not entry:
                continue
            rels = entry.get("relations", [])
            rel_edge_count += len(rels)
            for r in rels:
                other = base_token(r.get("token", ""))
                if not other or other in env_furniture or other not in token_to_cap:
                    continue
                other_cap, other_tier = token_to_cap[other]
                if other_tier < my_tier:
                    kind = r.get("kind", "co_placed")
                    weight = {"named": 5, "axis_kin": 4, "sibling": 3, "family": 2, "co_placed": 1}.get(kind, 1)
                    prev = combo_hits.get(other_cap)
                    if prev is None or weight > prev["weight"]:
                        combo_hits[other_cap] = {
                            "with_capability": other_cap,
                            "with_verb": CAP_BY_ID[other_cap]["verb"],
                            "via_floor_artifact": tok,
                            "linked_earlier_artifact": other,
                            "edge_kind": kind,
                            "why": r.get("why", ""),
                            "weight": weight,
                        }
        combos = sorted(combo_hits.values(), key=lambda x: (-x["weight"], CAP_BY_ID[x["with_capability"]]["tier"]))[:3]
        for cb in combos:
            cb.pop("weight", None)
        total_combos += len(combos)

        # Ontological Gate Audit: Structural forward-capability anomalies (all 214 floors)
        structural_anomalies = []
        for tok in art_tokens:
            if tok in env_furniture:
                continue
            cat_entry = catalog_arts.get(tok)
            nat_tier, nat_cat = native_tier_for_artifact(tok, cat_entry)
            if nat_tier is not None and nat_tier > my_tier:
                w = match_waiver(declared_waivers, fi, tok, "structural")
                if w is not None:
                    waived_structural_count += 1
                    waiver_hit_counts[w["id"]] += 1
                else:
                    undeclared_structural_count += 1
                structural_anomalies.append({
                    "artifact": tok,
                    "native_category": nat_cat,
                    "native_tier": nat_tier,
                    "native_verb": CAP_BY_TIER[nat_tier]["verb"],
                    "floor_tier": my_tier,
                    "delta_tiers": nat_tier - my_tier,
                    "waived": w is not None,
                    "waiver_id": w["id"] if w else None,
                    "waiver_category": w["category"] if w else None,
                    "ok_because": w["ok_because"] if w else None,
                })
        total_structural_anomalies += len(structural_anomalies)

        # Ontological Gate Audit: Chromatic anomalies on pre-color chapters (Ch 01-04, chroma_policy == achromatic_strict)
        chromatic_anomalies = []
        red_signal_exceptions = []
        achromatic_hits = 0
        chroma_status = "chroma_unlocked"
        if gate["chroma_policy"] == "achromatic_strict":
            pre_color_audit["floors_audited"] += 1
            ch_bucket = pre_color_audit["by_chapter"].setdefault(
                f"Ch{ci:02d} {ctitle}",
                {"floors": 0, "strict_achromatic": 0, "red_signal_only": 0, "chromatic_leak_floors": 0, "chromatic_artifacts": 0, "red_signal_artifacts": 0},
            )
            ch_bucket["floors"] += 1
            for tok in art_tokens:
                if tok in env_furniture:
                    continue
                cat_entry = catalog_arts.get(tok)
                scene_res = cat_entry.get("scene", "") if cat_entry else ""
                cscan = scan_artifact_colors(scene_res, file_color_cache)
                achromatic_hits += cscan["achromatic"]
                if cscan["red_signal"]:
                    rw = match_waiver(declared_waivers, fi, tok, "red_signal")
                    if rw is not None:
                        waived_red_signal_count += 1
                        waiver_hit_counts[rw["id"]] += 1
                    else:
                        undeclared_red_signal_count += 1
                    red_signal_exceptions.append({
                        "artifact": tok,
                        "colors": [x["hex"] for x in cscan["red_signal"][:4]],
                        "waived": rw is not None,
                        "waiver_id": rw["id"] if rw else None,
                        "ok_because": rw["ok_because"] if rw else None,
                    })
                if cscan["chromatic_anomaly"]:
                    chromatic_anomalies.append({
                        "artifact": tok,
                        "colors": [x["hex"] for x in cscan["chromatic_anomaly"][:4]],
                        "max_sat": max(x["sat"] for x in cscan["chromatic_anomaly"]),
                        "waived": False,
                    })
            pre_color_audit["total_chromatic_artifact_leaks"] += len(chromatic_anomalies)
            pre_color_audit["total_red_signal_artifacts"] += len(red_signal_exceptions)
            ch_bucket["chromatic_artifacts"] += len(chromatic_anomalies)
            ch_bucket["red_signal_artifacts"] += len(red_signal_exceptions)
            if chromatic_anomalies:
                chroma_status = "chromatic_leak"
                pre_color_audit["chromatic_leak_floors"] += 1
                ch_bucket["chromatic_leak_floors"] += 1
            elif red_signal_exceptions:
                chroma_status = "achromatic_plus_red_signal"
                pre_color_audit["red_signal_only_floors"] += 1
                ch_bucket["red_signal_only"] += 1
            else:
                chroma_status = "strict_achromatic"
                pre_color_audit["strict_achromatic_floors"] += 1
                ch_bucket["strict_achromatic"] += 1

        # Compute objective Void Tower v1.0 Curation Readiness Tier
        mname = f.get("map", f"Floor_{fi}")
        is_playground = "playground" in mname.lower() or ci == 26
        if n_arts == 0 or is_playground:
            curation = "CHECK"
            curation_note = "Playground/research staging or 0 placed artifacts"
        elif has_route and n_main >= 4 and (n_walls >= 2 or n_props >= 2 or has_construction):
            curation = "ANCHOR"
            curation_note = "Authored route + rich main works + architecture"
        elif n_main >= 3 and n_arts >= 5:
            curation = "STRONG"
            curation_note = "Substantial main works; verify route & quest framerate"
        elif n_main >= 1 or n_arts >= 2:
            curation = "LIGHT"
            curation_note = "Sparse/single-focus floor; candidate to refine or merge for v1.0"
        else:
            curation = "CHECK"
            curation_note = "No main timeline works; candidate to cut from v1.0"

        tier_counts[curation] += 1
        cap_floor_counts[cap_id] += 1

        prog = (run_order - 1) / max(1, len(ordered_floor_indices) - 1)
        speed_mps = round(8.5 + 9.5 * prog, 2)
        length_m = int(round(96 + 84 * min(1.0, (n_main / 10.0) * 0.6 + prog * 0.4)))
        unlocked = [c["id"] for c in CAPABILITIES if c["tier"] <= my_tier]

        showcase = [w["key"] for w in tworks[:5]] if tworks else art_tokens[:5]
        forms_present = sorted({w["form"]["kind"] for w in tworks if isinstance(w.get("form"), dict) and w["form"].get("kind")})

        manifest_floors.append({
            "run_order": run_order,
            "floor": fi,
            "map": mname,
            "title": f.get("title", mname),
            "chapter_index": ci,
            "chapter_title": ctitle,
            "capability_id": cap_id,
            "capability_tier": my_tier,
            "unlocked_capabilities": unlocked,
            "allowance_gate": {
                "chroma_policy": gate["chroma_policy"],
                "signal_exception": gate["signal_exception"],
                "chroma_status": chroma_status,
            },
            "procedural_family": cap_meta["procedural_family"],
            "palette": cap_meta["palette"],
            "runner_params": {
                "speed_mps": speed_mps,
                "length_m": length_m,
                "lanes": 1 if fi <= 1 else (3 if my_tier <= 7 else (5 if my_tier == 8 else 0)),
                "seed": (fi + 1) * 7919 + my_tier * 131,
            },
            "timeline_range": [min(tnums), max(tnums)] if tnums else [],
            "counts": {
                "artifacts": n_arts,
                "unique_tokens": len(art_tokens),
                "main_timeline_works": n_main,
                "walls": n_walls,
                "props": n_props,
                "relation_edges": rel_edge_count,
            },
            "has_authored_route": has_route,
            "has_construction": has_construction,
            "forms_present": forms_present,
            "showcase_artifacts": showcase,
            "combos": combos,
            "anomalies": {
                "structural_leaks": structural_anomalies,
                "chromatic_leaks": chromatic_anomalies,
                "red_signal_exceptions": red_signal_exceptions,
                "achromatic_color_hits": achromatic_hits,
            },
            "v1_curation": {
                "tier": curation,
                "decision": "",
                "note": curation_note,
            },
        })

    # Chapter summary
    chapters_out = []
    for ci, ch in enumerate(spine, start=1):
        cfloors = [mf for mf in manifest_floors if mf["chapter_index"] == ci]
        caps = sorted({mf["capability_id"] for mf in cfloors}, key=lambda cid: CAP_BY_ID[cid]["tier"])
        c_tiers = Counter(mf["v1_curation"]["tier"] for mf in cfloors)
        c_struct = sum(len(mf["anomalies"]["structural_leaks"]) for mf in cfloors)
        c_chroma = sum(len(mf["anomalies"]["chromatic_leaks"]) for mf in cfloors)
        chapters_out.append({
            "chapter_index": ci,
            "title": ch["title"],
            "floor_count": len(cfloors),
            "floors": [mf["floor"] for mf in cfloors],
            "capabilities": caps,
            "chroma_policy": CAP_BY_ID[caps[0]]["allowance_gate"]["chroma_policy"] if caps else "full_chroma",
            "curation_counts": dict(c_tiers),
            "total_main_works": sum(mf["counts"]["main_timeline_works"] for mf in cfloors),
            "authored_routes": sum(1 for mf in cfloors if mf["has_authored_route"]),
            "structural_anomaly_count": c_struct,
            "chromatic_anomaly_count": c_chroma,
        })

    manifest = {
        "schema_version": 2,
        "generated_at": time.strftime("%Y-%m-%dT%H:%M:%S"),
        "source_truth": {
            "layout": "commons/void/layout.json",
            "rooms": "commons/void/rooms.json",
            "catalog": "commons/void/catalog.json",
            "timeline": "commons/data/artifact_timeline.json",
            "relations": "commons/data/artifact_relations.json",
            "ontological_introduction_table": "commons/data/ontological_introduction_table.json",
            "premade_glbs_used": 0,
            "rendering_model": "100% procedural code-generated geometry & shaders",
        },
        "ontological_policy": {
            "pre_color_chapters": [1, 2, 3, 4],
            "chroma_unlock_floor": 31,
            "chroma_unlock_map": "Color_Context_Placed",
            "default_pre_color_policy": "achromatic_strict (black / grey / white, saturation = 0)",
            "optional_signal_exception": f"single calibrated red signal ({SIGNAL_RED_HEX}) for laser/hit/anomaly indicator",
            "pre_color_chromatic_audit": pre_color_audit,
            "total_structural_forward_anomalies": total_structural_anomalies,
            "waiver_summary": {
                "introduction_rules_count": len(intro_rules),
                "declared_waivers_count": len(declared_waivers),
                "waived_structural_anomalies": waived_structural_count,
                "undeclared_structural_anomalies": undeclared_structural_count,
                "waived_red_signal_placements": waived_red_signal_count,
                "undeclared_red_signal_placements": undeclared_red_signal_count,
                "undeclared_chromatic_leaks": pre_color_audit["total_chromatic_artifact_leaks"],
                "hits_per_waiver": dict(waiver_hit_counts),
            },
            "introduction_rules": intro_rules,
            "declared_waivers": declared_waivers,
        },
        "summary": {
            "total_floors": len(manifest_floors),
            "total_chapters": len(chapters_out),
            "total_capabilities": len(CAPABILITIES),
            "total_cross_chapter_combos": total_combos,
            "total_structural_anomalies": total_structural_anomalies,
            "pre_color_chromatic_leak_floors": pre_color_audit["chromatic_leak_floors"],
            "pre_color_strict_achromatic_floors": pre_color_audit["strict_achromatic_floors"],
            "curation_tier_counts": dict(tier_counts),
            "floors_per_capability": dict(cap_floor_counts),
        },
        "capabilities": CAPABILITIES,
        "chapters": chapters_out,
        "floors": manifest_floors,
    }

    OUT_JSON.parent.mkdir(parents=True, exist_ok=True)
    OUT_JSON.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    # Build human-readable Markdown Curation, Ontological Gate & Anomaly Sheet
    md = [
        "# Ada Research — Shared Void Tower v1.0 Curation, Ontological Gates & Capability Runner Manifest",
        "",
        f"*Auto-compiled on `{manifest['generated_at']}` from `layout.json`, `rooms.json`, `catalog.json`, `artifact_timeline.json`, and `artifact_relations.json`. Zero premade `.glb` dependencies — 100% code-generated.*",
        "",
        "This document serves **three linked purposes from one source of truth**:",
        "1. **Void Tower v1.0 Curation Sheet:** Every one of the `214` floors scored by objective readiness (`ANCHOR`, `STRONG`, `LIGHT`, `CHECK`) so you can mark each floor **KEEP / FIX / CUT**.",
        "2. **Ontological Stage Gates & Anomaly Ledger:** Defines what is *permitted* at each stage — notably **achromatic black / grey / white (`S = 0`) across Chapters 01–04** until `F031 Colour / a celebration of 23 columns` — and empirically flags both **chromatic leaks** and **forward-capability structural anomalies**.",
        f"3. **Capability Runner Blueprint (`commons/data/runner_capability_manifest.json`):** Maps all `214` floors onto **10 escalating capability verbs** with **`{total_combos}` auto-discovered cross-chapter combos**.",
        "",
        "---",
        "",
        "## 1. Readiness Overview (214 Floors)",
        "",
        "| Readiness Tier | Floors | Meaning for Void Tower v1.0 |",
        "|---|---:|---|",
        f"| **ANCHOR** | **{tier_counts['ANCHOR']}** | Authored walking route + rich main timeline works + architecture — natural v1.0 backbone |",
        f"| **STRONG** | **{tier_counts['STRONG']}** | Substantial main works (`>= 3`) & placed artifacts (`>= 5`) — keep or polish route/framerate |",
        f"| **LIGHT** | **{tier_counts['LIGHT']}** | Sparse or single-focus floor — strong candidate to refine, merge, or defer past v1.0 |",
        f"| **CHECK** | **{tier_counts['CHECK']}** | Research playground, staging, or `0` main works — default cut from v1.0 public build |",
        "",
        "---",
        "",
        "## 2. Ontological Stage Gates & 10 Escalating Capability Verbs",
        "",
        "| Tier | Capability Verb | Chroma Gate | Floors | Newly Permitted Through Gate | Restricted Until Later (Early Presence = Anomaly) |",
        "|---:|---|---|---:|---|---|",
    ]
    for c in CAPABILITIES:
        ag = c["allowance_gate"]
        cbadge = "**B / G / W (`S=0`)**" if ag["chroma_policy"] == "achromatic_strict" else "Full Chroma (`S<=1`)"
        md.append(
            f"| {c['tier']} | **{c['verb']}** (`{c['id']}`) | {cbadge} | {cap_floor_counts[c['id']]} | "
            f"`{', '.join(ag['unlocked_here'])}` | {ag['restricted_note']} |"
        )

    md += [
        "",
        "---",
        "",
        "## 3. Pre-Color Ontological Audit (Chapters 01–04 · Floors `F000–F030`, `F212–F213`)",
        "",
        f"Scanning literal `Color(...)` declarations inside the `.tscn` and `.gd` sources of every non-furniture artifact placed before `F031 Colour / a celebration of 23 columns` across **`{pre_color_audit['floors_audited']}` pre-colour floors**:",
        "",
        f"- **Strictly Achromatic Floors (`S = 0` only):** **{pre_color_audit['strict_achromatic_floors']}** / {pre_color_audit['floors_audited']}",
        f"- **Achromatic + Red Signal Only (e.g. laser / hit cue):** **{pre_color_audit['red_signal_only_floors']}** / {pre_color_audit['floors_audited']}",
        f"- **Floors with Chromatic Leaks (hue before Colour):** **{pre_color_audit['chromatic_leak_floors']}** / {pre_color_audit['floors_audited']} (`{pre_color_audit['total_chromatic_artifact_leaks']}` artifact placements)",
        f"- **Structural Forward-Capability Anomalies (all 214 floors):** **{total_structural_anomalies}** placements referencing a later chapter's capability",
        "",
        "| Floor | Map | Chapter | Chroma Status | Red Signal(s) | Chromatic Leaks (Hue Before Ch 05) | Structural Forward Leaks |",
        "|---:|---|---|---|---|---|---|",
    ]
    for mf in manifest_floors:
        if mf["allowance_gate"]["chroma_policy"] == "achromatic_strict":
            st = mf["allowance_gate"]["chroma_status"]
            reds = ", ".join(f"`{r['artifact']}` ({'/'.join(r['colors'][:2])})" for r in mf["anomalies"]["red_signal_exceptions"][:3]) or "—"
            leaks = ", ".join(f"`{c['artifact']}` ({'/'.join(c['colors'][:2])})" for c in mf["anomalies"]["chromatic_leaks"][:3])
            if len(mf["anomalies"]["chromatic_leaks"]) > 3:
                leaks += f" (+{len(mf['anomalies']['chromatic_leaks']) - 3})"
            leaks = leaks or "—"
            s_leaks = ", ".join(
                f"`{s['artifact']}` (T{s['native_tier']} {s['native_category']})"
                for s in mf["anomalies"]["structural_leaks"][:3]
            ) or "—"
            md.append(f"| F{mf['floor']:03d} | `{mf['map']}` | Ch{mf['chapter_index']:02d} | **{st}** | {reds} | {leaks} | {s_leaks} |")

    md += [
        "",
        "---",
        "",
        "## 4. Spine Chapter Summary (26 Chapters)",
        "",
        "| # | Spine Chapter | Chroma Gate | Floors | Main Works | Routes | ANCHOR | STRONG | LIGHT | CHECK | Struct Anom. |",
        "|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|",
    ]
    for ch in chapters_out:
        cc = ch["curation_counts"]
        cp = "B/G/W" if ch["chroma_policy"] == "achromatic_strict" else "Chroma"
        md.append(
            f"| {ch['chapter_index']} | **{ch['title']}** | {cp} | {ch['floor_count']} | {ch['total_main_works']} | "
            f"{ch['authored_routes']} | {cc.get('ANCHOR', 0)} | {cc.get('STRONG', 0)} | {cc.get('LIGHT', 0)} | "
            f"{cc.get('CHECK', 0)} | {ch['structural_anomaly_count']} |"
        )

    md += [
        "",
        "---",
        "",
        "## 5. Floor-by-Floor Curation & Combo Table (All 214 Floors)",
        "",
        "*Mark your v1.0 decision (`KEEP` / `FIX` / `CUT`) in the last column — re-running `python tools/build_runner_manifest.py` keeps the Runner manifest synced whenever `rooms.json` or `layout.json` changes.*",
        "",
    ]

    for ch in chapters_out:
        ci = ch["chapter_index"]
        md.append(f"### Chapter {ci:02d} — {ch['title']}")
        md.append("")
        md.append("| Floor | Map / Title | Tier | Route | Main / Arts | Capability Verb | Top Auto-Discovered Combos (from `artifact_relations.json`) | Signature Works | v1.0 |")
        md.append("|---:|---|---|:---:|---:|---|---|---|---|")
        cfloors = [mf for mf in manifest_floors if mf["chapter_index"] == ci]
        for mf in cfloors:
            rt = "Yes" if mf["has_authored_route"] else "—"
            verb = CAP_BY_ID[mf["capability_id"]]["verb"]
            if mf["combos"]:
                c_str = "; ".join(
                    f"**{cb['with_verb']}** (`{cb['via_floor_artifact']}` ↔ `{cb['linked_earlier_artifact']}`, *{cb['edge_kind']}*)"
                    for cb in mf["combos"][:2]
                )
            else:
                c_str = "*(foundational / root layer)*"
            sig = ", ".join(f"`{s}`" for s in mf["showcase_artifacts"][:3]) or "—"
            ttl = mf["title"].replace("|", "/")
            name_col = f"`{mf['map']}` — {ttl}" if mf["map"] not in ttl else f"`{mf['map']}`"
            md.append(
                f"| F{mf['floor']:03d} | {name_col} | **{mf['v1_curation']['tier']}** | {rt} | "
                f"{mf['counts']['main_timeline_works']} / {mf['counts']['artifacts']} | {verb} | {c_str} | {sig} | [ ] |"
            )
        md.append("")

    OUT_MD.parent.mkdir(parents=True, exist_ok=True)
    OUT_MD.write_text("\n".join(md) + "\n", encoding="utf-8")

    # Build dedicated Master Ontological Introduction Table & Early-Use Waiver Ledger
    intro_md = [
        "# Ada Research — Master Ontological Introduction Table & Early-Use Waiver Ledger",
        "",
        f"*Auto-compiled on `{manifest['generated_at']}` from `commons/data/ontological_introduction_table.json` and live scans of all `214` floors.*",
        "",
        "> **Core Rule:** When concept **`X`** is formally introduced in a tutorial formula at floor **`F_intro`**, using **`X`** at any floor **`>= F_intro`** is **normal (not an anomaly)**. Any use of **`X`** at floor **`< F_intro`** must be either **removed/stripped** OR explicitly flagged in **Table 2 (`OK because...`)**. Unflagged early uses automatically appear in **Table 3 (Undeclared Anomalies)**.",
        "",
        "### Live Audit Status Across All 214 Floors",
        f"- **Formal Concepts Indexed (`Table 1`):** `{len(intro_rules)}` (spanning `F000 Point_Zero` → `F195 QFEP_Introduction`)",
        f"- **Declared Early-Use Waivers (`Table 2`):** `{len(declared_waivers)}` explicit `OK because...` rules",
        f"- **Structural Forward Uses (`72` total):** **`{waived_structural_count}` waived (`OK because...`)** · **`{undeclared_structural_count}` undeclared anomalies**",
        f"- **Pre-Colour Red Signals (`{pre_color_audit['total_red_signal_artifacts']}` total):** **`{waived_red_signal_count}` waived (`W02` signal channel)** · **`{undeclared_red_signal_count}` unflagged red signals**",
        f"- **Pre-Colour Chromatic Hue Leaks (Ch 01–04):** **`{pre_color_audit['total_chromatic_artifact_leaks']}` undeclared** across `{pre_color_audit['chromatic_leak_floors']}` / `{pre_color_audit['floors_audited']}` floors (`{pre_color_audit['strict_achromatic_floors']}` strict B/G/W + `{pre_color_audit['red_signal_only_floors']}` B/G/W + red signal only)",
        "",
        "---",
        "",
        "## Table 1 · When `X` Enters a Tutorial Formula (Not an Anomaly From Here On)",
        "",
        "| # | Concept `X` | Introduced Floor | Ch | Tier | Tutorial Formula / Formal Rule | If Used Earlier (Without Waiver) |",
        "|---:|---|---|---:|---:|---|---|",
    ]
    for idx, rule in enumerate(intro_rules, start=1):
        intro_md.append(
            f"| {idx} | **{rule['concept']}** (`{rule['id']}`) | `F{rule['introduced_floor']:03d}` `{rule['introduced_map']}` | "
            f"Ch{rule['chapter_index']:02d} | T{rule['capability_tier']} | `{rule['tutorial_formula']}` | {rule['anomaly_if_earlier']} |"
        )

    intro_md += [
        "",
        "---",
        "",
        "## Table 2 · Declared Early-Use Waivers (`It Is OK Because...`)",
        "",
        "Every approved early use before `F_intro` is typed into one of five justification categories:",
        "",
    ]
    for cat_key, cat_desc in waiver_categories.items():
        intro_md.append(f"- **`{cat_key}`** — {cat_desc}")

    intro_md += [
        "",
        "| Waiver ID | Concept `X` | Floor Scope | Category | Live Hits | Artifacts | OK Because... |",
        "|---|---|---|---|---:|---|---|",
    ]
    for w in declared_waivers:
        f_lo, f_hi = w["scope_floors"]
        hits = "global" if w.get("match_kind") == "global_rule" else str(waiver_hit_counts.get(w["id"], 0))
        arts = w.get("artifacts", [])
        art_str = "`*` *(all in scope)*" if "*" in arts else ", ".join(f"`{a}`" for a in arts[:4]) + (f" (+{len(arts) - 4})" if len(arts) > 4 else "")
        intro_md.append(
            f"| `{w['id']}` | `{w['concept_id']}` | `F{int(f_lo):03d}–F{int(f_hi):03d}` | **{w['category']}** | {hits} | {art_str} | {w['ok_because']} |"
        )

    intro_md += [
        "",
        "---",
        "",
        "## Table 3 · Undeclared Anomalies Queue (Needs Decision: Strip, Relocate, or Add Waiver)",
        "",
        "### 3A · Undeclared Structural Forward Anomalies (Across All 214 Floors)",
        "",
        "| Floor | Map | Floor Ch / Tier | Artifact | Native Category / Tier | Decision (`STRIP / MOVE / WAIVE`) |",
        "|---:|---|---|---|---|---|",
    ]
    for mf in manifest_floors:
        for s in mf["anomalies"]["structural_leaks"]:
            if not s["waived"]:
                intro_md.append(
                    f"| F{mf['floor']:03d} | `{mf['map']}` | Ch{mf['chapter_index']:02d} (T{mf['capability_tier']}) | "
                    f"`{s['artifact']}` | `{s['native_category']}` (T{s['native_tier']} · {s['native_verb']}) | [ ] |"
                )

    intro_md += [
        "",
        "### 3B · Undeclared Pre-Colour Chromatic Hue Leaks (Ch 01–04, Before `F031 Colour`)",
        "",
        "| Floor | Map | Chapter | Unflagged Chromatic Artifacts | Unflagged Red Signals | Decision (`MONOCHROME / WAIVE`) |",
        "|---:|---|---|---|---|---|",
    ]
    for mf in manifest_floors:
        if mf["allowance_gate"]["chroma_policy"] == "achromatic_strict":
            ch_leaks = mf["anomalies"]["chromatic_leaks"]
            unw_reds = [r for r in mf["anomalies"]["red_signal_exceptions"] if not r.get("waived")]
            if not ch_leaks and not unw_reds:
                continue
            c_str = ", ".join(f"`{c['artifact']}` ({'/'.join(c['colors'][:2])})" for c in ch_leaks[:4])
            if len(ch_leaks) > 4:
                c_str += f" (+{len(ch_leaks) - 4})"
            r_str = ", ".join(f"`{r['artifact']}` ({'/'.join(r['colors'][:2])})" for r in unw_reds[:3]) or "—"
            intro_md.append(f"| F{mf['floor']:03d} | `{mf['map']}` | Ch{mf['chapter_index']:02d} | {c_str or '—'} | {r_str} | [ ] |")

    OUT_INTRO_MD.parent.mkdir(parents=True, exist_ok=True)
    OUT_INTRO_MD.write_text("\n".join(intro_md) + "\n", encoding="utf-8")

    print(json.dumps({
        "manifest_json": str(OUT_JSON),
        "manifest_kb": round(OUT_JSON.stat().st_size / 1024, 1),
        "curation_md": str(OUT_MD),
        "intro_table_md": str(OUT_INTRO_MD),
        "total_floors": len(manifest_floors),
        "total_chapters": len(chapters_out),
        "total_combos": total_combos,
        "pre_color_audit": pre_color_audit,
        "total_structural_anomalies": total_structural_anomalies,
        "waived_structural_anomalies": waived_structural_count,
        "undeclared_structural_anomalies": undeclared_structural_count,
        "waived_red_signals": waived_red_signal_count,
        "undeclared_red_signals": undeclared_red_signal_count,
        "curation_tiers": dict(tier_counts),
    }, indent=2))


if __name__ == "__main__":
    main()
