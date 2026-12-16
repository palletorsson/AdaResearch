---
title: "Baked Light, Grid Ceilings, and Becoming-Tape: Porting a WebXR Study Back into Godot 4.6 and Quest 3"
subtitle: "How rebuilding Floor 4 (Point_Trace) in Three.js WebXR exposed three architectural upgrades — articulated brutalist pillars, a 3×5 coffered Grid Ceiling with 13 Mondrian skylight bays, and native Vulkan LightmapGI at 0.0 ms runtime cost — shipped together with Becoming-Tape fixes in Quest 3 APK v28."
date: "2026-12-16"
author: "Ada Research · Palle and Antigravity"
tags: ["Void Tower", "Godot 4.6", "LightmapGI", "Quest 3", "WebXR", "Three.js", "Brutalism", "Grid Ceiling", "Tape Machine", "Architecture"]
sequence: "void-tower"
thumbnail: "/blog/images/2026-12-16-baked-light-grid-ceilings-and-becoming-tape/live-floor4-grid-ceiling-up.jpg"
---

When a 214-floor virtual skyscraper grows inside one engine for months, it becomes easy to mistake the engine's defaults for the architecture itself.

Today we broke that loop by stepping *outside* Godot for an hour, rebuilding **Floor 4 (`Point_Trace`)** from scratch as a stripped-down, grid-governed **Three.js WebXR** gallery, walking through it on Meta Quest 3, and asking a blunt question: *why does this lighter prototype immediately feel calmer, clearer, and more architectural than the full game?*

The answer had nothing to do with switching engines — and everything to do with **three concrete spatial principles** that we immediately brought back into Godot 4.6 and deployed onto Quest 3 (`v28`):

1. **Articulated structural columns** with physical outer cladding layers instead of bare grey boxes.
2. **A 3×5 coffered Grid Ceiling** with a three-tier structural beam hierarchy, warm cove slots, and 13 recessed Mondrian skylight coffers.
3. **Real GPU-baked `LightmapGI`** (`LightmapperRD` + OIDN denoiser) replacing flat uniform ambient fill with three bounces of architectural daylight at **0.0 ms runtime light cost**.

![Looking up inside live Godot 4.6 Forward+ Vulkan on Floor 4 (Point_Trace): the baked 3×5 coffered concrete beam grid, dark-steel asymmetric Mondrian skylight mullions, and warm longitudinal cove light slot grazing the primary downstand beam.](/blog/images/2026-12-16-baked-light-grid-ceilings-and-becoming-tape/live-floor4-grid-ceiling-up.jpg)

---

## 1. The Three.js WebXR Mirror: Tightening the Player Contract

We began by asking whether Floor 4 could be organized into an explicit architectural grid (`171` walkable cells, clear arrival sanctuary, legible sightlines to Shaft A and Shaft B) so that every exhibit occupies a readable spatial contract rather than floating in visual noise.

In `tools/tower_continuum_three/floor4_vr.html`, `floor4_stations.js`, and `floor4_grid_contract.js`, Three.js forced radical simplicity: `104` draw calls, `27k` triangles, comfort-vignetted continuous VR locomotion, articulated layered columns, and an overhead coffered grid ceiling lined with luminous Mondrian skylights.

![The Three.js WebXR Floor 4 prototype (171 cells, 104 draw calls, 27k triangles) showing the multi-layered articulated columns and the overhead coffered Grid Ceiling with dark-steel Mondrian skylights that became the blueprint for the Godot port.](/blog/images/2026-12-16-baked-light-grid-ceilings-and-becoming-tape/threejs-floor4-webxr-grid.jpg)

Testing that WebXR room on Quest 3 made two things unmistakable:

- **Simplicity creates motion stickiness.** When the architectural frame reads immediately — clear plinths, layered pillar collars, deep ceiling coffers — the visitor stays grounded and explores longer.
- **Desktop and Quest VR should stay one shared codebase, not two separate games.** Splitting them would double every bug fix across 214 floors. Instead, we keep one Void Tower (`commons/void/void.tscn`), separate *only* the visual/render quality envelope (`RenderQuality.Profile.PERFORMANCE` vs desktop), and bring the WebXR architectural clarity directly into Godot.

---

## 2. Before vs. After: What Real `LightmapGI` Changes

In Godot's dynamic-only setup (`WarmSun` + uniform `AMBIENT_SOURCE_COLOR`), every shadowed ceiling soffit, beam return, and column collar received the exact same flat grey value. Even glowing overhead fixtures cast zero bounce onto concrete.

