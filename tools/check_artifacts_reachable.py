"""Every artifact a clone's registry declares is in the repository.

WHY THIS EXISTS
---------------
On 2026-09-06 five tracked maps placed artifacts a fresh clone cannot load,
and every instrument in the battery called the tree clean. The root cause was
one glob:

    .gitignore:74   data_*/          # in the Mono/C# block

Unanchored, that matched every artifact folder named `data_something` at any
depth -- and because git will not DESCEND into an excluded directory, the
`!*.gd` / `!*.tscn` re-includes eighty lines further down could not rescue
what was inside one. Three artifacts vanished:

  * commons/hazards/data_tree_walker/            placed in Hazards_Zoo_4
  * algorithms/.../data_locality_caching/        placed in its own map
  * commons/artifacts/data_labor_counter/        placed in CriticalAlgorithms_Bias_Gallery

The third is the shape worth remembering: its .tscn had been force-added at
some point and its .gd had not, so a clone got a scene that loads and a
script that does not exist. Half-landed is worse than absent, because the
scene resolves.

Two more were plainly never added: konigsberg_observation_court
(World_Konigsberg_Bridge) and drag_point_target (Point_One -- the map
FOCUS_VECTOR names as the model for the whole primitives sequence).

Gate B reports `unresolved_scene_files: 0` on all of it, because it asks
os.path.exists(). That is the same class gate H was written for on the tools
side and gate L on the prose side: the difference between `os.path.exists()`
and `git ls-tree`, in a project where several sessions write at once and only
one of them commits. This gate is the third surface -- the artifacts.

THE SCOPE, AND WHY IT IS DRAWN AT HEAD
--------------------------------------
An artifact is IN SCOPE if the registry file declaring it is IN HEAD, read as
it stands in HEAD. The question is exactly:

    booting a fresh clone, is there an artifact its registry declares that
    the clone does not have the files for?

That excludes, on purpose, a session's unlanded work. 56 entries in this tree
live in four registries that are themselves untracked (dream_figures.json and
three others). A clone never reads those entries, so it can never miss their
scenes -- convicting them would be telling somebody to commit half of
somebody else's change. Gate L's first run made exactly that mistake against
ten facade files; the scoping is the lesson, not the incident.

WHY THE CLOSURE, NOT JUST THE SCENE
-----------------------------------
Landing a script that preloads an untracked script only moves the hole. When
this gate's first sweep was repaired, museum_wall_piece.gd turned out to
preload museum_wall_architectural_spans.gd and museum_wall_opening_spans.gd,
neither of which was in git. So the gate follows res:// references out of a
declared scene transitively, and asks the same question of everything it
reaches.

WHAT THIS DOES NOT CHECK
------------------------
Whether an artifact EXISTS. A registry entry naming a scene that is on no
disk anywhere is gate B's `unresolved_scene_files`, and it is reported here
as its own metric rather than folded into the verdict -- one fault, one gate.

Nor whether a tracked file is COMMITTED in its current state. Tracked and
dirty is normal mid-session: a clone gets an older version of the artifact,
which is a different and much smaller loss than getting no file at all. The
same line gates H and L draw, for the same reason.

    python tools/check_artifacts_reachable.py            # human
    python tools/check_artifacts_reachable.py --json     # machine-readable
    python tools/check_artifacts_reachable.py --selftest # the gate still bites

Exit code is the number of unreachable artifact files, so it gates.
"""

import json
import re
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

sys.path.insert(0, str(Path(__file__).resolve().parent))
try:
    import forum_claims
except ImportError:  # the gate must still run if the reader is absent
    forum_claims = None

# The same hold gate N uses: a file touched inside it is somebody's open buffer.
HOLD_HOURS = 24.0

REG_DIR = "commons/artifacts/registry"
MAP_DIR = "commons/maps"

RES_REF = re.compile(r'res://([^"\'\s\)]+)')

# addons/ is gitignored ON PURPOSE -- godot-xr-tools and the rest are vendored
# and installed, not committed, which is why a worktree cannot run Godot at all
# until they are copied in. This gate's first run convicted 143 addon files and
# was right about none of them: a clone is MEANT not to have those, and telling
# somebody to commit an upstream addon is the same false positive gate L made
# against ten facade files. Reported as its own count so the number stays
# visible, never folded into the verdict.
VENDORED = ("addons/",)

# Extensions worth following out of a scene or script. A missing .png is a
# missing picture; a missing .gd is an artifact that does not run.
FOLLOW = (".gd", ".tscn", ".gdshader", ".shader", ".tres", ".res")

# What a row's OWN text may need besides FOLLOW. A shader's `#include` of a
# .gdshaderinc no commit has is the same fault as a script's preload of one:
# on 2026-12-11 pp_shuffle.gdshader read 'landable' while its line 3 included
# the untracked pp_shuffle.gdshaderinc. Only needs_unlanded reads this; the
# walk's verdict is unchanged.
NEEDS = FOLLOW + (".gdshaderinc",)


