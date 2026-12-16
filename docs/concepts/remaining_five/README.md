# Remaining five PixelLab concepts (2026-12-16)

Concepts only: no animation, packing or code. Options A/B/C per character; pick by letter.
Files: `<name>_A..C.png` (128x128, side-on, facing right), `overview.png`,
`sizing_mechs.png` (Rustback / Leviathan / Rift Titan vs Colossus + Glacior) and
`sizing_dreadferno_vs_dreadblaze.png`. Copies are in `tools/pixellab/<name>/concept_a..c.png`.
All 20 raw candidates (4 per character, letters map as noted) are in `tools/pixellab/remaining_five_raw/`.

Raw index -> letter: colossus 0/2/3 = A/B/C; glacior 1/3/0; shivertail 1/2/0; voltwing 0/2/1; dreadblaze 0/2/3.

Made with create_image_pro (128x128, 4 candidates per call, 10 generations per call, 5 calls = 50 generations),
using the approved Leviathan / Rift Titan / Dreadferno / Rustback concepts and the old sheet frames as references.
Sizing strips are approximate (bounding boxes scaled to proposed in-game height ratios), not final.

## Picks (parent, 2026-12-16)
Dreadblaze A (colour tweaked toward Dreadferno: `dreadblaze_A_recolour.png`, compare sheet `dreadblaze_recolour_compare.png`,
made by a script remap of the charcoal body to purple with bone-tan highlights, not regenerated); Colossus B;
Glacior B with the cannon on the far shoulder (`glacior_B_farshoulder.png` = candidate g2 of 4 in
`tools/pixellab/glacior/far_shoulder/`; B already had the cannon behind the head); Shivertail B and Voltwing B at
Dreadferno size (`sizing_creatures.png`) so they can evolve later. 10 more generations were used (one call) for Glacior.

Dreadblaze recolour pass 2 (2026-12-16): the body (non-flame) pixels are remapped to Dreadferno's own body colours by
brightness. `dreadblaze_A_recolour2_alt_sampled.png` = averaged colours (cleaner); `dreadblaze_A_recolour3.png` = true sampled
colours (closer to Dreadferno, a few red outliers). `dreadblaze_A_recolour.png` is the first ramp (superseded).
Lava cracks and flames stay orange; Dreadferno's purple glow veins are not reproduced.

FINAL Dreadblaze concept (parent, 2026-12-16): `dreadblaze_A_recolour2.png` (matches Dreadferno's body, purple veins and flames; compare sheet `dreadblaze_A_recolour2_compare.png`; "this one is perfect"), also saved as
`tools/pixellab/dreadblaze/concept_a_recolour.png`. All five characters now have a picked concept.

Glacior APPROVED (parent, 2026-12-16): concept B with the cannon on the far shoulder, `glacior_B_farshoulder.png`
(copy also in `tools/pixellab/glacior/`). Next to build after Colossus: not yet started.

Glacior BUILT (2026-12-16) on branch build-glacior-pixellab: see docs/architecture.md.