To see the exact difference before touching the rest of the tower, we built a reusable UV2-unwrapped `42 × 18 × 6 m` storey shell (`commons/void/lightmap_study/void_floor_baked_shell.tscn`) with board-formed brutalist concrete and ran Godot 4.6's native Vulkan GPU `LightmapperRD` with 3 GI bounces, directional spherical harmonics, and OIDN denoising:

![Side-by-side Godot 4.6 Vulkan comparison on Floor 4: Left (Before) shows flat uniform ambient lighting with dead soffits and unlit column collars; Right (After) shows native Vulkan LightmapGI with warm ceiling bounce, soft ambient occlusion in beam corners, and natural cool/warm contrast across the articulated concrete columns.](/blog/images/2026-12-16-baked-light-grid-ceilings-and-becoming-tape/godot-lightmap-before-after.jpg)

Even more striking for standalone Quest 3 performance: when we turn **`WarmSun` completely OFF** — leaving **zero** real-time lights and **zero** live shadow maps in the entire hall — the baked lightmap carries the whole `42 × 18 × 6 m` gallery on its own:

![Pure baked LightmapGI mode on Floor 4 with WarmSun completely disabled (0 dynamic lights, 0 live shadow maps): soft overhead bounce, beam contact occlusion, and warm/cool tonal contrast carried entirely by the 2.36 MB compressed lightmap atlas.](/blog/images/2026-12-16-baked-light-grid-ceilings-and-becoming-tape/godot-lightmap-pure-baked.jpg)

Below is Layer 0 of the actual exported HDR lightmap atlas (`commons/void/lightmap_study/void_floor_baked_shell.exr`), tone-mapped for inspection. Each UV2-unwrapped concrete slab, beam face, and column skin samples its own precomputed irradiance and directional bounce directly in hardware:

![Tone-mapped preview of Layer 0 from Godot 4.6's exported void_floor_baked_shell.exr HDR lightmap atlas.](/blog/images/2026-12-16-baked-light-grid-ceilings-and-becoming-tape/godot-lightmap-atlas-layer0.jpg)

---

## 3. The 3×5 Grid Ceiling Principle in Live Godot

Once the first flat-ceiling bake proved the pipeline, we upgraded `build_f004_shell_scene.gd` so Floor 4's ceiling follows the full **Grid Ceiling Principle** locked to Godot's exact `5.64 m` slab soffit datum (clearing all existing `4.80 m` ceiling conduits and `5.05 m` floor-branch pipes cleanly):

- **Three-tier structural beam hierarchy:**
  1. **Primary longitudinal downstand beams** at `z = ±7.0 m` (soffit `5.225 m`, landing flush on the `pillar_articulation.gd` column capitals).
  2. **Six full-span transverse cross-beams** connecting every opposite column pair (`x = -20, -14, -5, +5, +14, +20 m`, soffit `5.285 m` — a clean `6 cm` step above the primary beams).
  3. **Two continuous secondary longitudinal ribs** at `z = ±3.20 m` (soffit `5.34 m`) framing Shaft A (`x = -10 m`) and Shaft B (`x = +10 m`) while dividing the full `42 × 18 m` ceiling into a crisp **3 × 5 coffered grid** (`15` structural bays minus `2` open shafts).
- **13 recessed luminous Mondrian skylight coffers:** Every single non-shaft cell of the `3 × 5` grid holds an emissive daylight diffuser recessed at `y = 5.605 m`, framed by dark-steel perimeter channels and asymmetric Mondrian cross-mullions protruding cleanly below the glass (`y = 5.505 m`), paired with 13 `BAKE_STATIC` `OmniLight3D` emitters.
- **2 warm longitudinal cove-light slots** tucked along the inner faces of the main downstand beams (`z = ±6.58 m`, `y = 5.26 m`).

![Wide live Godot 4.6 Vulkan view across Floor 4 (Point_Trace): articulated brutalist columns meet the primary downstand beams flush, recessed Mondrian skylight coffers articulate every bay, and existing exhibits, voxel overgrowth, and ceiling conduits sit cleanly underneath with zero Z-fighting.](/blog/images/2026-12-16-baked-light-grid-ceilings-and-becoming-tape/live-floor4-grid-ceiling-wide.jpg)

### Engineering Receipts: Fast Isolated Baking & Dual PC/Quest Compression

Baking directly inside the full `AdaResearch_46` project forced Godot Editor to scan thousands of archived run directories. Copying just the 4-file shell scene into an isolated baker project brought the real native Vulkan GPU bake across **80 static UV2-unwrapped meshes** down to **`2.45 seconds`** on an RTX 3070.

Two subtle runtime details made the live `void.tscn` mount (`commons/void/baked_floor_shell.gd`) airtight:

| Metric / Guard | Value in Production Build (`v28`) | Why It Matters |
|---|---|---|
| Native Vulkan bake time | `2.45 s` (`80` static meshes, `3` GI bounces) | Fast enough to iterate architectural geometry live |
| Runtime `OmniLight3D` count | **`0`** (`visible_omnis = 0`) | Recursive shell pass hides all 13 `BAKE_STATIC` emitters (`0.0 ms` GPU cost) |
| Compressed lightmap formats | **`s3tc_bptc` + `etc2_astc`** (`2.36 MB` each) | Native VRAM compression on both Desktop PC and Meta Quest 3 Android |
| Ceiling & beam Z-fight guard | Slab `-8 mm`; downstand beam wrap `1.001 × 1.012 × 1.02` | Covers Floor 3's unbaked soffit/beams cleanly with zero shimmer |
| Procedural physics & colliders | 100% preserved (`body_y = -24.0`, `on_floor = true`) | Hides duplicate visual meshes only; all `StaticBody3D` slabs & guards remain live |

---

## 4. Clearing the Floor: Laser Wall & Becoming-Tape (`v28`)

Good architecture fails immediately if the interactive machines on the floor fight the visitor. Walking Floor 4 on Desktop and Quest 3 exposed two real blockers — both fixed and verified in this same release:

![Central nave and east bay of Floor 4 (Point_Trace) in live Vulkan: the baked coffered ceiling frames Shaft B cleanly, the Laser Graffiti Wall now starts open (start_drawn: false) with zero stray blocker walls, and Floor 4's exhibits remain unobstructed.](/blog/images/2026-12-16-baked-light-grid-ceilings-and-becoming-tape/live-floor4-grid-ceiling-laser.jpg)

1. **Opened the Laser Graffiti Wall (`commons/void/rooms.json`):** Set `laser-graffiti-wall` to `start_drawn: false` so Floor 4 arrives clean without a stale pre-drawn blocker wall across the east bay.
2. **Made the Becoming-Tape Machine unmistakable to enter, drive, and exit** (`commons/artifacts/tape_robot/robot.gd`, `commons/artifacts/site_machines/machine_entry_hud.gd`, `commons/void/game.gd`, `commons/bridge/spawn_menu.gd`):
   - **No longer rolls out of reach:** Because `trace-tape-robot` runs automatically along a `7.2 m` runway, standing beside its console used to push the moving chassis outside the old `3.5 m` radius. Raising `get_machine_entry_radius()` to `5.5 m` and adding a secondary console entry point keeps entry live across the entire station.
   - **Direct physical `ENTER` buttons:** Mounted bright Ada-pink `ENTER` `PushButton`s on both the `RobotControls` console and the front hood of the Tape Machine chassis — click with the mouse on desktop or poke/point in Quest VR.
   - **Guarded desktop `[Y]` / `[E]` + `[T]` stock fix:** Moved desktop key handling into guarded `_input()` (immune to stray GUI focus), enabled both `[Y]` and `[E]` (deferring `[E]` only while rotating a held/placed prefab), and guarded `KEY_T` / `KEY_R` in `game.gd` while seated inside any Becoming-Machine so switching tape stock (`[T]`) no longer restarts Model B back on the roof.
   - **Verified VR cockpit scaling:** In Quest VR, entering scales `XROrigin3D.world_scale` and `XRServer.world_scale` smoothly to `0.25×` with `0.0000 m` eye-centering error, disables `XRToolsPlayerBody` and movement providers cleanly while driving, and exits beside the car's *new* floor position rather than snapping back to where you climbed in (`13/13` Desktop + `32/32` VR automated assertions passing, `0` failures).

---

### Verified Receipts Behind This Post

- **Commit:** `9045e5924` on `palm-scanner-door-entry` (`47` files: `commons/void/baked_floor_shell.gd`, `commons/void/pillar_articulation.gd`, `commons/void/lightmap_study/*`, `commons/void/architectural_kit/*`, `commons/artifacts/tape_robot/robot.gd`, `commons/artifacts/site_machines/machine_entry_hud.gd`, `commons/void/game.gd`, `commons/void/architecture.gd`, `commons/void/rooms.json`, `export_presets.cfg`, and `tools/tower_continuum_three/floor4_*`).
- **Quest 3 Build (`v28`):** `ada-research-1.0.0-rc2-v28.apk` (`310.3 MB`, `214` floors, `0` missing runtime assets, `0` authoring leaks, verified `void_floor_baked_shell.exr-*.astc.ctexarray` inside APK, installed and cold-launched on Quest 3 `2G0YC5ZG4M0569` in `941 ms`).
