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

**Mech tiers (3 Common, 4 Rare, 2 Legendary, 2 Titan, 3 Mythical, 4 Riftborn):**

| Tier | Mech | Style | Unlock |
|---|---|---|---|
| Common | Rustback | Balanced starter | Level 1, gold |
| Common | Sparrow-X | Fast and light, double jump | Level 1, gold |
| Common | Grunt MK1 | Slow and tough | Level 1, gold |
| Rare | Stormcaller | Electric, long range | Level 3, gold + iron |
| Rare | Viper Frame | Quick, high damage | Level 3, gold + iron |
| Rare | Ironclad | Heavy armour | Level 3, gold + iron |
| Rare | Medic | White and red healer: Life Drain steals health from robots and shares it with a partner | Level 3, 10000 gold + 1000 iron + 20 titanium |
| Legendary | Phoenix Prime | Fire, revives once per stage | Level 6, lots of gold or a code |
| Legendary | Specter Zero | Stealth, cloaking ability | Level 6, lots of gold or a code |
| Titan | Colossus | Huge health, slow, devastating weapons, ground-pound special | Level 10 + titanium |
| Titan | Leviathan | Balanced Titan with a shield dome | Level 10 + titanium |
| Riftborn | Dreadferno | Friendly kaiju: long flaming claws, fire breath, Dread Beam | Free once the rift is found |
| Riftborn | Shivertail | Frost raptor: freezing claws and breath, double jump, Glacier Rush | Free once GLACIER RIFT is cleared |
| Riftborn | Voltwing | Storm creature: glides, lightning spit that chains, Thunder Dive | Free once EYE OF THE STORM is cleared |
| Riftborn | Dreadblaze | Dreadferno evolved: bigger, Blazing Breath, Blaze Beam that ends in a ring of fire | Finish the EVOLUTION QUEST |
| Mythical | Inferno | The designer's fire beast: fire wave special, double jump, set bonus | Level 10, 30000 gold + 10000 iron + 1000 titanium |
| Mythical | Rift Titan | The designer's tall, lean, fast Titan with Riftborn energy: Rift Storm special, double jump | Level 10, 30000 gold + 10000 iron + 1000 titanium |
| Mythical | Glacior | Ice titan: Absolute Zero special freezes the screen; Frozen Set with the Glacier Fang | Level 10, 30000 gold + 10000 iron + 1000 titanium |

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
The controller switched on FIRST is player 1's (user, 2026-12-17; Pad.order / Pad.in_order, also the
Team Hangar sides); if P2 had the only pad and a second comes on, the first moves to P1 (docs/architecture.md "Controller order").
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

