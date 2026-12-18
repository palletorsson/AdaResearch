---
title: "Intensity from the Inside: Four Museum Objects Turned Into Void Tower Works"
subtitle: "What happens when you stop stamping a uniform wrapper onto artifacts and instead intensify the difference already sitting inside each one — a small configurable star, three glass-crated stones, a bridged rock hopper over Shaft A, and a pentagonal shrine for the number five."
date: "2026-12-18"
author: "Ada Research · Palle and Antigravity"
tags: ["Void Tower", "Intensity", "Primitives", "Godot 4.6", "Dieter Rams", "Packing", "Primes", "Abject", "Architecture", "Artistic research"]
sequence: "void-tower"
thumbnail: "/blog/images/2026-12-18-intensity-from-the-inside/shrine-front.jpg"
---

Yesterday we tried to "intensify" twelve artifacts carried over from the Endless Museum into the Void Tower by writing a single shared helper (`TimeStrata`), stamping a uniform `stratum_mode` across all twelve scripts, bolting matching `0.60 m` ruler masts beside them, and reviewing them in an empty grey studio box.

Palle stopped it immediately: *"these are all wrong because they are outside their own strata or timeline."* We reverted the whole thing, unpublished the post, and later reverted a standalone `first_shadow` rewrite on Floor 7 as well.

In the vocabulary of *A Thousand Plateaus*, yesterday's mistake was **extensive**, not intensive. An extensive change stamps the same external unit onto different bodies regardless of what they are; an **intensive** change works from a gradient already inside the body itself — a threshold, a refusal, a remainder, a relation to the floor above or below it.

Today we stayed inside the tower. Using the Artifact Timeline and Astra's Placement Lab photographs, we looked closely at four artifacts on **Floor 6 (`Primitives_Polythedra`)** and **Floor 8 (`Primitives_Ignorance`)** in their actual positions, asked what each one was already trying to say, and stripped away whatever was hiding it.

![Frontal view of the pentagonal capsule_reliquary shrine on the eastern rim of Floor 8 (Primitives_Ignorance), looking east toward the open Void sky: five slim white-outlined pillars frame the 4-through-11 ziggurat, the obsidian 5x5 faceted capsule drawn in bone-white edge tubes, and a rear pentagon and crimson pentagram halo.](/blog/images/2026-12-18-intensity-from-the-inside/shrine-front.jpg)

One restrained, pre-`F031` material language — black, warm-white `PlatonicStudy.finish()`, charcoal steel, clear glass, crisp outlines, a single crimson accent, and the canonical Dieter Rams / Braun interface library — produced **four completely different forms**: a parameter desk, three stackable shipping crates, a bridged shaft hopper with a live cross-section scanner, and a silent shrine.

---

## 1. `star_primitive` (`F008`, `#115`): A Rule Given Back Its Handles

On Floor 8 (`[-13.5, 5.5]`), `star_primitive` already carried two promoted DNA axes in `commons/primitives/star/star.gd`: `points` (`4, 5, 6, 8, 12`) and `waist_radius` (`0.10, 0.25, 0.35, 0.45`). Its own `@identity` note stated that a star is not drawn — it is a table of `2 + 4n` vertices and `8n` triangles, and turning those two constants asks where a star stops being a star and turns into a compass rose, a needle, or a wheel.

In the live floor, none of that was visible. The star stood nearly a metre tall (`0.95 m`), turned edge-on (`museum_yaw: 90`), had no in-world controls, and — because its shipped face list winds counter-clockwise around outward normals — rendered hollow and inside-out under `PlatonicStudy.finish()`'s back-face culling.

![Before and after on Floor 8 for star_primitive: top-left shows the old 0.95 m edge-on star with hollow back-face culling; top-right shows the new 40 cm upright star behind the canonical monochrome-and-crimson Dieter Rams parameter deck; bottom-left shows the 3/4 side view with the matching StationPlinth museum pedestal; bottom-right shows the mutated 8-point 56 cm deep needle state with SIZE and DEPTH LEDs lit.](/blog/images/2026-12-18-intensity-from-the-inside/star-compare.jpg)

We kept the default bare `22`-vertex / `40`-triangle geometry byte-identical for existing grid-map placements, and added an opt-in stationed mode (`show_controls: true`) for Floor 8:

- **Small and solid:** scaled down to `40 cm` across (`star_radius: 0.20`), oriented upright (`PI / 2 - PI / points`), grounded on a dark steel pin atop a compact `StationPlinth` (`cap_meters = 0.42`, `top_height = 1.16 m`, matching the adjacent Atlas row), and wound clockwise with outward normals (`cw_bad = 0`) plus `EdgeOutline` feature edges.
- **Canonical interface:** mounted `RamsStationTemplates.build_parameter_station("STAR", ...)` directly in front at `z = +0.28 m` (`y ≈ 1.00 m`, `-28°` tilt), facing north toward the aisle. Because `void_floor_index = 8 <= 30`, it automatically switches to monochrome + crimson. Two stepped sliders drive `POINTS` and `WAIST`; four `RamsKeycapButton`s step `SIZE` (`28 / 40 / 56 cm`), `DEPTH` (`FLAT / STD / DEEP`), toggle `TURN`, and `RESET` back to the authored `40 cm` default. A recessed OLED readout prints the live count (`5 PTS · W 0.25 · 40 CM · STD · 22V/40F` → `8 PTS · W 0.10 · 56 CM · DEEP · 34V/64F`).
- **Two `F008` hooks resolved:** dropping `"display_pickup": "whole"` kept the lectern from being picked up as a single rigidbody, and moving `"platonic": "finish"` into `star_finish: "platonic_outline"` stopped `primitive_finish.gd` from painting the Braun deck flat white while preserving the star's finish across live rebuilds.

---

## 2. `roughrock` (`F008`, `#119`): The Opposite of What Can Be Packed Like a Box

Four stops down the timeline (`[-18.8, -4.8]`), `roughrock` sat as a single open-mesh polyhedron with a dark support pole poking straight through it.

As Palle put it, `roughrock` was originally about **what fits inside a glass crate** — the exact opposite of what can be packed like a box. So instead of adding a control desk, we gave each stone the tightest orthogonal box that can hold it.

![Before and after on Floor 8 for roughrock: top-left shows the old bare rock with an open mesh and support pole poking through it; top-right shows the three glass-crated stones stacked 2+1 on the concrete slab; bottom-left shows the close-up of the crimson tangency pads and solid-vs-air spec plates; bottom-right shows the high 3/4 view revealing the empty air in every corner.](/blog/images/2026-12-18-intensity-from-the-inside/roughrock-compare.jpg)

In `commons/primitives/roughrock/roughrock.gd` (opt-in via `glass_crate: true`, leaving the bare `12`-triangle default untouched for grid maps):

- **Watertight stone hull:** computes the closed convex hull of the same deterministic 8-vertex `roughrock` points via `primitive_finish.gd`, oriented clockwise with outward flat normals (`cw_bad = 0`), dressed in `PlatonicStudy.finish()` + `EdgeOutline`.
- **Tight `AABB` glass crate:** clear glass panes (`6 mm` pad to prevent Z-fighting), a batched 12-rail dark-steel frame, and 8 corner blocks resting flush on `y = 0`.
- **Six tangency points:** small crimson pads sit on the six glass panes right where the stone's minimum and maximum `X`, `Y`, and `Z` vertices actually press against the box. Every corner of the crate stays visibly empty.
- **Measured packing ratio:** each crate computes its exact convex-hull volume over inner crate volume and prints it on a small lower-front shipping plate. On Floor 8, three crates sit stacked `2 + 1` (`crate_scale = 0.78`): **`S0` (`32% STONE · 68% AIR`)**, **`S2` (`39% STONE · 61% AIR`, `roughness = 0.15`)**, and **`BASE` (`35% STONE · 65% AIR`, `roughness = 0.00`)** resting flush on top of `S0`.
- **Box physics for non-boxes:** each crate is an `XRToolsPickable` with a single exact `BoxShape3D` collider (`display_pickup: "specimens"`). The only way irregular stones stack and pack like boxes is by trapping roughly two-thirds of each crate's volume as empty air.

---

## 3. `rock_spawner` & `rock_scanner` (`F006`, `#86`–`#87`): One Shared Crate Over Shaft A

Two floors up, directly over **Shaft A** (`[-10, 0]`, the `6 × 6 m` drop connecting `F006` down through `F007` to `F008`), sat `rock_scanner` (`#86`) and `rock_spawner` (`#87`).

In the old museum they had shared a glass crate (`RockScanner.gd` still carried the comment `# Position display above the crate`). In the Void Tower the crate's walls and floor were gone: `RockSpawner` dropped 30 real `ConvexPolygonShape3D` stones straight over the open shaft, where they bounced off a glowing cyan solid `StaticBody3D` sheet (whose display canvas was never even created) and fell `18.6 m` down the hole.

Read alongside `roughrock`, Shaft A suddenly became **one vertical packing argument across three floors**:

| Floor | Work | Strategy | What it reveals |
| --- | --- | --- | --- |
| **`F006` Polyhedra** | `rock_spawner` + `rock_scanner` | **Many stones, one shared crate** | 30 irregular `ConvexPolygonShape3D` hulls settle and wedge against each other under gravity; a sweeping plane measures `% STONE / % AIR` at each height. |
| **`F007` Cube** | The cube | **The standard box** | The shape that packs at `100%` without a container around it. |
| **`F008` Primitives** | `roughrock` | **One stone, one crate** | Every stone gets its own box so it can stack on the grid — at the cost of `61–68%` trapped air. |

