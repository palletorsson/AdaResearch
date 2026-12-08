"""Writes formal/AdaKnowledgeTree.lean from the hall tutorials as they are printed today.

    python formal/build_knowledge_tree.py                    write the Lean file and print the counts
    python formal/build_knowledge_tree.py --track=<Map|n>    also print what one hall needs first
    lean formal/AdaKnowledgeTree.lean                        the kernel checks every statement in it

The reading (Palle, 2026-12-08): Ada Research as a dependent knowledge tree. A thing must be introduced and
placed before it is used. A world that runs at all already uses things nothing in it introduced; those are
named here as GIVENS, each with its kind, and Lean is asked whether the tree closes over exactly them.

What is read
  commons/void/rooms.json                 the 214 halls in tower order, and the works placed on each floor
  commons/maps/<Map>/tutorial.md          every `<!-- student-code:NAME -->` block; every sentence
                                          "Carried unchanged from [Hall](../Hall/tutorial.md): `a.gd`, `b.gd`";
                                          every study folder doc/book/studies/<slug>/ the text names
  doc/book/course/*shared-code.md         files handed to a hall whose text links the page
  doc/book/course/UNIVERSITY_SYLLABI.md   the three university tracks
  commons/data/ontological_introduction_table.json + tools/build_runner_manifest.py   (when present) the concepts
  commons/void/capacity-artifacts.json    (when present) the authored tree of works

  a hall HOLDS   each file it prints and each `class_name` those files declare; each file a linked shared-code
                 page hands it; each file it says it carries
  a hall USES    each file it says it carries, AS HELD BY THE HALL IT NAMES; and what its printed scripts
                 preload / load / extend that it does not hold
So a name is a name in a hall: `point_body.gd` as printed on floor 3 and as printed on floor 187 are two
things, and a carry says which one. What is not read: a class used as a type or with `.new()`, and whether
anybody understood anything.

This script computes what it expects and writes it into the theorems; Lean then computes it again from the data.
If the two disagree the Lean file does not check. The general laws (LAWS below) hold no data: Lean proves them
for every walk, and the statements about this tower that speak of EVERY choice of halls follow from them.
"""
import io
import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'formal/AdaKnowledgeTree.lean'
TAG = re.compile(r'<!--\s*student-code:([^>]+?)\s*-->\s*```[A-Za-z]*\n([\s\S]*?)```')
PAGE = re.compile(r'##\s+([\w\.]+\.(?:gd|gdshader))[\s\S]*?```[A-Za-z]*\n([\s\S]*?)```')
LOADS = re.compile(r'(?:preload|load)\(\s*"([^"]+)"\s*\)|^\s*extends\s+"([^"]+)"', re.M)
EXTENDS = re.compile(r'^\s*extends\s+([A-Za-z_]\w*)\s*$', re.M)
CLASS = re.compile(r'^\s*class_name\s+([A-Za-z_]\w*)', re.M)
CARRY = re.compile(r'[Cc]arried\s+(?:unchanged\s+)?from\s+\[[^\]]*\]\((?:\.\./)+([A-Za-z0-9_]+)/tutorial\.md[^)]*\)'
                   r'\s*:\s*((?:`[^`]+`(?:\s*,\s*|\s+and\s+)?)+)')
STUDY = re.compile(r'doc/book/studies/[\w\-]+/')

# The laws: proved once, for every walk, before any data is read. Kept as text; Lean checks them on every run.
LAWS = r'''
/-- The principle, said without any procedure: wherever a hall stands in a walk, each name it uses is given,
    or its own, or held by a hall before it. -/
def IntroducedBeforeUsed (base : List Nat) (walk : List Hall) : Prop :=
  ∀ (before : List Hall) (h : Hall) (after : List Hall), walk = before ++ h :: after →
    ∀ u, u ∈ h.uses → u ∈ base ∨ u ∈ h.intro ∨ ∃ g, g ∈ before ∧ u ∈ g.intro

/-- One step of the walk. -/
theorem closed_cons (base : List Nat) (h : Hall) (rest : List Hall) :
    Closed base (h :: rest) ↔ (∀ u, u ∈ h.uses → u ∈ h.intro ++ base) ∧ Closed (h.intro ++ base) rest := by
  unfold Closed
  rw [firstGap]
  cases found : h.uses.find? (fun f => !(h.intro ++ base).contains f) with
  | some f =>
    have isUsed := List.mem_of_find?_eq_some found
    have notHeld := List.find?_some found
    simp at notHeld
    constructor
    · intro impossible; cases impossible
    · intro both
      have held := both.1 f isUsed
      simp at held
      rcases held with a | b
      · exact absurd a notHeld.1
      · exact absurd b notHeld.2
  | none =>
    have allHeld := List.find?_eq_none.mp found
    simp at allHeld
    constructor
    · intro closed
      refine ⟨fun u used => ?_, closed⟩
      have rest' := allHeld u used
      by_cases own : u ∈ h.intro
      · simp [own]
      · simp [rest' own]
    · intro both
      exact both.2

/-- `firstGap` is a procedure. This says what it decides: a walk closes exactly when the principle holds in it.
    So every `Closed` statement below is a statement of the principle, not only the result of a run. -/
theorem closed_iff_introduced_before_used (walk : List Hall) :
    ∀ base : List Nat, Closed base walk ↔ IntroducedBeforeUsed base walk := by
  induction walk with
  | nil =>
    intro base
    constructor
    · intro _ before h after split
      cases before <;> cases split
    · intro _
      rfl
  | cons a rest ih =>
    intro base
    rw [closed_cons, ih]
    constructor
    · intro both before h after split u used
      cases before with
      | nil =>
        cases split
        have held := both.1 u used
        simp at held
        rcases held with own | given
        · exact Or.inr (Or.inl own)
        · exact Or.inl given
      | cons b before' =>
        cases split
        rcases both.2 before' h after rfl u used with held | own | ⟨g, earlier, holds⟩
        · simp at held
          rcases held with fromFirst | given
          · exact Or.inr (Or.inr ⟨a, by simp, fromFirst⟩)
          · exact Or.inl given
        · exact Or.inr (Or.inl own)
        · exact Or.inr (Or.inr ⟨g, by simp [earlier], holds⟩)
    · intro principle
      constructor
      · intro u used
        rcases principle [] a rest rfl u used with given | own | ⟨g, none, _⟩
        · simp [given]
        · simp [own]
        · cases none
      · intro before h after split u used
        rcases principle (a :: before) h after (by simp [split]) u used with given | own | ⟨g, earlier, holds⟩
        · exact Or.inl (by simp [given])
        · exact Or.inr (Or.inl own)
        · simp at earlier
          rcases earlier with isFirst | inBefore
          · subst isFirst
            exact Or.inl (by simp [holds])
          · exact Or.inr (Or.inr ⟨g, inBefore, holds⟩)

/-- More givens never break a walk. -/
theorem more_givens_never_break_a_walk (base more : List Nat) (walk : List Hall)
    (wider : ∀ x, x ∈ base → x ∈ more) (closed : Closed base walk) : Closed more walk := by
  rw [closed_iff_introduced_before_used] at closed ⊢
  intro before h after split u used
  rcases closed before h after split u used with given | own | earlier
  · exact Or.inl (wider u given)
  · exact Or.inr (Or.inl own)
  · exact Or.inr (Or.inr earlier)

/-- A walk that closes contains, for every name one of its halls uses and neither holds nor is given,
    a hall that holds it. -/
theorem a_closed_walk_holds_what_it_uses (base : List Nat) (walk : List Hall) (closed : Closed base walk)
    (h : Hall) (inWalk : h ∈ walk) (u : Nat) (used : u ∈ h.uses) (notGiven : u ∉ base) (notOwn : u ∉ h.intro) :
    ∃ g, g ∈ walk ∧ u ∈ g.intro := by
  rw [closed_iff_introduced_before_used] at closed
  obtain ⟨before, after, split⟩ := List.append_of_mem inWalk
  rcases closed before h after split u used with given | own | ⟨g, earlier, holds⟩
  · exact absurd given notGiven
  · exact absurd own notOwn
  · exact ⟨g, by simp [split, earlier], holds⟩

/-- The law of the track: keep, with every hall you keep, each hall that holds a name it uses, and the
    shorter walk closes too. -/
theorem a_track_that_keeps_its_sources_closes (base : List Nat) (walk : List Hall) (keep : Hall → Bool)
    (closed : Closed base walk)
    (sources : ∀ h, h ∈ walk → keep h = true → ∀ u, u ∈ h.uses → u ∉ base → u ∉ h.intro →
      ∀ g, g ∈ walk → u ∈ g.intro → keep g = true) :
    Closed base (walk.filter keep) := by
  rw [closed_iff_introduced_before_used] at closed ⊢
  intro before h after split u used
  obtain ⟨l₁, l₂, whole, left, right⟩ := List.filter_eq_append_iff.mp split
  obtain ⟨m₁, m₂, tail, dropped, kept, _⟩ := List.filter_eq_cons_iff.mp right
  have full : walk = (l₁ ++ m₁) ++ h :: m₂ := by simp [whole, tail]
  by_cases given : u ∈ base
  · exact Or.inl given
  by_cases own : u ∈ h.intro
  · exact Or.inr (Or.inl own)
  rcases closed (l₁ ++ m₁) h m₂ full u used with g1 | o1 | ⟨g, earlier, holds⟩
  · exact absurd g1 given
  · exact absurd o1 own
  · have hInWalk : h ∈ walk := by simp [full]
    have gInWalk : g ∈ walk := by
      rw [full]; simp at earlier ⊢; rcases earlier with a | b
      · exact Or.inl a
      · exact Or.inr (Or.inl b)
    have gKept := sources h hInWalk kept u used given own g gInWalk holds
    simp at earlier
    rcases earlier with inLeft | inDropped
    · refine Or.inr (Or.inr ⟨g, ?_, holds⟩)
      rw [← left]
      simp [inLeft, gKept]
    · exact absurd gKept (dropped g inDropped)

/-- No name twice. -/
def allDifferent : List Nat → Bool
  | [] => true
  | a :: rest => !rest.contains a && allDifferent rest

/-- Every name held anywhere in a walk, hall after hall. -/
def names (walk : List Hall) : List Nat := walk.foldr (fun h acc => h.intro ++ acc) []

/-- Names that are all different stay apart when the list is cut in two. -/
theorem allDifferent_append (xs ys : List Nat) (different : allDifferent (xs ++ ys) = true) :
    (∀ x, x ∈ xs → x ∉ ys) ∧ allDifferent ys = true := by
  induction xs with
  | nil => exact ⟨fun _ inNil => (by cases inNil), different⟩
  | cons a rest ih =>
    simp [allDifferent] at different
    obtain ⟨apart, tail⟩ := ih different.2
    refine ⟨fun x inXs => ?_, tail⟩
    simp at inXs
    rcases inXs with isHead | inRest
    · subst isHead; exact different.1.2
    · exact apart x inRest

/-- What a hall of the walk holds is among the names of the walk. -/
theorem mem_names (walk : List Hall) (g : Hall) (u : Nat) (inWalk : g ∈ walk) (holds : u ∈ g.intro) :
    u ∈ names walk := by
  induction walk with
  | nil => cases inWalk
  | cons a rest ih =>
    simp [names] at inWalk ⊢
    rcases inWalk with isHead | inRest
    · subst isHead; exact Or.inl holds
    · exact Or.inr (by simpa [names] using ih inRest)

/-- If all the names of a walk are different, each name has one home. -/
theorem one_home_of_allDifferent (walk : List Hall) (different : allDifferent (names walk) = true) :
    ∀ g g', g ∈ walk → g' ∈ walk → ∀ u, u ∈ g.intro → u ∈ g'.intro → g = g' := by
  induction walk with
  | nil => intro g _ inNil; cases inNil
  | cons a rest ih =>
    have parts := allDifferent_append a.intro (names rest) (by simpa [names] using different)
    intro g g' inWalk inWalk' u holds holds'
    simp at inWalk inWalk'
    rcases inWalk with isHead | inRest <;> rcases inWalk' with isHead' | inRest'
    · rw [isHead, isHead']
    · subst isHead
      exact absurd (mem_names rest g' u inRest' holds') (parts.1 u holds)
    · subst isHead'
      exact absurd (mem_names rest g u inRest holds) (parts.1 u holds')
    · exact ih parts.2 g g' inRest inRest' u holds holds'

/-- When every name has one home, a shorter walk that closes cannot leave that home out. Together with the
    law before it: the track is the least walk that closes and contains its hall. -/
theorem a_closing_track_keeps_the_one_home (base : List Nat) (walk : List Hall) (keep : Hall → Bool)
    (oneHome : ∀ g g', g ∈ walk → g' ∈ walk → ∀ u, u ∈ g.intro → u ∈ g'.intro → g = g')
    (closed : Closed base (walk.filter keep))
    (h : Hall) (inWalk : h ∈ walk) (kept : keep h = true)
    (u : Nat) (used : u ∈ h.uses) (notGiven : u ∉ base) (notOwn : u ∉ h.intro)
    (home : Hall) (homeInWalk : home ∈ walk) (holds : u ∈ home.intro) : keep home = true := by
  have inTrack : h ∈ walk.filter keep := List.mem_filter.mpr ⟨inWalk, kept⟩
  obtain ⟨g, gInTrack, gHolds⟩ :=
    a_closed_walk_holds_what_it_uses base (walk.filter keep) closed h inTrack u used notGiven notOwn
  obtain ⟨gInWalk, gKept⟩ := List.mem_filter.mp gInTrack
  have same := oneHome g home gInWalk homeInWalk u gHolds holds
  rw [← same]; exact gKept

/-- Fewer uses never break a walk: take uses away from its halls, leave what they hold, and it still closes. -/
theorem fewer_uses_never_break_a_walk (walk : List Hall) (lighter : Hall → Hall)
    (sameIntro : ∀ h, (lighter h).intro = h.intro) (fewer : ∀ h u, u ∈ (lighter h).uses → u ∈ h.uses) :
    ∀ base : List Nat, Closed base walk → Closed base (walk.map lighter) := by
  induction walk with
  | nil => intro base closed; exact closed
  | cons a rest ih =>
    intro base closed
    rw [List.map_cons, closed_cons, sameIntro]
    rw [closed_cons] at closed
    exact ⟨fun u used => closed.1 u (fewer a u used), ih (a.intro ++ base) closed.2⟩

/-! ### The anomalies of a world -/

/-- What a walk uses that nothing in it has introduced by then. Walk the halls holding only what they
    introduce; collect every use that is not held. -/
def anomaliesFrom (held : List Nat) : List Hall → List Nat
  | [] => []
  | h :: rest =>
    h.uses.filter (fun u => !(h.intro ++ held).contains u) ++ anomaliesFrom (h.intro ++ held) rest

/-- The anomalies of a walk: what it must already be given to run at all. -/
def anomalies (walk : List Hall) : List Nat := anomaliesFrom [] walk

theorem closed_iff_anomalies_given_from (walk : List Hall) :
    ∀ held base : List Nat, Closed (held ++ base) walk ↔ ∀ u, u ∈ anomaliesFrom held walk → u ∈ base := by
  induction walk with
  | nil => intro held base; simp [Closed, firstGap, anomaliesFrom]
  | cons h rest ih =>
    intro held base
    rw [closed_cons, ← List.append_assoc, ih (h.intro ++ held) base]
    constructor
    · intro both u inAnomalies
      simp only [anomaliesFrom, List.mem_append, List.mem_filter] at inAnomalies
      rcases inAnomalies with ⟨used, notHeld⟩ | later
      · have held' := both.1 u used
        simp at notHeld
        simp at held'
        rcases held' with a | b | c
        · exact absurd a notHeld.1
        · exact absurd b notHeld.2
        · exact c
      · exact both.2 u later
    · intro all
      refine ⟨fun u used => ?_, fun u later => all u ?_⟩
      · by_cases isHeld : u ∈ h.intro ++ held
        · exact List.mem_append_left _ isHeld
        · refine List.mem_append_right _ (all u ?_)
          simp only [anomaliesFrom, List.mem_append, List.mem_filter]
          refine Or.inl ⟨used, ?_⟩
          simp at isHeld
          simp [isHeld]
      · simp only [anomaliesFrom, List.mem_append]
        exact Or.inr later

/-- A walk closes over a base exactly when the base holds every anomaly of the walk. So the anomalies are
    the least thing a world can be given: it runs on them, and on nothing that lacks one of them. -/
theorem closed_iff_anomalies_given (base : List Nat) (walk : List Hall) :
    Closed base walk ↔ ∀ u, u ∈ anomalies walk → u ∈ base := by
  have general := closed_iff_anomalies_given_from walk [] base
  simpa [anomalies] using general

/-- Every world runs on its own anomalies. -/
theorem a_world_closes_over_its_anomalies (walk : List Hall) : Closed (anomalies walk) walk :=
  (closed_iff_anomalies_given (anomalies walk) walk).mpr (fun _ isAnomaly => isAnomaly)

/-- No world runs on a base that lacks one of its anomalies. -/
theorem no_world_runs_without_an_anomaly (base : List Nat) (walk : List Hall) (u : Nat)
    (isAnomaly : u ∈ anomalies walk) (missing : u ∉ base) : ¬ Closed base walk :=
  fun closed => missing ((closed_iff_anomalies_given base walk).mp closed u isAnomaly)

/-! ### The order is free where the tracks are whole -/

/-- Two walks that each close can follow each other: what the first introduced can only help the second. -/
theorem walks_can_follow_each_other (first second : List Hall) :
    ∀ base : List Nat, Closed base first → Closed base second → Closed base (first ++ second) := by
  induction first with
  | nil => intro base _ closedSecond; exact closedSecond
  | cons h rest ih =>
    intro base closedFirst closedSecond
    rw [List.cons_append, closed_cons]
    rw [closed_cons] at closedFirst
    exact ⟨closedFirst.1, ih (h.intro ++ base) closedFirst.2
      (more_givens_never_break_a_walk base (h.intro ++ base) second
        (fun _ isGiven => List.mem_append_right _ isGiven) closedSecond)⟩

/-- Any walks that each close, taken one after another in any order and as often as one likes, close. -/
theorem closed_walks_in_any_order (base : List Nat) (walks : List (List Hall))
    (each : ∀ w, w ∈ walks → Closed base w) : Closed base walks.flatten := by
  induction walks with
  | nil => simp [Closed, firstGap]
  | cons w rest ih =>
    rw [List.flatten_cons]
    exact walks_can_follow_each_other w rest.flatten base (each w (by simp))
      (ih (fun w' inRest => each w' (by simp [inRest])))

/-- Keep-first list of the different members. -/
def distinctFrom (seen : List Nat) : List Nat → List Nat
  | [] => []
  | a :: rest => if seen.contains a then distinctFrom seen rest else a :: distinctFrom (a :: seen) rest

/-- Walk a tree of halls holding what descends from `held`: a hall joins when one of the names it uses is held. -/
def descendants (held : List Nat) : List Hall → List Nat
  | [] => held
  | h :: rest =>
    if h.uses.any held.contains then descendants (h.intro ++ held) rest else descendants held rest
'''


