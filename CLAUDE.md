# Mech Brawler - project context for Claude

**Read [AGENTS.md](AGENTS.md) first.** It holds the working practices: feature branches and
pull requests (main is protected), branch naming, no secrets or personal names in this
public repo, SDK/JDK versions, generated assets only, tablet performance and save safety.

A single-player mech brawler designed by a child (the user's son) and built by the user
with Claude's help. The user has never built a game before: explain steps plainly, give
exact click-by-click instructions for anything done outside the code, and keep each step
small enough to be playable.

## Platform and tech
- Engine: Godot 4.7 (standard build, not .NET), GDScript, 2D, GL Compatibility renderer.
- Target device: latest-generation Amazon Fire tablet. Sideloaded Android APK, landscape,
  touch controls, fully offline. Budget hardware, so aim for a smooth 60 FPS (30 FPS minimum
  in the busiest scene), small textures, capped particles, object pooling for bullets/debris.
- Development happens on the user's high-end Windows PC (press F5 in Godot). The PC cannot
  predict tablet performance, so test on the real tablet early and often.
- Design resolution 1280 x 720, stretch mode canvas_items, aspect expand (the tablet is taller
  than 16:9, so backgrounds must extend beyond the 720 px design height).
- No ads, no real-money purchases, no online features, no accounts. Safe for a child.

## Game design (agreed)
**Format:** 2D side-scrolling brawler with depth lanes, in the spirit of Streets of Rage and
Double Dragon, with run-and-gun elements. Stages with 3 sections each, screen locks while
enemies are present, a boss at the end of each stage. Version 1: 6 to 8 short stages.
Original characters, enemies and names only (no copying existing games).

**Art direction:** higher-definition, more modern and realistic pixel art than Contra III.
Placeholder shapes first (current state); real art later. Claude cannot paint finished sprite
art, but can turn photos of the son's paper drawings into sprites (cut out, clean up, pack into
sheets) and animate them with cut-out animation. Drawings work best as separate parts (body,
arms, legs, weapon), dark outlines on white paper, side-on, facing right.

**Lane rule (most important):** attacks and projectiles only connect when attacker and target
are in the same lane, within a small tolerance. Sprites lower on screen draw in front
(y-sort), and every character has a ground shadow.

**Controls (touch, landscape):** left thumb floating joystick (8 directions); right thumb
buttons: attack (3-hit combo), fire weapon, jump, special ability (cooldown ring), optional
weapon swap. Large tap targets. Keyboard (WASD/arrows, Space, J) for PC testing.
Game controller (Xbox layout, Bluetooth or USB, PC and tablet; added 2026-12-09): left stick/D-pad
move, RIGHT STICK aims and fires (full 360 degree analogue aim since 2026-12-10, clicks onto the 8 directions within Player.AIM_SNAP), RT fires straight ahead,
A jump, X punch, B special, LB/RB primary/secondary gun, Y swap, START pause (main.PAD_MAP).
Menus: D-pad/stick moves a yellow highlight, A presses, B goes back.
Touch: FIRE is also the right-hand aim stick (drag from its middle). PC keyboard: WASD move,
arrow keys aim + fire, or hold the right mouse button to aim at the pointer; 1/2 pick the gun.

**Economy:**
- Gold: main currency, buys mechs.
- Iron: crafting/upgrade material.
- Titanium: rare, needed for Titan mechs. Earned from bosses, hard missions, hidden areas,
  the daily-reward streak (e.g. days 3 and 7), and rare drops from defeated enemies.
- Everything in the shop that is not a mech or weapon is free (skins, colours, trails, emotes).
- Weapons come from loot boxes (earned in play, free). Duplicate weapons convert to iron.
  Exception (user, 2026-12-11: the designer was frustrated that Mythicals never came up): MYTHICAL
  guns can be BOUGHT in the Armoury (Weapons.BUY_COST, 20000 gold + 400 iron + 40 titanium (user), no level;
  Profile.buy_gun), and the MYTHICAL METER on the loot box screen (menu._mythic_meter) fills by one
  per box while a Mythical gun is still missing; box Weapons.PITY_BOXES (15) is always a Mythical gun
  the player does NOT have yet (Profile.open_loot_box, data.mythic_pity; a new Mythical empties it).
  Other boxes can still give duplicates (user: "only after the pity meter"). Saves made before this
  got a one-time gift on the home screen: pick a Mythical gun you don't have (data.mythic_gift, false
  only in old saves; Profile.gift_choices / claim_gift, menu._check_gift). Check with `godot --headless
  --path . --fixed-fps 60 --quit-after 600 -s tools/test_mythic_meter.gd`. Price and meter length are guesses.
