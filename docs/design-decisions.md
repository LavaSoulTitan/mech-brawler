# Design decisions

Why the game and the project are the way they are. Each entry says what was decided, who
decided it (by role: the parent, the designer, or Claude acting on its own) and why. The
agreed game design itself (tiers, economy, controls) is in [CLAUDE.md](../CLAUDE.md); this
file keeps the reasoning that CLAUDE.md leaves out. Dates are 2026-12.

## Who decides what
- The game is designed by a child (the designer) and built by the parent with Claude. The
  designer's drawings and ideas win on looks and names; the parent decides scope, order of
  work, difficulty and anything that touches the tablet or saves.
- The designer gets frustrated by long random grinds. Keep progress visible and earned by
  skill, not by luck: pity meters, buyable fallbacks, generous ammo. This explains several
  decisions below.
- Names Claude invented are placeholders the designer may rename: VOID WARPER, NUCLEAR
  CANNON, DREADBLAZE, PYRAXIS, GLACIOR, SHIVERTAIL, VOLTWING, GLACIER FANG, RIFTCLEAVER,
  COMMANDER VEGA, BOLT, the Hollow Deep and the region names. Keep them easy to change (data
  tables, not scattered strings).
- Claude cannot judge game feel. Nearly every number (health, damage, timings, prices, odds)
  is a first guess until someone playtests. Say so in PRs and ask.

## Project and repository
- Started local only (12-08). The parent created the public GitHub repo on 12-09 and asked
  for version control. No Git LFS: the project is small (about 8 MB) and art is generated.
- main is branch-protected; work goes on short-lived lower-case-hyphen branches and pull
  requests. Agents may merge their own PRs; there are no CI checks, so "checks pass" means
  the headless test scripts pass. Squash merge only (GitHub signs the squashed commit).
- Several Claude threads work at once in the same folder, so each piece of work uses its own
  git worktree under `.worktrees/` (Godot skips it via a `.gdignore`). Never switch branches
  or stash in the main folder while another thread is using it.
- The repo is public: no secrets, no personal details, people by role only. The keystore
  password was moved out of `build_android.ps1` into a file outside the repo.
- SDKs and JDKs: always the latest fully patched LTS (the parent's rule).

## Platform
- Godot 4.7 standard (not .NET), GDScript, GL Compatibility: the most reliable renderer on a
  budget Mali GPU, and GDScript keeps the APK small and builds simple.
- Fire tablet, sideloaded, fully offline, no ads, no purchases, no accounts: it is a child's
  game on a Kids profile.
- 1280x720 design size with aspect expand, because the tablet (1280x800 in game units) is
  taller than 16:9.
- Everything is built in code (scenes are almost empty; `main.gd` builds the stage). Text
  files are easy for Claude to edit and for people to review in a PR.

## Gameplay
- Beat-'em-up with depth lanes plus run-and-gun shooting. The lane rule (hits connect only
  within a lane tolerance) is the core rule; use `Cfg.same_lane()` for every hit check.
- Shots stay in their lane even when aimed up or down (aim changes height, not lane), so the
  lane rule still holds; flyers are hit by aiming up into their height band.
- Guns sit on a shoulder mount and turn to the aim, so the arms stay free for punches. That
  is also why gun pictures never have hand grips, even though the designer draws them.
- Aim assist and bigger hit boxes (12-10): flyers and small enemies were too hard to hit,
  especially on touch. Visuals were left unchanged.
- Co-op difficulty: the first pass (+50%) was "not tough enough" for the parent, so co-op
  now doubles robot count and health and adds 50% damage.
- Street weapons removed: the steel pipe was "a bit annoying" (12-09; its code was deleted 12-15); later all street
  guns moved into loot boxes so weapons are always the player's own collection.
- Overheat instead of ammo for normal guns; only super weapons (the Nuclear Cannon) use
  NUKE CORES, approved by the parent 12-12. With no cores the gun fires a weak shot instead
  of going dead, and cores are cheap and generous.