def read(path):
    return io.open(ROOT / path, encoding='utf-8').read().replace('\r\n', '\n')


def hall_record(name, pages):
    """What one tutorial prints, is handed, says it carries, and loads from outside itself."""
    text = read('commons/maps/%s/tutorial.md' % name)
    files = {m.group(1).strip(): m.group(2) for m in TAG.finditer(text) if '.' in m.group(1) and '..' not in m.group(1)}
    prints, classes, loads = [], {}, []
    for file_name, code in files.items():
        base = os.path.basename(file_name)
        if base not in prints:
            prints.append(base)
        if file_name.endswith('.gd'):
            classes[base] = CLASS.findall(code)
    for file_name, code in files.items():
        if not file_name.endswith('.gd'):
            continue
        for a, b in LOADS.findall(code):
            path = a or b
            sym = path if path.startswith(('res://', 'uid://', 'user://')) else os.path.basename(path)
            if sym not in loads:
                loads.append(sym)
        for cls in EXTENDS.findall(code):
            if cls not in loads:
                loads.append(cls)
    carries = []
    for m in CARRY.finditer(text):
        for carried in re.findall(r'`([^`]+)`', m.group(2)):
            pair = (os.path.basename(carried), m.group(1))
            if pair not in carries and pair[0] not in prints:
                carries.append(pair)
    own = set(prints) | {c for cs in classes.values() for c in cs} | {n for n, _ in carries}
    handed = [u for u in loads if u not in own and any(page in text and u in files_of for page, files_of in pages.items())]
    return {'prints': prints, 'classes': classes, 'loads': loads, 'carries': carries, 'handed': handed,
            'folders': sorted(set(STUDY.findall(text)))}


def first_gap(held, walk):
    held = set(held)
    for floor, intro, uses in walk:
        held |= set(intro)
        for u in uses:
            if u not in held:
                return floor, u
    return None


def anomalies_of(walk):
    """Every use nothing in the walk has introduced by then, in the order met (the Lean `anomalies`)."""
    held, out = set(), []
    for _, intro, uses in walk:
        held |= set(intro)
        out += [u for u in uses if u not in held]
    return out


def distinct(seq):
    seen, out = set(), []
    for x in seq:
        if x not in seen:
            seen.add(x)
            out.append(x)
    return out


def write_checked(path, text):
    """Write, then read back. On this machine a plain open(path, 'w') is sometimes refused (EINVAL) while
    another process holds the file; then write in place and cut the old tail off, retrying the cut."""
    import time
    data = text.encode('utf-8')
    try:
        with open(path, 'wb') as handle:
            handle.write(data)
    except OSError:
        with open(path, 'r+b') as handle:
            handle.write(data)
            for attempt in range(20):
                try:
                    handle.truncate(len(data))
                    break
                except OSError:
                    time.sleep(0.5)
    if path.read_bytes() != data:
        raise SystemExit('%s was not written whole: another process holds it. Close what has it open and run again.' % path)


def lean_list(values):
    return '[' + ', '.join(str(v) for v in values) + ']'


def wrapped(items, width=118, indent='  '):
    """A long list literal over several lines."""
    out, line = [], indent
    for i, item in enumerate(items):
        piece = item + (', ' if i < len(items) - 1 else '')
        if len(line) + len(piece) > width and line.strip():
            out.append(line.rstrip())
            line = indent
        line += piece
    if line.strip():
        out.append(line.rstrip())
    return out


def track_of(target, walk_of):
    """The floors one hall needs, itself last: the halls its uses name, and theirs. Every name is held by one
    hall only, so this is the shortest walk that closes, not merely one that cannot be shortened."""
    keep, todo = {target}, [target]
    while todo:
        for u in walk_of[todo.pop()][2]:
            src = int(u.rsplit('@', 1)[1]) if '@' in u and u.rsplit('@', 1)[1].isdigit() else None
            if src is not None and src not in keep:
                keep.add(src)
                todo.append(src)
    return sorted(keep)


