"""Pack PixelLab character downloads into the office sprite sheets.

Each character (docs/art.md lists the PixelLab ids) is downloaded as a ZIP
of `<state>/rotations/<direction>.png` and
`<state>/animations/<name>/<direction>/frame_NNN.png`. This packs the four
diagonal directions of every animation into one sheet per character, one
row per animation and direction, and writes the layout next to it as JSON
for `CharacterSheet` (app/lib/office/models/character_sheet.dart).

    python3 tool/office/characters.py <downloads dir>

where the downloads dir holds one unzipped folder per character named
doctor_1 to doctor_6 (the doctors a player picks from, docs/art.md),
resident and nurse. Frames come on canvases of different sizes
(144 px rotations and templates, ~190 px custom animations); each is
centred on a common canvas so the feet never move, then every cell is
cropped to the pixels the character ever uses.

The idle pose is not a PixelLab animation. Generated idles sway and
bounce too much for someone standing in a room all day, so the idle is
made here from the standing frame: a slow breath, the body above the
waist sinking one pixel and coming back.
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
FPS = {'walk': 8, 'talk': 7, 'drink': 6, 'type': 9, 'read': 4,
       'yawn': 6, 'pager': 5, 'facepalm': 6}
# Seconds per frame of the idle: stand, breathe in, hold, breathe out.
IDLE_FPS = 1.6
CANVAS = 200


def centred(frame: Image.Image) -> Image.Image:
    canvas = Image.new('RGBA', (CANVAS, CANVAS), (0, 0, 0, 0))
    canvas.alpha_composite(
        frame, ((CANVAS - frame.width) // 2, (CANVAS - frame.height) // 2))
    return without_halo(canvas)


def without_halo(frame: Image.Image) -> Image.Image:
    """Drops a stray pure-white fringe: now and then a generated frame
    comes with a one-pixel white line around the whole figure. The art's
    own edge is always a darker outline, so a near-white pixel that touches
    transparency is never meant."""
    px = frame.load()
    fringe = []
    for y in range(1, CANVAS - 1):
        for x in range(1, CANVAS - 1):
            r, g, b, a = px[x, y]
            if a > 200 and min(r, g, b) > 235 and any(
                    px[x + dx, y + dy][3] < 50
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                fringe.append((x, y))
    for x, y in fringe:
        px[x, y] = (0, 0, 0, 0)
    return frame


def breath(frame: Image.Image) -> Image.Image:
    """The standing frame with everything above the waist one pixel lower:
    the waist row is dropped, so the feet and the outline stay put."""
    left, top, right, bottom = frame.getbbox()
    waist = top + round((bottom - top) * 0.55)
    out = frame.copy()
    out.paste((0, 0, 0, 0), (0, top, CANVAS, waist + 1))
    out.alpha_composite(frame.crop((0, top, CANVAS, waist)), (0, top + 1))
    return out


AVATARS = os.path.join(
    os.path.dirname(__file__), '..', '..', 'app', 'assets', 'images', 'avatars',
)
DOCTORS = [f'doctor_{n}' for n in range(1, 7)]
# Picker preview: the `wave` animation facing the player, then a breath.
# Matches DoctorPreview in app/lib/avatar/view/doctor_preview.dart.
PREVIEW_CELL = (88, 112)
PREVIEW_WAVE = 8
# Picker face: a square around the head of the front-facing rotation.
FACE = 28


def preview_and_face(downloads: str, name: str) -> None:
    [path] = glob.glob(os.path.join(downloads, name, '*', 'rotations', 'south.png'))
    stand = centred(Image.open(path).convert('RGBA'))
    # The newest take wins: `wave`, then `wave2` (a one-handed retake).
    takes = sorted(glob.glob(os.path.join(downloads, name, '*', 'animations', 'wave*')))
    wave = [centred(Image.open(f).convert('RGBA'))
            for f in sorted(glob.glob(os.path.join(takes[-1], 'south', 'frame_*.png')))]
    if len(wave) != PREVIEW_WAVE:
        raise SystemExit(f'{name}: wave has {len(wave)} frames, want {PREVIEW_WAVE}')
    frames = wave + [stand, stand, breath(stand), breath(stand)]
    # Feet on the cell's bottom edge, the figure centred.
    bottom = stand.getbbox()[3] + 2
    width, height = PREVIEW_CELL
    crop = (CANVAS // 2 - width // 2, bottom - height, CANVAS // 2 + width // 2, bottom)
    strip = Image.new('RGBA', (width * len(frames), height), (0, 0, 0, 0))
    for x, frame in enumerate(frames):
        strip.alpha_composite(frame.crop(crop), (x * width, 0))
    os.makedirs(AVATARS, exist_ok=True)
    strip.save(os.path.join(AVATARS, f'{name}_preview.png'), optimize=True)
    # The face: centred on the head (the opaque pixels in the top rows),
    # starting just above the hair.
    left, top, right, _ = stand.getbbox()
    px = stand.load()
    xs = [x for y in range(top, top + 24) for x in range(left, right) if px[x, y][3] > 128]
    centre = round((min(xs) + max(xs)) / 2)
    face = stand.crop((centre - FACE // 2, top, centre + FACE // 2, top + FACE))
    face.save(os.path.join(AVATARS, f'{name}_face.png'), optimize=True)


def pack(downloads: str, name: str) -> None:
    rows = []
    for direction in DIRECTIONS:
        [path] = glob.glob(os.path.join(downloads, name, '*', 'rotations', f'{direction}.png'))
        stand = centred(Image.open(path).convert('RGBA'))
        rows.append(('idle', direction, [stand, stand, breath(stand), breath(stand)]))
    for anim_dir in sorted(glob.glob(os.path.join(downloads, name, '*', 'animations', '*'))):
        pose = os.path.basename(anim_dir)
        if pose.startswith('wave'):
            continue  # Faces the player: only for the picker preview.
        for direction in DIRECTIONS:
            frames = sorted(glob.glob(os.path.join(anim_dir, direction, 'frame_*.png')))
            if frames:
                rows.append((pose, direction, [centred(Image.open(f).convert('RGBA')) for f in frames]))
    # The box every frame fits in, widened to keep the canvas centre in the
    # middle of the cell.
    boxes = [frame.getbbox() for _, _, frames in rows for frame in frames]
    half = max(max(CANVAS // 2 - b[0], b[2] - CANVAS // 2) for b in boxes) + 1
    top = min(b[1] for b in boxes) - 1
    bottom = max(b[3] for b in boxes) + 1
    bottom += (bottom - top) % 2
    cell = (2 * half, bottom - top)
    crop = (CANVAS // 2 - half, top, CANVAS // 2 + half, bottom)
    columns = max(len(frames) for _, _, frames in rows)
    sheet = Image.new('RGBA', (cell[0] * columns, cell[1] * len(rows)), (0, 0, 0, 0))
    animations = {}
    for y, (pose, direction, frames) in enumerate(rows):
        fps = IDLE_FPS if pose == 'idle' else FPS.get(pose, 6)
        entry = animations.setdefault(
            pose, {'frames': len(frames), 'fps': fps, 'rows': {}})
        if entry['frames'] != len(frames):
            raise SystemExit(f'{name}/{pose}: directions differ in length')
        entry['rows'][direction] = y
        for x, frame in enumerate(frames):
            sheet.alpha_composite(frame.crop(crop), (x * cell[0], y * cell[1]))
    # Feet and head from the standing frames: the soles sit a little above
    # the lowest pixel (the toes of the front foot).
    stands = [frames[0].getbbox() for pose, _, frames in rows if pose == 'idle']
    feet_y = round(sum(b[3] for b in stands) / len(stands)) - 5 - top
    head_y = min(b[1] for b in stands) - top
    os.makedirs(OUT, exist_ok=True)
    sheet.save(os.path.join(OUT, f'{name}.png'), optimize=True)
    layout = {
        'cell': list(cell),
        'feet': [half, feet_y],
        'head': head_y,
        'animations': animations,
    }
    with open(os.path.join(OUT, f'{name}.json'), 'w') as out:
        json.dump(layout, out, indent=1)
        out.write('\n')
    print(name, sheet.size, cell, {pose: a['frames'] for pose, a in animations.items()})


if __name__ == '__main__':
    only = sys.argv[2:]
    for character in DOCTORS + ['resident', 'nurse']:
        if only and character not in only:
            continue
        pack(sys.argv[1], character)
        if character in DOCTORS:
            preview_and_face(sys.argv[1], character)
