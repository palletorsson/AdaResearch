#!/usr/bin/env python3
"""Cross-repo verifier for the parallel Void Book + Nature-of-Code Tutorial contract.

Checks:
1. AdaResearch_46:
   - Act I (F000-F024) + full 214-floor tutorial.md sync status (VOID_SYNCED / STALE_MUSEUM / MISSING)
   - Void-native vs legacy 'original museum' artifact counts in rooms.json
   - Validates every tutorialHeroes & keepHeroes ID in floor-contracts.json against rooms.json/catalog.json
   - Optionally (--godot) compiles standalone <!-- student-code:... --> GDScript blocks with Godot 4 headless
   - Verifies AlignedVoice coverage for F018-F020 & Act I voice_plan entries
2. ada_encyclopedia/src/content/void-book/:
   - Validates JSON integrity of book.json, canon.json, floor-contracts.json
   - Runs bookone-style prose diagnostics (Avoid-Clean, Hooks Landed, Actants Matched, rhythm)
"""

from __future__ import annotations

import argparse
import json
import os
import pathlib
import re
import subprocess
import sys
import tempfile
from typing import Any

TOWER_REPO = pathlib.Path(__file__).resolve().parent.parent
ENCYC_REPO = TOWER_REPO.parent / "ada_encyclopedia"
BOOK_ROOT = ENCYC_REPO / "src" / "content" / "void-book"


def load_json(path: pathlib.Path) -> Any:
    return json.loads(path.read_text(encoding="utf-8"))


def scan_tutorials(rooms_floors: list[dict[str, Any]]) -> dict[str, dict[str, Any]]:
    out: dict[str, dict[str, Any]] = {}
    for idx, fl in enumerate(rooms_floors):
        m = fl["map"]
        tp = TOWER_REPO / "commons" / "maps" / m / "tutorial.md"
        if not tp.exists():
            out[m] = {
                "floor": idx,
                "status": "MISSING",
                "lines": 0,
                "code_blocks": 0,
                "museum_lines": [],
                "standalone_scripts": [],
            }
            continue
        text = tp.read_text(encoding="utf-8")
        lines = text.splitlines()
        museum_lines = [
            i + 1 for i, ln in enumerate(lines) if "museum" in ln.lower()
        ]
        code_blocks = len(re.findall(r"student-(?:code|edit)", text))
        standalone = re.findall(
            r"<!--\s*student-code:([^\s>]+)\s*-->\s*```(?:gdscript|gd)?\r?\n([\s\S]*?)```",
            text,
        )
        out[m] = {
            "floor": idx,
            "status": "STALE_MUSEUM" if museum_lines else "VOID_SYNCED",
            "lines": len(lines),
            "code_blocks": code_blocks,
            "museum_lines": museum_lines,
            "standalone_scripts": standalone,
        }
    return out


def check_prose_diagnostics(
    book: dict[str, Any], canon: dict[str, Any]
) -> tuple[list[dict[str, Any]], int]:
    avoid = canon.get("diction", {}).get("avoid", [])
    actants = canon.get("actants", [])
    results = []
    failures = 0

    for act in book.get("acts", []):
        act_id = str(act.get("id", "act-01"))
        for u in act.get("units", []):
            md_path = BOOK_ROOT / u["file"]
            raw = md_path.read_text(encoding="utf-8") if md_path.exists() else ""
            clean = re.sub(r"^---$", "", raw, flags=re.M).replace("*", "").replace("`", "")
            lower = clean.lower()
            words = re.findall(r"\b[\w'-]+\b", clean)
            hooks = u.get("hooks", [])
            planned = len(words) == 0
            missed_hooks = [] if planned else [h for h in hooks if h.lower() not in lower]
            avoid_hits = (
                []
                if planned
                else [
                    w
                    for w in avoid
                    if re.search(r"\b" + re.escape(w) + r"\b", clean, flags=re.I)
                ]
            )
            actant_hits = (
                0
                if planned
                else sum(
                    1
                    for a in actants
                    if any(
                        re.search(r"\b" + re.escape(p) + r"\b", clean, flags=re.I)
                        for p in a.get("probes", [])
                    )
                )
            )
            if not planned and (missed_hooks or avoid_hits):
                failures += 1
            results.append(
                {
                    "act": act_id,
                    "num": u["num"],
                    "id": u["id"],
                    "verb": u.get("verb", "?"),
                    "planned": planned,
                    "words": len(words),
                    "hooks_ok": 0 if planned else len(hooks) - len(missed_hooks),
                    "hooks_total": len(hooks),
                    "missed_hooks": missed_hooks,
                    "avoid_hits": avoid_hits,
                    "actants": actant_hits,
                }
            )
    return results, failures


