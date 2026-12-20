# PvP arena: aiming and shot blocking (analysis, 2026-12-19)

The parent asked for an analysis of aiming in the PvP arena and of cover "blocking shots unexpectedly".
Everything here was measured by running the game code headless (Godot 4.7.2, main at 0241469, Steel Deck arena,
pinned cover), not by playing. Picture: `before_after.png` (the same three shots before and after fixes F1 to F5).

## How it works
- The arena is a flat floor, 2560 units wide and 810 deep, drawn at half size. Everything is judged on the floor.
- The right stick gives a 360 degree direction across the floor (up = into the screen); within 6 degrees of one of
  the 8 main directions it clicks onto it (`Player.AIM_SNAP`). Aiming also fires.
- A shot starts on the mech's feet line, 36 units behind the muzzle tip, and slides across the floor. It is DRAWN at
  gun height above that path: 207 to 235 units for most mechs, 303 to 391 for the Titans.
- It hits a mech when its floor point is within 34 units in depth and 34 x size sideways of the feet. Height is ignored.
- Aim help (`player_shot._pick_target`): the opponent within 760 units and 30 degrees of the aim is locked on to.

## Findings
| # | What happens | Measured | State |
|---|---|---|---|
| 1 | Cover stops shots that pass clear of it | Base 48 deep, shots stopped across 112 to 116 (half_d + 34 each side). Standing 10 to 30 units clear of a barrier's front, a level shot along it stopped, with the bolt drawn 98 to 122 units above the barrier's top edge. | Fixed (F1) |
| 2 | Cover behind the mech swallows its shots | Rustback and Colossus against the front or back of cover: shots aimed straight away and 45 degrees either side all hit it (the shot starts 36 units behind the muzzle; the gun pivot is about 50 units behind the feet when aimed into or out of the screen). | Fixed (F2) |
| 3 | Aim help steers into cover | Opponent in view 51 units behind a barrier's back edge: the helped shot hit the hidden zone; unhelped, a 12 degree shot hit the opponent. Opponent hidden: aiming 20 or 28 degrees past the barrier still fired straight into it. | Fixed (F3) |
| 4 | Aim help has a cliff at 760 units | Aim error that still hits: 29.8 degrees at 300 to 750 units, about 2 at 800, 1.3 at 1500, 1.0 at 2000. The mechs start 2040 apart. | Pick P1 |
| 5 | Some angles cannot be aimed | Nothing between 0 and 6 degrees either side of the 8 directions: at 1500 units a target 34 to 157 units off the line cannot be reached by turning the stick. (Worked out, not run.) | Pick P2 |
| 6 | Fans collapse | 3 pellets at a target 600 away all left at 0 degrees and all hit; at 900 they fanned at 11.6 degrees. | Fixed (F4) |
| 7 | No floor shadow | The 17 painted shot kinds drew none (the painted branch of `_draw` returned first). | Fixed (F5) |
| 8 | Long guns fire through thin cover | Glacior (muzzle 218 ahead of the feet) and Voltwing (152) through crates 116 wide, Rift Titan (137) through an upright barrier 80 wide. | Fixed (F2) |
| 9 | Hit depth ignores mech size | 68 units deep for every mech; only the width grows with size. | Pick P4 |
| 10 | Jumping never dodges | A mech 180 units up is hit by a level shot. Robot bolts in the stages can be jumped. | Pick P5 |
| 11 | Box cover is drawn leaning, blocks square | The far end of an upright container in a side column is drawn 67 to 81 units nearer the middle than where it blocks; barriers about 15. (Worked out.) | Pick P6 |
| 12 | Titan bolts fly over heads and still hit | Colossus fires 391 units up; a Rustback is 225 tall. | Pick P3 |
| 13 | Piercing shots ignore cover | plasma, zap, laser, sonic, saw, rail, lava and the creature breaths and beams hit a mech behind crates, and behind indestructible crystal. | Pick P7 |
| 14 | A mech on top of cover is shielded by it | A shot reaches the cover's base before the box round the mech's feet, unless it stands near the edge. (Worked out.) | Pick P8 |

## Fixes built (no change to feel intended)
- F1 cover stops a shot on its real base plus 6 units; the whole step is checked, nearest thing first.
- F2 cover is ignored until the shot has passed the muzzle tip; a gun reaching over cover it is aimed into hits that cover.
- F3 the aim help needs a clear line to its target.
- F4 the aim help turns a fan as a whole.
- F5 a plain, solid black shadow on the floor under every arena shot (opaque and uncoloured: the parent's word after playing).

## Picks for the parent (each changes how aiming feels)
The parent picked P1 at LIGHT strength, P2, P4, P7 and P8 on 2026-12-19. They are built (docs/architecture.md
"AIMING AND COVER" has the numbers; with P7 the three beam specials that cross the whole arena still burn through
cover). P3, P5 and P6 were not picked.
- P1 aim help across the whole arena with no cliff: a cone that narrows with distance (for example 20 degrees up close,
  8 at mid range, 5 across the arena), pulling the shot rather than snapping it. Strong or light is the choice.
- P2 the 8 direction click down from 6 degrees to 2, in the arena only.
- P3 arena bolts dip from the gun to hip height (about 80 units) in their first 150 units, so they are seen close to
  their floor path, lower than every piece of cover (lowest 80) and across the body they hit. Concept picture first.
- P4 hit depth grows with mech size (34 x size).
- P5 jumping over bolts. Only with P3; favours double jump mechs and Low Gravity.
- P6 box cover blocks shots and walking on its drawn shape. Low priority.
- P7 piercing guns stop at cover in the arena (at least at crystal, which is meant to stop everything).
- P8 cover does not shield a mech standing on top of it.

Real shot heights (a bolt passes over cover lower than it) were considered and not recommended at first: every gun is
higher than almost every piece of cover (80 to 180 units, the ice pillar 260), so cover would stop nothing.

## After the playtest (2026-12-20): real heights
The parent played the fixes: better, but still unintuitive, because the shot was judged from the mech's feet and not
from the height of the cannon. He chose true X, Y, Z ("full B") and asked for taller cover: containers stacked, walls,
rocks and pillars simply taller. Built on the same pull request (docs/architecture.md "REAL HEIGHTS" and "TALL COVER";
picture `real_heights_steel.png`):
- A shot flies one straight line from the real muzzle tip. It hits a mech only between its feet and its head; cover
  stops it only where the cover is taller than the shot; a shot that reaches the floor ends there.
- The stick aims across the floor as before. The gun tilts by itself at the chest of whoever it points at (30 degrees
  either side), or at the head when cover hides the chest; level when nobody is there.
- Tall cover is 266 to 310 units against guns at 202 to 252: stacked containers (280), three-block barriers (270), a
  double crate stack (266), basalt slab (272), crystal wall (272) and spire (300), ice pillar (310). Low cover stays low
  and is fired over: a single container (140), drums, barrels, basalt rocks, snow rocks, small crystals.
- This also settles findings 10 (a jump now dodges), 12 (a Titan's bolt comes down to the target) and 14 (a mech on cover
  is hit up there). Finding 11 (pick P6) is still open.
- Side effects to judge in play: Titans (guns 306 to 391) fire over tall cover and show their heads over it; no mech can
  jump onto tall cover; tall cover turns see-through over a mech standing behind it.
