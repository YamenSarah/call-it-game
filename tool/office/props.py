"""Turns the PixelLab prop candidates into office sprites:
floor props cropped to their pixels; wall decor cropped, then sheared 2:1 to
lie on the left or right wall (column k from the wall's back end drops k//2)."""
import sys
from PIL import Image
src, out = sys.argv[1], sys.argv[2]

def crop(path, top=None):
    im = Image.open(path).convert('RGBA')
    box = im.getbbox()
    if top is not None: box = (box[0], top, box[2], box[3])
    return im.crop(box).crop(im.crop(box).getbbox())

def stretch_rows(im, at, n):
    """Repeat row `at` n more times: makes a door taller without redrawing."""
    w, h = im.size
    new = Image.new('RGBA', (w, h + n))
    new.paste(im.crop((0, 0, w, at + 1)), (0, 0))
    for k in range(n): new.paste(im.crop((0, at, w, at + 1)), (0, at + 1 + k))
    new.paste(im.crop((0, at + 1, w, h)), (0, at + 1 + n))
    return new

def shear(im, wall):
    w, h = im.size
    new = Image.new('RGBA', (w, h + (w - 1) // 2 + 1))
    for x in range(w):
        k = (w - 1 - x) if wall == 'L' else x   # distance from the back end
        new.paste(im.crop((x, 0, x + 1, h)), (x, k // 2))
    return new

floor = {'desk': 0, 'chair': 1, 'filing_cabinet': 2, 'locker': 3, 'ficus': 4,
         'trash_bin': 5, 'rug': 11, 'paper_stack': 12, 'coffee_table': 13, 'snake_plant': 14}
for name, i in floor.items():
    crop(f'{src}/floor/f{i}.png').save(f'{out}/{name}.png')

door = crop(f'{src}/wall/f0.png')
door = stretch_rows(door, door.height // 2 + 4, 14)
walls = {'window': ('L', crop(f'{src}/wall/f7.png')),
         'board': ('L', crop(f'{src}/wall/f13.png')),
         'clock': ('R', crop(f'{src}/wall/f5.png')),
         'door': ('R', door)}
for name, (wall, im) in walls.items():
    print(name, im.size)
    shear(im, wall).save(f'{out}/{name}.png')
