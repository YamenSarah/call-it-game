"""Draws the Intern office walls as pixel art (deterministic, no AI).

    python3 tool/office/walls.py app/assets/images/office/walls.png

Geometry must match the Tiled map (app/assets/maps/intern_office.tmj) and
app/lib/office/models/office_grid.dart: change them together.
"""
import random
import sys

from PIL import Image

W, H = 544, 480
OX, OY = 272, 200        # back corner of the floor
COLS = ROWS = 8          # tiles along each wall
TW, TH = 64, 32
WALL = 176
CAP = 8
SPAN = COLS * TW // 2    # 256: horizontal run of each wall


def hexc(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


OUT = hexc('#63352e'); CAPC = hexc('#814c3a'); CAPHI = hexc('#ac643f')
WAIN = hexc('#c37d4b'); WAIN_D = hexc('#ac643f'); WAIN_HI = hexc('#e28e50')
WAIN_L = hexc('#cf8650')
RAIL = hexc('#8d5e4a'); RAIL_HI = hexc('#a28675'); BASE = hexc('#744240')
BASE_HI = hexc('#8d5e4a')


def wall(img, side):
    px = img.load()
    rnd = random.Random(1 if side == 'L' else 2)
    plaster = hexc('#e3c39e') if side == 'L' else hexc('#ecd1ae')
    speck = hexc('#d9b591') if side == 'L' else hexc('#e3c39e')
    light = hexc('#ecd1ae') if side == 'L' else hexc('#f4dfc0')
    xs = range(OX - SPAN, OX) if side == 'L' else range(OX, OX + SPAN)
    for x in xs:
        d = (OX - 1 - x) if side == 'L' else (x - OX)
        yb = OY + d // 2           # floor line under this column
        top = yb - WALL
        for y in range(top, yb):
            h = yb - y             # height above floor, 1..WALL
            if h <= 8:
                c = BASE_HI if h == 8 else BASE
            elif h <= 60:
                # Wainscot planks, 16 px wide, with a dark seam and a
                # one-pixel light edge beside it.
                seam = d % 16
                c = WAIN_D if seam == 0 else WAIN_L if seam == 1 else WAIN
                if h == 60:
                    c = WAIN_HI
            elif h <= 66:
                c = RAIL_HI if h == 66 else RAIL
            else:
                roll = rnd.random()
                c = speck if roll < 0.035 else light if roll < 0.06 else plaster
            px[x, y] = c
        # cap on top of the wall
        for k in range(1, CAP + 1):
            px[x, top - k] = CAPHI if k >= CAP - 1 else CAPC
        px[x, top - CAP - 1] = OUT
    # outer end of the wall: a short return showing its thickness
    ex = OX - SPAN - 1 if side == 'L' else OX + SPAN
    yb = OY + (SPAN - 1) // 2 + (1 if side == 'L' else 0)
    cols = range(ex - 4, ex + 1) if side == 'L' else range(ex, ex + 5)
    for x in cols:
        for y in range(yb - WALL - CAP - 1, yb + 5):
            edge = x in (ex - 4, ex + 4) or y == yb - WALL - CAP - 1
            px[x, y] = OUT if edge else CAPC


img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
wall(img, 'L')
wall(img, 'R')
px = img.load()
for y in range(OY - WALL - CAP - 1, OY):   # corner seam
    for x in (OX - 1, OX):
        px[x, y] = OUT if y < OY - WALL else hexc('#a28675')
img.save(sys.argv[1])