- Mythical pity meter and buying Mythicals (12-11): the designer never saw a Mythical drop
  (about 1 in 320 per gun). The 15th box without one gives an unowned Mythical; other boxes
  can still give duplicates (the parent: "only after the pity meter"). Buy price set by the
  parent to 20000 gold + 400 iron + 40 titanium (Claude had suggested 4000 gold). Old saves
  got a one-time free pick.
- Saves are hard to wipe (the parent's rule): new games only go into empty slots, deleting
  needs a confirm with NO, KEEP IT offered first.
- Hazards from nature (bees, coconuts, geysers, tumbleweeds) only hurt robots; only
  explosives hurt the player. Kid-friendly: Riftborn burst into goo and sparkles, no gore.
- Long Rift War stages (double length) got a mini-boss halfway and a session checkpoint
  after it (the parent's request), so a knock-out late in a long stage is not a full redo.
  The Evolution Quest uses SAVED checkpoints because its trials are long and hard.
- Overnight choices Claude made alone (12-08/09, never formally confirmed): codes unlock
  Common/Rare mechs by name, PHOENIX is the Legendary code, Titans and Mythicals cannot be
  coded, you keep pickups and half the XP when knocked out, each stage clear gives a loot box.
- "Make the game longer" (12-10): the parent approved hard mode, then stars and challenges,
  then the survival arena, each its own PR. Star rewards (Specter Zero at 20, the secret
  stage at 25, Phoenix Prime at 40) and arena rules were Claude's choices.
- Rift War (12-10): story with invaders from another dimension; their rift energy explains
  why the robots turned rogue. New stages go AFTER the secret stage in `Stages.STAGES`
  (index 13 on) so saved stars and clears keep their place.
- Friendly Riftborn (the designer's idea): some Riftborn side with the player and are played
  like mechs, unlocked by finding or clearing rifts, never bought.

## Art and audio
- All art and audio are generated by scripts (`make_sprites.gd`, `make_audio.gd`,
  `make_icon.gd`) or made with PixelLab from the designer's drawings or concepts the family
  picked. Nothing copied from existing games; no outside sound.
- Art direction (12-09): the parent picked "Arcade Polish" (option A) with "Neon Night" for
  stages 2, 4 and 6 and add-ons glow, deeper parallax, particles and animation frames.
  Option C (paper cut-outs of the designer's drawings) was not chosen; weather/time of day
  and a scanline filter were not picked either.
- The world is drawn at half resolution and scaled up sharp (`PIXEL_SCALE`) for the pixel
  look; HUD and touch controls stay full resolution.
- PixelLab mech redo (12-12): the parent wants classic piloted walkers (human-driven war
  machines) with a shared Earth design language: military paint, orange joint caps,
  riveted plates, a visible cockpit, a gun pod on a swivel block on top of the hull, a melee
  socket on the end of the right forearm. Each mech keeps its ORIGINAL colour scheme;
  Common mechs are roughly the same size; upgrades read as versions of Rustback. Riftborn
  machines will be the opposite (organic, purple glow, no cockpit). Reference pictures from
  the web may guide words but are never fed into PixelLab.
- Melee weapons for the new mechs are an extension of the arm (a socket on the forearm),
  always on the RIGHT arm; dual wielding maybe later. Default fists stay as they were.
- Melee redesign (12-12 to 12-13, picks by the parent): every melee weapon is part of the arm,
  never held, so its picture has no hand grip. The socket cuff is marked once on idle frame 0 and
  found automatically in the other frames. Art is PixelLab-made or hand-drawn. Picks: Shock Baton
  design 2 (olive cuff, thin rod, forked electrode, swing trail); Arc Saber design 2 (twin-prong
  emitter); Buzz Cleaver design B (meat cleaver, spinning saw-tooth edge); Pile Lance design A
  (olive riveted cuff, orange piston, trimmed to be no taller than the mech); Torque Wrench the
  heavy ratchet with its head recoloured to grey steel; Wrecking Ball a spiked ball thrown out
  on its chain (ball drawn in code); Inferno Blade the wavy flame blade, reach 100; Quake Hammer
  a maul that only swings and smashes, with a visible pivot ball at the cuff (angles set in code
  because PixelLab drew the hammer into the mech); Riftcleaver design A, olive cuff with a purple
  crystal crescent blade (the parent first called it Rift Hammer). Armoury melee icons show the
  weapon's own picture whenever one exists.
- PixelLab's side-view character mode turned mechs into blobs, so each mech is animated from a
  chosen front-facing picture into a rigged side view instead.
- The twin-barrel blaster pod was judged "too good" for the basic gun; it is saved for a
  later upgrade gun.
- Audio brief from the parent: upbeat title tune, stronger guns sound bigger, footsteps,
  tinkling coins, a healing sound. All synthesized chiptune.

## Decisions of 2026-12-13
- Licence: GPL-3.0 for the code (PR 55, file LICENSE). It covers code only. The PixelLab art, the sound and
  the designer's drawings are not covered and need their own terms before the repo is made fully public.
- Mech classes scale up: Common (Rustback) is smallest, then the Titans. Leviathan (Titan) was recommended as
  concept C (stocky fortress walker, tall glass dome), but concept A (shoulder cannon, dome visible behind it)
  was built, at full Titan size (PR 60). Ocean-blue and ice-blue colours, Shock Baton on the right arm with a
  combo both ways. Fixed in that work: the 1.3x Titan scale was applied twice, which made weapons float (now
  "prescaled" in sprite_defs), and a waist cut that tore through the thigh (no "waist" for Leviathan).
- Riftborn robots in the Earth stages (PR 58, PR 57 for the crawler): alien and organic-mechanical, no cockpits,
  olive plates or orange joint caps, purple rift glow; the opposite of the Earth mechs. Picks: grunt =
  mechanical option 2, heavy = mechanical option 1 (segmented shoulder dome), shooter = four-legged walking
  turret. Hopper, sniper and mortar (stage 7+) have no concepts yet; waiting on the designer.
- Dreadferno redesign (PR 59): the designer picked concept A. The hunched walk is kept and the breath comes
  from the jaws. Open question for the parent: should the new Dreadferno be the same height as the old one or
  a bit bigger?

## Decisions of 2026-12-14
- Weapon attachment technique for ALL mechs (designer, after Rift Titan): a weapon never sits at a guessed fixed
  offset. Every frame has a measured attachment point. Melee weapons use the cuff marks (`marks.json`), cannons use a
  measured mount point (`mounts.json`, saved as `sockets.json` "mount"), both found from the pictures with a script
  or a painted marker and checked on overlays. Mechs that still use a fixed gun_pivot plus hull shift (the other
  PixelLab redraws) should be moved to this when they are next touched. Why: floating weapons, a cannon drifting off
  its mount and weapons that jumped sides were the most common faults in the first PixelLab mechs.
- Rift Titan (designer's son's idea): no head. A support arch rises from the back over the hull and ends in a
  platform that holds the cannon; the cannon mounts centrally, so there is no left or right shoulder. Melee weapon on
  the mech's own left side.
- GARAGE code: unlocks every mech for testing (like ARSENAL for weapons).

## Decisions of 2026-12-14 (knowledge sweep)
Rejected ideas are listed so they are not retried.
- **Anchors (cuff, cannon):** measured per frame (`marks.json`, `mounts.json` -> `art/<sheet>_sockets.json`), checked on
  overlays. Rejected: fixed gun_pivot + hull shift (cannons drifted/floated), painted marker dots in final art (would
  mean regenerating every frame; for the cannon the mount is found from the picture instead), guessed offsets. An
  anchor pin placed by the parent on a sheet is the exact spot; use it as given. PR 139 extends the measured cannon
  seat (`mount_top`/`mount_off`) to the redrawn mechs and adds a wrist anchor for melee (check its state on GitHub).
- **Rift Titan arch mount:** no head; a support arch from the back ends in a platform that holds the cannon
  centrally (the designer's drawing). Rejected: the head-and-shoulder cannon of other mechs, and the first body redo
  (PR 130, closed unmerged; PR 132 replaced it at Titan size). Rift Titan weapons need a re-check after the forward-anchor change.
- **PixelLab for everything:** all mechs, the 14 enemies, all bosses and kaiju (PR 133), props and guns are PixelLab
  art from concepts the parent picked. Rustback is the design base for new walkers: shared mechanical style,
  Common = Rustback size, Titans above (classes scale up; Rare/Legendary are skipped to reach Titan scale).
- **Melee sockets:** on the forearm cuff/wrist, never in hands; Shock Baton always on the RIGHT arm. Inferno uses
  Rust-style gold-claw fists for melee (three-hands bug fixed in PR 139).
- **Props:** every stage's smashables are picture props (`prop.gd` "pic"), with stage-level prop sets (PRs 134 to 137:
  barrels, crates, tyres, generator, transformer, city, suburbs, farm, desert, jungle, frost, ember, skyport, deep,
  hollow). Perspective must be consistent per set (side-on or front-on). Behaviours (no goo, fire or tyre bounce) are
  guesses. Concepts: `docs/concepts/props/`.
- **Kaiju camera:** the camera zooms out and up during kaiju fights (`main._kaiju_view`, Kaiju.VIEW_HEIGHT) so the head
  fits; mini-bosses are not zoomed.
- **Codes:** GARAGE unlocks every mech (like ARSENAL for weapons); both are testing codes, decide before the designer
  plays. MEDIC unlocks the Medic without titanium.
- **Medic (Rare, PR 138):** the designer's sketch, concept 2. Life Drain = 3 pulses, 3 hp from up to 4 robots in range
  300, split evenly with a partner within 400 (alone it keeps all), self top-up of 5. Numbers are unplayed guesses.
- **Rewards and progress:** pity meters for rare loot; Mythicals buyable. Keep rewards reachable and visible.
- **Process:** versionCode always goes up; one worktree per parallel thread; merges only on the parent's go-ahead;
  say when a build is unmerged or unplaytested.

## Decisions of 2026-12-15 and 16 (Inferno rebuild)
- **Inferno's look:** the hunched shell with a cockpit (concept "slim 3", `tools/pixellab/mech_inferno/concept.png`).
  A native rebuild from a different character was rejected as "a very different design": when only one part of a
  mech is wrong (here the arms), keep the approved design and fix that part. Concepts first, no animation until the
  concept is agreed.
- **Standard forearms (parent):** Earth mechs take standard melee weapons at the cuff, so forearm and cuff width must
  be roughly the same on every mech. Slim arms were picked for Inferno for this reason.
- **Inferno's arm is a jointed cut-out, not drawn by PixelLab** (accepted "for now", PR 142). One armless body and
  one arm (upper arm, forearm with cuff and fist) pivoting on the shell's spiral shoulder pod, posed per frame by
  `tools/rig_inferno_arm.gd`. Why: three rounds of PixelLab animation, edits and inpainting kept giving a different
  arm in each frame. The cut-out gives one arm of one size, always joined, with the weapon anchor calculated.
- **Rules for a cut-out arm (parent's review pins):** the shoulder is the mech's own shoulder part (Inferno: the
  pod), not a joint the AI happened to leave; the elbow never sits on top of a leg; the forearm never folds back over
  the upper arm; each part gets a dark outline and a light top edge so it reads over dark armour. So wind-ups are a
  raised or cocked fist, not a fist drawn back behind the body.
- **What "correct arm" means in review:** one arm, joined in order (shoulder, upper arm, elbow, forearm, cuff, fist),
  the same length, cuff and hand in every frame. Counting hands is not enough.

## Decisions of 2026-12-16 (remaining five concepts)
Concepts: `docs/concepts/remaining_five/` (overview.png, README). The parent's picks:
- **Dreadblaze: A**, with the charcoal body shifted toward Dreadferno's plum-maroon and bone tones to keep the lineage
  (APPROVED: `dreadblaze_A_recolour2.png`, body, purple rift veins and flames all taken from Dreadferno's palette; compare sheet `dreadblaze_A_recolour2_compare.png`. The first recolour was superseded). Clearly larger and stronger than Dreadferno.
- **Colossus: B** (bulkiest, hooded hull). **Glacior: B**, with the shoulder cannon mount on the shoulder AWAY from the camera.
- **Shivertail: B** and **Voltwing: B**, both drawn at about Dreadferno's size (192x168 frame class) so they can evolve later.
- Not animated or packed yet; waiting for the parent's go. Cuff sockets on Colossus and Glacior need checking at build time.

## Decisions of 2026-12-16 and 17 (PvP, Thunderstrike, hangar, controllers)
Notes for each feature are in docs/architecture.md ("PvP arena", "THUNDERSTRIKE").
- **PvP is PC and Xbox controllers only** (the parent and son play it that way), so no keyboard or split-touch P2.
  The designer is chiefly the son; the parent plays him, so fairness comes first.
- **Fairness and rewards:** EVEN MATCH (equal 200 health, default ON) so a Common can meet a Titan. PvP pays nothing:
  only a saved win tally and best streak, plus per-match stats (hits, damage). PVP OPTIONS: best of 1/3/5, round
  time, player names, arena.
- **Standing on cover:** your own shots skip the prop you stand on (it used to take the damage).
- **Arenas are battlegrounds, never sporting events:** no crowds, stands or grandstands (the first Steel Deck has an
  audience the parent dislikes; do not copy it). New arenas: VOLCANIC (lava geysers, damaging floor cracks) and
  CRYSTAL (indestructible cover). Hazards hurt both players the same, and a jump avoids floor hazards.
- **Pick the concept as drawn:** when the parent picks a concept picture, show that picture as drawn (stretched once,
  not tiled or re-warped). Make it sharper with a free local upscale first (4x); PixelLab credit is limited, so
  ask before spending any.
- **Hazard art:** a geyser is a crack that opens in the ground with a lava jet, never a man-made pedestal or brick ring.
  Cracks, geysers and volcanic cover must sit entirely on grey rock (no overlap with lava cracks, plus a margin),
  spread evenly, random each match, point-symmetric where fairness needs it.
- **Thunderstrike (Mythical cannon, designer's drawing):** Tesla-coil variation, no stock, magazine or grip pole, a
  single mount nub, forked muzzle. First hit follows the lane rule; chain jumps may cross lanes. After the first
  playtest the parent wanted a longer bolt (to the target), dramatic jumps, more damage; numbers are guesses.
  Mount and muzzle guesses were accepted without pinning.
- **Controllers:** the first controller switched on is always P1 (the son wants to be P1); see CLAUDE.md.
- **Hangar:** big redrawn mechs are scaled to fit their boxes and the selected-mech panel, which wraps its text.
- **Process:** threads work in their own worktree on a short-lived branch and the PC session builds; builds use a
  clean worktree of main so the parent's uncommitted files stay untouched; finished worktrees and merged branches
  are tidied when the parent says "tidy". The version bump is never committed, so check export_presets.cfg and use a
  versionCode above every build so far (tablet 41; PC builds reached 44; Thunderstrike build was 0.26 / 42).

## Decisions of 2026-12-19 (PvP variety)
The parent asked for fresh ideas to make PvP "more interesting and varied" and picked from a list:
- **A damage % rule** so fights last longer (100 / 75 / 50 / 25 %). It scales everything one mech does to the other, not only guns, so a fist-heavy mech is not suddenly stronger than a gun-heavy one. Hazards are left alone.
- **Twists** chosen in PVP RULES: Low Gravity, Turbo and the parent's own **Mob Frenzy** ("mobs of enemies run on screen and it's a free for all; enemy kills should add to the end game stats"). Random picks a new one each round.
- **Zone Control**: "glowing zones appear for a set time and then move to a different area to keep the game moving". A knock-out only costs time and a few points there, so the zone, not the kill, wins the round.
- **Lightning strikes in the existing Crystal arena**, with a warning first, like the volcanic geysers.
- **A Frost arena** (concept sheet C; picks C2, C7, C8, C10; the floor was first C11 and is now F3, see below). New art must be detailed and textured like the rest.
- PvP still pays nothing: robots drop nothing, kills are only a line on the end screen.
- **Floors read as flat (2026-12-19):** the parent rejected the Frost floor C11 (blocky; raised crack ridges with shadows made the
  mechs look like they float) and also a blur-smoothed version ("just looks blurry"). Rule: floor art is a flat surface, with no
  relief and no cast shadows, and art is never smoothed to hide low resolution; get real higher-resolution detail (F3 floor,
  512x256, enlarged 2x). Ice patches are flat too (no side wall).
- **PvP menus:** a four-button PVP ARENA screen (FIGHT, OPTIONS, TEAM HANGAR, BACK) and one scrolling OPTIONS list holding rules, sliders and switches.
  Controller rule from the parent: left/right move along a row, up/down change row only.
- **Mystery for unowned gear (2026-12-19):** guns and melee weapons you do not own are dark silhouettes with the name hidden as ???;
  the details stay hidden (even for buyable Mythical guns) until you own the item by loot box or purchase. Selecting an unowned
  weapon opens its details with BUY (or "find it in a loot box"), instead of doing nothing.
- **Save screen:** left/right only move between PLAY buttons; down reaches the small delete button (still confirm-gated).
- **PvP shots are judged on the floor, and the picture must agree (2026-12-19):** the parent reported cover blocking shots
  unexpectedly. The rule kept is the simple one, "cover stops shots", judged on the floor; the fixes make it match what is
  drawn (real base, nothing swallowed next to the mech, no aim help into cover, a floor mark under each shot). Real shot
  heights were considered and not recommended at first: every gun sits higher (207 to 391 units) than almost all cover
  (80 to 180), so cover would stop nothing (overturned the next day, see the next point). Changes to how aiming FEELS were the parent's picks. Picked the same day: aim help across
  the whole arena at LIGHT strength (it helps a near miss, a side-step still dodges, so skill decides), a 2 degree click,
  hit depth by mech size (a Titan is a bigger target), piercing guns stop at cover (cover means cover, crystal above all;
  the three screen-wide beam specials still burn through, as every special ignores cover), and no shield for a mech
  standing on cover. Not picked: bolt height, jumping over bolts, cover blocking on its drawn leaning shape (docs/todo.md).
- **PvP shots have real heights: true X, Y, Z (2026-12-20):** after playing the fixes the parent said it "feels a little
  better, but it is still unintuitive due to the fact the line of shot is being calculated from the foot of the mech,
  rather than the true height of the cannon", and that shot shadows must be opaque and uncoloured. Four options were put
  to him: A judge the shot on the drawn picture (what the bolt touches), B real heights, C bolts that fly low, D keep the
  floor rule and draw an aim line. He rejected A because two mechs facing each other in one lane would have their shots
  stopped by cover standing in another lane whose picture the bolt crosses, and chose "full B". Because guns are higher
  than the old cover, his brief for cover came with it: "make cover taller logically, so a shipping container can be
  taller by stacking one on top of another. Simpler barriers like walls, rocks, pillars can just be taller." Choices made
  in the build, for him to judge in play: the stick still aims across the floor only and the gun tilts by itself (at the
  chest, or the head over cover), some pieces stay low on purpose (fired over, can be stood on), tall cover turns
  see-through over a mech behind it, and the Titans keep their true gun heights, so they fire over tall cover.
- **Merge rule restated:** a PR was merged without the parent's word, so from 2026-12-19 nothing merges until he writes "merge" or "go ahead" in that thread.
- **Process:** the version bump is committed now (export_presets.cfg 47 / 0.31); the next build must be 48 or higher.
