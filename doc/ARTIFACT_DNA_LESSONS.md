# Artifact DNA: the lessons

Open this before promoting an artifact to a family, sweeping an axis, or believing an INERT verdict.
Moved word for word out of `CLAUDE.md` on 2026-12-16; where a sentence says "this file", it means `CLAUDE.md` as it was.
The counts are from the day each line was written: measure again before quoting one.

## Artifact DNA — an artifact is a FAMILY, not one object

**184 of 2671 artifacts are "promoted": they declare `dna.axes` in the registry and carry
one or two named axes with 3-6 values each. 258 axes are declared.** A new artifact that
ships as a singleton is invisible to the sweep, the gallery and the bite reports.

An axis is the thing the artifact ARGUES, not how it is mounted — `exhibit_furniture.house`
(white_cube · wunderkammer · depot · forensic) or `godel_statement_plaque.outside`
(quotation · margin · breach · omission · habitat). Rules learned the hard way:

- **Visible in a STILL.** The evidence is one PNG per variant, so a rate, duration or decay
  is invisible to it. `info_board` was swept across all five of its duration exports and
  produced six identical tiles — a finished-looking experiment that answered nothing.
- **It must BITE.** Under 3% change in the hottest 5% of pixels is decoration.
- **Defaults are sacred.** These artifacts have up to 1077 live placements.

**DERIVE the declaration, never transcribe it.** `science_screen` shipped a hand-typed block
declaring `none|bezel|hooded|cabinet` against a code enum of `stand|wall|console|rig`. Nothing
failed loudly: the sweep set an invalid value, the artifact fell back to its default, sixteen
identical frames were published, and the critic reported the axis INERT at 0.69%. Every stage
green, and the verdict was a fact about a typo. So the chain runs Scene → Registry for axes,
the opposite direction from the content chain above.

| Tool | Command | Purpose |
|------|---------|---------|
| **Declaration gate** | `python tools/check_dna_declarations.py` | Diffs every declared axis against its code. Exit code = broken count, so it gates. |
| **Derive block** | `python tools/apply_dna_block.py --token=X --axes=a,b` | Writes the registry block FROM the code |
| **Sweep + gallery** | `python tools/build_dna_gallery.py --slug=S --tokens=a,b` | One PNG per variant + manifest; refuses a broken axis |
| **Bite critic** | `python tools/artifact_dna_critic.py --gallery=S` | Does each axis actually change the picture? |
| **Batch compile** | `godot --headless --path . --xr-mode off --script res://commons/testing/check_compile.gd -- --files=res://a.gd,res://b.gd` | Parses N scripts in ONE boot |

### Before you believe an INERT verdict, check the harness

Across nine promotion passes the critic has said INERT far more often about the CAPTURE than
about the design. Every one of these was measured, not guessed:

| symptom | cause | fix |
|---|---|---|
| all N frames identical, `focus ~= frame ~= 0.7%` | declared values are not the code's values | `check_dna_declarations.py` |
| ONE axis flat while another in the same sweep bites | the value was REJECTED on assignment — `set()` on a typed property of the wrong type fails in **silence** | read `<out>/_rejects.json`; the sweep now refuses to publish over it |
| `NO RENDER`, subject 0.00% | `_ready()` is gated and builds nothing standalone | registry `dna.fixture` sets the gate |
| two values `== 0.00%` to the byte | the geometry exists but is OCCLUDED or off-camera | change the fixture, not the axis |
| BIG subject share, TINY closest pair | the artifact's own furniture is IN FRONT of its marks | read the z-stack; **look at the PNG** |
| subject under ~6% of frame | the AABB is inflated by one big or far-flung mesh | `dna.framing`, or a `layers = 0` anchor |
| strong confident bite on a generative artifact | unseeded `randf` — five variants are five objects | seed export + `dna.fixture` pins it |
| axis real in world space, invisible in frame | fit-by-DIAGONAL on a wide flat or thin subject | `dna.framing` below 1.0 |
| `INERT` at 0.00%, or a one-faced subject | the axis is ANAMORPHIC — the camera is standing in the wrong place | `probe_anamorphic.py`; the critic now gates on it |

**THE BITE HEADLINE IS A PEAK, SO A LIVE AXIS HIDES A DEAD ONE.** `tier_terrarium` swept ten
frames as two distinct images and reported *"peak 8.02% — BITES"*: that 8.02% was the `channel`
axis, while every `tier` pair measured exactly 0.0%. Read the per-pair rows in
`sweep_<name>_bite.json`, never the headline alone, whenever a sweep carries two axes.

**AND WHEN AN ARTIFACT AND ITS HARNESS DISAGREE, TEST THE HANDOFF FIRST.** That case was
diagnosed as a fault in the per-variant PNG write and written up in three places before anyone
opened the sheet — which had been *published in the blog post making the opposite claim* and
plainly showed ten identical-in-pairs tiles. A probe had confirmed the artifact responds to
`tier`; nobody asked whether the sweep ever *set* it. It did not: `@export_enum("1".."5") var
tier: String` received an int, because `cabinet_sweep.coerce()` numericises anything that parses
as a number, and **`Object.set()` on a typed property of the wrong type is refused in silence.**
`commons/testing/probe_set_typed.gd` reproduces it in one boot.