def head_files():
    """Every path a fresh clone of HEAD would have.

    ls-tree, not ls-files: the index can hold a path HEAD does not, and the
    question this gate asks is about the clone.
    """
    out = subprocess.run(
        ["git", "ls-tree", "-r", "HEAD", "--name-only"],
        cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace"
    )
    if out.returncode != 0:
        return set()
    return {line.strip().replace("\\", "/") for line in out.stdout.splitlines()
            if line.strip()}


def head_blob(rel):
    """The HEAD content of a path, or None."""
    out = subprocess.run(["git", "show", "HEAD:%s" % rel],
                         cwd=ROOT, capture_output=True)
    if out.returncode != 0:
        return None
    return out.stdout.decode("utf-8", errors="replace")


def declared_artifacts(in_head):
    """token -> (registry path, scene path), read from the registries in HEAD.

    Only registries HEAD carries. An untracked registry declares nothing a
    clone can read.
    """
    found = {}
    for rel in sorted(p for p in in_head
                      if p.startswith(REG_DIR + "/") and p.endswith(".json")):
        if rel.endswith(".bak") or ".bak." in rel:
            continue
        blob = head_blob(rel)
        if blob is None:
            continue
        try:
            data = json.loads(blob)
        except (json.JSONDecodeError, ValueError):
            continue
        if not isinstance(data, dict):
            continue
        if isinstance(data.get("artifacts"), dict):
            data = data["artifacts"]
        for token, entry in data.items():
            if not isinstance(entry, dict):
                continue
            scene = entry.get("scene") or entry.get("scene_path")
            if not isinstance(scene, str) or not scene.startswith("res://"):
                continue
            found[token] = (rel, scene[len("res://"):])
    return found


def exact_on_disk(rel, disk):
    """Is this path on disk under EXACTLY this name?

    Path.exists() on Windows is case-insensitive and git is not, so a file
    stored as Foo/bar.gd answers yes to foo/BAR.gd and is then absent from
    git under the name asked for. Gate L's first run convicted ten files that
    way. `disk` is an exact-case set, so this asks the question git asks.
    """
    return rel in disk


def walk(entries, in_head, disk, read, users=None):
    """The verdict, as a pure function of the three inputs.

    entries: token -> (registry, scene path)   -- what a clone's registries say
    in_head: exact-case paths a clone would have
    disk:    exact-case paths this working tree has
    read:    rel -> text, for following res:// references

    Returns (unreachable, absent, vendored, checked). A file is UNREACHABLE
    when this tree has it and the clone does not -- that is the whole fault. A
    file no tree has is ABSENT, which belongs to gate B. A file under a
    VENDORED root is neither: the repository deliberately does not carry it.
    """
    unreachable, absent, vendored = [], [], []
    seen = set()
    queue = []
    origin = {}
    for token, (reg, scene) in sorted(entries.items()):
        queue.append(scene)
        origin.setdefault(scene, (token, reg))

    while queue:
        rel = queue.pop()
        if rel in seen:
            continue
        seen.add(rel)
        token, reg = origin.get(rel, ("?", "?"))
        is_vendored = rel.startswith(VENDORED)
        on_disk = exact_on_disk(rel, disk)
        if not on_disk:
            if not is_vendored:
                absent.append({"token": token, "registry": reg, "path": rel})
            continue
        if rel not in in_head:
            (vendored if is_vendored else unreachable).append(
                {"token": token, "registry": reg, "path": rel})
        # Follow the references either way: a landed scene can point at an
        # unlanded script, and so can an unlanded one.
        text = read(rel)
        if not text:
            continue
        for ref in RES_REF.findall(text):
            dep = ref.strip().rstrip('"\'')
            if not dep or dep.endswith("/") or not dep.endswith(FOLLOW):
                continue
            # "res://commons/artifacts/%s.tscn" is a path BUILT at runtime, not
            # a path. Following it produced 30-odd entries in the absent list
            # naming files that were never meant to exist, and a metric with
            # junk in it stops being read.
            if "%s" in dep or "%d" in dep or "{" in dep:
                continue
            origin.setdefault(dep, (token, reg))
            if users is not None:
                users.setdefault(dep, set()).add(rel)
            queue.append(dep)

    return unreachable, absent, vendored, len(seen)


def disk_paths():
    """Exact-case paths of every file that could be referenced.

    Scanning the whole tree is wasteful; the reference closure only ever
    reaches source under these roots.
    """
    out = set()
    for top in ("commons", "algorithms", "addons", "scenes", "assets"):
        base = ROOT / top
        if not base.is_dir():
            continue
        for p in base.rglob("*"):
            if p.is_file():
                out.add(p.relative_to(ROOT).as_posix())
    return out


