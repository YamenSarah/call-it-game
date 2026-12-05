"""Turns the PixelLab workroom candidates (128 px) into office sprites and
draws the vinyl floor tiles (Dec 5, 2026: the office became a real
resident workroom).

    python3 tool/office/workroom_props.py <raw dir> app/assets/images/office

The raw dir holds the downloads of the PixelLab objects listed in
docs/art.md, saved as D0-D3 (shared computer counter, printer, workstation
on wheels, shred bin), E0-E3 (fridge with microwave, lockers, couch, coffee
counter) and F0-F2 (whiteboard, hand sanitizer, wall phone).

PixelLab draws furniture as if it stands against the right-hand wall. A
piece that stands against the left-hand wall is mirrored so it faces the
room. Wall decor is drawn flat, then sheared 2:1 onto its wall like
tool/office/props.py does.
"""
import random
import sys

from PIL import Image, ImageOps

src, out = sys.argv[1], sys.argv[2]


def crop(name, box=None):
    im = Image.open(f'{src}/{name}.png').convert('RGBA')
    if box:
        im = im.crop(box)
    return im.crop(im.getbbox())


def shear(im, wall):
    w, h = im.size
    new = Image.new('RGBA', (w, h + (w - 1) // 2 + 1))
    for x in range(w):
        k = (w - 1 - x) if wall == 'L' else x   # distance from the back end
        new.paste(im.crop((x, 0, x + 1, h)), (x, k // 2))
    return new


right_wall = {'desk': 'D0', 'wow': 'D2', 'shred_bin': 'D3',
              'fridge': 'E0', 'coffee_counter': 'E3', 'team_table': 'G0'}
for name, raw in right_wall.items():
    crop(raw).save(f'{out}/{name}.png')
# The printer sheet had a sliver of another object at its left edge.
ImageOps.mirror(crop('D1', (24, 0, 128, 128))).save(f'{out}/printer.png')
for name, raw in {'lockers': 'E1', 'couch': 'E2'}.items():
    ImageOps.mirror(crop(raw)).save(f'{out}/{name}.png')

walls = {'whiteboard': ('L', 'F0'), 'sanitizer': ('R', 'F1'),
         'wall_phone': ('R', 'F2')}
for name, (wall, raw) in walls.items():
    im = crop(raw)
    if name != 'whiteboard':
        # Small fittings: half size, nearest neighbour keeps hard edges.
        im = im.resize((im.width // 2, im.height // 2), Image.NEAREST)
    shear(im, wall).save(f'{out}/{name}.png')


# Vinyl composition tile, the floor of nearly every hospital back room:
# cream squares, a sand one now and then, flecks, a thin seam.
def vinyl(base, fleck_a, fleck_b, seed):
    tw, th = 64, 32
    rng = random.Random(seed)
    im = Image.new('RGBA', (tw, th))
    px = im.load()
    for y in range(th):
        half = 2 * (y + 1) if y < th // 2 else 2 * (th - y)
        for x in range(tw // 2 - half, tw // 2 + half):
            colour = base
            roll = rng.random()
            if roll < 0.05:
                colour = fleck_a
            elif roll < 0.08:
                colour = fleck_b
            px[x, y] = colour + (255,)
    # Seam along the two far edges, so neighbouring tiles read as squares.
    seam = tuple(max(0, c - 22) for c in base) + (255,)
    for y in range(th // 2):
        half = 2 * (y + 1)
        for x in (tw // 2 - half, tw // 2 - half + 1,
                  tw // 2 + half - 1, tw // 2 + half - 2):
            px[x, y] = seam
    return im


def hexrgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


vinyl(hexrgb('#ecd1ae'), hexrgb('#d9b591'), hexrgb('#a28675'), 1).save(
    f'{out}/floor_a.png')
vinyl(hexrgb('#e3c6a0'), hexrgb('#f4ebc4'), hexrgb('#a28675'), 2).save(
    f'{out}/floor_b.png')
