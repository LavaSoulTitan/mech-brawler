"""Contact sheet of every picture gun with its pivot (yellow +) and muzzle (red dot) marked and a pixel ruler,
so the pivot can be pinned by picture pixel (x from the left, y from the top). Reads player.gd GUN_ART.
  python3 tools/make_gun_pivot_sheet.py docs/concepts/idle_placement/gun_pivot_sheet.png"""
import re, sys
from PIL import Image, ImageDraw, ImageFont
Z = 8
src = open('scripts/player.gd').read()
blk = src[src.index('const GUN_ART := {'):]
blk = blk[:blk.index('\n}\n')]
items = re.findall(r'"(\w+)": \{"tex": "res://art/(\w+\.png)", "pivot": Vector2\(([\d.]+), ([\d.]+)\), "muzzle": Vector2\(([\d.]+), ([\d.]+)\)', blk)
font = ImageFont.load_default(size=22)
small = ImageFont.load_default(size=13)
COLS, CW, CH = 3, 760, 380
rows = (len(items) + COLS - 1) // COLS
sheet = Image.new('RGB', (COLS * CW, rows * CH), (40, 44, 52))
d = ImageDraw.Draw(sheet)
for n, (gid, f, px, py, mx, my) in enumerate(items):
    px, py, mx, my = float(px), float(py), float(mx), float(my)
    im = Image.open('art/' + f).convert('RGBA')
    ox, oy = (n % COLS) * CW + 30, (n // COLS) * CH + 70
    w, h = im.size
    d.rectangle([ox, oy, ox + w * Z, oy + h * Z], fill=(70, 76, 88))
    sheet.paste(im.resize((w * Z, h * Z), Image.NEAREST), (ox, oy), im.resize((w * Z, h * Z), Image.NEAREST))
    for x in range(0, w + 1, 10):
        d.line([ox + x * Z, oy, ox + x * Z, oy + h * Z], fill=(255, 255, 255, 60), width=1)
        d.text((ox + x * Z + 2, oy + h * Z + 2), str(x), fill=(190, 200, 210), font=small)
    for y in range(0, h + 1, 10):
        d.line([ox, oy + y * Z, ox + w * Z, oy + y * Z], fill=(255, 255, 255, 60), width=1)
        d.text((ox - 24, oy + y * Z - 6), str(y), fill=(190, 200, 210), font=small)
    cx, cy = ox + px * Z, oy + py * Z
    d.line([cx - 14, cy, cx + 14, cy], fill=(0, 0, 0), width=5); d.line([cx, cy - 14, cx, cy + 14], fill=(0, 0, 0), width=5)
    d.line([cx - 13, cy, cx + 13, cy], fill=(255, 230, 30), width=3); d.line([cx, cy - 13, cx, cy + 13], fill=(255, 230, 30), width=3)
    mxx, myy = ox + mx * Z, oy + my * Z
    d.ellipse([mxx - 6, myy - 6, mxx + 6, myy + 6], outline=(0, 0, 0), width=2, fill=(255, 60, 60))
    d.text((ox - 24, (n // COLS) * CH + 12), f"{n + 1}. {gid}", fill=(255, 255, 255), font=font)
    d.text((ox + 230, (n // COLS) * CH + 18), f"{w}x{h} px | pivot ({px:g}, {py:g}) | muzzle ({mx:g}, {my:g})", fill=(200, 210, 220), font=small)
d.text((10, rows * CH - 18), "Yellow + = pivot (where the gun turns, on the shoulder mount). Red dot = muzzle. Pixel rulers every 10 px. Gun faces right.", fill=(255, 255, 150), font=small)
sheet.save(sys.argv[1])
print(len(items), "guns ->", sys.argv[1], sheet.size)