def folder_newest(paths):
    """folder -> newest mtime of any file directly in it, for these rows' folders.

    A pass is a folder, not a file. On 2026-10-15/16/17 gate M called a family
    landable three mornings running because each of its new scripts was idle
    past the hold while the tracked script beside them -- the one that loads
    them -- had been written 18h earlier. The per-file clock read a breathing
    pass as abandoned (prop-056).

    Files the ENGINE writes (.uid, .import) are skipped: an editor scan
    touches them, and that is no session's hand on the pass.
    """
    out = {}
    for folder in {str(Path(p).parent).replace("\\", "/") for p in paths}:
        newest = None
        try:
            for f in (ROOT / folder).iterdir():
                if f.is_file() and f.suffix not in (".uid", ".import"):
                    m = f.stat().st_mtime
                    newest = m if newest is None or m > newest else newest
        except OSError:
            continue
        if newest is not None:
            out[folder] = newest
    return out


def reading(unreachable, ignored, mtimes, now, hold_hours=HOLD_HOURS,
            folders=None):
    """Split the convicted rows by what could move them. A READING, not a verdict.

    Three mornings running (2026-09-22..24) a breath re-derived this split by
    hand before it could act: gate M read 145, then 68, then 31, then 34, and
    each time the first half hour went on asking which rows were gitignored on
    purpose (.gitignore:328 '*.tres', a decision put to Palle in 260922-zhdio),
    which were an open buffer, and which were really stranded. Gates L and N
    print that split; this one printed only the total.

    -> {"ignored": [...], "live": [...], "stranded": [...]}, rows carrying
    age_hours. `ignored` wins over age: an ignored file is absent from a clone
    by a rule, whatever its age. The count, the exit code and the verdict do
    not read this -- a number that moves when a file is touched is not a gate.
    """
    out = {"ignored": [], "live": [], "stranded": []}
    hold = hold_hours * 3600.0
    for u in unreachable:
        age = now - mtimes.get(u["path"], now)
        row = dict(u, age_hours=round(age / 3600.0, 1))
        # `folders` (folder -> newest mtime) clocks the row by its PASS: a
        # sibling touched since makes the file as young as the sibling. The
        # file's own age stays on the row so nothing is hidden.
        folder = str(Path(u["path"]).parent).replace("\\", "/")
        if folders and folder in folders and now - folders[folder] < age:
            row["file_age_hours"] = row["age_hours"]
            age = now - folders[folder]
            row["age_hours"] = round(age / 3600.0, 1)
            row["clocked_by"] = "folder"
        if u["path"] in ignored:
            out["ignored"].append(row)
        elif age < hold:
            out["live"].append(row)
        else:
            out["stranded"].append(row)
    return out


def git_ignored(paths):
    """The subset of `paths` .gitignore excludes.

    Fed as BYTES. A trailing \\r makes check-ignore answer 'nothing ignored':
    it hid this whole population on 09-22 (a file list a Windows writer made),
    and on 09-24 it hid it again from the first draft of this function, which
    passed a str with text=True -- Windows text-mode stdin writes every \\n as
    \\r\\n. The live run read '0 gitignored' against `git check-ignore -v`
    naming .gitignore:328 for all 31."""
    if not paths:
        return set()
    out = subprocess.run(["git", "check-ignore", "--stdin"], cwd=ROOT,
                         input=("\n".join(paths) + "\n").encode("utf-8"),
                         capture_output=True)
    text = out.stdout.decode("utf-8", errors="replace")
    return {line.strip() for line in text.splitlines() if line.strip()}


def dirty_tracked():
    """Tracked files with uncommitted edits (working tree or index vs HEAD).

    The third cause of the landable over-promise (prop-056): on 2026-10-19
    16 of 25 'landable' rows sat in a folder whose TRACKED script -- the one
    that loads them -- carried an uncommitted hunk. Untracked files there are
    that hunk's other half; landing them alone greens this gate over a pass
    nobody committed. Seen 10-18 (seed_replay), 10-19 (three folders)."""
    out = subprocess.run(["git", "diff", "--name-only", "HEAD"], cwd=ROOT,
                         capture_output=True)
    text = out.stdout.decode("utf-8", errors="replace")
    return {line.strip() for line in text.splitlines() if line.strip()}


def beside_dirty(rows, dirty):
    """Mark each row whose folder holds a dirty tracked file: beside_dirty=[names].

    Pure, so the selftest feeds it. Marks, never drops: the row stays where
    reading() put it; only the landable count reads the mark."""
    by_folder = {}
    for rel in dirty:
        by_folder.setdefault(str(Path(rel).parent).replace("\\", "/"), []
                             ).append(Path(rel).name)
    for r in rows:
        names = by_folder.get(str(Path(r["path"]).parent).replace("\\", "/"))
        if names:
            r["beside_dirty"] = sorted(names)
    return rows