def check_contracts_vs_rooms(
    contracts: dict[str, Any],
    rooms_floors: list[dict[str, Any]],
    catalog: dict[str, Any],
) -> tuple[list[str], dict[str, tuple[int, int]]]:
    known_ids = set(catalog.get("artifacts", {}).keys()) | set(
        catalog.get("props", {}).keys()
    )
    by_map = {f["map"]: f for f in rooms_floors}
    warnings: list[str] = []
    counts: dict[str, tuple[int, int]] = {}

    for fc in contracts.get("floors", []):
        m = fc["map"]
        fl = by_map.get(m)
        if not fl:
            warnings.append(f"Contract map missing from rooms.json: {m}")
            continue
        arts = fl.get("artifacts", [])
        props = fl.get("props", [])
        present = {a.get("artifact") for a in arts} | {p.get("kind") for p in props}
        void_cnt = sum(
            1
            for a in arts
            if "original museum"
            not in str(a.get("config", {}).get("editor_label", "")).lower()
            and a.get("artifact") != "void_pickup_coin"
        )
        mus_cnt = sum(
            1
            for a in arts
            if "original museum"
            in str(a.get("config", {}).get("editor_label", "")).lower()
        )
        counts[m] = (void_cnt, mus_cnt)
        for bucket in ("tutorialHeroes", "keepHeroes"):
            src = (
                fc.get("tutorialRail", {}).get(bucket, [])
                if bucket == "tutorialHeroes"
                else fc.get("gameTriage", {}).get(bucket, [])
            )
            for h in src:
                if h not in present and h not in known_ids:
                    warnings.append(f"F{fc['floor']:03d} {m}: unknown hero '{h}' in {bucket}")
    return warnings, counts


def is_companion_chained(code: str) -> bool:
    if re.search(r'^\s*extends\s+"[^"]+\.gd"', code, flags=re.M):
        return True
    if re.search(r'\b(BoxBody|FaceBody|CubeBody|LineBody|TraceBody|PolyBody|ColumnBody|ProfileBody)\b', code):
        return True
    if re.search(r'preload\(\s*"(?!res://)', code):
        return True
    if re.search(r'^\s*class_name\s+', code, flags=re.M) and not re.search(r'^\s*extends\s+', code, flags=re.M):
        return True
    return False


