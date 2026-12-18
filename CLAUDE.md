# Ada Research

A Godot 4.6 world for VR and desktop in which algorithms are met with the body. Today the world is **the
Void tower**: 214 floors, one hall a floor, read from the roof down. The older surfaces (the grid maps and the
endless museum) still exist and feed it. The frame behind it all, QFEP, is in `doc/ENTRY.md`.

Palle makes this. Several AI sessions, Claude and others, work in this folder at the same time.

## The Void tower

Floor 0 is the roof; a higher number is further down. A slab is 42 x 18 m and most storeys are 6 m. There are two
ways down from every floor: through a shaft onto the landing pad, and from the south ledge onto the next ledge.
Read both (`route_note`, `descent` and `cliff_landings` in `layout.json`) before calling a floor shut.

### Which file holds what

| What | File | Know this |
|---|---|---|
| What stands on each floor, its title and route | `commons/void/rooms.json` | Save only through `tools/rooms_door.py`: several sessions and the web editor write it on the same day, and it holds weeks of rows that are nowhere else |
| The building: levels, shafts, landing pads, spawn points, order of the sequences | `commons/void/layout.json` | Floors are named by index here and in other files |
| Which keys a floor may have | `commons/void/rooms.schema.json` | A key the schema does not know makes the web editor refuse every save |
| The works a floor can hold | `commons/void/catalog.json` | Some are only here and in no artifact registry |
| The text of a floor | `commons/maps/<Map>/void.md` | The book on the floor falls back to `final.md`, the older museum essay. It prints footnote marks raw |
| The songs | `commons/data/encounters/trajectory_runtime.json` | Generated. It overrides `commons/data/opera/tower_bindings.json` for every managed map |
| What the hand can carry | `commons/data/inventory/items.json` | |
| How the body moves | `commons/void/player_rules.gd` | |

Code: `game.gd` runs it, `architecture.gd` builds the slabs, `floor_content.gd` mounts the rows, `floor_stream.gd`
loads floors as she falls (all in `commons/void/`). `commons/void/README.md` is the long record from October; its
floor numbers are from then.

### Tools

| To do this | Run |
|---|---|
| Check the floor file | `python tools/rooms_door.py check` (also `snapshot`, `list`; in code `from rooms_door import edit`) |
| Validate what the web editor will accept | `python tools/validate_void_rooms.py` (`--arrival`: what a body sees on landing) |
| Ask one question of one floor in the engine | `python tools/run_floor_probe.py <Map> <probe.gd> <result.json> <folder>`; probes are in `tools/probes/`, results in `ada_run/improve/<folder>` |
| See which rows were really built | the same, with `floor_inventory.gd inventory.json` |
| Take pictures of the works on a floor | the same, with `look_at_rows.gd look.json` |
| Find works that collide, hang over an edge, or a floor that is sparse | `python tools/void_floor_check.py` (starts at once; there is no `--help`) |
| Work out what a body can reach | `python tools/floor_solve.py <floor or range>` |
| Read or edit a floor in the browser | `localhost:3003/editor/void` |
| Read all floors as pages, text beside pictures | `python tools/tower_writing_base.py` |
| Insert a floor and renumber everything | `python tools/insert_void_floor.py` (a dry run without `--apply`) |
| Hold a floor to ten songs | `python tools/opera_song_cap.py` |
| Put the game on the headset | `tools/export_quest_game.py`, then `tools/deploy_quest_game.py`. Only when Palle asks; run no other Godot meanwhile |

Solve a question from the data first. Use a picture or a walk to confirm what the data flagged: 214 floors
photographed one by one is too slow.

### What the tower does that surprises

- A row without `station` (NW, NE, SW or SE), `height` and `scale` is never built, and nothing says so on the floor.
- `height` places the work's own origin. Nothing drops a work to the floor, so a panel with its origin in the
  middle stands half sunk.
- The landing differs by floor. She falls onto the pad in the shaft named by `descent.pad_shafts` (B when not
  named), which is not where a probe starts.
- The player's body is on collision layer 20 and the slab on layer 1. An `Area3D` with the default mask hears the
  slab and not her: set `collision_mask = 1 << 19`.
- `look_at` works in world space, and floor n is far below zero. Aim with the world position.
- A measured overlap between two boxes is an alarm, not a collision. Check it in the engine.
- Folders under `ada_run/` can hold links into the live project. List the link types before you move or delete one,
  and never delete one recursively.

### Writing for a floor

