# Flat redraws of the code-drawn props (concepts, not in the game yet)

The 55 smashable props still drawn in code by `scripts/prop.gd` (no `pic`), redrawn with PixelLab so they keep the
same flat, side-on look (the parent, 2026-12-18: "2D, no perspective", matching the code drawings as closely as possible;
the alarm vehicles car, minivan and tractor are redrawn too; the vending machine was removed from the game).

- `ref/<kind>.png`: the code-drawn prop, 1 px = 1 game unit (`tools/shot_code_props.gd`).
- `init/<kind>.png`: the same on a padded canvas (small props doubled) used as the img2img start (`tools/prep_flat_init.gd`).
- `raw/<kind>_<strength>.png`: PixelLab results (`create_image_pixflux`, init image, view side; strength 70/100/130 for the
  vehicles = options A/B/C, 80/120 for the rest = A/B; a lower number changes more). Job ids: `jobs.txt`
  (`tools/fetch_flat.sh`).
- Sheets (`tools/make_flat_sheet.gd` from the `.txt` lists): `vehicles.png`, `city_suburbs.png`, `farm_desert.png`,
  `jungle_frost_ember.png`, `sky_deep_hollow.png`; `all_now.png` is every code-drawn prop.

Trap: with `no_background` on, PixelLab removed big flat areas (barn wall, container, hay bale, totem, basalt, mushroom
cap). Those were made again with `no_background` off (grey backdrop) and keyed with `tools/key_flat_bg.gd`.

Cost: about 125 generations, $0.78 of credit ($17.16 to $16.38).

Picks (the parent, 2026-12-18) are built: see docs/architecture.md "Flat redraws of the code-drawn props" and `built.png`.
Later picks, also built: rock A and lifeboat A of `round2.png`, vending machine A of `vending.png` (back at 110 x 62).
`tools/fill_flat_holes.gd` reports and fills insides the background remover emptied (shed, cargo).
