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
If the two disagree the Lean file does not check. The general laws hold no data and are not written here: they
are in formal/KnowledgeTreeLaws.lean, written by hand, which the generated file imports. Lean proves them for
every walk, and the statements about this tower that speak of EVERY choice of halls follow from them.

    python formal/build_knowledge_tree.py            write the Lean file and the dated record of counts
    python formal/build_knowledge_tree.py --check    then run the kernel on the laws, the file and the bridge
    python formal/build_knowledge_tree.py --counts   write nothing; say which counts moved (exit 1 if any did)
    python formal/build_knowledge_tree.py --partial  write even when a reading went blind; the file says less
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
EXTENDS = re.compile(r'^\s*extends\s+([A-Za-z_]\w*)\s*(?:#.*)?$', re.M)   # a comment may follow (Antigravity, 261208-gdaep)
CLASS = re.compile(r'^\s*class_name\s+([A-Za-z_]\w*)', re.M)
CARRY = re.compile(r'[Cc]arried\s+(?:unchanged\s+)?from\s+\[[^\]]*\]\((?:\.\./)+([A-Za-z0-9_]+)/tutorial\.md[^)]*\)'
                   r'\s*:\s*((?:`[^`]+`(?:\s*,\s*|\s+and\s+)?)+)')
STUDY = re.compile(r'doc/book/studies/[\w\-]+/')

# What this run could NOT read. A layer whose file is missing, or a source that no longer reads the way the reading
# expects, used to leave its section out and say so in a line of the report: the Lean file then checked, thinner,
# and nothing failed. Codex-OneSkin and Antigravity, forum 261208-gdaep: "fail loudly on unrecognised engines or
# unexpected empty extractions". So a run with anything in this list REFUSES to write the Lean file and exits 3.
# `--partial` writes it anyway, for a checkout that really has less (the untracked inputs absent).
BLIND = []

# The laws are in a file written by hand, formal/KnowledgeTreeLaws.lean. This program never writes it; it reads
# it only to see that it is there and to count what it declares (Antigravity, forum 261208-gdaep).
LAWS_FILE = 'formal/KnowledgeTreeLaws.lean'
DECLARED = re.compile(r'^(?:private\s+)?(theorem|def|structure)\s+([A-Za-z_][\w\.]*)', re.M)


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


def descendants_of(held, walk):
    """What descends from `held` along a walk (the Lean `descendants`): a hall joins when it uses a held name."""
    held = list(held)
    for _, intro, uses in walk:
        if any(u in held for u in uses):
            held = list(intro) + held
    return held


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


KERNEL_ENGINES = ('commons/modular/mod_behaviour.gd', 'commons/modular/mod_trail.gd', 'commons/modular/mod_pso.gd',
                  'commons/modular/mod_cells.gd')


def kernel_reading():
    """What the modular kernel's own source says about its engines, read as text on the day this file is made.
    A reading of code, kept out of the theorems: which kinds free the bodies (they fall), the whole path of the
    engine called `hand`, how the seeds are used, and whether an engine file names an input device. An entry
    stays empty when the source no longer reads that way, and the prose then says so."""
    out = {'frees': [], 'frees_line': None, 'hand_path': None, 'hand_points': None, 'hand_loop': None,
           'hand_line': None, 'hand_reads': None, 'hand_rate': None, 'hand_keeps': None, 'inputs_elsewhere': [],
           'seed_lines': 0, 'generators': 0, 'unseeded': [], 'inputs': [], 'files': [], 'words': set()}
    for rel in KERNEL_ENGINES:
        if not (ROOT / rel).is_file():
            continue
        src = read(rel)
        short = rel.rsplit('/', 1)[1]
        out['files'].append(short)
        out['words'] |= set(re.findall(r'"(\w+)"', src))   # every quoted word: a kind the kernel knows is among them
        out['generators'] += len(re.findall(r'RandomNumberGenerator\.new\(\)', src))
        out['seed_lines'] += len(re.findall(r'\.seed\s*=\s*int\(\w+\.get\("seed"', src))
        inside = ''
        for i, line in enumerate(src.splitlines(), 1):
            code = line.split('#', 1)[0]
            named = re.match(r'(?:static )?func (\w+)\(', line)
            if named:
                inside = named.group(1)
            if re.search(r'(?<![\w.])(?:randf|randi|randfn|randf_range|randi_range|randomize|seed)\(', code):
                out['unseeded'].append('%s:%d' % (short, i))
            if re.search(r'XRController3D|XRServer|XRHand|XRPositionalTracker|InputEvent|\bInput\.', code):
                out['inputs'].append('%s:%d' % (short, i))
                if not inside.startswith('_hand'):
                    out['inputs_elsewhere'].append('%s:%d' % (short, i))
        if short == 'mod_behaviour.gd':
            m = re.search(r'^\t\t((?:"\w+"(?:, )?)+):\n(?:\t\t\t.*\n)*?\t\t\t.*_free_the_bodies', src, re.M)
            if m:
                out['frees'] = re.findall(r'"(\w+)"', m.group(1))
                out['frees_line'] = src[:m.start()].count('\n') + 1
            m = re.search(r'func _hand_path\(\)[^\n]*\n((?:\t.*\n)+)', src)
            if m:
                body = m.group(1)
                point = re.search(r'pts\.append\((.*)\)\s*$', body, re.M)
                count = re.search(r'for i in range\((\d+)\)', body)
                if point and not re.search(r'XR|Input|get_node|controller|tracker', body):
                    out['hand_path'] = point.group(1).strip()
                    out['hand_points'] = int(count.group(1)) if count else None
                    out['hand_line'] = src[:m.start()].count('\n') + 1
            m = re.search(r'fmod\(_t / ([\d.]+), 1\.0\)', src)
            if m:
                out['hand_loop'] = m.group(1)
            # does the engine read a tracked controller? (since the evening of 2026-12-08, Palle: "real hand")
            m = re.search(r'func _hand_near\([^\n]*\n((?:(?:\t.*)?\n)+?)(?=\n\n|\Z)', src)
            if m and 'XRController3D' in m.group(1) and 'get_has_tracking_data' in m.group(1):
                out['hand_reads'] = src[:m.start()].count('\n') + 1
                rate = re.search(r'const HAND_SAMPLE := ([\d.]+)', src)
                keep = re.search(r'const HAND_KEEP := (\d+)', src)
                if rate and keep and float(rate.group(1)) > 0:
                    out['hand_rate'] = round(1.0 / float(rate.group(1)))
                    out['hand_keeps'] = float(rate.group(1)) * int(keep.group(1))
    return out


def grammar_layer(change=None):
    """The spine grammar, read through tools/grammar.py's OWN functions (imported, not copied): the numbered works
    with what their cards introduce and what their forms use, the axis levels, and the tree of cards. None when
    the grammar or its tool is not in this checkout.

    `change(terms)` alters a COPY of the loaded terms before they are read: the same reading of a file that is
    not the file. Nothing is written. It is how the file states what one changed number would decide."""
    if not (ROOT / 'tools/grammar.py').is_file() or not (ROOT / 'commons/modular/grammar.json').is_file():
        return None
    if str(ROOT / 'tools') not in sys.path:
        sys.path.insert(0, str(ROOT / 'tools'))
    import grammar as gr
    d = gr.load()
    if change is not None:
        import copy
        d = copy.deepcopy(d)
        change(d['terms'])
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
    # The cards as terms. Each placed card, and each cardless term a card is made `from`, in an order where every
    # part stands above its user; `from` is kept as written, repeats and all. A card that is not above (placed
    # later, or never) is `unmet`; a cardless term made from nothing is `lent`.
    said, standing, lent, rising = [], set(), [], []

    def stand(t):
        rising.append(t)
        parts = []
        for f in terms[t].get('from') or []:
            if f == t or f not in terms or f in rising:
                parts.append(('unmet', f))
            elif f in cards:
                parts.append(('ref', f) if f in standing else ('unmet', f))
            elif not (terms[f].get('from') or []):
                if f not in lent:
                    lent.append(f)
                parts.append(('lent', f))
            else:
                if f not in standing:
                    stand(f)
                parts.append(('ref', f))
        rising.pop()
        standing.add(t)
        card = cards.get(t) if t in order else None
        said.append({'term': t, 'card': card is not None, 'op': card.get('op') if card else None, 'parts': parts,
                     'formula': str(card.get('formula', '')) if card else str(terms[t].get('expr', ''))})

    for t in placed:
        stand(t)

    # The terms as the file gives them twice: `from`, what a thing is said to be made of, and `build`, what the
    # kernel composes: other terms (`t`) and the engine's primitives (`p`). In the lesson order of
    # tools/modular_path.py (that tool's own function: a topological order of `from`).
    things, primitives, strangers, engines, movers = None, [], [], [], []
    kernel = kernel_reading()
    if (ROOT / 'tools/modular_path.py').is_file():
        import modular_path as mp

        def count_numbers(node):
            if isinstance(node, bool):
                return 0
            if isinstance(node, (int, float)):
                return 1
            if isinstance(node, dict):
                return sum(count_numbers(v) for v in node.values())
            if isinstance(node, list):
                return sum(count_numbers(v) for v in node)
            return 0

        def engine_nodes(node, out):
            if isinstance(node, dict):
                if node.get('op') == 'engine' and isinstance(node.get('kind'), str):
                    out.append(node)
                for v in node.values():
                    engine_nodes(v, out)
            elif isinstance(node, list):
                for v in node:
                    engine_nodes(v, out)

        def stands_on(t):
            """What a build stands on, through every term it names: `p:<primitive>`, `k:<engine kind>`, and
            `seed` when an engine among them is given one."""
            seen, out = {t}, set()

            def look(node):
                if isinstance(node, dict):
                    if isinstance(node.get('p'), str):
                        out.add('p:' + node['p'])
                    if node.get('op') == 'engine' and isinstance(node.get('kind'), str):
                        out.add('k:' + node['kind'])
                        if 'seed' in node:
                            out.add('seed')
                    name = node.get('t')
                    if isinstance(name, str) and name in terms and name not in seen:
                        seen.add(name)
                        look(terms[name].get('build'))
                    for v in node.values():
                        look(v)
                elif isinstance(node, list):
                    for v in node:
                        look(v)
            look(terms[t].get('build'))
            return sorted(out)

        def build_names(node, named, taken, driven=None):
            if isinstance(node, dict):
                if driven is not None and node.get('op') == 'engine' and isinstance(node.get('kind'), str):
                    driven.append(node['kind'])
                if isinstance(node.get('t'), str):
                    named.append(node['t'])
                if isinstance(node.get('p'), str):
                    taken.append(node['p'])
                for v in node.values():
                    build_names(v, named, taken, driven)
            elif isinstance(node, list):
                for v in node:
                    build_names(v, named, taken, driven)

        things = []
        for t in mp.order(terms):
            named, taken, driven = [], [], []
            build_names(terms[t].get('build'), named, taken, driven)
            build = terms[t].get('build')
            for k in driven:
                if k not in engines:
                    engines.append(k)
            things.append({'term': t, 'said': list(dict.fromkeys(f for f in (terms[t].get('from') or []) if f != t)),
                           'runs': list(dict.fromkeys(named)), 'takes': list(dict.fromkeys(taken)),
                           'drives': list(dict.fromkeys(driven)), 'expr': str(terms[t].get('expr', '')),
                           'card': t in order, 'top': build.get('op') if isinstance(build, dict) else None,
                           'stands': stands_on(t)})
            # what each engine is given, as the build writes it beside `kind` and `of` (the thing it moves)
            found = []
            engine_nodes(build, found)
            for e in found:
                own = {k: v for k, v in e.items() if k not in ('op', 'kind', 'of')}
                seed, period = own.get('seed'), own.get('period')
                movers.append({'term': t, 'kind': e['kind'], 'keys': sorted(own), 'numbers': count_numbers(own),
                               'seed': seed if isinstance(seed, int) and not isinstance(seed, bool) and seed >= 0 else None,
                               'period': int(round(period * 1000)) if isinstance(period, (int, float))
                               and not isinstance(period, bool) else None})
            for p in taken:
                if p not in primitives:
                    primitives.append(p)
            for f in things[-1]['said'] + things[-1]['runs']:
                if f not in terms and f not in strangers:
                    strangers.append(f)

    # The body axis, said and shown. Said: the body levels a card raises (its `axes`). Shown: what its build
    # composes, through every term it names: a collider is "a boundary: it collides" (body 1), an engine that
    # frees the bodies is "mass: it falls" (body 2), a grabbable is "a hand: it can be taken" (body 3). The
    # reading of tools/capacity_track.py (colliders 1, a rigid body 2, a pickable 3); which engines free the
    # bodies is read from the kernel's own source (kernel_reading).
    frees = set(kernel['frees'])

    def shown(t):
        seen, out = set(), set()

        def look(node):
            if isinstance(node, dict):
                if node.get('p') == 'collider':
                    out.add(('body', 1))
                if node.get('p') == 'grabbable':
                    out.add(('body', 3))
                if node.get('op') == 'engine' and node.get('kind') in frees:
                    out.add(('body', 2))
                name = node.get('t')
                if isinstance(name, str) and name in terms and name not in seen:
                    seen.add(name)
                    look(terms[name].get('build'))
                for v in node.values():
                    look(v)
            elif isinstance(node, list):
                for v in node:
                    look(v)
        look(terms[t].get('build'))
        return sorted(out)

    body = [{'n': order[t][0] + 1, 'card': t, 'intro': [a for a in gr.axes_of(cards[t]) if a[0] == 'body'],
             'uses': shown(t)} for t in placed]
    # The chance axis, said and shown. Shown, in this file's reading: level 1 ("a value drawn") wherever an engine
    # in the card's build, through every term it names, is given a seed.
    stands = {x['term']: x['stands'] for x in things or []}
    chance = [{'n': order[t][0] + 1, 'card': t, 'intro': [a for a in gr.axes_of(cards[t]) if a[0] == 'chance'],
               'uses': [('chance', 1)] if 'seed' in stands.get(t, []) else []} for t in placed]

    result = gr.check(d)
    return {'said': said, 'lent': lent, 'engines': engines, 'movers': movers, 'kernel': kernel, 'chance': chance,
            'gravity_term': 'gravity' in terms,
            'builds': {t: v.get('build') for t, v in terms.items()},
            'gravity_cards': [t for t in placed if 'gravity' in str(cards[t].get('formula', '')).lower()],
            'chance_words': (g.get('axes') or {}).get('chance') or [],
            'body': body, 'body_words': (g.get('axes') or {}).get('body') or [], 'things': things, 'primitives': primitives, 'strangers': strangers,
            'ops': ops, 'sig': {o: (g['operations'].get(o) or {}).get('sig', '') for o in ops}, 'walk': walk,
            'axes': axes, 'tree': tree, 'works': len(rows), 'formed': sum(1 for r in rows if r.get('form')),
            'cards': len(cards), 'unplaced': [t for t in cards if t not in order],
            'checker': {kind: [v for k, v in result['violations'] if k == kind] for kind in ('earned', 'axes')},
            'terms': len(terms), 'edges': sum(len(v.get('from') or []) for v in terms.values()),
            'from_nothing': [k for k, v in terms.items() if not (v.get('from') or [])],
            'from_no_term': sorted({f for v in terms.values() for f in (v.get('from') or []) if f not in terms})}


KEPT = re.compile(r'user://[A-Za-z0-9_\-/]+(?:\.[A-Za-z0-9_]+)+')
WRITES = re.compile(r'ResourceSaver\.save\(|FileAccess\.WRITE\b|\.save_png\(|\.save_file\(|\.store_\w+\(')
ALIAS = re.compile(r'^\s*(?:const|var)\s+([A-Za-z_]\w*)\s*:?=\s*preload\(\s*"([^"]+)"\s*\)', re.M)


