# Placement tools for grid maps

Open this when a grid map (`map_data.json`) needs its artifacts placed or scored. The Void tower is arranged
with its own tools: see `CLAUDE.md`. Moved word for word out of `CLAUDE.md` on 2026-12-16.

## Placement (2026-05-15 — auto-research output)
| Tool | Command | Purpose |
|------|---------|---------|
| **Place (ship)** | `python tools/place.py --map=<Name> [--engine=...] [--in-place] [--only-improve]` | Auto-selects engine (humanoid_walker / hybrid / sim_annealing) and applies it |
| **Place Research** | `python tools/placement_research.py --seeds=N` | Compare 11 placement strategies on toy scenario |
| **Place + Score** | `python tools/place_artifacts.py --map=<Name> --strategy=<name>` | Apply specific strategy, write sibling map |
| **Sync Footprints** | `python tools/sync_footprints.py --apply --cap=9` | Sync measured AABB → spatial_needs.footprint_cells |
| **Walk Evaluator** | `python tools/walk_evaluator.py [--map=<Name>]` | Score placement on walkability (detour, encounter order, backtrack) |
| **Trajectory Viz** | `python tools/placement_trajectory.py [--map=<Name>]` | Render humanoid_walker's walk path as SVG |

Auto-research findings: hybrid wins constraint score (deterministic, +0.04 mean on real maps); humanoid_walker wins walkability on real maps (perfect detour ratio + encounter order); simulated_annealing wins combined when compute budget allows. `place.py` picks the right one per map automatically. See `/blog/2026-05-15-no-base-algorithm-wins`.
