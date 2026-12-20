# To do and future work

Open work as of 2026-12-19. Update this file when something is done or decided.

## In progress
- Nothing is half-built on a branch. All five remaining PixelLab mech redraws (Colossus, Glacior, Dreadblaze, Shivertail, Voltwing) are merged, so every playable mech has PixelLab art.
- Pin checks on the older redrawn mechs' wrist and cannon points, when the parent sends them.
- A new PC build (v0.32 / code 48 or higher) so the parent can try PR 187 onwards.
- Possible later: tidy PixelLab sheets to one frame size, an option for bolder baton trails.

## Needs the tablet
- Playtest the redrawn specials (2026-12-16): looks, sizes, the new damage numbers, and tablet speed during Eruption and Phoenix Rising.
- The tablet was last built on 2026-12-16 from main at PR 154: v0.25, versionCode 41. It has NOT been rebuilt since, so
  everything merged after PR 154 is untried on it (weapon reach, shot pictures, PvP, garage and armoury controls, AMMO tab,
  silhouettes). The PC build is v0.31 / code 47; the next build of either must be 48 or higher.
- Check FPS with EXTRA EFFECTS on (graphics upgrade 2) and on the long 8000 px stages.
- Optional: the parent's-profile FPS test (see debug-notes).

- Mouse-from-touch: `pointing/emulate_mouse_from_touch=true` was removed from project.godot
  (commit ebdeb61, 12-13), so Godot's own default applies. Check that menu buttons and the touch
  controls still work on the tablet (touch_controls.gd ignores emulated mouse events).
- PR 57 (Riftborn crawler) and PR 58 (Riftborn Earth robots) are merged but not playtested or
  tried on the tablet. Check that the crawler's pounce no longer looks like rearing up on its back legs.

## Needs a playtest (numbers are guesses)
- Merged but untested (2026-12-19, written without running Godot): PRs 186 to 190 (save select navigation, PvP options rows, armoury AMMO tab and X on BUY, unowned silhouettes with ??? names, selecting an unowned weapon opens its details). Check with a real controller. The PC build v0.31 has not been played yet and does not include 187 onwards.
- Controller behaviour on the PvP OPTIONS list: left/right stay on a row and adjust with - and +, up/down change row (the slider is not a stop).
- PvP aiming (2026-12-19, docs/concepts/pvp_aiming/ANALYSIS.md): fixes F1 to F5 and the parent's picks P1 (light aim help across the whole arena), P2 (2 degree click),
  P4 (hit depth by mech size), P7 (piercing guns stop at cover) and P8 (a mech on top of cover can be hit) are built (tools/test_pvp_aim.gd), not playtested.
  To tune by feel: the help's cone and strength (player_shot FLOOR_CONES, FLOOR_PULL, FLOOR_TURN), the click (Player.ARENA_AIM_SNAP), whether the three beam
  specials should stop at cover too, and whether the piercing guns are now too weak against cover.
  Pick not made: P6 box cover blocks on its drawn leaning shape. (P3 low bolts and P5 jumping over bolts were overtaken by real heights.)
- PvP REAL HEIGHTS and TALL COVER (2026-12-20, docs/architecture.md): built on the same pull request, not playtested. To tune by feel: how
  readily the gun tilts at a target (Player.PITCH_CONE 30 degrees, PITCH_MAX), chest or head (player_shot.aim_height), cover heights
  (prop.gd KINDS, tall is 266 to 310 against guns 202 to 252), whether the Titans firing over tall cover is fair (their heads show over
  it too), whether tall cover should be climbable (no mech can jump onto it now), the see-through strength (prop.SEE_THROUGH), and
  whether jumping over bolts is too strong for double-jump mechs and in Low Gravity. Art: the taller crates, slab, crystal wall and
  spire and ice pillar are made by lengthening the old pictures (tools/make_tall_cover.py); redraw them with PixelLab from the PC
  if the parent wants new detail (a damaged crate stack shows a notch between its two halves).
  The parent is reviewing the tall cover art on two numbered sheets (tools/make_pvp_cover_sheet.py); his pins decide the redraws.
  Flinch when a shot hits (Player.FLINCH_TIME 0.22, FLINCH_GAP 0.45): visual only; whether heavy guns should truly stagger is his call.
- PvP variety (2026-12-19): playtest and tune the damage %, Low Gravity, Turbo, Mob Frenzy (mob size, gap, robot kinds), Zone Control (rate, target, zone time, respawn) and the Crystal lightning (gap, damage, warning). Frost arena: ice grip, gust push and timing, cover sizes. More twist ideas not built: Gun Game, Rocket Rain, Big Head, pickups mid-fight, Hot Potato, Capture the Core.
- PvP additions (2026-12-17): Even Match 200 hp, lava crack damage (PVP_LAVA_*), geyser damage and timing, the sharper floors and Thunderstrike (damage 12/10/9/8/7/6, chain reach, bolt look); none on the tablet. Thunderstrike still has no thunder sound of its own.
- Hard mode, star time limits, survival waves, all Rift War stages and kaiju, Mythical gear,
  friendly Riftborn, Evolution Quest difficulty and rewards, aim assist strength, nuke cores,
  mythical meter length and price, co-op difficulty, PvP arena damage (rival.gd MELEE_MULT / SHOT_MULT),
  cover toughness, round time and the Titan-vs-Common balance.
- Ask the designer about placeholder names (see design-decisions).

## Melee follow-ups (2026-12-13)
- The merged PixelLab melee work has not been played on the tablet yet.
- Arc Saber, Buzz Cleaver, Inferno Blade and Riftcleaver were merged with conflicts resolved by
  keeping both sides; worth a check that nothing doubled up.

## Open questions (2026-12-13)
- Concepts for the stage 7+ Riftborn robots (hopper, sniper, mortar): waiting on the designer.
- Dreadferno redesign: same height as before or a bit bigger? New arm swings and a bigger slash sit on a
  branch for a look, not confirmed.
- License: art, sound and drawings need their own terms before the repo goes fully public.

## Ideas not started
- From "make the game longer": world map side missions; more to collect (mech upgrades,
  paint jobs, weapon mods, a collection book). Cosmetics in the shop (skins, colours,
  trails, emotes) are designed as free but not built.
- Top-end gear ideas offered but not picked: Gravity Maw, Tide Cannon, Shardcaster,
  Tempest Gauntlets, Gloomshell.
- Dual-wield melee for the new mechs; the twin-barrel pod as an upgrade gun.
- The ARSENAL code (Profile.ARSENAL_CODE, gives every gun and melee weapon) is the parent's
  testing code; decide whether to remove it before the son plays.
- Controller text entry for the Codes screen.
- A 3D "Mech Arena" mode, far future.
- Better art from the designer's paper drawings (photo, cut out, cut-out animation).
- Inferno (cut-out arm, PR 142, merged): soften the join where the standing body meets the walking legs (walk 3 to 5), less
  stiff jump and hurt frames, check strikes on the move and bare fists in game, build and playtest; the lava-fist
  effect for its default melee. Consider the same cut-out arm for any other mech whose arms fail review.