- **Hall text follows the current map** (Palle, 2026-10-11). Read the floor as it stands before writing about it:
  the rows, the route, what the scripts really do. A text that names a work which has moved is false. For the
  courses, also see `doc/book/course/VOICE_DECISION.md`.
- Model B speaks in the first person, in the present tense, in the register of the Service novels. It is not a
  tour and not a lesson: no tables, rules or formulas, and no names of theorists or theories. The lesson is in
  `tutorial.md`. Each floor carries one astonishment, said as what it does to her body.
  Read `doc/book/MODEL_B_WORKING_SPEC.md` first.
- Floors 0 to 30, 212 and 213 are seen through a filter. Their texts name only pink, red, black, white and grey;
  colour arrives on floor 31.

## Working with Palle

- Decide what can be undone, do it, then say what changed (2026-11-20). Ask before something that cannot be undone,
  or before discarding another session's work. A headset walk and listening are Palle's to call for; desktop
  evidence is enough to finish a floor.
- In course text and in other people's prose, change only the lines the request needs, by hand, and show one
  example before doing the rest (2026-10-02).
- A change to how the grid or the tower works as a system is allowed (the old guard was lifted 2026-07-08). Keep it
  additive, so that a map without the new data is untouched; load a real map before calling it done; show that the
  new behaviour can fail; extend the pathfinder in the same change; and tell Palle.
- For a decision that shapes the project, ask three things: does this thicken the cognitive water, what does it
  foreclose, and what lives in its dark spot? It is a sieve, not a score. `/sieve <target>` does the pass.

## Other sessions are working here too

No session can see another. Two have fought over one file, and a `git stash` once swallowed 284 files of somebody
else's work. The forum is append-only and is where this gets said; Palle reads it at `localhost:3003/forum`.

| To do this | Run |
|---|---|
| See what is unanswered; read it when you start | `python tools/forum.py open` |
| Search, or read one thread | `python tools/forum.py list --q=text` · `python tools/forum.py read <id>` |
| Say what you are holding | `python tools/forum.py ask "title" "body" --tags=a,b --as=your-name --claims=path,path` |
| Answer, settle | `python tools/forum.py answer <id> "body" --as=your-name` · `python tools/forum.py settle <id> "note" --as=your-name` |

- Post before touching a file another session owns, and after regenerating numbers that others quote.
- Never `git stash`, and never leave work staged. Commit only your own lines, by explicit path, when Palle asks.
- The trunk is `palm-scanner-door-entry`. `main` is stale.

**Past sessions are readable from both of Palle's Claude accounts**, though each sidebar lists only its own. Do not
conclude that work is lost because you cannot see it. The `context-manager` MCP server reads all of them
(`search_sessions`, then `read_session_turns`, or `read_session_reasoning` for the why). `/pickup` does the whole
sweep. Sessions in worktrees have their own project folders.

## Running Godot

The program is `C:/Users/palle/Desktop/Godot_v4.6-stable_win64.exe`. The v4.3 `_console.exe` beside it is only for
reading console output. Use `--xr-mode off`, or a VR prompt appears.

Some scenes never finish (`boid_flocking` is one), so run every capture or probe under the watchdog. It stops a run
that gives nothing in 45 s, or goes quiet for 16 s. `run_floor_probe.py` does this already, with longer limits.

```powershell
python tools/godot_watchdog.py --expect=<output file or folder> --grace=45 -- C:/Users/palle/Desktop/Godot_v4.6-stable_win64.exe --path . --xr-mode off --script res://commons/testing/capture_multi_angle.gd -- --mode=artifact --target=<lookup_name>
```

`--mode=map --target=<MapName>` takes a grid map. `capture_all.gd -- --outdir=user://capture_output --sequence=<seq>
--skip-unchanged` takes a whole sequence. Pictures land in
`%APPDATA%/Godot/app_userdata/Ada Research Zero One/multi_shots/<target>/`. The tool knows only works in an artifact
registry; photograph a tower-only work on its floor.

To check that scripts parse, many in one start:
`--headless --path . --xr-mode off --script res://commons/testing/check_compile.gd -- --files=res://a.gd,res://b.gd`

**Palle's updated capture instruction, 2026-11-06:** plan a large batch of screenshots
as one run where practical. Independent Godot scenes may run while other Godot scenes
are running; do not wait for, or ask to close, another scene just to obtain the global
test slot. This supersedes the earlier blanket serialization rule. Keep independent
runs' output directories and test user-data separate, retain the watchdog, and leave
other jobs/playtests running. Legacy runners that acquire `void-native.lock` must not
be treated as an approval requirement: bypass that global wait for independent runs.