def state_layer(names):
    """What a visitor's action leaves behind for a later hall (Codex-OneSkin, forum 261208-gdaep: a hall can ask
    for a drawing made three floors up, and no script supplies that). Read from the tutorials' own text.

    A STATE is a file under `user://` that a tutorial names. A hall TOUCHES a state when its tutorial names the
    path, or when a script it prints calls a function of a store it preloads (a store is a printed script that
    holds such a path: `const Archive = preload("trace_archive.gd")` then `Archive.load_drawing()`). A state's
    HOME is the first hall in tower order that touches it, and it counts only when a script that hall prints
    writes a file at all. A later hall that touches it FINDS it.

    Not read: whether the hall offers another way (ML_Generative says "IMPORT ... Or CAPTURE at least three
    separate takes here"; Primitives_Polythedra stops at "Bring a drawing from Trace."), and what the file must
    hold to be of use."""
    halls, stores = [], {}
    for floor, name in enumerate(names):
        try:
            text = read('commons/maps/%s/tutorial.md' % name)
        except OSError:
            halls.append(None)
            continue
        files = {os.path.basename(m.group(1).strip()): m.group(2) for m in TAG.finditer(text)
                 if '.' in m.group(1) and '..' not in m.group(1)}
        for base, code in files.items():
            held = distinct(KEPT.findall(code))
            if held and base.endswith('.gd') and base not in stores:
                stores[base] = {'floor': floor, 'paths': held}
        halls.append({'floor': floor, 'text': text, 'files': files})
    touch, how = {}, {}
    for h in halls:
        if h is None:
            continue
        floor, found = h['floor'], []
        for path in KEPT.findall(h['text']):
            if path not in found:
                found.append(path)
                how[(floor, path)] = 'names the path'
        for base, code in h['files'].items():
            for alias, target in ALIAS.findall(code):
                store = stores.get(os.path.basename(target))
                calls = distinct(re.findall(r'\b%s\.([a-z_]\w*)\(' % re.escape(alias), code))
                if store is None or not calls:
                    continue
                for path in store['paths']:
                    if path not in found:
                        found.append(path)
                    how[(floor, path)] = 'calls %s.%s() of %s' % (alias, calls[0], os.path.basename(target))
        touch[floor] = found
    home, unwritten = {}, []
    for floor in sorted(touch):
        writes = any(WRITES.search(code) for code in halls[floor]['files'].values())
        for path in touch[floor]:
            if path in home or path in unwritten:
                continue
            if writes:
                home[path] = floor
            else:
                unwritten.append(path)
    states = sorted(home, key=lambda p: (home[p], p))
    walk = []
    for floor in sorted(touch):
        leaves = [p for p in touch[floor] if home.get(p) == floor]
        finds = [p for p in touch[floor] if p in home and home[p] < floor]
        if leaves or finds:
            walk.append((floor, leaves, finds))
    return {'states': states, 'home': home, 'walk': walk, 'how': how, 'unwritten': unwritten,
            'stores': {k: v['floor'] for k, v in stores.items()}}


def opera_layer(names):
    """The opera's journey (commons/data/opera/journey.json; Palle, 19 November 2026: "the story of discovering what
    forms are possible, what topologies, what spaces, bodies, organizational structures and their edges"): one stop
    for a floor, each naming which of the six words it is about and the outline entries it touches. Read only.
    None when the file is not here."""
    path = ROOT / 'commons/data/opera/journey.json'
    if not path.is_file():
        return None
    doc = json.loads(read('commons/data/opera/journey.json'))
    words = list(doc.get('six') or {})
    found = []

    def look(node):
        if isinstance(node, dict):
            if isinstance(node.get('map'), str) and isinstance(node.get('touches'), list) and 'finds' in node:
                found.append(node)
                return
            for v in node.values():
                look(v)
        elif isinstance(node, list):
            for v in node:
                look(v)
    look(doc.get('acts'))
    stops = [{'floor': names.index(x['map']), 'map': x['map'], 'finds': [w for w in x.get('finds') or []],
              'touches': len(x['touches'])} for x in found if x['map'] in names]
    return {'words': words, 'six': doc.get('six') or {}, 'stops': stops, 'all': len(found),
            'off': [x['map'] for x in found if x['map'] not in names],
            'silent': [n for n in names if n not in {x['map'] for x in found}],
            'in_order': [x['floor'] for x in stops] == sorted(x['floor'] for x in stops),
            'unknown': sorted({w for x in stops for w in x['finds'] if w not in words})}


# Tallies and rosters: how many, and which ones. No law holds such a number in place and nobody decided it, so it is
# not a theorem (Antigravity and Codex-OneSkin, forum 261208-gdaep). The generator still writes each as a Lean
# statement, then takes it out of the file and keeps it, dated, in COUNTS_FILE. What stays in Lean: a statement
# that a walk closes or where it first breaks or what it lacks; a statement over all the data ("every", "no",
# "only"); an equality of two terms; and the few rosters a decision of Palle's stands on.
COUNTS_FILE = 'formal/knowledge_tree_counts.json'
COUNTS = (
    'works_that_stand_early', 'early_and_excused', 'said_and_run_across_the_terms',
    'how_many_can_be_taken_and_how_many_are_moved', 'where_the_motion_comes_from', 'all_the_chance_in_the_terms',
    'the_engines_given_no_number',
    'the_cards_unfolded', 'the_cards_that_are_lent_nothing', 'said_to_come_from_nothing',
    'the_cards_that_run_all_they_are_said_to_be_made_from', 'the_cards_that_run_nothing_they_are_said_to_be_made_from',
    'the_first_number_given_to_an_engine', 'what_the_engine_called_hand_drives', 'the_halls_that_descend_from_the_trace',
    'the_cards_each_source_moves', 'the_cards_where_something_falls', 'the_draws_before_the_chance_card',
    'where_each_word_is_first_found', 'where_the_opera_first_finds_the_body', 'the_stops_touched_less_than_twice',
)
UNSAID = {
    'works_that_stand_early': 'How many placed works stand on a floor before the concept of their kind is introduced.',
    'early_and_excused': 'How many of the works that stand early a declared exception excuses.',
}


def lift_counts(lines, names):
    """Take the named statements out of the Lean text. Returns the lines that stay, and for each statement taken
    its sentence and its Lean text."""
    out, taken, i = [], {}, 0
    while i < len(lines):
        m = re.match(r'theorem (\w+)', lines[i])
        if not (m and m.group(1) in names):
            out.append(lines[i])
            i += 1
            continue
        j = i
        while ':= by' not in lines[j] and not lines[j].rstrip().endswith(':= rfl'):
            j += 1
        if lines[j].rstrip().endswith(':= by'):
            j += 1
        doc = []
        for _ in range(2):                      # a docstring and a `set_option ... in`, in either order
            if out and out[-1].startswith('set_option') and out[-1].rstrip().endswith(' in'):
                out.pop()
            elif out and out[-1].rstrip().endswith('-/'):
                k = len(out) - 1
                while k > 0 and not out[k].lstrip().startswith('/--'):
                    k -= 1
                if out[k].lstrip().startswith('/--'):
                    doc = out[k:]
                    del out[k:]
        said = ' '.join(x.strip() for x in doc).strip()
        said = re.sub(r'^/--\s*|\s*-/$', '', said)
        taken[m.group(1)] = {'says': said or UNSAID.get(m.group(1), ''),
                             'lean': [x.rstrip() for x in lines[i:j + 1]]}
        import textwrap
        note = 'A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: %s' % taken[m.group(1)]['says']
        out.extend('-- ' + x for x in textwrap.wrap(note, 114, subsequent_indent='   '))
        i = j + 1
    return out, taken


def counts_moved(taken):
    """Compare this run's counts with the dated record. Returns (lines to print, the old record or None)."""
    try:
        old = json.loads(read(COUNTS_FILE))
    except (OSError, ValueError):
        return ['counts: no dated record yet at %s' % COUNTS_FILE], None
    was, said = old.get('counts', {}), []
    stamp = '%s at %s' % (old.get('read_on', '?'), old.get('head', '?'))
    for name in taken:
        if name not in was:
            said.append('  COUNT NEW since %s: %s' % (stamp, name))
        elif was[name].get('lean') != taken[name]['lean']:
            said.append('  COUNT MOVED since %s: %s' % (stamp, name))
            said.append('      was  ' + ' '.join(x.strip() for x in was[name].get('lean', []))[:300])
            said.append('      is   ' + ' '.join(x.strip() for x in taken[name]['lean'])[:300])
    for name in was:
        if name not in taken:
            said.append('  COUNT GONE since %s: %s' % (stamp, name))
    head = ['counts: %d kept as a dated record (%s); %s' % (
        len(taken), stamp, 'none moved' if not said else '%d line%s below' % (len(said), '' if len(said) == 1 else 's'))]
    return head + said, old


def write_counts(taken):
    import datetime
    import subprocess

    def git(*args):
        try:
            return subprocess.run(['git', '-C', str(ROOT)] + list(args), capture_output=True, text=True,
                                  encoding='utf-8', timeout=120).stdout
        except (OSError, subprocess.SubprocessError):
            return ''
    head = git('rev-parse', '--short', 'HEAD').strip() or 'unknown'
    dirty = [x for x in git('status', '--porcelain', '--', 'commons', 'formal', 'doc/book', 'tools').splitlines() if x.strip()]
    record = {
        'what': 'Tallies and rosters read from Ada Research by formal/build_knowledge_tree.py. They are not theorems: '
                'no law holds one in place and nobody decided it. Each is a Lean statement over the data in '
                'formal/AdaKnowledgeTree.lean with the value the generator computed on the day below. '
                'Quote one only with the commit beside it. `python formal/build_knowledge_tree.py --counts` says which have moved.',
        'read_on': datetime.date.today().isoformat(),
        'head': head,
        'tree': 'as committed' if not dirty else '%d files under commons/, formal/, doc/book/ and tools/ differ from that commit, '
                                                 'so these counts belong to the working tree, not to the commit' % len(dirty),
        'counts': taken,
    }
    write_checked(ROOT / COUNTS_FILE, json.dumps(record, indent=1, ensure_ascii=False) + '\n')


def run_the_kernel():
    """--check: the laws, then the generated file, then the bridge if it is there. Compiled files go to build/lean
    (ignored by git), which is where formal/README.md puts them too."""
    import shutil
    import subprocess
    lean = shutil.which('lean') or str(Path.home() / '.elan/bin/lean.exe')
    build = ROOT / 'build/lean'
    build.mkdir(parents=True, exist_ok=True)
    steps = [('the laws', 'KnowledgeTreeLaws'), ('the tree', 'AdaKnowledgeTree')]
    if (ROOT / 'formal/AdaBridge.lean').is_file() and (ROOT / 'formal/AdaQueerLogic.lean').is_file():
        steps += [('the outside', 'AdaQueerLogic'), ('the bridge', 'AdaBridge')]
    env = dict(os.environ, LEAN_PATH=str(build))
    worst = 0
    for label, module in steps:
        done = subprocess.run([lean, '-o', str(build / (module + '.olean')), 'formal/%s.lean' % module], cwd=str(ROOT),
                              env=env, capture_output=True, text=True, encoding='utf-8', errors='replace')
        text = done.stdout + done.stderr
        print('%-12s formal/%s.lean: exit %d, %d error line%s, sorry %s; %d statements on no axioms, %d on standard axioms' % (
            label, module, done.returncode, text.count(': error'), '' if text.count(': error') == 1 else 's',
            'YES' if 'sorryAx' in text else 'none', text.count('does not depend on any axioms'), text.count('depends on axioms:')))
        odd = sorted({a for line in text.splitlines() if 'depends on axioms:' in line
                      for a in re.findall(r'[\w\.]+', line.split('depends on axioms:')[1])} - {'propext', 'Classical.choice', 'Quot.sound'})
        if odd:
            print('             axioms beyond the standard three: %s' % ', '.join(odd))
        if done.returncode:
            for line in [x for x in text.splitlines() if ': error' in x][:6]:
                print('             ' + line[:240])
            worst = 1
    return worst


