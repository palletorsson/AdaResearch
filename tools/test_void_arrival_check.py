"""The arrival advice of tools/validate_void_rooms.py: does it speak when it should, and stay silent when it should?

    python tools/test_void_arrival_check.py

No Godot, no size surveys: the frame is passed by path, so only the catalogue's sizes are used and the result is
the same on every machine. Each case is one row on an otherwise empty floor of the real tower frame.
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from validate_void_rooms import VOID, arrival_findings  # noqa: E402

FRAME = VOID / 'layout.json'
SPAWNS = json.loads(FRAME.read_text(encoding='utf-8-sig'))['spawn_points']


def said(index, artifacts=(), props=()):
    floors = [{'map': '', 'artifacts': [], 'props': []} for _ in range(index + 1)]
    floors[index] = {'map': 'Test_Floor', 'artifacts': list(artifacts), 'props': list(props)}
    return arrival_findings({'floors': floors}, FRAME)


def lamp(x, z):
    return {'id': 'lamp', 'kind': 'work_light', 'position': [x, z], 'facing': 180, 'scale': 1}


def screen(x, z, facing):
    return {'id': 'screen', 'artifact': 'science_screen', 'position': [x, z], 'facing': facing, 'height': 1.5, 'scale': 1}


def main():
    usual = next(int(k) for k, v in SPAWNS.items() if v == [0, 0.06, 7.8])
    elsewhere = next(int(k) for k, v in SPAWNS.items() if len(v) == 3 and abs(v[0]) > 10)
    ex, _, ez = SPAWNS[str(elsewhere)]
    cases = [
        ('a lamp 1.2 m in front of the landing is said', said(usual, props=[lamp(0, 6.6)]), 1),
        ('the same lamp 3 m to the side is not', said(usual, props=[lamp(3, 6.6)]), 0),
        ('a lamp 3 m ahead is not: that is a work to walk up to', said(usual, props=[lamp(0, 4.2)]), 0),
        ('a work on the landing itself is said', said(usual, artifacts=[{'id': 'sphere', 'artifact': 'dark_sphere', 'position': [0, 8], 'facing': 0, 'height': 0, 'scale': 1}]), 1),
        ('a work hung at 3 m over the landing is not', said(usual, artifacts=[{'id': 'cloud', 'artifact': 'dark_sphere', 'position': [0, 7], 'facing': 0, 'height': 3.0, 'scale': 1}]), 0),
        ('the landing is the floor\'s own: on a floor that lands elsewhere, a lamp at (0, 6.6) is not in the way', said(elsewhere, props=[lamp(0, 6.6)]), 0),
        ('... and a lamp 1.2 m north of that floor\'s landing is', said(elsewhere, props=[lamp(ex, ez - 1.2)]), 1),
        ('a screen at the south edge facing south is said', said(usual, artifacts=[screen(16, 8, 0)]), 1),
        ('the same screen facing north is not', said(usual, artifacts=[screen(16, 8, 180)]), 0),
        ('a screen facing a shaft\'s opening is said', said(usual, artifacts=[screen(-6.5, 0, 270)]), 1),
    ]
    failed = 0
    for name, got, want in cases:
        ok = len(got) == want
        failed += not ok
        print('ok  ' if ok else 'NO  ', name, '' if ok else '-> %s' % got)
    print('%d of %d' % (len(cases) - failed, len(cases)))
    return failed


if __name__ == '__main__':
    sys.exit(main())