![Before and after on Floor 6 over Shaft A: top-left shows the old glowing cyan solid sheet with no container and rocks spilling off; top-right shows the bridged 2.6 x 2.6 x 2.2 m glass-bottomed hopper from the south route; bottom-left shows the north-rim cross-section monitor beside the Dieter Rams scanner deck; bottom-right looks straight up from Floor 7 through Shaft A at the stones resting on the glass floor overhead.](/blog/images/2026-12-18-intensity-from-the-inside/f006-rocks-compare.jpg)

We bridged a **`2.6 × 2.6 × 2.2 m` open-top, glass-bottomed hopper** across the **north half** of Shaft A (`[-10, -1.65]`) on twin `6.36 m` dark-steel cross-beams anchored to the west and east concrete lips — keeping the entire south drop (`6.0 × 3.5 m`) and `F007`'s southeast landing pad (`[-7.8, +1.9]`) unobstructed:

- **Kept real convex-hull colliders:** all 30 `SimpleDynamicRock` instances keep their exact `ConvexPolygonShape3D` shapes (now explicitly named `"CollisionShape3D"` and given opt-in `PlatonicStudy.finish()` + `EdgeOutline`). A staggered, jittered 3D spawn (`generation_seed = 6087`, `rock_radius = 0.27–0.36 m`) and tall invisible containment walls stop Jolt spawn ejection so all 30 settle cleanly inside the bin (`y = 0.35–1.81 m`, `0` escaped).
- **Non-solid crimson slice frame & real polygons:** in `RockScanner.gd` (`hopper_mode: true`), the solid cyan sheet is replaced by a collider-free crimson-rimmed horizontal scan plane (`y = 0.22–2.62 m`). The old bounding-sphere circle shortcut and world-space `y` bug (which compared `y ≈ -36 m` against `0..3 m`) are replaced by exact local-space **plane–triangle intersection segments + even-odd scanline fill** on a single reused `160 × 136` `ImageTexture`.

![Close-up on the north rim of Floor 6 Shaft A: the double-sided ROCK CROSS-SECTION monitor renders 17 real irregular polygonal rock slices in warm white with crimson outlines (Y 0.58 M, 21% STONE, 79% AIR, 17 HIT) right beside the monochrome-and-crimson RamsStationTemplates ROCK SCANNER deck (SCAN, HOLD, DROP, HEIGHT fader, RESET).](/blog/images/2026-12-18-intensity-from-the-inside/f006-rocks-north-deck.jpg)

- **Rimside console & underside view:** on the open north concrete rim (`z = -3.90 m`), a double-sided upright monitor (readable from both the north deck and across Shaft A from the south route) stands beside a `RamsStationTemplates.build_choice_station` deck (`SCAN`, `HOLD`, `DROP`, smooth `HEIGHT` fader, crimson `RESET`). Looking up from Floor 7 through Shaft A shows the twin steel beams and the 30 stones pressed flat against the clear glass floor overhead.

![Looking upward from Floor 7 through Shaft A at the underside of the bridged glass hopper on Floor 6: twin dark-steel cross-beams span the shaft lip above the A/06 marker, and the warm-white faceted stones rest directly on the clear glass floor with their empty interstitial gaps and the faint crimson scan plane visible above.](/blog/images/2026-12-18-intensity-from-the-inside/f006-rocks-underside.jpg)

---

## 4. `capsule_reliquary` (`F008`, `#121`): A Shrine for What Escapes *Logos*

At the eastern edge of Floor 8 stands `capsule_reliquary` — *"Five, on four through eleven"*: an 8-tier ziggurat of cylinders (`4` through `11` radial segments) topped by a `5`-segment, `5`-ring faceted capsule.

In Greek, *logos* means ratio, count, clean division. On that 8-tier stack, five tiers factor into smaller equal sub-rings: `4 = 2×2`, `6 = 2×3`, `8 = 2×2×2`, `9 = 3×3`, `10 = 2×5`. (`9` is odd yet still splits into three triangles — the divide is truly **prime vs. composite**, not merely odd vs. even.) The remaining three — **`5`, `7`, `11`** — cannot be factored at all. Every mirror fold of a pentagon cuts a **sharp vertex on one side against the middle of a flat face on the opposite side** (never two parallel walls, no center of inversion). Three pentagons leave a `36°` gap on a flat plane (`3 × 108° = 324°`), forcing flat space to fold into 3D curvature; its diagonal gave the Pythagoreans `φ` (`√5`), literally *alogon*. Like Kristeva's **abject**, a prime is not outside order — it is the indivisible remainder inside arithmetic that generates every composite while refusing to be reduced by it.