def main():
    del BLIND[:]
    try:
        law_names = [n for kind, n in DECLARED.findall(read(LAWS_FILE)) if kind == 'theorem']
    except OSError:
        law_names = []
        BLIND.append('the laws: %s is not there, and the generated file imports it' % LAWS_FILE)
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
    w('import KnowledgeTreeLaws')
    w('')
    w('/-!')
    w('# Ada Research as a dependent knowledge tree')
    w('')
    w('Written by `formal/build_knowledge_tree.py` from the repository as it stands; do not edit by hand.')
    w('The laws it applies are in `formal/KnowledgeTreeLaws.lean`, which is written by hand and holds no data.')
    w('This file holds the data and what follows from it. Check both (Lean 4 core only, no Mathlib):')
    w('')
    w('    python formal/build_knowledge_tree.py --check')
    w('')
    w('The principle (Palle, 2026-12-08): a thing is introduced and placed before it is used. A world that runs')
    w('at all already uses things nothing in it introduced. Those are the GIVENS below; `anomalies` finds them')
    w('from the walk itself, and a world runs on a base exactly when the base holds them (`closed_iff_anomalies_given`).')
    w('')
    w('0. THE LAWS are not in this file. `closed_iff_introduced_before_used`: the check this file runs decides')
    w('   exactly the principle. `a_track_that_keeps_its_sources_closes` and `a_closing_track_keeps_the_one_home`:')
    w('   a track is the least walk that closes and contains its hall. `closed_walks_in_any_order`: walks that')
    w('   close can follow each other in any order. `a_pass_never_closes_a_gap`: doing a thing never opens a gap.')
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
    w('6. WHAT AN ACTION LEAVES BEHIND. The files a visitor\'s own action writes in one hall and a later hall')
    w('   finds, read from the tutorials; the tracks walked again on that second relation.')
    w('')
    w('NOT HERE: tallies and rosters (how many engines are seeded, which cards run all they are said to be made')
    w('from). No law holds such a number in place and nobody decided it, so it is not stated as a theorem. Each')
    w('is kept with its date and the commit it was read at in `formal/knowledge_tree_counts.json`, and the')
    w('generator says when one has moved. Quote one only with that commit beside it.')
    w('')
    w('%d halls, %d names, %d of them given.' % (len(halls), len(symbols), len(given_list)))
    w('-/')
    w('')
    w('namespace AdaTree')
    w('')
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
    repaired_tracks = {}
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
                repaired_tracks[low] = list(repaired)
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
        BLIND.append('the concepts: commons/data/ontological_introduction_table.json or tools/build_runner_manifest.py is not in '
                     'this checkout (both are untracked), so the whole section and its statements would be left out')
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
        BLIND.append('the works tree: commons/void/capacity-artifacts.json is not in this checkout, so its section would be left out')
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
        BLIND.append('the grammar: tools/grammar.py or commons/modular/grammar.json is not in this checkout, so the cards, the terms, '
                     'what moves and both axes would be left out')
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

        # ------------------------------------------------------------ the cards as terms: what is said
        late = []
        KEYWORDS = {'at', 'from', 'have', 'show', 'fun', 'end', 'open', 'in', 'do', 'then', 'else', 'if', 'let', 'where',
                    'with', 'by', 'match', 'instance', 'structure', 'inductive', 'theorem', 'def', 'local', 'private',
                    'section', 'namespace', 'variable', 'universe', 'import', 'export', 'mutual', 'deriving', 'class',
                    'abbrev', 'macro', 'syntax', 'notation', 'for', 'unless', 'return', 'try', 'catch', 'finally',
                    'mut', 'calc', 'suffices', 'using', 'extends', 'nomatch', 'nofun', 'this', 'true', 'false',
                    'forall', 'exists', 'Type', 'Sort', 'Prop', 'attribute', 'example', 'axiom', 'opaque', 'unsafe',
                    'partial', 'protected', 'noncomputable', 'termination_by', 'decreasing_by', 'omit', 'include'}

        def lean_ident(name):
            return name if re.fullmatch(r'[A-Za-z_][A-Za-z0-9_]*', name) and name not in KEYWORDS else '«%s»' % name

        g_said, g_lent = gram['said'], gram['lent']
        said_names = [s['term'] for s in g_said]
        clash = (set(g_ops) & set(said_names)) | (set(g_ops) & set(g_lent)) | (set(g_lent) & set(said_names))
        said_cards = [s for s in g_said if s['card']]
        if clash:
            late.append('  the cards as terms: skipped, one name is two things: %s' % ', '.join(sorted(clash)))
        elif said_cards:
            by_term = {s['term']: s for s in g_said}
            census = {}

            def unfold(t):
                if t not in census:
                    s = by_term[t]
                    points = operations = depth = 0
                    took, stands, rooted = [], True, bool(s['parts']) or s['op'] == 'genesis'
                    for kind, f in s['parts']:
                        if kind == 'lent':
                            took.append(f)
                        elif kind == 'unmet':
                            stands = False
                        else:
                            p, o, dd, l, st, ro = unfold(f)
                            points, operations, depth = points + p, operations + o, max(depth, dd)
                            took, stands, rooted = took + l, stands and st, rooted and ro
                    if s['card']:
                        points, operations, depth = points + (1 if s['op'] == 'genesis' else 0), operations + 1, depth + 1
                    census[t] = (points, operations, depth, took, stands, rooted)
                return census[t]

            for s in g_said:
                unfold(s['term'])
            waiting = [s['term'] for s in said_cards if not census[s['term']][4]]
            rootless = [s['term'] for s in said_cards if not census[s['term']][5]]
            unlent = [s['term'] for s in said_cards if not census[s['term']][3]]
            cardless = [s['term'] for s in g_said if not s['card']]
            w('/-! ## The cards as terms: what is said')
            w('')
            w('Every placed card written as a term of Lean (Palle, 2026-11-08: "a short sentence and the formula"): the')
            w('card\'s own operation applied to the term\'s own `from` list, kept as written, repeats and all, so a triangle is')
            w('`closure [line, line, line]`. A term that has no card and stands inside one is `uncarded [...]` (%d of them).' % len(cardless))
            w('A term with no card and no `from` is LENT: the said tree takes it, and nothing in it makes it (%s).' % (', '.join(g_lent) or 'none'))
            w('')
            w('Each `def` below can name only a `def` above it. That is Lean\'s own rule, and it is the principle: nothing')
            w('is used before it is introduced. Where the data would name a card that stands later, or nowhere, the')
            w('generator writes `unmet "name"`, so that the file still reads and a statement can say whether there is one.')
            w('')
            w('The comment beside each card is its formula as written. The term is the data. Where they differ, both show.')
            w('-/')
            w('')
            w('/-- The operations of the grammar. -/')
            w('inductive Op where')
            for line in wrapped(['| ' + lean_ident(o) for o in g_ops], 110, '  '):
                w(line.replace(',', ''))
            w('  deriving DecidableEq')
            w('')
            if g_lent:
                w('/-- What the said tree takes and nothing in it makes. -/')
                w('inductive Lent where')
                w('  ' + ' '.join('| ' + lean_ident(x) for x in g_lent))
                w('  deriving DecidableEq')
                w('')
            w('/-- A form as it is said. -/')
            w('inductive Form where')
            if g_lent:
                w('  | lent : Lent → Form               -- taken, made by nothing')
            w('  | unmet : String → Form            -- a card that does not stand above')
            w('  | uncarded : List Form → Form      -- a term without a card: its parts, and no new operation')
            w('  | made : Op → List Form → Form     -- a card: one operation applied to parts')
            w('')
            w('/-- So that a card reads as its formula does: `extension [point]`. -/')
            w('instance : CoeFun Op (fun _ => List Form → Form) := ⟨Form.made⟩')
            if g_lent:
                w('instance : Coe Lent Form := ⟨Form.lent⟩')
            w('')
            lent_arm = (lambda value: ['    | .lent _ => %s' % value]) if g_lent else (lambda value: [])
            for name, kind, leaf, unc, made, nil, cons, doc in (
                    ('points', 'Nat', '0', 'Form.pointsAll parts', '(if op = Op.genesis then 1 else 0) + Form.pointsAll parts',
                     '0', 'f.points + Form.pointsAll rest', 'How many points a form is, unfolded all the way down.'),
                    ('operations', 'Nat', '0', 'Form.operationsAll parts', '1 + Form.operationsAll parts',
                     '0', 'f.operations + Form.operationsAll rest', 'How many times a card\'s operation is applied inside it.'),
                    ('depth', 'Nat', '0', 'Form.depthAll parts', '1 + Form.depthAll parts',
                     '0', 'Nat.max f.depth (Form.depthAll rest)', 'The longest chain of cards from the form down to a point.')):
                op_name = '_' if name != 'points' else 'op'
                w('mutual')
                w('  /-- %s -/' % doc)
                w('  def Form.%s : Form → %s' % (name, kind))
                for line in lent_arm(leaf):
                    w(line)
                w('    | .unmet _ => %s' % leaf)
                w('    | .uncarded parts => %s' % unc)
                w('    | .made %s parts => %s' % (op_name, made))
                w('  def Form.%sAll : List Form → %s' % (name, kind))
                w('    | [] => %s' % nil)
                w('    | f :: rest => %s' % cons)
                w('end')
                w('')
            if g_lent:
                w('mutual')
                w('  /-- What a form is lent, wherever inside it. -/')
                w('  def Form.lentIn : Form → List Lent')
                w('    | .lent l => [l]')
                w('    | .unmet _ => []')
                w('    | .uncarded parts => Form.lentInAll parts')
                w('    | .made _ parts => Form.lentInAll parts')
                w('  def Form.lentInAll : List Form → List Lent')
                w('    | [] => []')
                w('    | f :: rest => f.lentIn ++ Form.lentInAll rest')
                w('end')
                w('')
            w('mutual')
            w('  /-- No part of it, at any depth, is a card that does not stand above. -/')
            w('  def Form.standsOnWhatIsAbove : Form → Bool')
            for line in lent_arm('true'):
                w(line)
            w('    | .unmet _ => false')
            w('    | .uncarded parts => Form.standsAll parts')
            w('    | .made _ parts => Form.standsAll parts')
            w('  def Form.standsAll : List Form → Bool')
            w('    | [] => true')
            w('    | f :: rest => f.standsOnWhatIsAbove && Form.standsAll rest')
            w('end')
            w('')
            w('mutual')
            w('  /-- Nothing in it is made from no parts, except by genesis. -/')
            w('  def Form.rooted : Form → Bool')
            for line in lent_arm('true'):
                w(line)
            w('    | .unmet _ => true')
            w('    | .uncarded parts => !parts.isEmpty && Form.rootedAll parts')
            w('    | .made op parts => (!parts.isEmpty || op == Op.genesis) && Form.rootedAll parts')
            w('  def Form.rootedAll : List Form → Bool')
            w('    | [] => true')
            w('    | f :: rest => f.rooted && Form.rootedAll rest')
            w('end')
            w('')
            w('namespace Said')
            w('open Op%s' % (' Lent' if g_lent else ''))
            w('')
            for s in g_said:
                parts = ', '.join('.unmet "%s"' % f if kind == 'unmet' else lean_ident(f) for kind, f in s['parts'])
                head = lean_ident(s['op']) if s['card'] else '.uncarded'
                line = 'def %s : Form := %s [%s]' % (lean_ident(s['term']), head, parts)
                if s['card']:
                    w('%s  -- %s' % (line.ljust(72), plain(s['formula'])))
                else:
                    w(line)
            w('')
            w('end Said')
            w('')
            w('/-- The placed cards in the order they are met, numbered as in `cardTree`. -/')
            w('def theCards : List (Nat × Form) := [')
            lines.extend(wrapped(['(%d, Said.%s)' % (card_id[s['term']], lean_ident(s['term'])) for s in said_cards]))
            w(']')
            w('')
            w('set_option maxRecDepth 100000 in')
            if not waiting:
                w('/-- Every card is made only of what stands above it, all the way down. -/')
                w('theorem every_card_names_only_what_stands_above_it :')
                w('    theCards.all (fun c => c.2.standsOnWhatIsAbove) = true := by decide +kernel')
                rests.append('every_card_names_only_what_stands_above_it')
            else:
                w('/-- The cards that hold a card which does not stand above them: %s. -/' % ', '.join(waiting))
                w('theorem the_cards_that_wait_for_a_card :')
                w('    (theCards.filter (fun c => !c.2.standsOnWhatIsAbove)).map (·.1) = %s := by decide +kernel' % lean_list(card_id[t] for t in waiting))
                rests.append('the_cards_that_wait_for_a_card')
            w('')
            w('set_option maxRecDepth 100000 in')
            if not rootless:
                w('/-- Only genesis makes from nothing: every other card, and every cardless term inside one, has parts. -/')
                w('theorem only_genesis_makes_from_nothing : theCards.all (fun c => c.2.rooted) = true := by decide +kernel')
                rests.append('only_genesis_makes_from_nothing')
            else:
                w('/-- The cards that hold something made from no parts by an operation other than genesis: %s. -/' % ', '.join(rootless))
                w('theorem the_cards_that_make_from_nothing :')
                w('    (theCards.filter (fun c => !c.2.rooted)).map (·.1) = %s := by decide +kernel' % lean_list(card_id[t] for t in rootless))
                rests.append('the_cards_that_make_from_nothing')
            w('')
            w('set_option maxRecDepth 100000 in')
            w('/-- Each card unfolded: how many points it is, how many operations, how deep. -/')
            w('theorem the_cards_unfolded :')
            w('    theCards.map (fun c => (c.2.points, c.2.operations, c.2.depth)) = [')
            for i, s in enumerate(said_cards):
                p, o, dd = census[s['term']][:3]
                w('      (%d, %d, %d)%s  -- %s' % (p, o, dd, ',' if i < len(said_cards) - 1 else ' ', s['term']))
            w('    ] := by decide +kernel')
            w('')
            rests.append('the_cards_unfolded')
            if g_lent:
                w('set_option maxRecDepth 100000 in')
                w('/-- The cards that are points and operations and nothing else (%d of %d): nothing lent, at any depth. -/' % (len(unlent), len(said_cards)))
                w('theorem the_cards_that_are_lent_nothing :')
                w('    (theCards.filter (fun c => c.2.lentIn.isEmpty)).map (·.1) = [')
                lines.extend(wrapped([str(card_id[t]) for t in unlent], indent='      '))
                w('    ] := by decide +kernel')
                w('')
                rests.append('the_cards_that_are_lent_nothing')
                if 'cube' in by_term and by_term['cube']['card']:
                    p, o, dd, took = census['cube'][:4]
                    w('set_option maxRecDepth 100000 in')
                    w('/-- The cube as it is said: %d points, %d operations, %d deep, %s. -/' % (
                        p, o, dd, 'nothing lent' if not took else 'lent ' + ', '.join(dict.fromkeys(took))))
                    w('theorem the_cube_as_it_is_said :')
                    w('    (Said.cube.points, Said.cube.operations, Said.cube.depth, Said.cube.lentIn) = (%d, %d, %d, [%s]) := by' % (
                        p, o, dd, ', '.join('Lent.' + lean_ident(x) for x in took)))
                    w('  decide +kernel')
                    w('')
                    rests.append('the_cube_as_it_is_said')
            late.append('  the cards as terms: %d cards and %d cardless terms inside them; lent: %s; waiting for a card: %s; made from nothing but by genesis: %s' % (
                len(said_cards), len(cardless), ', '.join(g_lent) or 'nothing', ', '.join(waiting) or 'none', ', '.join(rootless) or 'none'))
            late.append('    lent nothing: %d of %d; largest: %s' % (len(unlent), len(said_cards), ', '.join(
                '%s %d points %d operations' % (t, census[t][0], census[t][1])
                for t in sorted((s['term'] for s in said_cards), key=lambda t: -census[t][1])[:3])))

        # ------------------------------------------------------------ what is said and what runs
        g_things = gram['things']
        if g_things is None:
            late.append('  said and run: skipped (tools/modular_path.py is not here)')
        else:
            g_prims, g_strangers, g_engines = gram['primitives'], gram['strangers'], gram['engines']
            place = {t['term']: i for i, t in enumerate(g_things)}
            for i, p in enumerate(g_prims):
                place['p:' + p] = 1000 + i
            for i, f in enumerate(g_strangers):
                place[f] = 2000 + i
            label = {v: k[2:] if k.startswith('p:') else k for k, v in place.items()}
            said_walk = [(place[t['term']], [place[t['term']]], [place[f] for f in t['said']]) for t in g_things]
            run_walk = [(place[t['term']], [place[t['term']]],
                         [place[f] for f in t['runs']] + [place['p:' + p] for p in t['takes']]) for t in g_things]
            said_gap = first_gap([], said_walk)
            run_takes = distinct(anomalies_of(run_walk))
            early = [x for x in run_takes if x < 1000]
            from_nothing = [t for t in g_things if not t['said']]
            with_from = [t for t in g_things if t['said']]
            all_run = [t for t in with_from if all(f in t['runs'] for f in t['said'])]
            none_run = [t for t in with_from if not any(f in t['runs'] for f in t['said'])]
            by_rule = [t for t in g_things if not t['runs'] and not t['takes']]
            rule_ops = {}
            for t in by_rule:
                rule_ops[t['top']] = rule_ops.get(t['top'], 0) + 1
            card_things = [t for t in g_things if t['card']]
            w('/-! ## What is said and what runs')
            w('')
            w('`commons/modular/terms.json` gives every term twice. `from` is what the thing is SAID to be made of: the')
            w('knowledge tree. `build` is what `commons/modular/composite.gd` composes when the thing is made: other terms')
            w('(`t`) and the primitives of the engine (`p`). Palle, 2026-12-08: "in a world there are already anomalies for')
            w('the world to exist and run at all."')
            w('')
            w('%d terms in the lesson order of `tools/modular_path.py` (a topological order of `from`; Palle, 2026-10-23:' % len(g_things))
            w('"the reason for this is also to sculpt out the tutorial path"). A term\'s number is its place in that order.')
            w('')
            w('THE PRIMITIVES, in the order the builds first name them')
            w('  ' + ', '.join('%d %s' % (1000 + i, p) for i, p in enumerate(g_prims)))
            w('THE ENGINES, in the order the builds first name them')
            w('  ' + ', '.join('%d %s' % (3000 + i, k) for i, k in enumerate(g_engines)))
            if g_strangers:
                w('NAMED, AND NO TERM')
                w('  ' + ', '.join('%d %s' % (2000 + i, f) for i, f in enumerate(g_strangers)))
            w('-/')
            w('')
            w('/-- One term, as the file gives it twice. -/')
            w('structure Thing where')
            w('  n : Nat             -- its place in the lesson order')
            w('  said : List Nat     -- the terms it is made `from`')
            w('  runs : List Nat     -- the terms its `build` names')
            w('  takes : List Nat    -- the primitives its `build` names')
            w('  drives : List Nat   -- the kinds of engine its `build` names: what moves it')
            w('')
            w('def things : List Thing := [')
            for i, t in enumerate(g_things):
                w('  ⟨%d, %s, %s, %s, %s⟩%s  -- %s%s' % (
                    place[t['term']], lean_list(place[f] for f in t['said']), lean_list(place[f] for f in t['runs']),
                    lean_list(place['p:' + p] for p in t['takes']), lean_list(3000 + g_engines.index(k) for k in t['drives']),
                    ',' if i < len(g_things) - 1 else '', t['term'],
                    ' (card)' if t['card'] else ''))
            w(']')
            w('')
            w('/-- The knowledge tree: each term introduces itself and uses what it is said to be made from. -/')
            w('def saidWalk : List Hall := things.map (fun t => ⟨t.n, [t.n], t.said⟩)')
            w('')
            w('/-- The running world: each term introduces itself and uses what its build names. -/')
            w('def runWalk : List Hall := things.map (fun t => ⟨t.n, [t.n], t.runs ++ t.takes⟩)')
            w('')
            w('set_option maxRecDepth 100000 in')
            if said_gap is None:
                w('/-- What is said closes over nothing: every term is said to be made of terms before it. -/')
                w('theorem what_is_said_runs_on_nothing : Closed [] saidWalk := by decide +kernel')
                rests.append('what_is_said_runs_on_nothing')
            else:
                w('/-- What is said first breaks at `%s`, said to be made from `%s`. -/' % (label[said_gap[0]], label[said_gap[1]]))
                w('theorem what_is_said_first_breaks : firstGap [] saidWalk = some (%d, %d) := by decide +kernel' % said_gap)
                rests.append('what_is_said_first_breaks')
            w('')
            w('set_option maxRecDepth 100000 in')
            w('/-- The terms said to be made from nothing: %s. -/' % ', '.join(t['term'] for t in from_nothing))
            w('theorem said_to_come_from_nothing :')
            w('    (things.filter (fun t => t.said.isEmpty)).map (·.n) = %s := by decide +kernel' % lean_list(place[t['term']] for t in from_nothing))
            w('')
            rests.append('said_to_come_from_nothing')
            taken_words = 'the primitives %s' % ', '.join(label[x] for x in run_takes if x >= 1000)
            if early:
                taken_words += '; and the term%s %s, which a build names before the lesson order reaches it' % (
                    '' if len(early) == 1 else 's', ', '.join('`%s`' % label[x] for x in early))
            w('/-- What the running world takes that no term before it has made, in the order met:')
            w('    %s. -/' % taken_words)
            w('def runGivens : List Nat := %s' % lean_list(run_takes))
            w('')
            w('set_option maxRecDepth 100000 in')
            w('/-- The run turns up exactly that list, each once: %d primitives%s. -/' % (
                len(run_takes) - len(early), '' if not early else ' and %d term%s taken early' % (len(early), '' if len(early) == 1 else 's')))
            w('theorem all_the_running_world_takes : distinctFrom [] (anomalies runWalk) = runGivens := by decide +kernel')
            w('')
            w('set_option maxRecDepth 100000 in')
            w('theorem the_running_world_takes_exactly_these :')
            w('    (anomalies runWalk).all runGivens.contains = true ∧ runGivens.all (anomalies runWalk).contains = true := by')
            w('  decide +kernel')
            w('')
            w('/-- The world runs on a base exactly when the base holds all %d. What is said needs none of them. -/' % len(run_takes))
            w('theorem the_running_world_runs_exactly_on_them (base : List Nat) :')
            w('    Closed base runWalk ↔ ∀ g, g ∈ runGivens → g ∈ base := by')
            w('  rw [closed_iff_anomalies_given]')
            w('  have same := the_running_world_takes_exactly_these')
            w('  constructor')
            w('  · intro all g isGiven')
            w('    exact all g (by simpa using List.all_eq_true.mp same.2 g isGiven)')
            w('  · intro all u isAnomaly')
            w('    exact all u (by simpa using List.all_eq_true.mp same.1 u isAnomaly)')
            w('')
            rests += ['all_the_running_world_takes', 'the_running_world_takes_exactly_these', 'the_running_world_runs_exactly_on_them']
            w('/-- Its build names every term it is said to be made from. -/')
            w('def Thing.runsAllItSays (t : Thing) : Bool := !t.said.isEmpty && t.said.all t.runs.contains')
            w('')
            w('/-- Its build names none of the terms it is said to be made from. -/')
            w('def Thing.runsNoneItSays (t : Thing) : Bool := !t.said.isEmpty && t.said.all (fun s => !t.runs.contains s)')
            w('')
            w('/-- Its build names no term and no primitive: a field, a rewriting rule, an engine, or a study whose')
            w('    source comes as an argument (by the first word of the build: %s). -/' % ', '.join(
                '%s %d' % (k, v) for k, v in sorted(rule_ops.items(), key=lambda kv: -kv[1])))
            w('def Thing.buildNamesNothing (t : Thing) : Bool := t.runs.isEmpty && t.takes.isEmpty')
            w('')
            w('/-- The placed cards, by their place in the lesson order. -/')
            w('def cardPlaces : List Nat := [')
            lines.extend(wrapped([str(place[t['term']]) for t in card_things]))
            w(']')
            w('')
            w('set_option maxRecDepth 100000 in')
            w('/-- Of the %d terms said to be made from something, %d name all of it in their build and %d name none' % (
                len(with_from), len(all_run), len(none_run)))
            w('    of it. %d builds name no term and no primitive. -/' % len(by_rule))
            w('theorem said_and_run_across_the_terms :')
            w('    ((things.filter (fun t => !t.said.isEmpty)).length, (things.filter Thing.runsAllItSays).length,')
            w('     (things.filter Thing.runsNoneItSays).length, (things.filter Thing.buildNamesNothing).length)')
            w('      = (%d, %d, %d, %d) := by decide +kernel' % (len(with_from), len(all_run), len(none_run), len(by_rule)))
            w('')
            rests.append('said_and_run_across_the_terms')
            for name, chosen, doc in (
                    ('the_cards_that_run_all_they_are_said_to_be_made_from', [t for t in all_run if t['card']], 'runsAllItSays'),
                    ('the_cards_that_run_nothing_they_are_said_to_be_made_from', [t for t in none_run if t['card']], 'runsNoneItSays')):
                w('set_option maxRecDepth 100000 in')
                w('/-- %d of the %d placed cards: %s. -/' % (len(chosen), len(card_things), ', '.join(t['term'] for t in chosen)))
                w('theorem %s :' % name)
                w('    (things.filter (fun t => cardPlaces.contains t.n && t.%s)).map (·.n) = [' % doc)
                lines.extend(wrapped([str(place[t['term']]) for t in chosen], indent='      '))
                w('    ] := by decide +kernel')
                w('')
                rests.append(name)
            for term, name, doc in (('cube', 'the_cube_as_it_runs', 'The cube'), ('black_point', 'the_black_point_as_it_runs', 'The black point')):
                if term not in place:
                    continue
                t = g_things[place[term]]
                w('set_option maxRecDepth 100000 in')
                w('/-- %s. Said: %s. Its build names %s, and takes %s. -/' % (
                    doc, ', '.join(t['said']) or 'nothing', ', '.join(t['runs']) or 'no term', ', '.join(t['takes']) or 'no primitive'))
                w('theorem %s :' % name)
                w('    (things.filter (fun t => t.n == %d)).map (fun t => (t.said, t.runs, t.takes)) = [(%s, %s, %s)] := by' % (
                    place[term], lean_list(place[f] for f in t['said']), lean_list(place[f] for f in t['runs']),
                    lean_list(place['p:' + p] for p in t['takes'])))
                w('  decide +kernel')
                w('')
                rests.append(name)
            # what moves, and what it is given: every engine as a build writes it
            g_movers, kern = gram['movers'], gram['kernel']
            # the readings of the kernel's source that the statements below stand on: say so when one comes back empty
            named_kinds = list(dict.fromkeys(m['kind'] for m in g_movers))
            if named_kinds and not kern['files']:
                BLIND.append('what moves: no kernel engine file could be read (%s)' % ', '.join(KERNEL_ENGINES))
            strangers_k = [k for k in named_kinds if kern['files'] and k not in kern['words']]
            if strangers_k:
                BLIND.append('what moves: a build names the engine kind%s %s and no kernel engine file has that word: '
                             'this reading does not know what moves it' % ('' if len(strangers_k) == 1 else 's', ', '.join(strangers_k)))
            if named_kinds and kern['files'] and not kern['frees']:
                BLIND.append('what moves: could not read which kinds free the bodies (the branch of mod_behaviour.gd that '
                             'calls _free_the_bodies no longer reads as it did): `fallers` would come out empty')
            if 'hand' in named_kinds and kern['files'] and kern['hand_path'] is None and not kern['hand_reads']:
                BLIND.append('what moves: a build names the engine `hand`, and neither its written path (_hand_path) nor its '
                             'reading of a controller (_hand_near) was found in mod_behaviour.gd: `tracers` would come out empty')
            if kern['inputs'] and not kern['hand_reads']:
                # two readings of one fact: a device is named in the kernel, and the function expected to read it was not found
                BLIND.append('what moves: the kernel names an input device (%s) and the reading did not find the engine that '
                             'reads it (_hand_near renamed or reshaped?): `tracers` would come out empty' % ', '.join(kern['inputs'][:4]))
            kind_id = {k: 3000 + i for i, k in enumerate(g_engines)}
            per_kind = [(k, sum(1 for m in g_movers if m['kind'] == k),
                         sum(1 for m in g_movers if m['kind'] == k and m['numbers'] == 0)) for k in g_engines]
            seeded = [m for m in g_movers if m['seed'] is not None]
            seeded_kinds = [k for k in g_engines if any(m['kind'] == k for m in seeded)]
            mixed = [k for k in seeded_kinds if any(m['kind'] == k and m['seed'] is None for m in g_movers)]
            seeds = distinct(m['seed'] for m in seeded)
            most = max(seeds, key=lambda s: sum(1 for m in seeded if m['seed'] == s)) if seeds else None
            keys_of = {k: distinct(key for m in g_movers if m['kind'] == k for key in m['keys']) for k in g_engines}
            first_num = next((m for m in g_movers if m['numbers'] > 0), None)
            bare_before = [m for m in g_movers if m['numbers'] == 0 and (first_num is None or place[m['term']] < place[first_num['term']])]
            opt = lambda v: 'none' if v is None else 'some %d' % v
            w('/-! ### What moves, and what it is given')
            w('')
            w('A term that moves is moved by an engine, and no term makes an engine. A build writes one as a node with a')
            w('`kind`, the thing it moves (`of`), and beside those whatever the engine is given. The table below is every')
            w('such node: %d engines in %d terms, in the lesson order.' % (len(g_movers), len({m['term'] for m in g_movers})))
            w('')
            w('WHAT THE BUILDS WRITE BESIDE EACH KIND')
            for k in g_engines:
                w('  %d %-11s %s' % (kind_id[k], k, ', '.join(keys_of[k]) or 'nothing'))
            w('')
            w('WHAT THE ENGINES DO WITH IT, read from the kernel\'s source when this file was made (commons/modular/:')
            w('%s). A reading of code, not a statement below.' % ', '.join(kern['files']))
            if kern['generators'] and kern['generators'] == kern['seed_lines'] and not kern['unseeded']:
                w('  A seed starts a generator. All %d random generators in those files are seeded from the build\'s `seed`,' % kern['generators'])
                w('  and no line draws from the unseeded global one (`noise` uses its seed as an offset into a fixed hash).')
                w('  The same seed draws the same start again.')
            else:
                w('  The seeds: %d random generators in those files, %d seeded from the build\'s `seed`; lines that draw' % (kern['generators'], kern['seed_lines']))
                w('  from the unseeded global generator: %s.' % (', '.join(kern['unseeded']) or 'none'))
            if kern['frees']:
                w('  %s free the bodies (mod_behaviour.gd:%d): a static body becomes a rigid one, and it falls.' % (
                    ' and '.join('`%s`' % k for k in kern['frees']), kern['frees_line']))
                w('  What pulls it down is the engine\'s gravity. No build gives it a number%s%s.' % (
                    '' if gram['gravity_term'] else ' and no term is called gravity',
                    '' if not gram['gravity_cards'] else '; the word is in the formula of %s' % ', '.join('`%s`' % c for c in gram['gravity_cards'])))
            else:
                w('  Which kinds free the bodies could not be read: mod_behaviour.gd no longer reads as it did.')
            if not kern['inputs']:
                w('  None of these files names a controller, a tracker or an input event.')
            elif not kern['inputs_elsewhere']:
                w('  A controller is named only inside the engine called hand (%s). No other engine reads a body.' % ', '.join(kern['inputs']))
            else:
                w('  Lines outside the engine called hand that name a controller, a tracker or an input event: %s.' % ', '.join(kern['inputs_elsewhere']))
            w('-/')
            w('')
            w('/-- One engine, as a build writes it. -/')
            w('structure Mover where')
            w('  n : Nat              -- the term whose build names it: its place in the lesson order')
            w('  kind : Nat           -- which engine')
            w('  seed : Option Nat    -- the number its chance starts from, when the build writes one')
            w('  period : Option Nat  -- its period in milliseconds, when the build writes one')
            w('  numbers : Nat        -- how many numbers the build writes for it in all, outside the thing it moves')
            w('')
            w('def movers : List Mover := [')
            for i, m in enumerate(g_movers):
                w('  ⟨%d, %d, %s, %s, %d⟩%s  -- %s, %s' % (place[m['term']], kind_id[m['kind']], opt(m['seed']), opt(m['period']),
                                                      m['numbers'], ',' if i < len(g_movers) - 1 else '', m['term'], m['kind']))
            w(']')
            w('')
            w('def engineKinds : List Nat := %s' % lean_list(kind_id[k] for k in g_engines))
            w('')
            w('/-- Given no number at all. -/')
            w('def Mover.bare (m : Mover) : Bool := m.numbers == 0')
            w('')
            w('set_option maxRecDepth 100000 in')
            if not mixed:
                w('/-- A kind draws or it does not. %s carry a seed every time a build names them;' % ', '.join(seeded_kinds))
                w('    the other %d kinds never do. -/' % (len(g_engines) - len(seeded_kinds)))
                w('theorem a_kind_is_seeded_always_or_never :')
                w('    movers.all (fun m => m.seed.isSome == %s.contains m.kind) = true := by decide +kernel' % lean_list(kind_id[k] for k in seeded_kinds))
                rests.append('a_kind_is_seeded_always_or_never')
            else:
                w('/-- The kinds a build sometimes seeds and sometimes does not: %s. -/' % ', '.join(mixed))
                w('theorem the_kinds_seeded_only_sometimes :')
                w('    engineKinds.filter (fun k => movers.any (fun m => m.kind == k && m.seed.isSome) && movers.any (fun m => m.kind == k && m.seed.isNone))')
                w('      = %s := by decide +kernel' % lean_list(kind_id[k] for k in mixed))
                rests.append('the_kinds_seeded_only_sometimes')
            w('')
            if seeds:
                w('set_option maxRecDepth 100000 in')
                w('/-- All the chance the terms hold: %d engines draw, from %d different numbers (in the order met). The' % (len(seeded), len(seeds)))
                w('    number %d starts %d of them. -/' % (most, sum(1 for m in seeded if m['seed'] == most)))
                w('theorem all_the_chance_in_the_terms :')
                w('    ((movers.filter (·.seed.isSome)).length, (movers.filter (fun m => m.seed == some %d)).length,' % most)
                w('     distinctFrom [] (movers.filterMap (·.seed)))')
                w('      = (%d, %d, %s) := by decide +kernel' % (len(seeded), sum(1 for m in seeded if m['seed'] == most), lean_list(seeds)))
                w('')
                rests.append('all_the_chance_in_the_terms')
            w('set_option maxRecDepth 100000 in')
            w('/-- How many engines of each kind, and how many of those are given no number: %s.' % ', '.join(
                '%s %d of %d' % (k, bare, n) for k, n, bare in per_kind if bare))
            w('    Every other engine is given at least one. -/')
            w('theorem the_engines_given_no_number :')
            w('    engineKinds.map (fun k => ((movers.filter (·.kind == k)).length, (movers.filter (fun m => m.kind == k && m.bare)).length))')
            w('      = [%s] := by decide +kernel' % ', '.join('(%d, %d)' % (n, bare) for _, n, bare in per_kind))
            w('')
            rests.append('the_engines_given_no_number')
            if first_num is not None:
                w('set_option maxRecDepth 100000 in')
                w('/-- The first engine a build gives a number: term %d, `%s`, kind %s%s. Before it %d' % (
                    place[first_num['term']], first_num['term'], first_num['kind'],
                    '' if first_num['period'] is None else ', a period of %g seconds' % (first_num['period'] / 1000.0), len(bare_before)))
                w('    engines are given none: %s.%s -/' % (
                    ', '.join('%s (%d, %s)' % (m['term'], place[m['term']], m['kind']) for m in bare_before),
                    '' if not seeded else ' The first seed is at term %d, `%s`.' % (place[seeded[0]['term']], seeded[0]['term'])))
                w('theorem the_first_number_given_to_an_engine :')
                w('    ((movers.find? (fun m => !m.bare)).map (fun m => (m.n, m.kind, m.period)),')
                w('     (movers.find? (·.seed.isSome)).map (fun m => (m.n, m.kind)),')
                w('     (movers.filter (fun m => m.bare && decide (m.n < %d))).map (·.n))' % place[first_num['term']])
                w('      = (some (%d, %d, %s), %s, %s) := by decide +kernel' % (
                    place[first_num['term']], kind_id[first_num['kind']], opt(first_num['period']),
                    'none' if not seeded else 'some (%d, %d)' % (place[seeded[0]['term']], kind_id[seeded[0]['kind']]),
                    lean_list(place[m['term']] for m in bare_before)))
                w('')
                rests.append('the_first_number_given_to_an_engine')
            late.append('  what moves: %d engines in %d terms; seeded kinds %s (%d engines, %d different seeds, %s)%s' % (
                len(g_movers), len({m['term'] for m in g_movers}), ', '.join(seeded_kinds), len(seeded), len(seeds),
                'the seed %s starts %d' % (most, sum(1 for m in seeded if m['seed'] == most)) if seeds else 'none',
                '' if not mixed else '; seeded only sometimes: %s' % ', '.join(mixed)))
            late.append('    given no number: %s; first number at term %s; first seed at term %s' % (
                ', '.join('%s %d of %d' % (k, bare, n) for k, n, bare in per_kind if bare) or 'none',
                'none' if first_num is None else '%d %s (%s)' % (place[first_num['term']], first_num['term'], first_num['kind']),
                'none' if not seeded else '%d %s' % (place[seeded[0]['term']], seeded[0]['term'])))
            late.append('    kernel source: frees the bodies %s; generators %d, seeded from the build %d, unseeded draws %s; input devices named %s' % (
                ', '.join(kern['frees']) or 'not read', kern['generators'], kern['seed_lines'],
                ', '.join(kern['unseeded']) or 'none', ', '.join(kern['inputs']) or 'none'))

            # the engine called hand; and the door a hand can come in by
            if 'hand' in g_engines:
                hand = 3000 + g_engines.index('hand')
                by_hand = [t for t in g_things if 'hand' in t['drives']]
                from_hand = [t for t in g_things if any(f in [h['term'] for h in by_hand] for f in t['said'])]
                counts = sorted(((sum(1 for t in g_things if k in t['drives']), k) for k in g_engines), reverse=True)
                w('/-! ### The engine called hand')
                w('')
                w('Palle, 2026-12-08: "The input of the hand is as important as a reading alongside the algorithm, the body')
                w('input is not an algorithm or a somewhat complex one, the trace introduces something we can not recreate jet."')
                w('')
                w('The builds name %d kinds of engine (by the number of terms each drives: %s).' % (
                    len(g_engines), ', '.join('%s %d' % (k, n) for n, k in counts)))
                w('One of them is called `hand`.')
                w('The seventh pass of this file read that name and said the engine takes its input from outside the file. The')
                curve_words = '%s of a sine and a cosine%s' % (
                    'Points' if kern['hand_points'] is None else '%d points' % kern['hand_points'],
                    '' if kern['hand_loop'] is None else ', walked once every %g seconds' % float(kern['hand_loop']))
                if kern['hand_path'] and kern['hand_reads']:
                    w('eighth pass read the engine, and on the afternoon of 2026-12-08 it did not. It walked a written curve')
                    w('(commons/modular/mod_behaviour.gd:%d):' % kern['hand_line'])
                    w('')
                    w('    pts.append(%s)' % kern['hand_path'])
                    w('')
                    w('%s: the hand\'s NAME, on a curve anyone can draw again.' % curve_words)
                    w('')
                    w('Palle\'s answer was two words: "real hand". Since that evening the engine reads the visitor\'s hand')
                    w('(`_hand_near`, mod_behaviour.gd:%d). While a tracked controller is within reach of the piece, the sphere is' % kern['hand_reads'])
                    w('where the hand is. When the hand has gone the sphere plays back what the hand did, sample for sample%s.' % (
                        '' if kern['hand_rate'] is None else ' (%d a second, the last %g seconds)' % (kern['hand_rate'], kern['hand_keeps'])))
                    w('Where no hand has been it walks the written curve. The builds still give this engine no number')
                    w('(`the_engines_given_no_number`), and now for another reason: what moves it is in no file.')
                elif kern['hand_path']:
                    w('eighth pass read the engine, and it does not.')
                    w('This is its whole path (commons/modular/mod_behaviour.gd:%d):' % kern['hand_line'])
                    w('')
                    w('    pts.append(%s)' % kern['hand_path'])
                    w('')
                    w('%s. No hand is read. The builds give this engine no number' % curve_words)
                    w('(`the_engines_given_no_number`) because the curve is written in the engine. The terms hold the hand\'s NAME, on a')
                    w('curve anyone can draw again.')
                else:
                    w('eighth pass read the engine.')
                    w('(Its path could not be read: mod_behaviour.gd no longer reads as it did on 2026-12-08. Read it again.)')
                w('')
                w('%s a hand can come in is the primitive `grabbable`: the thing becomes a body a hand can take, and what the' % (
                    'The other place' if kern['hand_reads'] else 'Where'))
                w('hand then does with it is written nowhere. The statements below say what stands on that door, what stands on')
                w('an engine, and whether any term stands on both.')
                w('-/')
                w('')
                w('set_option maxRecDepth 100000 in')
                w('/-- The engine called hand drives %d term%s: %s. -/' % (len(by_hand), '' if len(by_hand) == 1 else 's', '; '.join(
                    '`%s` (%s)' % (t['term'], plain(t['expr'])) for t in by_hand)))
                w('theorem what_the_engine_called_hand_drives :')
                w('    (things.filter (fun t => t.drives.contains %d)).map (·.n) = %s := by decide +kernel' % (
                    hand, lean_list(place[t['term']] for t in by_hand)))
                w('')
                rests.append('what_the_engine_called_hand_drives')
                w('set_option maxRecDepth 100000 in')
                if not from_hand:
                    w('/-- Nothing is said to be made from it. -/')
                    w('theorem nothing_is_said_to_be_made_from_what_it_drives :')
                    w('    things.all (fun t => t.said.all (fun s => !%s.contains s)) = true := by decide +kernel' % lean_list(place[t['term']] for t in by_hand))
                    rests.append('nothing_is_said_to_be_made_from_what_it_drives')
                else:
                    w('/-- Said to be made from what it drives: %s. -/' % ', '.join(t['term'] for t in from_hand))
                    w('theorem said_to_be_made_from_what_it_drives :')
                    w('    (things.filter (fun t => t.said.any %s.contains)).map (·.n) = %s := by decide +kernel' % (
                        lean_list(place[t['term']] for t in by_hand), lean_list(place[t['term']] for t in from_hand)))
                    rests.append('said_to_be_made_from_what_it_drives')
                w('')
                late.append('  the engine called hand: engines %s; it drives %s; said to be made from that: %s; its path in the source: %s' % (
                    ', '.join('%s %d' % (k, n) for n, k in counts), ', '.join(t['term'] for t in by_hand),
                    ', '.join(t['term'] for t in from_hand) or 'nothing', kern['hand_path'] or 'NOT READ'))
                late.append('    it reads a tracked controller: %s' % (
                    'no' if not kern['hand_reads'] else 'yes (mod_behaviour.gd:%d); input devices named outside it: %s' % (
                        kern['hand_reads'], ', '.join(kern['inputs_elsewhere']) or 'none')))
                if 'p:grabbable' in place:
                    door = place['p:grabbable']
                    can_take = [t for t in g_things if 'p:grabbable' in t['stands']]
                    is_moved = [t for t in g_things if any(s.startswith('k:') for s in t['stands'])]
                    both = [t for t in can_take if t in is_moved]
                    take_seed = [door] + [x for x in early if 'p:grabbable' in g_things[x]['stands']]
                    move_seed = [kind_id[k] for k in g_engines] + [x for x in early if any(s.startswith('k:') for s in g_things[x]['stands'])]
                    move_walk = [(place[t['term']], [place[t['term']]], [place[f] for f in t['runs']] + [kind_id[k] for k in t['drives']]) for t in g_things]
                    walked = (sorted({x for x in descendants_of(take_seed, run_walk) if x < 1000}),
                              sorted({x for x in descendants_of(move_seed, move_walk) if x < 1000}))
                    if walked != (sorted(place[t['term']] for t in can_take), sorted(place[t['term']] for t in is_moved)):
                        late.append('    NOTE: the walk and the builds disagree on what can be taken or is moved; the two statements below will not check')
                    w('/-- What a hand can take: the terms whose build names `grabbable`, or names a term that does. -/')
                    w('def taken : List Nat := (distinctFrom [] (descendants %s runWalk)).filter (fun x => decide (x < 1000))' % lean_list(take_seed))
                    w('')
                    w('/-- What an engine moves: the terms whose build names an engine, or names a term that does. -/')
                    w('def moved : List Nat :=')
                    w('  (distinctFrom [] (descendants %s' % lean_list(move_seed))
                    w('    (things.map (fun t => ⟨t.n, [t.n], t.runs ++ t.drives⟩)))).filter (fun x => decide (x < 1000))')
                    w('')
                    w('set_option maxRecDepth 100000 in')
                    w('/-- %d terms can be taken by a hand, %d are moved by an engine. -/' % (len(can_take), len(is_moved)))
                    w('theorem how_many_can_be_taken_and_how_many_are_moved : (taken.length, moved.length) = (%d, %d) := by decide +kernel' % (
                        len(can_take), len(is_moved)))
                    w('')
                    w('set_option maxRecDepth 100000 in')
                    if not both:
                        w('/-- No term is both. Nothing a hand can take is moved by an engine, and nothing an engine moves can be')
                        if kern['hand_reads']:
                            w('    taken. The one term where a hand moves a thing through an engine is %s, and there the' % ', '.join('`%s`' % t['term'] for t in by_hand))
                            w('    hand does not take the thing: the thing follows the hand. (A thing a hand has taken and let go does')
                            w('    fall, `mod_grabbable.gd`; no build names that fall either.) -/')
                        else:
                            w('    taken: in the terms the hand and the algorithm never meet in one thing. (A thing a hand has taken and')
                            w('    let go does fall, `mod_grabbable.gd`; no build names that fall either.) -/')
                        w('theorem nothing_a_hand_can_take_is_moved_by_an_engine :')
                        w('    taken.all (fun x => !moved.contains x) = true := by decide +kernel')
                        rests += ['how_many_can_be_taken_and_how_many_are_moved', 'nothing_a_hand_can_take_is_moved_by_an_engine']
                    else:
                        w('/-- The terms a hand can take that an engine also moves: %s. -/' % ', '.join(t['term'] for t in both))
                        w('theorem where_the_hand_meets_an_engine :')
                        w('    ((taken.filter moved.contains).length, %s.all (fun x => taken.contains x && moved.contains x)) = (%d, true) := by' % (
                            lean_list(sorted(place[t['term']] for t in both)), len(both)))
                        w('  decide +kernel')
                        rests += ['how_many_can_be_taken_and_how_many_are_moved', 'where_the_hand_meets_an_engine']
                    w('')
                    late.append('    a hand can take %d terms, an engine moves %d; both: %s' % (
                        len(can_take), len(is_moved), ', '.join(t['term'] for t in both) or 'none'))
                if 'Point_Trace' in names:
                    tf = names.index('Point_Trace')
                    seed = [x for f, intro, _ in halls if f == tf for x in intro]
                    held = set(seed)
                    for f, intro, uses in halls:
                        if any(u in held for u in uses):
                            held |= set(intro)
                    reach = [f for f, _, uses in halls if any(u in held for u in uses)]
                    through = [f for f in range(len(names)) if f != tf and tf in all_tracks['by hand'][f]]
                    w('set_option maxRecDepth 100000 in')
                    hand_works = distinct(a.get('artifact') for a in floors[tf].get('artifacts', []) if 'hand' in str(a.get('artifact', '')))
                    w('/-- In the tower a hand is read: floor %d, Point_Trace, is where the visitor\'s own hand draws%s.' % (
                        tf, '' if not hand_works else ' (its works %s)' % ', '.join('`%s`' % x for x in hand_works)))
                    w('    And there the trace is built on. The halls that descend from floor %d, Point_Trace (they carry' % tf)
                    w('    what it holds, or what a hall that carries it holds): %s.%s -/' % (
                        ', '.join('F%03d %s' % (f, names[f]) for f in reach),
                        ' The same halls whose track by hand passes through it.' if through == reach else ''))
                    w('theorem the_halls_that_descend_from_the_trace :')
                    w('    (tower.filter (fun h => h.uses.any (descendants ((tower.filter (fun h => h.floor == %d)).flatMap (·.intro)) tower).contains)).map (·.floor)' % tf)
                    w('      = %s := by decide +kernel' % lean_list(reach))
                    w('')
                    rests.append('the_halls_that_descend_from_the_trace')
                    late.append('    halls that descend from F%03d Point_Trace: %s; the halls whose track passes through it: %s' % (
                        tf, ', '.join('F%03d' % f for f in reach), 'the same' if through == reach else ', '.join('F%03d' % f for f in through)))

            # where the motion comes from: what is written, a seed, the fall, a body (ninth pass, 2026-12-08)
            fall_kinds = [k for k in g_engines if k in kern['frees']]
            trace_kinds = ['hand'] if kern['hand_reads'] and 'hand' in g_engines else []
            ninth_cards = False
            if (fall_kinds or trace_kinds) and not mixed:
                draw_kinds = list(seeded_kinds)
                write_kinds = [k for k in g_engines if k not in fall_kinds + trace_kinds + draw_kinds]

                def source_of(m):
                    return 3 if m['kind'] in trace_kinds else 2 if m['kind'] in fall_kinds else 1 if m['seed'] is not None else 0
                src_words = ['what is written', 'a seed', 'the fall', 'a body']
                counts4 = [sum(1 for m in g_movers if source_of(m) == s) for s in range(4)]
                arrive = distinct(source_of(m) for m in g_movers)
                firsts = [next(m for m in g_movers if source_of(m) == s) for s in arrive]
                twice = [m for m in g_movers
                         if (m['kind'] in trace_kinds) + (m['kind'] in fall_kinds) + (m['seed'] is not None) > 1]
                move_walk9 = [(place[t['term']], [place[t['term']]],
                               [place[f] for f in t['runs']] + [kind_id[k] for k in t['drives']]) for t in g_things]

                def standing(kinds):
                    """The terms standing on these kinds by their builds, and whether the Lean walk finds the same."""
                    true = sorted(place[t['term']] for t in g_things if any('k:' + k in t['stands'] for k in kinds))
                    got = sorted({x for x in descendants_of([kind_id[k] for k in kinds], move_walk9) if x < 1000})
                    return true, got == true
                groups = [('writers', write_kinds), ('drawers', draw_kinds), ('fallers', fall_kinds), ('tracers', trace_kinds)]
                stood = {name: standing(kinds) for name, kinds in groups}
                all_stood, all_ok = standing(g_engines)
                card_place = {place[t['term']]: t['term'] for t in card_things}
                met = [(c['n'], c['floor'], place[c['card']]) for c in g_tree if c['card'] in place and isinstance(c.get('floor'), int)]
                work_of = {p: (n, f) for n, f, p in met}
                w('/-! ### Where the motion comes from')
                w('')
                w('Every engine a build names is moved by one of four things. Which one is read from the kernel\'s source')
                w('(commons/modular/, on the day this file is made) and from the build.')
                w('')
                w('  0  what is written   its own code and the clock: %s' % (', '.join(write_kinds) or 'no kind'))
                w('  1  a seed            a number in the build starts its chance: %s' % (', '.join(draw_kinds) or 'no kind'))
                w('  2  the fall          the kind frees the bodies and the engine\'s gravity takes them: %s' % (', '.join(fall_kinds) or 'no kind'))
                w('  3  a body            the kind reads a tracked hand: %s' % (', '.join(trace_kinds) or 'no kind'))
                w('')
                w('The first three are decided by what the files hold: the code, a number, the engine\'s gravity.')
                if trace_kinds:
                    w('The fourth is not. What moves it is in no file. It has been in the terms since the evening of 2026-12-08')
                    w('(Palle: "real hand"); until then that engine walked a written curve and counted under 0.')
                else:
                    w('No kind reads a body: the kernel\'s source names no tracked hand (read it again if that has changed).')
                w('-/')
                w('')
                w('/-- The kinds that free the bodies: what they move falls%s. -/' % (
                    '' if kern['frees_line'] is None else ' (mod_behaviour.gd:%d)' % kern['frees_line']))
                w('def fallers : List Nat := %s' % lean_list(kind_id[k] for k in fall_kinds))
                w('')
                w('/-- The kinds that read a tracked hand%s. -/' % (
                    '' if not kern['hand_reads'] else ' (`_hand_near`, mod_behaviour.gd:%d)' % kern['hand_reads']))
                w('def tracers : List Nat := %s' % lean_list(kind_id[k] for k in trace_kinds))
                w('')
                w('/-- The kinds a build always seeds (`a_kind_is_seeded_always_or_never`). -/')
                w('def drawers : List Nat := %s' % lean_list(kind_id[k] for k in draw_kinds))
                w('')
                w('/-- The kinds left: moved by nothing but their code and the clock. -/')
                w('def writers : List Nat := %s' % lean_list(kind_id[k] for k in write_kinds))
                w('')
                w('/-- Where an engine\'s motion comes from. 0: what is written. 1: a seed. 2: the fall. 3: a body. -/')
                w('def Mover.source (m : Mover) : Nat :=')
                w('  if tracers.contains m.kind then 3 else if fallers.contains m.kind then 2 else if m.seed.isSome then 1 else 0')
                w('')
                if not twice:
                    w('set_option maxRecDepth 100000 in')
                    w('/-- No engine has two: none that falls or follows a body is given a seed, and no kind does both. -/')
                    w('theorem no_engine_has_two_sources :')
                    w('    movers.all (fun m => !(tracers.contains m.kind && fallers.contains m.kind)')
                    w('      && !(m.seed.isSome && (tracers.contains m.kind || fallers.contains m.kind))) = true := by decide +kernel')
                    w('')
                    rests.append('no_engine_has_two_sources')
                w('set_option maxRecDepth 100000 in')
                w('/-- Of the %d engines: %s. -/' % (len(g_movers), ', '.join('%d moved by %s' % (counts4[s], src_words[s]) for s in range(4))))
                w('theorem where_the_motion_comes_from :')
                w('    [0, 1, 2, 3].map (fun s => (movers.filter (fun m => m.source == s)).length) = %s := by decide +kernel' % lean_list(counts4))
                w('')
                rests.append('where_the_motion_comes_from')
                w('set_option maxRecDepth 100000 in')
                w('/-- The order they arrive in, down the lesson order:')
                for s, m in zip(arrive, firsts):
                    w('      %s, at term %d, `%s`' % (src_words[s], place[m['term']], m['term']))
                if trace_kinds and len(arrive) > 1 and arrive[1] == 3:
                    w('    A body is the second thing that moves anything in the terms, before any code does and before any')
                    w('    chance. Until 2026-12-08 that second place was held by a written curve under the hand\'s name. -/')
                else:
                    w('    -/')
                w('theorem the_order_the_sources_arrive_in :')
                w('    (distinctFrom [] (movers.map (·.source)),')
                w('     (distinctFrom [] (movers.map (·.source))).map (fun s => (movers.find? (fun m => m.source == s)).map (·.n)))')
                w('      = (%s, [%s]) := by decide +kernel' % (lean_list(arrive), ', '.join('some %d' % place[m['term']] for m in firsts)))
                w('')
                rests.append('the_order_the_sources_arrive_in')
                if all(ok for _, ok in stood.values()) and all_ok:
                    ninth_cards = True
                    w('/-- The terms that stand on one of these kinds: their build names it, or names a term that does. -/')
                    w('def standingOn (kinds : List Nat) : List Nat :=')
                    w('  (distinctFrom [] (descendants kinds (things.map (fun t => ⟨t.n, [t.n], t.runs ++ t.drives⟩)))).filter')
                    w('    (fun x => decide (x < 1000))')
                    w('')
                    w('/-- The placed cards in the order the timeline meets them: the work each stands before, its floor, and its')
                    w('    place in the lesson order. -/')
                    w('def cardsAsMet : List (Nat × Nat × Nat) := [')
                    lines.extend(wrapped(['(%d, %d, %d)' % c for c in met]))
                    w(']')
                    w('')

                    def cards_of(name):
                        return [p for p in stood[name][0] if p in card_place]

                    def told(name):
                        return ', '.join('%s (#%d, F%03d)' % ((card_place[p],) + work_of[p]) if p in work_of else card_place[p]
                                         for p in cards_of(name)) or 'none'
                    w('set_option maxRecDepth 100000 in')
                    w('/-- The placed cards each one moves, through every term a card\'s build names (in the statement by their')
                    w('    place in the lesson order; here with the work each stands before, and its floor).')
                    w('    What is written: %s.' % told('writers'))
                    w('    A seed: %s.' % told('drawers'))
                    w('    The fall: %s.' % told('fallers'))
                    w('    A body: %s.%s -/' % (told('tracers'), '' if cards_of('tracers') or not trace_kinds else
                                              ' On the timeline of cards no hand moves anything.'))
                    w('theorem the_cards_each_source_moves :')
                    w('    [writers, drawers, fallers, tracers].map (fun k => ((standingOn k).filter cardPlaces.contains).reverse)')
                    w('      = [%s] := by decide +kernel' % ', '.join(lean_list(cards_of(name)) for name, _ in groups))
                    w('')
                    rests.append('the_cards_each_source_moves')
                    if trace_kinds:
                        traced_terms = stood['tracers'][0]
                        w('set_option maxRecDepth 100000 in')
                        w('/-- A body moves %d term%s: %s. %s -/' % (
                            len(traced_terms), '' if len(traced_terms) == 1 else 's', ', '.join('`%s`' % label[p] for p in traced_terms),
                            'See the lists.' if len(traced_terms) != len([t for t in g_things if any(k in t['drives'] for k in trace_kinds)])
                            else ('It has no card, and nothing is built on it.' if len(traced_terms) == 1 else
                                  'No card is among them, and nothing is built on them.') if not cards_of('tracers')
                            else 'Nothing is built on %s. Of the cards, a body moves %s.' % (
                                'it' if len(traced_terms) == 1 else 'them', told('tracers'))))
                        w('theorem what_a_body_moves :')
                        w('    ((standingOn tracers).reverse, (standingOn tracers).filter cardPlaces.contains) = (%s, %s) := by decide +kernel' % (
                            lean_list(traced_terms), lean_list(cards_of('tracers'))))
                        w('')
                        rests.append('what_a_body_moves')
                        # where the tower places a term a body moves
                        traced_names = [label[p] for p in traced_terms]
                        rows9 = []
                        for fi, floor in enumerate(floors):
                            for a in floor.get('artifacts', []):
                                term = (a.get('config') or {}).get('term') if str(a.get('artifact', '')).startswith('mod_') else None
                                term = term or (str(a.get('artifact', ''))[4:] if str(a.get('artifact', '')).startswith('mod_') else None)
                                if term in traced_names:
                                    rows9.append((fi, place[term], str(a.get('id'))))
                        first_moved = next((c for c in met if c[2] in all_stood), None)
                        w('/-- The rows of the tower that place a term a body moves: (floor, term). %s -/' % (
                            (', '.join('`%s` on floor %d, %s' % (rid, fi, names[fi]) for fi, _, rid in rows9) + '.') if rows9 else 'There is none.'))
                        w('def tracedInTheTower : List (Nat × Nat) := [%s]' % ', '.join('(%d, %d)' % (fi, p) for fi, p, _ in rows9))
                        w('')
                        if first_moved is not None:
                            same = bool(rows9) and all(fi == first_moved[1] for fi, _, _ in rows9)
                            w('set_option maxRecDepth 100000 in')
                            w('/-- The first card on the timeline that moves anything is `%s`, before work #%d on floor %d, %s.' % (
                                card_place[first_moved[2]], first_moved[0], first_moved[1], names[first_moved[1]]))
                            if same:
                                w('    The term a body moves hangs on that floor. This was arranged, not found: the row was placed on')
                                w('    2026-12-08 with the first fact already known, and the statement guards it (move the row and it')
                                w('    fails). `where_the_opera_first_finds_the_body`, below, gives the same floor, and that one was found. -/')
                            elif rows9:
                                w('    The term a body moves is placed on floor %s. -/' % ', '.join(str(fi) for fi, _, _ in rows9))
                            else:
                                w('    No row of the tower places the term a body moves. -/')
                            w('theorem where_the_traced_term_hangs :')
                            w('    (tracedInTheTower.map (·.1),')
                            w('     (cardsAsMet.find? (fun c => (standingOn engineKinds).contains c.2.2)).map (fun c => (c.1, c.2.1)))')
                            w('      = (%s, some (%d, %d)) := by decide +kernel' % (lean_list(fi for fi, _, _ in rows9), first_moved[0], first_moved[1]))
                            w('')
                            rests.append('where_the_traced_term_hangs')
                        late.append('    a body moves %s; cards among them: %s; rows in the tower: %s' % (
                            ', '.join(traced_names) or 'nothing', ', '.join(card_place[p] for p in cards_of('tracers')) or 'none',
                            ', '.join('%s F%03d' % (rid, fi) for fi, _, rid in rows9) or 'none'))
                else:
                    late.append('    NOTE: the Lean walk does not find the terms standing on a kind; the card statements of the ninth pass are left out')
                late.append('  where the motion comes from: %s; arriving in the order %s' % (
                    ', '.join('%s %d' % (src_words[s], counts4[s]) for s in range(4)),
                    ', '.join('%s (%s)' % (src_words[s], m['term']) for s, m in zip(arrive, firsts))))

            # the body axis: what a card's axes say, and what its build already shows
            g_body = gram['body']
            body_walk = [(b['n'], b['intro'], b['uses']) for b in g_body]
            ahead = distinct(anomalies_of(body_walk))
            body_gap = first_gap([], body_walk)
            held_levels, early_cards = set(), []
            for b in g_body:
                held_levels |= set(b['intro'])
                early_cards += [(b, x) for x in b['uses'] if x not in held_levels]
            for x in sorted({x for b in g_body for x in b['intro'] + b['uses']}):
                if x not in step_id:
                    step_id[x] = len(step_id)
            raisers = {x: next((b for b in g_body if x in b['intro']), None) for x in ahead}
            w('/-! ### The body axis, said and shown')
            w('')
            w('The grammar\'s body axis has three levels: %s.' % '; '.join('%d "%s"' % (i + 1, plain(x)) for i, x in enumerate(gram['body_words'])))
            w('SAID is the level a card raises. SHOWN is what its build composes, through every term it names: a collider')
            w('is level 1, an engine that frees the bodies (%s) is level 2, a grabbable is level 3 (the reading of' % (', '.join('`%s`' % k for k in kern['frees']) or 'none could be read'))
            w('`tools/capacity_track.py`: colliders, a rigid body, a pickable). The levels are numbered as in')
            w('`axesWalk`: %s.' % ', '.join('%d body:%d' % (step_id[x], x[1]) for x in sorted(x for x in step_id if x[0] == 'body')))
            w('-/')
            w('')
            w('/-- One hall per placed card: the body levels its card raises, and the body levels its build shows. -/')
            w('def bodyWalk : List Hall := [')
            for i, b in enumerate(g_body):
                w('  ⟨%d, %s, %s⟩%s  -- %s' % (b['n'], lean_list(step_id[x] for x in b['intro']), lean_list(step_id[x] for x in b['uses']),
                                               ',' if i < len(g_body) - 1 else '', b['card']))
            w(']')
            w('')
            w('set_option maxRecDepth 100000 in')
            if body_gap is None:
                w('/-- No build shows a body level before a card has raised it. -/')
                w('theorem the_body_is_shown_only_as_said : Closed [] bodyWalk := by decide +kernel')
                rests.append('the_body_is_shown_only_as_said')
            else:
                first = next(b for b in g_body if b['n'] == body_gap[0] and body_gap[1] in b['uses'])
                w('/-- The first card whose build shows a body level no card has raised yet: `%s` (before work #%d)' % (first['card'], first['n']))
                w('    shows body %d.%s -/' % (body_gap[1][1], '' if raisers.get(body_gap[1]) is None else ' The card that raises it, `%s`, stands before work #%d.' % (
                    raisers[body_gap[1]]['card'], raisers[body_gap[1]]['n'])))
                w('theorem the_body_first_shown_before_it_is_said : firstGap [] bodyWalk = some (%d, %d) := by decide +kernel' % (
                    body_gap[0], step_id[body_gap[1]]))
                w('')
                w('set_option maxRecDepth 100000 in')
                w('/-- All of it: %d card%s (%s), and the level%s shown early: %s. -/' % (
                    len(early_cards), '' if len(early_cards) == 1 else 's',
                    ', '.join('%s #%d' % (b['card'], b['n']) for b, _ in early_cards),
                    '' if len(ahead) == 1 else 's', ', '.join('body %d' % x[1] for x in ahead)))
                w('theorem all_the_body_shown_before_it_is_said :')
                w('    ((anomalies bodyWalk).length, distinctFrom [] (anomalies bodyWalk)) = (%d, %s) := by decide +kernel' % (
                    len(early_cards), lean_list(step_id[x] for x in ahead)))
                w('')
                w('set_option maxRecDepth 100000 in')
                w('/-- Grant %s, and every other build shows only what a card has already said. -/' % ('that level' if len(ahead) == 1 else 'those levels'))
                w('theorem the_rest_of_the_body_is_shown_as_said : Closed %s bodyWalk := by decide +kernel' % lean_list(step_id[x] for x in ahead))
                rests += ['the_body_first_shown_before_it_is_said', 'all_the_body_shown_before_it_is_said', 'the_rest_of_the_body_is_shown_as_said']
            w('')
            falls = ('body', 2)
            fallers = [b for b in g_body if falls in b['uses']]
            fall_card = next((b for b in g_body if falls in b['intro']), None)
            if fallers and falls in step_id:
                w('set_option maxRecDepth 100000 in')
                w('/-- The cards in whose build something falls, by the work they stand before: %s.%s -/' % (
                    ', '.join('%s #%d' % (b['card'], b['n']) for b in fallers),
                    '' if fall_card is None else ' The card that says "%s" is `%s`, before work #%d.' % (
                        plain(gram['body_words'][1]) if len(gram['body_words']) > 1 else 'it falls', fall_card['card'], fall_card['n'])))
                w('theorem the_cards_where_something_falls :')
                w('    (bodyWalk.filter (fun h => h.uses.contains %d)).map (·.floor) = %s := by decide +kernel' % (
                    step_id[falls], lean_list(b['n'] for b in fallers)))
                w('')
                rests.append('the_cards_where_something_falls')
                late.append('  falling: something falls in the build of %s; said by %s' % (
                    ', '.join('%s #%d' % (b['card'], b['n']) for b in fallers),
                    'no card' if fall_card is None else '%s #%d' % (fall_card['card'], fall_card['n'])))

            # one number apart: the card's trace and the hand's trace (tenth pass, 2026-12-08)
            def row3(t):
                return (t['said'], t['runs'], t['takes'])
            twins = [(c, h) for h in g_things if len(h['drives']) == 1 and h['drives'][0] in trace_kinds
                     for c in g_things if c['card'] and c is not h and row3(c) == row3(h)
                     and len(c['drives']) == 1 and c['drives'][0] not in trace_kinds] if ninth_cards else []
            if len(twins) == 1 and falls in step_id:
                c, h = twins[0]
                pc, ph = place[c['term']], place[h['term']]
                kc, kh = c['drives'][0], h['drives'][0]

                def one_number(terms):
                    """The card term's own engine, renamed to the kind a body moves. On a copy; nothing is written."""
                    def look(node):
                        if isinstance(node, dict):
                            if node.get('op') == 'engine' and node.get('kind') == kc:
                                node['kind'] = kh
                            for v in node.values():
                                look(v)
                        elif isinstance(node, list):
                            for v in node:
                                look(v)
                    look(terms[c['term']].get('build'))
                gram_if = grammar_layer(one_number)
                if_things, if_movers, if_body = gram_if['things'], gram_if['movers'], gram_if['body']
                bc = [b for b in g_body if b['card'] == c['term']]

                def key_t(t):
                    return (t['term'], t['said'], t['runs'], t['takes'], t['drives'])

                def key_m(m):
                    return (m['term'], m['kind'], m['seed'], m['period'], m['numbers'])

                def key_b(b):
                    return (b['n'], b['card'], list(b['intro']), list(b['uses']))
                # the Lean side makes three changes to the real lists; they must be the WHOLE of what the reading changes
                same_reading = (
                    [key_t(t) for t in if_things] == [key_t(dict(t, drives=[kh]) if t is c else t) for t in g_things]
                    and [key_m(m) for m in if_movers] == [key_m(dict(m, kind=kh) if m['term'] == c['term'] else m) for m in g_movers]
                    and [key_b(b) for b in if_body] == [key_b(dict(b, uses=[x for x in b['uses'] if x != falls])
                                                              if b['card'] == c['term'] else b) for b in g_body]
                    # the Lean map finds the card by the work it stands before: no other card there may show the fall
                    and len(bc) == 1 and falls in bc[0]['uses']
                    and all(falls not in b['uses'] for b in g_body if b['n'] == bc[0]['n'] and b['card'] != c['term'])
                    and sum(1 for m in g_movers if m['term'] == c['term']) == 1
                    and kc in fall_kinds and kh not in fall_kinds)
                if not same_reading:
                    late.append('  NOTE: `%s` and `%s` are one number apart, but reading the terms with that number changed differs from '
                                'the real reading in more than the three expected places; the tenth pass is left out' % (c['term'], h['term']))
                else:
                    counts_if = [sum(1 for m in if_movers if source_of(m) == s) for s in range(4)]
                    arrive_if = distinct(source_of(m) for m in if_movers)
                    firsts_if = [next(m for m in if_movers if source_of(m) == s) for s in arrive_if]
                    moved_if = sorted(place[t['term']] for t in if_things if any('k:' + k in t['stands'] for k in trace_kinds))
                    cards_if = [p for p in moved_if if p in card_place]
                    bw_if = [(b['n'], b['intro'], b['uses']) for b in if_body]
                    early_if = []
                    held_if = set()
                    for b in if_body:
                        held_if |= set(b['intro'])
                        early_if += [b for x in b['uses'] if x not in held_if]
                    ahead_if = distinct(anomalies_of(bw_if))
                    fall_if = next((b for b in if_body if falls in b['uses']), None)
                    fall_now = next((b for b in g_body if falls in b['uses']), None)
                    two = sorted([c, h], key=lambda t: place[t['term']])
                    wide = max(len(t['term']) for t in two)
                    w('/-! ### One number apart')
                    w('')
                    w('The term the card `%s` stands on and the term a body moves, `%s`, are said from the same term and' % (c['term'], h['term']))
                    w('built on the same term. Their rows in `things` differ in one number, the engine.')
                    w('')
                    for t in two:
                        w('    ⟨%d, %s, %s, %s, [%d]⟩   %s   %d %s: %s' % (
                            place[t['term']], lean_list(place[f] for f in t['said']), lean_list(place[f] for f in t['runs']),
                            lean_list(place['p:' + p] for p in t['takes']), kind_id[t['drives'][0]], t['term'].ljust(wide),
                            kind_id[t['drives'][0]], t['drives'][0], src_words[source_of({'kind': t['drives'][0], 'seed': None})]))
                    w('')
                    def flat(node, path=''):
                        out = {}
                        for k, v in (node.items() if isinstance(node, dict) else []):
                            if isinstance(v, dict):
                                out.update(flat(v, path + k + '.'))
                            else:
                                out[path + k] = v
                        return out
                    fc, fh = flat(gram['builds'].get(c['term'])), flat(gram['builds'].get(h['term']))
                    also = [k for k in sorted(set(fc) | set(fh)) if fc.get(k) != fh.get(k) and k != 'kind']
                    if also:
                        w('(A row keeps the terms, the primitives and the engines a build names. The two builds differ in %d more' % len(also))
                        w('place%s, which a row does not keep: %s.)' % ('' if len(also) == 1 else 's', '; '.join(
                            '`%s` is %s for `%s` and %s for `%s`' % (
                                k, 'not written' if k not in fc else json.dumps(fc[k]), c['term'],
                                'not written' if k not in fh else json.dumps(fh[k]), h['term']) for k in also)))
                        w('')
                    w('What follows is NOT the terms file. It is the terms read again with that one number changed: the build')
                    w('of `%s` naming the engine `%s`. The change is made to a copy in memory on the day this file is made and' % (c['term'], kh))
                    w('read by the same functions as everything above; nothing in commons/modular/ is written. That reading')
                    w('differs from the real one in three places and no more: one number in `things`, one in `movers`, and the')
                    w('card `%s` no longer shows the fall. The definitions below make those three changes to the real lists,' % c['term'])
                    w('and the kernel checks each statement against the numbers the changed reading gave.')
                    w('')
                    w('Whether the card should be built that way is not for this file to say.')
                    if kern['hand_path']:
                        w('With nobody near, the engine `%s` walks a written curve (mod_behaviour.gd:%d). The fall needs nobody.' % (
                            kh, kern['hand_line']))
                    w('-/')
                    w('')
                    w('set_option maxRecDepth 100000 in')
                    w('/-- The two rows: what each is said from, what its build names, what it takes, and what moves it. -/')
                    w('theorem the_two_traces_are_one_number_apart :')
                    w('    (things.filter (fun t => t.n == %d || t.n == %d)).map (fun t => (t.said, t.runs, t.takes, t.drives))' % (
                        place[two[0]['term']], place[two[1]['term']]))
                    w('      = [%s] := by decide +kernel' % ', '.join('(%s, %s, %s, [%d])' % (
                        lean_list(place[f] for f in t['said']), lean_list(place[f] for f in t['runs']),
                        lean_list(place['p:' + p] for p in t['takes']), kind_id[t['drives'][0]]) for t in two))
                    w('')
                    names10 = ['the_two_traces_are_one_number_apart']
                    sd = {s['term']: s for s in g_said}
                    sc, sh = sd.get(c['term']), sd.get(h['term'])
                    if sc and sh and sc['card'] and sh['card'] and (sc['op'], sc['parts']) == (sh['op'], sh['parts']):
                        w('/-- Both have a card (`%s`; `%s`), and as they are SAID the two cards are one term: the same' % (
                            plain(sc['formula']), plain(sh['formula'])))
                        w('    operation applied to the same parts. Nothing that is said tells a hand from the fall. They part in what')
                        w('    runs, by the one number above. -/')
                        w('theorem the_two_traces_are_said_alike : Said.%s = Said.%s := rfl' % (lean_ident(c['term']), lean_ident(h['term'])))
                        w('')
                        names10.append('the_two_traces_are_said_alike')
                    w('/-! Everything in `WhatIf` is about a file that is not the file. It has a namespace of its own so that')
                    w('nobody who skims, or greps for a theorem, takes it for a fact about the tower (Antigravity, forum')
                    w('261208-gdaep). -/')
                    w('')
                    w('namespace WhatIf')
                    w('')
                    w('/-- The terms, with the build of `%s` naming the engine `%s`. Not the terms file. -/' % (c['term'], kh))
                    w('def thingsTraced : List Thing := things.map (fun t => if t.n == %d then { t with drives := [%d] } else t)' % (pc, kind_id[kh]))
                    w('')
                    w('/-- The engines of those terms. -/')
                    w('def moversTraced : List Mover := movers.map (fun m => if m.n == %d then { m with kind := %d } else m)' % (pc, kind_id[kh]))
                    w('')
                    w('/-- The body axis of those terms: the card `%s` (before work #%d) no longer shows the fall. -/' % (c['term'], bc[0]['n']))
                    w('def bodyWalkTraced : List Hall :=')
                    w('  bodyWalk.map (fun h => if h.floor == %d then { h with uses := h.uses.filter (fun x => x != %d) } else h)' % (
                        bc[0]['n'], step_id[falls]))
                    w('')
                    w('/-- `standingOn`, over those terms. -/')
                    w('def standingOnTraced (kinds : List Nat) : List Nat :=')
                    w('  (distinctFrom [] (descendants kinds (thingsTraced.map (fun t => ⟨t.n, [t.n], t.runs ++ t.drives⟩)))).filter')
                    w('    (fun x => decide (x < 1000))')
                    w('')
                    w('set_option maxRecDepth 100000 in')
                    w('/-- Then, of the %d engines: %s.' % (len(if_movers), ', '.join('%d moved by %s' % (counts_if[s], src_words[s]) for s in range(4))))
                    w('    And the order they would arrive in, down the lesson order:')
                    for s, m in zip(arrive_if, firsts_if):
                        w('      %s, at term %d, `%s`' % (src_words[s], place[m['term']], m['term']))
                    w('    %s -/' % ('A body would be the first thing that moves anything in the terms.' if arrive_if[:1] == [3] else
                                    'As the file stands: `the_order_the_sources_arrive_in`.'))
                    w('theorem traced_a_body_moves_first :')
                    w('    ([0, 1, 2, 3].map (fun s => (moversTraced.filter (fun m => m.source == s)).length),')
                    w('     distinctFrom [] (moversTraced.map (·.source)),')
                    w('     (distinctFrom [] (moversTraced.map (·.source))).map (fun s => (moversTraced.find? (fun m => m.source == s)).map (·.n)))')
                    w('      = (%s, %s, [%s]) := by decide +kernel' % (
                        lean_list(counts_if), lean_list(arrive_if), ', '.join('some %d' % place[m['term']] for m in firsts_if)))
                    w('')
                    w('set_option maxRecDepth 100000 in')
                    w('/-- Then a body would move %d term%s (%s), and among them %s.' % (
                        len(moved_if), '' if len(moved_if) == 1 else 's', ', '.join('`%s`' % label[p] for p in moved_if),
                        'no placed card' if not cards_if else 'the placed card%s %s' % ('' if len(cards_if) == 1 else 's', ', '.join(
                            '`%s` (#%d, F%03d)' % ((card_place[p],) + work_of[p]) if p in work_of else '`%s`' % card_place[p] for p in cards_if))))
                    w('    As the file stands %s (`what_a_body_moves`). -/' % (
                        'that list of cards is empty' if not cards_of('tracers') else 'a body moves the card%s %s' % (
                            '' if len(cards_of('tracers')) == 1 else 's', ', '.join('`%s`' % card_place[p] for p in cards_of('tracers')))))
                    w('theorem traced_a_hand_moves_a_card :')
                    w('    ((standingOnTraced tracers).reverse, ((standingOnTraced tracers).filter cardPlaces.contains).reverse)')
                    w('      = (%s, %s) := by decide +kernel' % (lean_list(moved_if), lean_list(cards_if)))
                    w('')
                    w('set_option maxRecDepth 100000 in')
                    w('/-- Then %d card%s (%s) would show a body level before a card says it, and the level%s shown early would be: %s.' % (
                        len(early_if), '' if len(early_if) == 1 else 's', ', '.join('%s #%d' % (b['card'], b['n']) for b in early_if),
                        '' if len(ahead_if) == 1 else 's', ', '.join('body %d' % x[1] for x in ahead_if) or 'none'))
                    w('    Grant %s, and every build shows only what a card has already said. As the file stands the levels' % (
                        'that one' if len(ahead_if) == 1 else 'those'))
                    w('    are %s (`all_the_body_shown_before_it_is_said`). -/' % (', '.join('body %d' % x[1] for x in ahead) or 'none'))
                    w('theorem traced_only_the_hand_is_given :')
                    w('    ((anomalies bodyWalkTraced).length, distinctFrom [] (anomalies bodyWalkTraced)) = (%d, %s)' % (
                        len(early_if), lean_list(step_id[x] for x in ahead_if)))
                    w('      ∧ Closed %s bodyWalkTraced := by decide +kernel' % lean_list(step_id[x] for x in ahead_if))
                    w('')
                    names10 += ['WhatIf.traced_a_body_moves_first', 'WhatIf.traced_a_hand_moves_a_card', 'WhatIf.traced_only_the_hand_is_given']
                    if fall_if is not None and fall_now is not None:
                        w('set_option maxRecDepth 100000 in')
                        w('/-- Then the first card whose build shows the fall would be `%s` (#%d), %s.' % (
                            fall_if['card'], fall_if['n'], 'the card that says it' if falls in fall_if['intro'] else 'which does not say it'))
                        w('    As the file stands it is `%s` (#%d), %s. -/' % (
                            fall_now['card'], fall_now['n'], 'which says it' if falls in fall_now['intro'] else 'which does not'))
                        w('theorem traced_the_fall_is_first_shown_where_it_is_said :')
                        w('    ((bodyWalkTraced.find? (fun h => h.uses.contains %d)).map (fun h => (h.floor, h.intro.contains %d)),' % (
                            step_id[falls], step_id[falls]))
                        w('     (bodyWalk.find? (fun h => h.uses.contains %d)).map (fun h => (h.floor, h.intro.contains %d)))' % (
                            step_id[falls], step_id[falls]))
                        w('      = (some (%d, %s), some (%d, %s)) := by decide +kernel' % (
                            fall_if['n'], 'true' if falls in fall_if['intro'] else 'false',
                            fall_now['n'], 'true' if falls in fall_now['intro'] else 'false'))
                        w('')
                        names10.append('WhatIf.traced_the_fall_is_first_shown_where_it_is_said')
                    w('end WhatIf')
                    w('')
                    rests += names10
                    late.append('  one number apart: `%s` (%s) and `%s` (%s); with the number changed: %s; first to move %s; a body would move %s; '
                                'body levels shown early %s' % (
                                    c['term'], kc, h['term'], kh, ', '.join('%s %d' % (src_words[s], counts_if[s]) for s in range(4)),
                                    src_words[arrive_if[0]], ', '.join(label[p] for p in moved_if),
                                    ', '.join('body %d' % x[1] for x in ahead_if) or 'none'))

            # the chance axis: what a card's axes say, and whether its build draws
            g_chance = gram['chance']
            for x in sorted({x for c in g_chance for x in c['intro'] + c['uses']}):
                if x not in step_id:
                    step_id[x] = len(step_id)
            chance_walk = [(c['n'], c['intro'], c['uses']) for c in g_chance]
            chance_gap = first_gap([], chance_walk)
            drawers = [c for c in g_chance if c['uses']]
            sayers = [c for c in g_chance if c['intro']]
            w('/-! ### Chance, said and shown')
            w('')
            w('The grammar\'s chance axis has three levels: %s.' % '; '.join('%d "%s"' % (i + 1, plain(x)) for i, x in enumerate(gram['chance_words'])))
            w('SAID is the level a card raises. SHOWN, in this file\'s reading, is level 1 wherever an engine in the card\'s')
            w('build, through every term it names, is given a seed. Numbered: %s.' % ', '.join(
                '%d chance:%d' % (step_id[x], x[1]) for x in sorted(x for x in step_id if x[0] == 'chance')))
            w('-/')
            w('')
            w('/-- One hall per placed card: the chance levels its card raises, and whether its build draws. -/')
            w('def chanceWalk : List Hall := [')
            for i, c in enumerate(g_chance):
                w('  ⟨%d, %s, %s⟩%s  -- %s' % (c['n'], lean_list(step_id[x] for x in c['intro']), lean_list(step_id[x] for x in c['uses']),
                                               ',' if i < len(g_chance) - 1 else '', c['card']))
            w(']')
            w('')
            w('set_option maxRecDepth 100000 in')
            if chance_gap is None:
                w('/-- On the timeline no card\'s build draws before a card has said chance. The cards that say it: %s.' % ', '.join(
                    '%s #%d' % (c['card'], c['n']) for c in sayers))
                w('    The cards whose build draws: %s. -/' % ', '.join('%s #%d' % (c['card'], c['n']) for c in drawers))
                w('theorem chance_is_drawn_only_after_it_is_said :')
                w('    Closed [] chanceWalk ∧ (chanceWalk.filter (fun h => !h.uses.isEmpty)).map (·.floor) = %s := by' % lean_list(c['n'] for c in drawers))
                w('  decide +kernel')
                rests.append('chance_is_drawn_only_after_it_is_said')
            else:
                first = next(c for c in g_chance if c['n'] == chance_gap[0] and chance_gap[1] in c['uses'])
                w('/-- The first card whose build draws before any card has said chance: `%s` (before work #%d). -/' % (first['card'], first['n']))
                w('theorem chance_first_drawn_before_it_is_said : firstGap [] chanceWalk = some (%d, %d) := by decide +kernel' % (
                    chance_gap[0], step_id[chance_gap[1]]))
                rests.append('chance_first_drawn_before_it_is_said')
            w('')
            chance_card = next((c['card'] for c in g_chance if ('chance', 1) in c['intro']), None)
            if chance_card in place:
                at = place[chance_card]
                before = [m for m in g_movers if m['seed'] is not None and place[m['term']] < at]
                made = g_things[at]['said']
                w('set_option maxRecDepth 100000 in')
                w('/-- In the lesson order it is the other way round. Before the card that says chance (`%s`, term %d)' % (chance_card, at))
                w('    %d engine%s already draw%s: %s. The card is said to be made from %s. -/' % (
                    len(before), '' if len(before) == 1 else 's', 's' if len(before) == 1 else '',
                    ', '.join('%s (%d)' % (m['term'], place[m['term']]) for m in before) or 'none',
                    ', '.join('`%s`' % f for f in made) or 'nothing'))
                w('theorem the_draws_before_the_chance_card :')
                w('    ((movers.filter (fun m => m.seed.isSome && decide (m.n < %d))).map (·.n),' % at)
                w('     (things.filter (fun t => t.n == %d)).map (·.said))' % at)
                w('      = (%s, [%s]) := by decide +kernel' % (lean_list(place[m['term']] for m in before), lean_list(place[f] for f in made)))
                w('')
                rests.append('the_draws_before_the_chance_card')
                late.append('  chance axis: on the timeline %s; in the lesson order %d engine%s draw before the card %s (term %d): %s' % (
                    'no build draws before chance is said' if chance_gap is None else 'first drawn before said at #%d' % chance_gap[0],
                    len(before), '' if len(before) == 1 else 's', chance_card, at,
                    ', '.join('%s (%d)' % (m['term'], place[m['term']]) for m in before) or 'none'))
            late.append('  body axis: %s' % ('no build shows a level before its card' if body_gap is None else 'shown before said: %s' % ', '.join(
                '%s (before #%d) shows body %d%s' % (b['card'], b['n'], x[1], '' if raisers.get(x) is None else ', raised by %s before #%d' % (raisers[x]['card'], raisers[x]['n']))
                for b, x in early_cards)))
            late.append('  said and run: %d terms; what is said %s; said to come from nothing: %s' % (
                len(g_things), 'closes over nothing' if said_gap is None else 'first breaks at %s' % label[said_gap[0]],
                ', '.join(t['term'] for t in from_nothing)))
            late.append('    the running world takes: %s' % taken_words)
            late.append('    of %d terms said to be made from something, %d run all of it, %d none; builds naming no term and no primitive: %d (%s)' % (
                len(with_from), len(all_run), len(none_run), len(by_rule), ', '.join('%s %d' % kv for kv in sorted(rule_ops.items(), key=lambda kv: -kv[1]))))
            late.append('    cards: run all they say %d (%s); run nothing they say %d (%s)' % (
                len([t for t in all_run if t['card']]), ', '.join(t['term'] for t in all_run if t['card']),
                len([t for t in none_run if t['card']]), ', '.join(t['term'] for t in none_run if t['card'])))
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
        report += late

    # ---------------------------------------------------------------- the opera: what each floor finds
    opera = opera_layer(names)
    if opera is None:
        report.append('opera: skipped (commons/data/opera/journey.json is not here)')
        BLIND.append('the opera: commons/data/opera/journey.json is not in this checkout, so its section would be left out')
    elif opera['unknown']:
        report.append('opera: skipped, a stop finds a word that is not one of the six: %s' % ', '.join(opera['unknown']))
    else:
        o_words, o_stops = opera['words'], opera['stops']
        wid = {x: i for i, x in enumerate(o_words)}
        first_at = {}
        for x in o_stops:
            for word in x['finds']:
                first_at.setdefault(word, x['floor'])
        met = sorted(first_at, key=lambda word: (first_at[word], next(x for x in o_stops if x['floor'] == first_at[word])['finds'].index(word)))
        few = [x for x in o_stops if x['touches'] < 2]
        w('/-! ## The opera: what each floor finds')
        w('')
        w('`commons/data/opera/journey.json` (Palle, 19 November 2026: "The songs should be read as one coherent journey,')
        w('the story of discovering what forms are possible, what topologies, what spaces, bodies, organizational')
        w('structures and their edges."). One stop for a floor. A stop says what it carries from the stop before and what')
        w('it discovers, in prose, which is not put here. It also names which of six words it is about, and how many')
        w('entries of the outline it touches: those are data.')
        w('%d stops, %d of them floors of the tower%s%s; tower floors without a stop: %s.' % (
            opera['all'], len(o_stops), ', in tower order' if opera['in_order'] else ', NOT in tower order',
            '' if not opera['off'] else ' (not floors: %s)' % ', '.join(opera['off']), ', '.join(opera['silent']) or 'none'))
        w('')
        w('THE SIX WORDS')
        for word in o_words:
            w('  %d  %-13s %s' % (wid[word], word, str(opera['six'][word]).replace('-/', '- /')))
        w('-/')
        w('')
        w('/-- One stop of the journey. -/')
        w('structure Stop where')
        w('  floor : Nat          -- the floor of the tower')
        w('  finds : List Nat     -- which of the six words it is about')
        w('  touches : Nat        -- how many entries of the outline the hand meets there')
        w('')
        w('def journey : List Stop := [')
        for i, x in enumerate(o_stops):
            w('  ⟨%d, %s, %d⟩%s  -- %s' % (x['floor'], lean_list(wid[word] for word in x['finds']), x['touches'],
                                           ',' if i < len(o_stops) - 1 else '', x['map']))
        w(']')
        w('')
        w('/-- The journey as a walk in which nothing is introduced: every word a stop finds is then an anomaly, and')
        w('    the anomalies in the order met are the order of finding. -/')
        w('def findingWalk : List Hall := journey.map (fun s => ⟨s.floor, [], s.finds⟩)')
        w('')
        w('set_option maxRecDepth 100000 in')
        w('/-- The order in which the opera finds its six words: %s. -/' % ', '.join(met))
        w('theorem the_order_the_opera_finds_its_words :')
        w('    distinctFrom [] (anomalies findingWalk) = %s := by decide +kernel' % lean_list(wid[word] for word in met))
        w('')
        w('set_option maxRecDepth 100000 in')
        w('/-- Where each is first found: %s. -/' % ', '.join('%s on F%03d %s' % (word, first_at[word], names[first_at[word]]) for word in met))
        w('theorem where_each_word_is_first_found :')
        w('    %s.map (fun word => (journey.find? (fun s => s.finds.contains word)).map (·.floor))' % lean_list(wid[word] for word in met))
        w('      = [%s] := by decide +kernel' % ', '.join('some %d' % first_at[word] for word in met))
        w('')
        rests += ['the_order_the_opera_finds_its_words', 'where_each_word_is_first_found']
        if 'body' in first_at:
            w('set_option maxRecDepth 100000 in')
            w('/-- The body ("%s") is first found on floor %d, %s. -/' % (opera['six']['body'], first_at['body'], names[first_at['body']]))
            w('theorem where_the_opera_first_finds_the_body :')
            w('    (journey.find? (fun s => s.finds.contains %d)).map (·.floor) = some %d := by decide +kernel' % (wid['body'], first_at['body']))
            w('')
            rests.append('where_the_opera_first_finds_the_body')
        w('set_option maxRecDepth 100000 in')
        if not few:
            w('/-- No stop is without the hand: every one touches at least two entries of the outline, and is about one')
            w('    or two of the six words. -/')
            w('theorem every_stop_is_touched :')
            w('    journey.all (fun s => decide (2 ≤ s.touches) && (s.finds.length == 1 || s.finds.length == 2)) = true := by')
            w('  decide +kernel')
            rests.append('every_stop_is_touched')
        else:
            w('/-- The stops that touch fewer than two entries of the outline: %s. -/' % ', '.join(x['map'] for x in few))
            w('theorem the_stops_touched_less_than_twice :')
            w('    (journey.filter (fun s => decide (s.touches < 2))).map (·.floor) = %s := by decide +kernel' % lean_list(x['floor'] for x in few))
            rests.append('the_stops_touched_less_than_twice')
        w('')
        report.append('opera: %d stops, %d on tower floors, in tower order %s; not floors: %s; floors without a stop: %s' % (
            opera['all'], len(o_stops), opera['in_order'], ', '.join(opera['off']) or 'none', ', '.join(opera['silent']) or 'none'))
        report.append('  words first found: %s' % ', '.join('%s F%03d %s' % (word, first_at[word], names[first_at[word]]) for word in met))
        report.append('  touches: %d in all, fewest %d at a stop; stops about one word %d, two %d' % (
            sum(x['touches'] for x in o_stops), min(x['touches'] for x in o_stops),
            sum(1 for x in o_stops if len(x['finds']) == 1), sum(1 for x in o_stops if len(x['finds']) == 2)))

    # ---------------------------------------------------------------- what an action leaves behind
    st = state_layer(names)
    if not st['walk']:
        BLIND.append('what an action leaves: no tutorial names a file under user:// that a script it prints writes; '
                     'the reading of the tutorials went quiet')
    else:
        sid = {p: i for i, p in enumerate(st['states'])}
        swalk = [(f, [sid[p] for p in leaves], [sid[p] for p in finds]) for f, leaves, finds in st['walk']]
        s_by = {f: (f, a, b) for f, a, b in swalk}
        found_states = distinct(s for _, _, finds in swalk for s in finds)

        def along(floors):
            return [s_by[f] for f in floors if f in s_by]

        def s_gap(gap):
            return 'none' if gap is None else 'some (%d, %d)' % gap

        w('/-! ## What an action leaves behind')
        w('')
        w('The second relation (`KnowledgeTreeLaws.lean`, its last part). A STATE is a file under `user://` that a')
        w('tutorial names. A hall TOUCHES it when the tutorial names the path, or when a script it prints calls a')
        w('function of a store it preloads. The HOME of a state is the first hall, in tower order, that touches it;')
        w('it counts only when a script that hall prints writes a file at all. A later hall that touches it FINDS it.')
        w('')
        for p in st['states']:
            readers = [(f, st['how'][(f, p)]) for f, _, finds in st['walk'] if p in finds]
            w('  %2d  %s   left on floor %d, %s' % (sid[p], p, st['home'][p], names[st['home'][p]]))
            for f, how in readers:
                w('        found on floor %d, %s, which %s' % (f, names[f], how))
        w('')
        if st['unwritten']:
            w('Named, and first by a hall whose printed scripts write no file, so not counted: %s.' % ', '.join(st['unwritten']))
            w('')
        w('NOT READ. Whether the hall offers another way: ML_Generative says "IMPORT reads that file ... Or CAPTURE at')
        w('least three separate takes here", and Primitives_Polythedra stops at "Bring a drawing from Trace." Both are')
        w('a `finds` below. And what the file must hold: Codex-OneSkin (forum 261208-gdaep) found that the drawing')
        w('must also have the three corners the student chose, and that they must not lie on one line.')
        w('-/')
        w('')
        w('/-- Every hall that leaves a state or finds one, in tower order. `intro`: the states acting here leaves.')
        w('    `uses`: the states it finds, left by the action of an earlier hall. -/')
        w('def leavings : List Hall := [')
        for i, (f, a, b) in enumerate(swalk):
            w('  ⟨%d, %s, %s⟩%s  -- %s' % (f, lean_list(a), lean_list(b), ',' if i + 1 < len(swalk) else '', names[f]))
        w(']')
        w('')
        w('/-- The halls among these floors that leave or find something, in the order the floors are given. -/')
        w('def leavingsAlong (floors : List Nat) : List Hall := floors.filterMap (fun f => leavings.find? (fun h => h.floor == f))')
        w('')
        w('/-- This one is arranged by the reading, not found: a state\'s home is the first hall that touches it, so')
        w('    in tower order nothing is found before it is left. It is the ground the next statements stand on: a')
        w('    visitor who walks every floor and does everything lacks nothing. -/')
        w('theorem doing_everything_in_tower_order_lacks_nothing : Closed [] (leftBehind (actedEverywhere leavings)) := by')
        w('  decide +kernel')
        w('')
        rests.append('doing_everything_in_tower_order_lacks_nothing')
        homes_found = distinct(st['home'][st['states'][s]] for s in found_states)
        homes_found.sort()
        skipped = []
        for hf in homes_found:
            masked = [(f, [] if f == hf else a, b) for f, a, b in swalk]
            skipped.append(first_gap([], masked))
        w('/-- Pass one hall without doing the thing, and do everything else. For each hall whose action somebody')
        w('    later finds (floors %s): the floor where the walk then stops, and the state it lacks. -/' % ', '.join(str(f) for f in homes_found))
        w('theorem pass_one_hall_and_a_later_one_stops :')
        w('    %s.map (fun f => firstGap [] (leftBehind (leavings.map (fun h => ⟨h, h.floor != f⟩)))) =' % lean_list(homes_found))
        w('      [%s] := by decide +kernel' % ', '.join(s_gap(g) for g in skipped))
        w('')
        rests.append('pass_one_hall_and_a_later_one_stops')
        w('/-- A visitor who does nothing anywhere must be handed every state any hall finds. By')
        w('    `a_visit_closes_exactly_on_what_it_inherits` this is the least such a visitor needs of what others did,')
        w('    and with it the visit closes. -/')
        w('theorem what_a_visitor_who_only_passes_must_inherit :')
        w('    distinctFrom [] (anomalies (leftBehind (passedEverywhere leavings))) = %s' % lean_list(found_states))
        w('      ∧ Closed %s (leftBehind (passedEverywhere leavings)) := by decide +kernel' % lean_list(found_states))
        w('')
        rests.append('what_a_visitor_who_only_passes_must_inherit')
        # the university tracks, walked on the second relation
        s_tracks = []
        for key, order in tracks.items():
            low = key[0].lower() + key[1:]
            s_tracks.append((low, key, order))
            if low in repaired_tracks:
                s_tracks.append((low + 'Repaired', key + ' repaired', repaired_tracks[low]))
        t_gaps = [(low, label, first_gap([], along(order))) for low, label, order in s_tracks]
        w('/-- The university tracks, walked on this second relation with everything done: where each first finds a')
        w('    state nothing on the track left. A repaired track is the one the file relation asked for above. -/')
        w('theorem the_tracks_on_what_an_action_leaves :')
        w('    [%s].map (fun t => firstGap [] (leavingsAlong (t.map (·.floor)))) =' % ', '.join(low for low, _, _ in t_gaps))
        w('      [%s] := by decide +kernel' % ', '.join(s_gap(g) for _, _, g in t_gaps))
        w('')
        rests.append('the_tracks_on_what_an_action_leaves')
        # a track for every hall, on the second relation
        lacking = {}
        for mode, tag in (('by hand', 'ByHand'), ('with the study folders', 'WithFolders')):
            found = all_tracks[mode]
            alone_l = [f for f, t in found.items() if t == [f] and first_gap([], along(t)) is not None]
            lean_l = [f for f, t in found.items() if t != [f] and first_gap([], along(t)) is not None]
            lacking[mode] = (alone_l, lean_l)
            low = 'by_hand' if tag == 'ByHand' else 'with_folders'
            w('/-- %s: the halls whose own track closes on the files and still lacks a state somewhere along it.' % mode.capitalize())
            w('    First those that need no other hall, then those that lean on others. %s -/' % (
                'A folder can hand over a script. It cannot hand over what the student did.' if tag == 'WithFolders'
                else 'A student who wrote every carried file walked the halls they came from.'))
            w('theorem the_tracks_%s_that_lack_what_an_action_left :' % low)
            w('    (alone%s.filter (fun f => (firstGap [] (leavingsAlong [f])).isSome),' % tag)
            w('     (tracks%s.filter (fun t => (firstGap [] (leavingsAlong t.2)).isSome)).map (·.1)) =' % tag)
            w('      (%s, %s) := by decide +kernel' % (lean_list(alone_l), lean_list(lean_l)))
            w('')
            rests.append('the_tracks_%s_that_lack_what_an_action_left' % low)
        report.append('what an action leaves: %d states, %d of them found by a later hall; homes %s' % (
            len(st['states']), len(found_states), ', '.join('F%03d %s' % (f, names[f]) for f in homes_found)))
        for (hf, gap) in zip(homes_found, skipped):
            report.append('  pass floor %d %s without acting: stops at floor %d %s, lacking %s' % (
                hf, names[hf], gap[0], names[gap[0]], st['states'][gap[1]]))
        for low, label, gap in t_gaps:
            report.append('  %s on the second relation: %s' % (label, 'lacks nothing' if gap is None else
                          'first lacks %s at floor %d %s' % (st['states'][gap[1]], gap[0], names[gap[0]])))
        for mode, (alone_l, lean_l) in lacking.items():
            report.append('  tracks %s that still lack a state: alone %s; leaning %s' % (
                mode, ['F%03d %s' % (f, names[f]) for f in alone_l], ['F%03d %s' % (f, names[f]) for f in lean_l]))

    lines, taken = lift_counts(lines, COUNTS)
    rests = [name for name in rests if name not in taken]
    w = lines.append
    w('/-! ## What each statement rests on -/')
    w('')
    for name in rests:
        w('#print axioms %s' % name)
    w('')
    w('end AdaTree')
    moved, _old = counts_moved(taken)
    if '--counts' in sys.argv:
        for line in moved:
            print(line)
        raise SystemExit(1 if len(moved) > 1 or _old is None else 0)
    if BLIND and '--partial' not in sys.argv:
        print('NOT WRITTEN: %s is left as it was. This run could not read %d thing%s the file stands on:' % (
            OUT.name, len(BLIND), '' if len(BLIND) == 1 else 's'))
        for line in BLIND:
            print('  - ' + line)
        print('Repair the reading, or run again with --partial to write a file that says less.')
        raise SystemExit(3)
    write_checked(OUT, '\n'.join(lines) + '\n')
    if _old is None or len(moved) > 1:
        write_counts(taken)
    for line in BLIND:
        report.append('PARTIAL: ' + line)
    report.append('laws: %d theorems in %s, written by hand; %d statements here; %s' % (
        len(law_names), LAWS_FILE, len(rests), moved[0]))
    report.extend(moved[1:])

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
    if '--check' in sys.argv:
        raise SystemExit(run_the_kernel())