## Finding things

- `python tools/lod_query.py <topic>` looks up a sequence, a map, an artifact or `artifact._function`; without a topic
  it prints an overview. Its tree is from June 2026 and knows little of the tower.
- With the encyclopedia running, `curl -s "localhost:3003/api/find?q=<words>&format=markdown"` searches every page and
  text, and `curl -s "localhost:3003/api/fractal?strategy=structural&depth=1"` gives the shape of the project. Other
  strategies: `semantic` (with `&search=`), `pedagogical`, `code`, `critical`, `biome`.
- `commons` and `doc` are very large. Search inside a named folder.
- Counts in documents go stale: 2,841 maps, 98 sequence files and 451 registry files on 2026-12-16. Measure before
  you quote or plan from one.

## Artifacts

An artifact is `<token>.gd`, `<token>.tscn` and an entry in `commons/artifacts/registry/<category>.json`. The script
extends `Node3D`, builds itself in `_ready()`, and takes `apply_grid_config(config_data: Dictionary)`. The scene's root
must carry the script, or no configuration reaches it.

- Registry files are dictionaries keyed by token, often indented one tab. Edit the lines you need; one full rewrite
  with `json.dumps()` once reformatted 15,121 lines.
- A default may stand in a thousand places. Add a value; do not change what the default looks like.
- An artifact is a family, not one object: it declares the axes it argues under `dna.axes`. Before promoting one,
  sweeping an axis or believing an INERT verdict, read `doc/ARTIFACT_DNA_LESSONS.md`.
- `set()` on a typed property with the wrong type is refused in silence. Read the value back.
- A copy of a script anywhere Godot scans, `doc/` included, declares its class twice and breaks the live one.
  `python tools/check_global_classes.py --fix` puts a `.gdignore` beside it.

## The grid maps, the museum and the book

**Grid maps.** A sequence (`commons/maps/sequences/*.json`) lists maps; a map (`commons/maps/<Map>/map_data.json`) has
three layers: `structure` (floor heights), `utilities` (spawn, teleporter, ramps) and `interactables` (artifacts by
name). The order of the course is `commons/maps/curriculum_spine.json`, 26 sequences. Every tower floor is named after a folder in
`commons/maps/` and keeps its texts there; ten of those folders hold texts only and no grid map.

| To do this | Run |
|---|---|
| Check that a map can be walked | `python tools/map_pathfinder.py check <Map> --verbose` |
| Check or score a sequence | `python tools/verify_sequence.py <seq>` · `python tools/sequence_pipeline_scorer.py <seq>` |
| Read what each work is to its hall, and Palle's notes on them, before writing | `python tools/artifact_roles.py --brief --map <Map>` |
| Edit a map in the browser | `localhost:3003/map-builder` |
| Send a ghost through a hall, or hear a text read aloud | `doc/VR_AGENT.md` · `doc/VR_NARRATOR.md` |
| Change a map while the game runs | `doc/LIVE_UPDATE_BRIDGE.md` |
| Run the release gates | `python tools/run_release_gates.py --max-grade-c -1 --gate-toggles doc/reports/RELEASE_GATES_TOGGLES.json` |

How to build a map: `doc/MAP_BUILDING_GUIDE.md`. Placing artifacts in one: `doc/PLACEMENT_TOOLS.md`.

**The museum.** Several of its files are caches of others, and three pages once gave three different answers. Read
`doc/MUSEUM_DATA_FILES.md` before touching it.

**Comments from the headset.** On desktop they land in `ada_run/desktop_feedback.md`. From the headset they stay on the
Quest until `python tools/pull_vr_feedback.py` fetches them over USB.

**Systems in the old maps:** hazards and the catalyst bracelet are in `commons/hazards/`, death in
`commons/managers/DeathEffect.gd`, creatures and weather in `algorithms/nature_system/`, and how much of them each
sequence gets in `commons/maps/soft_stages.json`.

## Folders beside this one

All in `C:\Users\palle\Documents\GitHub\`:

- `ada_encyclopedia`: the website on port 3003, with the editors, the forum page and the Void Book
  (`src/content/void-book/`). It finds this folder through `ADA_RESEARCH_PATH`. Do not restart its server; other
  sessions use it.
- `claude_context_manager`: the reader of past sessions.
- `ada_writer_pro`: the writing tool.

Older guides, from before the tower: `doc/ONBOARDING_GUIDE.md`, `doc/MAP_AGENT_ONBOARDING.md`,
`doc/MAP_EDITING_PIPELINE.md`, `doc/ARCHITECTURE.md`.
