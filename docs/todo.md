# To do and future work

Open work as of 2026-12-12. Update this file when something is done or decided.

## In progress
- **Glacior (PixelLab, Titan size, cannon on the far shoulder)** is built on branch build-glacior-pixellab (2026-12-16): art, sockets and in-game checks done, waiting for the parent's review. Next: Dreadblaze, Shivertail, Voltwing. Glacior's Blizzard special art is not redrawn.
- **Colossus (PixelLab, Titan size)** is built on branch build-colossus-pixellab (2026-12-16): art, sockets and in-game checks done, PR waiting for the parent's OK. Next of the remaining five: Glacior, Dreadblaze, Shivertail, Voltwing (concepts picked, see docs/concepts/remaining_five/README.md).
- **PixelLab mech redo.** Rustback, Arm Blaster and Shock Baton are done (PR 42). Next:
  Sparrow-X (option B: pointed nose, longer fins, calf boosters, white armour with red
  trim), then the other Common mechs, then Rare and up. Rift Titan from the designer's
  drawing later. Riftborn machines in their own organic style. Redrawn mechs are taller than
  the old painted ones until all are redone.
- Possible later: tidy PixelLab sheets to one frame size, an option for bolder baton trails.

## Needs the tablet
- Playtest the redrawn specials (2026-12-16): looks, sizes, the new damage numbers, and tablet speed during Eruption and Phoenix Rising.
- The tablet and PC were rebuilt on 2026-12-16 from main at PR 154: tablet v0.25, versionCode 41; the
  next build must be 42 or higher. Playtest it (PR 155's Ashen Trail fill is not in that build).
- Check FPS with EXTRA EFFECTS on (graphics upgrade 2) and on the long 8000 px stages.
- Optional: the parent's-profile FPS test (see debug-notes).

- Mouse-from-touch: `pointing/emulate_mouse_from_touch=true` was removed from project.godot
  (commit ebdeb61, 12-13), so Godot's own default applies. Check that menu buttons and the touch
  controls still work on the tablet (touch_controls.gd ignores emulated mouse events).
- PR 57 (Riftborn crawler) and PR 58 (Riftborn Earth robots) are merged but not playtested or
  tried on the tablet. Check that the crawler's pounce no longer looks like rearing up on its back legs.

## Needs a playtest (numbers are guesses)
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
