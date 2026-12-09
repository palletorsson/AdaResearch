"""Shared editor/CLI validation for Void content; never mutates a source file."""
from pathlib import Path
import json
import sys
import math
from jsonschema import Draft7Validator

ROOT = Path(__file__).resolve().parents[1]
VOID = ROOT / 'commons/void'

def available_artifacts():
    items = {}
    for file in sorted((ROOT / 'commons/artifacts/registry').glob('*.json')):
        doc = json.loads(file.read_text(encoding='utf-8-sig'))
        for key, item in doc.get('artifacts', {}).items():
            if isinstance(item, dict) and item.get('scene') and (ROOT / item['scene'].removeprefix('res://')).is_file():
                items[key] = {'scene': item['scene'], 'label': item.get('name', key)}
    items.update(json.loads((VOID / 'catalog.json').read_text(encoding='utf-8'))['artifacts'])
    return items

def overlaps(a, b):
    return a[0] < b[2] and a[2] > b[0] and a[1] < b[3] and a[3] > b[1]


def rect(x, z, width, depth):
    return (x-width/2, z-depth/2, x+width/2, z+depth/2)


def original_scale_allowances(frame_path):
    """Only an inventoried museum scale may exceed the ordinary editor ceiling.

    This preserves as-is source transfers (including malformed original tokens)
    without raising the schema limit for arbitrary new or edited object sizes.
    """
    frame_path = frame_path or VOID/'layout.json'
    path = frame_path.parent/'source-inventory.json'
    paths = [path]
    # The main spine retains each imported floor's original transfer provenance.
    # Original outsize scales remain inventoried exceptions, never a new default.
    if frame_path == VOID/'layout.json':
        layout = json.loads(frame_path.read_text(encoding='utf-8-sig'))
        for trial in {s['trial'] for s in layout.get('floor_sources', {}).values()}:
            if trial and all(c.isalnum() or c in '_-' for c in trial):
                paths.append(VOID/'trials'/trial/'source-inventory.json')
    allowed = set()
    for path in paths:
        if path.is_file():
            for item in json.loads(path.read_text(encoding='utf-8-sig')).get('placements', []):
                parts = item['token'].split('#')[0].split(':')
                try: scale = float(parts[3]) if len(parts)>3 else 1.0
                except ValueError: continue
                if math.isfinite(scale) and scale>16: allowed.add((item['artifact'],scale))
    return allowed


def retained_original_scale(error, data, allowed):
    path = list(error.path)
    if error.validator != 'maximum' or len(path)!=5 or path[0]!='floors' or path[2] not in ('artifacts','copies') or path[4]!='scale':
        return False
    item = data['floors'][path[1]][path[2]][path[3]]
    return (item.get('artifact'),error.instance) in allowed


