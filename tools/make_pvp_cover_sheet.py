#!/usr/bin/env python3
"""The TALL COVER review sheets (docs/architecture.md "TALL COVER").

Runs tools/shot_pvp_cover_sheet.gd once for every tall kind of PvP cover (the game draws each piece itself, in its
own arena, at 2 screen pixels to one art pixel), cuts the strip out of each picture and puts the strips on numbered
sheets: the number is the piece, the letter its damage picture (A = new ... D = nearly gone), so a comment can say
"3C". A Rustback stands beside each piece for scale.

    python3 tools/make_pvp_cover_sheet.py <godot> <out folder>

Needs a display (xvfb-run on Linux) and Pillow. Writes <out>/pvp_tall_cover_sheet_1.png (Steel Deck) and
<out>/pvp_tall_cover_sheet_2.png (Volcanic, Crystal, Frost).
"""
import os
import re
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

W, H = 2560, 1440          # the picture: the whole arena, 1 pixel to a unit
PIECES = [  # sheet, number, kind, name, how the taller picture was made
    (1, 1, "pvp_container", "Container stack, side on (280 high)", "one container drawn twice, one on the other"),
    (1, 2, "pvp_container_v", "Container stack, end on (280 high)", "one container drawn twice, one on the other"),
    (1, 3, "pvp_barrier", "Barrier wall, side on (270 high)", "one barrier block drawn three times"),
    (1, 4, "pvp_barrier_v", "Barrier wall, end on (270 high)", "one barrier block drawn three times"),
    (1, 5, "pvp_crates", "Crate stack (266 high)", "the old two crates doubled; the new join copies the shadowed join between them"),
    (2, 6, "pvp_slab", "Basalt slab, Volcanic (272 high)", "the old slab with its middle rows repeated"),
    (2, 7, "pvp_cr_wall", "Crystal wall, Crystal (272 high)", "the old wall stacked four high"),
    (2, 8, "pvp_cr_spire", "Crystal spire, Crystal (300 high)", "the old spire with its middle rows repeated"),
    (2, 9, "pvp_fr_pillar", "Ice pillar, Frost (310 high)", "the old pillar with its middle rows repeated"),
]
MAX_W = 2560
PAD = 16
BAR = 86


def font(size):
    for path in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def strip(godot, out, number, kind):
    cmd = [godot, "--path", ".", "--rendering-driver", "opengl3", "--resolution", "%dx%d" % (W, H), "--quit-after", "400",
           "-s", "tools/shot_pvp_cover_sheet.gd", "--", out, kind, str(number)]
    if sys.platform.startswith("linux"):
        cmd = ["xvfb-run", "-a", "-s", "-screen 0 %dx%dx24" % (W, H)] + cmd
    log = subprocess.run(cmd, capture_output=True, text=True, timeout=300).stdout
    crop = re.search(r"CROP (\d+) (\d+) (\d+) (\d+)", log)
    if crop is None or "saved" not in log:
        sys.exit("no picture for %s:\n%s" % (kind, log[-2000:]))
    x0, y0, x1, y1 = [int(v) for v in crop.groups()]
    path = os.path.join(out, "cover_strip_%s.png" % kind)
    im = Image.open(path).convert("RGB")
    k = im.width / 2560.0            # the arena is 2560 units wide, and fills the picture's width
    top = im.height - 1440.0 * k     # (a taller window shows more sky: the floor keeps its place at the bottom)
    box = (int(x0 * k), int(max(top + y0 * k, 0)), int(min(x1 * k, im.width)), int(min(top + y1 * k, im.height)))
    cut = im.crop(box)
    os.remove(path)
    return cut


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    godot, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    small = font(24)
    for sheet in (1, 2):
        cells = []
        for s, number, kind, name, how in PIECES:
            if s != sheet:
                continue
            cut = strip(godot, out, number, kind)
            cell = Image.new("RGB", (cut.width, cut.height + BAR), (20, 22, 28))
            cell.paste(cut, (0, BAR))
            d = ImageDraw.Draw(cell)
            head = "%d  %s" % (number, name)
            size = 34
            while size > 16 and d.textlength(head, font=font(size)) > cut.width - 20:
                size -= 2     # (a narrow strip: smaller words, never cut off)
            d.text((12, 6), head, font=font(size), fill=(255, 230, 60))
            size = 22
            while size > 12 and d.textlength(how, font=font(size)) > cut.width - 20:
                size -= 1
            d.text((12, 52), how, font=font(size), fill=(200, 205, 215))
            cells.append(cell)
        rows, row, used = [], [], 0      # fill rows left to right
        for c in cells:
            if row and used + c.width + PAD > MAX_W:
                rows.append(row)
                row, used = [], 0
            row.append(c)
            used += c.width + PAD
        rows.append(row)
        width = max(sum(c.width + PAD for c in r) for r in rows) + PAD
        height = sum(max(c.height for c in r) + PAD for r in rows) + PAD + 70
        img = Image.new("RGB", (width, height), (8, 9, 12))
        d = ImageDraw.Draw(img)
        title = "PvP tall cover, sheet %d: %s.  Number = piece, letter = damage picture (A new, D nearly gone).  Rustback for scale." % (
            sheet, "Steel Deck" if sheet == 1 else "Volcanic, Crystal, Frost")
        d.text((PAD, 16), title, font=small, fill=(235, 235, 240))
        y = 70
        for r in rows:
            x = PAD
            for c in r:
                img.paste(c, (x, y))
                x += c.width + PAD
            y += max(c.height for c in r) + PAD
        path = os.path.join(out, "pvp_tall_cover_sheet_%d.png" % sheet)
        img.save(path)
        print("saved", path, img.size)


if __name__ == "__main__":
    main()