- No weapons lie in the street or drop from robots and props any more (user, 2026-12-10): the
  Spread Blaster (Common) and the Rocket Launcher (Rare, id "rocket") are loot-box guns like the rest.
  The old street-gun code (player.pickup_gun, give_weapon) still works but nothing uses it; a creature
  (Dreadferno) never picks a weapon up (player.takes_weapons, pickup.STREET_WEAPONS).

**Mech tiers (3 Common, 3 Rare, 2 Legendary, 2 Titan, 3 Mythical, 4 Riftborn):**

| Tier | Mech | Style | Unlock |
|---|---|---|---|
| Common | Rustback | Balanced starter | Level 1, gold |
| Common | Sparrow-X | Fast and light, double jump | Level 1, gold |
| Common | Grunt MK1 | Slow and tough | Level 1, gold |
| Rare | Stormcaller | Electric, long range | Level 3, gold + iron |
| Rare | Viper Frame | Quick, high damage | Level 3, gold + iron |
| Rare | Ironclad | Heavy armour | Level 3, gold + iron |
| Legendary | Phoenix Prime | Fire, revives once per stage | Level 6, lots of gold or a code |
| Legendary | Specter Zero | Stealth, cloaking ability | Level 6, lots of gold or a code |
| Titan | Colossus | Huge health, slow, devastating weapons, ground-pound special | Level 10 + titanium |
| Titan | Leviathan | Balanced Titan with a shield dome | Level 10 + titanium |
| Riftborn | Dreadferno | Friendly kaiju: long flaming claws, fire breath, Dread Beam | Free once the rift is found |
| Riftborn | Shivertail | Frost raptor: freezing claws and breath, double jump, Blizzard Dash | Free once GLACIER RIFT is cleared |
| Riftborn | Voltwing | Storm creature: glides, lightning spit that chains, Thunder Dive | Free once EYE OF THE STORM is cleared |
| Riftborn | Dreadblaze | Dreadferno evolved: bigger, Blazing Breath, Blaze Beam that ends in a ring of fire | Finish the EVOLUTION QUEST |
| Mythical | Inferno | The designer's fire beast: fire wave special, double jump, set bonus | Level 10, 30000 gold + 10000 iron + 1000 titanium |
| Mythical | Rift Titan | The designer's tall, lean, fast Titan with Riftborn energy: Rift Storm special, double jump | Level 10, 30000 gold + 10000 iron + 1000 titanium |
| Mythical | Glacior | Ice titan: Blizzard special freezes the screen; Frozen Set with the Glacier Fang | Level 10, 30000 gold + 10000 iron + 1000 titanium |

Each mech has: health, speed, attack power, jump height, special ability, weapon slots.
Titan mechs are locked until level 10 and always require titanium.

**Codes:** player types a mech's name into a Codes screen (RUSTBACK, STORMCALLER, PHOENIX...). ARSENAL (the parent's testing code, 2026-12-13; Profile.ARSENAL_CODE) gives every loot-box gun and melee weapon.
Each code unlocks that mech once per player; one special code unlocks a Legendary. Invalid or
used codes show a friendly message. (The son wants easy early progression and a very powerful
legendary code.)

**Enemies:** grunts (melee), shooters (ranged), heavies (tanky), bosses with attack patterns.
About 6 on screen at once. Easy early on with generous drops, tougher later.

**Destructible scenery:** crates, barrels, signs (1 to 2 hits); vehicles, vending machines
(several hits or a special); breakable walls/pillars that open shortcuts; explosive barrels
that hurt enemies and the player. Broken objects drop items.