def validate(data, frame_path=None):
    schema = json.loads((VOID / 'rooms.schema.json').read_text(encoding='utf-8'))
    allowed = original_scale_allowances(frame_path)
    errors = [f'{"/".join(map(str, e.path))}: {e.message}' for e in Draft7Validator(schema).iter_errors(data)
              if not retained_original_scale(e,data,allowed)]
    if errors:
        return errors
    catalog = json.loads((VOID / 'catalog.json').read_text(encoding='utf-8'))
    frame = json.loads((frame_path or VOID / 'layout.json').read_text(encoding='utf-8'))
    if len(data['floors']) != len(frame['levels']):
        return ['Floor record count must match layout levels']
    artifacts = available_artifacts()
    # Authored Void-only floors can be registered in the spine without an old
    # grid map (for example Trans_Carousel). They are not missing resources.
    spine_maps = {f['map'] for f in json.loads((VOID / 'spine.json').read_text(encoding='utf-8')).get('floors', [])}
    shafts = [rect(s['x'], 0, frame['shaft_width'], frame['shaft_depth']) for s in frame['shafts']]
    columns = [rect(x,z,frame['column_width'],frame['column_width']) for x in frame['column_x'] for z in frame['column_z']]
    for index, floor in enumerate(data['floors']):
        prefix = f'Floor {index}'
        if floor['map'] and floor['map'] not in spine_maps and not (ROOT / 'commons/maps' / floor['map'] / 'map_data.json').exists():
            errors.append(f'{prefix}: unknown map')
        if floor['origin'] and index != 0:
            errors.append(f'{prefix}: world zero belongs on the roof')
        protected = [rect(-6,4.5,1.2,1.2)]
        descent = frame.get('descent', {})
        if descent.get('mode') == 'balcony':
            for target in [index, index+1]:
                if 1 <= target < len(frame['levels']) and target <= len(descent.get('balcony_sides', [])) and target not in descent.get('shaft_corner_floors', []):
                    side = 1 if descent['balcony_sides'][target-1] == 'south' else -1
                    protected.append(rect(0,side*(frame['depth']/2-1),2.0,2.0))
        if floor['origin']: protected.append(rect(0,0,1.6,1.6))
        cells = [rect(x+.5,z+.5,1,1) for x,z in floor['impact_cells']]
        def placement(bounds, label, walkable_obstacle=True):
            if bounds[0] < -frame['width']/2 or bounds[2] > frame['width']/2 or bounds[1] < -frame['depth']/2 or bounds[3] > frame['depth']/2:
                errors.append(f'{prefix}: {label} leaves the structural floor')
            if not floor.get('solid_slab', False) and any(overlaps(bounds,b) for b in shafts):
                errors.append(f'{prefix}: {label} overlaps a shaft')
            if walkable_obstacle and any(overlaps(bounds,b) for b in protected): errors.append(f'{prefix}: {label} blocks a checkpoint, balcony approach or origin')
            if walkable_obstacle and any(overlaps(bounds,b) for b in cells): errors.append(f'{prefix}: {label} overlaps a catalyst cell')
        construction_ids = set()
        for part in floor.get('construction', []):
            if part['id'] in construction_ids: errors.append(f'{prefix}: duplicate construction ID')
            construction_ids.add(part['id'])
            if not all(math.isfinite(v) for v in part['position'] + part.get('travel', [])):
                errors.append(f'{prefix}: invalid construction coordinates')
            # A gantry's fixed posts/braces may anchor on the slab below. Moving
            # decks and ordinary construction retain their own-storey limits.
            below = 0
            if part['kind'] in ('support', 'scaffold_brace') and index+1 < len(frame['levels']):
                below = frame['levels'][index+1] - frame['levels'][index]
            if part['position'][1] < below or part['position'][1] > frame['storey_height']-.4:
                errors.append(f'{prefix}: construction height outside storey')
            if part['kind']=='platform':
                travel=part.get('travel', [0,0,-8])
                if sum(v*v for v in travel)<.01: errors.append(f'{prefix}: platform needs a nonzero journey')
                end=part['position'][1]+travel[1]
                if end<.2 or end>frame['storey_height']-.4: errors.append(f'{prefix}: platform destination outside storey')
            if part['kind']=='rotating_platform':
                if part['position'][1]<.2: errors.append(f'{prefix}: rotating deck top must be above the floor')
                if not all(math.isfinite(part.get(k, v)) for k,v in [('angle',-90),('turn_speed',9),('length',8),('pause',6)]):
                    errors.append(f'{prefix}: invalid rotation settings')
        stations, ids, occupied, standing = set(), set(), [], []
        for item in floor['artifacts'] + floor.get('copies', []):
            is_copy = item in floor.get('copies', [])
            if item['artifact'] not in artifacts: errors.append(f'{prefix}: artifact is not in the registry or its scene is missing')
            config = item.get('config', {})
            if item['height'] > frame['storey_height']-.4:
                errors.append(f'{prefix}: artifact anchor exceeds storey clearance')
            overrides = config.get('parts', {})
            if overrides or config.get('only_parts'):
                manifests = json.loads((VOID / 'line_parts.json').read_text(encoding='utf-8'))
                known = manifests.get(item['artifact'], manifests.get(item['artifact'].removeprefix('void_lines_'), {}))
                recipe = config.get('playground_recipe')
                if isinstance(recipe, dict) and isinstance(recipe.get('parts'), list):
                    known = set(known) | {part['id'] for part in recipe['parts'] if isinstance(part, dict) and isinstance(part.get('id'), str)}
                for name in config.get('only_parts', []):
                    if name not in known: errors.append(f'{prefix}: unknown copied part {name}')
                for name, transform in overrides.items():
                    if name not in known: errors.append(f'{prefix}: unknown artifact part {name}')
                    for values in transform.values():
                        if not all(math.isfinite(v) for v in values): errors.append(f'{prefix}: invalid part transform')

            if is_copy and 'editor_source' not in config: errors.append(f'{prefix}: copied artifact needs its preview source')
            if 'editor_source' in config:
                source = config['editor_source']
                source_count = len(json.loads((VOID / 'rooms.json').read_text(encoding='utf-8'))['floors']) if source.get('shared') else len(data['floors'])
                if source.get('trial'):
                    trials = json.loads((VOID/'trials/playable.json').read_text(encoding='utf-8'))['trials']
                    definition = trials.get(source['trial'])
                    if definition:
                        resource = definition.get('rooms', '')
                        if resource.startswith('res://commons/void/trials/') and '..' not in resource:
                            source_count = len(json.loads((ROOT/resource[6:]).read_text(encoding='utf-8'))['floors'])
                        else: errors.append(f'{prefix}: invalid preview trial resource')
                    else: errors.append(f'{prefix}: unregistered preview trial')
                if source['floor'] >= source_count: errors.append(f'{prefix}: invalid preview source floor')
                # The source points to a geometry export, not a live dependency.
                # Copies remain valid if their source instance is later removed.
            # Four electrical stations can supply multiple curated objects.
            if item['id'] in ids: errors.append(f'{prefix}: duplicate artifact ID')
            if not is_copy: stations.add(item['station'])
            ids.add(item['id'])
            x,z = item.get('position', catalog['stations'][item['station']])
            # A minimum access footprint, not an inferred full registry mesh bound.
            bounds = rect(x,z,1.3,1.3)
            placement(bounds, 'artifact '+item['id'])
            if any(overlaps(bounds,b) for b in columns): errors.append(f'{prefix}: artifact {item["id"]} overlaps a column')
            if any(overlaps(bounds,b) for b in occupied): errors.append(f'{prefix}: artifact access footprints overlap')
            occupied.append(bounds)
            if not artifacts.get(item['artifact'], {}).get('wall_mounted', False): standing.append(bounds)
        basins = []
        for x,z,w,d in floor.get('basin', {}).get('rects', []):
            bounds = (x,z,x+w,z+d)
            placement(bounds, 'basin')
            if any(overlaps(bounds,b) for b in columns): errors.append(f'{prefix}: basin overlaps a column')
            basins.append(bounds)
        wall_ids = set(); wall_bounds = []
        for wall in floor['walls']:
            x1,z1 = wall['from']; x2,z2 = wall['to']
            if wall['id'] in wall_ids: errors.append(f'{prefix}: duplicate wall ID')
            wall_ids.add(wall['id'])
            if (x1 == x2) == (z1 == z2): errors.append(f'{prefix}: wall must be a nonzero horizontal or vertical segment')
            if wall.get('base',0)+wall['height'] > frame['storey_height']-.6: errors.append(f'{prefix}: wall exceeds storey clearance')
            bounds = (min(x1,x2)-.09,min(z1,z2)-.09,max(x1,x2)+.09,max(z1,z2)+.09)
            low = wall.get('base',0) < 2.3
            placement(bounds, 'wall '+wall['id'], low)
            if low and any(overlaps(bounds,b) for b in standing): errors.append(f'{prefix}: wall covers an artifact access footprint')
            if low and any(overlaps(bounds,b) for b in basins): errors.append(f'{prefix}: wall covers the basin')
            if low: wall_bounds.append(bounds)
        prop_ids = set()
        for prop in floor.get('props',[]):
            if prop['id'] in prop_ids: errors.append(f'{prefix}: duplicate prop ID')
            prop_ids.add(prop['id'])
            size = catalog['props'][prop['kind']]['size']; scale = prop['scale']
            w,h,d = [v*scale for v in size]
            if prop['facing'] % 360 in [90,270]: w,d = d,w   # -90 is a quarter turn too; any other angle keeps the unturned box
            x,z = prop['position']; bounds = rect(x,z,w,d)
            placement(bounds, 'prop '+prop['id'])
            # a prop the catalogue marks reaches_ceiling (props, closure backdrops, dust sheets) is meant to meet the slab above:
            # it may stand as tall as the clear storey, never taller
            limit = frame['storey_height']-frame.get('slab_thickness',.36) if catalog['props'][prop['kind']].get('reaches_ceiling') else frame['storey_height']-.6
            if h > limit+1e-6: errors.append(f'{prefix}: prop exceeds storey clearance')
            if any(overlaps(bounds,b) for b in columns): errors.append(f'{prefix}: prop overlaps a column')
            if any(overlaps(bounds,b) for b in occupied): errors.append(f'{prefix}: prop covers an artifact access footprint')
            if any(overlaps(bounds,b) for b in wall_bounds): errors.append(f'{prefix}: prop intersects a wall')
            if any(overlaps(bounds,b) for b in basins): errors.append(f'{prefix}: prop covers the basin')
        if floor['origin'] and any(-1 <= x <= 0 and -1 <= z <= 0 for x,z in floor['impact_cells']): errors.append(f'{prefix}: catalyst cells overlap the origin')
    return errors


