# Requirements and standing rules

Hard requirements that every change must keep. Working practices (git, secrets, testing)
are in [AGENTS.md](../AGENTS.md); this list is the product side plus rules that are easy to
forget. Reasons are in [design-decisions.md](design-decisions.md).

## Audience and safety
- Single child player (plus couch co-op with the parent). No ads, no real-money purchases,
  no online features, no accounts, no data collection. Fully offline.
- Kid-friendly: no gore (robots break into parts, Riftborn burst into goo and sparkles),
  nature hazards hurt robots only.
- Original characters, names, art, music and levels only. Never recreate an existing game.

## Device and performance
- Target: Fire HD 10 Kids Pro 2023 (Fire OS 8 = Android 11, arm64, Mali-G52, 1920x1200).
- 60 FPS goal, 30 FPS minimum in the busiest scene. Static scenery baked once into
  textures, pooled bullets and debris, capped particles and lights, textures under the
  tablet's 8192 px limit.
- Landscape, touch controls with large targets; keyboard and Xbox-layout controller on PC
  and tablet.
- Also ships as a full-screen Windows build for the PC.

## Saves
- Three slots, atomic writes (.tmp then rename), autosave at the agreed points.
- Never wipe a save easily: new games only in empty slots, deletes need a confirm.
- New save fields must have defaults so old saves keep loading. Never re-order
  `Stages.STAGES` entries; add new stages at the end.
- Tests never touch real saves (`Profile.testing = true`).
- On the tablet: always install over the existing app with a HIGHER versionCode; never
  uninstall or clear app data.

## Art rules
- Guns have no hand grips (shoulder mounted). Melee weapons keep handles.
- New PixelLab mechs: side view facing right, each mech's original colours, shared Earth
  design language, gun pod on top of the hull, melee socket on the right forearm,
  attachment points matched per frame.
- After regenerating a PNG, re-import (`godot --headless --path . --import`).

## Repository
- Public repo: no secrets, no personal names or emails. People by role only.
- Latest fully patched LTS for any SDK or JDK.