def concept_layer(floors, names):
    """The introduction table and the tower's uses, counted today by the audit's OWN rule (its functions are
    imported, not copied). None when the audit tool or the table is not in this checkout: both are untracked."""
    table_path = ROOT / 'commons/data/ontological_introduction_table.json'
    tool_path = ROOT / 'tools/build_runner_manifest.py'
    if not table_path.is_file() or not tool_path.is_file():
        return None
    sys.path.insert(0, str(ROOT / 'tools'))
    import build_runner_manifest as audit
    table = json.loads(read('commons/data/ontological_introduction_table.json'))
    spine = json.loads(read('commons/void/layout.json')).get('spine', [])
    catalog = json.loads(read('commons/void/catalog.json')).get('artifacts', {})
    timeline = json.loads(read('commons/data/artifact_timeline.json'))
    furniture = set(audit.GENERIC_FURNITURE)
    for e in timeline.get('environment', []):
        key = audit.base_token(e.get('key', ''))
        if key and key not in ('qfep_formula_3d', 'lambda_slider'):
            furniture.add(key)
    chapter = {}
    for ci, ch in enumerate(spine, start=1):
        for fi in ch['floors']:
            chapter.setdefault(int(fi), ci)
    levels = [audit.CAP_BY_ID[audit.capability_for_floor(chapter.get(fi, len(spine) + 1), fi)]['tier'] for fi in range(len(floors))]
    rules, waivers = table['introduction_rules'], table['declared_waivers']
    uses, unseen = [], 0
    for fi, floor in enumerate(floors):
        seen = set()
        for row in floor.get('artifacts', []):
            token = audit.base_token(row.get('artifact', ''))
            if not token or token in seen:
                continue
            seen.add(token)
            if token in furniture:
                continue
            level, kind = audit.native_tier_for_artifact(token, catalog.get(token))
            if level is None:
                unseen += 1
                continue
            hit = audit.match_waiver(waivers, fi, token, 'structural') if level > levels[fi] else None
            uses.append({'floor': fi, 'work': token, 'level': level, 'kind': kind, 'waiver': hit['id'] if hit else None})
    drift = None
    manifest_path = ROOT / 'commons/data/runner_capability_manifest.json'
    if manifest_path.is_file():
        manifest = json.loads(read('commons/data/runner_capability_manifest.json'))
        then = {(mf['floor'], s['artifact']) for mf in manifest['floors'] for s in mf['anomalies']['structural_leaks']}
        now = {(u['floor'], u['work']) for u in uses if u['level'] > levels[u['floor']]}
        drift = (str(manifest.get('generated_at', ''))[:10], sorted(now - then), sorted(then - now))
    return {'rules': rules, 'waivers': waivers, 'levels': levels, 'uses': uses, 'unseen': unseen, 'drift': drift}


def works_layer(names):
    """commons/void/capacity-artifacts.json: authored works with the hall each is inserted in, and the
    develop / combine edges between them. An edge A -> B says B is developed from A, so B uses A."""
    path = ROOT / 'commons/void/capacity-artifacts.json'
    if not path.is_file():
        return None
    data = json.loads(read('commons/void/capacity-artifacts.json'))
    floor_of = {}
    for node in data['nodes']:
        hall = (node.get('insertion') or {}).get('map')
        if hall in names:
            floor_of[node['id']] = names.index(hall)
    leans = {}
    for edge in data['edges']:
        if edge['kind'] in ('develop', 'combine') and edge['target'] in floor_of:
            leans.setdefault(edge['target'], [])
            if edge['source'] not in leans[edge['target']]:
                leans[edge['target']].append(edge['source'])
    floors_used = sorted(set(floor_of.values()))
    halls = []
    for fi in floors_used:
        intro = [n for n, f in floor_of.items() if f == fi]
        uses = []
        for n in intro:
            for src in leans.get(n, []):
                if src not in intro and src not in uses:
                    uses.append(src)
        halls.append((fi, intro, uses))
    return {'halls': halls, 'floor_of': floor_of, 'nodes': len(data['nodes']), 'updated': data.get('updated', ''),
            'edges': sum(1 for e in data['edges'] if e['kind'] in ('develop', 'combine')),
            'sideways': sum(1 for e in data['edges'] if e['kind'] == 'associate')}


def grammar_layer():
    """The spine grammar, read through tools/grammar.py's OWN functions (imported, not copied): the numbered works
    with what their cards introduce and what their forms use, the axis levels, and the tree of cards. None when
    the grammar or its tool is not in this checkout."""
    if not (ROOT / 'tools/grammar.py').is_file() or not (ROOT / 'commons/modular/grammar.json').is_file():
        return None
    sys.path.insert(0, str(ROOT / 'tools'))
    import grammar as gr
    d = gr.load()
    g, terms, doc = d['grammar'], d['terms'], d['doc']
    ops = list(g['operations'])
    rows = doc.get('main', [])
    pos = {r['key']: i for i, r in enumerate(rows)}
    carded, cards_before, _ = gr.at.place_cards(doc, terms)
    cards = {t: v['card'] for t, v in terms.items() if isinstance(v.get('card'), dict)}
    order = {t: (pos[k], cards_before[k].index(t)) for t, k in carded.items() if k in pos}
    placed = sorted(order, key=order.get)
    deep, _own, _unknown = gr.term_ops(g, terms)
    walk = []
    for r in rows:
        f = r.get('form') or {}
        used = set()
        for n in [f.get('term')] + ([f.get('of_form')] if f.get('kind') == 'child' else []):
            if n in terms:
                used |= deep[n]
        if f.get('kind') == 'collection' and f.get('op') in g['operations']:
            used.add(f['op'])
        intro = []
        for t in cards_before.get(r['key'], []):
            if t not in order:
                continue
            for o in [cards[t].get('op')] + list(cards[t].get('with') or []):
                if o and o not in intro:
                    intro.append(o)
        for o in list(intro) + sorted(used):
            if o not in ops:
                ops.append(o)            # a word the grammar does not declare still gets a number
        if intro or used:
            walk.append({'n': pos[r['key']] + 1, 'intro': intro, 'uses': sorted(used, key=ops.index), 'key': r['key'],
                         'floor': r.get('floor'), 'cards': [t for t in cards_before.get(r['key'], []) if t in order]})
    axes = [{'n': order[t][0] + 1, 'card': t, 'intro': list(gr.axes_of(cards[t])),
             'uses': [(a, l - 1) for a, l in gr.axes_of(cards[t]) if l > 1]} for t in placed]

    def carded_parts(t, seen=()):
        out = []
        for f in (terms.get(t) or {}).get('from') or []:
            if f == t or f in seen or f not in terms:
                continue
            out += [f] if f in cards else carded_parts(f, seen + (t,))
        return list(dict.fromkeys(out))

    tree = [{'n': order[t][0] + 1, 'card': t, 'floor': rows[order[t][0]].get('floor'), 'op': cards[t].get('op'),
             'formula': str(cards[t].get('formula', '')), 'parts': carded_parts(t)} for t in placed]
    result = gr.check(d)
    return {'ops': ops, 'sig': {o: (g['operations'].get(o) or {}).get('sig', '') for o in ops}, 'walk': walk,
            'axes': axes, 'tree': tree, 'works': len(rows), 'formed': sum(1 for r in rows if r.get('form')),
            'cards': len(cards), 'unplaced': [t for t in cards if t not in order],
            'checker': {kind: [v for k, v in result['violations'] if k == kind] for kind in ('earned', 'axes')},
            'terms': len(terms), 'edges': sum(len(v.get('from') or []) for v in terms.values()),
            'from_nothing': [k for k, v in terms.items() if not (v.get('from') or [])],
            'from_no_term': sorted({f for v in terms.values() for f in (v.get('from') or []) if f not in terms})}


