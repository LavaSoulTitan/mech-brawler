# Overview summary

A one-page digest of the decisions, constraints and open work from the project's planning
chat (2026-12-08 to 2026-12-12). It is a map, not a second source of truth: details live in
[requirements.md](requirements.md), [design-decisions.md](design-decisions.md),
[architecture.md](architecture.md), [debug-notes.md](debug-notes.md) and
[todo.md](todo.md). People are named by role (the parent, the designer).

## Project in one paragraph
A single-player 2D side-scrolling mech brawler with depth lanes and run-and-gun shooting,
designed by a child (the designer) and built by the parent with Claude. Godot 4.7.2
(GDScript, GL Compatibility), landscape, fully offline, for a Fire HD 10 Kids Pro 2023
tablet (sideloaded APK) and a full-screen Windows build. 12 city stages, a secret stage,
15 "Rift War" stages in three acts, hard mode, stars, survival arena, 2-player couch co-op,
a mech and gun collection, and a story with a world map.

## How the project is run
- Roles: the designer owns looks and names, the parent owns scope, order, difficulty and
  anything touching the tablet or saves. Claude builds, proposes and cannot judge game feel.
- Work is done in threads, one topic each, on short-lived lower-case-hyphen branches in
  their own git worktree under `.worktrees/`. `main` is protected (the signed-commits rule was removed 2026-12-09):
  squash merge only. Nothing merges until the parent writes "merge" or "go ahead" in the thread
  (restated 2026-12-19); leave PRs open and say they are ready.
- Standing rules: no secrets or personal details in the public repo; latest fully patched
  LTS for any SDK or JDK; generated assets only (no copying from other games); a child-safe
  game with no ads, purchases, online features or accounts.
- Overnight work was pre-approved several times ("proceed without stopping to ask"). Claude's
  own invented names and numbers are placeholders to revisit after playtests.

## Key decisions (see design-decisions.md for reasons)
- **Lane rule:** hits connect only within a lane tolerance (`Cfg.same_lane()`); aimed shots
  change height, not lane. Aim assist and bigger hit boxes help flyers and small enemies.
- **Controls:** twin-stick (move left, aim and fire right), melee and special on buttons,
  guns on a shoulder mount that turns to the aim, so gun art never has hand grips.
- **Saves:** three slots, new game only in an empty slot, deletes need a confirm, autosave at
  stage start, after each fight zone and around bosses. Old saves must keep loading.
- **Progression without grind** (the designer gets frustrated by luck): pity meter (every
  15th loot box is a new Mythical gun), Mythical guns buyable (20000 gold, 400 iron, 40
  titanium), a free pick of a Mythical gun for old saves, mini-boss checkpoints in long
  stages, saved Evolution Quest checkpoints, nuke cores that fall back to a weaker blast
  rather than a dead gun.
- **Co-op:** shared camera and loot, partner respawns after 5 s, stage lost only when both
  are down, tougher fights (more robots, 2x health, 1.5x damage).
- **Content scope:** Rift War story (invaders from the Hollow Deep; kid-friendly goo, no
  gore), long stages with a mini-boss halfway, Riftborn flyers, ground creatures and kaiju
  bosses based on the designer's drawings, friendly playable Riftborn (Dreadferno and
  others), Mythical tier, Evolution Quest.
- **Art:** code-painted sprites so far; PixelLab (AI pixel art, connected 2026-12-12) is now
  used to redo the mechs as classic piloted walkers in an original design. Earth mechs share
  one design language (military paint, riveted plates, visible cockpit, gun pod on the hull,
  melee socket on the right forearm); Riftborn machines will be organic and glow purple.
  Pilot order: Rustback (done, PR 42), then every other mech (all done by PR 153);
  then other Common, Rare and up.

## Architecture in brief (see architecture.md)
- Everything is built in code; data lives in tables (`mechs.gd`, `weapons.gd`, `stages.gd`,
  `boss.gd`, `enemy.gd`, `prop.gd`, `world.gd`), so new content is mostly a new row.
- Low-res `stage` SubViewport scaled up sharp; HUD and touch controls on a separate layer.
- Static backdrops are baked once to textures (never redraw thousands of shapes live);
  pooled bullets, debris and lights, capped per frame.
- Autoloads: `Profile` (saves, economy), `Audio`, `Pad` (controller menus), `Display`.
- One headless test per feature in `tools/test_*.gd`; screenshot tools `tools/shot_*.gd`.

## Constraints to remember
- Tablet: 60 FPS goal, 30 minimum; textures under 8192 px; test on the real device. Install
  over the existing app with a higher versionCode; never uninstall or clear app data.
- Every build is signed with the same keystore, kept outside the repo.
- After changing a PNG run `godot --headless --path . --import`; pass `--quit-after` to
  every `-s` script; tests must set `Profile.testing = true`.
- Load textures before drawing (a texture first loaded inside `_draw` shows as a white box).

## Ongoing and open work (see todo.md)
- PixelLab mech redo is finished (every playable mech redrawn, PRs 146 to 153); next are pin checks on the older mechs.
- Tablet is still on versionCode 41 (v0.25, 2026-12-16); the PC build is v0.31 / 47. Next build must be 48 or higher.
  Playtest the PC build, then build the tablet and check FPS with EXTRA EFFECTS on and on 8000 px stages.
- Merged but untried: PvP variety (damage %, twists, Zone Control, Crystal lightning, Frost arena), PvP and save-screen menu/controller fixes,
  armoury AMMO tab, unowned-weapon silhouettes (PRs 182 to 190).
- Playtest everything added since the Rift War: all numbers are guesses (hard mode, stars,
  survival, kaiju, Mythical gear, friendly Riftborn, Evolution Quest, nuke cores, co-op).
- Ask the designer about the placeholder names (Void Warper, Dreadblaze, Pyraxis and others).
- Unresolved: tablet FPS sinking in the Kids profile (parked), a possible Riftborn
  sliding-on-screen bug that could not be reproduced, controller drift on the PC pad.
- Ideas not started: side missions, collection book, free cosmetics shop, more top-end gear,
  dual-wield melee, controller text entry for codes, a far-future 3D arena mode.