Yet on Floor 8, `work_only: true` had hidden the tier numbers and `"platonic": "finish"` had bleached the originally black capsule into the exact same beige as the eight tiers.

![Before and after on Floor 8 for capsule_reliquary: top-left shows the old flat beige ziggurat with hidden numbers and bleached capsule; top-right shows the frontal approach through the open flat entrance of the pentagonal shrine; bottom-left shows the close-up of the obsidian 5x5 capsule with bone-white edge tubes and crimson-rimmed prime tier 11 above composite tiers 10 and 9; bottom-right shows the 3/4 view against the open eastern Void sky.](/blog/images/2026-12-18-intensity-from-the-inside/shrine-compare.jpg)

Unlike the star and the rock scanner, the capsule did not want a console deck. It wanted stillness, contrast, and outlines:

- **Pentagonal baldachin (`R = 1.95 m`, `H = 4.05 m`):** five slim dark-steel pillars with bone-white `EdgeOutline`s, shifted `0.75 m` west to `[18, -2.25]` (`1.05 m` inside the `x = 21` slab edge) and turned to `facing = 270`. A `2.29 m` **flat open entrance** welcomes the visitor from Shaft B; a **single rear apex pillar** inlaid with crimson stands behind the capsule pointing east into the Void — architecture built directly from **face ↔ vertex**.
- **Pentagonal dais & oculus:** a low matte-charcoal 5-sided slab with a bone-white perimeter hairline, a single crimson axis line from the midpoint of the front entrance edge to the rear apex pillar, and a flat dedication plate (`FIVE · ON FOUR THROUGH ELEVEN / PRIMES 5 · 7 · 11 — IRREDUCIBLE`). Above, five rafters rise to an open pentagonal oculus (`r = 0.62 m`) holding one shadow-free downward warm-white `SpotLight3D`.
- **Prime vs. composite ziggurat (`4..11`):** every tier rotates to put a flat face and engraved numeral toward the entrance. Composites (`4, 6, 8, 9, 10`) stay warm-white with dark ink outlines; primes (**`5, 7, 11`**) become deep matte charcoal with bone-white outlines and thin crimson top rims.
- **The relic & halo:** on top of tier `11`, a small black crimson-rimmed pentagonal cradle holds the `5×5` faceted capsule in deep obsidian black, wrapped in a batched `980`-triangle **bone-white cylindrical edge-tube outline** (coplanar diagonals skipped) parented directly to the rotating mesh. Behind it on the rear apex pillar hangs an open black pentagon with an inscribed crimson pentagram (`r = 0.98 m`), framing the capsule dome against the sky.

---

## Verification & Current Status

All four updates are strictly opt-in (existing museum and grid-map defaults stay untouched) and all `commons/void/rooms.json` edits were written through `tools/rooms_door.py` (`214 floors, 2721 rows, 0 findings`; `tools/validate_void_rooms.py` reports `0` errors on Floors 6 and 8, leaving only the 8 pre-existing `footprint` errors on other floors):

- **`star_primitive`:** compile ok, headless unit probe `UNIT_OK=true` (byte-identical bare star, `cw_bad = 0`, monochrome/crimson deck, mutation + reset), DNA gate `ok`, live `void.tscn --void-start-floor=8` capture `LIVE_EXIT=0`.
- **`roughrock`:** compile ok, headless unit probe `UNIT_OK=true` (bare `12`-tri mesh intact, `cw_bad = 0`, `stack_err = 0.000000 m`), DNA gate `ok`, live Floor 8 capture `LIVE_EXIT=0` with `3` `XRToolsPickable` `BoxShape3D` crates and `0` warnings.
- **`rock_spawner` + `rock_scanner` + `simple_dynamic_rock`:** `3/3` compile ok, headless physics probe `UNIT_OK=true` (`30/30` `ConvexPolygonShape3D` hulls, `0` escaped, `y = 0.35–1.81 m`, `23%` low slice vs. `0%` top slice, `DROP` seed increment), live Floor 6 capture saved all 4 shots cleanly with `LIVE_OK=true` and `0` script errors (`21% STONE · 79% AIR · 17 HIT` at `Y 0.58 m`; Godot returned exit code `3221225477` during teardown after `LIVE_OK=true` alongside its standard `ObjectDB instances leaked at exit` warning).
- **`capsule_reliquary`:** compile ok, headless probe `UNIT_OK=true` (`8` tiers, `3` prime, `8` outlines, `3` crimson rims, `980` edge-tube tris), live Floor 8 capture `LIVE_EXIT=0`, opera binding `chapter_08_capsule_reliquary` preserved.
- Interactive sliders, buttons, and pickable crates were verified via Godot signals and desktop captures; physical Quest 3 headset grab and walk testing remains to be done in-headset.
