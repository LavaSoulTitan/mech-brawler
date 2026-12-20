# Architecture and implementation notes

How the game is put together, and the detailed notes for every feature built so far. The
short code map stays in [CLAUDE.md](../CLAUDE.md) ("Code layout"); reasons are in
[design-decisions.md](design-decisions.md), gotchas in [debug-notes.md](debug-notes.md).

## Overview
- Two scenes: `menu.tscn` (menu.gd, the main scene: title, world map, hangar, armoury, loot,
  codes, settings) and `main.tscn` (main.gd, one stage, survival arena or quest trial).
  Both build their nodes in code.
- Autoloads: `Profile` (save slots, progress, economy), `Audio` (pooled sound, music,
  device settings), `Pad` (controller focus in menus), `Display` (PC full screen).
- Data lives in tables, not scenes: `mechs.gd`, `weapons.gd`, `stages.gd`, `boss.gd`
  BOSSES, `enemy.gd` KINDS, `prop.gd` KINDS, `world.gd` (map and story text). Adding
  content usually means a new table row plus drawing code.
- The world is drawn in a low-res `stage` SubViewport (nearest filter, scaled by
  `PIXEL_SCALE`); HUD and touch controls sit in a CanvasLayer on the main viewport.
- Static backdrops are baked once into textures (`main._make_layer`, one per parallax
  layer: haze, clouds, far, mid, near, front). Live drawing is only for moving things.
- Space: `position.x` is distance along the street, `position.y` is the lane; jump height
  is a separate value so shadows stay on the ground. Every hit check uses `Cfg.same_lane()`.
- Sprites: `tools/make_sprites.gd` paints sheets into `art/`; `sprite_defs.gd` describes
  each sheet's layout; PixelLab sheets are packed by `tools/pack_pixellab.gd` from raw
  frames in `tools/pixellab/`. Riftborn, kaiju, props and backdrops are drawn in code.
- Pools: enemy bolts (`bullet.gd`), player shots (`player_shot.gd`), debris (capped by
  `Cfg.MAX_DEBRIS`), lights (`glow.gd`, capped per frame).
- Tests: one headless script per feature in `tools/test_*.gd` (commands in the feature
  notes below). Screenshot tools `tools/shot_*.gd` need a real window.

## Feature notes (roadmap history)
The original roadmap, kept as the detailed record of each feature: what was built, the
names of the code that does it, the test that checks it, and what is still a guess.

1. DONE: Prototype 1 - placeholder mech, 8-way movement across depth lanes, jump, scrolling
   street with parallax, breakable crates (2 hits, same lane only), debris, floating joystick
   and buttons, FPS counter.
2. DONE: Prototype 2 - enemies (Scrapper grunt, Gunner shooter, Bruiser heavy) with simple AI,
   wind-up telegraph, health bars, 3-hit combo (jab, jab, knockdown uppercut), hit reactions,
   lane-based hit detection, player health + KO restart, 4 screen-locking fight zones (waves),
   pooled enemy bolts. The user liked it.
3. DONE: Prototype 3 - props (crate, barrel, sign, vending machine, car, explosive barrel that
   hurts everyone nearby and chain-reacts, cracked wall hiding a secret stash with titanium),
   item drops from props and robots (gold, iron, titanium, repair kit, energy cell) with a
   pickup magnet, per-run gold/iron/titanium counters, energy meter (for the future special).
Agreed order from here (user, 2026-12-08): 3b, 3c, then the boss.
3b. DONE: Arcade polish pass in code: world drawn at half resolution in a SubViewport and
   scaled up sharp (PIXEL_SCALE in main.gd), shaded boxes with outlines, screen shake,
   hit-stop, impact stars, Gunner muzzle flash, fireball + smoke explosions, detailed street
   backdrop (neon signs, fire escapes, rooftops, street lamps, manholes, puddles). Plus the
   user's request: mechs can jump onto and stand on solid props; more interactive street
   (fire hydrant water jet that knocks robots down and launches the mech; car alarms).
   Goal: a 16-bit arcade run-and-gun feel (spirit of Contra III, all original art).
   The user wants the environment as interactive as possible: keep adding interactions.
   Also done: landing on a prop stomps it (Player.STOMP_SPEED; big falls do 2 damage).
