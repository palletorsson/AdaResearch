"""Writes formal/AdaKnowledgeTree.lean from the hall tutorials as they are printed today.

    python formal/build_knowledge_tree.py            write the Lean file and print the counts
    lean formal/AdaKnowledgeTree.lean                the kernel checks every statement in it

The reading (Palle, 2026-12-08): Ada Research as a dependent knowledge tree. A thing must be introduced and
placed before it is used. A world that runs at all already uses things nothing in it introduced; those are
named here as GIVENS, each with its kind, and Lean is asked whether the tree closes over exactly them.

What is read: every `<!-- student-code:NAME -->` block of commons/maps/<Map>/tutorial.md, the 214 floors of
commons/void/rooms.json in tower order, the two shared-code pages of doc/book/course, and the three tracks of
doc/book/course/UNIVERSITY_SYLLABI.md.
  a hall INTRODUCES  each file it prints (by file name) and each `class_name` those files declare
  a hall USES        each file its printed scripts preload / load / extend by path, and each class they `extends`
What is not read: a class used as a type or with `.new()`, the version of a file (a name printed again counts as
the same thing), and whether anybody understood anything. It is a tree of names.

This script computes what it expects and writes it into the theorems; Lean then computes it again from the data.
If the two disagree the Lean file does not check.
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


def read(path):
    return io.open(ROOT / path, encoding='utf-8').read().replace('\r\n', '\n')


def hall_record(name, pages):
    text = read('commons/maps/%s/tutorial.md' % name)
    files = {m.group(1).strip(): m.group(2) for m in TAG.finditer(text) if '.' in m.group(1) and '..' not in m.group(1)}
    intro, uses = [], []
    for file_name, code in files.items():
        base = os.path.basename(file_name)
        if base not in intro:
            intro.append(base)
        if not file_name.endswith('.gd'):
            continue
        for cls in CLASS.findall(code):
            if cls not in intro:
                intro.append(cls)
    for file_name, code in files.items():
        if not file_name.endswith('.gd'):
            continue
        for a, b in LOADS.findall(code):
            path = a or b
            sym = path if path.startswith(('res://', 'uid://', 'user://')) else os.path.basename(path)
            if sym not in uses:
                uses.append(sym)
        for cls in EXTENDS.findall(code):
            if cls not in uses:
                uses.append(cls)
    handed = [u for u in uses if u not in intro and any(page in text and u in files_of for page, files_of in pages.items())]
    return intro + handed, [u for u in uses if u not in intro and u not in handed], handed


def first_gap(held, walk):
    held = set(held)
    for floor, intro, uses in walk:
        held |= set(intro)
        for u in uses:
            if u not in held:
                return floor, u
    return None


def main():
    floors = json.loads(read('commons/void/rooms.json'))['floors']
    names = [f['map'] for f in floors]
    pages = {}
    for page in sorted(os.listdir(ROOT / 'doc/book/course')):
        if page.endswith('shared-code.md'):
            pages[page] = {m.group(1) for m in PAGE.finditer(read('doc/book/course/' + page))}
    halls = []
    handed_count = 0
    for floor, name in enumerate(names):
        intro, uses, handed = hall_record(name, pages)
        handed_count += len(handed)
        halls.append((floor, intro, uses))
    introduced = set(s for _, intro, _ in halls for s in intro)
    used = []
    for _, _, uses in halls:
        for u in uses:
            if u not in used:
                used.append(u)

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

    # the givens: used somewhere, introduced by no hall
    givens = {}
    for u in used:
        if u in introduced:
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

    # a late introduction: used on a floor above the floor that first prints it
    symbols = sorted(set(introduced) | set(used))
    ident = {s: i for i, s in enumerate(symbols)}
    given_list = [s for s in used if s in givens]
    tower_gap = first_gap(given_list, halls)
    bare_gap = first_gap([], halls)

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

    def lean_list(values):
        return '[' + ', '.join(str(v) for v in values) + ']'

    def lean_opt(gap):
        return 'none' if gap is None else 'some (%d, %d)' % (gap[0], ident[gap[1]])

    lines = []
    w = lines.append
    w('/-!')
    w('# Ada Research as a dependent knowledge tree')
    w('')
    w('Written by `formal/build_knowledge_tree.py` from the hall tutorials as printed; do not edit by hand.')
    w('Check it: `lean formal/AdaKnowledgeTree.lean` (Lean 4 core only, no Mathlib).')
    w('')
    w('The principle (Palle, 2026-12-08): a thing is introduced and placed before it is used. A world that runs')
    w('at all already uses things nothing in it introduced. Those are the GIVENS below. Lean is asked three things:')
    w('does the tower close over its givens, does it close over nothing, and does each university track close')
    w('when a student takes only that track.')
    w('')
    w('A hall INTRODUCES the files its tutorial prints and the `class_name` they declare, and it is handed the')
    w('files of a shared-code page its text links (%d uses are met that way). A hall USES the files' % handed_count)
    w('its printed scripts preload, load or extend by path, and the classes they `extends`. Names only: a file')
    w('printed again under the same name is the same thing here, and a class used as a type is not read.')
    w('%d halls, %d names, %d of them given.' % (len(halls), len(symbols), len(given_list)))
    w('-/')
    w('')
    w('namespace AdaTree')
    w('')
    w('/-- One hall: its floor, the names it introduces, the names its printed code uses from outside itself. -/')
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
    w('/-! ## The law, before any data -/')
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
    w('/-! ## The names')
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
    w('/-- The givens: every name some hall uses and no hall introduces. -/')
    w('def givens : List Nat := ' + lean_list(ident[s] for s in given_list))
    w('')
    for floor, intro, uses in halls:
        w('def f%03d : Hall := ⟨%d, %s, %s⟩  -- %s' % (floor, floor, lean_list(ident[s] for s in intro), lean_list(ident[s] for s in uses), names[floor]))
    w('')
    w('/-- The tower: all %d halls from the roof down. -/' % len(halls))
    w('def tower : List Hall := [' + ', '.join('f%03d' % f for f, _, _ in halls) + ']')
    w('')
    w('/-! ## The tower -/')
    w('')
    w('set_option maxRecDepth 100000 in')
    if tower_gap is None:
        w('/-- Over its givens the tower closes: on every floor, everything used was introduced above it or is given. -/')
        w('theorem tower_closes_over_its_givens : Closed givens tower := by decide')
    else:
        w('/-- Over its givens the tower does NOT close: floor %d (%s) uses `%s` before any floor introduces it. -/' % (tower_gap[0], names[tower_gap[0]], tower_gap[1]))
        w('theorem tower_first_late_introduction : firstGap givens tower = %s := by decide' % lean_opt(tower_gap))
    w('')
    w('set_option maxRecDepth 100000 in')
    w('/-- Over nothing the tower fails on floor %d (%s), at `%s`. The world was already running. -/' % (bare_gap[0], names[bare_gap[0]], bare_gap[1]))
    w('theorem tower_does_not_close_over_nothing : firstGap [] tower = %s := by decide' % lean_opt(bare_gap))
    w('')
    w('/-! ## The tracks: a student who takes only these halls, in this order -/')
    w('')
    results = {}
    for key, order in tracks.items():
        walk = [halls[i] for i in order]
        gap = first_gap(given_list, walk)
        results[key] = gap
        w('def %s : List Hall := [' % (key[0].lower() + key[1:]) + ', '.join('f%03d' % i for i in order) + ']')
        w('')
        w('set_option maxRecDepth 100000 in')
        if gap is None:
            w('theorem %s_closes : Closed givens %s := by decide' % (key[0].lower() + key[1:], key[0].lower() + key[1:]))
        else:
            first_intro = next((f for f, intro, _ in halls if gap[1] in intro), None)
            w('/-- %s does not close: floor %d (%s) uses `%s`, introduced on floor %s (%s), which the track skips. -/' % (
                key, gap[0], names[gap[0]], gap[1], first_intro, names[first_intro] if first_intro is not None else '?'))
            w('theorem %s_first_gap : firstGap givens %s = %s := by decide' % (key[0].lower() + key[1:], key[0].lower() + key[1:], lean_opt(gap)))
            # the smallest repair: add, before the gap, the floors that first introduce what is missing, until it closes
            repaired = list(order)
            added = []
            for _ in range(12):
                g = first_gap(given_list, [halls[i] for i in repaired])
                if g is None:
                    break
                src = next((f for f, intro, _ in halls if g[1] in intro), None)
                if src is None or src in repaired:
                    break
                repaired.insert(repaired.index(g[0]), src)
                added.append(src)
            if first_gap(given_list, [halls[i] for i in repaired]) is None and added:
                w('')
                w('/-- With floor%s %s taken before it, %s closes. -/' % ('s' if len(added) > 1 else '', ', '.join('%d (%s)' % (a, names[a]) for a in sorted(added)), key))
                w('def %sRepaired : List Hall := [' % (key[0].lower() + key[1:]) + ', '.join('f%03d' % i for i in repaired) + ']')
                w('')
                w('set_option maxRecDepth 100000 in')
                w('theorem %s_repaired_closes : Closed givens %sRepaired := by decide' % (key[0].lower() + key[1:], key[0].lower() + key[1:]))
                results[key + ' repaired with'] = sorted(added)
        w('')
    w('/-! ## What each statement rests on -/')
    w('')
    w('#print axioms a_first_use_forces_a_given')
    w('#print axioms tower_does_not_close_over_nothing')
    w('#print axioms %s' % ('tower_closes_over_its_givens' if tower_gap is None else 'tower_first_late_introduction'))
    for key, value in results.items():
        if ' ' in key:
            continue
        low = key[0].lower() + key[1:]
        w('#print axioms %s' % (low + '_closes' if value is None else low + '_first_gap'))
        if key + ' repaired with' in results:
            w('#print axioms %s_repaired_closes' % low)
    w('')
    w('end AdaTree')
    OUT.write_text('\n'.join(lines) + '\n', encoding='utf-8', newline='\n')

    kinds = {}
    for s in given_list:
        kinds.setdefault(givens[s], []).append(s)
    print('halls', len(halls), '| names', len(symbols), '| introduced', len(introduced), '| given', len(given_list))
    for kind, members in kinds.items():
        print('  given,', kind, len(members), members[:14])
    print('tower over its givens:', 'closes' if tower_gap is None else 'first gap floor %d %s uses %s' % (tower_gap[0], names[tower_gap[0]], tower_gap[1]))
    print('tower over nothing: first gap floor %d %s uses %s' % (bare_gap[0], names[bare_gap[0]], bare_gap[1]))
    for key, value in results.items():
        if isinstance(value, list):
            print(' ', key, [(a, names[a]) for a in value])
        else:
            print(' ', key, 'closes' if value is None else 'first gap floor %d %s uses %s' % (value[0], names[value[0]], value[1]))


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    main()
