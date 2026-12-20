"""Taller PvP arena cover, made from the cover pictures that are already in art/pvp_arena/.

In the arena a shot has a real height (docs/architecture.md "REAL HEIGHTS"), so cover only stops a shot when it
is taller than the gun that fired it. The parent (2026-12-20): "Make cover taller logically, so a shipping
container can be taller by stacking one on top of another. Simpler barriers like walls, rocks, pillars can just be
taller." The containers and barriers are boxes drawn in code and are stacked there (prop.gd "tiers"). This script
makes the taller PICTURES, every damage stage of each, with no new art and no smoothing:

  crates_tall         the two-crate stack with a second stack on top of it (four crates). The parent, pinning the
                      first version (2026-12-20): "this gap here should be in shadow, otherwise the second stack looks
                      disconnected from the one below. Same for each 'state of destruction' image". So the new join
                      is a copy of the join the old picture already has between its own two crates (the top of the
                      lower crate in the shadow of the one on it), and a chunk knocked out there shows dark, not floor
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


def crate_stack(im, whole):
    """Four crates from the picture of two. The two crates of the picture repeat every PERIOD rows; rows TOP to
    TOP + PERIOD are the upper crate with, at its foot, the shadowed join onto the lower one. The new stack is:
    the lid, upper crate, lower crate ending in a copy of that same join, upper crate again (its top SHADE rows
    taken from the lower crate, whose top is drawn in the shadow of the crate on it), lower crate, feet.
    `whole` is the undamaged picture: where a damaged picture has a chunk knocked out of the second upper crate
    (the middle of the stack), the hole shows the dark inside of the stack instead of the floor behind it."""
    TOP, PERIOD, JOIN, SHADE = 6, 32, 5, 6
    upper = im.crop((0, TOP, im.width, TOP + PERIOD))
    lower = im.crop((0, TOP + PERIOD, im.width, TOP + 2 * PERIOD))
    lower_joined = lower.copy()
    lower_joined.paste(upper.crop((0, PERIOD - JOIN, im.width, PERIOD)), (0, PERIOD - JOIN))
    dark = min((c for _n, c in whole.getcolors(whole.width * whole.height) if c[3] == 255), key=lambda c: c[0] + c[1] + c[2])
    inside = Image.new("RGBA", upper.size, (0, 0, 0, 0))
    inside.paste(Image.new("RGBA", upper.size, dark), (0, 0), whole.crop((0, TOP, im.width, TOP + PERIOD)).getchannel("A"))
    second_upper = Image.alpha_composite(inside, upper)
    second_upper.paste(lower.crop((0, 0, im.width, SHADE)), (0, 0))     # its top rows: in shadow, as the lower crate's are
    out = Image.new("RGBA", (im.width, im.height + 2 * PERIOD), (0, 0, 0, 0))
    out.paste(im.crop((0, 0, im.width, TOP)), (0, 0))
    out.paste(upper, (0, TOP))
    out.paste(lower_joined, (0, TOP + PERIOD))
    out.paste(second_upper, (0, TOP + 2 * PERIOD))
    out.paste(im.crop((0, TOP + PERIOD, im.width, im.height)), (0, TOP + 3 * PERIOD))
    return out


# name: (stages, how to make it)
JOBS = {
    "crates": (4, lambda im, whole: crate_stack(im, whole)),
    "ice_pillar": (4, lambda im, whole: stretch_rows(im, 14, 96, 102)),
    "slab": (4, lambda im, whole: stretch_rows(im, 12, 42, 96)),
    "crystal_spire": (1, lambda im, whole: stretch_rows(im, 18, 76, 95)),
    "crystal_wall": (1, lambda im, whole: stack(im, 32, 4, 34)),
}

if __name__ == "__main__":
    for name, (stages, make) in JOBS.items():
        whole = Image.open(os.path.join(ART, "%s_0.png" % name)).convert("RGBA")     # (the undamaged picture)
        for s in range(stages):
            src = Image.open(os.path.join(ART, "%s_%d.png" % (name, s))).convert("RGBA")
            tall = make(src, whole)
            tall.save(os.path.join(ART, "%s_tall_%d.png" % (name, s)))
            print("%s_tall_%d.png  %d x %d  (from %d x %d)" % (name, s, tall.width, tall.height, src.width, src.height))