**Items:** gold coins, iron scraps, repair kit (health), energy cell (refills special),
loot boxes, titanium (rare).

**2-player co-op (DONE 2026-12-09, couch co-op on one screen):** the 1 PLAYER / 2 PLAYERS button
on the stage select (Profile.data.players, saved). In 2-player mode HANGAR becomes the TEAM HANGAR
(menu.show_team_hangar, user asked 2026-12-09): split screen, P1 left / P2 right, each side has
MECH / GUN 1 / GUN 2 lines changed with < >, and each controller drives its own side at once
(menu._input, same controller rule as a stage). Buying is in MECH SHOP (the 1-player Hangar).
Saved as p2_selected / p2_primary / p2_secondary ("" = player 1's); Profile.guns_for(pid),
equip_for(pid, ...), p2_mech(). Check with
godot --headless --path . --fixed-fps 60 --quit-after 600 -s tools/test_team_hangar.gd.
Controllers: two or more = one each (P1 also keeps keyboard/touch); one = P1 on keyboard/touch,
P2 on the controller; none = P2 joins when one is plugged in (main._assign_controllers,
assign_pads; P2's actions are "p2_jump" etc., controller only; main.pad_of keeps each player's
controller for the whole stage, so a pad that sleeps and wakes goes back to the same player).
SWAP (Y) steps primary -> secondary -> street gun (player.pickup_away puts a street gun away)
and says "P2: gun name" in co-op (fixed 2026-12-09: a street gun used to block SWAP). Defaults chosen for a child:
shared screen and camera (midpoint), the mechs can't get more than a screen width minus
LEASH_MARGIN apart, everything picked up is shared (one save), a knocked-out mech drops back in
next to its partner after RESPAWN_TIME (5 s) with full health, the stage is lost only when both
are down at once, and a downed partner gets back up when the boss dies. With 2 mechs in the stage
fights are harder (user, 2026-12-09, raised after a playtest): twice the robots per fight zone
(COOP_EXTRA_ENEMIES) arriving faster (COOP_SPAWN_GAP), up to
MAX_ON_SCREEN_COOP (10) at once; robots and bosses have twice the health (COOP_HEALTH) and do
50% more damage (COOP_DAMAGE). P1/P2 tags over the heads
(yellow / blue), P2's HUD panel top right. Check with
godot --headless --path . --fixed-fps 60 --quit-after 1500 -s tools/test_coop.gd.
Possibly a 3D "Mech Arena" style mode far in the future.

## Roadmap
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
   RIGHT ARM ONLY (the parent, 2026-12-12; dual wielding maybe later): a socket weapon always sits on the mech's right arm.
   The game flips the picture to face left, so facing right that is the NEAR arm and facing left the FAR arm. Sockets for
   idle/walk/jump/hurt are marked by hand in pack_pixellab.gd (NEAR_ARM, FAR_ARM; far arm hidden = drawn behind the body),
   saved as anim and anim + "@l" in art/<sheet>_sockets.json ([x, y, angle, behind]). With a socket weapon the combo is
   the WEAPON COMBO (sprite_defs wthrust / wswing / wsmash, picked frame by frame from several PixelLab takes because it often struck
   with the wrong arm; facing right the 3rd hit is an uppercut, facing left an overhead smash; sockets hand-marked too; and "_l" versions thrown with the far arm for facing left;
   player.socket_weapon, sprite_pose). Frame-by-frame check: tools/shot_melee.gd.
   ATTACHMENT POINTS PER FRAME (2026-12-12): pack_pixellab._match locks the idle and walk socket marks onto the same spot of the cuff
   as idle frame 0 (picture matching, both facings), and saves "hull" in the sockets JSON: how far the hull top moved in each frame,
   which player._hull_shift adds to gun_pivot so the shoulder gun rides the hull instead of floating still. Hull
   matching is done within each move (against its first frame), which keeps the walk steady. STRIKING ON THE MOVE: sprite_defs "waist"
   (row 80): player._walk_strike draws the strike frame's top over the walk frame's legs (Sprites.draw_rows), lined up by the
   body's middle either side of the cut (sockets JSON "waist", player._torso_shift); the baton and gun move with the top.
   Check: tools/shot_melee.gd -- <dir> shock_baton walk.
   SPARROW-X (2026-12-12, the parent picked design B: Rustback made leaner, white body, red plates, ice visor, twin back
   thrusters, calf boosters, longer fins; same size as Rustback, Common mechs match). PixelLab turned its character views to
   three-quarter, so every move is a v3 animation started from the concept picture (tools/pixellab/mech_sparrow/concept.png,
   given longer arms first so the punches read). Same layout and frame size as Rustback (sprite_defs mech_sparrow), PACKS /
   NEAR_ARM / FAR_ARM entries in pack_pixellab.gd (null = socket found automatically), FX_FOLDERS removes effects PixelLab drew
   in (a white swoosh on the hurt frames). Its facing-right 3rd baton hit is an overhead smash (PixelLab only raised the guard
   arm for an uppercut). Check: tools/shot_melee.gd -- <dir> shock_baton [walk] mech=sparrow.
3c. Sprites, version 1 DONE (now 10 mech sheets via LOOKS and 6 boss sheets via BOSS_LOOKS
   in make_sprites.gd): Claude-painted pixel-art sheets for Rustback and the
   Scrapper/Gunner/Bruiser robots, made by tools/make_sprites.gd (user chose "start with your
   own" on 2026-12-08). Later: better art from the son's drawings or a sprite pack, swapped in
   by replacing the PNGs (same layout, see sprite_defs.gd). Props are still drawn in code.
3d. DONE: Shooting weapons (2026-12-08): hold-to-fire button (L/C), arm blaster with heat
   and overheat, temporary pickup weapons placed in the stage (main.WEAPON_SPOTS) and dropped
   by robots/props: Steel Pipe (melee, 20 hits), Spread Blaster (3-way fan, 30 ammo),
   Rockets (explode, don't hurt the player, 6 ammo). The Steel Pipe pickup was REMOVED (user, 2026-12-09:
   "a bit annoying"); nothing places or drops it now, the player.gd pipe code is unused. Shots chip enemies (enemy.take_shot)
   without stunning; melee stays the way to knock down. Rustback sheet has shoot frames.
Overnight 2026-12-08/09 (user approved 4, 5, 7 and the weapons pass "without needing to stop
and ask"): all DONE, see below. Step 6 (tablet) deliberately skipped for now.
4. DONE: Bosses (boss.gd: 6 bosses, attacks punch/charge/missiles/slam/summon, telegraphed,
   angry below half health, HUD boss bar), boss zone at the end of each stage
   (Stages.BOSS_X), stage-clear panel with gold bonus, XP, loot box; KO and pause panels.
5. DONE: Save file (profile.gd autoload "Profile", user://save.json), XP levels, main menu
   (menu.tscn): stage select, Hangar (10 mechs, buy/select), Codes, reset. 10 mechs with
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
   ground quake, chain zap, spin). A street pipe takes over until it breaks. In co-op player 2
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

## Code layout (scripts/)
- audio.gd: autoload "Audio". Audio.play("name", pitch, db) for effects (names in SFX_NAMES,
  must match make_audio.gd), Audio.play_music(track) / stop_music() / duck(on) for music.
  Buses "Music" and "SFX" are made in code. 12 pooled AudioStreamPlayers (VOICES) and per-sound
  RULES (max copies, min gap, dB, pitch wobble) keep the voice count low for the tablet.
  Volumes are device-wide in user://settings.cfg (not in the save slots); Ui.settings_panel()
  is the SETTINGS pop-up (menu home button and the pause screen): volume sliders plus an IN-GAME MUSIC switch (Audio.game_music; off = no stage/boss music, menu music still plays, user asked 2026-12-09). Ui.button() plays "click".
  The user's audio brief: upbeat energetic title tune, stronger guns sound bigger (Weapons.SOUND_POWER
  by rarity + "heavy_thump" for legendary/big-recoil guns), footsteps ("step", pitch/volume by
  mech size in player._process), tinkling coins, a healing sound for repair kits.
  Sound tables: Weapons.SOUNDS (gun -> sound), Player.SPECIAL_SOUND, Main.PICKUP_SOUND,
  Prop.MATERIAL (wood/metal/stone _hit/_break). Scripts that use Audio can't be preloaded by
  a -s test script (autoloads aren't registered yet at compile time): load() them at runtime.
- Scenes: menu.tscn (menu.gd, the main scene) and main.tscn (main.gd, one stage).
  Profile.current_stage picks the stage; main.tscn run alone plays stage 1.
- profile.gd: autoload "Profile" (project.godot). 3 save slots user://save_N.json (Profile.slot,
  load_slot, new_game_in refuses a filled slot, delete_slot; title screen only deletes after a
  confirm). Old user://save.json migrates to slot 1; user://last_slot.txt picks the slot for
  F6 runs. data dict saved as JSON; add(), add_xp(),
  buy_mech(), redeem_code(), open_loot_box(), equip(slot, id), claim_daily(), stage_cleared().
  `testing = true` stops it reading/writing the real save (set it in test scripts!), or point
  save_prefix / old_save / last_slot_file at test files (set them in _process, after
  Profile._ready). Running main.tscn without that autosaves to the REAL last-played slot.
  Saves via a .tmp file + rename; also saves on window close / app pause. Autosave points in
  main.gd: stage start, end of each fight zone, boss arrival, boss death, clear/KO.
  menu.gd starts on a title screen of 3 slot cards (PLAY + small delete, or NEW GAME); Profile.in_session skips the title when returning from a stage.
- world.gd / world_map.gd / story.gd: the world map (regions, pins, route; menu.show_stages builds the screen)
  and the story scenes (pictures drawn in code, the kaiju in story.gd Art._kaiju).
- chest_opening.gd: the loot box opening show (ChestView = one drawn chest, used by menu.show_loot).
- mechs.gd / weapons.gd / stages.gd: data tables (mechs + specials + codes, guns + loot odds,
  stages + waves + themes + scenery). boss.gd has the BOSSES table.
- ui.gd: label(), button(), panel() helpers for menus/pop-ups (PROCESS_MODE_ALWAYS buttons).
  emulate_mouse_from_touch is ON so GUI buttons work on the tablet; touch_controls.gd ignores
  mouse events with device == InputEvent.DEVICE_ID_EMULATION to avoid double input.
- special_fx.gd: wave/ring/trail/bolt pictures for specials and the boss slam.
- main.gd: builds the whole scene in code (backdrop layers, y-sorted world, camera, UI),
  places the PROPS list, runs the WAVES list (screen lock = camera limits + player/enemy
  arena_min/max), owns the bullet pool (fire_bullet), drop_items(), collect(), explode(),
  and the per-run `run` totals. It is in group "game". Game-feel helpers: shake(), hit_stop()
  (Engine.time_scale), impact(). The world (backdrop, y-sorted world, camera) lives in the
  `stage` SubViewport (low-res, nearest filter, camera zoom 1/PIXEL_SCALE); HUD and touch
  controls are in a CanvasLayer on the main viewport so they stay sharp.
- player.gd: setup(mech_id, primary, secondary) loads stats from mechs.gd (sheet
  "rustback" or "mech_<id>"); movement, jump (height separate from lane y), COMBO table,
  punch_damage(), guns (slots, active_slot, pickup_gun, per-gun heat), try_special(),
  take_hit, revive, KO, heal, energy, launch(). floor_h = top of the solid prop under the mech (props' top_at()), so it
  can land on and stand on props; shadow is drawn at floor_h.
  In group "players" (enemies target the nearest one, ready for co-op).
- riftborn.gd: the Riftborn invaders (extends enemy.gd, drawn in code): flyers, ground creatures, rooted ones.
- rift_warp.gd: the Void Warper's rift warp (lifts a robot into the sky, purple-fire crash) and the void flare on bosses.
- evolution_show.gd: the Evolution Quest's finale (Dreadferno evolving into Dreadblaze), shown over the clear screen.
- kill_fx.gd: a Legendary / Mythical weapon's finishing effect on the robot it beats.
- kaiju.gd: giant Riftborn bosses (extends boss.gd, drawn in code): armour, weak spot, phases. frost_art.gd: the
  Frostbite Harbour backdrops (biome "frost"); ember_art.gd: the Ember Isles backdrops (biome "ember"); sky_art.gd: Stormreach Skyport (biome "sky"); deep_art.gd: the Abyssal Trench (biome "deep"); hollow_art.gd: the Hollow Deep (biome "hollow").
- enemy.gd: one script, KINDS table (grunt/shooter/heavy/hopper/sniper/mortar), state machine (WALK, WINDUP,
  RECOVER, HURT, DOWN, DEAD, LEAP), health bar. In group "enemies"; emits died(enemy).
- shell.gd: something falling onto a marked spot (mortar / boss bombs, coconuts). bees.gd: bee swarm.
- rift_blob.gd: Rift Titan's RIFT STORM blobs (rise, burst, home in, stick, blow up).
- rift_rip.gd: the Riftcleaver finisher's mini rift (pulls robots in, slams shut).
- sprite_defs.gd: layout of each sprite sheet (frame size, feet position, animation order).
  sprites.gd: Sprites.draw(ci, sheet, anim, frame, tint) draws a frame, 1 sprite px = 2 units;
  a tint above white (Color(5,5,5)) is the white hit flash.
- make_sprites.gd lighting (2026-12-09): after painting, every frame gets _form_shade (each flat
  block of colour gets a stepped, dithered light-to-shadow ramp), _relight (lit top/left rims, panel
  seams, cool shadows, warm highlights) and a selective outline. Walks are 12 frames for mechs, 8 for
  robots and bosses; code reads the count with Defs.frame_count. Player squash/stretch (player.squash,
  _body_scale), body recoil when firing, dust puffs on take-off and landing (_land_dust). Robots break
  into 9 chunks of their own sprite plus nuts and bolts (enemy._explode, debris.gd tex/src/bolt).
- art/*.png: sprite strips. Regenerate with
  `godot --headless --path . --quit-after 600 -s tools/make_sprites.gd` then
  `godot --headless --path . --import` (always pass --quit-after to -s scripts: a script
  error otherwise leaves Godot running forever).
- bullet.gd: pooled enemy bolt, flies along its lane, can be jumped over.
- player_shot.gd: pooled player shot (main.fire_player_shot), KINDS bolt/spread/rocket;
  `drift` moves a spread pellet across lanes; hits enemies (lane rule) and breakables.
  Player guns: GUNS table, heat, gun_ammo, give_weapon(), pipe_hits in player.gd.
  Guns are on a SHOULDER MOUNT (player.gun_mount = "shoulder", GUN_MOUNTS pivot/barrel) and turn
  to the aim, so the arms stay free for punches. Twin-stick aiming (user, 2026-12-09): aim_dir is
  in the side view (x along the street, y UP), snapped to 8 directions; aimed shots climb/fall
  (player_shot.aim, lift) but STAY IN THEIR LANE (lane rule). A shot only hits a robot below its
  head (player_shot._top_of, or a robot's hit_top() for future flying robots); props catch level
  shots up to LEVEL_SHOT_TOP. Punches and specials face the way you walk (player._face_travel).
  The older "hand" mount (gun in the forearm, "shoot_*" poses, player.stance) is still there.
  AIM ASSIST (user, 2026-12-10: flyers and tiny enemies were hard to hit): a mech's shots (player_shot.by set)
  pick the enemy nearest the aim (ASSIST_CONE degrees in the side view, ASSIST_RANGE) and bend to its height
  (ASSIST_TURN) and slide across to its lane (ASSIST_SLIDE, only within ASSIST_LANE x LANE_TOLERANCE); stronger
  on a touch screen (player_shot.assist_strength). Grenades and shots without `by` (tests) get none.
  BIGGER HIT BOXES: enemy.hit_grace() (SMALL_GRACE 1.6 for size < SMALL_SIZE, FLYER_GRACE 1.5 for flyers,
  bosses 1.0) widens the lane and width a shot or a fist (enemy.in_reach) can hit; flyers' height band
  (riftborn.hit_top / hit_bottom) is roomier too. Visuals unchanged. Check with `godot --headless --path .
  --fixed-fps 60 --quit-after 1500 -s tools/test_aim_assist.gd`. Not playtested: strengths are guesses.
- hud.gd: player health and energy bars, gold/iron/titanium counters, weapon/ammo/heat panel,
  banner messages.
- prop.gd: one script, KINDS table for all breakable scenery (hp, size, solid, drop table).
  Groups "breakable" (and "solid" if it blocks walking).
- pickup.gd: dropped item (pops out, bounces, magnet, 15 s lifetime). Group "pickups".
- explosion.gd / floater.gd / impact.gd: explosion picture (damage is in main.explode),
  "+1 GOLD" text, and the hit star.
- debris.gd: flying wreckage and hit sparks, capped by Cfg.MAX_DEBRIS (group "debris").
- Drop tables everywhere are rows of [item kind, chance 0-1, min, max].
- display.gd: autoload "Display", PC full screen (see "Windows build").
- pad.gd: autoload "Pad", controller support for menus and pop-ups: Pad.using_pad (true after
  controller input, false after a touch/click; hides the touch controls and swaps the help line),
  highlight (focus) kept inside the newest Ui.panel (group "pad_scope", 0.6 s grace so mashing A
  does not press a new pop-up) or a screen in group "pad_menu"; B presses a button whose text is in
  Ui.BACK_WORDS. Controller events for the game actions: main.PAD_MAP, device -1 (any pad;
  give each player its own device for co-op).
- touch_controls.gd: floating joystick + buttons; handles touch and mouse; emits jump_pressed
  and attack_pressed signals, exposes move_vector and fire_held (FIRE is a hold button).
- stage_layer.gd: sky / far skyline / near street layers (parallax). biome_art.gd draws the far
  and near layers for the suburbs / country / desert / jungle stages.
- depth_art.gd: two more parallax layers (2026-12-09, graphics upgrade): "mid" (main.MID_SCROLL 0.8,
  closer buildings / tree lines / rock spires / jungle trunks) and "front" (main.FRONT_SCROLL 1.3, drawn
  OVER the fight at z 30: power poles + wires, branches, vines, rocks and grass, kept to the top and
  bottom edges). Both baked like the other layers (main.LAYER_RECTS).
- glow.gd: the light layer (additive blend, z 60): main.light(ground_pos, lift, radius, colour, life)
  for one-off flashes (muzzle, hits, explosions, robots breaking apart); it also lights shots, enemy
  bolts, pickups and robot eyes every frame (Sprites.eye_point finds the red eye pixels in a sheet).
  Static lights (neon halos, lamp cones) are painted into the baked near layer instead.
- Neon Night (theme "night": true, stages 2, 4, 6): world.modulate = main.NIGHT_TINT, lights 1.5x,
  neon reflections in the wet road and lamp light cones (stage_layer.gd); "rain": true (stage 4) adds
  rain.gd (one node, follows the camera). Skies are dithered between colour bands, city walls are
  brick courses (stage_layer._bricks).
- config.gd: shared constants (stage_width is a static var: 4000, or 8000 on a long stage; lane limits, LANE_TOLERANCE), same_lane() (the
  lane rule, use it for every hit check), sparks(), debris_room() and shaded_box() (the
  placeholder art style: fill, light top edge, dark bottom/right edge, outline).
Conventions: position.x is distance along the street, position.y is the lane; jump height is a
separate variable so the shadow stays on the ground. Input actions are created in code in
main.gd. emulate_mouse_from_touch and emulate_touch_from_mouse are both off in project.godot
(touch_controls.gd handles both event types itself).

## Windows build (PC, full screen)
- powershell -ExecutionPolicy Bypass -File tools\build_windows.ps1 (add -Run to start it).
  Output: ..\builds\MechBrawler.exe, one file (pck embedded), preset "Windows Desktop" in
  export_presets.cfg. Templates: windows_*_x86_64*.exe in %APPDATA%\Godot\export_templates\4.7.2.stable.
- display.gd (autoload "Display") makes the exported game exclusive full screen at the monitor's
  own resolution (4K on a 4K screen); F11 or Alt+Enter toggles a window; --windowed starts in a
  window. F5 in the editor stays windowed. The title screen has QUIT GAME on PC.
- Saves are the same as F5 in the editor (%APPDATA%\Godot\app_userdata\Mech Brawler).

## Android build
- Tools live in D:\Workspace\AndroidDev: jdk-25 (Temurin 25.0.5.1 LTS; the user wants the latest
  fully patched LTS of any SDK/JDK), sdk (platform-tools, build-tools 35.0.1, platforms
  android-35; sdkmanager is deprecated, use `sdk\cmdline-tools\latest\bin\android.exe --no-metrics
  --sdk=D:\Workspace\AndroidDev\sdk sdk install build-tools/35.0.1`), keystore\mechbrawler-debug.keystore
  (alias androiddebugkey, password in keystore\keystore_password.txt, which build_android.ps1
  reads; neither file is in git; every build must be signed with it or updates fail).
  Export templates 4.7.2 (Android only) are in %APPDATA%\Godot\export_templates\4.7.2.stable.
  Editor Settings > Export > Android point at these paths.
- Build: `powershell -ExecutionPolicy Bypass -File tools\build_android.ps1` (add -Install to adb
  install over USB). Output: ..\builds\MechBrawler.apk (next to the project folder) (release template,
  signed with the keystore above). Preset in export_presets.cfg: package com.mechbrawler.game,
  arm64 + armv7, no permissions, immersive; project.godot sets sensor-landscape orientation,
  ETC2/ASTC import and icon.png. Bump version/code in export_presets.cfg for each new build.
- The tablet: Fire HD 10 Kids Pro 2023 (KFTUWI, Fire OS 8 = Android 11, arm64, screen
  1920x1200 = 1280x800 in game units). Android users: 0 = the parent, 12 = the son's
  Amazon Kids profile). Install: `adb install --user 12 -r ..\builds\MechBrawler.apk` then
  `adb shell pm install-existing --user 0 com.mechbrawler.game`. Amazon Kids blocks an app in
  the son's profile ("Time Limits check") until the parent adds it there. Launch for testing:
  `adb shell am start --user 12 -n com.mechbrawler.game/com.godot.game.GodotAppLauncher`.
  The Android back button pauses the stage (quit_on_go_back off); leaving the app pauses too.
- Performance (2026-12-09): the tablet (Mali-G52) choked on the backdrop: stage_layer.gd's
  ~12,000 shapes were submitted every frame (~430 draw calls). main._make_layer now bakes each
  layer once into a SubViewport texture (UPDATE_ONCE, LAYER_RECTS) shown as a Sprite2D: ~100
  draw calls, steady 60 FPS on the tablet. Keep static scenery baked; never draw thousands of
  shapes in a live canvas item. main.gd prints a "PERF ..." line every 2 s (PERF_LOG), read it
  with `adb logcat -d | Select-String -CaseSensitive "PERF x"`.
- Speed test on the tablet: build a copy with export preset command_line/extra_args set to
  "--perf-test [--perf-gun=ID] [--perf-mech=ID]" (restore it after!), install, launch. The menu
  then plays stage 1 by itself on a throwaway profile (Profile.testing + Profile.autoplay), so
  the son's saves are never touched. Intent extras don't reach Godot (launcher activity drops them).
- Icons: tools/make_icon.gd makes icon.png and art/icon_*.png from the Rustback sheet.

## Testing without opening the editor
A Godot executable can run the game headlessly for checks. On the user's PC it is at
D:\Workspace\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe (a folder
named like an .exe). Example (adjust the path):
`godot --headless --path . --quit-after 180` runs 180 frames and prints any script errors.
Behaviour can be tested with a throwaway script that extends SceneTree, adds main.tscn to the
root with call_deferred, simulates input (Input.action_press, or Input.parse_input_event), and
prints results. Note that injected touch positions are window pixels and get scaled to game
coordinates, and a headless window is small, so convert accordingly. Screenshots need a display
(on the user's Windows PC, run without --headless and with --rendering-driver opengl3, then
save root.get_texture().get_image() to a PNG; a window flashes up briefly). Claude cannot judge game feel
(speed, jump, difficulty); ask the user to playtest and report.