3e. PIXELLAB MECH ART (started 2026-12-12, the parent asked to redo the mechs as classic piloted walkers,
   human-driven war machines, original designs): RUSTBACK is the pilot. The parent picked one of three PixelLab concepts
   (an olive two-legged walker with a cockpit hull); it was made a rigged side-view PixelLab character and animated
   facing right (idle, an 8-frame walk, jump, jab, jab2, upper, hurt). Raw frames in tools/pixellab/rustback/ (with a
   .gdignore), packed into art/rustback.png by `godot --headless --path . --quit-after 300 -s tools/pack_pixellab.gd`
   (removes the drawn ground shadow, lines up the hull and feet; "-- measure" prints the frame size needed).
   sprite_defs: "pixellab": true (make_sprites.gd skips the sheet), PIXELLAB_MECH_ANIMS (walk 8), and "gun_pivot"
   (where the shoulder gun sits on this sheet; player.gun_pivot). Screenshot check: `godot --path . --rendering-driver
   opengl3 --quit-after 600 -s tools/shot_rustback.gd -- C:/temp/rb`. The new Rustback is taller than the other
   (still painted) mechs until they are redone too.
   ARM BLASTER picture (2026-12-12): a single-barrel PixelLab pod (tools/pixellab/guns/blaster.png, copied to
   art/gun_blaster.png by pack_pixellab.gd). player.GUN_ART says where a picture gun turns (pivot), where its muzzle is
   and how far it sits from the mech's shoulder point (shift); picture guns bring their own mount block (no post).
   The parent chose this mount style as the standard: a pod on a swivel block sitting on top of the hull. A twin-barrel
   version of the pod is saved for a later, better gun. Menu gun icons use the picture too (menu.GunIcon). Load
   textures before drawing (a texture loaded inside _draw shows as a white box). Armoury screenshot:
   tools/shot_armoury.gd. MELEE for the new mechs (the parent, 2026-12-12): weapons fit a socket on the end of the
   forearm, an extension of the arm, not held in a hand. BUILT for the Shock Baton: player.MELEE_ART (picture + socket
   pixel), drawn on the fist of every frame from art/<sheet>_sockets.json, which pack_pixellab.gd makes by finding the
   front of the arm band in each frame (SOCKET_FROM borrows another frame's socket where needed). Raw pictures in
   tools/pixellab/melee/, copied to art/melee_<id>.png. Sheets without sockets keep the old swing drawing. The
   parent picked the baton with the olive cuff and forked electrode, and asked for a swing trail: player._draw_socket_trail
   (a ribbon swept by the weapon plus a glowing streak behind the tip; MELEE_ART "tip" = the tip's pixel x).
   PILE LANCE (2026-12-13, concept A of 3 picked by the parent): olive cuff, orange piston, steel spike, 96x32 picture
   (concept_a with 24 px of plain barrel cut out to shorten it; raw files tools/pixellab/melee/pile_lance/). The Armoury
   icon (menu GunIcon) now draws art/melee_<id>.png for any melee weapon that has one (the Shock Baton too).
   RIGHT ARM ONLY (the parent, 2026-12-12; dual wielding maybe later): a socket weapon always sits on the mech's right arm.
   The game flips the picture to face left, so facing right that is the NEAR arm and facing left the FAR arm. Sockets for
   idle/walk/jump/hurt are marked by hand in pack_pixellab.gd (NEAR_ARM, FAR_ARM; far arm hidden = drawn behind the body),
   saved as anim and anim + "@l" in art/<sheet>_sockets.json ([x, y, angle, behind]). With a socket weapon the combo is
   the WEAPON COMBO (sprite_defs wthrust / wswing / wsmash, picked frame by frame from several PixelLab takes because it often struck
   with the wrong arm; facing right the 3rd hit is an uppercut, facing left an overhead smash; sockets hand-marked too; and "_l" versions thrown with the far arm for facing left;
   player.socket_weapon, sprite_pose). Frame-by-frame check: tools/shot_melee.gd.
   WRECKER MK2 (stage 4 boss, 2026-12-13, PixelLab, the parent picked concept 1 of 3: the Wrecker upgraded in crimson and gold): art/boss_wrecker2.png (154x157, unit 1.9), `tools/pack_boss_wrecker2.gd`, raw tools/pixellab/boss_wrecker2/. Real PixelLab punch and slam-raise frames are used; the slam dust cloud frame is not.
   CRUSHER (stage 3 boss, 2026-12-13, PixelLab, the parent picked concept 2 of 3, the boxy spiked demolition mech): art/boss_crusher.png (187x159, unit 1.7), `tools/pack_boss_crusher.gd` (also removes dust specks PixelLab drew round the slam), raw tools/pixellab/boss_crusher/. Its PixelLab slam and punch takes really moved, so those are used as drawn. The Act 2 crushers reuse this sheet tinted.
   VOLT HOUND (stage 2 boss, 2026-12-13, PixelLab, the parent picked concept 3 of 3 and asked for no tail): art/boss_volt.png (144x159, unit 1.6), `tools/pack_boss_volt.gd`, raw tools/pixellab/boss_volt/ (concept3_notail.png has the tail erased; PixelLab kept redrawing a tail stub, so the walk frames were cleaned by hand and only tail-free frames are used for the other poses). The Act 2 hounds (Frost, Cinder, Gale, Trench, Void) reuse this sheet tinted.
   WRECKER-01 (stage 1 boss, 2026-12-13, PixelLab, the parent picked Riftborn-style concept B of 3): sheet art/boss_wrecker.png (156x156 frames, "unit" 1.9 in sprite_defs) packed by `tools/pack_boss_wrecker.gd` from tools/pixellab/boss_wrecker/<anim>/ (walk 8 frames is real PixelLab; the v3 attack takes barely moved, so strike/charge reuse 2 frames and boss._pose tilts every attack pose in code around the feet). Pictures of every pose: `tools/shot_boss.gd -- <dir> [boss id]`. Other bosses are still code-painted.
- LAWN TYRANT (stage 7 boss, sheet boss_mower): PixelLab green and gold heavy mech (concept 2 of 3 in tools/pixellab/boss_lawn_tyrant/, packed by tools/pack_boss_mower.gd, unit 1.9, attack poses tilted in code by boss._pose). Not playtested; size is a guess.
- IRON APE (stage 11 boss, sheet boss_ape, also tinted for the Act 2 apes): PixelLab crouching black ape with a fire mane (concept 3 of 3 in tools/pixellab/boss_iron_ape/, packed by tools/pack_boss_ape.gd, unit 2.1, attack poses tilted in code by boss._pose). Not playtested; size is a guess.
- STONE IDOL (stage 12 boss, sheet boss_idol): PixelLab grey stone golem with green glow (concept 3 of 3 in tools/pixellab/boss_stone_idol/, packed by tools/pack_boss_idol.gd, unit 2.0, attack poses tilted in code by boss._pose; charge reuses walk frames). Not playtested; size is a guess.
- VOLT KING, THE OVERLORD (also tinted gold for the Scrap King), THRESHER, DUNE WARDEN (also tinted for the Act 2 wardens) and SAND STINGER (sheets boss_volt2, boss_overlord, boss_harvester, boss_warden, boss_stinger): PixelLab pictures turned side-on with the rotate tool (PixelLab draws these designs front-on otherwise), animated with v3 and packed by tools/pack_boss_<sheet>.gd from tools/pixellab/boss_<name>/s_walk, s_strike, s_slam (charge and hurt reuse walk frames; attack poses tilted in code by boss._pose). Not playtested; sizes are guesses.
   GLACIMAW is painted by PixelLab: art/kaiju_glacimaw.png (tools/pack_kaiju_glacimaw.gd, raw frames tools/pixellab/boss_glacimaw/, concept + eyes + vent pictures in tools/pixellab/kaiju_glacimaw/). kaiju.gd draws it with _draw_sheet when its look has "sheet"; the sheet has an extra "vent" pose (chest open) shown while it is exposed. Weak spot opens only after an attack (EXPOSED_AFTER; half after a claw or tail). Attack poses are tilted in code. The other five kaiju are still drawn in code.
   SCORCHBACK is painted by PixelLab the same way as Glacimaw (art/kaiju_scorchback.png, tools/pack_kaiju_scorchback.gd, raw frames tools/pixellab/boss_scorchback/, concept pictures in tools/pixellab/kaiju_scorchback/); 515 units tall.
   STORMWING is painted by PixelLab the same way (art/kaiju_stormwing.png, tools/pack_kaiju_stormwing.gd, raw frames tools/pixellab/boss_stormwing/); 540 units tall. Its wings are part of the painted body (they flap with the walk), not drawn in code any more.
   TIDEFANG is painted by PixelLab the same way (art/kaiju_tidefang.png, tools/pack_kaiju_tidefang.gd, raw frames tools/pixellab/boss_tidefang/); 565 units tall. The code-drawn lure is gone (the painted body has a glowing tail tip instead).
   RIFT MOTHER is painted by PixelLab the same way (art/kaiju_riftmother.png, tools/pack_kaiju_riftmother.gd, raw frames tools/pixellab/boss_riftmother/); 595 units tall. The code-drawn crown, wings and extra eyes are replaced by the painted body.
   PYRAXIS is painted by PixelLab the same way (art/kaiju_pyraxis.png, tools/pack_kaiju_pyraxis.gd, raw frames tools/pixellab/boss_pyraxis/); 595 units tall. All six kaiju are now painted sheets; the old code-drawn bodies in kaiju._draw remain only as a fallback.
   KAIJU CAMERA: for a kaiju fight main._kaiju_view pulls the camera back and up (view_zoom, view_y) so the head fits with the kaiju in the top lane; Kaiju.VIEW_HEIGHT holds each kaiju's height (Glacimaw 490, +5% each in story order, Rift Mother 595). The arena gets wider by the same amount (_lock_arena). Check with tools/shot_kaiju_view.gd (a 1280x800 window like the tablet). Mini-bosses are not zoomed.
   ARC SABER (2026-12-13, the parent picked design 2, the twin-prong emitter; concepts in tools/pixellab/arc_saber/): MELEE_ART entry, picture art/melee_arc_saber.png (socket 4,16, tip 94). The Armoury (menu.GunIcon) draws any melee weapon that has art/melee_<id>.png as its own picture, turned diagonally (so the Shock Baton icon follows too).
   ATTACHMENT POINTS PER FRAME (2026-12-12): pack_pixellab._match locks the idle and walk socket marks onto the same spot of the cuff
   as idle frame 0 (picture matching, both facings), and saves "hull" in the sockets JSON: how far the hull top moved in each frame,
   which player._hull_shift adds to gun_pivot so the shoulder gun rides the hull instead of floating still. Hull
   matching is done within each move (against its first frame), which keeps the walk steady. STRIKING ON THE MOVE (redone 2026-12-13 after the user still saw tearing): the mech walks at full speed
   while it strikes (a slower move made the feet skate) and backing off while facing ahead plays the walk backwards
   (player._process, _walk_frame). player._draw draws three layers: (1) sprite_defs "legs" = a LEGS-ONLY walk frame drawn
   whole (anim "legs": the walk with everything above the hips painted out by PixelLab inpaint, tools/pixellab/<sheet>/legs;
   Leviathan's just erased above its hips; pack ANCHOR_FROM / MARKS_FROM borrow walk's anchor and marks, and rows above
   waist - LEGS_OVERLAP are cleared); (2) the strike frame's rows above player._torso_cut (sprite_defs "waist": 61
   Rustback, 64 Sparrow-X, 104 Leviathan, moved by the strike's hull offset) shifted by player._torso_shift = the
   difference between the walk frame's and the strike frame's hull-top offsets (sockets JSON "hull"), so the top bobs
   with the walking legs; (3) art/<sheet>_arms.png drawn whole with the same shift: the arm / hand / weapon of each strike
   frame that hangs below the cut (pack _save_arms: Leviathan diffs against sprite_defs "arm_ref" and follows a hanging
   arm over the legs, the others take what is outside the hip width, _side_arms; starts ARM_OVERLAP rows above the cut).
   Gun pivot and weapon sockets add the shift.
   Check: tools/shot_melee.gd -- <dir> <weapon|none> walk [mech=rustback|sparrow|leviathan] (widen its crop for Leviathan).
   QUAKE HAMMER (2026-12-13, parent picked concept C: olive cuff, riveted steel head, glowing yellow quake crystal): tools/pixellab/melee/quake_hammer.png -> art/melee_quake_hammer.png, MELEE_ART socket (4, 17.5). Armoury icons (menu.GunIcon) now use art/melee_<id>.png when it exists (this also gives the Shock Baton its picture). Concepts: tools/pixellab/melee/quake_hammer/.
   SWIVEL JOINT (parent, 2026-12-13): MELEE_ART "pivot" + "split": the cuff stays on the forearm and the rest of the picture (starting with the orange pivot ball) turns round the pivot, so the hammer swings from a visible joint (player._draw_socket_weapon).
   The hammer never thrusts (parent, 2026-12-13): MELEE_ART "combo" picks the arm moves per hit and "angles" sets the weapon's own angle per frame (overhead raise, then smashed down), so the picture swings instead of pointing along the forearm. PixelLab hammer takes tried first drew its own hammers into the frames, so they were not used.
   BUZZ CLEAVER (PixelLab, the parent picked the broad angular meat-cleaver blade): player.MELEE_ART "teeth" = [first x, last x, y]; the saw chain under the blade is drawn in code (player._draw_saw_teeth) and crawls faster while swinging. The Armoury icon (menu.GunIcon) shows art/melee_<id>.png for any melee weapon that has one (Shock Baton too).
   RIFTCLEAVER (PixelLab concept A picked 2026-12-13): MELEE_ART "riftcleaver" (art/melee_riftcleaver.png, socket (4,21), tip 80), raw picture + the 3 concepts in tools/pixellab/melee/; its Armoury icon is the same picture (menu GunIcon). Check: tools/shot_melee.gd -- <dir> riftcleaver.
   WRECKING BALL (2026-12-13, the parent picked concept 1: olive cuff with an orange band, short chain, spiked iron ball; raw
   concepts in tools/pixellab/melee/wrecking_ball/): MELEE_ART entry, art/melee_wrecking_ball.png. The Armoury and loot icons now
   draw a melee weapon's art/melee_<id>.png when it exists (menu.GunIcon), else the old drawing.
   The ball is its own picture (art/melee_wrecking_ball_ball.png) on a chain drawn in code from the cuff (player._draw_chain_ball,
   MELEE_ART ball / ball_c / anchor): it sways when hanging and is thrown out along the arm, spinning, in a swing (the parent loves
   that the ball flies out on its chain). The icon uses the whole picture art/melee_wrecking_ball_icon.png.
   SPARROW-X (2026-12-12, the parent picked design B: Rustback made leaner, white body, red plates, ice visor, twin back
   thrusters, calf boosters, longer fins; same size as Rustback, Common mechs match). PixelLab turned its character views to
   three-quarter, so every move is a v3 animation started from the concept picture (tools/pixellab/mech_sparrow/concept.png,
   given longer arms first so the punches read). Same layout and frame size as Rustback (sprite_defs mech_sparrow), PACKS /
   NEAR_ARM / FAR_ARM entries in pack_pixellab.gd (null = socket found automatically), FX_FOLDERS removes effects PixelLab drew
   in (a white swoosh on the hurt frames). Its facing-right 3rd baton hit is an overhead smash (PixelLab only raised the guard
   arm for an uppercut). Check: tools/shot_melee.gd -- <dir> shock_baton [walk] mech=sparrow.
   TORQUE WRENCH (2026-12-13, design 2 of 3 PixelLab concepts, head recoloured from blue to grey steel): art/melee_torque_wrench.png,
   MELEE_ART socket (5,15) tip 62; concepts in tools/pixellab/melee/torque_wrench_concepts. The Armoury melee tab now shows the picture
   when art/melee_<id>.png exists (menu.GunIcon), Shock Baton included; tools/shot_armoury.gd -- <png> melee shows that tab.
   INFERNO BLADE (2026-12-13, the parent picked design 2, the wavy flame-blade, "longer and more impressive than most melee weapons but shorter than the lance"): player.MELEE_ART inferno_blade, art/melee_inferno_blade.png (96x34, raw tools/pixellab/melee/inferno_blade.png), reach 100. The Armoury icon (menu.GunIcon) now shows art/melee_<id>.png when it exists, else the old code drawing. Check: tools/shot_melee.gd -- <dir> inferno_blade.
3c. Sprites, version 1 DONE (now 10 mech sheets via LOOKS and 6 boss sheets via BOSS_LOOKS
   in make_sprites.gd): Claude-painted pixel-art sheets for Rustback and the
   Scrapper/Gunner/Bruiser robots, made by tools/make_sprites.gd (user chose "start with your
   own" on 2026-12-08). Later: better art from the son's drawings or a sprite pack, swapped in
   by replacing the PNGs (same layout, see sprite_defs.gd). Props are still drawn in code.
3d. DONE: Shooting weapons (2026-12-08): hold-to-fire button (L/C), arm blaster with heat
   and overheat, temporary pickup weapons placed in the stage (main.WEAPON_SPOTS) and dropped
   by robots/props: Spread Blaster (3-way fan, 30 ammo),
   Rockets (explode, don't hurt the player, 6 ammo). The Steel Pipe was REMOVED (user, 2026-12-09:
   "a bit annoying") and its code deleted (2026-12-15). Shots chip enemies (enemy.take_shot)
   without stunning; melee stays the way to knock down. Rustback sheet has shoot frames.
Overnight 2026-12-08/09 (user approved 4, 5, 7 and the weapons pass "without needing to stop
and ask"): all DONE, see below. Step 6 (tablet) deliberately skipped for now.
4. DONE: Bosses (boss.gd: 6 bosses, attacks punch/charge/missiles/slam/summon, telegraphed,
   angry below half health, HUD boss bar), boss zone at the end of each stage
   (Stages.BOSS_X), stage-clear panel with gold bonus, XP, loot box; KO and pause panels.
5. DONE: Save file (profile.gd autoload "Profile", user://save.json), XP levels, main menu
   (menu.tscn): stage select, Hangar (10 mechs, buy/select; since 2026-12-17 the mech preview class in menu.gd scales big redrawn mechs to fit their box and the selected-mech panel, centres wide creatures, and wraps the special text; PR 168, tools/shot_hangar.gd), Codes, reset. 10 mechs with
   their own stats, palette-swapped sprites and specials (SPECIAL button, 50 energy).
6. Android export to the Fire tablet; test touch and performance on the device.
   APK BUILD DONE 2026-12-09 (see "Android build" below); testing on the tablet NOT DONE yet
   (tablet model not known yet).
7. DONE: Loot boxes (permanent guns, duplicates -> iron), daily reward streak, 6 stages
   (stages.gd; stages 2-12 use seeded random scenery and colour themes; 12 stages since step 9).
   Loot boxes are treasure chests (2026-12-09): the LOOT BOXES screen shows one chest per box
   (art/chest.png, painted by make_sprites.gd); tapping one (or A) plays chest_opening.gd: 2 s
   charge (shake, flashing lights, glow climbing the rarity ladder), burst, rays + the gun rising,
   then OPEN NEXT / EQUIP AS PRIMARY / OK. The box is opened and saved before the show starts.
   A tap or A skips the charge. Check with `godot --headless --path . --fixed-fps 60
   --quit-after 2000 -s tools/test_chest.gd`.
7b. DONE (user asked 2026-12-08): 18 collection guns (energy/projectile/particle) in
   weapons.gd, primary + secondary chosen in the Armoury, SWAP button, per-gun heat.
7c. DONE (user asked 2026-12-09): every gun feels different and heavy, plus collectable melee
   weapons. Weapons.FEEL (per gun): barrel kick, screen shake, one of 14 muzzle flash styles,
   shell casings, smoke (puff.gd), freeze-frame, an extra sound layer; player._fire_feel and
   player._draw_flash. player_shot.IMPACT (per shot kind): spark colour, impact star size,
   shake, freeze, knock-back (take_shot's push), hit sound; main.shot_impact draws it.
   Weapons.MELEE: 8 original melee weapons (Shock Baton, Torque Wrench, Arc Saber, Buzz Cleaver,
   Pile Lance, Wrecking Ball, Quake Hammer, Inferno Blade) from loot boxes (rolled together with guns), saved
   in Profile.data.melee_owned, one equipped in data.melee ("" = fists) on the Armoury's MELEE
   tab. They change the ATTACK combo's reach/damage/speed, swing with a trail
   (player._draw_melee_weapon) and have finishers on the 3rd hit (slash wave, piston blast,
   ground quake, chain zap, spin). In co-op player 2
   has their own (data.p2_melee, the MELEE line of the Team Hangar). Check with `godot --headless --path .
   --fixed-fps 60 --quit-after 5000 -s tools/test_weapons.gd`.
   INFERNO BEAM (user asked 2026-12-09): legendary gun "inferno_beam", look "fusion" (a glowing
   reactor, player._draw_fusion_gun), flash "fusion". Fires "lava" pulses (player_shot.gd) every
   0.07 s that draw back towards the gun ("beam" length) so they join into one solid beam; very
   high damage and each hit sets the robot on fire: enemy/boss burn(seconds), 1 health every
   Cfg.BURN_TICK, orange tint and embers.
   Redrawn from the son's own drawing (2026-12-09): black body, red reactor box with glowing coils
   and flames on top, grey rear barrel; the fire is a wide flame cone (yellow core, red streaks, dark
   wisps) that widens with distance (player_shot._draw_lava), still lane-only.
   INFERNO BLADE (the son's design, 2026-12-09): 8th melee weapon, Legendary, look "flame_blade"
   (player._draw_flame_blade: black grip and cross-guard, wavy golden blade with a grey edge, flames
   licking up round it). Every hit burns (MELEE "burn"), the finisher "fire_slash" throws a
   "fireslash" flame crescent that burns too.
7d. DONE (2026-12-10, the designer's drawings): MYTHICAL, a new tier above Legendary and Titan (colour ff5cf0).
   INFERNO (mechs.gd "inferno", sheet mech_inferno painted by make_sprites._inferno_frame from the designer's
   side-view drawing: a hunched dark brown/black beast, a mane of fire over its back, thick legs, one stubby arm).
   300 health, power 2.4, double jump, level 10, costs 30000 gold + 10000 iron + 1000 titanium; no code (MYTHIC_CODES).
   Special FIRE WAVE ("inferno_burst", player._fire_wave, special_fx "firewave"): a ring of fire in every direction
   (ellipse INFERNO_BURST_REACH, all lanes near it, flyers too), INFERNO_BURST_DAMAGE + burn. It uses no energy:
   INFERNO_CHARGES (2) uses with a short INFERNO_GAP between, then it does NOT recharge with time, only with damage
   dealt by Inferno weapons (Mechs.INFERNO_SHOTS: Beam "lava", Rack "firemissile", Cannon "inferno", the Blade's
   hits and its "fireslash"): INFERNO_FUEL damage brings both uses back (player.add_inferno_fuel; shots know who
   fired them, player_shot.by -> player.shot_damage). Full set = Inferno + Inferno Blade + Inferno Beam
   (player.inferno_set): blazes with flame (player._draw_blaze, embers, light) and all its damage x INFERNO_SET_MULT (2).
   HUD shows "FIRE WAVE x2" / "RECHARGING n%", the SPECIAL ring shows player.special_meter().
   INFERNO RACK (weapons.gd "inferno_rack", the designer's drawing): Mythical gun, look "rack" (player._draw_rack_gun:
   black launcher, fire box on top, flaming missile in open jaws), fires "firemissile" every 0.11 s (5 damage + burn).
   Loot boxes: RARITY_WEIGHT Mythical 3 (about 1 box in 300), lucky boxes x8; duplicates give 200 iron; the chest
   glow climbs to pink at the end for a Mythical. Check with `godot --headless --path . --fixed-fps 60
   --quit-after 3000 -s tools/test_inferno.gd`. Not playtested: fuel amount, burst damage and loot odds are guesses.
   VOID WARPER (weapons.gd "void_warper", the designer's drawing, 2026-12-10; placeholder name the designer may change): Mythical
   gun made of Riftborn dark energy, look "void" (player._draw_void_gun: magenta barrel scribbled with purple, a flared
   mouth holding a swirling void orb, energy wisps; flash "void"). Fires "voidstream" every 0.1 s (player_shot._draw_void:
   wavy pink and purple strands with grey crackles, phase from the distance to the gun so the pieces join up), 3 a hit, pierces.
   Each hit has a "warp" chance (0.1) to RIFT WARP the robot (rift_warp.gd, a child node that drives the enemy while
   enemy.warp is set; enemy / riftborn skip their own _physics_process and can_be_hit() is false): swallowed by a rift (SINK),
   pops out WARP_HEIGHT up and hangs (HANG), crashes down in purple rift fire (a ring marks the landing spot), takes
   CRASH_DAMAGE + CRASH_SHARE of its full health, is knocked down and burns with purple fire (enemy/boss burn_void); the crash
   knocks over and scorches others within SPLASH_REACH in its lane. Flyers warp too. Bosses, kaiju and rooted Riftborn get a VOID
   FLARE instead (FLARE_DAMAGE + purple burn). COOLDOWN (game time) before the same enemy can warp again. In loot boxes like the
   other Mythicals. Check with `godot --headless --path . --fixed-fps 60 --quit-after 3000 -s tools/test_void_warper.gd`.
   Not playtested: warp chance, height, crash damage and cooldown are guesses.
   REDRAWN WITH PIXELLAB (2026-12-13, the parent picked design 3 of four): a void core in a ring of spikes and a long violet
   barrel, grip erased and a mount block added by hand (tools/pixellab/guns/void_warper.png, player.GUN_ART; the pivot is the
   core). player._draw_void_art_fx keeps the core swirling and the wisps streaming over the picture. The old drawing
   (_draw_void_gun) is unused while the picture exists.
7e. DONE (2026-12-11, the designer's drawing): RIFT TITAN, the second Mythical mech (mechs.gd "rifttitan", sheet
   mech_rifttitan painted by make_sprites._rift_frame: tall and lean, pink armour scribbled with purple slashes, a boxy
   dark purple head with a glowing pink visor (painted into `post`), broad shoulders, slim waist, long legs, a boxy fist up
   like a boxer). Size 1.35, speed 1.35, jump 1.25, double jump, 260 health, power 2.2; same price as Inferno, no code.
   Special RIFT STORM ("rift_storm", player._rift_storm, rift_blob.gd; 50 energy like the others): RIFT_GLOBS globs of
   purple rift energy spray up from the shoulders, each bursts in the air into RIFT_SPLIT splodges that home in on robots
   within RIFT_RANGE (dealt out nearest first, any lane, flyers too), stick, swell and flash, then blow up after
   RIFT_STICK seconds for RIFT_DAMAGE (half to robots right next to it, props too). No robots: they land on the street
   and go off there. Check with `godot --headless --path . --fixed-fps 60 --quit-after 2400 -s tools/test_rift_titan.gd`.
   Not playtested: damage, stick time and speed are guesses.
7f. DONE (2026-12-11, user asked for "more top end items, and another couple of friendly Riftborn"; Claude's own
   designs, names are placeholders the designer may change). FREEZE (enemy.freeze(seconds), riftborn flyers hover
   while frozen): a frozen robot is a block of ice and does nothing; the next hit SHATTERS it for Cfg.FREEZE_SHATTER
   extra damage (enemy._shatter), then it can't be frozen for Cfg.FREEZE_COOL. Bosses and kaiju are never frozen:
   boss.freeze chills them and does Cfg.FREEZE_BOSS_BONUS frostbite at most once per FREEZE_COOL. Shot kinds with
   "freeze" (seconds) and "freeze_odds" freeze what they hit; "chain" jumps lightning to more robots
   (player_shot.chain_zap, CHAIN_REACH).
   GLACIER FANG (weapons.gd "glacier_fang", Mythical gun, look "fang" = player._draw_fang_gun: steel cradle holding a
   glowing ice crystal): slow, piercing "frostlance" shots that freeze. In loot boxes, the Mythical meter and the Armoury.
   THUNDERSTRIKE (weapons.gd "thunderstrike", Mythical gun, designer Kyle's drawing, the Tesla-coil variation picked
   2026-12-17; picture art/gun_thunderstrike.png from tools/pixellab/guns/thunderstrike.png, GUN_ART mount = the small
   nub under the barrel, muzzle = between the fork tines, look "tesla"): its "thunderbolt" shot (player_shot.KINDS,
   _draw_thunderbolt) hits the first robot in its lane for 12, then player_shot.thunder_chain JUMPS to the nearest robot
   in ANY lane (the first hit obeys the lane rule; the jumps may cross lanes, designer 2026-12-17), up to "jumps" 5 more, within
   "reach" 340 of the last one, each jump hitting "fall" 0.85 x the one before (12, 10, 9, 8, 7, 6). Every jump draws a
   special_fx "thunder" bolt, a hit spark and baton_zap. At the muzzle the flash "thunder" (player._draw_flash) paints the
   THUNDER CLAP: art/fx_thunder_clap.png (PixelLab, tools/pixellab/thunderstrike/fx_bolt_clap.png) plus two spreading
   rings; the sound is the existing "lightning" (no separate thunder sample) and FEEL extra "boom_tail". In loot boxes,
   the Mythical meter, the Armoury and the ARSENAL code. Test: godot --headless --path . --fixed-fps 60 --quit-after 900
   -s tools/test_thunderstrike.gd. Picture: tools/shot_thunderstrike.gd (docs/concepts/thunderstrike/). Mount and
   muzzle are PROVISIONAL until the designer pins them on docs/concepts/thunderstrike/thunderstrike_pin_sheet.png.
   Damage, rate (0.5 s), heat, jumps and reach are all guesses (doubled after the first playtest, 2026-12-17: was 6
   damage, 4 jumps, fall 0.8, reach 280). LIGHTNING (same day): special_fx kind "thunder" is a fat forked flickering bolt
   with a burst where it lands. When the shot ends (player_shot._stop) _thunder_strike draws one from the muzzle
   (origin, origin_lift) to where it ended, so the blast always reaches from cannon to robot; before, a robot right
   in front of the cannon was hit on the first tick, before the flying bolt was ever drawn (the "no lightning" bug).
   The flying bolt (speed 3000) keeps its tail back to the muzzle (THUNDER_TAIL); each chain jump shows THUNDER_STEP
   after the one before so the lightning is seen leaping through the crowd (the damage is instant).
   RIFTCLEAVER (Weapons.MELEE "riftcleaver", Mythical melee, look "rift_axe" = player._draw_rift_axe): heavy, wide
   swings; finisher "rift_pull" opens rift_rip.gd: a mini rift that drags robots in for PULL_TIME (not bosses or rooted
   ones), then slams shut (knock-down, damage, purple rift fire). In loot boxes (melee, so not on the Mythical meter).
   GLACIOR (mechs.gd "glacior", Mythical mech, LOOKS "glacior" with extra "crystals" in make_sprites.gd): 320 health,
   same price as Inferno, no code. Special BLIZZARD (player._blizzard): freezes every robot within BLIZZARD_RANGE and
   hurts it. FROZEN SET = Glacior with the Glacier Fang (player.glacior_set): damage x GLACIOR_SET_MULT, freezes 1.5x
   longer, takes 25% less damage, frost aura (player._draw_frost_set).
   SHIVERTAIL and VOLTWING: friendly Riftborn like Dreadferno ("creature"), painted by make_sprites._paint_ally on
   Dreadferno's skeleton (same frame size and head position, so player.mouth_offset fits). Each unlocks when its
   region's last stage is cleared (mechs.gd "rift_stage", Profile.ally_ready / ally_where): Shivertail GLACIER RIFT
   (index 15), Voltwing EYE OF THE STORM (index 21); then free with RECRUIT or its name as a code. Mechs "breath" picks
   the breath gun and "claw" the claw effect (player._claw_effect / _claw_feel: burn, freeze, shock).
   SHIVERTAIL: lean frost raptor, fast, double jump; FROST BREATH ("frost_breath" gun, "frostbreath" shots chill and
   sometimes freeze); frost claws freeze sometimes, finisher "frostslash"; special BLIZZARD DASH (player._update_ice_dash:
   races ahead, freezing and hurting robots in its lane and the next ones, can't be hurt meanwhile).
   VOLTWING: storm creature with wings; holding JUMP in the air GLIDES (fall capped at GLIDE_FALL, player._jump_held,
   touch_controls.is_held); LIGHTNING SPIT ("volt_breath" gun, "voltspit" shots chain to one more robot); thunder
   claws, finisher "voltslash" (chains 2); special THUNDER DIVE (springs up DIVE_LAUNCH, falls fast, can't be hurt;
   landing calls player._thunder_strike: DIVE_DAMAGE + knock-down in DIVE_REACH, lightning chains DIVE_CHAIN more).
   Check with `godot --headless --path . --fixed-fps 60 --quit-after 3000 -s tools/test_frost_riftborn.gd`.
   Not playtested: all damage, freeze times, dash and dive numbers are guesses.
   WALKING WHILE BREATHING (2026-12-11): the creature sheets also hold the five breath head angles with walking
   legs ("breath_walk", "breath_up1_walk"...: 8 frames each, make_sprites._creature_pose), so the legs keep stepping
   while a friendly Riftborn breathes on the move (player.sprite_pose picks the frame). The sheets are 74 frames, too
   wide for one strip, so they are laid out in rows: sprite_defs "cols" (25), Defs.frame_pos / sheet_size. Check with
   `godot --headless --path . --fixed-fps 60 --quit-after 2400 -s tools/test_creature_walk.gd`.
7h. DONE (2026-12-11, the designer's drawing): NUCLEAR CANNON (weapons.gd "nuke_cannon", Mythical gun, placeholder name),
   REDRAWN 2026-12-13 with PixelLab (concept B4, the designer picked it): art/gun_nuke_cannon.png via player.GUN_ART + _draw_nuke_art_fx (green pulse); concepts in tools/pixellab/nuclear_cannon_concepts. The old code-drawn _draw_nuke_gun stays as a fallback.
   look "nuke" (player._draw_nuke_gun: long dark brown body with a coppery sheen, green oval window at the back, red-rimmed
   core glowing green and yellow near the front, forked two-prong muzzle; NO hand grip, guns are shoulder mounted (user)).
   Fires once every 1.5 s (rate), low heat so it never overheats. Shot "nuke" (player_shot._draw_nuke) goes off on the
   first robot or prop it hits, or at the end of its flight: main.nuke (picture nuke_blast.gd: flash, shock rings,
   green mushroom cloud) does NUKE_DIRECT (120: the first boss WRECKER-01 has 60, 105 on hard, 120 in co-op, so one shot
   finishes it) to the one it hit and NUKE_SPLASH + knock-down within NUKE_RADIUS / NUKE_DEPTH (lanes close by too);
   never hurts a mech; kaiju armour still applies. In loot boxes, the Mythical meter and the Armoury like the other
   Mythicals. Check with `godot --headless --path . --fixed-fps 60 --quit-after 2400 -s tools/test_nuke_cannon.gd`.
   NUKE CORES (user approved 2026-12-12): ammo for super weapons only (GUNS "cores": true, Weapons.uses_cores; every other
   gun stays unlimited). Profile.data.cores (shared by both players): getting the gun brings CORE_START (30, Profile._new_gun),
   the Armoury sells CORE_PACK (10) for CORE_PRICE (100) gold (Profile.buy_cores, shown on the gun's Armoury page), each
   stage clear gives CORE_STAGE (5), a boss drops CORE_BOSS cores (pickup "core") CORE_BOSS_CHANCE of the time
   (main._add_core_drop). One core a shot (Profile.use_core in player.try_fire); with none it fires "nukelite": NUKE_WEAK_*
   (20 direct, 6 splash, smaller), never a dead gun. HUD shows "CORES x n" / "NO CORES".
   Not playtested: blast size, splash damage and the core numbers are guesses.
   NO HAND GRIPS (user, 2026-12-11): the designer draws guns with hand grips, but guns are shoulder mounted, so gun
   pictures (player._draw_*_gun and the menu icons in menu.gd) never get a grip. Melee weapons keep their handles.
7g. DONE (2026-12-11, the designer's drawing of Dreadferno "evolved"; the name DREADBLAZE and PYRAXIS are
   placeholders the designer may change). The EVOLUTION QUEST: a tough side quest played as Dreadferno only (1 player,
   no hard mode, no co-op), opened once Dreadferno is owned (Profile.quest_open; home button "EVOLUTION QUEST (n / 5)",
   a button in the Hangar, and the EVOLUTION CHAMBER pin "E" on the world map (user asked 2026-12-12; World.EVO_PIN /
   evo_state, next to the Lost Temple rift; locked until Dreadferno is owned, ENTER opens the quest screen and its BACK
   returns to the map, menu.evo_from_map). menu.show_evolution: 5 trial cards, a progress track, the next trial's tip, PLAY TRIAL n
   or GO ON FROM CHECKPOINT n / START OVER, and Dreadferno beside a dim "? ? ?" Dreadblaze. The trials are long stages
   Stages.STAGES[28..32] ("quest": true; Stages.QUEST_FIRST, QUEST_TRIALS, is_quest, trial_of; label "TRIAL n OF 5";
   not on the world map, no stars, next_stage never reaches them): ASHEN TRAIL, FROZEN GAUNTLET, STORM ASCENT,
   DROWNED DEPTHS, THE EVOLUTION CHAMBER, harder each time (hp/dmg 2.6 -> 3.8 / 1.8 -> 2.6), guardians are kaiju
   x QUEST_BOSS_HP; the chamber's guardian is the new kaiju PYRAXIS (boss.gd, kaiju.gd LOOKS "pyraxis"). SAVED
   CHECKPOINTS (unlike the session checkpoint): after fight zones QUEST_CHECKPOINTS (3 per trial) main._end_wave calls
   Profile.quest_save_checkpoint (data.evo_checkpoint, frontier trial only, furthest wave kept), so a knock-out or
   quitting the game goes on from there. A clear (main._show_trial_clear) gives QUEST_REWARD (a quarter on replays),
   sets data.evo_trials (Profile.quest_trial_cleared); the last one plays evolution_show.gd (Dreadferno charges up in a
   pillar of fire, flash, DREADBLAZE roars; tap / A skips) and adds "dreadblaze" to owned and selects it; Dreadferno is
   kept. DREADBLAZE (mechs.gd "dreadblaze", "evolved": true = never bought, the Hangar shows the quest instead; code
   gives a friendly message): 320 health, power 2.4, reach 2.3, sheet painted at 1.25x (Mechs "art" -> player.art_scale;
   sprite_defs "paint" = the canvas painted at Dreadferno's size, then make_sprites._blow_up enlarges it nearest-pixel):
   flaming crest of spikes, long low tail with a river of fire, bigger hand and toe flames. BLAZING BREATH ("blaze_breath",
   "blazefire" shots) and the BLAZE BEAM ("blaze_beam": longer (BLAZE_BEAM_LONGER), "blazebeam" shots, ends in a
   player._fire_wave ring). Check with `godot --headless --path . --fixed-fps 60 --quit-after 12000 -s
   tools/test_evolution.gd`. Not playtested: trial difficulty, rewards and Dreadblaze's numbers are guesses.
GRAPHICS UPGRADE 2 (user approved 2026-12-11: smoother animation, layered backgrounds, lighting; all generated in code).
   ANIMATION: mechs walk on 12 frames (walk and shoot_walk) and have 3 hit frames (jolt, rock back, settle: player.sprite_pose
   picks by hurt_timer); robots walk on 8 frames, 2 hit frames (enemy HURT by state_time), 3 fire frames (kick back, ease
   forward); bosses walk on 8; friendly Riftborn 3 hit frames (make_sprites _mech_pose / _robot_pose / _creature_pose,
   "hlean" = how far a hit frame leans). Sheets too wide for one 8192 px strip wrap into rows by themselves
   (sprite_defs.columns / frame_pos / sheet_size). The code-drawn Riftborn wobble like jelly when hit and bounce as they
   walk (riftborn._jiggle, JIGGLE_HIT / JIGGLE_STEP).
   BACKGROUNDS: two more baked layers far behind (haze_art.gd): "clouds" (one CLOUD_W tile repeated, drifting
   CLOUD_DRIFT a second on the wind; smoke in the Ember Isles, storm banks at the Skyport, mist in the Trench and the
   Hollow) and "haze" (the most distant hills, mesas, volcano cones, snowy peaks, a far skyline, scrolling at
   main.HAZE_SCROLL and washed out into the sky colour). They show above and between the far layer's buildings.
   LIGHTING: glow.gd "living lights" (glow.ambient_lights): lava, rift and sea vents, tesla coils, crystals, glow
   mushrooms, burning / rift-burnt / frozen robots, Riftborn goo and rifts, a kaiju's glow, the friendly Riftborn's
   flames; brighter in dark regions (Glow.REGION_BOOST); at most MAX_AMBIENT (MAX_AMBIENT_MOBILE on a tablet) a frame.
   Every prop is in group "props". SETTINGS > EXTRA EFFECTS (Audio.extra_effects, saved in settings.cfg as
   video/extra_effects, default ON) turns the clouds, the haze layer and the living lights off for a slow tablet (the
   layers change from the next stage). Check with `godot --headless --path . --fixed-fps 60 --quit-after 1200 -s
   tools/test_graphics.gd`. Not checked on the tablet yet: watch the PERF line for FPS with EXTRA EFFECTS on.
Design choices made overnight without the user (revisit if he disagrees): codes unlock
Common/Rare mechs by name, PHOENIX is the legendary code, Titans can't be coded; you keep
pickups when knocked out (and half the XP); each stage clear gives +1 loot box;
prices/levels in mechs.gd.

8. DONE (2026-12-09): Sound and music. All original and synthesized by tools/make_audio.gd
   (chiptune pulse/triangle/saw/noise; no outside assets): 82 effects in audio/sfx, 5 looping
   tunes in audio/music (menu, stage1-3 taking turns per stage, boss). Loop points are a WAV
   "smpl" chunk the importer reads; import uses QOA compression (Godot default). Regenerate with
   `godot --headless --path . --quit-after 600 -s tools/make_audio.gd` then `--import`.
   Check with `godot --headless --path . --quit-after 3000 -s tools/test_audio.gd`.

9. DONE (2026-12-09, asked for by the user): stages 7-12 beyond the city (stages.gd "biome"):
   7 MAPLE LANE (suburbs), 8 HAYFIELD FARM (country), 9 RUSTY BADLANDS (desert at sunset, the
   farm-to-desert step), 10 SCORCHED DUNES (desert, ruins), 11 JUNGLE RIVER, 12 LOST TEMPLE
   (jungle ruins, final boss). Backdrops: biome_art.gd (called by stage_layer.gd, baked like the
   city; theme colours in stages.gd, "day": true = daytime sky). Each stage has fixed
   interactive "specials" (stages.gd) plus a seeded random "mix". New props (prop.gd flags):
   trampoline / mushroom bounce the mech (player._stomp -> prop.bounce_on), sprinkler / trough
   water jets, geyser erupts on a cycle (rumble warning first), tumbleweed rolls and bowls robots
   over, cactus prickles robots, beehive -> bees.gd swarm that stings robots, palm drops coconuts
   (shell.gd kind "coconut") on robots, bbq / oildrum explode, gnome is lucky, shed / barn /
   shrine / totem are secret stashes; hazards only ever hurt robots, except the explosives.
   New robots (enemy.gd): hopper (leaps, LEAP state), sniper (red aiming beam), mortar (lobs
   shell.gd bombs onto a red ring, from any lane). Six bosses (boss.gd + BOSS_LOOKS extras):
   LAWN TYRANT, THRESHER, SAND STINGER, DUNE WARDEN, IRON APE, THE STONE IDOL; new attacks
   "rain" (bombs on red rings) and "burrow" (a mound chases you, shakes, erupts). Boss backup
   is the stage's "summon" kind. Stage select is 4 per row with the region name.
   Check with `godot --headless --path . --fixed-fps 60 --quit-after 60000 -s tools/test_stages.gd`
   (optional `-- 7 12` for a range; odd stages run in 2-player co-op). Not playtested yet.

   Stage clear exit (user, 2026-12-09): after the boss dies, main._on_boss_died waits for the
   loot to be picked up (2.5-6 s), sweeps up the rest, then sets player.auto_exit so the mech
   walks off screen right (controls hidden, 7 s cap) before the clear panel shows.

10. DONE (2026-12-10, user approved "make the game longer": hard mode, then star ratings and
   challenges, then an endless survival arena, each its own PR). HARD MODE (New Game+): opens
   once all 12 stages are cleared (Profile.hard_open); the NORMAL / HARD MODE button on the stage
   select (data.hard, saved) switches the whole grid to hard progress (data.hard_unlocked /
   hard_cleared, separate from the normal ones). On hard (main.hard, tuning at the end of
   stages.gd): robot health stage.hp * 1.5 + 0.8 and damage stage.dmg * 1.25 + 0.25 (hard_hp /
   hard_dmg), robots 15% faster with 20% shorter wind-ups (enemy.speed_mult / windup_mult),
   bosses 1.75x health and angry at 3/4 health (boss.angry_at), remixed fight zones
   (Stages.hard_waves: seeded extra robots from HARD_POOL, shuffled). Better loot: gold/iron
   x1.5, titanium chance x2, boss titanium x2, XP x1.5, double clear gold, 2 LUCKY loot boxes per
   hard clear (data.lucky_boxes, opened first, Weapons.roll_loot(LUCKY) doubles Rare and
   quadruples Legendary odds), +15 titanium the first time hard stage 12 is beaten. Co-op
   multipliers stack on top. Check with `godot --headless --path . --fixed-fps 60
   --quit-after 3000 -s tools/test_hard_mode.gd`. Not playtested yet.
11. DONE (2026-12-10, same request): STAR RATINGS AND CHALLENGES. Each stage gives 3 stars, kept
   per stage for normal and hard separately (data.stars / hard_stars: one bitmask per stage, 1 = clear,
   2 = no knock-outs (main.knocked_out, neither mech went down), 4 = the stage's challenge). A star
   once earned is kept for ever. Challenges: Stages.CHALLENGES ("props" break n things, "time" beat it
   under s seconds (x1.25 in co-op), "secret" find the stash, "health" finish with p% health);
   main.challenge_done / prop_broken (prop._break_apart calls it) / run_time; announced after the
   stage name, progress on the pause screen, "CHALLENGE DONE!" when met early. Star totals give
   Stages.STAR_REWARDS once each (data.star_rewards; Profile.claim_star_rewards on the clear screen):
   gold, lucky boxes, titanium, SPECTER ZERO at 20 and PHOENIX PRIME at 40 (gold if owned), the SECRET
   STAGE at 25 (data.secret_open). Secret stage = STAGES[12] (Stages.SECRET), CHROME CITADEL: every
   robot kind, boss "scrapking" THE SCRAP KING (golden Overlord sheet via BOSSES "tint", every attack).
   Stages.count() is still 12 (main stages, hard mode unlock); Stages.total() is 13. Stars drawn by
   star_row.gd (no star glyph in the font). Check with `godot --headless --path . --fixed-fps 60
   --quit-after 6000 -s tools/test_stars.gd`. Not playtested: the time limits are guesses.
12. DONE (2026-12-10, same request): SURVIVAL ARENA (home screen button, menu.show_survival pop-up
   with the high scores, START and 1/2 PLAYERS). Profile.survival (session flag) makes main.tscn run
   it instead of a stage, on a random unlocked street. One locked screen (main.SV_ARENA_LEFT), endless
   waves (main.survival_wave: 2 + n robots, new kinds join by wave SV_KINDS, robots +15% health and +7%
   damage per wave), a boss every 5th wave (SV_BOSSES in order, loops, health grows), supplies (repair
   kit per mech, energy cell) and a downed partner back between waves. Score: robots XP x 10 x wave,
   100 x wave per wave, 1000 per boss round; "WAVE n  SCORE s" under the HUD. Ends when every mech is
   down: all XP kept, top 5 saved per save slot for 1 and 2 players (data.survival_1p / survival_2p,
   Profile.add_survival_score). No stars or hard mode in the arena. Check with `godot --headless --path .
   --fixed-fps 60 --quit-after 9000 -s tools/test_survival.gd`. Not playtested yet.
13. THE RIFT WAR (agreed with the user 2026-12-10; plan doc "Mech Brawler: The Rift War"): a story, a world
   map, then 15 new stages. Story: invaders from another dimension, the HOLLOW DEEP, open rifts; their rift
   energy is what turned the robots rogue (red eyes). The player is a rookie Titan Guard pilot; COMMANDER VEGA
   briefs, BOLT the helper drone jokes. Act 1 Home Front = the 12 existing stages (the Lost Temple sits on the
   first rift); Act 2 The Rift Opens = FROSTBITE HARBOUR, EMBER ISLES, STORMREACH SKYPORT; Act 3 Into the Hollow
   Deep = ABYSSAL TRENCH, THE HOLLOW DEEP (final boss the RIFT MOTHER). 3 stages per new region. Riftborn
   enemies: flyers (shot by aiming up, shadow in their lane), organic ground creatures, giant kaiju bosses with
   glowing weak spots and phases, based on the designer's kaiju drawings (spiky back, big toothed jaws, clawed
   arms, long curled tail; reference: dark body with glowing blue spines). The user asked (2026-12-10) for the
   new stages to be about DOUBLE the length of Act 1 stages with a MINI-BOSS halfway. Kid-friendly: Riftborn
   burst into glowing goo and sparkles, no gore. Build order, one PR each: 1 world map + story scenes,
   2 flying enemies, 3 organic enemies + mid-fight rifts, 4 Frostbite Harbour + first kaiju, then one region
   per PR. Names (invaders, kaiju, regions, Vega, Bolt) are placeholders the designer may rename.
   New stages go AFTER the secret stage in Stages.STAGES (index 13 on) so saved stars/clears keep their place.
   STEP 1 DONE (2026-12-10): the PLAY screen is the WORLD MAP (world_map.gd, data + story text in world.gd):
   regions with round stage pins (tap = pick, tap again or PLAY = play; with a controller the highlight picks
   and A plays), drag / mouse wheel pans, an info bar with the challenge and stars, the secret stage pin north
   of the city, Acts 2-3 drawn dark with "?" pins (COMING SOON). story.gd shows comic-style scenes once per
   save (data.story_seen): "intro" on the first map visit, "rift_opens" once stage 12 is cleared; STORY
   replays them. Check with `godot --headless --path . --fixed-fps 60 --quit-after 900 -s tools/test_world_map.gd`.
   STEP 2 DONE (2026-12-10): flying Riftborn (riftborn.gd extends enemy.gd; main._spawn_enemy picks it for
   Riftborn.RIFT_KINDS). SKITTERWING (bat-winged, screeches then swoops along its lane) and SPITBLOAT (floating
   acid sac, drops shell.gd kind "acid" globs on a green ring). Drawn in code (DRAW_SCALE), burst into goo.
   Flyers hover at `height`: shots hit only between hit_bottom() and hit_top() (player_shot.gd), fists only
   below SWOOP_REACH, explosions only below 160. First seen in the LOST TEMPLE's waves and in the survival
   arena (SV_KINDS waves 5 and 8). Check with `godot --headless --path . --fixed-fps 60 --quit-after 3000
   -s tools/test_flyers.gd`. Not playtested: swoop speed, heights and health are guesses.
   STEP 3 DONE (2026-12-10): organic Riftborn on the ground (riftborn.gd, drawn in code): CRAWLER (small pack
   critter, pounces and bites), SHELLBACK (armoured beetle: shots off its FRONT bounce off, punch it or shoot it
   from behind; charges along its lane, then is dizzy), RIFTBRUTE (big brute with blue spines: slams up close,
   throws a rock, shell.gd kind "rock", at a mech far away). ROOTED ones (Riftborn.is_rooted; main._spawn_enemy
   puts them inside the locked screen; never moved or knocked down): TENDRILPOD (lashes up close, spits acid from
   anywhere on screen), BROODEGG (hatches a crawler every HATCH_TIME while fewer than BROOD_MAX of its crawlers
   live) and the mid-fight RIFT (lets RIFT_LOAD Riftborn through, one every RIFT_TIME, then closes by itself
   with no loot; smash it first). Nothing hatches while BUSY enemies are about. In the LOST TEMPLE (crawlers in
   fight 1, a rift in fight 3) and the survival arena (SV_KINDS waves 9-14); the rest arrive with Frostbite
   Harbour. Check with `godot --headless --path . --fixed-fps 60 --quit-after 3000 -s tools/test_organic.gd`.
   Not playtested: health, speeds and timings are guesses.
   STEP 4 DONE (2026-12-10): FROSTBITE HARBOUR, stages 13-15 on the map (Stages.STAGES indices 13, 14, 15:
   FROSTBITE DOCKS, ICEBREAKER BAY, GLACIER RIFT). LONG stages ("long": true): Stages.width() 8000 (Cfg.stage_width
   is now a static var that main.gd sets before building; main.layer_rect() sizes the baked layers, the widest stays
   under the tablet's 8192 px texture limit), 6 fight zones at LONG_WAVE_X and a MINI-BOSS zone at MINI_X
   (Stages.wave_plan inserts {"mini": id}; main._start_mini / _on_mini_died, MINI_HP of the boss's health, its own
   loot, then "MINI-BOSS DOWN!  GO >>"); boss at Stages.boss_x(). main._make_boss builds every boss. New biome
   "frost" (frost_art.gd: ice mountains, frozen sea, harbour cranes and ships, warehouses, snowy quay, icicles;
   theme "snow" = rain.gd snow mode, "rift" = the rift on the ice), new props iceblock, snowman (lucky) and
   container (secret stash). Bosses (boss.gd BOSSES, iced-over robot sheets via "tint"): FROST HOUND, ICEBREAKER,
   FROST WARDEN, GLACIER APE, and the first KAIJU, GLACIMAW (kaiju.gd extends boss.gd, "kaiju": true, drawn in code
   from the designer's drawings via story.gd's picture): ARMOUR (a third of the damage) except on the WEAK SPOT,
   the glowing core in its belly that opens while it breathes and when it is worn out after breath / stomp;
   attacks breath (ice beam along a lane), claw, stomp (quake + shell.gd "ice" icicles), tail (all lanes, jump),
   summon; phase 2 below 2/3 health (roars, can summon), phase 3 = angry below 1/3. Unlocking skips the secret
   stage (Profile.unlock_after, Stages.next_stage); old saves that beat stage 12 open stage 13 when loaded.
   Stage numbers on screen: Stages.number() / label() (the secret stage has no number). Check with `godot
   --headless --path . --fixed-fps 60 --quit-after 15000 -s tools/test_frostbite.gd`. Not playtested: the kaiju's
   health, armour and attack timings, and how long the long stages feel, are guesses.
   STEP 5 DONE (2026-12-10): EMBER ISLES, stages 16-18 on the map (Stages.STAGES indices 16, 17, 18: ASHFALL SHORE,
   MAGMA FALLS, THE CALDERA), long stages like Frostbite. New biome "ember" (ember_art.gd: smoking volcanoes over a dark
   sea, basalt columns and lava falls, burnt palms, a research station, a black cliff with glowing cracks and lava pools,
   a cooled-lava floor with glowing seams); theme "ash" = rain.gd ash mode (grey flakes plus orange embers), "rift" =
   the rift in the biggest crater. New props: lavavent (a geyser of fire, "lava": launches a mech unhurt and burns robots,
   prop._burn_robots), basalt (solid, breakable), tiki (lucky), hut (secret stash). Bosses (iron sheets glowing hot via
   "tint"): CINDER HOUND, SLAG CRUSHER, MAGMA WARDEN, EMBER APE, and the second kaiju SCORCHBACK (kaiju.gd LOOKS: same body
   as Glacimaw, bigger, molten spines dripping lava, fire breath, stomp drops shell.gd "magma" bombs; new attack "erupt":
   its back bursts and lava bombs rain on orange rings over the arena, then it is worn out = weak spot open). Story scene
   "ember" (world.gd) shows once Glacier Rift (index 15) is cleared. Check with `godot --headless --path . --fixed-fps 60
   --quit-after 16000 -s tools/test_ember.gd`. Not playtested: health, timings and difficulty are guesses.
   STEP 6 DONE (2026-12-10): STORMREACH SKYPORT, stages 19-21 on the map (Stages.STAGES indices 19, 20, 21: SKYPORT
   DOCKS, THE STORMFRONT, EYE OF THE STORM), long stages, lots of flyers. New biome "sky" (sky_art.gd: storm clouds with
   lightning, far airships, moored airships and mooring towers, hangars and a back rail with signal lamps above rolling
   cloud, a riveted metal landing deck with stripes, hatches and puddles; ropes and girders at the top, cloud puffs at
   the bottom); theme "rain" plus "storm" = rain.gd lightning flashes with thunder, "rift" = the rift in the eye of the
   storm. New props: windvent (an air geyser, "wind": launches mechs, knocks robots down), tesla (tough, solid: zaps every
   robot within TESLA_RANGE every TESLA_TIME, any lane, prop._update_tesla), cargo (solid, breakable), windsock (lucky),
   lifeboat (secret stash). Bosses (storm-charged tints): GALE HOUND, THUNDER CRUSHER, SKY WARDEN, STORM APE, and the
   third kaiju STORMWING (kaiju.gd LOOKS "stormwing": storm wings (kaiju._draw_wing), lightning breath, stomp and
   eruption call down shell.gd "zap" lightning strikes; it flies up (hover, drawing only) before its eruption).
   Story scene "storm" shows once The Caldera (index 18) is cleared. Check with `godot --headless --path .
   --fixed-fps 60 --quit-after 16000 -s tools/test_storm.gd`. Not playtested.
   STEP 7 DONE (2026-12-10): THE ABYSSAL TRENCH (Act 3), stages 22-24 on the map (Stages.STAGES indices 22, 23, 24:
   SUNKEN STATION, KELP CANYON, THE ABYSS), long stages. New biome "deep" (deep_art.gd: dark water with light shafts,
   trench walls, glowing jellyfish, the great rift glowing below; sunken ships, station domes, coral and kelp; the
   station's back wall with portholes, pipes and warning lamps, a metal grille walkway with sand, shells and starfish;
   kelp hanging at the top, coral at the bottom); theme "bubbles" = rain.gd rising bubbles. New props: seavent (a geyser
   of bubbles, "bubble"), anemone (stings robots, "prickly"), coral (solid, breakable), clam (lucky), minisub (secret
   stash). Bosses (sea-green tints): TRENCH HOUND, PRESSURE CRUSHER, ABYSS WARDEN, REEF APE, and the fourth kaiju TIDEFANG
   (kaiju.gd LOOKS "tidefang": a glowing lure on a stalk over its jaws ("lure"), sonic breath, stomp and eruption bring
   down shell.gd "rock"s). Story scene "trench" (Act 3 begins) shows once Eye of the Storm (index 21) is cleared. Check
   with `godot --headless --path . --fixed-fps 60 --quit-after 16000 -s tools/test_trench.gd`. Not playtested.
   STEP 8 DONE (2026-12-10): THE HOLLOW DEEP, the finale, stages 25-27 on the map (Stages.STAGES indices 25, 26, 27:
   THE RIFT GATE, CRYSTAL HIVE, HEART OF THE HOLLOW), long stages. New biome "hollow" (hollow_art.gd: a purple void with
   stars, floating rock islands, a rift-moon (theme "rift": the Rift Mother's great eye); crystal clusters and twisted hive
   towers; a living hive wall with glowing veins and egg pods, a dark rock floor with glowing cracks and crystal shards;
   tendrils at the top, spore plants at the bottom); theme "spores" = rain.gd ash mode in purple and green. New props:
   riftvent (a geyser of rift light, "riftgas"), glowcap (a bouncy mushroom), crystal (solid, breakable), pod (lucky),
   cocoon (secret stash). Bosses (purple rift tints): VOID HOUND, HIVE CRUSHER, VOID WARDEN, HOLLOW APE, and the final
   boss THE RIFT MOTHER (kaiju.gd LOOKS "riftmother": biggest, a crown of rift crystals ("crown"), three more eyes
   ("eyes"), wings, purple breath; "fall" is a list, so ice, magma, lightning and rocks all fall). Story scenes "hollow"
   (once The Abyss, index 24, is cleared) and "ending" (once the Rift Mother, index 27, is beaten; story.gd art "hollow"
   and "victory"). Check with `godot --headless --path . --fixed-fps 60 --quit-after 16000 -s tools/test_hollow.gd`.
   Not playtested. The Rift War's 15 new stages are all built.
   HALFWAY CHECKPOINT (user asked 2026-12-10): beating a long stage's mini-boss sets Profile.checkpoint (session only,
   not saved: stage, hard, next wave, x, run_time, props broken, secret found; main._end_wave). A knock-out after it
   offers TRY FROM CHECKPOINT (main._go_stage(index, true) sets Profile.use_checkpoint) next to RESTART STAGE;
   main._resume_checkpoint starts just past the mini-boss. Any other start forgets it. The no-knock-out star is
   already lost then. Check with `godot --headless --path . --fixed-fps 60 --quit-after 3000 -s tools/test_checkpoint.gd`.
   FRIENDLY RIFTBORN (the designer's idea, 2026-12-10): some Riftborn side with the Titan Guard and can be played
   like a mech (1P and both sides of 2P). The first is DREADFERNO (mechs.gd "dreadferno", tier "Riftborn", the
   designer's drawing): a hunched two-legged kaiju with a mane of red/yellow fire down its back, a flame over its red
   eye, toothed jaws, VERY long arms with flaming claws, flaming toes and a tail that curls up. Sheet mech_dreadferno
   (make_sprites.gd _dread_frame / _paint_dread; CREATURE_ANIMS in sprite_defs.gd, no gun poses, "breath" = jaws
   open; the fire is painted into `post` after shading so it stays bright and unoutlined, like the scribbled fire on
   the drawing). Mechs flags: "creature" (player.creature: no guns or melee weapons), "reach" (claw reach x a mech's
   fists, 2.0), "rift" (locked until Profile.rift_found(): THE LOST TEMPLE, index 11, cleared; then free with
   RECRUIT in the Hangar, or the code DREADFERNO), "view" (smaller in the menus). Claws: the normal 3-hit combo at
   twice the reach, power 1.7, every hit burns (Player.CLAW_BURN), the 3rd throws a "fireslash" (player._claw_feel).
   FIRE = its fire breath, gun "dread_breath" (weapons.gd, never in loot boxes; shot "dreadfire" from player.MOUTH,
   aims like a gun, overheats). SPECIAL "dread_beam": the spine lights up tail to head (BEAM_CHARGE), then the DREAD
   BEAM roars for BEAM_TIME ("dreadbeam" shots: long, wide = the next lanes too, burns); it stands still and can't be
   hurt meanwhile (player.beaming()). Live flames over the sprite: player._draw_creature_fire. The Rift Opens story
   ends with Bolt introducing it. Check with `godot --headless --path . --fixed-fps 60 --quit-after 2400 -s
   tools/test_dreadferno.gd`. Not playtested: health 220, reach and beam damage are guesses.
   WEAPONS AND AIMING PASS (user asked 2026-12-10): street weapons removed (see Economy); full 360 degree aim
   (player._physics_process, AIM_SNAP); Dreadferno's head turns to its breath: 5 breath poses in the sheet
   (sprite_defs BREATH_PITCH, make_sprites _dread_head pitch), player.breath_pose() / mouth_offset(); the Dread Beam
   stays level. Heat: COOL_RATE 55 (was 40), an overheated gun cools OVERHEAT_COOL x faster (about 1.5 s, was 2.5 s);
   every gun's heat retuned so it fires about 2.5x as long before overheating. Guns drawn bigger by rarity
   (player.GUN_SCALE x size; Mythical 1.55 plus a pink aura, sparkles, embers and street light,
   _draw_mythic_aura) and mounted lower and further back on the shoulder (GUN_MOUNTS pivot, LOOK_BARREL per gun
   picture, LOOK_LIFT for the biggest). Melee aim assist: a swing picks the nearest robot ahead within
   MELEE_ASSIST_LANE lanes (player._pick_melee_target), steps across to its lane while winding up (MELEE_SLIDE) and
   tilts a melee weapon towards it (melee_tilt). tools/shot_guns.gd saves a gun gallery screenshot. Check with
   `godot --headless --path . --fixed-fps 60 --quit-after 3000 -s tools/test_weapon_pass.gd`. Not playtested.
   KILL EFFECTS AND RIFTBORN SOUNDS (user asked 2026-12-10): a robot or Riftborn finished by a Legendary or Mythical
   weapon goes out in that weapon's style (kill_fx.gd STYLE: melt = Inferno guns and Blade, nova = Inferno Rack,
   zap = Storm Coil, rail = Rail Gun, chain = Rocket Pod / Swarm, launch = Wrecking Ball, crush = Quake Hammer, glow =
   any other Legendary/Mythical in its own colour; at most MAX_AT_ONCE at once). enemy.last_weapon remembers what hit
   it last (player_shot.gun via _gun_of, player._do_hit / _mark for melee, main.explode's weapon); enemy._finish_motion
   throws or flattens the body; KillFx.debris_look chars or tints the parts. The Riftborn sound like creatures, not
   robots: "squish" when hit (enemy._hit_sound / boss._hit_sound, overridden in riftborn.gd and kaiju.gd), wet
   "squelch" footsteps (riftborn._footstep), "splat" + "gloop" when they burst, heavy "kaiju_step" footfalls for kaiju
   (kaiju._walk_to) and Dreadferno, whose hits growl ("creature_hurt"). Check with `godot --headless --path .
   --fixed-fps 60 --quit-after 2400 -s tools/test_kill_fx.gd`. Not playtested.


### Riftborn Dreadferno (PixelLab, 2026-12-13, branch riftborn-dreadferno-concept)
Dreadferno's sheet (art/mech_dreadferno.png) is now PixelLab art from the designer-approved Riftborn concept A
(tools/pixellab/dreadferno/, flipped to face right), packed by tools/pack_pixellab.gd (PACKS "mech_dreadferno", frames in
tools/pixellab/mech_dreadferno/). Frame 192x168, feet at x 100. The claw strikes are PixelLab in-betweens (v3 with a start and an end pose) in tools/pixellab/mech_dreadferno/tween_lunge, tween_down, tween_up: 5-6 frames each (PIXELLAB_CREATURE_ANIMS). sprite_defs "strike" = the frame each strike lands on (player.sprite_pose plays the wind-up frames before move.hit_at and the rest after), "swing" 1.35 slows its combo so the arm reads (player.combo_move). player._draw_claw_slash sweeps a fiery crescent through the claws from the hit on. sprite_defs "mouth" (game units from the feet) is where the
jaws are: the head does not turn, so all five breath poses reuse one roar frame and the walking breath poses reuse the walk
(player.mouth_offset). The painted spine flames are skipped for it (they are in the picture); player._draw_jaw_glow keeps the
jaw glow. Shivertail, Voltwing and Dreadblaze are still painted on the old skeleton. Concept B (crystal hunch) is the planned
Dreadblaze. Check with tools/test_dreadferno.gd and tools/shot_dreadferno.gd (needs a display).

Update (2026-12-13, user playtest): a creature plants its feet while it claws (player._physics_process speed_scale 0
when `creature` and attacking; a mech still creeps forward at 0.25). Breath head angles: tools/pixellab/mech_dreadferno/heads
holds the roar frame (frame_000) and four PixelLab edits of it with the head turned (down, up 25, up 50, up 75 degrees;
edit_image_pro_flash, palette correction on), packed as breath_down / breath / breath_up1..3. pack_pixellab._breath_heads
pastes each angle's head and neck (HEAD_BOX) onto the 8 walk frames, moved by the bob of the walk's own head (a head patch tracked through the walk; matching the shoulder was noisy and made the head and fire jump, fixed 2026-12-13),
for breath_*_walk, and saves the open jaws for every breath frame to art/mech_dreadferno_mouth.json (game units from the
feet, y up). player._pixellab_mouth reads it, so the flame stays in the mouth as the head bobs and turns.
Check with tools/shot_dreadferno.gd (the _wb / _wbu / _wbup pictures are walking breath, level and aimed up).
Beam concepts (Rift lance / Twin helix / Inferno cannon) are in tools/pixellab/dreadferno/beamA..C.png, awaiting a pick.
Dread Beam look for the PixelLab Dreadferno: the RIFT LANCE (user picked concept A, 2026-12-13). player._update_beam fires
"riftlance" shots (same stats as "dreadbeam") when the sheet has "mouth"; player_shot._draw_riftlance draws the white-hot
core in a red/orange flame sheath with flame licks and purple rift lightning on both sides, plus the energy ball at the
mouth on the newest pulse. player._draw_rift_ball: through the charge the ball swells from a spark while purple sparks
spiral in, then bursts (flash rings) into the beam. Dreadblaze keeps "blazebeam". Pictures: tools/shot_dreadferno.gd _beamNNN.
A flame tongue fixed in the open jaws along the aim (player._draw_jaw_glow) hides where the breath pulses start.
The straight-up head (heads/frame_004) has its neck shortened by 12 px (user, 2026-12-13); a PixelLab creature aims its breath no lower than player.BREATH_LOW (60 degrees) below level, so straight down breathes down-forward with the breath_down head.
Breath anchoring fix (user, 2026-12-13): the fire comes from between the open jaws, picked by eye per head picture
(pack_pixellab.MOUTH_PX). A PixelLab creature's shots start right at the jaws (no muzzle push or 36-unit pull-back), and a
creature's breath pulses are carried along with it (player_shot.carried) so on the move they no longer trail back into its neck.
The Rift Lance starts right between the jaws too (no 30-unit pull-back for a PixelLab sheet), and its energy ball is a little smaller so the jaws show round it.

## Riftborn redesign: PixelLab crawler (2026-12-13)
- Riftborn machines get their own design language (organic, alien, glowing rift purple, no cockpits or rivets), the opposite of the Earth mechs. The basic crawler is the pilot (concept option 2, a many-legged plum-plated scuttler with cyan joints).
- Raw PixelLab frames: tools/pixellab/riftborn_crawler/ (concept.png, walk 0-8, pounce 0-8, hurt 0-4, 96x96). Game copies: art/riftborn_crawler/<anim>_<n>.png, loaded once by riftborn.gd `_crawler_frames()` and drawn by `_draw_crawler_art` (feet at CRAWLER_FEET, CRAWLER_SCALE 1.35). The old code-drawn crawler stays as a fallback if the pictures are missing.
- Walk uses frames 1-8 by walk_phase, windup the first 3 pounce frames, the leap pounce 3-8 by air time, hurt/down/dead the hurt frames. Check with godot --headless --path . --fixed-fps 60 --quit-after 600 -s tools/test_riftborn_crawler.gd. Not playtested or tried on the tablet.

## Riftborn redesign: the Earth robots of stages 1-6 (2026-12-13)
- The grunt (sheet "scrapper"), shooter ("gunner") and heavy ("bruiser") are now Riftborn-built machines, drawn with PixelLab from the concepts the designer picked (docs/concepts/earth_enemies on the branch riftborn-earth-enemy-concepts: grunt = mechanical option 2, a skull-headed bone-and-steel stalker; shooter = a four-legged barrel-cannon walker; heavy = mechanical option 1, a hulking violet brute with a crystal spine). Alien and organic-hybrid, purple rift glow, no cockpits.
- Raw frames: tools/pixellab/riftborn_grunt|shooter|heavy/<anim>/frame_NNN.png (+ concept.png). `tools/pack_riftborn_enemies.gd` picks frames, strips PixelLab's ground shadow, recolours (heavy's green eye to purple, shooter's yellow toe caps to steel), lines them up on the feet and writes art/scrapper.png, gunner.png, bruiser.png with the same animation lists as before, so enemy.gd's states are unchanged. Run it, then `godot --headless --path . --import`. Heavy: PixelLab's "windup" take is the fist thrust and its "strike" take the raised fists, so the packer swaps them.
- New sheet key `"unit"` in sprite_defs.gd = game units per sprite pixel (default 2). These pictures are bigger than the old ones, so they are drawn at 1.4 / 1.35 / 1.3 (Sprites.draw, the break-apart chunks in enemy._explode and debris.unit use it). `"pixellab": true` makes make_sprites.gd leave the sheets alone.
- The hopper, sniper and mortar (stages 7+) still use the old code-drawn sheets. Check with `godot --path . --rendering-driver opengl3 --quit-after 600 -s tools/shot_earth_enemies.gd -- <folder>` (screenshots) and `godot --headless --path . --fixed-fps 60 --quit-after 40000 -s tools/test_stages.gd -- 1 8`. Not playtested or tried on the tablet.

## Riftborn redesign: the rooted creatures (2026-12-14)
- TENDRILPOD (flytrap head), BROODEGG (cracked egg on tentacle roots) and RIFT (ring portal) are PixelLab pictures, picked by the designer from concept sheets in docs/concepts/riftborn_creatures/ (tendrilpod 2, broodegg 1, rift 3). Raw frames: tools/pixellab/riftborn_<kind>/<take>/frame_NNN.png (frame 0 of a take is the concept itself), made with animate_image_pixminimax (1 generation per take). `tools/pack_riftborn_creatures.gd` crops each kind to one box and writes art/tendrilpod.png, broodegg.png, rift.png (sprite_defs.gd, "unit" sets the size).
- riftborn.gd SPRITE_KINDS draws them with Sprites.draw (texture loaded in _ready, not in _draw). Tendrilpod: idle, lash (windup frames 0-4, the whip 5-8), spit (windup 0-3, spit 4-8), hurt. Broodegg: idle (faster and pinker as the next crawler gets ready) and hurt; no separate hatch animation (the PixelLab call for it was not run). Rift: idle swirl; its opening/closing is the code scale-in/shrink (shrink in _draw) and hit flash is the tint. Health bar heights ("bar") were raised to match the new sizes. Attack timings, rooting and hatching code are unchanged.
- Third batch: RIFTBRUTE (hunched armoured brute, designer pick: edit B of the hunch round; walk, rear-up windup, ground slam, rock throw, hurt; size via sprite_defs "unit" 1.8, health bar raised to 220). Slam, rock and target ring logic unchanged.
- Second batch (same pipeline, own PR): SKITTERWING (bat wings + skull, variation B; idle flap, screech = the warning, swoop, hurt), SPITBLOAT (spiky acid ball; idle, windup swell, spit, hurt) and SHELLBACK (spiked horned armadillo; walk, windup = head lowering, charge, hurt). The two flyers are centred on their body point in _draw (a flyer's origin is its middle); swoop, spit and shell logic is unchanged.
- Check with `godot --path . --rendering-driver opengl3 --quit-after 700 -s tools/shot_riftborn_creatures.gd -- C:/temp/rb` (six poses) and tools/test_organic.gd. Not tablet-tested.

## Leviathan redesign: PixelLab, drawn at Titan size (2026-12-13)
- Concept A (shoulder cannon over the antenna, the dome visible behind it), redrawn natively on a bigger canvas
  instead of scaling a Rustback-size sprite: sheet mech_leviathan 200x200, ox 68 (sprite_defs). Sources in
  tools/pixellab/leviathan (concepts, big/ redraw, big/poses, big/inpaint) and tools/pixellab/mech_leviathan
  (idle/walk/jump/hurt from a v3 animation, poses/ for every strike). tools/pixellab/leviathan/prep_frames.ps1
  builds those folders and marks.json.
- Strike poses are single edits of the redraw; the ones whose arm slipped behind the body were inpainted (only
  the arm area regenerated) so the weapon arm always comes from the front shoulder.
- The fist socket of every frame comes from marks.json (a magenta cuff marker and a green forearm marker painted
  on the source, found per frame, then painted out); pack_pixellab._src_marks uses it instead of guessing.
- "prescaled": 1.3: the pixels already have Titan size, so player._attach_k() does not scale the gun pivot and
  weapon sockets again (weapon and gun pictures are still drawn at `size`). No "waist": strikes while walking are
  drawn whole. "gun_pivot" sits where the antenna is (the cannon hides it).
- Trap: pack_pixellab._copy_guns copies tools/pixellab/melee/*.png over art/melee_*.png, so those sources must
  stay the shipped pictures (two were older drawings until this change).
- Check in game: tools/shot_mech.gd and tools/shot_melee.gd with mech=leviathan. Not playtested on the tablet.

## Riftborn redesign: the robots of stages 7-12 (2026-12-13)
- The hopper (sheet "hopper"), sniper ("sniper") and mortar ("mortar") are Riftborn machines too, drawn with PixelLab from the picked concepts (docs/concepts/earth_enemies/picked on the branch riftborn-hopper-sniper-mortar-concepts): hopper = a round bone-white shell with one big purple eye, a coiled violet tail and spidery hands; sniper = a three-legged walking sentry with a long barrel and a big purple scope eye; mortar = a violet and white spider-walker carrying an angled scope cannon.
- Same pipeline as the grunt, shooter and heavy (see the section above): raw frames in tools/pixellab/riftborn_hopper|sniper|mortar/, `tools/pack_riftborn_enemies.gd` packs them, "unit" 1.3 / 1.4 / 1.4 in sprite_defs.gd. The hopper's leap uses its "strike" frames (the stretched-out leap pictures), its crouch the "windup" one. A few PixelLab frames are skipped on purpose (a flat pink blob in the sniper's fire take, scribbles in some hurt takes).
- Check with `godot --headless --path . --fixed-fps 60 --quit-after 40000 -s tools/test_stages.gd -- 7 9` and the screenshots `tools/shot_earth_enemies.gd -- <folder> hopper,sniper,mortar`. Not playtested or tried on the tablet.

## PvP arena: mech vs mech (2026-12-13, branch add-pvp-arena)
- PVP VARIETY (user, 2026-12-19): PVP RULES pop-up (menu.show_pvp_rules; button on the PVP ARENA pop-up and in PVP OPTIONS), saved in data.pvp_opts (Profile.PVP_MODES / PVP_DMG / PVP_TWISTS; main reads them in _start_pvp).
  DAMAGE 100 / 75 / 50 / 25 %: what the mechs do to EACH OTHER (guns, fists, melee, specials; Player.pvp_hit x main.pvp_dmg, at least 1), for longer fights. Hazards and robots are not scaled; the end stats count the damage really done.
  TWIST (main.pvp_twist, put on in _pvp_apply_twist at the start of every round): LOW GRAVITY (Player.gravity_scale = PVP_LOWGRAV 0.45), TURBO (speed x PVP_TURBO_SPEED 1.4, special meter x PVP_TURBO_ENERGY 2), MOB FRENZY, or RANDOM (a different one of the three every round, named on the round banner).
  MOB FRENZY (the parent's idea: "mobs of enemies run on screen and it's a free for all"): from PVP_MOB_FIRST (3 s) a mob of PVP_MOB_SIZE (4) robots (PVP_MOB_KINDS: grunt, shooter, hopper, heavy) runs in from one side every PVP_MOB_GAP (8 s), at most PVP_MOB_MAX (8) in the arena; ordinary enemy.gd robots, so they attack the nearest mech and both mechs can smash them. A robot can knock a mech out (the other player takes the round). Who smashed it: Cfg.foes(by) notes the attacking mech in Cfg.last_attacker, enemy.take_hit / take_shot keep it as last_by, main._on_enemy_died adds pvp_stats[pid].kills; the end screen shows ROBOTS SMASHED a - b. Robots drop nothing (main.drop_items returns in PvP) and leave when the round ends (_pvp_clear_robots).
  MODE "zones" = ZONE CONTROL (scripts/pvp_zone.gd, group "pvp_zones"): a glowing ring on the floor (PVP_ZONE_RADIUS 165 x 80). A mech in it ALONE scores PVP_ZONE_RATE (5) points a second, both inside = fought over, nobody scores; it takes PVP_ZONE_ARRIVE (1.5 s) to come up, stays PVP_ZONE_TIME (12 s, pips under it count down, it blinks for the last 2 s), then moves at least PVP_ZONE_APART (600) to open floor (main.pvp_zone_spot: not on cover or a geyser). First to PVP_ZONE_TARGET (100) takes the round; time up = more points. A knock-out does not end the round: the mech is back after PVP_ZONE_RESPAWN (3 s) and the other side gets PVP_ZONE_KO_POINTS (10). The ring is tinted yellow / blue for who holds it, flashing red when fought over.
  CRYSTAL LIGHTNING (scripts/pvp_lightning.gd, group "pvp_strikes"; always on in the crystal arena): every PVP_STORM_GAP (2.5 to 4.5 s) a strike, half of them (PVP_STORM_AIMED) aimed where a mech stands; PVP_BOLT_WARN (1.4 s) of crackling ring on the floor, then the bolt (special_fx "thunder" with a violet `glow`) does PVP_BOLT_DAMAGE (22) once to mechs in the ring (PVP_BOLT_RADIUS 74 x 40) as a hazard hit (no stats), breaks robots in it, and leaves a scorch mark. Tests switch it off with Main.pvp_storm_off.
  FROST ARENA (Profile.PVP_ARENAS "frost"; the parent's picks from docs/concepts/pvp_arenas/sheet_C_frost.png: C2 backdrop, F3 floor, C7 ice pillar, C8 snow rocks, C10 slippery ice; packed by tools/pack_pvp_arena.gd like the other open arenas). Cover: pvp_fr_pillar (tall, 45 health) and pvp_fr_rocks (60), normal damage stages without rebar (NO_REBAR), drawn at 2.6. SLIPPERY ICE (scripts/pvp_ice.gd, group "pvp_ice", footprint 150 x 78): PVP_ICE_COUNT (5) patches in a new fair layout every battle (main.pvp_ice_layout: one near the middle, pairs mirrored through it, clear of cover and start spots; tests pin Main.pvp_ice_fixed). A mech on the ground on a patch slides (Player.on_ice: its speed only makes up ICE_GRIP 1.8 of the difference to the stick a second, so it is slow to start, slow to stop and turns wide); jumping over is safe; robots do not slide. BLIZZARD (scripts/pvp_blizzard.gd, one node over the fight): light snow always; every PVP_GUST_CALM (8 s) a gust: PVP_GUST_WARN (1.5 s) banner and arrows, then PVP_GUST_TIME (3.5 s) of wind pushing both mechs PVP_GUST_PUSH (120 units a second, x PVP_GUST_ICE 2 on ice; Player.push, set in main._update_pvp_frost), left or right at random. FLOOR REDONE (user, 2026-12-19): the first floor (C11) was blocky, and its cracks were raised ridges with shadows, so mechs seemed to float. The floor is now F3 (C_floor7.png, 512x256, flat ice with fracture lines inside it; enlarged 2x by pack_pvp_arena.gd _upscale2 to the same 2048x512). A blur-and-snap smoothing was tried and rejected ("just looks blurry"). The ice patches are flattened by the packer (_flat_ice: the slab's dark side wall and outline are removed, the top face is slightly see-through with a thin frost line), because they "read as raised platforms". Check with `tools/test_pvp_modes.gd -- frost`.
  PVP MENUS (user, 2026-12-19: "draws off to the right... tidy up... sliders or toggles... ok to scroll"): the PVP ARENA pop-up has four buttons (FIGHT!, OPTIONS, TEAM HANGAR, < BACK; six were wider than the screen) and shows the arena and rules summary. PVP OPTIONS (menu.show_pvp_options) is one scrolling list (Ui.scroll_panel; rows are Ui.slider_row / toggle_row / choice_row, each - + < > button focusable so a controller works, the scroll follows the highlight): player names, ARENA (< >), BEST OF (slider 1-3 = best of 1/3/5), ROUND TIME (slider 30-300 s, steps of 15), EVEN MATCH (switch), MODE (< >), DAMAGE (slider 10-100 %, steps of 5; Profile.PVP_DMG_RANGE), TWIST (< >). Changes are applied at once; DONE (or B) saves. Check sizes with `xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 --quit-after 400 -s tools/shot_pvp_menu.gd -- <folder>` (also tests the sliders and the switch, and that no panel leaves the screen).
  Pictures drawn by code (tools/pack_pvp_fx.gd -> art/pvp_arena/zone_ring.png, strike_mark.png; sheet docs/concepts/pvp_variety/fx_sheet.png, screenshots docs/concepts/pvp_variety/shots). Check with `godot --headless --path . --fixed-fps 60 --quit-after 900 -s tools/test_pvp_modes.gd -- zones` (and `-- mob`, `-- storm`, `-- rules`). Every number is a guess, not playtested.
- MORE ARENAS (user, 2026-12-16; branch add-pvp-arenas): PVP OPTIONS has an ARENA button, STEEL DECK (the old grandstand arena, default), VOLCANIC, CRYSTAL or RANDOM (a new pick every match; Profile.pvp_arena_pick, data.pvp_opts.arena, shown on the PVP ARENA pop-up). The new arenas are open BATTLEGROUNDS: the parent does not want an audience or stands in them (pvp_arena_art.gd _draw_open_arena: sky colour, the backdrop picture tiled along the back, the picked floor picture drawn ONCE as it is (it has its own perspective; user 2026-12-16: "build them with the floor concepts as selected"), stretched from the horizon to FLOOR_BOTTOM and only mirrored sideways to repeat along the arena, still baked once). Pictures are the parent's picks from the concept sheets (docs/concepts/pvp_arenas, PICKS.md: A1, A3, A5-8, B1, B3, B5-8), packed by tools/pack_pvp_arena.gd (_pack_new_arenas, CONCEPT_FILES) into art/pvp_arena/. main.PVP_ARENA_KINDS gives each arena its cover kinds (kinds may repeat), PVP_TALL what counts as tall, pvp_cover_layout(rng, arena) otherwise unchanged (symmetric, random).
  VOLCANIC: cover pvp_slab and pvp_basalt (normal damage stages). LAVA GEYSERS (scripts/pvp_geyser.gd, group "pvp_geysers", main.PVP_GEYSERS: one in the middle plus a point-symmetric pair; cover stays off them: _geyser_clear; the middle gets no cover): each vent cycles IDLE 3.5 s (faint glow), WARNING 1.5 s (pulsing ring), ERUPT 1.0 s (column); only while pvp_fighting, every round starts them from the beginning, the sides erupt together and the middle in between (PVP_GEYSER_PHASE). A mech inside the footprint (PVP_GEYSER_RADIUS) and under PVP_GEYSER_REACH takes PVP_GEYSER_DAMAGE (12) every PVP_GEYSER_TICK (0.25 s) via Player.pvp_hit(..., hazard = true) (no match stats, no stun, small hop), BOTH players the same. Shots fly over. All numbers are guesses (not playtested), tune the PVP_GEYSER_* constants.
  VOLCANIC PLACEMENT (user, 2026-12-17; PR 171): geysers and cover are drawn fully on grey rock: a candidate is rejected if its drawn footprint plus a margin touches a lava-mask pixel (same floor-to-mask mapping as the lava damage). Layout is random each match: geysers a point-symmetric pair plus one near the middle in another row, cover placed after them and clear of them, spawns and edges. Tested over 300 layouts in tools/test_pvp_arenas.gd. Steel Deck and Crystal layouts are unchanged.
  SHARPER FLOORS (user, 2026-12-17: "quite pixelated"): the open arenas' floors are the same pictures enlarged 4x (2048x512 each, 4 MB of texture memory per floor, 8 MB for both; tools/pack_pvp_arena.gd _upscale4: EPX twice then a light Lanczos smoothing, free, no generation) and drawn with LINEAR filtering by their own child node (pvp_arena_art._make_deck_node). The lava damage still reads the ORIGINAL-size picture (art/pvp_arena/volcanic_floor_lava.png, 512x128), so the cracks, the 6% share and the widths are unchanged. Before/after screenshots: docs/concepts/pvp_arenas/shots (before) and shots/sharp (after).
  LAVA CRACKS (user, 2026-12-16): the glowing cracks of the volcanic floor picture hurt. main.pvp_lava_at(pos) maps a floor position to a pixel of art/pvp_arena/volcanic_floor.png with PvpArenaArt.floor_pixel (the same stretch and mirroring as the drawing) and tests it with is_lava_pixel (bright orange or yellow; about 6% of the floor); 5 points under the feet (PVP_LAVA_FOOT 18 units). A mech on the ground (not jumping: height within PVP_LAVA_AIR of the floor, not dashing or diving, not on cover) loses PVP_LAVA_DAMAGE (3) every PVP_LAVA_TICK (0.3 s) via Player.pvp_hit(hazard = true, no knock-back, no stun, no stats), only while pvp_fighting, both players the same. Crack widths in the picture: median 3 px (25 units), 90% under 7 px (60 units), widest 28 px; a base jump stays up 0.63 s (jump 820, gravity 2600) and travels about 190 units along the deck (a Grunt about 136), so ordinary cracks are cleared with a normal jump; the biggest lava pools need a run-up or a walk round. All PVP_LAVA_* numbers are guesses. Mask read straight from the 512x128 image with get_pixelv (a few reads per mech per tick).
  GEYSER PLACEMENT (user, 2026-12-17: "cracks only ever on the grey rock areas, evenly distributed, random positions for each arena"): the vents are a NEW random layout every battle (main.pvp_geyser_layout, rng shared with the cover; the cover is built after and keeps clear of them via pvp_geyser_spots). A point-symmetric pair round PVP_MIDDLE (left and right third) plus one lone vent near the middle line in another row; every spot needs the WHOLE fissure ellipse (PVP_GEYSER_FOOT 128 x 60 units, drawn crack is about 96 x 36) on grey rock of the lava mask (PvpArenaArt.is_rock_pixel: not glowing lava, not the red gap edge; same floor_pixel mapping as the lava damage), clear of cover, start spots, edges (PVP_GEYSER_X/Y) and 480 units from the other vents; else a grid search picks the farthest valid spot, and PVP_GEYSERS is the last-resort pinned layout. Tests pin vents with Main.pvp_geysers_fixed. About 110 candidates per layout. test_pvp_arenas.gd checks 300 layouts; screenshots docs/concepts/pvp_arenas/shots/geyser3 (tools/shot_geyser_layouts.gd).
  VOLCANIC COVER ON ROCK (user via coordinator, 2026-12-17: same rule for any lava-arena obstacle): pvp_cover_layout rejects and re-rolls a volcanic piece (and its twin) unless _cover_on_rock (its width and depth + PVP_COVER_ROCK_MARGIN 24 is wholly grey rock of the lava mask, same mapping); 24 tries per cell instead of 8; if no valid layout is found _volcanic_cover_search picks symmetric pairs on the best rock by grid search. The geysers are placed first and the cover keeps clear of them (PVP_GEYSER_CLEAR y 130 now), so nothing overlaps; steel and crystal unchanged. test_pvp_arenas.gd checks 300 layouts with cover and vents (rock all round at 3-unit steps, nothing closer than 140 units).
  GEYSER LOOK 2 (user, 2026-12-17 "make the flames more lava-like and the open fissure wider at the base"): the column is now a LAVA FOUNTAIN (hot yellow-white core, orange body, maroon edges, dark crust flecks, heavy shaded blobs flung out in arcs that loop over the 8 frames, rock chips, a little ash on top; no flat oval at the foot) drawn 1.6x; the open crack is about 3x wider (half widths 14.5 / 15.5 px, ragged edge, thick charred rim). The drawn fissure (about 190 units wide) is a little wider than the damage ellipse; damage and timings are unchanged. Screenshots: docs/concepts/pvp_arenas/shots/geyser2. Below is the first version.
  GEYSER LOOK (user, 2026-12-17: "a crack in the ground has opened and fire erupts out", not a ring of bricks): no vent object. Pictures drawn by code in hard pixels, tools/pack_pvp_geysers.gd -> art/pvp_arena/geyser_cracks.png (3 crack shapes, one per vent, x 7 states: idle hairline ember, warning pulse x2, open and glowing x2, cooling red, cooling dim) and geyser_column.png (8 frames of the fire and lava column: swaying tongues, bright core, splash, smoke, droplets, sparks). pvp_geyser._draw picks the crack state from the cycle (idle: hairline with a faint flicker; warning: the crack widens, embers rise; erupt: the crack is open and the column plays its 8 frames at COL_FPS 14, growing over the first 0.2 of the eruption and shrinking over the last 0.25; cooling for COOL_TIME 1.2 s at the start of idle). Timings, damage, footprint untouched. Old concept pictures A7/A8 (geyser_erupt, geyser_warn) are no longer used. Screenshots of every stage: docs/concepts/pvp_arenas/shots/geyser (tools/shot_geysers.gd).
  CRYSTAL: cover pvp_cr_cluster, pvp_cr_wall, pvp_cr_spire (tall), pvp_cr_small, all INDESTRUCTIBLE (prop "indestructible": Prop.hit only sparks and pings, one picture, no damage stages; shots and blasts stop on it).
  Check with `godot --headless --path . --fixed-fps 60 --quit-after 700 -s tools/test_pvp_arenas.gd -- volcanic` (and `-- crystal`); a folder as 2nd argument without --headless saves screenshots (docs/concepts/pvp_arenas/shots). tools/test_pvp.gd's "free aim, diagonal" check already failed on main before this branch (weapon reach change, PR 160/161). Not tablet tested.
- PVP ARENA button on the home screen (next to SURVIVAL, menu.show_pvp). The two players fight each other on one fixed screen,
  best of 3 rounds (main.PVP_WINS_NEEDED), PVP_ROUND_TIME 90 s a round (time up: more health left, as a share, wins; equal is a draw).
  EVEN MATCH (user, 2026-12-16, default ON, switch in the PVP ARENA pop-up, Profile.data.pvp_even): both mechs get PVP_EVEN_HP (200) health each round, so a Common can fairly meet a Titan; OFF = each mech's own health. Specials, guns and damage are unchanged. Not playtested: 200 is a guess.
  PVP OPTIONS (user, 2026-12-16; menu.show_pvp_options, Profile.pvp_opts, saved in data.pvp_opts): best of 1/3/5, round time 60/90/120/180 s, and typed player names (12 letters, keyboard only; blank = PLAYER 1/2). main reads them in _start_pvp (pvp_wins_needed, pvp_round_secs, pvp_names).
  SCOREBOARD (Profile.pvp_match_done, data.pvp_record): matches won by each side, current and best winning streak. End screen also shows stats for the match (hits landed, damage dealt; main.pvp_count_hit, called from Player.pvp_hit). No gold or loot. Not run in Godot yet.
  Each round starts on full health and half energy; energy trickles back (PVP_ENERGY_RATE). Nothing is earned or saved.
  Mechs and guns come from the Team Hangar (p2_selected etc.); player 2 needs a controller, as in co-op (main._assign_controllers).
- FREE AIM (user, 2026-12-13: "fire at opponents from all angles, not just in defined horizontal lanes"): in the arena
  (Cfg.free_aim, set by main._ready) a mech's shots fly ACROSS THE FLOOR at any angle: aim up = into the screen,
  aim down = towards the camera (player_shot.floor_aim; `aim` is then x along the street, y into the screen). Since
  2026-12-20 the shot also has a REAL HEIGHT (see "REAL HEIGHTS" below): it flies one straight line from the muzzle, hits a
  mech only between its feet and its head, and cover stops it by its footprint on the floor (its real base, see "AIMING AND
  COVER") only when the cover is taller than the shot is there, so shots can be angled round cover or fired over low pieces. A spread fans out round the aim; a light aim
  help bends shots across the floor (see "AIMING AND COVER"). Grenades still arc. Punches, slashes and lane-bound specials keep the lane rule.
  Street stages are unchanged (free_aim false). Checked in tools/test_pvp.gd ("free aim, diagonal").
  The end screen's TEAM HANGAR opens the menu on it (Profile.menu_screen "team_hangar").
- Zoom: the stage SubViewport is drawn at full resolution (main.view_shrink 1 instead of PIXEL_SCALE) with the same camera
  zoom, so everything is half size (PVP_ZOOM) and still sharp, and the arena is one PVP_WIDTH (2560) screen. The camera is fixed
  (PVP_CAMERA), the co-op leash is off. Cfg.LANE_TOP / LANE_BOTTOM are now static vars: the arena's deck is much deeper
  (PVP_LANE_TOP..PVP_LANE_BOTTOM) and mechs walk up and down it PVP_DEPTH_SPEED faster; main.gd resets them for every stage.
- Damage: every attack in the game looks for group "enemies", so each mech gets an invisible stand-in, rival.gd (extends
  enemy.gd, also in group "rivals"), that follows it and passes hits on as Player.pvp_hit (melee x MELEE_MULT, shots x SHOT_MULT,
  freezes become a short stun, burns keep burning). A mech's own attacks leave its own stand-in out: Cfg.foes(tree, by) replaces
  get_nodes_in_group("enemies") in player.gd, player_shot.gd, rift_blob.gd (new `by`), rift_rip.gd and main.explode / nuke
  (new `by` argument). Chain lightning never jumps to a stand-in; the Void Warper flares a stand-in instead of warping it.
  A punch stuns but blinks only Player.PVP_INVULN so combos land; a shot only chips health (Player.shot_flash).
- Cover: prop.gd kinds "pvp_barrier" (50 health), "pvp_drums", "pvp_barrels", "pvp_crates" (55) and "pvp_container" (80, drawn
  at "scale" 2.5 so it is to scale with a mech that has a person inside). User, 2026-12-13: cover should be barriers, piles of
  barrels and stacks of boxes, plus the container; NOTHING that looks like a pillar or monument (the old bunker, a pylon and a
  robot wreck were dropped). Barriers and the container come lying along the street and running into the screen ("_v" kinds) and
  are drawn as 3D boxes in the floor's perspective (prop._draw_box: same vanishing point as the deck, pvp_arena_art.VANISH;
  front, roof and the end facing the middle, each face a picture or part of one, KINDS "box"; the container's door end is
  container_end, its ground patch trimmed by pack_pvp_arena._trim_base). (PixelLab, tools/pixellab/pvp_arena/<name>_raw.png, packed with damage stages by
  tools/pack_pvp_arena.gd COVER_SEEDS), flag "cover". A NEW LAYOUT EVERY BATTLE (user: "evenly but randomly placed"):
  main.pvp_cover_layout() fills 3 or 4 random cells of a grid over the left half (PVP_COVER_COLS x ROWS, nudged by
  PVP_COVER_JITTER, PVP_COVER_GAP apart), copies each piece point-symmetric round PVP_MIDDLE so it is fair, maybe one
  more in the middle, each kind at most once, always a tall and a low piece. main.pvp_cover_fixed pins a layout (tests).
  They show 4 pictures (_cover_stage_now: one more each quarter of health lost), throw chunks at each new stage and smoke at the
  last. Shots stop on the cover's REAL BASE (see "AIMING AND COVER" below).
- AIMING AND COVER (the parent, 2026-12-19: "obstacles blocking shots unexpectedly"; analysis with every measurement in
  docs/concepts/pvp_aiming/ANALYSIS.md, picture before_after.png). In free aim a shot is judged where it is on the FLOOR,
  but drawn at gun height (about 220 units up, 300 to 390 for the Titans), so anything wrong with the floor rules looks like
  a bolt stopping in mid-air. Five fixes, all in player_shot.gd and only in free aim (street stages use `_lane_hits`, unchanged):
  F1 cover stops a shot on its real base, half_w x half_d plus COVER_PAD (6, the bolt's half width), not on half_d + the lane
  tolerance (which made a 48 deep barrier stop shots across 116); the whole step is checked (`_enter`, a line against a
  box) and what the step meets first is what it hits (`_floor_hits`), so a fast shot cannot skip a corner or pass through
  cover to a mech behind it. F2 cover is only checked once the shot is past the muzzle tip (shots start 36 units behind
  it), so cover behind or beside the mech never swallows a shot fired away from it; a gun that reaches OVER cover the mech
  is aiming into (a long barrel, or pressed against a piece: `_gun_over_cover`, the line from the feet along the aim
  crosses the base) strikes that cover at once, so nobody fires through cover they hide behind (Glacior, Rift Titan).
  F3 the aim help never picks, and stops following, a target with cover on the straight line to it (`_sight_blocked`, at the shot's own height since 2026-12-20): the
  shot keeps the player's own aim. F4 a fan keeps its spread: the help turns the whole fan to the target (`fan`), pellets
  more than FAN_KEEP (3 degrees) off the middle then fly straight (they used to be aimed at the target one by one, so a fan
  closed into a line inside the help's reach). F5 every arena shot has a shadow on the floor under it (`_draw_floor_shadow`:
  the painted kinds had lost theirs). It is a plain, solid black shadow: the parent asked for opaque, uncoloured shadows
  after playing (2026-12-20; the first version had the shot's glow colour in it).
  Five PICKS by the parent the same day (these change how aiming feels; arena only, street stages keep their own rules):
  P1 LIGHT AIM HELP across the whole arena. It used to be a hard lock 30 degrees either side inside ASSIST_RANGE 760 and
  nothing beyond, with the mechs starting 2040 apart. Now there is no reach limit and the cone narrows with distance
  (`floor_cone`, FLOOR_CONES: 20 degrees at 300 units or less, 8 at 1000, 5 at 2400, straight lines between); as it is
  fired the shot is turned FLOOR_PULL (0.6) of the way to the target, not snapped onto it, and it then bends at most
  FLOOR_TURN (0.6 radians a second, times assist_strength) instead of ASSIST_TURN 7. "Light" was the parent's choice of
  strength: a mech that side-steps gets out of the way (at 300 units a second from 1000 away the bolt misses), one that
  stands still or dawdles is hit. P2 the click onto the 8 directions is ARENA_AIM_SNAP (2 degrees) in the arena, AIM_SNAP
  (6) in a stage (`Player.snap_aim`): with 6 no aim between 0 and 6 degrees off a direction existed. P4 a MECH's hit box
  grows with its size in depth as well as width (`_floor_box`: 34 x size wide, LANE_TOLERANCE x size deep; a Titan was as
  thin as a Sparrow-X); robots in Mob Frenzy keep the lane depth. P7 PIERCING guns stop at cover (`_hit_cover`): plasma,
  zap, laser, sonic, saw, rail, lava, the creatures' breaths (dreadfire, blazefire, voltspit), voidstream and frostlance
  used to mark cover and fly on, through the indestructible crystal too. They still go through mechs and robots. Only the
  three beam SPECIALS that cross the whole arena (KINDS "screen": dreadbeam, blazebeam, riftlance) burn through, like
  every other special. P8 cover does not shield a mech standing ON it (since REAL HEIGHTS this needs no rule of its
  own: the mech's body is above the piece, and a shot that high passes over the piece and hits it).
  NOT changed (a pick the parent has not made, docs/todo.md): box cover drawn leaning but blocking square (P6).
- REAL HEIGHTS (the parent, 2026-12-20, after playing the branch: "the line of shot is being calculated from the foot of
  the mech, rather than the true height of the cannon ... shots seem to get blocked unexpectedly"; from four options he
  chose true X, Y, Z, docs/design-decisions.md). Arena only (free aim); street stages keep the lane rule.
  THE SHOT: `position` is its place on the floor, `lift` its height, and `rise` the height it gains for each unit it flies
  across the floor (negative = down; 0 for grenades, which keep their arc). It starts at the real muzzle tip and flies one
  straight line. `player_shot._floor_hits(from, from_lift)` checks the whole step in all three: `_span` gives where the step
  is over a box on the floor (a mech's `_floor_box`, a cover piece's real base plus COVER_PAD), `_meet` where inside that
  it is also between two heights. A mech or robot is hit between its feet and its head (`body_band`: mech.height to
  mech.height + tall(); SHOT_FAT 6 either side, WIDE_FAT 50 for a slash wave), so a JUMP DODGES a bolt and a mech up on
  cover is hit up there. Cover stops the shot only when the shot is no higher than the piece (KINDS "height") at that
  spot: a gun fires OVER anything lower than itself. A shot that comes down to the floor (lift 2 or less) ends there
  (sparks; a rocket goes off). The picture is turned by `aim.y + rise`, and the floor shadow is the shot's real shadow.
  THE GUN TILTS BY ITSELF (the stick only aims across the floor): `Player.pitch_target()` is the mech or robot nearest the
  aim within PITCH_CONE (30 degrees either side); `rise_to()` aims at its chest (`Shot.aim_height`, half way up the body),
  or at its head (0.92) when cover is on the line to the chest and not to the head (`Shot.cover_on_line`); no steeper than
  PITCH_MAX (1.0 = 45 degrees); level when nobody is near the aim. `aim_rise` holds the tilt, the gun picture follows it
  (`aim_local`, PITCH_RATE) and `try_fire` works it out exactly from the muzzle tip. A gun turned into the screen reaches
  INTO the screen, not up: `try_fire` splits `muzzle_offset()` into depth (`deep`) and height (`muzzle_level()` is the
  muzzle with the gun level, its y the gun's true height). `main.fire_player_shot(..., rise)` passes the tilt on.
  The aim help (P1) needs a clear line at the shot's own height (`_sight_blocked`); a gun pressed against cover TALLER than
  its muzzle strikes it (`_gun_over_cover`), over lower cover it simply fires.
  Gun heights (level, standing): 202 to 252 units for every mech and creature except the Titans (Glacior 306, Leviathan
  313, Rift Titan 372, Colossus 391). Bodies are 202 to 259 tall (Titans 320 to 370); jumps top out 93 to 202 up.
- TALL COVER (the parent, 2026-12-20: "make cover taller logically, so a shipping container can be taller by stacking one
  on top of another. Simpler barriers like walls, rocks, pillars can just be taller"). With real heights a piece only
  stops a gun it is taller than, so every arena has TALL pieces (266 units or more, main.PVP_TALL 250) and LOW ones
  (fired over; a mech that jumps high enough can stand on them). Steel: pvp_container / _v are two containers stacked
  (280, KINDS "tiers": 2, `prop._draw_box` draws the side and front once per tier), pvp_barrier / _v three barrier blocks
  (270, tiers 3), pvp_crates a stack twice as high (266), and the new pvp_container_low is the single container (140);
  drums (144) and barrels (120) stay low. Volcanic: pvp_slab 272, basalt rocks 120. Crystal: pvp_cr_wall 272, pvp_cr_spire
  300, cluster 150 and small crystal 95 (the arena list now has two spires and one cluster). Frost: pvp_fr_pillar 310,
  snow rocks 130. The layout rule is unchanged (always a tall and a low piece). The taller pictures (art/pvp_arena/
  `*_tall_N.png`, all 4 damage stages) are MADE FROM THE OLD ONES by `python3 tools/make_tall_cover.py` (then
  `godot --headless --path . --import`): the crystal wall is stacked copies, the crates are the old two crates doubled with the new join copied from the shadowed join the old picture has between its own two crates (the parent's pin, 2026-12-20: the gap must be in shadow or the upper stack looks disconnected; a chunk knocked out there shows dark, not floor), the slab, spire and ice pillar
  have their middle rows repeated (no smoothing); new PixelLab drawings would be better. Run it again after
  tools/pack_pvp_arena.gd. A mech hidden behind tall cover would be lost to its own player, so a piece taller than 200
  turns SEE-THROUGH (prop.SEE_THROUGH 0.45, `_cover_see_through`) while a mech stands behind its picture; it blocks the same.
  Known and left for the playtest: no mech can jump onto tall cover; the Titans' guns (306 to 391 up) are above nearly all
  of the tall cover (266 to 310), so a Titan fires over it, and its head shows over it and can be hit there.
  REVIEW SHEETS for the tall cover art: `python3 tools/make_pvp_cover_sheet.py <godot> <out folder>` runs
  tools/shot_pvp_cover_sheet.gd for each tall kind (the game draws the piece in its own arena, once per damage picture,
  a Rustback beside it for scale) and puts the strips on two numbered sheets (number = piece, letter = damage picture).
  The volcanic strip stands on grey rock by the game's own rule (`main._cover_on_rock`: cover never draws over the lava cracks).
- FLINCH (the parent, 2026-12-20, after playing: "shot hits on the opponent mech don't seem to trigger that mech's 'hit'
  or stagger animation"). By design a shot never STUNS a mech (`Player.pvp_hit`, `shot`: guns would stun-lock; only
  punches, kicks and specials set hurt_timer), and all it showed was a 0.07 s white flash. Now a shot also makes the mech
  LOOK hit: its hurt pose and the red hurt tint for FLINCH_TIME (0.22 s) and its hurt sound, quieter (`flinch`,
  `sprite_pose`), while it can still move, aim and fire. At most one flinch every FLINCH_GAP (0.45 s), so under fast
  fire it flinches in beats and is not frozen in the pose. The arena's own hits (lava, geyser, lightning) flinch too.
  Check with `godot --headless --path . --fixed-fps 60 --quit-after 400 -s tools/test_pvp_aim.gd` (20 checks: 13 to 19 are
  real heights: over low cover, tall cover and the Titans, the tilt, jumping, the floor, the head shot, the layouts; 20 the flinch).
  Picture: `xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1920x1080 --quit-after 400 -s
  tools/shot_pvp_heights.gd -- <out folder> [steel|volcanic|crystal|frost] [plain]` (pinned cover, real shots, the lines
  drawn over them; docs/concepts/pvp_aiming/real_heights_steel.png). Not playtested: every number here is a guess.
- Art: PixelLab (8 generations): grandstand, steel deck, barrier in tools/pixellab/pvp_arena/; tools/pack_pvp_arena.gd
  packs them into art/pvp_arena/ and DRAWS the 3 damage stages itself (scorch, cracks, knocked-out chunks, rebar).
  pvp_arena_art.gd draws the backdrop once: the deck in perspective (panels shrink and lean towards VANISH, darker at the
  back, user asked 2026-12-13 for a sense of depth), each panel one textured quad (a few hundred, drawn once).
- Check with `godot --headless --path . --fixed-fps 60 --quit-after 1500 -s tools/test_pvp.gd`. Tablet speed test: a build with
  extra_args "--perf-test --perf-pvp" plays the arena by itself on a throwaway profile. Not playtested: damage numbers are guesses.

## Remaining canon weapons: PixelLab guns (2026-12-13, branch redesign-remaining-canon-weapons)
- Spread Blaster (concept spread3), Rocket Launcher (rocket2) and Glacier Fang (fangB2, the picture the designer pinned in fang_round2.png) are now PixelLab pictures: tools/pixellab/guns/<id>.png -> art/gun_<id>.png, entries in player.GUN_ART (pivot, muzzle, shift). A picture pixel is 2 game units whatever the rarity, so rarer guns are drawn bigger in the picture itself.
- Made from the concepts in docs/concepts/remaining_weapons (hand grips and trigger guards erased, a steel mount block drawn under the pivot, 8 plain barrel columns cut from the Spread so it is Common-sized). The Rocket's elbow pipe was also cut away.
- Still code-drawn: the other Common/Rare/Legendary guns (Rapid, Twin, Machine Gun, Shotgun, Flamethrower, Grenade, Scatter, Plasma, Laser, Frost, Acid, Saw, Sonic, Rocket Pod, Storm Coil, Rail Gun, Swarm, Inferno Cannon, Inferno Beam, Inferno Rack). Check with tools/shot_guns.gd.
- Not playtested on the tablet; shift/pivot values are first guesses. The Fang is still a plain picture with no frost glow in code.
- INFERNO RACK (2026-12-13, round 6 concept A: Fork 1's two-prong muzzle round a flame missile, black body, rear ammo drum): player.GUN_ART "inferno_rack", tools/pixellab/guns/inferno_rack.png -> art/gun_inferno_rack.png. Edited from rack2 with edit_image_pro_flash; 10 plain columns cut to shorten it, the dangling legs erased, a mount block added. The old code-drawn rack (player._draw_rack_gun) is now unused. Not tablet tested.
- RAPID BLASTER (2026-12-13, concept rapid1): player.GUN_ART "rapid", tools/pixellab/guns/rapid.png -> art/gun_rapid.png. Grip, trigger guard and the drawn muzzle spark erased, mount block added. Concepts in docs/concepts/remaining_weapons (rapid1-3, concepts_round3.png). Not tablet tested.
- STORM COIL, RAIL GUN, INFERNO CANNON (2026-12-13, designer picked Storm 3, Rail 2, Cannon 2 of concepts_round7): player.GUN_ART "storm", "railgun", "inferno" (tools/pixellab/guns -> art/gun_<id>.png). Baked-in muzzle flames, grips, skids and the cannon's legs and fuel tank erased (the game draws its own flash), a mount block added; the Rail Gun lost 12 plain barrel columns. The old code drawings are unused. Not tablet tested.
- ROCKET POD was then flipped (open tube ends forward), its nose cone cut off and shrunk to 75% (designer: too chunky, wrong direction; docs/concepts/remaining_weapons/pod2s.png).
- ROCKET POD and SWARM MISSILES (2026-12-13, designer picked Pod 2 and Swarm 3 of concepts_round8): player.GUN_ART "rocket_pod" and "swarm" (tools/pixellab/guns -> art/gun_<id>.png). Swarm 3 was drawn facing left, so the picture is flipped (swarm3f.png in the concepts folder); its baked brown tab was erased. Mount blocks added. The old code drawings are unused. Not tablet tested.
- PLASMA LANCE was swapped to Plasma 2 (the compact purple plasma cannon; its pistol grip erased, 10 plain barrel columns cut) because Plasma 3 was thin and rough.
- PLASMA LANCE, LASER RIFLE, INFERNO BEAM (2026-12-13, Plasma 3, Laser 3, Beam 1 of concepts_round9): player.GUN_ART "plasma", "laser", "inferno_beam". The Plasma concept was drawn on a slant, so it was turned level with a nearest-neighbour rotate (plasma3r.png; edges are a bit rough, Plasma 2 is the tidy alternative) and 12 plain barrel columns cut. Laser: stock, grip and scope-side bits erased. Beam: grip, floating vent and 14 plain columns removed. Mount blocks added; old code drawings unused. Not tablet tested.
- SCRAP SHOTGUN (2026-12-13, blunderbuss concept 1 of blunderbuss_round11): player.GUN_ART "shotgun". Wooden stock and trigger guard erased, 8 plain barrel columns cut, mount block added. Not tablet tested.
- TWIN BLASTER and MACHINE GUN (2026-12-13, Twin 1 and Machine Gun 3 of concepts_round10): player.GUN_ART "twin", "machine_gun". Twin 1 was drawn facing left, so its picture is flipped (twin1f.png) and 16 plain columns cut; the Machine Gun lost its pistol grip, trigger guard and 12 columns of barrel shroud. Mount blocks added; old code drawings unused. Not tablet tested.
- FLAMETHROWER, GRENADE LAUNCHER, SCATTER CANNON (2026-12-13, Flame 1, Grenade 2, Scatter 1 of concepts_round12): player.GUN_ART "flamethrower", "grenade", "scatter". Baked-in flame, grips and trigger guards erased, plain barrel columns cut, mount blocks added. Not tablet tested.
- FROST SPRAYER, ACID SPITTER, SAW LAUNCHER, SONIC BOOMER (2026-12-13, Frost 2, Acid 1, Saw 1, Sonic 1 of concepts_round13): player.GUN_ART "frost", "acid", "saw", "sonic". Sonic 1 was drawn facing left, so its picture is flipped (so1f.png). Acid lost its stock and grip, Frost its support leg. Sonic is the biggest (dish). This finishes the PixelLab redo of every loot-box gun. Not tablet tested.
- ROCKET LAUNCHER redraw (2026-12-13, concept 2 of rocket_round14, still box style): player.GUN_ART "rocket". The concept had its two rockets at the back, so the picture is flipped to put them at the front; antenna erased, mount block added, scaled to 65% (49x18). Not tablet tested.
- GUN POLISH (2026-12-13, after the armoury view): the armoury icon (menu.GunIcon) now draws every gun at one pixel scale (max 1.3, less when a picture is wider than the card) so tall-ish pictures (Rocket Launcher, Rocket Pod) no longer blow up to fill the card; they were fine in game so their pictures are unchanged; Rapid Blaster and Flamethrower got a texture pass with PixelLab edit_image_pro_flash (needs a 32px+ canvas, so the picture is padded onto 96x48, edited, then cropped back; speckle, seams and rivets like the Arm Blaster); Twin Blaster's mount block now touches the body (pivot moved to x 16). Nothing tablet tested.

## Grunt MK1: PixelLab, restyled from Rustback's frames (2026-12-14)
- The designer picked concept C of three (docs: tools/pixellab/mech_grunt/concept.png, made by editing Rustback's picture with PixelLab). Animating the new character from scratch turned it to the camera, so instead every frame the game uses from Rustback (37 frames, `edit_image_pro_flash` with the concept as the reference, one seed, one prompt, 6 generations each) was restyled: same pose, same arm sockets. Raw frames: tools/pixellab/mech_grunt/<folder>/frame_NNN.png with the SAME folder and frame names as tools/pixellab/rustback.
- `tools/prep_mech.gd` recolours orange leftovers (Rustback's joint caps) below the head and builds the "legs" folder from the new walk cut with Rustback's legs alpha. `tools/pack_pixellab.gd -- only=mech_grunt` packs it (ALIAS "mech_grunt" -> "rustback" shares Rustback's frame lists and hand-marked arm sockets). sprite_defs mech_grunt = Rustback's layout (144x128, ox 64, waist 61, gun_pivot).
- Check: `godot --path . --rendering-driver opengl3 --fixed-fps 60 --quit-after 900 -s tools/shot_melee.gd -- <dir> shock_baton mech=grunt`. This restyle recipe is the plan for the other Common, Rare and Legendary mechs. Not tablet tested.

## Stormcaller: PixelLab, same recipe as Grunt MK1 (2026-12-14)
- Concept B of three picked by the designer (tools/pixellab/mech_stormcaller/concept.png). Rustback's 37 frames restyled (see the Grunt notes), `tools/prep_mech.gd -- mech_stormcaller`, then `tools/pack_pixellab.gd -- only=mech_stormcaller`. prep_mech recolours orange to steel, which also greys a little of the gold armour; if that looks wrong, narrow its hue range. Not tablet tested.

## Viper Frame: PixelLab, same recipe as Grunt MK1 (2026-12-14)
- Concept A of three picked by the designer (tools/pixellab/mech_viper/concept.png). Rustback's 37 frames restyled, `tools/prep_mech.gd -- mech_viper`, `tools/pack_pixellab.gd -- only=mech_viper` (ALIAS). Not tablet tested.

## Ironclad: PixelLab, same recipe as Grunt MK1 (2026-12-14)
- Concept C of three picked by the designer (tools/pixellab/mech_ironclad/concept.png). Rustback's 37 frames restyled, `tools/prep_mech.gd -- mech_ironclad`, `tools/pack_pixellab.gd -- only=mech_ironclad` (ALIAS). The restyle keeps Rustback's slim body, so it reads less bulky than the concept. Not tablet tested.

## Phoenix Prime: PixelLab, same recipe as Grunt MK1 (2026-12-14)
- Concept A of three picked by the designer (tools/pixellab/mech_phoenix/concept.png). Rustback's 37 frames restyled, `tools/prep_mech.gd -- mech_phoenix keep` ("keep" = do not recolour orange to steel, because Phoenix is orange and gold), `tools/pack_pixellab.gd -- only=mech_phoenix` (ALIAS). The wing blades are part of each frame (they do not flap). Not tablet tested.

## Specter Zero: PixelLab, same recipe as Grunt MK1 (2026-12-14)
- Concept A of three picked by the designer (tools/pixellab/mech_specter/concept.png). Rustback's 37 frames restyled, `tools/prep_mech.gd -- mech_specter`, `tools/pack_pixellab.gd -- only=mech_specter` (ALIAS). The cloak ability only fades the sprite, so it needs no art. Not tablet tested.

## Inferno: PixelLab body (2026-12-14)
- Concept B (inf_r5: cockpit dome, flame mane, armoured gold-clawed fists), tools/pixellab/mech_inferno/concept.png. Same recipe as Grunt MK1: Rustback's 37 frames redrawn, `tools/prep_mech.gd -- mech_inferno keep` (keep = no orange-to-steel recolour, the mech is orange and gold), `pack_pixellab.gd -- only=mech_inferno` (ALIAS). Frame 144x128 like the Common mechs, so Inferno is not yet bigger than them: Mythicals should be larger than Common, but smaller than Leviathan; resize is still to decide.
- NOT DONE: the lava-fist default melee (glowing cracked-lava fists on punches with a big hit effect). Special, double jump and set bonus are unchanged. Not tablet tested.

## Medic: PixelLab healer, Life Drain special (2026-12-14)
- The designer's healer mech: a Rare, white and red, 200 health, `MEDIC`, costs 10000 gold + 1000 iron + 20 titanium, level 3 (scripts/mechs.gd "medic", also in ORDER and the MEDIC code). Concepts: tools/pixellab/mech_medic/concept_sheet.png (3 picks of 12); the designer picked concept 2 (field medic: red-cross shoulder armour, tank backpack, cyan visor). `concept_nogun.png` is that picture with the gun pod erased, `ref176.png` / `ref172.png` are it padded onto the Rustback frame canvases (the reference for the restyle).
- Same restyle recipe as Grunt MK1: Rustback's 37 frames redrawn with `edit_image_pro_flash` (method reference, one seed, one prompt, 6 generations each; 172 px frames use ref172, 176 px frames ref176), raw frames in tools/pixellab/mech_medic/<folder>/frame_NNN.png (same names as Rustback), then `tools/prep_mech.gd -- mech_medic keep` and `tools/pack_pixellab.gd -- only=mech_medic` (ALIAS "mech_medic" -> "rustback"). sprite_defs mech_medic = Rustback's layout. The restyle keeps Rustback's slimmer body, so it reads a bit leaner than the concept. Not tablet tested. tools/pixellab/mech_medic/concepts/all holds the other nine concept candidates.
- LIFE DRAIN (special "life_drain", normal special meter and cooldown; player.gd `life_drain_pulse`, `split_heal`, `_update_life_drain`): 3 pulses a second apart. Each pulse takes DRAIN_HP (4) from up to DRAIN_COUNT (4) of the nearest robots within DRAIN_RANGE_X (300) along the street and DRAIN_RANGE_Y (110) across the lanes (a boss gives half, 2; a robot is never drained below 1 health; PvP stand-ins are drained differently, below). Every point drained heals DRAIN_HEAL_MULT (3) points (2026-12-19: 1:1 healed almost nothing, robots have 4-10 health, a mech 200): with another living mech within SHARE_RANGE (400) it is split evenly (the Medic takes the odd point; a full mech gives its share to the other one); alone, the Medic keeps it all. The last pulse tops the Medic up to DRAIN_SELF_MIN (20) for the use even if no robot was near. Pictures: a red beam from each drained robot to the Medic and a green glow while it lasts (player._draw_overlays), a green ring at the start, green "+N" floaters over each mech that was healed, the "heal" sound. PvP (2026-12-19): each pulse also takes DRAIN_PVP_HP (10) from the other mech in range (Player.pvp_hit, shot style, DAMAGE % rule applies) and heals the Medic by what was really taken; the other mech is never a partner (`_drain_partner` is null in PvP). Test: tools/test_medic_pvp.gd. All numbers are guesses (not playtested).
- The MEDIC code (CODES) gives the mech without the titanium, like the other Rare mechs' codes; remove it from CODES if the designer wants the 20 titanium to always be paid.
- Check with `godot --headless --path . --fixed-fps 60 --quit-after 900 -s tools/test_medic.gd` (stats, price, split, drain rules). Screenshots: `tools/shot_mech.gd -- C:/temp/m mech=medic`.

  ## Rift Titan, redone Leviathan-style (2026-12-14)
- The first Rift Titan (Rustback's frames restyled, PR closed) kept Rustback's hunched, Common-size body and did not match the designer's picked drawing (round three, rt7). This one is drawn natively at 184 px like Leviathan: tools/pixellab/mech_rifttitan/concepts/base_redraw.png is the concept redrawn on a big canvas; idle, walk, jump and hurt are v3 takes from it (custom_start_frame = that picture; the character's own side rotation comes out turned); poses/ are single edits of it (0 the picture, 1 fist back, 2 half thrust, 3 full thrust, 4 straight punch, 5 arm up behind, 6 arm forward high, 7 arm down forward, 8 fist overhead). Same takes-and-poses layout as Leviathan in pack_pixellab PACKS (jump uses takes 1 and 3).
- Sheet 200x200, ox 84, "prescaled" 1.3 (Titan-class, a bit smaller than Leviathan's 200 px frame with a narrower body). legs/ comes from `tools/prep_legs.gd -- mech_rifttitan 100` (walk without everything more than 100 px above the feet).
- marks.json (weapon-arm cuff per source frame, [x, y, angle]) was found by script: the right-most (arm up: top-most) opaque pixel above the hips, minus 6 px, angle from the forearm pixels behind it. Check by eye and nudge single frames if a weapon floats.
- Weak spots: pose 7 (arm down forward) barely shows the arm; the hurt takes only lean a little; the jump takes are close to the stand. Not tablet tested.
- Third-arm fix (2026-12-14): the first poses 1, 5, 6, 7, 8 left the guard fist showing next to the swinging arm (three arms). They were redrawn with "exactly two arms in total ... no third arm" prompts (seed 21; seed 33 gave the second-best), marks.json re-found. If a pose shows an extra fist again, redraw it that way before touching the weapon sockets.
- Raised-arm poses 5 and 8 touched the top edge of the 184 px canvas (the fist was cut off, so the baton looked loose above the arm). Redrawn with the fist at head height / just above it, whole arm inside the picture ("..well inside the picture with empty space above it").
- Left-handed (sprite_defs "left_handed": true, player.left_handed()): Rift Titan carries the shoulder cannon and the melee weapon on its OWN left side (designer, 2026-12-14). Facing right that is the far side, so both are drawn behind the body; facing left (picture flipped) they are the near side, drawn in front. The side-on strike poses cannot show which arm throws them (PixelLab draws the same punch for either), so the pictures are unchanged; only the draw order differs.
- Cannon mount (designer, 2026-12-14): the cab replaces the head. The shoulder cannon is no longer left/right: it sits centred on top of the cab (gun_pivot -12, 255: the middle of the cannon base is the anchor, centred on the old head spot), drawn in front in both facings. Only the melee weapon keeps the left-handed draw order.
- Arch mount (designer's son's drawing, 2026-12-14): Rift Titan has no head. A support arch rises from the upper back, curves over the hull and ends in a flat platform above the chest; the cannon sits on the platform (gun_pivot 20, 322; middle of the cannon base). Every frame was redrawn from tools/pixellab/mech_rifttitan/concepts/base_redraw.png (the arch picture, "ar 1"); poses and takes as above. The cab dome tracking (hull_dome) is off, so the hull shift is found by matching the picture around the pivot. marks.json: poses 1, 5, 6, 8 were set by hand (the arch platform fools the automatic cuff finder in those). The arch top touches the top of the 184 px canvas.
- Measured cannon mount (2026-12-14): tools/pixellab/mech_rifttitan/mounts.json holds, for every source frame, the middle of the dark socket on the arch platform ([x, y] in source pixels, found by a script and checked on overlays). pack_pixellab saves it as sockets.json "mount" (game units from the feet, y up) and player._mount_point() puts the cannon base there every frame (sprite_defs "mount_off" nudges it); sheets without mounts.json keep gun_pivot + hull shift. Same idea as the cuff marks, but found from the picture instead of a painted dot (a painted dot would have meant regenerating every frame).
- GARAGE (the parent's testing code, 2026-12-14; Profile.GARAGE_CODE): typed on the Codes screen it adds every mech to the owned list (Titans, Mythicals, Riftborn and Dreadblaze included). Like ARSENAL for weapons. Check with `godot --headless --path . --fixed-fps 60 --quit-after 300 -s tools/test_garage_nav.gd`.

## Realistic industrial props (PixelLab pictures)
Barrel, explosive barrel and crate now use pictures (the designer's picks B1, B4, C2 from `docs/concepts/props/`), and
five new kinds were added: `chemdrum` (leaking drum, drops iron), `pallet` (strapped cargo stack, hp 3, extra gold),
`tyres` (tyre stack, hp 2), `generator` (side-on diesel generator, 184 units wide, hp 4, can be stood on, drops an
energy cell) and `transformer` (front-on cabinet, 140 high, hp 5, showers sparks and zaps robots within 170 units when
it breaks: flag `shock`). The kind's `pic` key in `prop.gd` KINDS names a picture in `art/props/` (`prop._draw_pic`, bottom centre
on the ground, one art pixel = 2 game units like the rest of the half-resolution world); `sparky` = blue sparks on each hit.
Raw PixelLab frames: `tools/pixellab/props/`; pack them with `godot --headless --path . --quit-after 120 -s tools/pack_props.gd`
(trims, scales to the game height in `HEIGHTS`, hard alpha). Redrawn for this: the generator (side-on) and transformer
(front-on); the other six are the original concept picks. Placed through the `mix` tables of DOCKLANDS, SCRAP FACTORY,
ROBOT HQ and CHROME CITADEL (stages.gd); every stage using crate/barrel/explosive just gets the new art. Not wanted by
the designer and so not built: wooden cask, wooden crate, ammo case and the themed props of the other places.
Check with `godot --headless --path . --fixed-fps 60 --quit-after 900 -s tools/test_props.gd` (add a PNG path after `--`,
without --headless and with --rendering-driver opengl3, for the screenshot `docs/props_in_game.png`).

### Round 2 picture props (city, suburbs, farm, desert)
Same pattern (`pic` in `prop.gd` KINDS, `tools/pack_props.gd`, raw frames in `tools/pixellab/props/`): `dumpster` (green, redrawn
front-on) and `dumpster_neon` (hp 3, solid, jump-on), `phonebooth` (futuristic, not solid, glass) and `newsbox` (front-on, not solid,
hp 1), both on the back row (stages.gd BACK_ROW); `wheeliebins` (Maple Lane, hp 2), `picnic` (hp 4, stand on the table: height 56 although the umbrella is
taller), `churns` (Hayfield, hp 2), `haywagon` (hp 5, stand on the bed: height 76), `fuelpump` (hp 3, sparks) and `wreck1/2/3`
(stripped shell, burnt-out wreck, buried pickup: hp 6, solid, jump-on like the car, drops iron). Placed through the `mix` tables (Neon Street
via STAGE1_PROPS, Docklands, Rainy Downtown, Robot HQ, Chrome Citadel, Maple Lane, Hayfield, Rusty Badlands, Scorched Dunes).
Redrawn with PixelLab: dumpster D2 and newsboxes N1 (`docs/concepts/props/redraws2.png`). `tools/test_props.gd` also checks each stage places
its kinds; screenshots: `godot --path . --rendering-driver opengl3 -s tools/test_props.gd -- out.png <stage index> kind1,kind2,...`.

### Round 3 picture props (jungle)
`urn1` (painted), `urn2` (mossy water jar), `urn3` (carved face, slightly better drops incl. a rare titanium): hp 1, not solid, 54-64 units, break
like the old `pot`. `lantern1` (amber flame), `lantern2` (vine-covered toro, green glow), `lantern3` (serpent brazier, blue flame): hp 3, solid (stand on it), 110 high;
they light the street through `glow.gd` PROP_LIGHT (only with EXTRA EFFECTS). Placed in the `mix` tables of JUNGLE RIVER and LOST TEMPLE (replacing most pots; those stages only get a
dozen random places, so the test checks "some urn and some lantern"). Pictures from the concept art, no new generations.
- Measured cannon seat for the Rustback-based PixelLab mechs (2026-12-14): sprite_defs "mount_top": true makes tools/pack_pixellab.gd save sockets.json "mount" for the sheet: from the tracked hull pivot in every frame, the highest picture pixel in a narrow window (MOUNT_WIN, MOUNT_UP), so the cannon rests on the hull top instead of floating at a fixed height. "mount_off" nudges it (default -28 units so the stand overlaps the head a little like Rustback's; Inferno -40 because its hump is lower). tools/measure_mount_offset.gd compares head heights against Rustback. Mechs checked on contact sheets: Grunt, Viper, Inferno; the others are set the same way but not looked at closely.
- Cuff for redraws with other arms (2026-12-14, Inferno): Rustback's hand-marked cuff points (NEAR_ARM) sit on Rustback's arm, so a redraw with big fists got the weapon at the fist front or in the torso. sprite_defs "cuff_shift" (picture px) moves those marks, "auto_cuff": true makes the weapon moves (wthrust, wswing, wsmash) use the fist found in the picture instead, and "cuff_back" (picture px) puts the cuff behind the fist's front edge. Inferno: shift (11, 8), cuff_back 13, from the designer's pinned wrist. The other redrawn mechs still use Rustback's marks and need the same pass when the designer pins their wrists.
- Inferno cannon seat (2026-12-14, from the designer's pinned point): sprite_defs "mount_skip_fire": true makes the mount search ignore bright flame and gold pixels, so the cannon sits on the dark dome and the back spikes show around it (mount_off -50).
- Melee weapon anchor (2026-12-14, designer's rule): MELEE_ART "socket" is now the MIDDLE OF THE WEAPON'S BACK END (first opaque column, middle row of that edge), so the back end meets the cuff mark in every frame. Measured with a throwaway script over art/melee_*.png; hammer pivot unchanged. Weapons sit 0 to 4 picture px further forward than before.
- Inferno three-hand fix: eleven restyled frames (walk 4-6, jab 2-3, jab2 2-3, wthrust_near 2-4, wthrust_pod 3) were redrawn with edit_image_pro_flash and "exactly two arms in total ... remove the extra gold clawed fist cluster". Run prep_mech with `keep` for Inferno (orange mech) or it greys the lava.
- Inferno one arm on the camera side (2026-12-14): all 37 distinct restyled frames were redrawn with edit_image_pro_flash ("only ONE arm in the foreground on the camera-facing side ... other arm hidden behind the torso"); the ten frame_000 copies of the idle pose use the new idle 0. A restyle of a Rustback pose that shows both arms in front gives two arms on the near side; say "one arm" in the prompt for any further mech. Inferno prep_mech needs `keep`.

### Round 4 picture props (frost, ember, skyport, deep sea, hollow)
Thirty more `pic` kinds, all the concepts of those biomes (Docks/Bay/Rift + Frozen Gauntlet, Ashfall/Magma/Caldera + Ashen Trail, Skyport/Stormfront/Eye + Storm Ascent,
Sunken Station/Kelp/Abyss + Drowned Depths, Rift Gate/Crystal Hive/Heart + Evolution Chamber): `frostfish1-3`, `icedrum`, `buoy1-2`; `obsidian1-3`, `brazier1-3`;
`propane1-3` (1 and 3 explode like a barrel, 2 sparks), `trolley1-3`; `o2rack1-3` (heal a little, sparks), `pipes1-3`; `sporepod1-3`, `bonepile1-3` (rare titanium).
Solid / jump-on: fish crates, drum, buoy2, slabs, braziers 1 and 3, propane racks, trolleys, oxygen racks, pipe piles 1-2; the rest (spires, buoy1, tall brazier, pods, bones, pipe bundle) are walk-through.
Obsidian, braziers and spore pods light the street through `glow.gd` PROP_LIGHT. The skyport and deep-sea props were redrawn with PixelLab so they share one mostly front-on view
(`docs/concepts/props/redraws4.png`, `redraws4b.png`; before/after); the rest are the concept art as drawn. They are added to each biome's `mix` (including the quest stages).
`tools/test_props.gd` checks every stage of those biomes places both props.

### Flat redraws of the code-drawn props (2026-12-18)
The parent asked for the props still drawn in code to be redrawn with PixelLab but kept flat (2D, no perspective), and
picked option by option. 41 kinds now have a `pic` of their own name: sign, wall, bin, mailbox, bbq, gnome, sprinkler,
shed, haybale, woodfence, scarecrow, trough, beehive, barn, cactus, oildrum, geyser, shrine, log, palm, mushroom, statue,
totem, iceblock, snowman, container, basalt, tiki, hut, tesla, cargo, windsock, seavent, lifeboat (no crack), coral, clam,
minisub, glowcap, crystal, pod, cocoon. Each is packed to the height of its old code drawing, so sizes and hit boxes
are unchanged. The alarm vehicles car, minivan and tractor (option A) followed the same day: their alarm lights flash at
`prop.ALARM_LIGHTS` over the picture. Not picked, so still drawn in code: hydrant, fence, trampoline, skull, pot,
tumbleweed, lavavent, windvent, anemone, riftvent. The rock is the more textured option A of `round2.png`; the lifeboat
is its riveted option A. The vending machine was removed, then
asked back with PixelLab art at a more realistic size: option A of `docs/concepts/props_flat/vending.png`, 110 tall and
62 wide (was 130 x 80), in its old stage mixes, Neon Street spots and drops (`stages.gd` is as it was).
- Moving parts stay in code over the picture (`prop._draw_pic_fx`): lucky twinkles (`TWINKLE`), the secret stash's
  glint, barbecue smoke and blink, oil drum blink, bees, the broken sprinkler/trough stump and jet, geyser and sea vent
  rumble and eruption, tesla charge glow and bolts. The old `_draw_geyser` / `_draw_seavent` / `_draw_tesla` /
  `_draw_sprinkler` skip the body when the kind has a `pic`. The mushroom picture squashes under a bounce.
- Lost for now: the clam's opening lid, the wind sock's flapping, the glow-cap and pod pulse, the palm's coconut count.
- `pic_dy` (geyser) lowers a picture whose drawing dips below the ground line. Secret stashes show no extra damage cracks.
- How they were made: `docs/concepts/props_flat/README.md` (img2img from the code drawing). Tools: `shot_code_props.gd`,
  `prep_flat_init.gd`, `fetch_flat.sh`, `key_flat_bg.gd`, `fill_flat_holes.gd` (PixelLab emptied the shed and cargo crate
  bodies; filled from the code drawing), `make_flat_sheet.gd`. Before/after: `docs/concepts/props_flat/built.png`.

### Inferno's cut-out arm (2026-12-16)
PixelLab drew a different arm in every Inferno frame (detached, swapped, extra hands), so its arm is a jointed
cut-out built by `tools/rig_inferno_arm.gd`: one armless body (`tools/pixellab/mech_inferno/rig/body.png`) and one
arm (`rig/fore.png`), pivoting on the shell's shoulder pod, turned to the angles in the tool's tables for idle, walk,
jump, hurt and the 8 strike poses. Walk frames are the armless standing body on the walking legs (`legs/`). The tool
also writes `marks.json` (the cuff, exact). Rules agreed with the parent: the elbow never sits on a leg and the
forearm never folds back over the upper arm. After changing a pose: run the tool, then
`tools/pack_pixellab.gd -- only=mech_inferno`, then look at `tools/shot_melee.gd -- <dir> shock_baton mech=inferno`.

## Redrawn specials: effects sized to the PixelLab mechs (2026-12-16)
The 12 mechs with PixelLab sheets got new pictures for their specials (the parent: the old ones no longer fitted
the new designs and sizes; the example was Leviathan's shield, a small plain circle). Colossus, Glacior and the
Riftborn keep their old effects until they are redrawn. All drawn in code, sized from `player.tall()`.
- `scripts/special_art.gd` (SpecialArt, made by `player._art(kind, opts)`): ripper, crater, storm, fangs, burst,
  phoenix, slash, decoy, rifttear, eruption, scorch. `special_fx.gd` is kept for bosses and the old mechs.
- `scripts/shield_art.gd`: the body-fitting shell for BULWARK (Ironclad) and AEGIS (Leviathan). Made once per
  sheet (in `player.setup`, so no stutter): idle + walk frames overlaid, grown 9 sprite pixels, honeycomb fill,
  white rim. `player._draw_overlays` draws it; it pops on, flares when it stops a hit (`shield_flash`), blinks in
  its last second. Sheets that are not in sprite_defs fall back to the old circle.
- What changed in play (numbers in mechs.gd, all guesses until playtested): GROUND RIPPER reach 360 -> 500
  (RIPPER_REACH); AFTERBURNER DASH ends in a sonic boom (DASH_POP_*, `player._dash_pop`) and leaves ghost copies;
  STORM CALL strikes 5 robots (STORM_TARGETS); TWIN FANG leaves venom (`enemy.poison`, a green burn, FANG_VENOM);
  BULWARK's clang does 2 and knocks down (BULWARK_*); AEGIS's burst does 5 within 380 (AEGIS_*, was 2 within 260);
  PHOENIX RISING is one ring (PHOENIX_*, 5 + burn) instead of two explosions, and the mech hops; GHOST PROTOCOL
  leaves a hologram (group "decoys": `enemy._nearest_player` treats it like a mech, robots swing at it; bosses and
  Riftborn ignore it) and ends in a blade flash (GHOST_FLASH_*, `player._ghost_flash`); ERUPTION (the HUD's old
  FIRE WAVE) leaves the road burning for SCORCH_TIME (`player._update_scorch`). CRATER SLAM, LIFE DRAIN and RIFT
  STORM only look different. Special ids in the save and code are unchanged ("shockwave", "iron_wall", ...).
- Check: `godot --headless --path . --fixed-fps 60 --quit-after 1700 -s tools/test_specials.gd`; with a display and
  `-- <folder>` it also saves pictures of every special.

## Colossus: PixelLab, drawn at Titan size (2026-12-16, branch build-colossus-pixellab)
- The designer's pick, concept B (docs/concepts/remaining_five/colossus_B.png): wide, heavy walker, amber-brown plates on black
  steel, big grey fists. Recipe as Leviathan / Rift Titan: tools/pixellab/mech_colossus/concepts/base_redraw.png is the concept
  padded onto a 200 px canvas and cleaned with one `edit_image_pro_flash` (a native `create_image_pro` redraw came out a different,
  smaller mech and was dropped). idle (4), walk (8), jump (4) and hurt (4) are `animate_image_pixminimax` takes of it
  (raw/, side "east", 1 generation each, frame 0 = the picture); poses/ are single `edit_image_pro_flash` edits (0 the picture,
  1 fist back, 2 half thrust, 3 full thrust, 4 cross, 5 arm up, 6 arm forward high, 7 arm down forward, 8 fist overhead) from seeds 21/33
  and, for 1, 4, 5, 6, 8, a redo with "change ONLY the front arm ... the other arm (orange, at the back left) must stay" (the first
  takes moved the far arm or grew a third arm, same trap as Rift Titan). Layout in pack_pixellab PACKS "mech_colossus" is Rift Titan's (jump uses takes 3 and 4).
- Sheet 208x200, ox 80, "prescaled" 1.3 (like Leviathan), sprite_defs "mech_colossus". legs/ = `tools/prep_legs.gd -- mech_colossus 100`.
- The concept had a twin cannon painted on the hull (parent, 2026-12-16: no remains of it). The game draws the equipped gun, so `tools/strip_cannon.gd` erases the barrels, then `tools/erase_mount.gd` removes the rear drum and block too (position from mounts.json); mount_off (0,-40) seats the gun on the bare shoulder
  from every source frame (hurt frames are shifted 18 px) and keeps the rear drum and block as the swivel mount; run it on fresh
  copies of raw/ (it is not idempotent-safe on already stripped frames, which is harmless but pointless).
- Anchors are measured, not guessed: `tools/find_fist_marks.gd` matches the near fist and writes marks.json (cuff = 14 px behind
  the fist on the line from the shoulder; OVERRIDE holds poses 1, 3, 6 set by eye) with overlays in marks_check/;
  `tools/find_mount.gd` matches the mount block per frame and writes mounts.json (overlays in mounts_check/). sprite_defs
  "mount_off" (0, -14) sinks the gun into the block. The melee weapon is on the RIGHT arm (the near arm facing right).
- Not changed: the ground pound keeps its gameplay (reach 400); it now also cracks the road (player `_art("crater")`). TALL_OF colossus 340.
- Review pictures: docs/concepts/remaining_five/colossus_contact_sheet.png, colossus_ingame_right.png / _left.png (tools/shot_mech_lr.gd).
- PixelLab spend: 110 generations (6 base redraw + 10 for the dropped native try, 4 takes at 1 each, 16 pose edits at 6 each: 8 first takes, 5 redone front-arm poses, 2 wind-up tries, 1 spare). Concept phase was 60 more.
- The platform has grime (draw_platform._grime: speckle, drip streaks, rust, chips); `tools/clean_hurt.gd` clears the slivers of the old magazine left in the hurt frames. Order: ... erase_mount, clean_hurt, draw_platform, paste_head, fix_tear, pack.
- Weapon platform (parent, 2026-12-16: redraw the old magazine as a mount that lifts the cannon above Colossus, like Rift Titan): `tools/draw_platform.gd` draws a clean turntable on a pillar on every working frame at the mounts.json spot (after erase_mount); sprite_defs mount_off (0,-10) seats the gun on it. First pass drawn in code, not by PixelLab; a PixelLab-drawn one is the alternative. NOTE: run `godot --headless --path . --import` after packing before screenshotting, or the window shows the old sheet.
- Pose 3 (full thrust): the edited picture lost the visor and head (they sit in the chest in the base picture), so `tools/paste_head.gd` copies them from the base picture onto the working frame AFTER strip_cannon and erase_mount (one extra edit, 6 generations: about 116 in all). Pose 6 had a vertical tear (gap + dotted line) mended by `tools/fix_tear.gd`. Order to rebuild: copy raw to the working folders, strip_cannon, erase_mount, prep_legs, paste_head, fix_tear, pack.
- Not playtested or tablet tested; strike timing/hit boxes use the standard Titan numbers (mechs.gd colossus stats unchanged).

## Glacior: PixelLab, drawn at Titan size, cannon on the FAR shoulder (2026-12-16, branch build-glacior-pixellab)
- The designer's pick, concept B with the cannon on the shoulder away from the camera (docs/concepts/remaining_five/glacior_B_farshoulder.png).
  tools/pixellab/mech_glacior/concepts: padded200.png (concept scaled to 186 tall on a 200 canvas) -> base_redraw.png (one `edit_image_pro_flash`)
  -> nocannon.png (a second edit: "remove the cannon completely ..."). Everything else is made from nocannon.png, so unlike Colossus there
  is no painted cannon to erase (poses where the arm crosses the barrel would have been hard to cut out). idle 4, walk 8, jump 4 and hurt 4
  are `animate_image_pixminimax` takes; the 8 strike poses are single edits ("change ONLY the front arm ... exactly two arms"), pose 4 redone
  because the first cross punch pointed back at the body. Hurt uses takes 2 to 4 (take 1 has a red flash). Pack layout "mech_glacior" in
  pack_pixellab.gd is Colossus' (hurt [2,3,4]). Sheet 184x200, ox 64, prescaled 1.3, TALL_OF glacior 330.
- Anchors are in tools/pixellab/mech_glacior/anchors.json (fist template, shoulder, mount template/point, platform settings); `find_fist_marks.gd`
  and `find_mount.gd` now read it (defaults are Colossus'; their json keys are integers). marks.json cuffs: no manual overrides were needed.
- NO platform on Glacior (parent, 2026-12-16: it did not look right): the gun sits straight on the bare far shoulder. draw_platform.gd still has the "ice" palette and anchors "platform" settings if one is wanted later. The mount per frame comes from mounts.json (template = the far shoulder and visor); mount point moved to the FAR shoulder top (130,46) on 12-16 (it was over the head); sprite_defs "gun_behind": true draws the gun BEFORE the body so the head and shoulder cover its rear (parent, 12-16: "behind the head"; player.gd reads it, other mechs unchanged), mount_off (0,-20) seats it.
- Rebuild order: copy raw/ into the working folders (poses/0 = nocannon.png, 1 back, 2 half, 3 thrust, 4 cross2, 5 upbehind, 6 fwdhigh,
  7 down, 8 overhead), prep_legs 108, find_fist_marks, find_mount, pack_pixellab only=mech_glacior, then `--import`.
- Not changed: the Blizzard special and the Frozen Set keep their old effects (not redrawn yet, only this sheet). Not playtested.
- PixelLab spend: about 142 generations (base 6, first cannon take of takes+poses 4+48 thrown away, cannon removal 6, takes 4, poses 48, cross redo 6; concepts were 60 more).

### Titanfall (Colossus, 2026-12-16)
Colossus's special (id still "ground_pound") is TITANFALL, built once its PixelLab sheet was in (the parent chose to
wait for the sheets, and asked for the erupting rock to be textured like PixelLab art, not flat shapes).
- `scripts/rock_art.gd`: 6 slab pictures and 4 flying chunks painted once in code (`warm()` in `player.setup`):
  lit face / shadow face at a ridge, strata, chips, grain, stepped dithered colours, dark outline, a strip of
  road surface on top (some with road paint), a hot edge where it broke off.
- `special_art.gd` kind "titanfall": a crater of broken rings with a molten middle, glowing cracks, shock rings,
  dust, 22 slabs that rise out of the road leaning outwards (sheared pictures, only the risen part shown), chunks
  on arcs. Damage 6 -> TITANFALL_DAMAGE (8), same area; robots (not bosses) are thrown up (TITANFALL_TOSS).
- Layers (the parent, 2026-12-16): three SpecialArt nodes so the mech stands IN the picture. "titanfall_ground" (crater and
  cracks, z_index -1) lies under the mech; "titanfall_back" (far slabs and dust, sort_shift -2) is behind it; "titanfall"
  (shock rings, pressure dome, near slabs and dust, flying rocks, sort_shift +2) is drawn over it.
- Rule for the remaining specials (Glacior, Shivertail, Voltwing, Dreadblaze): build when their sheet merges, and
  bake textured pictures like this rather than drawing flat polygons. `tools/test_specials.gd -- <folder> only=<mech>`.

### Shivertail (PixelLab, 2026-12-16, branch build-shivertail-pixellab)
Shivertail's sheet (art/mech_shivertail.png) is PixelLab art from the approved concept B, drawn at about Dreadferno's on-screen size
(sprite 134 px tall on a 256 picture at size 1.2, so it can evolve later). Same creature pipeline as Dreadblaze: concepts/padded256.png -> edit_image_pro_flash
redraw (concepts/base_redraw.png) -> animate_image_pixminimax takes (tools/pixellab/mech_shivertail/{idle,walk,jump,hurt,jab,jab2,upper}, roar for the head) ->
four head edits (heads/: 0 level, 1 down, 2/3/4 up 25/50/75; the "down" head is only slightly lowered) -> pack_pixellab.gd PACKS "mech_shivertail" (frame 256x204, feet at x 143).
Swoosh frames are skipped; HEAD_BOX_OF / HEAD_LEFT_OF / MOUTH_PX_OF hold its head box and mouth points. The frost breath, freezing claws, double jump and Blizzard Dash are code and unchanged.
The old painted sheet (make_sprites _ally_frame) is no longer used for it. Check with tools/shot_mech_lr.gd (mech=shivertail).

### Dreadblaze (PixelLab, 2026-12-16, branch build-dreadblaze-pixellab)
Dreadblaze's sheet (art/mech_dreadblaze.png) is now PixelLab art from the approved concept A recolour 2 (tools/pixellab/dreadblaze/concept_a_recolour.png,
Dreadferno's colours with purple rift veins). Pipeline: concept padded to 256 (concepts/padded256.png) -> edit_image_pro_flash redraw (concepts/base_redraw2.png,
the base for every take) -> animate_image_pixminimax takes (tools/pixellab/mech_dreadblaze/{idle,walk,jump,hurt,jab,jab2,upper}, originals in raw/) -> four head
edits of a roar frame (heads/: 0 level, 1 down, 2/3/4 up 25/50/75) -> pack_pixellab.gd PACKS "mech_dreadblaze" (same creature layout as Dreadferno, frame 256x236, feet at x 141).
Strike swoosh frames are skipped (the game draws its own claw slash), so jab/jab2/upper pick clean frames and repeat the last. HEAD_BOX_OF / HEAD_LEFT_OF / MOUTH_PX_OF
hold Dreadblaze's head box and per-angle mouth points; its walk head bob is clamped (the tracked patch slipped by 14 px). mechs.gd: no "art" scale any more (the sheet is drawn at full size), size 1.6 = about 1.5x Dreadferno.
The old painted sheet (make_sprites _blaze_frame) is no longer used. Check with tools/shot_mech_lr.gd (mech=dreadblaze) and tools/test_evolution.gd.
Not redrawn: the Blaze Beam / Blazing Breath effects (unchanged, code-drawn); evolution_show.gd draws the new sheet at its own zoom (not re-checked by eye).

### Blaze Lance and Supernova (Dreadblaze, 2026-12-16)
Dreadblaze's special (id still "blaze_beam", same numbers) redrawn once its PixelLab sheet was in.
- `flame_art.gd`: flame tongues and a repeating beam strip painted once in code (stepped, dithered fire colours, dark
  red outline), warmed in `player.setup`.
- BLAZE LANCE: `player_shot._draw_blazelance` lays the strip along the beam (texture_repeat on the pooled shot, set in
  `fire`), scrolled away from the jaws, with a spiral of sparks, embers and rift lightning. `special_art` "roadfire"
  burns along the lane under it. The redrawn creature's jaws are above the robots' heads, so "blazebeam" has
  `"ground": true` in player_shot.KINDS: it hits robots standing under the beam (before this it flew over them).
  Blazing Breath ("blazefire") has the same flag: fired level it missed robots closer than about 400 units (aim
  assist only bent it down onto the far ones). Aimed up, both still fly over ground robots.
- Reach (the parent, 2026-12-16: right across the playing area): a pulse travels speed x life (3200 x 0.45 = 1440
  units, wider than the normal 1280 screen). `player_shot.lance_reach(game)` is the screen width at the current
  zoom, and `fire` stretches a blazebeam pulse's life to cover it, so it also crosses the wider kaiju fights.
- SUPERNOVA (when the beam ends, `player._fire_wave`): "supernova_back" (far flames, behind the creature) and
  "supernova" (near flames, see-through shock rings and embers, over it); the burning road is the existing "scorch"
  (z_index -1, under it). Damage, reach and burn are Inferno's Eruption numbers, as before.
- `tools/test_specials.gd` skips to the end of the beam for the Supernova. Not playtested or measured on the tablet.

### Thunder Dive redrawn (Voltwing, 2026-12-16)
Voltwing's special (id "thunder_dive", same DIVE numbers) redrawn once its PixelLab sheet was in. `player._thunder_strike`.
- `special_art.gd`: "thunder_ground" (rings and a web of arcs crawling through the road, z_index -1, under the
  creature), "thunder_back" (the pillar's wide glow, behind it) and "thunder" (see-through core, bolts down the
  pillar, shock arcs off both wings, sparks, and an arc to every robot it struck, passed in `points`; over it).
- `tools/test_specials.gd` brings the dive down early to check and picture the strike. Not playtested.

### Glacier Rush (Shivertail, 2026-12-16)
Shivertail's special (id still "blizzard_dash", same ICE_DASH numbers) redrawn once its PixelLab sheet was in.
`player.try_special` and `_update_ice_dash`. Uses ice_art.gd, like Absolute Zero.
- `special_art.gd`: "frost_ground" along the dash (under everything), "glacier_ridge" twice (taller back row of ice
  spikes behind the lane, shorter front row before it; each spike springs up as the creature passes), "rush_bow"
  (frost arcs at its nose, streaks and snow; follows it), and an "icecrystal" pair round every robot it freezes.
- Frosty after-images of the running creature (player.dash_ghosts, drawn in the pose it is in).
- Not playtested or measured on the tablet.

### Absolute Zero (Glacior, 2026-12-16)
Glacior's special (id still "blizzard", same numbers: BLIZZARD_RANGE / FREEZE / DAMAGE) is ABSOLUTE ZERO, built once
its PixelLab sheet was in. `player._blizzard`.
- `ice_art.gd`: crystal and frost-patch pictures painted once in code (lit and shadow facets, dithered blues, glint,
  dark outline), warmed in `player.setup`.
- `special_art.gd` kinds, layered by the parent's rule (ground effects under the mech, bursts over it):
  "frost_ground" (frost patches racing over the road, z_index -1, lasts as long as the freeze), "abszero" (crystal
  fan flaring from the mech's back, frost walls rolling both ways, ice needles along the road, snow; sort_shift +2),
  and "icecrystal" (two per frozen robot, back half behind it and a see-through front half over it; follows the
  robot and goes when it thaws or is shattered).
- `enemy.ice_crystal` hides the plain ice block while a crystal is round the robot. Flyers keep the block (they
  freeze in the air); bosses are still only chilled.
- Not playtested; up to 20 extra crystal nodes in a 10-robot co-op fight, not measured on the tablet.

### Voltwing (PixelLab, 2026-12-16, branch build-voltwing-pixellab)
Voltwing's sheet (art/mech_voltwing.png) is PixelLab art from the approved concept B, about Dreadferno's body size (128 px tall body on a 256 picture at size 1.25;
the spread wings make it taller). Same creature pipeline as Dreadblaze and Shivertail: concepts/padded256.png -> edit_image_pro_flash redraw (concepts/base_redraw.png) ->
animate_image_pixminimax takes (tools/pixellab/mech_voltwing/{idle,walk,jump,hurt,jab,jab2,upper}; roar for the head) -> four head edits (heads/: 0 level, 1 down, 2/3/4 up 25/50/75) ->
pack_pixellab.gd PACKS "mech_voltwing" (frame 256x252, feet at x 94; tall because the jump and uppercut frames have the wings up). The jump is the wings-up frame then the
horizontal glide frame (jump [2, 3]); swoosh frames are skipped. The lightning spit, shock claws, glide and Thunder Dive are code and unchanged.
The old painted sheet (make_sprites _ally_frame) is no longer used. Check with tools/shot_mech_lr.gd (mech=voltwing) and tools/shot_dreadferno.gd (copy with the name changed).

## Pinned gun pivots and mech mount points (2026-12-16)
The designer pinned, by comment on sheets (docs/concepts/idle_placement/), (1) the pivot of every picture gun and (2) the attachment point on each mech.
- player.GUN_ART "pivot" is now the grey mount block under the gun (the saw: its blade hub), so the gun turns about its block and the barrel can sit above the pivot. "shift" is (0, 0) for every picture gun. "core" (void_warper, nuke_cannon) is the picture pixel their glow effects are drawn on. player.gun_barrel_vec gives pivot to muzzle including that height, and muzzle_offset / the drawing both use it.
- Each mech's attachment point is sprite_defs "mount_off" (game units, y up, divided by the mech's size for non-prescaled sheets because gun_pivot multiplies by _attach_k). Pinned values (idle frame, game units from the feet, x forward / y up): rustback (-26.5, 195.5), sparrow (-13.5, 199.5), grunt (-28, 189), stormcaller (-14, 196.5), viper (-31, 184), ironclad (-23, 204.5), medic (-38.5, 210), phoenix (-16, 196), specter (-27.5, 194.5), colossus (-57, 361.5, on its platform, which did not move), leviathan (-11, 282), rifttitan (18.5, 345.5), inferno (-7, 187), glacior unchanged (104, 274).
- Check: tools/shot_idle_sheet.gd (blaster on every mech) and tools/shot_idle_attach.gd (no guns). Code-drawn guns (no picture) now sit on the same points, plus LOOK_LIFT.

## Code-drawn weapons removed (2026-12-16)
Every gun (`Player.GUN_ART`, 26) and melee weapon (`Player.MELEE_ART`, 9) is a PixelLab picture, so the old code-drawn
versions were deleted: the gun looks and helpers in `player._draw_gun` (rack, void, fang, nuke, fusion, rifle, tube...),
the code-drawn melee fallback in `_draw_melee_weapon` (and `_draw_rift_axe`, `_draw_flame_blade`), and the drawn
icons in `menu.GunIcon`. What still draws over the pictures: Void Warper / Nuclear Cannon glows, the Mythical aura,
muzzle flash, swing trail and the Buzz Cleaver teeth. The Colossus weapon platform is drawn by tools/draw_platform.gd (kept).

## Weapon reach and close-range damage (2026-12-16)
The parent: shots "stop dead" and were too short for the PvP arena. Rules in `player_shot.gd` KINDS:
- `edge`: the shot ignores `life` and flies until it hits something or leaves the playing area
  (`main.shot_edges()`: what the camera shows in a stage, the whole deck in PvP; `EDGE_MARGIN` past it, never
  longer than `EDGE_LIFE`). Rockets and nukes blow up AT the edge instead of in mid-air. Bolts, bullets, zap,
  laser, plasma, saw, rail, frost lance, rockets, missiles, nuke, Voltwing's spit.
- `screen`: a beam whose pulses live long enough to cross the screen (Dread Beam, Rift Lance, Blaze Lance;
  `lance_reach`, the whole arena in PvP).
- `fade`: fades out over the last `FADE_PART` of its life (spread, sonic, shotgun shell, acid).
- `close`: `[[distance, damage], ...]`: more damage when the shot has flown no further than that
  (`travelled`). Shotgun 3 / 2 / 1 at 150 / 300 / beyond; flamethrower and frost sprayer 2 inside 130;
  Inferno Cannon 3 inside 160.
- Reaches (game units): spread 900, sonic 800, shotgun 520, acid 450, flame and frost 300, Inferno Cannon 400,
  Frost Breath 400, Inferno Beam and Void Warper 1000, Fire Breath 700. Blazing Breath unchanged (the parent).
- `main.SHOT_POOL_SIZE` is 96 (was 48) because edge shots live longer in the arena.
- All numbers are guesses, not playtested. Check with
  `godot --headless --path . --fixed-fps 60 --quit-after 4000 -s tools/test_weapon_range.gd` (add `-- pvp` for the arena).

## Painted shot pictures (2026-12-16)
The parent picked all ten concepts on `weapon_fx_concepts_1.png`. `scripts/shot_art.gd` paints them once in
code (colour bands, dithering, dark outline; 1 pixel = 2 units, facing right, each with an anchor at the
shot's head) and `main.gd` warms them when the shot pool is built. `player_shot.TEXTURED` lists the kinds
that use them and `_draw_textured` flips the canvas for a shot flying left and turns it to the aim:
bolt, bullet, shell, rocket and homing (2 exhaust frames), plasma and acid (2 frames), rail, laser (a
repeating strip plus a tip flare, so the node's texture_repeat is on for it), and flame / inferno / frost as
`PUFFS` stages from white-hot to smoke that each puff steps through over its life (frost carries ice shards).
Round 2 (concepts 11 to 15, `weapon_fx_concepts_2.png`): spread, sonic (grows as it travels), saw (3 spin frames), zap
(3 lightning frames) and grenade (tumbles, 2 fuse frames). The Mythical guns and the breaths keep their own code drawings.
Look at them with `godot --path . --rendering-driver opengl3 --fixed-fps 60 --quit-after 400 -s tools/shot_weapon_fx.gd -- out.png`.
**Shots start at the muzzle tip (2026-12-16, the parent: effects came out of the back of the cannon).** A mech's
shot is spawned 36 units BEHIND the muzzle (player.try_fire, so a robot in its face is still hit) and the painted
pictures have long trails, so they showed over the gun. `player_shot.start_back` (passed through
`main.fire_player_shot`) is that distance: `ShotArt.draw(..., max_back)` cuts the picture off at the tip until the
shot has flown clear, and `_tail()` does the same for beam tails (laser, Inferno Beam, Void Warper, frost lance).
Hit checks are unchanged. Look with `tools/shot_muzzle.gd -- out.png gun,gun,gun [mechs] [frames after firing]`.
The laser's beam lingers for about a third of a second, long enough for the gun to bob or the mech to walk away
from it, so it is TETHERED (`player_shot.TETHER_TAIL`, `_muzzle_now`): while its tail still reaches the gun the
beam moves with the muzzle tip, and it flies free once the tail has left (or the mech turns round).

## Controller order (co-op, 2026-12-17)
The user asked that the first controller connected is always player 1 (the designer loves being P1).
- pad.gd keeps `order`: controller numbers in the order they were switched on. Ones already on when
  the game starts come in the device's own order (sorted numbers). A pad that switches off keeps its
  place, so a sleeping pad that wakes with the same number is still first.
- `Pad.in_order(pads)` sorts any list of controllers that way; main._assign_controllers and
  menu._team_side_of use it.
- One controller in co-op still goes to player 2 (player 1 has the keyboard / touch). When a second
  one comes on and P1 has none, the first controller moves to P1 and the new one goes to P2
  (banner "P1 = FIRST CONTROLLER"). A P1 pad that sleeps and wakes does not trigger that swap.
- Test: tools/test_coop.gd (fake numbers 5 then 3 in Pad.order).
- Not tested on the tablet: Fire OS may number a reconnected Bluetooth pad differently.

## Garage controller UX (2026-12-18)
The HANGAR / MECH SHOP (menu.show_hangar) is controller-first (user, 2026-12-18). The grid is 6 wide and its box height is
sized from the screen so the bottom row and its names always fit. The controller highlight starts on the selected mech
(button meta "pad_first", honoured by Pad._first_button) and has explicit focus neighbours (rows wrap, up from the top row
is BACK, down from BACK is the picked mech, right from the last column is BUY / RECRUIT). A (or a tap) on an owned mech
selects it and the highlight stays there; there is no SELECT button. On a mech you do not own, A moves the highlight to BUY.
The details on the right follow the highlight (no rebuild of the grid, so focus never jumps).
2 players: the yellow highlight is player 1's; player 2's controller (menu._team_side_of == 1) moves a blue ring
(menu._hangar_p2_input; A selects via Profile.select_p2_mech, B goes back) and P1 / P2 tags sit on the tiles. The right side
shows player 1's mech over player 2's, both compact. Check with
`godot --headless --path . --fixed-fps 60 --quit-after 600 -s tools/test_garage_nav.gd` (add a folder after `--` and drop `--headless` for screenshots).

Follow-up (2026-12-18): in the garage B on Dreadferno / Dreadblaze opens the EVOLUTION QUEST, and down from BACK goes to the top-left tile.
The ARMOURY works the same way (focus-driven details, no rebuild on focus move): A on an owned gun = PRIMARY, B = SECONDARY
(menu._input), A on a melee weapon equips it; the highlight stays on the tile. Primary tile is gold, secondary blue. Touch taps only preview.

Follow-up 2 (2026-12-18): B ALWAYS goes back. The second action is X: in the garage X on Dreadferno / Dreadblaze opens the EVOLUTION QUEST, in the armoury X on an owned gun = SECONDARY (A = primary). The armoury grids are 6 / 5 wide with box height fitted to the screen (menu._armoury_tile_h) and the focus order is BACK, GUNS tab, grid; left / right between the GUNS and MELEE tabs (menu._armoury_nav).

Follow-up 3 (2026-12-18): the right-hand side of the HANGAR and ARMOURY always shows what is SELECTED (mech cards, P1 over P2 in co-op; primary / secondary gun cards; the equipped melee weapon) plus a small strip for the highlighted item with its actions. Y (or the DETAILS button) opens a full detail pop-up over the dimmed screen (menu._detail_popup, meta "detail"); Y again, DONE or B closes it and the highlight returns to the tile. A = select / primary / equip / buy, X = evolution quest / secondary, Y = details, B = back. Test: tools/test_garage_nav.gd.

Controller button icons (2026-12-18): every controller hint in the game uses Ui.ButtonBadge (ui.gd): A green, B red, X blue, Y yellow circles, other keys (LS, RS, LB/RB, START, D-pad) grey pills. Helpers: Ui.pad_hints([[key, text], ...]) for a row, Ui.badge_button(button, letter) for a badge inside a button. Used by the garage, armoury, Team Hangar, loot box room and the in-stage help line (main.pad_help_row). New hints should use these, not letters in text.

## Armoury AMMO tab (2026-12-19)
Third armoury tab (menu.gd `_show_ammo_armoury`, LB / RB step through GUNS, MELEE, AMMO). One tile per row of `Weapons.AMMO`
(name, save key, gun flag, pack, price); `Profile.buy_ammo / ammo_usable / ammo_count` are generic, `buy_cores` calls them.
Add a row to `Weapons.AMMO` for a new ammo type. A future "limited" mode can make every gun carry a row. Controller: X on a
buyable Mythical gun buys it, and the X-badged button in a Y pop-up (BUY, SECONDARY) is pressed by X (`_x_button`).
Not run in Godot yet (written in the cloud): check by hand.

## Santa hats (PvP option, 2026-12-19)
- PVP OPTIONS has a SANTA HATS switch (Profile.pvp_opts().hats, default off; main.pvp_hats). With it on, every mech in the PvP arena wears a Santa hat.
- `scripts/santa_hat.gd` draws it in code (red cone with shading, fur band, bobble that sways) at the end of `Player._draw`, in the mech's own transform, so it flips and squashes with the body.
- Where the head is: `Sprites.head_top(sheet, anim, frame)` finds the highest solid row (a head's width) of the current frame, cached per frame, so it follows each mech's own head. The PixelLab creatures (spiky backs) use their per-frame jaw point (`_pixellab_mouth`) instead.
- Check: `godot --path . --rendering-driver opengl3 --quit-after 400 -s tools/shot_santa_hats.gd -- <out> first=0` (needs a display; first=0/5/10/15 shows 5 mechs at a time). Not playtested on a tablet; hat sizes and positions are judged from screenshots only.