## Roadmap (short)
Done: prototypes 1-3, arcade polish, painted sprites, shooting and 18+ collection guns,
melee weapons, bosses, saves and menus, loot chests, daily rewards, sound and music, 12
Act 1 stages, co-op, controller and twin-stick aim, hard mode, star ratings and the secret
stage, survival arena, the Rift War (world map, story, Riftborn, 15 long stages with kaiju),
Mythical tier (Inferno, Rift Titan, Glacior and Mythical guns), friendly Riftborn
(Dreadferno, Shivertail, Voltwing), the Evolution Quest (Dreadblaze), graphics upgrade 2,
nuke cores, the PixelLab Rustback with Arm Blaster and Shock Baton, the PixelLab Leviathan (drawn at Titan size),
the PvP arena (mech vs mech, zoomed out, tough cover; main.gd "PvP arena", docs/architecture.md).
More PvP arenas (2026-12-16): VOLCANIC (lava geysers) and CRYSTAL (indestructible cover), ARENA button in PVP OPTIONS, no audience (docs/architecture.md "MORE ARENAS", tools/test_pvp_arenas.gd).
PvP variety (2026-12-19): PVP RULES pop-up with DAMAGE %, TWIST (Mob Frenzy, Low Gravity, Turbo, Random) and MODE Zone Control; lightning strikes in the Crystal arena, and the FROST arena (slippery ice patches, blizzard gusts) (docs/architecture.md "PVP VARIETY", tools/test_pvp_modes.gd).
SANTA HATS (2026-12-19, PvP option in PVP OPTIONS, Profile.pvp_opts hats; santa_hat.gd, Sprites.head_top; docs/architecture.md "Santa hats", tools/shot_santa_hats.gd).
Redrawn specials for the 12 PixelLab mechs (special_art.gd, shield_art.gd, tools/test_specials.gd; docs/architecture.md "Redrawn specials").
Glacior's ABSOLUTE ZERO (special id "blizzard"; ice_art.gd, docs/architecture.md "Absolute Zero").
Dreadblaze's BLAZE LANCE + SUPERNOVA (special id "blaze_beam"; flame_art.gd, docs/architecture.md "Blaze Lance and Supernova").
Shivertail's GLACIER RUSH (special id "blizzard_dash"; docs/architecture.md "Glacier Rush").
Voltwing's THUNDER DIVE redrawn (docs/architecture.md "Thunder Dive redrawn"). All 17 playable characters now have redrawn specials.
Weapon reach review (2026-12-16): long guns fly to the edge of the screen / PvP arena, short ones reach further and fade, shotgun and flame guns hit harder up close (player_shot.gd KINDS edge/fade/close; docs/architecture.md "Weapon reach and close-range damage").
Painted shot pictures for 15 shot kinds (shot_art.gd, player_shot.TEXTURED, tools/shot_weapon_fx.gd; docs/architecture.md "Painted shot pictures").
THUNDERSTRIKE (2026-12-17, Mythical chain-lightning cannon, Tesla-coil design; mount/muzzle provisional until pinned): bolt jumps robot to robot, across lanes, thunder-clap muzzle flash (docs/architecture.md "THUNDERSTRIKE", tools/test_thunderstrike.gd).
Done: PixelLab redo of every playable mech (Colossus, Glacior, Dreadblaze, Shivertail and Voltwing merged in PRs 146 to 153).
PvP aiming and cover fixes (2026-12-19): cover stops shots on its real base, cover next to the mech no longer swallows its shots, the aim help never steers into cover, fans keep their spread, every arena shot has a solid black floor shadow; and the parent's picks: a light aim help that reaches across the whole arena, a 2 degree click onto the 8 directions, hit depth by mech size, piercing guns stop at cover, a mech on top of cover can be hit (docs/architecture.md "AIMING AND COVER", docs/concepts/pvp_aiming/ANALYSIS.md, tools/test_pvp_aim.gd).
PvP REAL HEIGHTS and TALL COVER (2026-12-20, the parent after playing: true X, Y, Z in the arena): a shot flies one straight line from the real muzzle (player_shot `rise`, `_floor_hits`, `body_band`), guns tilt by themselves at the chest of whoever they point at, or the head over cover (Player.aim_rise, pitch_target, rise_to), cover only stops shots it is taller than, a jump dodges a bolt; containers are stacked two high, barriers three, crates, slab, crystal wall and spire and the ice pillar are taller, low pieces are fired over, tall cover turns see-through over a mech behind it (docs/architecture.md "REAL HEIGHTS" and "TALL COVER", tools/make_tall_cover.py, tools/shot_pvp_heights.gd, review sheets tools/make_pvp_cover_sheet.py). A mech hit by a shot FLINCHES (hurt pose and tint, no stun; Player.flinch, docs/architecture.md "FLINCH").
Armoury (2026-12-19): AMMO tab with Nuke Cores; guns and melee weapons you do not own show as silhouettes named ???, selecting one opens its details with BUY where it is for sale (docs/architecture.md "Armoury AMMO tab").

The full feature notes, with the code names and test command for every feature, are in
[docs/architecture.md](docs/architecture.md). Before changing a feature, read its notes
there. When you build something new, add its notes there and a line here.

## Current state and next steps (2026-12-19)
Read docs/design-decisions.md ("Decisions of 2026-12-14", "2026-12-15 and 16", "2026-12-19") for the why. Check GitHub before trusting this list.
- Merge rule: NOTHING merges until the parent writes "merge" or "go ahead" in the thread (AGENTS.md). Leave PRs open and say they are ready.
- Merged since 2026-12-16: 132 to 142 (Rift Titan mount, bosses/kaiju, props, Medic, Inferno cut-out arm), 143 to 154 (redrawn specials and the last five PixelLab mechs),
  155 to 163 (weapon reach, painted shot pictures, muzzle fix, PvP Even Match and arenas), 166 (Thunderstrike), 174 to 181 (garage, armoury and Team Hangar controller work),
  179 (boss freeze crash: Glacior's Absolute Zero and Shivertail's Glacier Rush on bosses), 182 (PvP variety), 183 (PvP menus), 184 (Team Hangar test), 185 (version 0.31 / code 47),
  186 (save select: left/right between PLAY buttons, down reaches delete), 187 (PvP options controller rows), 188 (armoury AMMO tab, Nuke Cores, X on BUY),
  189 and 190 (unowned guns and melee weapons are silhouettes named ???, selecting one opens its details).
