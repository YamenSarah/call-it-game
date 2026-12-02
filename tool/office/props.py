"""Turns the PixelLab prop candidates (128 px) into office sprites: floor
props cropped to their pixels; wall decor cropped, then sheared 2:1 to lie
on the left or right wall (column k from the wall's back end drops k//2).

    python3 tool/office/props.py <raw dir> app/assets/images/office

The raw dir holds the candidate frames of the four PixelLab objects listed
in docs/art.md, saved as A0-A3 (desk, chair, cabinet, locker), B0-B3
(ficus, bin, coffee table, snake plant), C0-C3 (rug, papers, bookshelf,
water cooler) and W0-W3 (door, window, board, clock).
"""
import sys

from PIL import Image, ImageOps

src, out = sys.argv[1], sys.argv[2]


def crop(name):
    im = Image.open(f'{src}/{name}.png').convert('RGBA')
    return im.crop(im.getbbox())


def stretch_rows(im, at, n):
    """Repeat row `at` n more times: makes a door taller without redrawing."""
    w, h = im.size
    new = Image.new('RGBA', (w, h + n))
    new.paste(im.crop((0, 0, w, at + 1)), (0, 0))
    for k in range(n):
        new.paste(im.crop((0, at, w, at + 1)), (0, at + 1 + k))
    new.paste(im.crop((0, at + 1, w, h)), (0, at + 1 + n))
    return new


def shear(im, wall):
    w, h = im.size
    new = Image.new('RGBA', (w, h + (w - 1) // 2 + 1))
    for x in range(w):
        k = (w - 1 - x) if wall == 'L' else x   # distance from the back end
        new.paste(im.crop((x, 0, x + 1, h)), (x, k // 2))
    return new


floor = {'desk': 'A0', 'chair': 'A1', 'locker': 'A3',
         'ficus': 'B0', 'trash_bin': 'B1', 'coffee_table': 'B2',
         'snake_plant': 'B3', 'rug': 'C0', 'paper_stack': 'C1',
         'water_cooler': 'C3'}
for name, raw in floor.items():
    crop(raw).save(f'{out}/{name}.png')
# The bookshelf was drawn facing the other way; mirror it to face the room
# from the left wall.
ImageOps.mirror(crop('C2')).save(f'{out}/bookshelf.png')
# The filing cabinet stands against the left wall: the same art mirrored
# so its open drawer faces the room.
ImageOps.mirror(crop('A2')).save(f'{out}/filing_cabinet.png')


def shrink(im, width):
    """A smaller copy that keeps the art's own colours and hard edges."""
    height = round(im.height * width / im.width)
    small = im.resize((width, height), Image.LANCZOS)
    colours = [c for _, c in im.convert('RGB').getcolors(1 << 16)]
    for y in range(height):
        for x in range(width):
            r, g, b, a = small.getpixel((x, y))
            if a < 128:
                small.putpixel((x, y), (0, 0, 0, 0))
                continue
            near = min(colours, key=lambda c: (c[0] - r) ** 2 + (c[1] - g) ** 2 + (c[2] - b) ** 2)
            small.putpixel((x, y), (*near, 255))
    return small


door = crop('W0')
# A door a head taller than the intern: lengthen the two panels.
door = stretch_rows(door, 86, 16)
door = stretch_rows(door, 48, 16)
walls = {'window': ('L', crop('W1')), 'board': ('L', crop('W2')),
         'clock': ('R', shrink(crop('W3'), 52)), 'door': ('R', door)}
for name, (wall, im) in walls.items():
    print(name, im.size)
    shear(im, wall).save(f'{out}/{name}.png')
