"""Turns the PixelLab plank tile (iso tile 116dd6f8, 64 px) into the two
office floor tiles: the top face cut to an exact 64x32 diamond, recoloured
into the office palette, and a mirrored twin so the floor reads as parquet.

    python3 tool/office/floor_tiles.py <tile.png> app/assets/images/office
"""
import sys

from PIL import Image, ImageOps

src, out_dir = sys.argv[1], sys.argv[2]
TOP = 22                 # row of the tile's top vertex in the 64x64 canvas
TW, TH = 64, 32
ramp = ['#63352e', '#744240', '#814c3a', '#ac643f', '#c37d4b', '#d9884e',
        '#e28e50', '#eb9d57']
ramp = [tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) for h in ramp]
cuts = [70, 85, 100, 125, 150, 175, 190]   # luminance cut points

im = Image.open(src).convert('RGBA').crop((0, TOP, TW, TOP + TH))
px = im.load()
for y in range(TH):
    # The diamond's half width on this row: two pixels per row, 2:1.
    half = 2 * (y + 1) if y < TH // 2 else 2 * (TH - y)
    for x in range(TW):
        if not TW // 2 - half <= x < TW // 2 + half:
            px[x, y] = (0, 0, 0, 0)
            continue
        r, g, b, a = px[x, y]
        if a == 0:
            # Fill a gap at the edge from the pixel toward the centre.
            r, g, b, a = px[x + (1 if x < TW // 2 else -1), y]
        lum = 0.299 * r + 0.587 * g + 0.114 * b
        px[x, y] = ramp[sum(lum > c for c in cuts)] + (255,)
im.save(f'{out_dir}/floor_a.png')
ImageOps.mirror(im).save(f'{out_dir}/floor_b.png')
