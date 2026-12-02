"""Pack PixelLab character downloads into the office sprite sheets.

Each character (docs/art.md lists the PixelLab ids) is downloaded as a ZIP
of `<state>/animations/<name>/<direction>/frame_NNN.png`. This packs the
four diagonal directions of every animation into one sheet per character,
one row per animation and direction, and writes the layout next to it as
JSON for `CharacterSheet` (app/lib/office/models/character_sheet.dart).

    python3 tool/office/characters.py <downloads dir>

where the downloads dir holds one unzipped folder per character named
intern, resident and nurse. Frames come on canvases of different sizes
(72 px templates, ~92 px custom animations); each is centred in a common
cell so the feet never move.
"""

import glob
import json
import os
import sys

from PIL import Image

OUT = os.path.join(
    os.path.dirname(__file__), '..', '..', 'app', 'assets', 'images', 'office',
    'characters',
)
DIRECTIONS = ['south-east', 'south-west', 'north-west', 'north-east']
# Frames per second for each pose; walking is timed in code to the step.
FPS = {'idle': 4, 'walk': 8, 'talk': 7, 'drink': 6, 'type': 9, 'read': 4,
       'yawn': 6, 'pager': 5, 'facepalm': 6}
# The sole line of the 72 px rotation canvas the characters were drawn on.
BASE = 72
FEET_Y = 62


def pack(downloads: str, name: str) -> None:
    rows = []
    for anim_dir in sorted(glob.glob(os.path.join(downloads, name, '*', 'animations', '*'))):
        pose = os.path.basename(anim_dir)
        for direction in DIRECTIONS:
            frames = sorted(glob.glob(os.path.join(anim_dir, direction, 'frame_*.png')))
            if frames:
                rows.append((pose, direction, [Image.open(f).convert('RGBA') for f in frames]))
    cell = max(max(frame.size) for _, _, frames in rows for frame in frames)
    cell += cell % 2
    columns = max(len(frames) for _, _, frames in rows)
    sheet = Image.new('RGBA', (cell * columns, cell * len(rows)), (0, 0, 0, 0))
    animations = {}
    for y, (pose, direction, frames) in enumerate(rows):
        entry = animations.setdefault(
            pose, {'frames': len(frames), 'fps': FPS.get(pose, 6), 'rows': {}})
        if entry['frames'] != len(frames):
            raise SystemExit(f'{name}/{pose}: directions differ in length')
        entry['rows'][direction] = y
        for x, frame in enumerate(frames):
            sheet.alpha_composite(
                frame,
                (x * cell + (cell - frame.width) // 2, y * cell + (cell - frame.height) // 2),
            )
    os.makedirs(OUT, exist_ok=True)
    sheet.save(os.path.join(OUT, f'{name}.png'), optimize=True)
    layout = {
        'cell': [cell, cell],
        'feet': [cell // 2, (cell - BASE) // 2 + FEET_Y],
        'animations': animations,
    }
    with open(os.path.join(OUT, f'{name}.json'), 'w') as out:
        json.dump(layout, out, indent=1)
        out.write('\n')
    print(name, sheet.size, {pose: a['frames'] for pose, a in animations.items()})


if __name__ == '__main__':
    for character in ['intern', 'resident', 'nurse']:
        pack(sys.argv[1], character)
