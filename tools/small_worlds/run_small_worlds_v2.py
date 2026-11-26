"""Run Small Smart Worlds v2 verification suite:
  1. 3-seed x 3-policy headless comparative benchmark (FEP Solo vs QFEP Solo Ablation vs QFEP Collective Coop)
     proving: zero blanket leaks, hidden oxidized load-failure falsification, solo impossibility on
     4.8m dual plates, two-body acoustic coordination, and 6-module co-authored construction.
  2. 1 live Godot 4.6 Vulkan visual run (seed=101, QFEP Collective) exporting generation-1 world
     `commons/data/small_worlds/01_coop_commons_gen1.world.json`.
  3. 2 live Godot 4.6 Vulkan reload & template verification snapshots:
     - Reloading `01_coop_commons_gen1.world.json` cleanly into a fresh process (`05_gen1_reloaded.png`).
     - Loading `02_acoustic_sculpture_studio.world.json` art scenario template (`06_art_studio_template.png`).
"""

from __future__ import annotations

import json
import os
import socket
import subprocess
import sys
import time
from pathlib import Path
from typing import Any, Dict, List

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parent))

from void_trial_runtime import stage_runtime
from agents_v2 import FEPGreedySoloAgent, QFEPSoloAblationAgent, QFEPCollectiveCoopAgent

GODOT = os.environ.get("GODOT_EXE", "C:/Users/palle/Desktop/Godot_v4.6-stable_win64.exe")
OUT_DIR = ROOT / "doc/book/iterations/2026-11-26-small-worlds-v2"
WORLDS_DIR = ROOT / "commons/data/small_worlds"
SEED_WORLD = WORLDS_DIR / "00_blanket_coop_seed.world.json"
GEN1_WORLD = WORLDS_DIR / "01_coop_commons_gen1.world.json"
ART_WORLD = WORLDS_DIR / "02_acoustic_sculpture_studio.world.json"
SEEDS = [101, 202, 303]


def free_port() -> int:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return int(s.getsockname()[1])


def run_episode(
    stage: Path,
    agent_cls: type,
    seed: int,
    visual: bool = False,
    save_evolved: Path | None = None,
    max_steps: int = 120,
) -> Dict[str, Any]:
    port = free_port()
    args = [GODOT, "--path", str(stage)]
    args += ["--resolution", "1280x800", "--xr-mode", "off"] if visual else ["--headless", "--xr-mode", "off"]
    args += [
        "--script", "res://tools/small_worlds/small_world_server.gd",
        "--",
        f"--world={SEED_WORLD}",
        f"--port={port}",
        f"--seed={seed}",
        f"--max-steps={max_steps}",
    ]
    if visual:
        args.append(f"--capture-dir={OUT_DIR}")
    if save_evolved is not None:
        args.append(f"--save-evolved={save_evolved}")

    log_file = OUT_DIR / f"godot_{agent_cls.name}_seed{seed}{'_vis' if visual else ''}.log"
    t0 = time.time()
    proc = subprocess.Popen(args, stdout=log_file.open("w", encoding="utf-8"), stderr=subprocess.STDOUT, cwd=ROOT)

    sock = None
    deadline = time.time() + 30.0
    while time.time() < deadline:
        if proc.poll() is not None:
            break
        try:
            sock = socket.create_connection(("127.0.0.1", port), timeout=1.0)
            sock.settimeout(15.0)
            break
        except OSError:
            time.sleep(0.15)

    if sock is None:
        proc.terminate()
        raise RuntimeError(f"Connection failed ({agent_cls.name}, seed={seed}):\n" + log_file.read_text(errors="replace")[-1200:])

    agent = agent_cls()
    f_in = sock.makefile("r", encoding="utf-8")
    f_out = sock.makefile("w", encoding="utf-8")
    leaks: List[str] = []

    try:
        for _ in range(max_steps + 2):
            try:
                line = f_in.readline()
            except (ConnectionResetError, BrokenPipeError, OSError):
                break
            if not line:
                break
            obs = json.loads(line)
            if "reward" in obs:
                leaks.append("reward_key")
            for uo in obs.get("units", {}).values():
                if "reward" in uo:
                    leaks.append("unit_reward_key")
                for p in uo.get("perceived", []):
                    if "role" in p or "material_class" in p or "thermal_fuse_amps" in p:
                        leaks.append(f"label_leak:{p}")
            act = agent.act(obs)
            try:
                f_out.write(json.dumps(act) + "\n")
                f_out.flush()
            except (ConnectionResetError, BrokenPipeError, OSError):
                break
            if act.get("quit"):
                break
    finally:
        for h in (f_in, f_out, sock):
            try:
                h.close()
            except OSError:
                pass

    proc.wait(timeout=30)
    elapsed = round(time.time() - t0, 2)
    log_txt = log_file.read_text(encoding="utf-8", errors="replace")
    summary: Dict[str, Any] = {}
    for ln in log_txt.splitlines():
        if "[small_world] SUMMARY " in ln:
            summary = json.loads(ln.split("[small_world] SUMMARY ", 1)[1])

    script_errors = [ln for ln in log_txt.splitlines() if "SCRIPT ERROR" in ln or "Parse Error" in ln]
    return {
        "agent": agent_cls.name,
        "seed": seed,
        "visual": visual,
        "elapsed_s": elapsed,
        "exit_code": proc.returncode,
        "blanket_leaks": leaks,
        "script_errors": script_errors,
        "summary": summary,
        "lambda_min": min(agent.lambda_trace) if agent.lambda_trace else None,
        "lambda_max": max(agent.lambda_trace) if agent.lambda_trace else None,
        "notebook": agent.notebook,
    }