_READ = []


def measured_offsets():
    """(map, row id) -> the row's box as the tower drew it, relative to its pivot, with the facing and scale it had
    then: (x0, z0, x1, z1, bottom, top, facing, scale). From the size surveys under ada_run/ (tools/void_size_survey.py),
    the newest run of a floor winning; where a run kept `foot`, the parts that begin below head height, that is the
    box. ada_run is not tracked: on a machine without the surveys this is empty and the catalogue is used."""
    if _READ:
        return _READ[0]      # read once in a process: the door asks twice, before and after a change
    out = {}
    _READ.append(out)
    runs = sorted((ROOT / 'ada_run/void-size-survey').glob('*-[0-9]*/survey.json'), key=lambda p: p.stat().st_mtime)
    for run in runs:
        try:
            floors = json.loads(run.read_text(encoding='utf-8'))['floors'].values()
        except (OSError, ValueError, KeyError):
            continue
        for floor in floors:
            for work in floor.get('works', []):
                box, at = work.get('foot') or work.get('box'), work.get('at')
                if box and at and all(isinstance(v, (int, float)) for v in list(box) + list(at)):
                    out[(floor.get('map'), work.get('id'))] = (box[0]-at[0], box[2]-at[1], box[3]-at[0], box[5]-at[1], box[1], box[4],
                                                               float(work.get('facing') or 0), float(work.get('scale') or 1))
    return out


