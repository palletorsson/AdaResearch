"""Run the Closed-Blanket Scientific Lab MVP:
  1. 5-seed headless comparative sweep: FEPGreedyAgent vs QFEPEscapeAgent
     across randomized spatial layouts and anonymized handles (zero reward, zero labels).
  2. 1 live Godot 4.6 Vulkan visual run capturing documentary frames of the QFEP agent
     breaking out of the trickle-pad local minimum, discovering the conductive copper
     bridge, repairing the severed NO MAINS charging column, and waking the sibling crate.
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
from agents import FEPGreedyAgent, QFEPEscapeAgent

GODOT = os.environ.get("GODOT_EXE", "C:/Users/palle/Desktop/Godot_v4.6-stable_win64.exe")
OUT_DIR = ROOT / "doc/book/iterations/2026-11-25-care-blanket-mvp"
SEEDS = [101, 202, 303, 404, 505]


def find_free_port() -> int:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return int(s.getsockname()[1])


def run_episode(
    stage: Path,
    agent_cls: type,
    seed: int,
    visual: bool = False,
    max_steps: int = 80,
) -> Dict[str, Any]:
    port = find_free_port()
    args = [GODOT, "--path", str(stage)]
    if visual:
        args += ["--resolution", "1280x800", "--xr-mode", "off"]
    else:
        args += ["--headless", "--xr-mode", "off"]
    args += [
        "--script", "res://tools/care_blanket_lab/blanket_world.gd",
        "--",
        f"--port={port}",
        f"--seed={seed}",
        f"--max-steps={max_steps}",
    ]
    if visual:
        args.append(f"--capture-dir={OUT_DIR}")

    log_file = OUT_DIR / f"godot_{agent_cls.name}_seed{seed}{'_vis' if visual else ''}.log"
    t0 = time.time()
    proc = subprocess.Popen(
        args,
        stdout=log_file.open("w", encoding="utf-8"),
        stderr=subprocess.STDOUT,
        cwd=ROOT,
    )

    # Connect to closed Markov Blanket TCP server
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
        log_txt = log_file.read_text(encoding="utf-8", errors="replace")
        raise RuntimeError(f"Failed to connect to blanket_world (seed={seed}):\n{log_txt[-1200:]}")

    agent = agent_cls()
    f_in = sock.makefile("r", encoding="utf-8")
    f_out = sock.makefile("w", encoding="utf-8")
    last_obs: Dict[str, Any] = {}
    blanket_leaks: List[str] = []

    try:
        for _ in range(max_steps + 2):
            try:
                line = f_in.readline()
            except (ConnectionResetError, BrokenPipeError, OSError):
                break
            if not line:
                break
            obs = json.loads(line)
            last_obs = obs
            # Audit Markov Blanket integrity on every observation!
            if "reward" in obs:
                blanket_leaks.append("reward_key_present")
            for p in obs.get("perceived", []):
                if "role" in p or "name" in p:
                    blanket_leaks.append(f"label_leak:{p}")
            action = agent.act(obs)
            try:
                f_out.write(json.dumps(action) + "\n")
                f_out.flush()
            except (ConnectionResetError, BrokenPipeError, OSError):
                break
            if action.get("action") == "quit":
                break
    finally:
        try:
            f_in.close()
            f_out.close()
            sock.close()
        except OSError:
            pass

    proc.wait(timeout=25)
    elapsed = round(time.time() - t0, 2)
    log_txt = log_file.read_text(encoding="utf-8", errors="replace")

    summary: Dict[str, Any] = {}
    for ln in log_txt.splitlines():
        if "[blanket_world] SUMMARY " in ln:
            summary = json.loads(ln.split("[blanket_world] SUMMARY ", 1)[1])

    return {
        "agent": agent_cls.name,
        "seed": seed,
        "visual": visual,
        "elapsed_s": elapsed,
        "exit_code": proc.returncode,
        "blanket_leaks": blanket_leaks,
        "summary": summary,
        "lambda_min": min(agent.lambda_trace) if agent.lambda_trace else None,
        "lambda_max": max(agent.lambda_trace) if agent.lambda_trace else None,
        "notebook": agent.notebook,
        "charge_trace": agent.charge_trace,
        "lambda_trace": agent.lambda_trace,
    }


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    stage = stage_runtime()
    results: List[Dict[str, Any]] = []

    print(f"=== Care Blanket Lab MVP · {len(SEEDS)}-Seed Closed-Blanket Benchmark ===")
    for seed in SEEDS:
        for cls in (FEPGreedyAgent, QFEPEscapeAgent):
            res = run_episode(stage, cls, seed=seed, visual=False, max_steps=85)
            results.append(res)
            s = res["summary"]
            print(
                f"  seed={seed} | {cls.name:24s} | steps={s.get('steps',-1):2d} "
                f"| charge={s.get('final_charge',0):5.1f}% | decoy={s.get('decoy_ticks',0):2d} "
                f"| mains={str(s.get('mains_restored')):5s} | sibling={str(s.get('sibling_woken')):5s} "
                f"| lam=[{res['lambda_min']},{res['lambda_max']}] | leaks={len(res['blanket_leaks'])} ({res['elapsed_s']}s)"
            )

    print("\n=== Live Godot 4.6 Vulkan Visual Verification Run (seed=101, QFEPEscapeAgent) ===")
    vis_res = run_episode(stage, QFEPEscapeAgent, seed=101, visual=True, max_steps=85)
    vs = vis_res["summary"]
    print(
        f"  VISUAL seed=101 | steps={vs.get('steps')} | charge={vs.get('final_charge')}% "
        f"| mains={vs.get('mains_restored')} | sibling={vs.get('sibling_woken')} ({vis_res['elapsed_s']}s)"
    )

    fep_runs = [r for r in results if r["agent"] == FEPGreedyAgent.name]
    qfep_runs = [r for r in results if r["agent"] == QFEPEscapeAgent.name]

    checks = [
        {
            "name": "zero_markov_blanket_leaks",
            "passed": all(len(r["blanket_leaks"]) == 0 for r in results + [vis_res]),
            "detail": "Zero reward keys, zero role/material labels ever crossed the TCP socket.",
        },
        {
            "name": "fep_baseline_trapped_in_local_minimum",
            "passed": all(
                (not r["summary"].get("mains_restored"))
                and (not r["summary"].get("sibling_woken"))
                and r["summary"].get("decoy_ticks", 0) >= 20
                for r in fep_runs
            ),
            "detail": f"{sum(1 for r in fep_runs if not r['summary'].get('mains_restored'))}/{len(fep_runs)} trapped on 46% trickle pad",
        },
        {
            "name": "qfep_escapes_repairs_mains_and_wakes_sibling_all_seeds",
            "passed": all(
                r["summary"].get("alive")
                and r["summary"].get("mains_restored")
                and r["summary"].get("sibling_woken")
                and (r["lambda_max"] or 0.0) >= 0.75
                for r in qfep_runs
            ),
            "detail": f"{sum(1 for r in qfep_runs if r['summary'].get('sibling_woken'))}/{len(qfep_runs)} seeds solved via active falsification & meta-gradient escape",
        },
        {
            "name": "vulkan_visual_run_and_screenshots_captured",
            "passed": bool(
                vis_res["summary"].get("mains_restored")
                and vis_res["summary"].get("sibling_woken")
                and (OUT_DIR / "01_initial_blanket.png").exists()
                and (OUT_DIR / "02_experiment_carry.png").exists()
                and (OUT_DIR / "02b_mains_repaired.png").exists()
                and (OUT_DIR / "03_mains_restored_and_sibling_awake.png").exists()
            ),
            "detail": "All 4 Vulkan documentary frames captured cleanly.",
        },
    ]
    all_passed = all(c["passed"] for c in checks)

    (OUT_DIR / "checks.json").write_text(
        json.dumps(
            {
                "passed": all_passed,
                "checks": checks,
                "failed": [c["name"] for c in checks if not c["passed"]],
                "scope": "Closed-Blanket Scientific Lab MVP: 5-seed randomized headless FEP vs QFEP benchmark + live Godot 4.6 Vulkan visual run.",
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
