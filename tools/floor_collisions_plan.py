#!/usr/bin/env python3
"""Draw what tools/probes/floor_collisions.gd found: a floor from above, one box a work, and every place where two
boxes overlap coloured by what the parts say in three dimensions.

    python tools/floor_collisions_plan.py ada_run/improve/<folder>/collisions.json [out.png]

  green   the boxes overlap and the works do not meet: one over the other, one inside the other's open frame,
          or only the boxes (the plan's alarm, not the room's)
  amber   touching: resting against each other, under 2 cm
  red     intersecting: surfaces through each other, with the depth in centimetres at the place it is deepest
A work whose box covers most of the floor (a hall, a trace volume) is drawn as an outline only.
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

FINE = {'boxes only', 'apart in height', 'nested'}
SCALE, PAD = 30, 40   # pixels a metre


def main():
    src = Path(sys.argv[1])
    data = json.loads(src.read_text(encoding='utf-8'))
    works = {w['id']: w for w in data['works'] if w['kind'] != 'building' and w['parts']}
    x0 = min(-21.0, min(w['box'][0] for w in works.values())); x1 = max(21.0, max(w['box'][2] for w in works.values()))
    z0 = min(-9.0, min(w['box'][1] for w in works.values())); z1 = max(9.0, max(w['box'][3] for w in works.values()))
    px = lambda x, z: (PAD + (x - x0) * SCALE, PAD + 30 + (z - z0) * SCALE)   # north (-z) at the top
    img = Image.new('RGB', (int(PAD * 2 + (x1 - x0) * SCALE), int(PAD * 2 + 60 + (z1 - z0) * SCALE)), (243, 242, 238))
    d = ImageDraw.Draw(img, 'RGBA')
    d.rectangle([px(-21, -9), px(21, 9)], fill=(231, 228, 221), outline=(120, 120, 120))
    big = lambda w: (w['box'][2] - w['box'][0]) * (w['box'][3] - w['box'][1]) > 150
    for w in works.values():
        b = w['box']
        if big(w): d.rectangle([px(b[0], b[1]), px(b[2], b[3])], outline=(150, 150, 170))
        else: d.rectangle([px(b[0], b[1]), px(b[2], b[3])], fill=(170, 168, 160, 150), outline=(90, 90, 90))
    counts = {}
    for e in data['pairs']:
        counts[e['verdict']] = counts.get(e['verdict'], 0) + 1
        a, b = works.get(e['a']), works.get(e['b'])
        colour = (60, 150, 90) if e['verdict'] in FINE else (225, 150, 30) if e['verdict'] == 'touching' else (210, 40, 50)
        if a and b and not big(a) and not big(b):
            lo = (max(a['box'][0], b['box'][0]), max(a['box'][1], b['box'][1])); hi = (min(a['box'][2], b['box'][2]), min(a['box'][3], b['box'][3]))
            if hi[0] > lo[0] and hi[1] > lo[1]: d.rectangle([px(*lo), px(*hi)], fill=colour + (150,), outline=colour)
        if e['verdict'] not in FINE and e.get('where'):
            x, y = px(e['where'][0], e['where'][2])
            d.ellipse([x - 7, y - 7, x + 7, y + 7], outline=colour, width=3)
            d.text((x + 10, y - 6), '%s x %s  %.0f cm' % (e['a'], e['b'], e['depth_m'] * 100), fill=colour)
    for w in works.values():
        if not big(w): d.text(px(w['box'][0] + 0.05, w['box'][1] + 0.02), w['id'][:18], fill=(40, 40, 40))
    line = 'floor %d %s: %d works, %d parts.  ' % (data['floor'], data['map'], len(data['works']), data['parts'])
    line += '  '.join('%s %d' % (k, v) for k, v in sorted(counts.items()))
    d.text((PAD, 12), line, fill=(20, 20, 20))
    d.text((PAD, img.height - 26), 'green: boxes overlap, works do not meet    amber: touching    red: intersecting (depth)', fill=(60, 60, 60))
    out = Path(sys.argv[2]) if len(sys.argv) > 2 else src.with_name('collisions_plan.png')
    img.save(out)
    print(out)


if __name__ == '__main__':
    main()
