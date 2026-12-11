"""Renders an office Tiled map (.tmj) to a PNG, without Flutter.

    python3 tool/office/render_map.py app/assets/maps/intern_office.tmj out.png
        [--scale 2] [--grid] [--cast doctor_1@desk,resident@visitor]
        [--walk doctor_1]

The game draws the room from the same file with the same rules
(app/lib/office/models/office_map.dart and iso_depth.dart), so this is the
quick way to look at a layout change: edit the map in Tiled, run this, look.

--grid   draws tile outlines, footprints (red), spots and tile numbers.
--cast   stands characters on named spots, facing the way the spot says.
--walk   stands one character on every free tile at once: a depth-sorting
         check. Nobody should poke through furniture they stand behind.

Characters come from app/assets/images/office/characters/<name>.png|json.
"""
import argparse
import json
import os

from PIL import Image, ImageDraw, ImageOps

FACING_ROWS = {'southEast': 'south-east', 'southWest': 'south-west',
               'northWest': 'north-west', 'northEast': 'north-east'}


def props(obj):
    return {p['name']: p['value'] for p in obj.get('properties', [])}


class OfficeMap:
    def __init__(self, path):
        self.dir = os.path.dirname(os.path.abspath(path))
        with open(path) as f:
            self.json = json.load(f)
        m = self.json
        self.cols, self.rows = m['width'], m['height']
        self.tw, self.th = m['tilewidth'], m['tileheight']
        p = props(m)
        self.size = (p['canvasWidth'], p['canvasHeight'])
        # Tiled puts tile (0, 0)'s top vertex at x = rows * tw / 2, y = 0;
        # the canvas offset moves the map onto the game's canvas.
        self.dx = p['canvasOffsetX'] + self.rows * self.tw // 2
        self.dy = p['canvasOffsetY']
        self.images = {}
        for ts in m['tilesets']:
            for tile in ts['tiles']:
                self.images[ts['firstgid'] + tile['id']] = Image.open(
                    os.path.join(self.dir, tile['image'])).convert('RGBA')
        self.layers = {layer['name']: layer for layer in m['layers']}

    def image(self, gid):
        """A tile object's image. Tiled keeps flips in the gid's top bits;
        a horizontal flip mirrors the art (a piece turned to face the other
        wall)."""
        image = self.images[gid & 0x1FFFFFFF]
        return ImageOps.mirror(image) if gid & 0x80000000 else image

    def project(self, col, row):
        """Canvas pixel of the tile-space point (col, row)."""
        return (self.dx + (col - row) * self.tw / 2,
                self.dy + (col + row) * self.th / 2)

    def object_point(self, obj):
        """Canvas pixel of a Tiled object: its x and y are in tile-height
        units along the two map axes."""
        return self.project(obj['x'] / self.th, obj['y'] / self.th)

    def furniture(self):
        out = []
        for obj in self.layers['furniture']['objects']:
            p = props(obj)
            out.append({
                'name': obj['name'], 'image': self.image(obj['gid']),
                'point': self.object_point(obj), 'flat': p.get('flat', False),
                'box': (p['col'], p['row'], p['col'] + p['cols'],
                        p['row'] + p['rows']),
            })
        return out

    def spots(self):
        out = {}
        for obj in self.layers['spots']['objects']:
            col = int(obj['x'] // self.th)
            row = int(obj['y'] // self.th)
            out[obj['name']] = (col, row, props(obj).get('facing', 'southWest'))
        return out

    def blocked(self):
        tiles = set()
        for piece in self.furniture():
            if piece['flat']:
                continue
            c0, r0, c1, r1 = piece['box']
            tiles |= {(c, r) for c in range(c0, c1) for r in range(r0, r1)}
        return tiles


def in_front(a, b):
    """Whether box a = (c0, r0, c1, r1) is drawn after box b. Mirrors
    IsoDepth.isInFront in iso_depth.dart."""
    a_front = a[0] >= b[2] or a[1] >= b[3]
    b_front = b[0] >= a[2] or b[1] >= a[3]
    if a_front != b_front:
        return a_front
    return a[0] + a[1] + a[2] + a[3] > b[0] + b[1] + b[2] + b[3]


def depth_sort(items):
    """Back to front: repeatedly take an item nothing left is behind."""
    left, out = list(items), []
    while left:
        for item in left:
            if not any(in_front(item['box'], o['box']) for o in left if o is not item):
                break
        else:
            item = min(left, key=lambda i: sum(i['box']))
        left.remove(item)
        out.append(item)
    return out


def character(root, name, facing, col, row, office):
    base = os.path.join(root, 'characters', name)
    with open(base + '.json') as f:
        sheet = json.load(f)
    width, height = sheet['cell']
    y = sheet['animations']['idle']['rows'][FACING_ROWS[facing]]
    frame = Image.open(base + '.png').convert('RGBA').crop(
        (0, y * height, width, (y + 1) * height))
    cx, cy = office.project(col + 0.5, row + 0.5)
    return {
        'image': frame, 'flat': False, 'name': name,
        'top_left': (round(cx - sheet['feet'][0]), round(cy - sheet['feet'][1])),
        'box': (col + 0.3, row + 0.3, col + 0.7, row + 0.7),  # IsoBox.around
    }


def render(office, cast=(), grid=False):
    canvas = Image.new('RGBA', office.size, (0, 0, 0, 0))
    walls = office.layers['walls']
    canvas.alpha_composite(
        Image.open(os.path.join(office.dir, walls['image'])).convert('RGBA'),
        (int(walls.get('offsetx', 0)) + office.dx - office.rows * office.tw // 2,
         int(walls.get('offsety', 0)) + office.dy))
    floor = office.layers['floor']
    for i, gid in enumerate(floor['data']):
        if gid == 0:
            continue
        col, row = i % office.cols, i // office.cols
        x, y = office.project(col, row)
        canvas.alpha_composite(office.images[gid], (int(x - office.tw / 2), int(y)))
    for obj in office.layers['wall_decor']['objects']:
        image = office.image(obj['gid'])
        x, y = office.object_point(obj)
        canvas.alpha_composite(image, (round(x - image.width / 2), round(y - image.height)))
    pieces = office.furniture()
    for piece in pieces:
        x, y = piece['point']
        piece['top_left'] = (round(x - piece['image'].width / 2),
                             round(y - piece['image'].height))
    for piece in (p for p in pieces if p['flat']):
        canvas.alpha_composite(piece['image'], piece['top_left'])
    standing = [p for p in pieces if not p['flat']] + list(cast)
    for item in depth_sort(standing):
        canvas.alpha_composite(item['image'], item['top_left'])
    if grid:
        draw = ImageDraw.Draw(canvas)
        blocked = office.blocked()
        for col in range(office.cols):
            for row in range(office.rows):
                corners = [office.project(col, row), office.project(col + 1, row),
                           office.project(col + 1, row + 1), office.project(col, row + 1)]
                draw.polygon(corners, outline=(255, 0, 0, 255) if (col, row) in blocked
                             else (255, 255, 255, 90))
                cx, cy = office.project(col + 0.5, row + 0.5)
                draw.text((cx - 8, cy - 5), f'{col},{row}', fill=(255, 255, 255, 200))
        for name, (col, row, _) in office.spots().items():
            cx, cy = office.project(col + 0.5, row + 0.5)
            draw.ellipse((cx - 3, cy - 3, cx + 3, cy + 3), fill=(0, 255, 255, 255))
            draw.text((cx + 5, cy + 2), name, fill=(0, 255, 255, 255))
    return canvas


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('map')
    parser.add_argument('out')
    parser.add_argument('--scale', type=int, default=1)
    parser.add_argument('--grid', action='store_true')
    parser.add_argument('--cast', default='')
    parser.add_argument('--walk', default='')
    args = parser.parse_args()
    office = OfficeMap(args.map)
    root = os.path.join(office.dir, '..', 'images', 'office')
    cast = []
    spots = office.spots()
    for entry in filter(None, args.cast.split(',')):
        name, spot = entry.split('@')
        col, row, facing = spots[spot]
        cast.append(character(root, name, facing, col, row, office))
    if args.walk:
        blocked = office.blocked()
        for col in range(office.cols):
            for row in range(office.rows):
                if (col, row) not in blocked:
                    facing = 'southWest' if (col + row) % 2 else 'southEast'
                    cast.append(character(root, args.walk, facing, col, row, office))
    image = render(office, cast, args.grid)
    if args.scale != 1:
        image = image.resize((image.width * args.scale, image.height * args.scale),
                             Image.NEAREST)
    background = Image.new('RGBA', image.size, (19, 27, 39, 255))
    background.alpha_composite(image)
    background.save(args.out)
    print(args.out, background.size)


if __name__ == '__main__':
    main()