def arrival_findings(data, frame_path=None):
    """What stands in a visitor's way where they land, and screens nobody can stand in front of.

    Advice for whoever places a row, never a refusal: a console can be meant to stand at the landing. Rows looked
    at and kept are named in commons/void/arrival_meant.json, {"<Map>": {"<row id>": "why"}}, and not reported.

    The landing is the floor's own spawn point (layout.json spawn_points: 25 floors do not land at (0, 7.8)) and
    the visitor looks along spawn_facing (north when none is given). A floor without a spawn point is not read.
      in the way   a prop taller than 0.35 m, or a work no larger than 4.5 m, that stands within 0.45 m of the line
                   from the landing to 1.5 m ahead and below 2 m. A work's box is the one the tower measured
                   (measured_offsets: it knows a console drawn two metres from its pivot), turned and scaled to
                   the row as it is now; without a measurement the catalogue footprint, or 1.3 m square.
      faces away   a science screen or film monitor with no floor 1.2 m in front of it (off the slab, or over a
                   shaft): its front is local +z.
    Not seen: a wall of a larger work across the way, legs the tower adds under a raised row, and anything drawn as
    a MultiMesh. tools/probes/arrival_clear.gd and a picture from the landing remain the proof.
    """
    frame = json.loads((frame_path or VOID / 'layout.json').read_text(encoding='utf-8-sig'))
    catalog = json.loads((VOID / 'catalog.json').read_text(encoding='utf-8'))
    try:
        meant = json.loads((VOID / 'arrival_meant.json').read_text(encoding='utf-8'))
    except (OSError, ValueError):
        meant = {}
    measured = measured_offsets() if frame_path is None else {}
    spawns, yaws = frame.get('spawn_points', {}), frame.get('spawn_facing', {})
    shafts = [rect(s['x'], 0, frame['shaft_width'], frame['shaft_depth']) for s in frame['shafts']]
    half_w, half_d = frame['width'] / 2, frame['depth'] / 2

    def turned(box, degrees):      # a box round the pivot, turned as a row's facing turns it (Godot: +z to +x at 90)
        c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
        corners = [(x * c + z * s, -x * s + z * c) for x in (box[0], box[2]) for z in (box[1], box[3])]
        return (min(p[0] for p in corners), min(p[1] for p in corners), max(p[0] for p in corners), max(p[1] for p in corners))

    found = []
    for index, floor in enumerate(data.get('floors', [])):
        kept = meant.get(floor.get('map') or '', {})
        works = floor.get('artifacts', []) + floor.get('copies', [])
        spawn = spawns.get(str(index))
        if isinstance(spawn, list) and len(spawn) == 3:
            yaw = float(yaws.get(str(index), 0))
            for row, is_prop in [(r, False) for r in works] + [(r, True) for r in floor.get('props', [])]:
                if row.get('id') in kept or 'position' not in row:
                    continue
                scale, facing, lift = float(row.get('scale') or 1), float(row.get('facing') or 0), float(row.get('height') or 0)
                seen = None if is_prop else measured.get((floor.get('map'), row.get('id')))
                if is_prop:
                    size = catalog['props'].get(row.get('kind'), {}).get('size', [1.3, 1.0, 1.3])
                    box, bottom, top = turned((-size[0]*scale/2, -size[2]*scale/2, size[0]*scale/2, size[2]*scale/2), facing), lift, lift + size[1]*scale
                elif seen:
                    grow = scale / seen[7] if seen[7] else 1.0
                    box, bottom, top = turned(tuple(v * grow for v in seen[:4]), facing - seen[6]), seen[4], seen[5]
                else:
                    # the catalogue writes a footprint as [width, depth], [width, height, depth] or {width, depth},
                    # and measurements.aabb_size as [width, height, depth] (useful for low floor aprons like tutorial_plinth)
                    art_meta = catalog['artifacts'].get(row.get('artifact')) or {}
                    aabb = (art_meta.get('measurements') or {}).get('aabb_size')
                    aabb_ok = isinstance(aabb, list) and len(aabb) == 3 and all(isinstance(v, (int, float)) and v > 0 for v in aabb)
                    foot = art_meta.get('footprint')
                    foot_h = None
                    if isinstance(foot, dict):
                        foot = [foot.get('width'), foot.get('depth')]
                    elif isinstance(foot, list) and len(foot) == 3:
                        foot_h = foot[1] if isinstance(foot[1], (int, float)) and foot[1] > 0 else None
                        foot = [foot[0], foot[2]]
                    usable = isinstance(foot, list) and len(foot) == 2 and all(isinstance(v, (int, float)) for v in foot)
                    if usable:
                        w, d = foot[0] * scale, foot[1] * scale
                    elif aabb_ok:
                        w, d = aabb[0] * scale, aabb[2] * scale
                    else:
                        w, d = 1.3, 1.3
                    h = (aabb[1] * scale) if aabb_ok else ((foot_h * scale) if foot_h is not None else 1.0)
                    box, bottom, top = turned((-w/2, -d/2, w/2, d/2), facing), lift, lift + h
                if top < .35 or bottom > 2.0:
                    continue      # underfoot, or overhead
                if not is_prop and max(box[2] - box[0], box[3] - box[1]) > 4.5:
                    continue      # a room or a hall: the visitor stands in it, it is not in their way
                x, z = row['position']
                # the box as the arriving visitor has it: across (to their right) and ahead
                span = turned((box[0] + x - spawn[0], box[1] + z - spawn[2], box[2] + x - spawn[0], box[3] + z - spawn[2]), -yaw)
                across, ahead = (span[0], span[2]), (-span[3], -span[1])      # looking north, north of the landing is ahead
                if across[0] < .45 and across[1] > -.45 and ahead[0] < 1.5 and ahead[1] > -.3:
                    where = 'on the spot where the visitor lands' if ahead[0] < .3 else '%.1f m in front of where the visitor lands' % ahead[0]
                    found.append(f"Floor {index}: {row['id']} stands {where}")
        if any(row.get('artifact') == 'void_slab_extension' for row in works):
            continue      # a side slab gives a screen at the edge somewhere to be seen from
        for row in works:
            kind = str(row.get('artifact'))
            if row.get('id') in kept or 'position' not in row or not (kind == 'science_screen' or kind.startswith('film_')):
                continue
            x, z = row['position']
            if abs(x) > half_w or abs(z) > half_d:
                continue
            turn = math.radians(float(row.get('facing') or 0))
            px, pz = x + math.sin(turn) * 1.2, z + math.cos(turn) * 1.2
            if abs(px) > half_w - .3 or abs(pz) > half_d - .3:
                found.append(f"Floor {index}: {row['id']} faces off the slab, nobody can stand in front of it")
            elif not floor.get('solid_slab', False) and any(b[0] < px < b[2] and b[1] < pz < b[3] for b in shafts):
                found.append(f"Floor {index}: {row['id']} faces a shaft's opening, nobody can stand in front of it")
    return found


