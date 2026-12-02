"""Recolours the PixelLab plank tile (f78183ba) into the office palette and
makes a mirrored twin so the floor reads as parquet."""
import sys
from PIL import Image, ImageOps
src, out_dir = sys.argv[1], sys.argv[2]
ramp = ['#63352e', '#744240', '#814c3a', '#ac643f', '#c37d4b', '#d9884e', '#e28e50', '#eb9d57']
ramp = [tuple(int(h[i:i+2], 16) for i in (1, 3, 5)) for h in ramp]
cuts = [70, 85, 100, 125, 150, 175, 190]   # luminance cut points
im = Image.open(src).convert('RGBA')
px = im.load()
for y in range(im.height):
    for x in range(im.width):
        r, g, b, a = px[x, y]
        if a == 0: continue
        lum = 0.299 * r + 0.587 * g + 0.114 * b
        k = sum(lum > c for c in cuts)
        px[x, y] = ramp[k] + (255,)
im.save(f'{out_dir}/floor_a.png')
ImageOps.mirror(im).save(f'{out_dir}/floor_b.png')