**A dead verdict is no longer yours to issue.** Every DNA tile ever published was shot from
ONE standpoint — `capture_config_sweep`'s yaw 0.62, pitch -0.26 — so `INERT` has only ever
meant *"this axis does not change what the camera at 0.62 happened to be facing."* Audited
across the corpus, **five of seven dead verdicts were false.** `artifact_dna_critic.py`
therefore refuses to convict without evidence from elsewhere, and emits three verdicts:
`INERT?` (nobody has looked from another angle — a to-do, and it prints the command),
`ANAMORPHIC` (flat here, alive from another standpoint), `INERT` (flat from all five).
Run `python tools/probe_anamorphic.py --token=X --axis=Y` to clear one; it writes
`doc/reports/anamorphic_<token>.json`, which is what the gate reads.

**PREDICT THE CLOSEST PAIR BEFORE THE CAPTURE, and write it into the registry as
`dna.predicted_degeneracy`** — which two frames will look most alike, the number, and the
arithmetic. It does not have to be right. `operations_gallery` named the wrong pair (second
of six) and was 1.8x low, and still caught a wall that photographed **blank**: its bezel was
built as a solid 24 mm slab enclosing the panel face and every mark the axis drew, so four
values were four photographs of one slab. It compiled, it passed the declaration gate, it
swept four frames, and the critic returned 0.09% with the subject at 70.3% of frame — which
reads exactly like an honest axis diluted by furniture. Predicted 4.18% against measured
0.09% is a factor of 46, and nothing else in the chain was going to object. **A prediction
that agrees with the sweep is worth nothing; one that disagrees is worth the whole pass.**

**THE PREDICTION IS A LOWER BOUND, WHICH IS WHAT MAKES IT A GATE.** Measured over four
predictions that each named a pair and a number, every one UNDER-predicted, by 1.5x
(`grasp_cabinet`), 1.7x (`operations_gallery`), 3.5x (`noise_quarry`) and 6.7x
(`removal_room`) — a Python rasteriser has one light, flat shading and no shadows, AO or
antialiasing, so it cannot see most of what separates two real renders. The factor is not
constant, so the number is not a forecast; it is a floor. **If the sweep comes back BELOW
the prediction, stop and investigate** — `operations_gallery` pre-repair measured 0.09%
against a 4.18% prediction, 0.02x, the only case in the corpus to land under its own
prediction and the only one that was broken.

**Diagnose with numbers, not by squinting.** `subject %` (pixels differing from the corner
background) separates "too small to measure" from "axis does nothing". `random_walk_collection`
moved 174 grey levels across 0.06% of frame — a huge change, invisible. But note which way
that cuts: `reaction_diffusion.inoculation` filled 62% of frame, moved 15 grey levels, and was
written down **in this file** as "genuinely inert" — a fact about the canonical camera. It is
20.32% from above. A big subject and a small number is not proof of a dead axis; it can equally
mean the difference is on a face you are not looking at.

**`commons/testing/probe_aabb_hogs.gd`** ranks an artifact's meshes by world diagonal and
prints the merged AABB; it needs a 0.35 s settle, because two process frames photographs a
half-built artifact and reports an identical mesh count for every value.

### Other things that cost a pass each

- **Godot visibility is hierarchical.** `visible = false` on a node hides every descendant.
  To hide one mesh and keep its children, use `layers = 0` (per-instance, does not propagate,
  leaves mesh and material alone — `material_override` would break a pickup highlight swap).
- **The capture AABB counts `MeshInstance3D` ONLY.** An artifact built from
  `MultiMeshInstance3D` measures as a 1 m box. Add a `layers = 0` anchor sized to the real
  extent — and do not overshoot, which is the same fault in the other direction.
- **Check the .tscn root carries the script.** `GridInteractablesComponent` sets `config_*`
  metadata and calls `apply_grid_config` on the ROOT; a scriptless root with logic on a child
  makes the axis declared but unreachable from any map token.
- **A copy of a script under `doc/` is a second declaration of its class.** Godot scans every
  folder without a `.gdignore`, tracked or not: a review snapshot at
  `doc/reports/interfaces-2026-09-21/radio-console/before/commons__audio__systems__SciFiLoFiSoundscape.gd`
  made the live class "hide a global script class" and the audio indicator fail to load
  (2026-09-28). `doc/` as a whole cannot be ignored — the dashboard overlay reads
  `res://doc/reports/*.json` and an ignored folder leaves the export — so every snapshot
  folder carries its own `.gdignore`, as `doc/book/iterations/` and `doc/space/*/` do.
  `python tools/check_global_classes.py --fix` writes the missing ones.
- **Check the file is tracked.** A promotion once landed 270 lines inside a gitignored addon;
  the declaration would have shipped for code not in the repo, and the gate cannot see it
  because it reads the working tree.
- **One scene, many registry names is the corpus's most common hidden family** — found five
  times (curation_station's three booleans, four grab spheres, the pickup cubes, the synth
  racks, the translation cubes). Identical export counts across sibling tokens is the tell.
  When a shared vocabulary is honest the siblings measure ALIKE, which is itself a check.

**KNOWN GAP, do not mistake it for done:** exactly ONE map (`Artist_Readymades`, six
`request_note` tokens) places any artifact at a non-default value. The families exist in the
source tree and on the test bench; outside that one map nobody has ever met a variant.