def editor_validation(data, frame_path=None):
    """Placement heuristics advise the designer; invalid resources/data block save.

    The old 2D access rectangles cannot judge raised artifacts, intentional
    overlaps or beams across shafts. Keep these checks visible without rejecting
    the user's whole document because an unrelated floor has a warning.
    """
    issues = validate(data, frame_path)
    spatial = ('leaves the structural floor', 'overlaps a shaft',
               'blocks a checkpoint, balcony approach or origin',
               'overlaps a catalyst cell', 'overlaps a column',
               'artifact access footprints overlap', 'wall exceeds storey clearance',
               'wall covers an artifact access footprint', 'wall covers the basin',
               'prop exceeds storey clearance', 'prop covers an artifact access footprint',
               'prop intersects a wall', 'prop covers the basin',
               'catalyst cells overlap the origin',
               # a work's height is placement too: one row above its storey on one floor refused every save (2026-12-08)
               'artifact anchor exceeds storey clearance')
    warnings = [issue for issue in issues if any(issue.endswith(s) for s in spatial)]
    errors = [issue for issue in issues if issue not in warnings]
    allowed = original_scale_allowances(frame_path)
    for index,floor in enumerate(data.get('floors', [])):
        for item in floor.get('artifacts', [])+floor.get('copies', []):
            if (item.get('artifact'),item.get('scale')) in allowed:
                warnings.append(f"Floor {index}: {item['id']} retains original museum scale {item['scale']}, above the ordinary editor limit; spatial integration is pending")
    try:
        warnings += arrival_findings(data, frame_path)
    except Exception as error:      # advice must never stop a save
        warnings.append('arrival advice could not be read: %s' % error)
    return {'valid': not errors, 'errors': errors, 'warnings': warnings}


