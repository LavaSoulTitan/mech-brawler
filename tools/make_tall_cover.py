"""Taller PvP arena cover, made from the cover pictures that are already in art/pvp_arena/.

In the arena a shot has a real height (docs/architecture.md "REAL HEIGHTS"), so cover only stops a shot when it
is taller than the gun that fired it. The parent (2026-12-20): "Make cover taller logically, so a shipping
container can be taller by stacking one on top of another. Simpler barriers like walls, rocks, pillars can just be
taller." The containers and barriers are boxes drawn in code and are stacked there (prop.gd "tiers"). This script
makes the taller PICTURES, every damage stage of each, with no new art and no smoothing:

  crates_tall         the two-crate stack with a second stack on top of it (four crates)
  ice_pillar_tall     the pillar with a longer shaft (its rows are repeated; the cap and the snow at its foot are kept)
  slab_tall           the lava slab with a longer middle
  crystal_spire_tall  the spire with a longer shaft
  crystal_wall_tall   the block wall four courses high

Run from the project folder, then let Godot import the new pictures:
  python3 tools/make_tall_cover.py
  godot --headless --path . --import
"""
import os
from PIL import Image

ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "pvp_arena")


def stretch_rows(im, y0, y1, new_h):
    """Rows y0 to y1 (not y1 itself) become new_h rows, each row repeated (nearest); the rest is kept."""
    top = im.crop((0, 0, im.width, y0))
    mid = im.crop((0, y0, im.width, y1)).resize((im.width, new_h), Image.NEAREST)
    bottom = im.crop((0, y1, im.width, im.height))
    out = Image.new("RGBA", (im.width, y0 + new_h + bottom.height), (0, 0, 0, 0))
    out.paste(top, (0, 0))
    out.paste(mid, (0, y0))
    out.paste(bottom, (0, y0 + new_h))
    return out


def stack(im, shift, copies, body_bottom):
    """`copies` of the picture, each `shift` pixels higher than the one below and drawn over it. Rows from
    body_bottom down (what lies on the floor round the piece) only come from the lowest copy."""
    out = Image.new("RGBA", (im.width, im.height + shift * (copies - 1)), (0, 0, 0, 0))
    base_y = shift * (copies - 1)
    out.alpha_composite(im, (0, base_y))
    upper = im.crop((0, 0, im.width, body_bottom))
    for i in range(1, copies):
        out.alpha_composite(upper, (0, base_y - shift * i))
    return out


# name: (stages, how to make it)
JOBS = {
    "crates": (4, lambda im: stack(im, 62, 2, 66)),
    "ice_pillar": (4, lambda im: stretch_rows(im, 14, 96, 102)),
    "slab": (4, lambda im: stretch_rows(im, 12, 42, 96)),
    "crystal_spire": (1, lambda im: stretch_rows(im, 18, 76, 95)),
    "crystal_wall": (1, lambda im: stack(im, 32, 4, 34)),
}

if __name__ == "__main__":
    for name, (stages, make) in JOBS.items():
        for s in range(stages):
            src = Image.open(os.path.join(ART, "%s_%d.png" % (name, s))).convert("RGBA")
            tall = make(src)
            tall.save(os.path.join(ART, "%s_tall_%d.png" % (name, s)))
            print("%s_tall_%d.png  %d x %d  (from %d x %d)" % (name, s, tall.width, tall.height, src.width, src.height))