def wanted_by_dirty(rows, dirty, read):
    """Mark each row that a dirty tracked file ANYWHERE res://-references:
    wanted_by_dirty=[paths].

    The sixth shape of the landable over-promise. On 2026-11-17 gate M read
    'landable 1' = commons/rd_grammar/gray_scott_step.gd, untracked, 25h idle,
    nothing beside it dirty. But the working-tree edit to the TRACKED
    commons/graph_grammar/operations/rd_displace_op.gd -- another folder --
    preloads it: the two are one uncommitted refactor (forum 261117-pqktu).
    beside_dirty looks only in the row's own folder. Pure (`read` injected),
    so the selftest feeds it; marks, never drops."""
    texts = {rel: read(rel) or "" for rel in dirty}
    for r in rows:
        needle = re.compile(re.escape("res://" + r["path"]) + r"(?![\w./-])")
        users = sorted(rel for rel, text in texts.items()
                       if rel != r["path"] and needle.search(text))
        if users:
            r["wanted_by_dirty"] = users
    return rows


def unborn(rows, in_head):
    """Mark each row whose folder holds NO file in HEAD: unborn=True.

    The fourth shape of the landable over-promise (prop-056, clause 3). A
    file left beside a landed sibling is stranded work; a folder no commit
    has ever touched is a system being born. Every such folder the breaths
    met -- biome_ladder (29 rows, 10-15), commons/void, commons/book,
    shadow_game and museum_runner (14 of 17 'landable' on 10-20) -- belonged
    to a live session that had not claimed it, and an agent cannot know its
    owner from the tree. The folder itself, not an ancestor: a new sub-folder
    under a tracked one is still unborn. Pure, so the selftest feeds it;
    marks, never drops -- only the landable count reads the mark."""
    folders = {str(Path(p).parent).replace("\\", "/") for p in in_head}
    for r in rows:
        if str(Path(r["path"]).parent).replace("\\", "/") not in folders:
            r["unborn"] = True
    return rows


def needs_unlanded(rows, in_head, read):
    """Mark each row whose OWN res:// references reach a file a clone lacks:
    needs_unlanded=[paths].

    The fifth shape of the landable over-promise. From 2026-11-04 to 11-15
    gate M read 'landable 1' every morning, and the row was
    commons/scenes/em/em_void_copy.gd, whose line 3 preloads
    res://commons/void/museum_copy_capture.gd -- also untracked (forum
    261104-n6ipo). Landing it alone hands a clone a script that does not
    parse. A vendored dependency does not count: no commit could land it.
    Pure (`read` is injected), so the selftest feeds it; marks, never drops."""
    for r in rows:
        missing = []
        for ref in RES_REF.findall(read(r["path"]) or ""):
            dep = ref.strip().rstrip('"\'')
            if (not dep or dep.endswith("/") or not dep.endswith(NEEDS)
                    or "%s" in dep or "%d" in dep or "{" in dep
                    or dep.startswith(VENDORED) or dep == r["path"]):
                continue
            if dep not in in_head and dep not in missing:
                missing.append(dep)
        if missing:
            r["needs_unlanded"] = sorted(missing)
    return rows


def only_unlanded_loaders(rows, users, in_head, free):
    """Mark each row that only files a clone lacks load, none of them
    landable: only_unlanded_loaders=[paths].

    The seventh shape of the landable over-promise. On 2026-12-11 gate M read
    'landable 4', all four of them shaders: skiff_wave_surface.gdshader and
    skiff_bubble.gdshader, loaded only by wavefunction_steering_skiff.gd and
    skiff_bubble_caster.gd (untracked; the first is wanted by the uncommitted
    UnitCircle.gd), and the two pp_shuffle shaders, loaded only by the
    untracked specimen_deck.gd. The first six marks ask what a row NEEDS or
    what sits BESIDE it; none asks who would ever load it. A leaf whose every
    loader is itself unlanded and held gives a clone nothing when landed
    alone -- the count drops, the artifact still does not build.

    users: path -> paths that res://-reference it (walk fills it).
    free:  paths with no mark so far. A row with a loader in HEAD is half of
    a landed thing and stays landable; so does a row whose loader is itself
    free (the two land together); so does a row nothing loads (a registry's
    own scene). Run to a fixed point by the caller's loop below: marking a
    loader can hold its leaf. Pure, so the selftest feeds it; marks, never
    drops."""
    free = set(free)
    changed = True
    while changed:
        changed = False
        for r in rows:
            if r["path"] not in free:
                continue
            loaders = sorted(u for u in users.get(r["path"], ()) if u != r["path"])
            if not loaders:
                continue
            if any(u in in_head or u in free for u in loaders):
                continue
            r["only_unlanded_loaders"] = loaders
            free.discard(r["path"])
            changed = True
    return rows


