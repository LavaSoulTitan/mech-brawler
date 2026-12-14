# Smashable prop concepts (not in the game yet)

PixelLab concept art for more realistic, place-specific smashable props. Nothing here is built into
the game; the designer picks favourites first. 74 text-to-image generations, no img2img.

Each contact sheet shows the options at **true relative size** next to a Rustback silhouette
(Rustback is about 113 sprite px = about 226 game units tall; 1 sprite px = 2 game units, drawn at 3x here).
Raw 64-128 px PNGs are in `raw/` (drawn at roughly 2x the in-game pixel density, so they can be shrunk to
game size or redrawn). Sheets are rebuilt with `tools/make_prop_sheets.gd` from the `raw/*.txt` lists.
Option numbers below match the labels on the sheets (barrels B1-B4, crates C1-C4 on the common sheet).

Game size = height x width in game units, an estimate used for the sheet scale, so existing props
(crate 66x72, barrel 70x44, vending 130x80, car 78x210) are the yardstick.

| Prop | Environment / stages | Options | Game size (h x w) | When smashed |
|---|---|---|---|---|
| Steel drum, hazard stripe | Common | B1 | 70 x 44 | Dents, rolls, drops iron |
| Chemical drum, rusty, leaking | Common (docks, factory, hollow) | B2 | 70 x 44 | Sprays green goo, drops iron |
| Wooden cask, iron hoops | Common (suburbs, farm, jungle) | B3 | 70 x 50 | Staves fly, drops gold |
| EXPLOSIVE barrel | Common | B4 | 70 x 44 | Explodes, hurts everyone near |
| Wooden shipping crate | Common | C1 | 66 x 72 | Planks fly, drops gold or kit |
| Steel supply crate | Common (industrial, skyport) | C2 | 60 x 66 | Pops open, drops energy cell |
| Strapped cargo pallet stack | Common (docks, skyport) | C3 | 100 x 90 | Boxes tumble, extra gold |
| Ammo / parts case | Common | C4 | 36 x 56 | Bolts scatter, drops iron |
| Dumpster | City streets (Neon Street, Rainy Downtown) | 1-3 | 84 x 150 | Lid flies, junk and gold spill |
| Phone booth / newspaper box | City streets | 1-2 booth, 3 boxes | 150 x 60 / 90 x 60 | Glass shatters, coins from coin slot |
| Tyre stack | Industrial (Docklands, Scrap Factory, Robot HQ) | 1-3 | 80 x 70 | Tyres bounce away, knock into robots |
| Server rack / generator / transformer | Industrial (Robot HQ, Scrap Factory) | 1 rack, 2 generator, 3 transformer | 140 x 60 / 90 x 140 | Sparks, drops energy cell; generator may zap |
| Wheelie bin pair | Suburbs (Maple Lane) | 1-3 | 76 x 120 | Lids pop, rubbish sprays, drops gold |
| Picnic table + umbrella | Suburbs (Maple Lane); mech can jump on it | 1-3 | 120 x 150 | Umbrella snaps, planks fly |
| Milk churns | Farm (Hayfield) | 1-3 | 70 x 60 | Dent, spill milk splash, drops gold |
| Hay wagon | Farm (Hayfield); jump-on | 1-3 | 130 x 170 | Hay bursts, wheels roll off |
| Old fuel pump | Desert (Rusty Badlands, Scorched Dunes) | 1-3 | 130 x 60 | Glass breaks, hose whips, can spark a small fire |
| Wrecked car shell | Desert | 1-3 | 78 x 190 | Doors drop, drops iron; jump-on |
| Clay urn | Jungle (River, Lost Temple) | 1-3 | 64 x 56 | Shatters into shards, coins/gold |
| Carved stone lantern | Jungle | 1-3 | 110 x 56 | Crumbles, flame fizzles, drops gold |
| Frozen fish crates | Frost (Frostbite Docks, Icebreaker Bay, Glacier Rift) | 1-3 | 70 x 72 | Ice and fish shards, slides on ice |
| Iced fuel drum / buoy | Frost | 1 drum, 2-3 buoy | 70 x 44 / 130 x 70 | Ice shatters (freezes pool); buoy bounces |
| Obsidian spire cluster | Ember (Ashfall Shore, Magma Falls, Caldera) | 1-3 | 130 x 60 | Glass shards fly, lava drips |
| Lava-rock brazier | Ember | 1-3 | 64 x 60 / 110 x 56 | Spills fire on the floor (burns) |
| Propane cylinder rack | Skyport (Skyport, Stormfront, Eye of the Storm) | 1-3 | 70 x 64 | Cylinders pop off, small explosion |
| Luggage / cargo trolley | Skyport | 1-3 | 70 x 96 | Cases burst, drops gold |
| Oxygen tank rack | Deep sea (Sunken Station, Kelp Canyon, Abyss) | 1-3 | 70 x 64 | Tanks burst, bubbles, heals a little |
| Rusted pipe stack | Deep sea | 1-3 | 70 x 96 | Pipes roll, drops iron |
| Spore pod stalk | The Hollow (Rift Gate, Crystal Hive, Heart of the Hollow) | 1-3 | 130 x 50 / 64 x 56 | Pops, purple spore cloud, drops energy |
| Bone / rib-cage pile | The Hollow | 1-3 | 70 x 96 | Bones scatter and rattle, drops titanium rarely |

Sheets: `common_barrels_crates.png`, `city.png`, `industrial.png`, `suburbs.png`, `farm.png`, `desert.png`,
`jungle.png`, `frost.png`, `ember.png`, `skyport.png`, `deep.png`, `hollow.png`.
The "when smashed" column is a suggestion, not built.

## Notes
- City option 3 on the second row is a newspaper-box pair rather than a third phone booth.
- Frost sheet: options 2 and 3 on the buoy row are two different buoys (labelled 2 and 3).
- Prompts avoided brand names and text; the Hollow props use purple, bone-white and crystal to match the Riftborn creatures.

## PixelLab credit
Before: $25.47 credit (plan allowance already used up, so every image bills to credit).
After: $24.99 (74 generations cost about $0.48).

## Designer's picks
B1 steel drum, B2 chemical drum, B4 explosive barrel, C2 steel supply crate, C3 strapped cargo pallet,
tyre stack 1, generator 2 (redrawn side-on: `redraws.png` G1 chosen) and transformer 3 (redrawn front-on:
`redraws.png` T1 chosen). Redraw spend: 4 more generations. Everything else is not wanted.

## Round 2 picks
City dumpster 1 (green, redrawn front-on: `redraws2.png` D2), dumpster 2 (neon), futuristic phone booth 2, newspaper boxes 3 (redrawn
front-on: N1), wheelie bins 1, picnic table 2, three milk churns 1, hay wagon 1, red fuel pump 1 and all three wrecked cars.

## Round 3 picks
All the jungle props: urns 1-3 and lanterns 1-3 (the designer's "2 mossy water jar" was followed by "all the jungle props").

## Round 4 picks
All frost, all ember, all hollow (as drawn); all skyport and all deep sea, redrawn in one consistent mostly front-on view (`redraws4.png`, `redraws4b.png`).