def main():
    floors = json.loads(read('commons/void/rooms.json'))['floors']
    names = [f['map'] for f in floors]
    pages = {}
    for page in sorted(os.listdir(ROOT / 'doc/book/course')):
        if page.endswith('shared-code.md'):
            pages[page] = {m.group(1) for m in PAGE.finditer(read('doc/book/course/' + page))}
    records = [hall_record(name, pages) for name in names]
    printed_anywhere = set()
    for rec in records:
        printed_anywhere.update(rec['prints'])
        for cs in rec['classes'].values():
            printed_anywhere.update(cs)

    def classes_held(floor, file_name, depth=0):
        rec = records[floor]
        if file_name in rec['classes']:
            return rec['classes'][file_name]
        for carried, src in rec['carries']:
            if carried == file_name and src in names and depth < 40:
                return classes_held(names.index(src), file_name, depth + 1)
        return []

    # every hall as (floor, the names it holds, the names it uses from outside itself); a name is `file@floor`
    halls, supplied, plain_uses = [], [], []
    statements = handed_count = 0
    for floor, rec in enumerate(records):
        held_files = rec['prints'] + [n for n, _ in rec['carries']] + rec['handed']
        held_classes = [c for cs in rec['classes'].values() for c in cs]
        for carried, _ in rec['carries']:
            held_classes += classes_held(floor, carried)
        intro = []
        for n in held_files + held_classes:
            if '%s@%d' % (n, floor) not in intro:
                intro.append('%s@%d' % (n, floor))
        uses = []
        for carried, src in rec['carries']:
            statements += 1
            sym = '%s@%d' % (carried, names.index(src)) if src in names else '%s@%s' % (carried, src)
            uses.append(sym)
            if any((ROOT / folder / carried).is_file() for folder in rec['folders']):
                supplied.append((floor, sym))
        handed_count += len(rec['handed'])
        for u in rec['loads']:
            if u in held_files or u in held_classes:
                continue
            if u not in uses:
                uses.append(u)
            if u not in plain_uses:
                plain_uses.append(u)
        halls.append((floor, intro, uses))

    shared = {name: page for page, files_of in pages.items() for name in files_of}
    repo_classes = set()
    for folder in ('commons', 'algorithms', 'addons'):
        for base, _, fs in os.walk(ROOT / folder):
            for f in fs:
                if f.endswith('.gd'):
                    try:
                        head = io.open(os.path.join(base, f), encoding='utf-8', errors='replace').read(4000)
                    except OSError:
                        continue
                    repo_classes.update(CLASS.findall(head))

    # the givens: loaded somewhere, printed by no hall. A name some hall prints, loaded elsewhere with no
    # carry statement, is NOT given: it stays a gap, and the tower then does not close.
    givens = {}
    for u in plain_uses:
        if u in printed_anywhere:
            continue
        if u.startswith(('res://', 'uid://', 'user://')):
            kind = 'repository'
        elif u in shared:
            kind = 'page'
        elif re.fullmatch(r'[A-Za-z_]\w*', u):
            kind = 'repository' if u in repo_classes else 'engine'
        else:
            kind = 'outside'
        givens[u] = kind
    given_list = list(givens)

    symbols = sorted({s for _, intro, uses in halls for s in intro + uses})
    ident = {s: i for i, s in enumerate(symbols)}
    supplied_set = set(supplied)
    light = [(f, intro, [u for u in uses if (f, u) not in supplied_set]) for f, intro, uses in halls]
    tower_gap = first_gap(given_list, halls)
    bare_gap = first_gap([], halls)
    homes = {}
    for f, intro, _ in halls:
        for s in intro:
            homes.setdefault(s, []).append(f)
    one_home = all(len(v) == 1 for v in homes.values())

    def spell(sym):
        """`point_body.gd@187` -> `point_body.gd` as held on floor 187 (Euclid_Parallel)"""
        if '@' in sym and sym.rsplit('@', 1)[1].isdigit():
            n, f = sym.rsplit('@', 1)
            return '`%s` as held on floor %s (%s)' % (n, f, names[int(f)])
        return '`%s`' % sym

    syllabus = read('doc/book/course/UNIVERSITY_SYLLABI.md')
    tracks = {}
    for part in re.split(r'\n## ', syllabus):
        head = part.split('\n')[0]
        if not head.startswith('Track'):
            continue
        key = head[:7].replace(' ', '')
        order = []
        for _week, rest in re.findall(r'^\|\s*\*\*(\d+)\*\*\s*\|(.*)$', part, re.M):
            for m in re.findall(r'commons/maps/([A-Za-z0-9_]+)/tutorial\.md', rest):
                if m in names and names.index(m) not in order:
                    order.append(names.index(m))
        tracks[key] = order

    def lean_opt(gap):
        return 'none' if gap is None else 'some (%d, %d)' % (gap[0], ident[gap[1]])

    rests = []          # every statement, for the list of what each rests on
    report = []         # lines printed after the file is written
    lines = []
    w = lines.append
    w('/-!')
    w('# Ada Research as a dependent knowledge tree')
    w('')
    w('Written by `formal/build_knowledge_tree.py` from the repository as it stands; do not edit by hand.')
    w('Check it: `lean formal/AdaKnowledgeTree.lean` (Lean 4 core only, no Mathlib).')
    w('')
    w('The principle (Palle, 2026-12-08): a thing is introduced and placed before it is used. A world that runs')
    w('at all already uses things nothing in it introduced. Those are the GIVENS below; `anomalies` finds them')
    w('from the walk itself, and a world runs on a base exactly when the base holds them (`closed_iff_anomalies_given`).')
    w('')
    w('0. THE LAWS, proved for every walk before any data is read. `closed_iff_introduced_before_used`: the check')
    w('   this file runs decides exactly the principle. `a_track_that_keeps_its_sources_closes` and')
    w('   `a_closing_track_keeps_the_one_home`: a track is the least walk that closes and contains its hall.')
    w('   `closed_walks_in_any_order`: walks that close can follow each other in any order.')
    w('1. THE TOWER. A hall holds the files its tutorial prints, the `class_name` they declare, the files a linked')
    w('   shared-code page hands it (%d), and the files it says it carries. It uses each carried file as held by' % handed_count)
    w('   the hall its text names ("Carried unchanged from [Hall]: `file`", %d such statements), and whatever its' % statements)
    w('   printed scripts preload, load or extend that it does not hold. A name is a name in a hall.')
    w('2. THE TRACKS. The three university tracks, and for every hall the shortest walk that leads to it, each')
    w('   twice: by hand (the student wrote every carried file) and with the study folders (a carried file may')
    w('   be taken from a folder under `doc/book/studies/` when the hall\'s own text names one that holds it).')
    w('3. THE CONCEPTS. The introduction table, its declared exceptions, and the works that stand early.')
    w('4. THE AUTHORED TREE OF WORKS, checked against its own insertion floors.')
    w('5. THE GRAMMAR OF THE TIMELINE. What each numbered work has earned, the axes, and the tree of cards,')
    w('   with the formulas as they are written on the cards.')
    w('')
    w('%d halls, %d names, %d of them given.' % (len(halls), len(symbols), len(given_list)))
    w('-/')
    w('')
    w('namespace AdaTree')
    w('')
    w('/-- One hall: its floor, the names it holds, the names it uses from outside itself. -/')
    w('structure Hall where')
    w('  floor  : Nat')
    w('  intro  : List Nat')
    w('  uses   : List Nat')
    w('')
    w('/-- Walk the halls in order, holding what has been introduced so far. `none` when every use was met;')
    w('    otherwise the first floor and name where something is used that nothing held has introduced. -/')
    w('def firstGap (held : List Nat) : List Hall → Option (Nat × Nat)')
    w('  | [] => none')
    w('  | h :: rest =>')
    w('    match h.uses.find? (fun f => !(h.intro ++ held).contains f) with')
    w('    | some f => some (h.floor, f)')
    w('    | none => firstGap (h.intro ++ held) rest')
    w('')
    w('/-- A walk closes over its givens when no use comes before its introduction. -/')
    w('def Closed (base : List Nat) (walk : List Hall) : Prop := firstGap base walk = none')
    w('')
    w('instance (base : List Nat) (walk : List Hall) : Decidable (Closed base walk) := by')
    w('  unfold Closed; infer_instance')
    w('')
    w('/-! ## The laws, before any data -/')
    w('')
    w('/-- If the first hall uses a name it does not itself introduce, no walk that starts there closes over')
    w('    nothing. For a world to start, something is already given. -/')
    w('theorem a_first_use_forces_a_given (h : Hall) (rest : List Hall) (f : Nat)')
    w('    (used : f ∈ h.uses) (notOwn : f ∉ h.intro) : ¬ Closed [] (h :: rest) := by')
    w('  unfold Closed firstGap')
    w('  cases found : h.uses.find? (fun g => !(h.intro ++ ([] : List Nat)).contains g) with')
    w('  | some g => simp')
    w('  | none =>')
    w('    have none_missing := List.find?_eq_none.mp found f used')
    w('    simp [notOwn] at none_missing')
    w('')
    rests.append('a_first_use_forces_a_given')
    lines.extend(LAWS.strip('\n').split('\n'))
    w('')
    rests += ['closed_iff_introduced_before_used', 'more_givens_never_break_a_walk', 'a_closed_walk_holds_what_it_uses',
              'a_track_that_keeps_its_sources_closes', 'one_home_of_allDifferent', 'a_closing_track_keeps_the_one_home',
              'fewer_uses_never_break_a_walk', 'closed_iff_anomalies_given', 'a_world_closes_over_its_anomalies',
              'no_world_runs_without_an_anomaly', 'walks_can_follow_each_other', 'closed_walks_in_any_order']
    w('/-! ## The givens')
    w('')
    for kind, title in (('engine', 'ENGINE: classes the first line of a script extends; no hall can print them'),
                        ('repository', 'REPOSITORY: reached in the project, printed in no tutorial'),
                        ('outside', 'OUTSIDE: named by a path the text does not print (handed out with a lesson folder)')):
        members = [s for s in given_list if givens[s] == kind]
        w('%s' % title)
        for s in members:
            where = next(f for f, _, uses in halls if s in uses)
            w('  %4d  %s   (first used on floor %d, %s)' % (ident[s], s, where, names[where]))
        if not members:
            w('  (none)')
        w('')
    w('-/')
    w('')
    w('/-- The givens: every name some hall loads and no hall prints. -/')
    w('def givens : List Nat := ' + lean_list(ident[s] for s in given_list))
    w('')
    for floor, intro, uses in halls:
        w('def f%03d : Hall := ⟨%d, %s, %s⟩  -- %s' % (floor, floor, lean_list(ident[s] for s in intro), lean_list(ident[s] for s in uses), names[floor]))
    w('')
    w('/-- The tower: all %d halls from the roof down. -/' % len(halls))
    w('def tower : List Hall := [')
    lines.extend(wrapped(['f%03d' % f for f, _, _ in halls]))
    w(']')
    w('')
    w('/-! ## The tower -/')
    w('')
    w('set_option maxRecDepth 100000 in')
    if tower_gap is None:
        w('/-- Over its givens the tower closes: every carry names a hall above it that holds the file, and no hall')
        w('    loads a file another hall prints without saying where it comes from. -/')
        w('theorem tower_closes_over_its_givens : Closed givens tower := by decide +kernel')
        rests.append('tower_closes_over_its_givens')
    else:
        w('/-- Over its givens the tower does NOT close: floor %d (%s) uses %s,' % (tower_gap[0], names[tower_gap[0]], spell(tower_gap[1])))
        w('    and nothing above it holds that. -/')
        w('theorem tower_first_unmet_use : firstGap givens tower = %s := by decide +kernel' % lean_opt(tower_gap))
        rests.append('tower_first_unmet_use')
    w('')
    w('set_option maxRecDepth 100000 in')
    w('/-- Over nothing the tower fails on floor %d (%s), at %s. The world was already running. -/' % (bare_gap[0], names[bare_gap[0]], spell(bare_gap[1])))
    w('theorem tower_does_not_close_over_nothing : firstGap [] tower = %s := by decide +kernel' % lean_opt(bare_gap))
    w('')
    rests.append('tower_does_not_close_over_nothing')
    if one_home:
        w('set_option maxRecDepth 100000 in')
        w('/-- Every name is held by one hall only. So when a walk needs a name there is one hall that can give it,')
        w('    and a track that cannot be shortened by one hall is the shortest there is. -/')
        w('theorem every_name_has_one_home : allDifferent (names tower) = true := by decide +kernel')
        w('')
        rests.append('every_name_has_one_home')
    if tower_gap is None:
        w('/-! ### The laws, in this tower')
        w('')
        w('The statements above were computed. These three follow from them by the laws, and they speak of EVERY')
        w('choice of halls, not of the tracks this file happens to list. -/')
        w('')
        w('/-- The principle holds in the tower, said without the procedure. -/')
        w('theorem in_the_tower_everything_is_introduced_before_it_is_used : IntroducedBeforeUsed givens tower :=')
        w('  (closed_iff_introduced_before_used tower givens).mp tower_closes_over_its_givens')
        w('')
        w('/-- Choose any halls of the tower. If with each hall you keep every hall that holds a name it uses, the')
        w('    walk closes. -/')
        w('theorem in_the_tower_a_track_that_keeps_its_sources_closes (keep : Hall → Bool)')
        w('    (sources : ∀ h, h ∈ tower → keep h = true → ∀ u, u ∈ h.uses → u ∉ givens → u ∉ h.intro →')
        w('      ∀ g, g ∈ tower → u ∈ g.intro → keep g = true) :')
        w('    Closed givens (tower.filter keep) :=')
        w('  a_track_that_keeps_its_sources_closes givens tower keep tower_closes_over_its_givens sources')
        w('')
        rests += ['in_the_tower_everything_is_introduced_before_it_is_used', 'in_the_tower_a_track_that_keeps_its_sources_closes']
        if one_home:
            w('/-- Choose any halls of the tower so that the walk closes. Then for every hall you kept and every name')
            w('    it uses, you kept the one hall that holds it. No closing track is shorter than the one listed. -/')
            w('theorem in_the_tower_no_closing_track_skips_a_home (keep : Hall → Bool)')
            w('    (closed : Closed givens (tower.filter keep))')
            w('    (h : Hall) (inTower : h ∈ tower) (kept : keep h = true)')
            w('    (u : Nat) (used : u ∈ h.uses) (notGiven : u ∉ givens) (notOwn : u ∉ h.intro)')
            w('    (home : Hall) (homeInTower : home ∈ tower) (holds : u ∈ home.intro) : keep home = true :=')
            w('  a_closing_track_keeps_the_one_home givens tower keep')
            w('    (one_home_of_allDifferent tower every_name_has_one_home) closed h inTower kept u used notGiven notOwn')
            w('    home homeInTower holds')
            w('')
            rests.append('in_the_tower_no_closing_track_skips_a_home')
    tower_anomalies = distinct(anomalies_of(halls))
    same_names = set(tower_anomalies) == set(given_list)
    w('/-! ### The anomalies of the tower')
    w('')
    w('`givens` is a list this file was handed. `anomalies tower` is what the walk itself turns up: every use that')
    w('nothing above it has introduced. -/')
    w('')
    w('set_option maxRecDepth 100000 in')
    if same_names:
        w('/-- The walk turns up the same %d names as the list. The givens are not a choice. -/' % len(given_list))
        w('theorem the_anomalies_of_the_tower_are_its_givens :')
        w('    (anomalies tower).all givens.contains = true ∧ givens.all (anomalies tower).contains = true := by')
        w('  decide +kernel')
        w('')
        w('/-- The tower runs on a base exactly when the base holds all %d. -/' % len(given_list))
        w('theorem the_tower_runs_exactly_on_its_givens (base : List Nat) :')
        w('    Closed base tower ↔ ∀ g, g ∈ givens → g ∈ base := by')
        w('  rw [closed_iff_anomalies_given]')
        w('  have same := the_anomalies_of_the_tower_are_its_givens')
        w('  constructor')
        w('  · intro all g isGiven')
        w('    exact all g (by simpa using List.all_eq_true.mp same.2 g isGiven)')
        w('  · intro all u isAnomaly')
        w('    exact all u (by simpa using List.all_eq_true.mp same.1 u isAnomaly)')
        w('')
        w('/-- Leave out any one of them and the tower does not run, whatever else it is given. -/')
        w('theorem the_tower_runs_on_nothing_less (base : List Nat) (g : Nat) (isGiven : g ∈ givens)')
        w('    (missing : g ∉ base) : ¬ Closed base tower :=')
        w('  fun closed => missing ((the_tower_runs_exactly_on_its_givens base).mp closed g isGiven)')
        w('')
        rests += ['the_anomalies_of_the_tower_are_its_givens', 'the_tower_runs_exactly_on_its_givens', 'the_tower_runs_on_nothing_less']
    else:
        w('/-- The walk turns up other names than the list of givens: the tower has gaps beyond them. -/')
        w('theorem the_anomalies_of_the_tower : distinctFrom [] (anomalies tower) = %s := by decide +kernel' % lean_list(ident[u] for u in tower_anomalies))
        w('')
        rests.append('the_anomalies_of_the_tower')
    w('/-- What a walk lacks beyond the givens: every such name once, in the order the walk meets them.')
    w('    `firstGap` stops at the first; this is the whole list. -/')
    w('def lacks (walk : List Hall) : List Nat :=')
    w('  distinctFrom [] ((anomalies walk).filter (fun u => !givens.contains u))')
    w('')

    def lack_of(walk):
        return distinct([u for u in anomalies_of(walk) if u not in givens])

    def home_of(sym):
        tail = sym.rsplit('@', 1)[-1]
        return int(tail) if '@' in sym and tail.isdigit() else None

    def write_lacks(title, name, lean_walk, walk):
        lack = lack_of(walk)
        w('set_option maxRecDepth 100000 in')
        w('/-- Everything %s lacks, not only the first (%d):' % (title, len(lack)))
        for u in lack:
            w('      %s' % spell(u))
        w('-/')
        w('theorem %s : lacks %s = %s := by decide +kernel' % (name, lean_walk, lean_list(ident[u] for u in lack)))
        rests.append(name)
        held_on = sorted({home_of(u) for u in lack if home_of(u) is not None})
        report.append('  %s lacks %d names, held on %s%s' % (
            title, len(lack), ', '.join('F%03d' % f for f in held_on) or 'no floor',
            '' if all(home_of(u) is not None for u in lack) else '; and ' + ', '.join(u for u in lack if home_of(u) is None)))
        return lack

    report.append('anomalies of the tower: %d names; the same names as the givens: %s' % (len(tower_anomalies), same_names))
    w('/-- ⟨floor, name⟩: a carried file of which the hall\'s own text names a copy in a study folder. -/')
    w('def supplied : List (Nat × Nat) := [')
    lines.extend(wrapped(['(%d, %d)' % (f, ident[s]) for f, s in supplied]))
    w(']')
    w('')
    w('/-- The same hall for a student who takes the supplied copies: those uses fall away. -/')
    w('def lighten (h : Hall) : Hall :=')
    w('  ⟨h.floor, h.intro, h.uses.filter (fun u => !supplied.contains (h.floor, u))⟩')
    w('')
    w('def withFolders (walk : List Hall) : List Hall := walk.map lighten')
    w('')
    if tower_gap is None:
        w('/-- Nothing to compute: taking supplied copies only takes uses away, and fewer uses never break a walk. -/')
        w('theorem the_tower_closes_with_the_study_folders : Closed givens (withFolders tower) :=')
        w('  fewer_uses_never_break_a_walk tower lighten (fun _ => rfl)')
        w('    (fun _ _ inLight => (List.mem_filter.mp inLight).1) givens tower_closes_over_its_givens')
        w('')
        rests.append('the_tower_closes_with_the_study_folders')

    # ---------------------------------------------------------------- the university tracks
    w('/-! ## The university tracks: a student who takes only these halls, in this order -/')
    w('')
    results = {}
    for key, order in tracks.items():
        low = key[0].lower() + key[1:]
        w('def %s : List Hall := [' % low + ', '.join('f%03d' % i for i in order) + ']')
        w('')
        for mode, source, wrap, tail in (('by hand', halls, '%s', '_by_hand'), ('with the study folders', light, '(withFolders %s)', '_with_folders')):
            gap = first_gap(given_list, [source[i] for i in order])
            results[key + ' ' + mode] = gap
            w('set_option maxRecDepth 100000 in')
            if gap is None:
                w('theorem %s_closes%s : Closed givens %s := by decide +kernel' % (low, tail, wrap % low))
                rests.append('%s_closes%s' % (low, tail))
            else:
                src = int(gap[1].rsplit('@', 1)[1]) if '@' in gap[1] and gap[1].rsplit('@', 1)[1].isdigit() else None
                w('/-- %s, %s, does not close: floor %d (%s) uses %s%s. -/' % (
                    key, mode, gap[0], names[gap[0]], spell(gap[1]), ', which the track skips' if src is not None else ''))
                w('theorem %s_first_gap%s : firstGap givens %s = %s := by decide +kernel' % (low, tail, wrap % low, lean_opt(gap)))
                rests.append('%s_first_gap%s' % (low, tail))
                w('')
                write_lacks('%s, %s,' % (key, mode), '%s_lacks%s' % (low, tail), wrap % low, [source[i] for i in order])
            w('')
        if results[key + ' with the study folders'] is not None:
            # the repair: before each gap, the hall the missing name is held by, until the track closes
            repaired, added = list(order), []
            for _ in range(40):
                g = first_gap(given_list, [light[i] for i in repaired])
                if g is None:
                    break
                src = int(g[1].rsplit('@', 1)[1]) if '@' in g[1] and g[1].rsplit('@', 1)[1].isdigit() else None
                if src is None or src in repaired:
                    break
                repaired.insert(repaired.index(g[0]), src)
                added.append(src)
            if first_gap(given_list, [light[i] for i in repaired]) is None and added:
                w('/-- With floor%s %s taken before, %s closes with the study folders. -/' % (
                    's' if len(added) > 1 else '', ', '.join('%d (%s)' % (a, names[a]) for a in sorted(added)), key))
                w('def %sRepaired : List Hall := [' % low + ', '.join('f%03d' % i for i in repaired) + ']')
                w('')
                w('set_option maxRecDepth 100000 in')
                w('theorem %s_repaired_closes_with_folders : Closed givens (withFolders %sRepaired) := by decide +kernel' % (low, low))
                w('')
                rests.append('%s_repaired_closes_with_folders' % low)
                results[key + ' repaired with'] = sorted(added)

    # ---------------------------------------------------------------- a track for every hall
    all_tracks = {}
    w('/-! ## A track for every hall')
    w('')
    w('For one hall: the halls to take first, itself last. Lean checks that each track closes and that no hall')
    w('in it can be left out.%s' % (' By `in_the_tower_no_closing_track_skips_a_home` no closing track is shorter.' if one_home and tower_gap is None else ''))
    w('-/')
    w('')
    w('/-- The halls on these floors, in tower order. -/')
    w('def walkOf (floors : List Nat) : List Hall := tower.filter (fun h => floors.contains h.floor)')
    w('')
    for mode, source, tag, wrap in (('by hand', halls, 'ByHand', 'walkOf %s'), ('with the study folders', light, 'WithFolders', 'withFolders (walkOf %s)')):
        walk_of = {f: (f, intro, uses) for f, intro, uses in source}
        found = {f: track_of(f, walk_of) for f in walk_of}
        all_tracks[mode] = found
        alone = [f for f, t in found.items() if t == [f]]
        leaning = [(f, t) for f, t in found.items() if t != [f]]
        longest = max(leaning, key=lambda ft: len(ft[1])) if leaning else None
        w('/-- %s: halls that need no other hall first (%d). -/' % (mode.capitalize(), len(alone)))
        w('def alone%s : List Nat := [' % tag)
        lines.extend(wrapped([str(f) for f in alone]))
        w(']')
        w('')
        w('/-- %s: every other hall (%d), with the floors to take, itself last.%s -/' % (
            mode.capitalize(), len(leaning), '' if not longest else ' The longest is floor %d (%s): %d halls.' % (longest[0], names[longest[0]], len(longest[1]))))
        w('def tracks%s : List (Nat × List Nat) := [' % tag)
        for i, (f, t) in enumerate(leaning):
            w('  (%d, %s)%s  -- %s' % (f, lean_list(t), ',' if i < len(leaning) - 1 else '', names[f]))
        w(']')
        w('')
        low = 'by_hand' if tag == 'ByHand' else 'with_folders'
        w('set_option maxRecDepth 100000 in')
        w('theorem alone_%s_stand_alone :' % low)
        w('    alone%s.all (fun f => (firstGap givens (%s)).isNone) = true := by decide +kernel' % (tag, wrap % '[f]'))
        w('')
        w('set_option maxRecDepth 100000 in')
        w('theorem every_track_closes_%s :' % low)
        w('    tracks%s.all (fun t => (firstGap givens (%s)).isNone) = true := by decide +kernel' % (tag, wrap % 't.2'))
        w('')
        w('set_option maxRecDepth 100000 in')
        w('/-- Take any one hall out of a track, other than the hall it leads to, and it no longer closes. -/')
        w('theorem no_hall_can_be_left_out_%s :' % low)
        w('    tracks%s.all (fun t => t.2.all (fun g =>' % tag)
        w('      g == t.1 || (firstGap givens (%s)).isSome)) = true := by decide +kernel' % (wrap % '(t.2.erase g)'))
        w('')
        w('set_option maxRecDepth 100000 in')
        w('theorem every_hall_is_counted_%s :' % low)
        w('    tower.all (fun h => alone%s.contains h.floor || tracks%s.any (fun t => t.1 == h.floor)) = true := by' % (tag, tag))
        w('  decide +kernel')
        w('')
        rests += ['alone_%s_stand_alone' % low, 'every_track_closes_%s' % low, 'no_hall_can_be_left_out_%s' % low, 'every_hall_is_counted_%s' % low]
        w('/-- %s: the track of every hall, as a walk. -/' % mode.capitalize())
        w('def allTracks%s : List (List Hall) :=' % tag)
        w('  alone%s.map (fun f => %s) ++ tracks%s.map (fun t => %s)' % (tag, wrap % '[f]', tag, wrap % 't.2'))
        w('')
        w('theorem each_track_closes_%s : ∀ w, w ∈ allTracks%s → Closed givens w := by' % (low, tag))
        w('  intro w inTracks')
        w('  rcases List.mem_append.mp inTracks with isAlone | isLeaning')
        w('  · rcases List.mem_map.mp isAlone with ⟨f, inList, same⟩')
        w('    rw [← same]')
        w('    exact Option.isNone_iff_eq_none.mp (List.all_eq_true.mp alone_%s_stand_alone f inList)' % low)
        w('  · rcases List.mem_map.mp isLeaning with ⟨t, inList, same⟩')
        w('    rw [← same]')
        w('    exact Option.isNone_iff_eq_none.mp (List.all_eq_true.mp every_track_closes_%s t inList)' % low)
        w('')
        w('/-- Choose any halls, in any order, as often as you like, and take each with its track: the walk closes.')
        w('    The tower gives one order; the principle holds in every order that keeps the tracks whole. -/')
        w('theorem any_tracks_in_any_order_close_%s (chosen : List (List Hall))' % low)
        w('    (areTracks : ∀ w, w ∈ chosen → w ∈ allTracks%s) : Closed givens chosen.flatten :=' % tag)
        w('  closed_walks_in_any_order givens chosen (fun w inChosen => each_track_closes_%s w (areTracks w inChosen))' % low)
        w('')
        w('/-- One such order: the %d halls that stand alone, walked from the bottom of the tower up. -/' % len(alone))
        w('theorem the_alone_halls_close_walked_upward_%s :' % low)
        w('    Closed givens (alone%s.reverse.map (fun f => %s)).flatten :=' % (tag, wrap % '[f]'))
        w('  any_tracks_in_any_order_close_%s _ (fun w inChosen => by' % low)
        w('    rcases List.mem_map.mp inChosen with ⟨f, inReversed, same⟩')
        w('    exact List.mem_append_left _ (List.mem_map.mpr ⟨f, List.mem_reverse.mp inReversed, same⟩))')
        w('')
        rests += ['each_track_closes_%s' % low, 'any_tracks_in_any_order_close_%s' % low, 'the_alone_halls_close_walked_upward_%s' % low]
        sizes = {}
        for _, t in leaning:
            sizes[len(t)] = sizes.get(len(t), 0) + 1
        report.append('tracks %s: %d halls stand alone, %d lean on others; lengths %s' % (
            mode, len(alone), len(leaning), ', '.join('%d halls x%d' % kv for kv in sorted(sizes.items()))))
        if longest:
            report.append('  longest: floor %d %s <- %s' % (longest[0], names[longest[0]], ', '.join('F%03d' % f for f in longest[1][:-1])))

    up_gap = first_gap(given_list, list(reversed(halls)))
    w('set_option maxRecDepth 100000 in')
    if up_gap is None:
        w('/-- Walked from the bottom up, the whole tower closes too. -/')
        w('theorem the_tower_closes_walked_upward : Closed givens tower.reverse := by decide +kernel')
        rests.append('the_tower_closes_walked_upward')
    else:
        w('/-- The order is not free everywhere: walked from the bottom up, hall by hall, the tower breaks at once.')
        w('    Floor %d (%s) uses %s. -/' % (up_gap[0], names[up_gap[0]], spell(up_gap[1])))
        w('theorem the_tower_walked_upward_breaks : firstGap givens tower.reverse = %s := by decide +kernel' % lean_opt(up_gap))
        rests.append('the_tower_walked_upward_breaks')
    w('')
    report.append('tower walked upward: %s' % ('closes' if up_gap is None else 'first gap floor %d %s uses %s' % (up_gap[0], names[up_gap[0]], up_gap[1])))

    # ---------------------------------------------------------------- the stations
    station_rows = []
    for fi, floor in enumerate(floors):
        for row in floor.get('artifacts', []):
            if str(row.get('artifact', '')) == 'tutorial_plinth':
                cfg = row.get('config') or {}
                station_rows.append((fi, str(row.get('id', '')), str(cfg.get('code_file', ''))))
    if not station_rows:
        report.append('stations: none placed')
    else:
        held_not_printed = []
        for fi, rec in enumerate(records):
            for n in [c for c, _ in rec['carries']] + rec['handed']:
                held_not_printed.append('%s@%d' % (n, fi))
        good = [(fi, rid, code) for fi, rid, code in station_rows if '%s@%d' % (code, fi) in ident]
        stray = [(fi, rid, code) for fi, rid, code in station_rows if '%s@%d' % (code, fi) not in ident]
        on_carried = [(fi, rid, code) for fi, rid, code in good if '%s@%d' % (code, fi) in held_not_printed]
        station_floors = sorted({fi for fi, _, _ in station_rows})
        hand_gap = first_gap(given_list, [halls[i] for i in station_floors])
        folder_gap = first_gap(given_list, [light[i] for i in station_floors])
        completed = sorted({f for s in station_floors for f in all_tracks['by hand'][s]})
        added = [f for f in completed if f not in station_floors]
        track_a = tracks.get('TrackA', [])
        w('/-! ## The stations')
        w('')
        w('A tutorial station (`tutorial_plinth` in `commons/void/rooms.json`) stands on a floor and names one file on')
        w('its plaque. %d stations stand on %d floors today. Read as introductions: does each stand where its file' % (len(station_rows), len(station_floors)))
        w('is printed, and does a visitor who takes only the floors with a station, from the roof down, meet')
        w('everything before it is used?')
        if stray:
            w('')
            w('NOT IN THE LIST BELOW: a station whose plaque names a file its hall does not hold')
            for fi, rid, code in stray:
                w('  floor %3d  %-30s %s' % (fi, rid, code or '(no file named)'))
        if track_a:
            w('')
            w('Against Track A of the syllabus: no station on %s; a station outside the track on %s.' % (
                ', '.join('floor %d (%s)' % (f, names[f]) for f in track_a if f not in station_floors) or 'none of its floors',
                ', '.join('floor %d (%s)' % (f, names[f]) for f in station_floors if f not in track_a) or 'no floor'))
        w('-/')
        w('')
        w('/-- ⟨floor, name⟩: every station, with the file its plaque names as held on its own floor. -/')
        w('def stations : List (Nat × Nat) := [')
        for i, (fi, rid, code) in enumerate(good):
            w('  (%d, %d)%s  -- %s, %s' % (fi, ident['%s@%d' % (code, fi)], ',' if i < len(good) - 1 else '', rid, code))
        w(']')
        w('')
        w('/-- Names a hall holds without printing them: carried, or handed by a shared-code page. -/')
        w('def heldNotPrinted : List Nat := [')
        lines.extend(wrapped([str(ident[x]) for x in held_not_printed if x in ident]))
        w(']')
        w('')
        w('set_option maxRecDepth 100000 in')
        if not on_carried:
            w('/-- Every station stands on the floor whose tutorial prints the file it names: it is an introduction,')
            w('    not a second showing of something carried in. -/')
            w('theorem every_station_stands_where_its_file_is_printed :')
            w('    stations.all (fun s => (walkOf [s.1]).any (fun h => h.intro.contains s.2) && !heldNotPrinted.contains s.2)')
            w('      = true := by decide +kernel')
            rests.append('every_station_stands_where_its_file_is_printed')
        else:
            w('/-- Every station names a file its hall holds; %d of them name a file the hall carries in. -/' % len(on_carried))
            w('theorem every_station_names_a_file_its_hall_holds :')
            w('    stations.all (fun s => (walkOf [s.1]).any (fun h => h.intro.contains s.2)) = true := by decide +kernel')
            rests.append('every_station_names_a_file_its_hall_holds')
        w('')
        w('/-- The floors that have a station, roof first. -/')
        w('def stationFloors : List Nat := %s' % lean_list(station_floors))
        w('')
        for mode, gap, wrap, tail in (('by hand', hand_gap, 'walkOf stationFloors', 'by_hand'),
                                      ('with the study folders', folder_gap, 'withFolders (walkOf stationFloors)', 'with_folders')):
            w('set_option maxRecDepth 100000 in')
            if gap is None:
                w('/-- The station walk, %s, closes. -/' % mode)
                w('theorem the_station_walk_closes_%s : Closed givens (%s) := by decide +kernel' % (tail, wrap))
                rests.append('the_station_walk_closes_%s' % tail)
            else:
                w('/-- The station walk, %s, does not close: floor %d (%s) uses %s. -/' % (mode, gap[0], names[gap[0]], spell(gap[1])))
                w('theorem the_station_walk_first_gap_%s : firstGap givens (%s) = %s := by decide +kernel' % (tail, wrap, lean_opt(gap)))
                rests.append('the_station_walk_first_gap_%s' % tail)
                w('')
                write_lacks('the station walk, %s,' % mode, 'the_station_walk_lacks_%s' % tail, '(%s)' % wrap,
                            [(halls if tail == 'by_hand' else light)[i] for i in station_floors])
            w('')
        if added:
            w('/-- The station floors together with every floor their tracks need: %s added.' % ', '.join('%d (%s)' % (f, names[f]) for f in added))
            w('    By `in_the_tower_no_closing_track_skips_a_home` no walk through all the stations that closes by hand')
            w('    is shorter. -/')
            w('def stationFloorsCompleted : List Nat := %s' % lean_list(completed))
            w('')
            w('set_option maxRecDepth 100000 in')
            w('theorem the_completed_station_walk_closes_by_hand : Closed givens (walkOf stationFloorsCompleted) := by')
            w('  decide +kernel')
            w('')
            rests.append('the_completed_station_walk_closes_by_hand')
        report.append('stations: %d on %d floors; standing where the file is printed %d, on a carried file %d, naming a file the hall does not hold %d' % (
            len(station_rows), len(station_floors), len(good) - len(on_carried), len(on_carried), len(stray)))
        report.append('  station walk by hand: %s; with the study folders: %s' % (
            'closes' if hand_gap is None else 'first gap floor %d %s uses %s' % (hand_gap[0], names[hand_gap[0]], hand_gap[1]),
            'closes' if folder_gap is None else 'first gap floor %d %s uses %s' % (folder_gap[0], names[folder_gap[0]], folder_gap[1])))
        report.append('  to close by hand it needs also: %s' % (', '.join('F%03d %s' % (f, names[f]) for f in added) or 'nothing'))
        if track_a:
            report.append('  Track A floors without a station: %s; station floors outside Track A: %s' % (
                ', '.join('F%03d' % f for f in track_a if f not in station_floors) or 'none',
                ', '.join('F%03d' % f for f in station_floors if f not in track_a) or 'none'))

    # ---------------------------------------------------------------- concepts: the gate and its exceptions
    layer = concept_layer(floors, names)
    if layer is None:
        report.append('concepts: skipped (commons/data/ontological_introduction_table.json or tools/build_runner_manifest.py is not here)')
    else:
        rules, waivers, levels, uses = layer['rules'], layer['waivers'], layer['levels'], layer['uses']
        concept_id = {r['id']: i for i, r in enumerate(rules)}
        works = sorted({u['work'] for u in uses} | {a for wv in waivers for a in wv.get('artifacts', []) if a != '*'})
        work_id = {t: i for i, t in enumerate(works)}
        forward = [u for u in uses if u['level'] > levels[u['floor']]]
        excused = [u for u in forward if u['waiver']]
        bare = [u for u in forward if not u['waiver']]
        structural = [wv for wv in waivers if wv.get('match_kind') == 'structural']
        spent = {wv['id']: sum(1 for u in excused if u['waiver'] == wv['id']) for wv in structural}
        idle = [wv['id'] for wv in structural if spent[wv['id']] == 0]
        level_of_concept = {r['id']: r['capability_tier'] for r in rules}
        off_concept = [u for u in excused if level_of_concept[next(wv for wv in waivers if wv['id'] == u['waiver'])['concept_id']] != u['level']]
        rise_end = next((i + 1 for i in range(len(levels) - 1) if levels[i] > levels[i + 1]), len(levels))
        level_halls = []
        seen_levels = set()
        for fi in range(len(floors)):
            intro = [] if levels[fi] in seen_levels else [levels[fi]]
            seen_levels.add(levels[fi])
            level_halls.append((fi, intro, sorted({u['level'] for u in uses if u['floor'] == fi})))
        level_gap = first_gap([], level_halls)

        w('/-! ## The concepts: the introduction table and its declared exceptions')
        w('')
        w('`commons/data/ontological_introduction_table.json` names %d concepts, each with the floor that introduces it,' % len(rules))
        w('and %d declared exceptions ("waivers"), each with a concept, a span of floors, the works it names and a' % len(waivers))
        w('reason. Its principle: a concept used above the floor that introduces it is stripped, moved, or declared.')
        w('')
        w('An exception is not a given. A given holds on every floor. An exception holds for named works on named')
        w('floors and carries its reason, so it has to be checked against the floor file, not only against the table.')
        w('')
        w('The uses below are counted TODAY, from `commons/void/rooms.json`, by the rule the audit itself applies')
        w('(`tools/build_runner_manifest.py`, imported by the generator): a work has the level of its catalog kind,')
        w('a floor has the level of its chapter, and a work stands early when its level is above its floor\'s.')
        w('That is a rule of levels (ten of them), coarser than the table\'s %d concepts. And it only sees a work' % len(rules))
        w('whose kind has a level: %d placed works have one, %d have none and are not judged here at all.' % (len(uses), layer['unseen']))
        w('-/')
        w('')
        w('/-- One introduction: the concept (its row in the table), its floor, its level, its chapter. -/')
        w('structure Intro where')
        w('  concept : Nat')
        w('  floor   : Nat')
        w('  level   : Nat')
        w('  chapter : Nat')
        w('')
        w('def intros : List Intro := [')
        for i, r in enumerate(rules):
            w('  ⟨%d, %d, %d, %d⟩%s  -- %s, %s' % (i, r['introduced_floor'], r['capability_tier'], r['chapter_index'],
                                                 ',' if i < len(rules) - 1 else '', r['id'], r['introduced_map']))
        w(']')
        w('')
        w('/-- Further down the table is further down the tower, and never a lower level or an earlier chapter. -/')
        w('def risesFrom (prev : Intro) : List Intro → Bool')
        w('  | [] => true')
        w('  | b :: rest =>')
        w('    Nat.blt prev.floor b.floor && Nat.ble prev.level b.level && Nat.ble prev.chapter b.chapter && risesFrom b rest')
        w('')
        w('def rises : List Intro → Bool')
        w('  | [] => true')
        w('  | a :: rest => risesFrom a rest')
        w('')
        w('theorem the_gate_rises : rises intros = true := by decide +kernel')
        w('')
        w('/-- The level of each floor, from its chapter, roof first. -/')
        w('def levels : List Nat := [')
        lines.extend(wrapped([str(v) for v in levels]))
        w(']')
        w('')
        w('def pick {α : Type} : List α → Nat → Option α')
        w('  | [], _ => none')
        w('  | a :: _, 0 => some a')
        w('  | _ :: rest, n + 1 => pick rest n')
        w('')
        w('def levelOf (floor : Nat) : Nat := (pick levels floor).getD 0')
        w('')
        w('def neverFallsFrom (prev : Nat) : List Nat → Bool')
        w('  | [] => true')
        w('  | b :: rest => Nat.ble prev b && neverFallsFrom b rest')
        w('')
        w('def nowhereFalls : List Nat → Bool')
        w('  | [] => true')
        w('  | a :: rest => neverFallsFrom a rest')
        w('')
        if rise_end == len(levels):
            w('theorem the_levels_never_fall : nowhereFalls levels = true := by decide +kernel')
            rests.append('the_levels_never_fall')
        else:
            w('/-- From the roof to floor %d the level never falls. Floor %d (%s) is level %d and stands under' % (rise_end - 1, rise_end, names[rise_end], levels[rise_end]))
            w('    floor %d (%s), level %d: the halls appended at the foot of the tower are out of order, and the' % (rise_end - 1, names[rise_end - 1], levels[rise_end - 1]))
            w('    tower runs with that. -/')
            w('theorem the_levels_rise_to_floor_%d : nowhereFalls (levels.take %d) = true := by decide +kernel' % (rise_end - 1, rise_end))
            w('')
            w('theorem the_appended_halls_fall_back :')
            w('    levelOf %d = %d ∧ levelOf %d = %d ∧ nowhereFalls levels = false := by decide +kernel' % (rise_end - 1, levels[rise_end - 1], rise_end, levels[rise_end]))
            rests += ['the_levels_rise_to_floor_%d' % (rise_end - 1), 'the_appended_halls_fall_back']
        w('')
        w('/-- A declared exception: the concept it excuses, the floors it holds on, the works it names. -/')
        w('structure Waiver where')
        w('  concept    : Nat')
        w('  lo         : Nat')
        w('  hi         : Nat')
        w('  works      : List Nat')
        w('  structural : Bool   -- the audit applies only these to placed works; the others are rules of colour and stillness')
        w('')
        w('/-- A placed work: its floor, the work, the level of its kind. -/')
        w('structure Use where')
        w('  floor : Nat')
        w('  work  : Nat')
        w('  level : Nat')
        w('')
        w('def introFloor (concept : Nat) : Nat := ((intros.find? (fun i => i.concept == concept)).map (·.floor)).getD 0')
        w('')
        w('/-- An exception is sound when it ends before its concept is introduced. -/')
        w('def Waiver.sound (x : Waiver) : Bool := Nat.blt x.hi (introFloor x.concept)')
        w('')
        w('def Waiver.covers (x : Waiver) (u : Use) : Bool :=')
        w('  x.structural && Nat.ble x.lo u.floor && Nat.ble u.floor x.hi && x.works.contains u.work')
        w('')
        w('/-! ### The law, before any data -/')
        w('')
        w('/-- A sound exception is only ever spent above the introduction: it cannot excuse a use that needed')
        w('    no excuse. -/')
        w('theorem a_sound_exception_is_spent_before_the_introduction (x : Waiver) (u : Use)')
        w('    (sound : x.sound = true) (covers : x.covers u = true) : u.floor < introFloor x.concept := by')
        w('  simp [Waiver.sound, Waiver.covers, Nat.blt_eq, Nat.ble_eq] at sound covers')
        w('  omega')
        w('')
        w('def waivers : List Waiver := [')
        for i, wv in enumerate(waivers):
            lo, hi = wv['scope_floors']
            w('  ⟨%d, %d, %d, %s, %s⟩%s  -- %s' % (concept_id[wv['concept_id']], lo, hi,
                                                 lean_list(work_id[a] for a in wv.get('artifacts', []) if a != '*'),
                                                 'true' if wv.get('match_kind') == 'structural' else 'false',
                                                 ',' if i < len(waivers) - 1 else '', wv['id']))
        w(']')
        w('')
        w('theorem every_exception_ends_before_its_concept_begins : waivers.all Waiver.sound = true := by decide +kernel')
        w('')
        w('/-- Every placed work whose kind has a level: ⟨floor, work, level⟩. -/')
        w('def uses : List Use := [')
        lines.extend(wrapped(['⟨%d, %d, %d⟩' % (u['floor'], work_id[u['work']], u['level']) for u in uses]))
        w(']')
        w('')
        w('def early (u : Use) : Bool := Nat.blt (levelOf u.floor) u.level')
        w('def excused (u : Use) : Bool := waivers.any (fun x => x.covers u)')
        w('')
        w('set_option maxRecDepth 100000 in')
        w('theorem works_that_stand_early : (uses.filter early).length = %d := by decide +kernel' % len(forward))
        w('')
        w('set_option maxRecDepth 100000 in')
        w('theorem early_and_excused : (uses.filter (fun u => early u && excused u)).length = %d := by decide +kernel' % len(excused))
        w('')
        w('/-! The %d early works no declared exception covers, by floor:' % len(bare))
        w('')
        for u in bare:
            w('  floor %3d  %-36s %-34s kind %s, level %d on a level %d floor' % (
                u['floor'], names[u['floor']], u['work'], u['kind'], u['level'], levels[u['floor']]))
        w('-/')
        w('')
        w('set_option maxRecDepth 100000 in')
        w('/-- The declared exceptions do not cover the tower: these ⟨floor, work⟩ stand early and undeclared. -/')
        w('theorem the_exceptions_do_not_cover_the_tower :')
        w('    (uses.filter (fun u => early u && !excused u)).map (fun u => (u.floor, u.work)) = [')
        lines.extend(wrapped(['(%d, %d)' % (u['floor'], work_id[u['work']]) for u in bare], indent='      '))
        w('    ] := by decide +kernel')
        w('')
        rests += ['the_gate_rises', 'a_sound_exception_is_spent_before_the_introduction',
                  'every_exception_ends_before_its_concept_begins', 'works_that_stand_early', 'early_and_excused',
                  'the_exceptions_do_not_cover_the_tower']
        if idle:
            idle_index = [i for i, wv in enumerate(waivers) if wv['id'] in idle]
            w('/-- Exceptions that excuse no work standing in the tower today: %s. -/' % ', '.join(idle))
            w('theorem exceptions_spent_on_nothing :')
            w('    %s.all (fun i => match pick waivers i with' % lean_list(idle_index))
            w('      | some x => !(uses.any (fun u => early u && x.covers u))')
            w('      | none => false) = true := by decide +kernel')
            w('')
            rests.append('exceptions_spent_on_nothing')
        w('/-- The same walk as for the names, with levels in place of names: a floor introduces its level when it')
        w('    is the first of that level, and uses the levels of the works on it. Over nothing it breaks on')
        w('    floor %d (%s), which holds a work of level %d. Exceptions cannot mend a walk: they are not givens. -/' % (
            level_gap[0], names[level_gap[0]], level_gap[1]))
        w('def levelWalk : List Hall := [')
        lines.extend(wrapped(['⟨%d, %s, %s⟩' % (f, lean_list(i), lean_list(u)) for f, i, u in level_halls]))
        w(']')
        w('')
        w('set_option maxRecDepth 100000 in')
        w('theorem the_level_walk_first_breaks : firstGap [] levelWalk = some (%d, %d) := by decide +kernel' % level_gap)
        w('')
        rests.append('the_level_walk_first_breaks')
        report.append('concepts: %d introductions, %d exceptions (%d structural); works with a level %d, without %d' % (
            len(rules), len(waivers), len(structural), len(uses), layer['unseen']))
        report.append('  early works %d: excused %d, undeclared %d; exceptions spent on nothing: %s' % (
            len(forward), len(excused), len(bare), ', '.join(idle) or 'none'))
        report.append('  excused by an exception of another level than the work: %d %s' % (
            len(off_concept), [(u['floor'], u['work'], u['waiver']) for u in off_concept][:6]))
        report.append('  levels rise to floor %d of %d; level walk first breaks on floor %d at level %d' % (
            rise_end - 1, len(levels) - 1, level_gap[0], level_gap[1]))
        by_kind = {}
        for u in bare:
            by_kind[u['kind']] = by_kind.get(u['kind'], 0) + 1
        report.append('  undeclared by kind: %s' % ', '.join('%s %d' % kv for kv in sorted(by_kind.items(), key=lambda kv: -kv[1])))
        if layer['drift']:
            date, new, gone = layer['drift']
            report.append('  against the manifest of %s: new %s, gone %s' % (date, new or 'none', gone or 'none'))

    # ---------------------------------------------------------------- the authored works tree
    tree = works_layer(names)
    if tree is None:
        report.append('works tree: skipped (commons/void/capacity-artifacts.json is not here)')
    else:
        t_halls, floor_of = tree['halls'], tree['floor_of']
        t_names = sorted(set(floor_of) | {u for _, _, us in t_halls for u in us})
        t_id = {n: i for i, n in enumerate(t_names)}
        bare_gap_t = first_gap([], t_halls)
        late, unplaced = [], []
        held = set()
        for fi, intro, us in t_halls:
            held |= set(intro)
            for u in us:
                if u in held or u in late or u in unplaced:
                    continue
                (late if u in floor_of else unplaced).append(u)
        t_givens = late + unplaced
        w('/-! ## The authored tree of works')
        w('')
        w('`commons/void/capacity-artifacts.json` (updated %s): %d works, of which %d are inserted in a hall of' % (tree['updated'], tree['nodes'], len(floor_of)))
        w('today\'s tower (%d halls, floors %d to %d), and %d develop / combine edges. Its own rule: an edge is an' % (
            len(t_halls), t_halls[0][0], t_halls[-1][0], tree['edges']))
        w('editorial choice, not proof of code inheritance. Here a hall introduces the works inserted in it and uses')
        w('the works its own are developed from or combined out of; the %d associate edges run sideways and are' % tree['sideways'])
        w('not read. The tree is checked against its own insertion floors, not against where works stand today.')
        w('')
        if late:
            w('LATE: used on a floor above the one that inserts it')
            for n in late:
                user = next(f for f, intro, us in t_halls if n in us)
                w('  %4d  %s   (inserted on floor %d, %s; used on floor %d, %s)' % (t_id[n], n, floor_of[n], names[floor_of[n]], user, names[user]))
            w('')
        if unplaced:
            w('UNPLACED: a source of an edge that is inserted in no hall')
            for n in unplaced:
                user = next(f for f, intro, us in t_halls if n in us)
                w('  %4d  %s   (first used on floor %d, %s)' % (t_id[n], n, user, names[user]))
            w('')
        w('-/')
        w('')
        w('def worksTree : List Hall := [')
        for i, (fi, intro, us) in enumerate(t_halls):
            w('  ⟨%d, %s,' % (fi, lean_list(t_id[n] for n in intro)))
            w('     %s⟩%s  -- %s' % (lean_list(t_id[n] for n in us), ',' if i < len(t_halls) - 1 else '', names[fi]))
        w(']')
        w('')
        w('def worksGivens : List Nat := %s' % lean_list(t_id[n] for n in t_givens))
        w('')
        w('set_option maxRecDepth 100000 in')
        if bare_gap_t is None:
            w('theorem the_works_tree_closes_over_nothing : Closed [] worksTree := by decide +kernel')
            rests.append('the_works_tree_closes_over_nothing')
        else:
            w('/-- Over nothing the works tree first breaks on floor %d (%s), at `%s`. -/' % (bare_gap_t[0], names[bare_gap_t[0]], bare_gap_t[1]))
            w('theorem the_works_tree_first_breaks : firstGap [] worksTree = some (%d, %d) := by decide +kernel' % (bare_gap_t[0], t_id[bare_gap_t[1]]))
            w('')
            w('set_option maxRecDepth 100000 in')
            w('/-- With the %d late and %d unplaced works given, it closes. -/' % (len(late), len(unplaced)))
            w('theorem the_works_tree_closes_over_its_givens : Closed worksGivens worksTree := by decide +kernel')
            rests += ['the_works_tree_first_breaks', 'the_works_tree_closes_over_its_givens']
            if set(anomalies_of(t_halls)) == set(t_givens):
                w('')
                w('set_option maxRecDepth 100000 in')
                w('/-- And on nothing less: those %d works are exactly what the tree uses before it has them. -/' % len(t_givens))
                w('theorem the_anomalies_of_the_works_tree_are_its_givens :')
                w('    (anomalies worksTree).all worksGivens.contains = true ∧ worksGivens.all (anomalies worksTree).contains = true := by')
                w('  decide +kernel')
                rests.append('the_anomalies_of_the_works_tree_are_its_givens')
        w('')
        report.append('works tree: %d halls, %d works inserted, %d develop/combine edges; late %s; unplaced %s' % (
            len(t_halls), len(floor_of), tree['edges'], late or 'none', unplaced or 'none'))

    # ---------------------------------------------------------------- the grammar of the timeline
    gram = grammar_layer()
    if gram is None:
        report.append('grammar: skipped (tools/grammar.py or commons/modular/grammar.json is not here)')
    else:
        def plain(text):
            return str(text).replace('-/', '- /').replace('/-', '/ -').replace('\n', ' ')

        g_ops, g_walk, g_axes, g_tree = gram['ops'], gram['walk'], gram['axes'], gram['tree']
        op_id = {o: i for i, o in enumerate(g_ops)}
        steps = sorted({x for a in g_axes for x in a['intro'] + a['uses']})
        step_id = {x: i for i, x in enumerate(steps)}
        card_id = {c['card']: i for i, c in enumerate(g_tree)}
        earned_walk = [(h['n'], h['intro'], h['uses']) for h in g_walk]
        axes_walk = [(a['n'], a['intro'], a['uses']) for a in g_axes]
        tree_walk = [(c['n'], [c['card']], c['parts']) for c in g_tree]
        unearned = distinct(anomalies_of(earned_walk))
        unearned_pairs = []
        held_ops = set()
        for h in g_walk:
            held_ops |= set(h['intro'])
            unearned_pairs += [(h, o) for o in h['uses'] if o not in held_ops]
        earned_gap = first_gap([], earned_walk)
        axes_gap = first_gap([], axes_walk)
        tree_gap = first_gap([], tree_walk)
        roots = [c['card'] for c in g_tree if not c['parts']]
        descended = set(roots[:1])
        for c in g_tree:
            if any(p in descended for p in c['parts']):
                descended.add(c['card'])
        agrees = len(unearned_pairs) == len(gram['checker']['earned']) and (axes_gap is None) == (not gram['checker']['axes'])
        w('/-! ## The grammar of the timeline: what each work has earned')
        w('')
        w('`commons/modular/grammar.json` (Palle, 2026-11-09: "make a grammar that can work throughout the whole spine")')
        w('names the operations, each with a signature. A CARD (`commons/modular/terms.json`) is the step that introduces an')
        w('operation, with a formula; `tools/artifact_timeline.py` places it before the first numbered work made of the')
        w('form. The rule (Palle, 2026-11-08: each floor only what it has earned): a work may use an operation only after')
        w('the card that introduces it. Read through the functions of `tools/grammar.py`, so a term has one reading.')
        w('%d numbered works, %d with a form; %d cards, %d placed%s.' % (
            gram['works'], gram['formed'], gram['cards'], len(g_tree),
            '' if not gram['unplaced'] else ' (not placed: %s)' % ', '.join(gram['unplaced'])))
        w('The terms file as a whole: %d terms, %d `from` edges, %s; made from nothing: %s.' % (
            gram['terms'], gram['edges'],
            'none to a name that is no term' if not gram['from_no_term'] else 'to no term: ' + ', '.join(gram['from_no_term']),
            ', '.join(gram['from_nothing']) or 'none'))
        w('')
        w('THE OPERATIONS')
        for o in g_ops:
            w('  %3d  %-12s %s' % (op_id[o], o, plain(gram['sig'].get(o) or '(not declared in the grammar)')))
        w('')
        w('THE CARDS, in the order they are met: the number of the work each stands before, the floor, the operation,')
        w('the formula as written')
        for c in g_tree:
            w('  %3d  #%04d  floor %3s  %-11s %s' % (card_id[c['card']], c['n'], c['floor'], c['op'], plain(c['formula'])))
        w('')
        w('THE AXIS LEVELS')
        w('  ' + ', '.join('%d %s:%d' % (step_id[x], x[0], x[1]) for x in steps))
        w('-/')
        w('')
        w('/-- The numbered works that have a card before them or a form of their own (%d of %d). `floor` is the' % (len(g_walk), gram['works']))
        w('    work\'s number on the timeline, `intro` the operations its cards introduce, `uses` the operations its')
        w('    form uses. -/')
        w('def earnedWalk : List Hall := [')
        for i, h in enumerate(g_walk):
            w('  ⟨%d, %s, %s⟩%s  -- %s, floor %s%s' % (
                h['n'], lean_list(op_id[o] for o in h['intro']), lean_list(op_id[o] for o in h['uses']),
                ',' if i < len(g_walk) - 1 else '', h['key'], h['floor'],
                '' if not h['cards'] else '; card: ' + ', '.join(h['cards'])))
        w(']')
        w('')
        w('set_option maxRecDepth 100000 in')
        if earned_gap is None:
            w('/-- Every work uses only operations a card before it has introduced. The timeline is earned. -/')
            w('theorem the_timeline_is_earned : Closed [] earnedWalk := by decide +kernel')
            rests.append('the_timeline_is_earned')
        else:
            first = next(h for h in g_walk if h['n'] == earned_gap[0])
            w('/-- The first work that takes what it has not earned: #%d %s (floor %s) uses `%s`. -/' % (
                first['n'], first['key'], first['floor'], earned_gap[1]))
            w('theorem the_timeline_first_takes_unearned : firstGap [] earnedWalk = some (%d, %d) := by decide +kernel' % (
                earned_gap[0], op_id[earned_gap[1]]))
            w('')
            w('set_option maxRecDepth 100000 in')
            w('/-- The whole list of operations used before their card: %s. -/' % ', '.join('`%s`' % o for o in unearned))
            w('theorem all_the_timeline_takes_unearned : distinctFrom [] (anomalies earnedWalk) = %s := by decide +kernel' % lean_list(op_id[o] for o in unearned))
            w('')
            w('set_option maxRecDepth 100000 in')
            w('/-- Given %s, every work uses only what a card before it has introduced. -/' % ('that one' if len(unearned) == 1 else 'those'))
            w('theorem the_rest_of_the_timeline_is_earned : Closed %s earnedWalk := by decide +kernel' % lean_list(op_id[o] for o in unearned))
            rests += ['the_timeline_first_takes_unearned', 'all_the_timeline_takes_unearned', 'the_rest_of_the_timeline_is_earned']
        w('')
        w('/-- One hall per placed card: the axis levels it raises. To raise a level it uses the level below. -/')
        w('def axesWalk : List Hall := [')
        for i, a in enumerate(g_axes):
            w('  ⟨%d, %s, %s⟩%s  -- %s' % (a['n'], lean_list(step_id[x] for x in a['intro']), lean_list(step_id[x] for x in a['uses']),
                                           ',' if i < len(g_axes) - 1 else '', a['card']))
        w(']')
        w('')
        w('set_option maxRecDepth 100000 in')
        if axes_gap is None:
            w('/-- No axis skips a level. -/')
            w('theorem the_axes_rise_one_level_at_a_time : Closed [] axesWalk := by decide +kernel')
            rests.append('the_axes_rise_one_level_at_a_time')
        else:
            w('/-- An axis skips a level: at #%d, `%s:%d` is used before a card raises it. -/' % (axes_gap[0], axes_gap[1][0], axes_gap[1][1]))
            w('theorem the_axes_first_skip : firstGap [] axesWalk = some (%d, %d) := by decide +kernel' % (axes_gap[0], step_id[axes_gap[1]]))
            rests.append('the_axes_first_skip')
        w('')
        w('/-- One hall per placed card, in the order met: the card, and the cards it is made from (its nearest carded')
        w('    parts through `from`). -/')
        w('def cardTree : List Hall := [')
        for i, c in enumerate(g_tree):
            w('  ⟨%d, [%d], %s⟩%s  -- %s' % (c['n'], card_id[c['card']], lean_list(card_id[p] for p in c['parts'] if p in card_id),
                                             ',' if i < len(g_tree) - 1 else '', plain(c['formula'])))
        w(']')
        w('')
        w('set_option maxRecDepth 100000 in')
        if tree_gap is None:
            w('/-- Every card is made of cards met before it. The tree of cards runs on nothing: it has no anomaly. -/')
            w('theorem every_card_is_made_of_cards_before_it : Closed [] cardTree := by decide +kernel')
            rests.append('every_card_is_made_of_cards_before_it')
        else:
            w('/-- A card is made of a card that is met later, or never: at #%d, `%s`. -/' % (tree_gap[0], tree_gap[1]))
            w('theorem the_card_tree_first_breaks : firstGap [] cardTree = some (%d, %d) := by decide +kernel' % (tree_gap[0], card_id.get(tree_gap[1], 9999)))
            rests.append('the_card_tree_first_breaks')
        w('')
        if len(roots) == 1:
            w('set_option maxRecDepth 100000 in')
            w('/-- One card is made of no card: `%s`. (Palle, 2026-11-08: "The point is genesis.") -/' % roots[0])
            w('theorem the_card_tree_has_one_root :')
            w('    (cardTree.filter (fun h => h.uses.isEmpty)).map (·.intro) = [[%d]] := by decide +kernel' % card_id[roots[0]])
            w('')
            rests.append('the_card_tree_has_one_root')
            if len(descended) == len(g_tree):
                w('set_option maxRecDepth 100000 in')
                w('/-- And every card descends from it. -/')
                w('theorem every_card_descends_from_the_point :')
                w('    cardTree.all (fun h => h.intro.all (descendants [%d] cardTree).contains) = true := by decide +kernel' % card_id[roots[0]])
                w('')
                rests.append('every_card_descends_from_the_point')
        report.append('grammar: %d numbered works, %d with a form; %d cards, %d placed; %d halls in the earned walk' % (
            gram['works'], gram['formed'], gram['cards'], len(g_tree), len(g_walk)))
        report.append('  used before its card: %s' % (', '.join('#%d %s (floor %s) uses %s' % (h['n'], h['key'], h['floor'], o) for h, o in unearned_pairs) or 'nothing'))
        report.append('  axes: %s; card tree: %s; cards made of no card: %s; descend from the first: %d of %d' % (
            'no level skipped' if axes_gap is None else 'first skip at #%d' % axes_gap[0],
            'closes over nothing' if tree_gap is None else 'first break at #%d' % tree_gap[0],
            ', '.join(roots) or 'none', len(descended), len(g_tree)))
        report.append('  agrees with tools/grammar.py check (earned %d, axes %d): %s' % (
            len(gram['checker']['earned']), len(gram['checker']['axes']), agrees))
        report.append('  terms file: %d terms, %d from-edges; made from nothing: %s' % (gram['terms'], gram['edges'], ', '.join(gram['from_nothing'])))

    w('/-! ## What each statement rests on -/')
    w('')
    for name in rests:
        w('#print axioms %s' % name)
    w('')
    w('end AdaTree')
    write_checked(OUT, '\n'.join(lines) + '\n')

    kinds = {}
    for s in given_list:
        kinds.setdefault(givens[s], []).append(s)
    print('halls', len(halls), '| names', len(symbols), '| given', len(given_list), '| carry statements', statements,
          '| with a supplied copy', len(supplied), '| handed by a shared page', handed_count)
    for kind, members in kinds.items():
        print('  given,', kind, len(members), members[:14])
    print('tower over its givens:', 'closes' if tower_gap is None else 'first gap floor %d %s uses %s' % (tower_gap[0], names[tower_gap[0]], tower_gap[1]))
    print('tower over nothing: first gap floor %d %s uses %s' % (bare_gap[0], names[bare_gap[0]], bare_gap[1]))
    print('every name has one home:', one_home)
    for key, value in results.items():
        if isinstance(value, list):
            print(' ', key, [(a, names[a]) for a in value])
        else:
            print(' ', key + ':', 'closes' if value is None else 'first gap floor %d %s uses %s' % (value[0], names[value[0]], value[1]))
    for line in report:
        print(line)
    for arg in sys.argv[1:]:
        if not arg.startswith('--track='):
            continue
        want = arg.split('=', 1)[1]
        floor = int(want) if want.isdigit() else (names.index(want) if want in names else None)
        if floor is None or not 0 <= floor < len(names):
            print('no hall', want)
            continue
        for mode, source in (('by hand', halls), ('with the study folders', light)):
            track = all_tracks[mode][floor]
            print('track to floor %d %s, %s:%s' % (floor, names[floor], mode, ' no hall needed first' if track == [floor] else ''))
            for f in track[:-1]:
                gives = []
                for later in track:
                    carried = [u.rsplit('@', 1)[0] for u in source[later][2] if u.endswith('@%d' % f)]
                    if carried:
                        gives.append('%s to floor %d' % (', '.join(carried), later))
                print('  floor %3d  %-36s gives %s' % (f, names[f], '; '.join(gives)))


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    main()