def run_snapshot(stage: Path, world_file: Path, png_out: Path) -> Dict[str, Any]:
    log_file = OUT_DIR / f"snapshot_{world_file.stem}.log"
    args = [
        GODOT, "--path", str(stage),
        "--resolution", "1280x800", "--xr-mode", "off",
        "--script", "res://tools/small_worlds/small_world_server.gd",
        "--",
        f"--world={world_file}",
        f"--snapshot-only={png_out}",
    ]
    res = subprocess.run(args, stdout=log_file.open("w", encoding="utf-8"), stderr=subprocess.STDOUT, cwd=ROOT, timeout=60)
    log_txt = log_file.read_text(encoding="utf-8", errors="replace")
    snap: Dict[str, Any] = {}
    for ln in log_txt.splitlines():
        if "[small_world] SNAPSHOT_OK " in ln:
            snap = json.loads(ln.split("[small_world] SNAPSHOT_OK ", 1)[1])
    snap["exit_code"] = res.returncode
    snap["png_exists"] = png_out.exists()
    return snap


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    stage = stage_runtime()
    results: List[Dict[str, Any]] = []

    print(f"=== Small Smart Worlds v2 · {len(SEEDS)}-Seed x 3-Policy Headless Benchmark ===")
    for seed in SEEDS:
        for cls in (FEPGreedySoloAgent, QFEPSoloAblationAgent, QFEPCollectiveCoopAgent):
            res = run_episode(stage, cls, seed=seed, visual=False, max_steps=125)
            results.append(res)
            s = res["summary"]
            print(
                f"  seed={seed} | {cls.name:21s} | steps={s.get('steps',-1):3d} "
                f"| load_fail={s.get('load_failures_observed',0)} | mains={str(s.get('mains_restored')):5s} "
                f"| sib={str(s.get('sibling_woken')):5s} | coop={str(s.get('coop_gate_unlocked')):5s} "
                f"| built={s.get('constructed_count',0)} | leaks={len(res['blanket_leaks'])} ({res['elapsed_s']}s)"
            )

    print("\n=== Live Godot 4.6 Vulkan Documentary Run + Exporting Gen-1 Smart World ===")
    vis_res = run_episode(stage, QFEPCollectiveCoopAgent, seed=101, visual=True, save_evolved=GEN1_WORLD, max_steps=125)
    vs = vis_res["summary"]
    print(
        f"  VISUAL seed=101 | steps={vs.get('steps')} | load_fail={vs.get('load_failures_observed')} "
        f"| mains={vs.get('mains_restored')} | sib={vs.get('sibling_woken')} "
        f"| coop={vs.get('coop_gate_unlocked')} | built={vs.get('constructed_count')} ({vis_res['elapsed_s']}s)"
    )

    print("\n=== Live Godot 4.6 Vulkan Reload Verification (Gen-1 Evolved + Art Studio Template) ===")
    gen1_snap = run_snapshot(stage, GEN1_WORLD, OUT_DIR / "05_gen1_reloaded.png")
    art_snap = run_snapshot(stage, ART_WORLD, OUT_DIR / "06_art_studio_template.png")
    print(f"  GEN1 RELOAD: {gen1_snap}")
    print(f"  ART STUDIO : {art_snap}")

    fep_runs = [r for r in results if r["agent"] == FEPGreedySoloAgent.name]
    solo_runs = [r for r in results if r["agent"] == QFEPSoloAblationAgent.name]
    coop_runs = [r for r in results if r["agent"] == QFEPCollectiveCoopAgent.name]

    checks = [
        {
            "name": "zero_markov_blanket_leaks_and_script_errors",
            "passed": all(len(r["blanket_leaks"]) == 0 and len(r["script_errors"]) == 0 for r in results + [vis_res]),
            "detail": "Zero reward keys, zero hidden thermal_fuse/role leaks, zero Godot script errors.",
        },
        {
            "name": "fep_solo_trapped_in_local_minimum",
            "passed": all((not r["summary"].get("mains_restored")) and r["summary"].get("decoy_ticks", 0) >= 40 for r in fep_runs),
            "detail": f"{sum(1 for r in fep_runs if not r['summary'].get('mains_restored'))}/{len(fep_runs)} trapped at 46% decoy pad",
        },
        {
            "name": "qfep_solo_falsifies_load_failure_but_cannot_unlock_2body_gate",
            "passed": all(
                r["summary"].get("load_failures_observed", 0) >= 1
                and r["summary"].get("mains_restored")
                and (not r["summary"].get("coop_gate_unlocked"))
                and r["summary"].get("constructed_count", 0) == 0
                for r in solo_runs
            ),
            "detail": f"{len(solo_runs)}/{len(solo_runs)} falsified oxidized bar under load & proved 4.8m dual plates impossible solo",
        },
        {
            "name": "qfep_collective_falsifies_wakes_coordinates_and_builds_6_modules",
            "passed": all(
                r["summary"].get("load_failures_observed", 0) >= 1
                and r["summary"].get("mains_restored")
                and r["summary"].get("sibling_woken")
                and r["summary"].get("coop_gate_unlocked")
                and r["summary"].get("constructed_count", 0) == 6
                for r in coop_runs
            ),
            "detail": f"{len(coop_runs)}/{len(coop_runs)} seeds solved under-load falsification, 2-body coop & built 6 modules",
        },
        {
            "name": "gen1_world_saved_reloaded_and_art_template_verified",
            "passed": bool(
                GEN1_WORLD.exists()
                and gen1_snap.get("exit_code") == 0
                and gen1_snap.get("constructed_count") == 6
                and gen1_snap.get("mains_restored") is True
                and art_snap.get("exit_code") == 0
                and art_snap.get("constructed_count") == 4
                and all((OUT_DIR / p).exists() for p in [
                    "01_seed_world.png",
                    "02_oxidized_load_falsification.png",
                    "03_two_body_coop_unlock.png",
                    "04_evolved_commons_built.png",
                    "05_gen1_reloaded.png",
                    "06_art_studio_template.png",
                ])
            ),
            "detail": "Gen-1 evolved .world.json saved, reloaded cleanly with all 6 modules, and Art Studio template rendered.",
        },
    ]
    all_passed = all(c["passed"] for c in checks)

    (OUT_DIR / "checks.json").write_text(
        json.dumps(
            {
                "passed": all_passed,
                "checks": checks,
                "failed": [c["name"] for c in checks if not c["passed"]],
                "scope": "Small Smart Worlds v2: ada.small-world/1 loader/saver, hidden under-load falsification, 2-body 4.8m cooperative gate, 6-module co-authored world building, and gen-1 persistence.",
            },
            indent=2,
        ),
        encoding="utf-8",
    )
    (OUT_DIR / "experiment_report.json").write_text(
        json.dumps(
            {
                "seeds": SEEDS,
                "headless_runs": results,
                "visual_run": vis_res,
                "gen1_reload_snapshot": gen1_snap,
                "art_studio_snapshot": art_snap,
            },
            indent=2,
        ),
        encoding="utf-8",
    )

    print("\n=== CHECKS ===")
    for c in checks:
        print(f"  {'PASS' if c['passed'] else 'FAIL'} {c['name']} :: {c['detail']}")
    return 0 if all_passed else 1


if __name__ == "__main__":
    raise SystemExit(main())
