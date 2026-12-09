# RC2 release review · 9 December 2026

**Hold release.** This is a working-tree rehearsal against HEAD `d814900b6`. No RC2 Windows pack was present. A release commit and a fresh-clone build are still outstanding. No room edits, staging, commit, push or headset installation were made in this review.

## F206 · Four Stations

Passed in the installed desktop tower using the player camera and player controls. The 911-frame take lasts 30.37 seconds at 30 fps. The same 676 samples produced all three readings. SE was observed for 4.85 seconds at the time check. The walk spent 4.10 seconds outside all four views.

| What the player changed | Stations flagging the walk | Count |
|---|---|---|
| Each station saw its own part and applied its own rule | NE, SE | 2 |
| RECORD shared the whole walk. NW now measured 1.02 m off the line | NW, NE, SE | 3 |
| RULE applied the speed test to the same walk everywhere | NW, NE, SW, SE | 4 |

Local film and observations are in `ada_run/rc2-checks/finale/`. To repeat, run `python tools/presentation/film_desktop_take.py tools/presentation/takes/four-stations.json` and compare the Local, Same evidence and Consensus beats.

## Save continuity and recovery

**83/83 checks passed across the two desktop rehearsals.** The old direct-load test started both profiles at F000. Continue now opens the last checkpoint at the regular floor spawn. New Game sets the bookmark to F000 while retaining tools and photographs. Choose Floor also sets it. RC1 held no floor record, so the upgrade test explicitly selected F004 once, quit, then clicked Continue on the next launch. Trial and direct capture launches do not opt into saving.

| Check | Blank → source | RC1 → source |
|---|---|---|
| Strike crate, walk out, capture journal entry | Pass | Pass |
| F004 equip and stow | Free spray from the shelf | Trace bead via the legacy inventory API |
| Restart with empty hand and tool available, re-equip | Pass | Pass |
| Same profile, unchanged photo and metadata hashes | Pass | Pass |
| Click Continue after saving F004 | F004 | F004 after one Choose Floor visit |
| Miss the landing and recover on F005 | 85% charge | 85% charge |
| Deplete, enter recovery and regain footing on F005 with tool | 100% | 100% |

Six isolated Godot 4.6 processes tested the RC1 pack and working tree. New Game and Continue used desktop mouse events on the menu scene. The upgrade probe selected the first sequence and emitted the floor button signal. The crate and journal use their APIs, the exit uses W, and the fall starts by positioning the player off the slab. This does not cover the full staged boot, an uninterrupted descent, headset controls or natural camera targeting. There were no script errors. Jolt solver-bias warnings and ObjectDB exit warnings remain.

Local receipts under `ada_run/rc2-checks/` are `continuity-wecd8_ef` (43 blank checks), `continuity-tdy0ldq0` (40 upgrade checks), and `bookmark-h1zxrtw0` (subsequent menu check after hiding Endless Museum). The last check covered missing, malformed, incompatible and unknown bookmarks, menu return and the two public layouts. The legacy museum button remains developer-only with its public click layer disabled.

RC1 Windows pack SHA-256 `cd93cd168032789695c22015c5f5a1a691cb4619dcc8e40830699ffd7fe49d14`.

Run these checks against the unpacked candidate before sign-off. Retain the RC1 PCK. Use `--rc1` if it has moved. The continuity command exits nonzero on any failed assertion.

```powershell
python tools/verify_windows_release_boot.py
python tools/rc2_continuity.py --candidate "build/release/AdaResearch-1.0.0-rc2-Windows/AdaResearch.pck"
```

## Gates and teaching material

The strict suite in `ada_run/rc2-checks/audit/gates-after.md` passed 12 of 15. F produced no verdict in that run. The independent F retry passed all three museums at z=142.06 against a 142.00 target in 76.35 seconds, with two stalls and three unlearned cells. See `ada_run/rc2-checks/audit/gate-f-retry.json`. This gives 13 passes across the two runs. M and N failed clone reachability. N counted 536 missing tools across the repository. H passed its narrower check of the gate runner's own dependencies.

* **A** The grid sequence still declares Trans_Carousel. Its restored map passed 8/8 validation checks. The seven stacks and ring are a separate layout from the F017 ride. The grid was not playtested.
* **I** 138 held, zero lost and six ungrounded. **J** 87 held, zero lost and six found elsewhere. **K** zero echoes or dishonest closures across 723 token lines. No thresholds were changed.
* **Course** The syllabus now names prerequisites, carried scripts and generated files, including the F028 → F029 pattern. All 79 links resolved locally. The eight Track A lesson checks passed 49/49 with XR disabled. This establishes script behaviour only. A student walkthrough remains separate.

## Review order for a release commit

1. [Release files](release-files.csv) lists 47 paths with group, Git state and SHA-256. Review the six branding originals with the presets, project, export plugin, staged runtime, payload rules and Windows smoke test. Keep generated imports, local credentials, signing keys, builds, saves and captures out. Review menu changes with their owner. Separate the course, book, grid and QA changes from packaging.
2. [Gate M](gate-m.csv) lists all 129 paths the HEAD registries can reach locally but a clone lacks, followed by 100 separately classified absent paths. Each row has an example token, registry and review flags. The extra path since the 128-file baseline was `commons/audio/signal_garden/mixer.gd` via `spine_portal`. Review the 31 ignored materials individually, obtain owner sign-off on 53 recently edited files and resolve the dependencies and claims on 45 stranded files. The audit marked **zero** safe for independent landing. Do not blanket-add ignored files. The gate separately excludes 122 vendored references.
3. [Runtime and probe references](probe-and-runtime-dependencies.csv) identifies 25 additional review paths absent from HEAD by scanning literal references from release files and the tower entry points, following newly discovered untracked dependencies. Some overlap Gate M. Check vendored XR setup separately. This list cannot resolve dynamic paths or guarantee a complete export. In particular, include the journal, the take runner's body script and its shader dependencies when reviewing the probes.
4. Freeze the shared floor data with its owner before regenerating the route for release. The regenerated walk contains 206 records. 202 occupancy hashes differed, so the generator used footprint estimates there. Re-measure those floors before treating the paths as physically verified. Keep the existing independent changes in `commons/void/rooms.json` outside this review.
5. After approval, review each named diff against its fingerprint and commit coherent groups. Re-run the HEAD checks against the proposed commit. From a separate clean checkout with the required third-party dependencies and Godot 4.6 templates, import assets, run `python tools/run_release_gates.py --require-all-gates-enabled`, export with `python tools/export_release_builds.py`, then repeat boot, continuity and finale checks. Compare the release receipt and packaged resources before publishing.