def read_file(rel):
    try:
        return (ROOT / rel).read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def placed_tokens():
    """token -> maps placing it, from the map_data.json a clone would read."""
    placed = {}
    for md in (ROOT / MAP_DIR).glob("*/map_data.json"):
        try:
            data = json.loads(md.read_text(encoding="utf-8", errors="replace"))
        except (OSError, json.JSONDecodeError, ValueError):
            continue
        layers = data.get("layers", data)
        rows = layers.get("interactables") if isinstance(layers, dict) else None
        if not isinstance(rows, list):
            continue
        for row in rows:
            if not isinstance(row, list):
                continue
            for cell in row:
                if not isinstance(cell, str) or not cell.strip():
                    continue
                tok = cell.split(":")[0].split("#")[0].strip()
                if tok and tok not in (" ", "-"):
                    placed.setdefault(tok, set()).add(md.parent.name)
    return placed


def selftest():
    """The gate reads zero on a good day, which is indistinguishable from one
    that stopped checking. Each fixture trips one rule deliberately, and two
    of them are the false positives this class has already produced once.
    """
    files = {
        "r/a.tscn": 'res://r/a.gd',
        "r/a.gd": 'const X = preload("res://r/dep.gd")',
        "r/dep.gd": "",
        "r/ok.tscn": 'res://r/ok.gd',
        "r/ok.gd": "",
        "r/Cased.gd": "",
        "r/vend.tscn": 'res://addons/kit/thing.gd',
        "addons/kit/thing.gd": "",
    }
    read = lambda rel: files.get(rel, "")
    disk = set(files)
    cases = []

    # 1. The plain fault: declared, on disk, not in HEAD.
    ur, ab, ve, _ = walk({"a": ("reg.json", "r/a.tscn")},
                         in_head={"reg.json"}, disk=disk, read=read)
    #    All three of the closure are unreachable, not just the scene named.
    cases.append(("catches an unlanded scene and all it reaches",
                  sorted(u["path"] for u in ur) == ["r/a.gd", "r/a.tscn", "r/dep.gd"]
                  and ab == []))

    # 2. The closure: the scene landed, the script it preloads did not.
    ur, _, _, _ = walk({"a": ("reg.json", "r/a.tscn")},
                       in_head={"reg.json", "r/a.tscn", "r/a.gd"}, disk=disk, read=read)
    cases.append(("follows res:// into an unlanded dependency",
                  [u["path"] for u in ur] == ["r/dep.gd"]))

    # 3. Everything landed reads clean.
    ur, ab, _, _ = walk({"ok": ("reg.json", "r/ok.tscn")},
                        in_head={"reg.json", "r/ok.tscn", "r/ok.gd"}, disk=disk, read=read)
    cases.append(("stays quiet when the artifact is whole", ur == [] and ab == []))

    # 4. Scoping -- an entry only an untracked registry declares is not this
    #    gate's business. declared_artifacts() enforces it by reading HEAD, so
    #    the fixture is the empty entry set that produces.
    ur, _, _, _ = walk({}, in_head=set(), disk=disk, read=read)
    cases.append(("ignores artifacts no clone registry declares", ur == []))

    # 5. Case folding. On Windows Path.exists() says yes to r/cased.gd; git
    #    says no. The gate must read the disk case-sensitively, or it convicts
    #    files that are committed -- gate L did this to ten of them.
    ur, ab, _, _ = walk({"c": ("reg.json", "r/cased.gd")},
                        in_head={"reg.json", "r/Cased.gd"}, disk=disk, read=read)
    cases.append(("does not convict on a case-folded name",
                  [a["path"] for a in ab] == ["r/cased.gd"] and ur == []))

    # 6. A file no tree has is ABSENT, not unreachable -- gate B's fault.
    ur, ab, _, _ = walk({"g": ("reg.json", "r/ghost.tscn")},
                        in_head={"reg.json"}, disk=disk, read=read)
    cases.append(("calls a file nobody has absent, not unreachable",
                  ur == [] and [a["path"] for a in ab] == ["r/ghost.tscn"]))

    # 7. The vendored root. This gate's own first run convicted 143 addon
    #    files, every one of them correctly absent from the repository by
    #    project decision. It must count them and convict none.
    ur, ab, ve, _ = walk({"v": ("reg.json", "r/vend.tscn")},
                         in_head={"reg.json", "r/vend.tscn"}, disk=disk, read=read)
    cases.append(("counts a vendored addon file without convicting it",
                  ur == [] and ab == []
                  and [v["path"] for v in ve] == ["addons/kit/thing.gd"]))

    # 8. The reading. Ignored beats age; the 24 h hold splits live from
    #    stranded; and it is a reading -- the unreachable list it was handed
    #    is not shortened by it.
    now = 1_000_000.0
    rows = [{"token": "t", "registry": "r", "path": p}
            for p in ("m/old.tres", "m/old.gd", "m/new.gd")]
    split = reading(rows, ignored={"m/old.tres"},
                    mtimes={"m/old.tres": now - 90 * 3600,
                            "m/old.gd": now - 30 * 3600,
                            "m/new.gd": now - 2 * 3600}, now=now)
    cases.append(("reads ignored / live / stranded without dropping a row",
                  [r["path"] for r in split["ignored"]] == ["m/old.tres"]
                  and [r["path"] for r in split["stranded"]] == ["m/old.gd"]
                  and [r["path"] for r in split["live"]] == ["m/new.gd"]
                  and len(rows) == 3))

    # 9. The folder clock (prop-056). m/old.gd is 30h idle but a sibling in
    #    m/ was written 2h ago: it is a breathing pass, live, not landable --
    #    and its own 30h stays on the row. A folder older than the file never
    #    ages it. Without `folders` the split is case 8's, unchanged.
    split = reading(rows, ignored={"m/old.tres"},
                    mtimes={"m/old.tres": now - 90 * 3600,
                            "m/old.gd": now - 30 * 3600,
                            "m/new.gd": now - 2 * 3600}, now=now,
                    folders={"m": now - 2 * 3600})
    old = [r for r in split["live"] if r["path"] == "m/old.gd"]
    cases.append(("clocks a row by its folder's newest file",
                  [r["path"] for r in split["stranded"]] == []
                  and len(old) == 1 and old[0].get("file_age_hours") == 30.0
                  and old[0]["age_hours"] == 2.0
                  and [r["path"] for r in split["ignored"]] == ["m/old.tres"]))
    split = reading(rows, ignored=set(), mtimes={"m/old.gd": now - 30 * 3600},
                    now=now, folders={"m": now - 50 * 3600})
    cases.append(("an older folder never ages a younger file",
                  all("file_age_hours" not in r for v in split.values() for r in v)))

    # 10. The dirty sibling (prop-056, third cause). m/old.gd is untracked and
    #     stranded, but m/loader.gd is tracked and carries an uncommitted hunk:
    #     marked, not dropped. A dirty file in another folder marks nothing.
    rows = [{"token": "t", "registry": "r", "path": p} for p in ("m/old.gd", "n/lone.gd")]
    beside_dirty(rows, {"m/loader.gd", "z/elsewhere.gd"})
    cases.append(("marks a row beside an uncommitted tracked file",
                  rows[0].get("beside_dirty") == ["loader.gd"]
                  and "beside_dirty" not in rows[1] and len(rows) == 2))

    # 11. The unborn folder (prop-056, clause 3). m/ has a file in HEAD, so
    #     m/old.gd is a file left beside a landed one; n/ has none, so n/lone.gd
    #     is a system being born; n/sub/ has none either, though its parent
    #     folder does. Marked, not dropped.
    rows = [{"token": "t", "registry": "r", "path": p}
            for p in ("m/old.gd", "n/lone.gd", "m/sub/deep.gd")]
    unborn(rows, {"reg.json", "m/loader.gd", "r/ok.gd"})
    cases.append(("marks a row in a folder no commit has touched",
                  "unborn" not in rows[0] and rows[1].get("unborn") is True
                  and rows[2].get("unborn") is True and len(rows) == 3))

    # 12. The unlanded dependency. m/copy.gd preloads m2/capture.gd, which no
    #     commit has: landing m/copy.gd alone breaks a clone, so it is marked.
    #     m/whole.gd preloads only a landed file and a vendored one: unmarked.
    srcs = {"m/copy.gd": 'const C = preload("res://m2/capture.gd")',
            "m/whole.gd": 'const A = preload("res://r/ok.gd")\n'
                          'const K = preload("res://addons/kit/thing.gd")'}
    rows = [{"token": "t", "registry": "r", "path": p} for p in sorted(srcs)]
    needs_unlanded(rows, {"reg.json", "r/ok.gd"}, lambda rel: srcs.get(rel, ""))
    cases.append(("marks a row that preloads an unlanded file",
                  rows[0].get("needs_unlanded") == ["m2/capture.gd"]
                  and "needs_unlanded" not in rows[1] and len(rows) == 2))

    # 13. The dependent in another folder (2026-11-17). q/step.gd is untracked
    #     and nothing beside it is dirty, but tracked p/op.gd carries an
    #     uncommitted hunk that preloads it: marked. q/stepper.gd shares the
    #     prefix and is not referenced: unmarked. A clean file's reference
    #     (not in `dirty`) marks nothing.
    srcs = {"p/op.gd": 'const S := preload("res://q/step.gd")',
            "c/clean.gd": 'const T := preload("res://q/stepper.gd")'}
    rows = [{"token": "t", "registry": "r", "path": p}
            for p in ("q/step.gd", "q/stepper.gd")]
    wanted_by_dirty(rows, {"p/op.gd"}, lambda rel: srcs.get(rel, ""))
    cases.append(("marks a row an uncommitted edit elsewhere loads",
                  rows[0].get("wanted_by_dirty") == ["p/op.gd"]
                  and "wanted_by_dirty" not in rows[1] and len(rows) == 2))

    # 14. The shader include (2026-12-11). s/fx.gdshader includes an .inc no
    #     commit has: marked. s/ok.gdshader includes a landed one: unmarked.
    srcs = {"s/fx.gdshader": '#include "res://s/fx.gdshaderinc"',
            "s/ok.gdshader": '#include "res://r/ok.gdshaderinc"'}
    rows = [{"token": "t", "registry": "r", "path": p} for p in sorted(srcs)]
    needs_unlanded(rows, {"r/ok.gdshaderinc"}, lambda rel: srcs.get(rel, ""))
    cases.append(("marks a shader that includes an unlanded file",
                  rows[0].get("needs_unlanded") == ["s/fx.gdshaderinc"]
                  and "needs_unlanded" not in rows[1] and len(rows) == 2))

    # 15. The leaf of an unlanded loader (2026-12-11). m/leaf.gdshader is
    #     loaded only by m/held.gd, untracked and not free: marked. m/half.gd
    #     has a loader in HEAD: unmarked. m/pair.gd is loaded by m/mate.gd,
    #     itself free: the two land together, unmarked. m/scene.tscn nothing
    #     loads (a registry entry): unmarked. m/deep.gdshader hangs under
    #     m/leaf.gdshader's fate only through the fixed point: its one loader
    #     m/mid.gd is free until m/mid.gd's own loader is seen to be held.
    rows = [{"token": "t", "registry": "r", "path": p}
            for p in ("m/leaf.gdshader", "m/half.gd", "m/pair.gd", "m/mate.gd",
                      "m/scene.tscn", "m/mid.gd", "m/deep.gdshader")]
    only_unlanded_loaders(
        rows,
        {"m/leaf.gdshader": {"m/held.gd"}, "m/half.gd": {"r/ok.gd"},
         "m/pair.gd": {"m/mate.gd"}, "m/mid.gd": {"m/held.gd"},
         "m/deep.gdshader": {"m/mid.gd"}},
        {"reg.json", "r/ok.gd"},
        {r["path"] for r in rows})
    by = {r["path"]: r for r in rows}
    cases.append(("marks a row only unlanded files load",
                  by["m/leaf.gdshader"].get("only_unlanded_loaders") == ["m/held.gd"]
                  and by["m/mid.gd"].get("only_unlanded_loaders") == ["m/held.gd"]
                  and by["m/deep.gdshader"].get("only_unlanded_loaders") == ["m/mid.gd"]
                  and all("only_unlanded_loaders" not in by[p]
                          for p in ("m/half.gd", "m/pair.gd", "m/mate.gd",
                                    "m/scene.tscn"))
                  and len(rows) == 7))

    bad =[name for name, ok in cases if not ok]
    for name, ok in cases:
        print("  %-52s %s" % (name, "ok" if ok else "FAIL"))
    print("selftest: %d/%d" % (len(cases) - len(bad), len(cases)))
    return 1 if bad else 0