- PvP variety (PR 182): DAMAGE % rule, TWISTS (Low Gravity, Turbo, Mob Frenzy, Random), Zone Control, Crystal lightning, Frost arena. Floor rule from the parent:
  floors must read as FLAT ground (no raised cracks, no cast shadows) and art is never blur-smoothed; real higher-resolution detail only (Frost floor F3, docs/architecture.md "FROST ARENA").
  PvP menus (PR 183): PVP ARENA screen with FIGHT / OPTIONS / TEAM HANGAR / BACK, one scrolling OPTIONS list.
- Builds: the tablet is still on versionCode 41 (v0.25, 2026-12-16). The latest PC build is v0.31 / code 47 (main at bca156b, before PRs 186 to 190).
  export_presets.cfg in main says 47 / 0.31; the next build must be 48 or higher (v0.32 / 48 is planned to carry PR 187 onwards).
- OPEN (2026-12-20): pull request 194, PvP aiming. The parent played its first version (cover fixes and picks) and asked for real shot heights and taller cover,
  now built on the same pull request and NOT yet playtested; it waits for his playtest and his "merge" (docs/todo.md has the list of numbers to tune).
- UNTESTED: nothing since the 16 Dec tablet build has been played on the tablet; PRs 186 to 190 (written in the cloud, no Godot run) and the PvP variety pack are not playtested at all,
  and the 0.31 PC build has not been played yet. Next: a PC playtest of 0.31 and the later code, then a tablet build (code 48+), then the pin checks below.
- Next: check each redrawn mech's wrist and cannon pins as the parent sends them (Grunt, Stormcaller, Viper,
  Ironclad, Phoenix, Specter, Sparrow-X); re-check Rustback, Leviathan and Rift Titan weapon sheets after the
  forward-anchor change; playtest Life Drain, prop sizes/crowding and the kaiju fights. Open work: docs/todo.md.
- Parent's workflow: concepts before builds, picks by sheet letter or number, review by pinned comments, redraw
  in the thread, merge on his go-ahead. Working rules for art are in AGENTS.md (Assets).

## Project docs
- [docs/overview-summary.md](docs/overview-summary.md): one-page digest of decisions, constraints and open work.
- [docs/requirements.md](docs/requirements.md): hard rules every change must keep.
- [docs/design-decisions.md](docs/design-decisions.md): why things are the way they are.
- [docs/architecture.md](docs/architecture.md): structure and per-feature notes.
- [docs/debug-notes.md](docs/debug-notes.md): known issues, past bugs, testing traps.
- [docs/todo.md](docs/todo.md): open work and ideas.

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
- special_art.gd / shield_art.gd: the redrawn mechs' special pictures (Ground Ripper, Aegis shell...), sized from player.tall().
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
  Player guns: GUNS table, heat, gun_ammo, give_weapon().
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
- Props with pictures (barrel, explosive, crate, chemdrum, pallet, tyres, generator, transformer): `prop.gd` KINDS "pic" -> `art/props/*.png`,
  packed from `tools/pixellab/props/` by `tools/pack_props.gd`; notes in docs/architecture.md. Round 2 adds dumpster, dumpster_neon, phonebooth, newsbox, wheeliebins, picnic, churns, haywagon, fuelpump, wreck1-3. Round 3: urn1-3, lantern1-3 (jungle). Round 4: frost, ember, skyport, deep and hollow props (30 kinds, see architecture.md). Test: `godot --headless --path . --fixed-fps 60 --quit-after 900 -s tools/test_props.gd`.
  Flat redraws (2026-12-18): 45 of the props that were drawn in code (the alarm vehicles and the vending machine, now 110 x 62, too) now have a flat PixelLab `pic` of their own name; code effects stay on top (prop._draw_pic_fx; docs/architecture.md "Flat redraws").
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
- Stages 4+ are packed with `tools/pack_art_set.gd -- <set> [top] [bx]` and fetched with `tools/fetch_art_set.sh`; each set is one stage (theme "art": "stageN").
- SCRAP FACTORY (stage 3, "art": "stage3", tools/pack_stage3.gd) is done the same way.
- DOCKLANDS (stage 2, "art": "stage2") is done the same way (tools/pack_stage2.gd, theme keys art_props, art_roof, art_fill, art_road_dy). Look at any stage with `tools/shot_stage_bg.gd -- <out> <stage index>`.
- NEON STREET (stage 1, theme "art": "stage1") is drawn from PixelLab pictures in art/stage1/ (raw files in tools/pixellab/stage1/, packed by `tools/pack_stage1.gd`): skyline, shop fronts, road, pavement props, foreground lamp and cables (stage_layer._draw_*_stage1). Keep the pictures in `_s1_cache`: a layer that only holds a picture id draws nothing once the picture is freed. Screenshot with `tools/shot_stage_bg.gd`.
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
