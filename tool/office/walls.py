"""Draws the Intern office walls as pixel art (deterministic, no AI).
Geometry must match app/lib/office/models/office_grid.dart."""
import random, sys
from PIL import Image

W, H = 272, 240
OX, OY = 136, 100        # back corner of the floor
COLS = ROWS = 8          # tiles along each wall
TW, TH = 32, 16
WALL = 88
CAP = 4
SPAN = COLS * TW // 2    # 128: horizontal run of each wall

def hexc(h): return tuple(int(h[i:i+2], 16) for i in (1, 3, 5)) + (255,)
OUT = hexc('#63352e'); CAPC = hexc('#814c3a'); CAPHI = hexc('#ac643f')
WAIN = hexc('#c37d4b'); WAIN_D = hexc('#ac643f'); WAIN_HI = hexc('#e28e50')
RAIL = hexc('#8d5e4a'); BASE = hexc('#744240')

def wall(img, side):
    px = img.load()
    rnd = random.Random(1 if side == 'L' else 2)
    plaster = hexc('#e3c39e') if side == 'L' else hexc('#ecd1ae')
    speck = hexc('#d9b591') if side == 'L' else hexc('#e3c39e')
    xs = range(OX - SPAN, OX) if side == 'L' else range(OX, OX + SPAN)
    for x in xs:
        d = (OX - 1 - x) if side == 'L' else (x - OX)
        yb = OY + d // 2           # floor line under this column
        top = yb - WALL
        for y in range(top, yb):
            h = yb - y             # height above floor, 1..WALL
            if h <= 4: c = BASE
            elif h <= 30:
                c = WAIN_D if d % 8 == 0 else WAIN
                if h == 30: c = WAIN_HI
            elif h <= 33: c = RAIL
            else:
                c = speck if rnd.random() < 0.06 else plaster
            px[x, y] = c
        # cap on top of the wall
        for k in range(1, CAP + 1):
            px[x, top - k] = CAPHI if k == CAP else CAPC
        px[x, top - CAP - 1] = OUT
    # outer end of the wall: a short return showing its thickness
    ex = OX - SPAN - 1 if side == 'L' else OX + SPAN
    yb = OY + (SPAN - 1) // 2 + (1 if side == 'L' else 0)
    for x in ([ex - 2, ex - 1, ex] if side == 'L' else [ex, ex + 1, ex + 2]):
        for y in range(yb - WALL - CAP - 1, yb + 3):
            px[x, y] = OUT if x in (ex - 2, ex + 2) or y == yb - WALL - CAP - 1 else CAPC

img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
wall(img, 'L'); wall(img, 'R')
px = img.load()
for y in range(OY - WALL - CAP - 1, OY):   # corner seam
    px[OX - 1, y] = OUT if y < OY - WALL else hexc('#a28675')
img.save(sys.argv[1])