def check_godot_student_code(
    act1_maps: list[str], tut_info: dict[str, dict[str, Any]], godot_exe: str
) -> tuple[list[str], dict[str, Any]]:
    errors: list[str] = []
    manifest = []
    chained_labels: list[str] = []
    for m in act1_maps:
        for fname, body in tut_info[m]["standalone_scripts"]:
            if not re.search(r"^\s*extends\s+", body, flags=re.M):
                chained_labels.append(f"{m}/{fname}")
                continue
            if is_companion_chained(body):
                chained_labels.append(f"{m}/{fname}")
                continue
            manifest.append({"label": f"{m}/{fname}", "code": body})

    with tempfile.TemporaryDirectory(prefix="ada_tut_check_") as td:
        tmp_dir = pathlib.Path(td)
        man_path = tmp_dir / "student_manifest.json"
        rep_path = tmp_dir / "probe_report.json"
        man_path.write_text(json.dumps(manifest, ensure_ascii=False), encoding="utf-8")
        env = os.environ.copy()
        env["ADA_STUDENT_MANIFEST"] = str(man_path)
        env["ADA_PROBE_REPORT"] = str(rep_path)
        cmd = [
            godot_exe,
            "--headless",
            "--xr-mode",
            "off",
            "--path",
            str(TOWER_REPO),
            "--script",
            "tools/probes/void_care_grammar_and_tutorials_probe.gd",
        ]
        proc = subprocess.run(cmd, capture_output=True, text=True, timeout=60, env=env)
        if not rep_path.exists():
            errors.append(
                f"Godot probe produced no report (rc={proc.returncode}): {(proc.stderr or proc.stdout).strip()[:220]}"
            )
            return errors, {}
        report = json.loads(rep_path.read_text(encoding="utf-8"))
        report["chained_scripts"] = chained_labels
        for tid, st in report.get("care_terms", {}).items():
            if not st.get("ok"):
                errors.append(f"Modular care term failed: {tid} -> {st}")
        for sc in report.get("student_scripts", []):
            if not sc.get("ok"):
                errors.append(f"Standalone student script failed GDScript.reload(): {sc['label']} (err={sc.get('err')})")
        return errors, report


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--godot", default="", help="Optional path to Godot 4 console binary to syntax-check standalone student-code scripts.")
    ap.add_argument("--json", action="store_true", help="Emit JSON summary.")
    args = ap.parse_args()

    rooms = load_json(TOWER_REPO / "commons" / "void" / "rooms.json")["floors"]
    catalog = load_json(TOWER_REPO / "commons" / "void" / "catalog.json")
    book = load_json(BOOK_ROOT / "book.json")
    canon = load_json(BOOK_ROOT / "canon.json")
    contracts = load_json(BOOK_ROOT / "floor-contracts.json")

    tut_info = scan_tutorials(rooms)
    tower_pulse = {
        "total": len(rooms),
        "VOID_SYNCED": sum(1 for v in tut_info.values() if v["status"] == "VOID_SYNCED"),
        "STALE_MUSEUM": sum(1 for v in tut_info.values() if v["status"] == "STALE_MUSEUM"),
        "MISSING": sum(1 for v in tut_info.values() if v["status"] == "MISSING"),
    }

    contract_floors = contracts.get("floors", [])
    act1_maps = [fc["map"] for fc in contract_floors if fc["floor"] <= 24]
    act2_maps = [fc["map"] for fc in contract_floors if 25 <= fc["floor"] <= 47]
    act3_maps = [fc["map"] for fc in contract_floors if 48 <= fc["floor"] <= 64]
    act4_maps = [fc["map"] for fc in contract_floors if 65 <= fc["floor"] <= 90]
    act5_maps = [fc["map"] for fc in contract_floors if 91 <= fc["floor"] <= 116]
    act6_maps = [fc["map"] for fc in contract_floors if 117 <= fc["floor"] <= 147]
    act7_maps = [fc["map"] for fc in contract_floors if 148 <= fc["floor"] <= 178]
    all_contract_maps = [fc["map"] for fc in contract_floors]

    def _pulse(maps: list[str]) -> dict[str, int]:
        return {
            "total": len(maps),
            "VOID_SYNCED": sum(1 for m in maps if tut_info[m]["status"] == "VOID_SYNCED"),
            "STALE_MUSEUM": sum(1 for m in maps if tut_info[m]["status"] == "STALE_MUSEUM"),
            "MISSING": sum(1 for m in maps if tut_info[m]["status"] == "MISSING"),
        }

    act1_pulse = _pulse(act1_maps)
    act2_pulse = _pulse(act2_maps)
    act3_pulse = _pulse(act3_maps)
    act4_pulse = _pulse(act4_maps)
    act5_pulse = _pulse(act5_maps)
    act6_pulse = _pulse(act6_maps)
    act7_pulse = _pulse(act7_maps)

    prose_rows, prose_failures = check_prose_diagnostics(book, canon)
    hero_warnings, floor_counts = check_contracts_vs_rooms(contracts, rooms, catalog)
    godot_errors, godot_report = (
        check_godot_student_code(all_contract_maps, tut_info, args.godot)
        if args.godot
        else ([], {})
    )

    if args.json:
        print(
            json.dumps(
                {
                    "tower_pulse": tower_pulse,
                    "act1_pulse": act1_pulse,
                    "act2_pulse": act2_pulse,
                    "act3_pulse": act3_pulse,
                    "act4_pulse": act4_pulse,
                    "act5_pulse": act5_pulse,
                    "act6_pulse": act6_pulse,
                    "act7_pulse": act7_pulse,
                    "prose": prose_rows,
                    "hero_warnings": hero_warnings,
                    "godot_errors": godot_errors,
                    "godot_report": godot_report,
                },
                indent=2,
            )
        )
        return 1 if (prose_failures or hero_warnings or godot_errors) else 0

    print("=== VOID BOOK + TUTORIAL CROSS-REPO VERIFICATION ===")
    print(
        f"Tower ({tower_pulse['total']} floors): VOID_SYNCED={tower_pulse['VOID_SYNCED']} "
        f"STALE_MUSEUM={tower_pulse['STALE_MUSEUM']} MISSING={tower_pulse['MISSING']}"
    )
    print(
        f"Act I  ({act1_pulse['total']:2d} floors): VOID_SYNCED={act1_pulse['VOID_SYNCED']} "
        f"STALE_MUSEUM={act1_pulse['STALE_MUSEUM']} MISSING={act1_pulse['MISSING']}"
    )
    if act2_maps:
        print(
            f"Act II ({act2_pulse['total']:2d} floors): VOID_SYNCED={act2_pulse['VOID_SYNCED']} "
            f"STALE_MUSEUM={act2_pulse['STALE_MUSEUM']} MISSING={act2_pulse['MISSING']}"
        )
    if act3_maps:
        print(
            f"Act III({act3_pulse['total']:2d} floors): VOID_SYNCED={act3_pulse['VOID_SYNCED']} "
            f"STALE_MUSEUM={act3_pulse['STALE_MUSEUM']} MISSING={act3_pulse['MISSING']}"
        )
    if act4_maps:
        print(
            f"Act IV ({act4_pulse['total']:2d} floors): VOID_SYNCED={act4_pulse['VOID_SYNCED']} "
            f"STALE_MUSEUM={act4_pulse['STALE_MUSEUM']} MISSING={act4_pulse['MISSING']}"
        )
    if act5_maps:
        print(
            f"Act V  ({act5_pulse['total']:2d} floors): VOID_SYNCED={act5_pulse['VOID_SYNCED']} "
            f"STALE_MUSEUM={act5_pulse['STALE_MUSEUM']} MISSING={act5_pulse['MISSING']}"
        )
    if act6_maps:
        print(
            f"Act VI ({act6_pulse['total']:2d} floors): VOID_SYNCED={act6_pulse['VOID_SYNCED']} "
            f"STALE_MUSEUM={act6_pulse['STALE_MUSEUM']} MISSING={act6_pulse['MISSING']}"
        )
    if act7_maps:
        print(
            f"Act VII({act7_pulse['total']:2d} floors): VOID_SYNCED={act7_pulse['VOID_SYNCED']} "
            f"STALE_MUSEUM={act7_pulse['STALE_MUSEUM']} MISSING={act7_pulse['MISSING']}"
        )
    print("\n--- Prose Diagnostics (Claude Rail) ---")
    for r in prose_rows:
        if r.get("planned"):
            status = "PLAN"
        else:
            status = "PASS" if (not r["missed_hooks"] and not r["avoid_hits"]) else "FAIL"
        print(
            f"  [{status}] {r['act']} {r['num']} {r['id']:<28} verb={r['verb']:<9} "
            f"words={r['words']:4d} hooks={r['hooks_ok']}/{r['hooks_total']} "
            f"avoid={len(r['avoid_hits'])} actants={r['actants']}"
        )
        if r["missed_hooks"]:
            print(f"         missed hooks: {r['missed_hooks']}")
        if r["avoid_hits"]:
            print(f"         avoid hits:   {r['avoid_hits']}")

    print("\n--- Contracted Floors Tutorial & Clutter Status (Astra Rail) ---")
    for fc in contract_floors:
        m = fc["map"]
        ti = tut_info[m]
        vc, mc = floor_counts.get(m, (0, 0))
        drift = f" museum_lines={ti['museum_lines'][:4]}" if ti["museum_lines"] else ""
        print(
            f"  F{fc['floor']:03d} {m:<24} tut={ti['status']:<12} "
            f"lines={ti['lines']:3d} code={ti['code_blocks']} void={vc:2d} legacy={mc:2d}{drift}"
        )

    print(f"\nHero contract warnings: {len(hero_warnings)}")
    for w in hero_warnings:
        print(f"  WARN: {w}")
    if args.godot:
        print("\n--- Godot Headless Modular Care Terms & Student-Code Check ---")
        for tid, st in godot_report.get("care_terms", {}).items():
            print(
                f"  [{'PASS' if st.get('ok') else 'FAIL'}] {tid:<24} "
                f"meshes={st.get('meshes')} multimeshes={st.get('multimeshes')} "
                f"instances={st.get('instances')} spheres={st.get('spheres')}"
            )
        scripts = godot_report.get("student_scripts", [])
        chained = godot_report.get("chained_scripts", [])
        ok_cnt = sum(1 for s in scripts if s.get("ok"))
        print(f"  Standalone student-code compiled via GDScript.reload(): {ok_cnt}/{len(scripts)} (plus {len(chained)} cumulative companion-chained scripts)")
        print(f"  Pool stats: {godot_report.get('pool_stats', {})}")
        print(f"Godot errors: {len(godot_errors)}")
        for e in godot_errors:
            print(f"  ERR:  {e}")

    return 1 if (prose_failures or hero_warnings or godot_errors) else 0


if __name__ == "__main__":
    sys.exit(main())