def main():
    if "--selftest" in sys.argv:
        return selftest()

    in_head = head_files()
    disk = disk_paths()
    entries = declared_artifacts(in_head)
    users = {}
    unreachable, absent, vendored, checked = walk(entries, in_head, disk, read_file,
                                                  users)

    # Not this gate's verdict: a token a map places that no registry in HEAD
    # declares. That is gate G's business (check_map_tokens reads the working
    # tree). Printed because a clone hits it as a missing object in a room
    # somebody walks, and nothing else in the battery asks it of HEAD.
    placed = placed_tokens()
    unreachable_rooms = sorted({
        room
        for u in unreachable
        for room in placed.get(u["token"], ())
    })

    paths = [u["path"] for u in unreachable]
    mtimes = {}
    for rel in paths:
        try:
            mtimes[rel] = (ROOT / rel).stat().st_mtime
        except OSError:
            pass
    split = reading(unreachable, git_ignored(paths), mtimes, time.time(),
                    folders=folder_newest(paths))
    claimed = {}
    if forum_claims is not None and paths:
        try:
            hits = forum_claims.attribute(paths, forum_claims.claims(forum_claims.load()))
            claimed = {p: forum_claims.who(f) for p, f in hits.items() if f}
        except Exception:  # a broken forum store must not break the gate
            claimed = {}
    for rows in split.values():
        for r in rows:
            if r["path"] in claimed:
                r["claimed_by"] = claimed[r["path"]]
    dirty = dirty_tracked() if paths else set()
    beside_dirty(split["stranded"], dirty)
    wanted_by_dirty(split["stranded"], dirty, read_file)
    unborn(split["stranded"], in_head)
    needs_unlanded(split["stranded"], in_head, read_file)
    unclaimed = [r for r in split["stranded"] if "claimed_by" not in r]
    landed_beside = [r for r in unclaimed if "beside_dirty" not in r]
    born = [r for r in landed_beside if "unborn" not in r]
    whole = [r for r in born if "needs_unlanded" not in r]
    wanted = [r for r in whole if "wanted_by_dirty" not in r]
    only_unlanded_loaders(split["stranded"], users, in_head,
                          {r["path"] for r in wanted})
    free = [r for r in wanted if "only_unlanded_loaders" not in r]
    floor = ("%d gitignored on purpose (a rule decides them, not a commit), "
             "%d touched within %dh (somebody's open buffer), %d stranded "
             "(%d of them claimed in the forum, %d more beside an uncommitted "
             "tracked file, %d more in a folder no commit has touched -- a "
             "system being born, %d more loading a file no commit has, "
             "%d more wanted by an uncommitted edit in another folder, "
             "%d more loaded only by files no commit has). "
             "Landable by an agent today: %d."
             % (len(split["ignored"]), len(split["live"]), int(HOLD_HOURS),
                len(split["stranded"]), len(split["stranded"]) - len(unclaimed),
                len(unclaimed) - len(landed_beside),
                len(landed_beside) - len(born), len(born) - len(whole),
                len(whole) - len(wanted), len(wanted) - len(free), len(free)))

    report = {
        "registries_in_head": sum(1 for p in in_head
                                  if p.startswith(REG_DIR + "/") and p.endswith(".json")),
        "artifacts_declared": len(entries),
        "files_checked": checked,
        "unreachable_from_a_clone": len(unreachable),
        "absent_from_every_tree": len(absent),
        "vendored_not_in_repo": len(vendored),
        "rooms_affected": len(unreachable_rooms),
        "ignored_on_purpose": len(split["ignored"]),
        "live_under_hold": len(split["live"]),
        "stranded": len(split["stranded"]),
        "claimed_in_the_forum": len(claimed),
        "beside_uncommitted_tracked": len(unclaimed) - len(landed_beside),
        "unborn_folder": len(landed_beside) - len(born),
        "needs_unlanded": len(born) - len(whole),
        "wanted_by_dirty": len(whole) - len(wanted),
        "only_unlanded_loaders": len(wanted) - len(free),
        "landable_today": len(free),
        "floor_reading": floor,
        "split": split,
        "unreachable": unreachable,
        "absent": absent,
        "rooms": unreachable_rooms,
    }

    if "--json" in sys.argv:
        print(json.dumps(report, indent=1))
    else:
        print("artifacts declared by a registry in HEAD : %d" % report["artifacts_declared"])
        print("files reached through them               : %d" % report["files_checked"])
        print("UNREACHABLE FROM A CLONE                 : %d" % report["unreachable_from_a_clone"])
        for kind in ("stranded", "live", "ignored"):
            for u in split[kind]:
                print("   %-34s %-8s %6.1fh%s%s%s %s%s%s" % (
                    u["token"], kind, u["age_hours"],
                    "f" if u.get("clocked_by") == "folder" else " ",
                    "d" if u.get("beside_dirty") else " ",
                    "u" if u.get("unborn") else " ", u["path"],
                    ("   <- " + u["claimed_by"]) if u.get("claimed_by") else "",
                    ("   beside uncommitted " + ", ".join(u["beside_dirty"][:3])
                     + (" +%d" % (len(u["beside_dirty"]) - 3)
                        if len(u["beside_dirty"]) > 3 else ""))
                    if u.get("beside_dirty") else "")
                    + (("   wanted by uncommitted " + ", ".join(u["wanted_by_dirty"][:3]))
                       if u.get("wanted_by_dirty") else ""))
        print("  reading: %s" % floor)
        print("absent from every tree (gate B's)        : %d" % report["absent_from_every_tree"])
        for a in absent:
            print("   %-34s %s" % (a["token"], a["path"]))
        print("vendored, not in the repo by decision     : %d" % report["vendored_not_in_repo"])
        if unreachable_rooms:
            print("rooms a clone cannot build             : %s" % ", ".join(unreachable_rooms))

    return len(unreachable)


if __name__ == "__main__":
    sys.exit(main())