if __name__ == '__main__':
    if '--arrival' in sys.argv:      # the arrival advice alone, for the floor file as it stands
        sys.stdout.reconfigure(encoding='utf-8')
        print(chr(10).join(arrival_findings(json.loads((VOID / 'rooms.json').read_text(encoding='utf-8')))))
        sys.exit(0)
    if '--catalog' in sys.argv:
        print(json.dumps(available_artifacts()))
        sys.exit(0)
    try:
        trial = next((a.split('=',1)[1] for a in sys.argv if a.startswith('--trial=')), '')
        definition = json.loads((VOID/'trials/playable.json').read_text(encoding='utf8'))['trials'][trial] if trial else {}
        frame_path = ROOT / definition['layout'].removeprefix('res://') if trial else None
        rooms_path = ROOT / definition['rooms'].removeprefix('res://') if trial else VOID/'rooms.json'
        # stdin as UTF-8 bytes: the console codec (cp1252 here) turns one dash into three characters, and a
        # 199-character label then counts as 201 and is refused as too long (2026-12-08)
        data = json.loads(sys.stdin.buffer.read().decode('utf-8-sig')) if '--stdin' in sys.argv else json.loads(rooms_path.read_text(encoding='utf-8'))
        report = editor_validation(data, frame_path) if '--editor' in sys.argv else None
        errors = report['errors'] if report else validate(data, frame_path)
    except Exception as exc:
        errors = [str(exc)]
    print(json.dumps(report if 'report' in locals() and report is not None else {'valid': not errors, 'errors': errors}))
    sys.exit(bool(errors))
