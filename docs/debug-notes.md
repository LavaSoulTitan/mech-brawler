# Debug notes and known issues

Things that went wrong, what caused them, and traps to avoid. Newest knowledge wins; add
to this file when you find a new gotcha.

## Known issues (open)
- **Tablet FPS sinks over time (12-09, unresolved).** In the child's Kids profile the frame
  rate drops from 60 to about 20 within a minute or two and recovers after a rest. Not the
  game: a blank test app with only an FPS label sank 60 -> 15 too, even with vsync off.
  Node and object counts stay flat, the main thread is mostly waiting, the tablet is not hot
  (about 34 C) and Android reports no throttling. Prime suspect: the Amazon Kids app
  (com.amazon.tahoe, about 24% CPU) plus GPU composition of a landscape game on a portrait
  panel. A test in the parent's profile was asked for but never done. The parent later
  reported two hours of play without complaints, so it is parked.
- **Friendly Riftborn "sliding" on and off screen** was reported but could not be
  reproduced; the walk-while-breathing fix (PR 38) may have been the real issue. Ask when
  it happens if it comes back.
- **Controller drift on PC:** controller 1's left stick reads stuck fully up on the
  parent's PC. A hardware/calibration issue, not the game.
- **Team Hangar:** the MECH SHOP button cannot be reached by the controller highlight; Y or
  M opens it.
- **Codes screen** needs touch or a keyboard to type; there is no controller text entry.
- **Not checked on the tablet yet:** graphics upgrade 2 (EXTRA EFFECTS), the 8000 px wide
  long-stage backdrops, the PixelLab Rustback (PR 42).
- **Not playtested:** almost all numbers since the Rift War (see the "Not playtested" notes
  in [architecture.md](architecture.md)).

## Fixed problems worth remembering
- **10 FPS on the tablet (12-09):** the street backdrop was about 12,000 shapes redrawn every
  frame (about 430 draw calls). Fix: bake each layer once into a SubViewport texture
  (`main._make_layer`, UPDATE_ONCE). Now about 100 draw calls, steady 60. Never draw
  thousands of shapes in a live canvas item.
- **White box instead of a picture (12-12):** in GL Compatibility a texture first loaded
  inside `_draw` renders as a white box. Load textures before drawing (preload or in
  `_ready`).
- **Stray flame next to Dreadblaze:** a stale `.ctex` after regenerating a sprite sheet. Run
  `godot --headless --path . --import` after every PNG change.
- **draw_colored_polygon errors on flat quads:** use `draw_primitive` for trail quads.
- **A street gun blocked SWAP** (fixed 12-09): SWAP now steps primary, secondary, street gun.
- **Controller swapped players after sleeping:** `main.pad_of` now keeps each player's pad
  for the whole stage.

## Testing traps
- Always pass `--quit-after` to `godot -s` scripts; a script error otherwise leaves Godot
  running for ever. Never kill every Godot process: the parent may have the editor open.
- The Profile autoload's `_ready` runs on the REAL save paths before a test can redirect
  them. Set `Profile.testing = true` (or the save_prefix fields in `_process`). Even a plain
  `--quit-after` run of main.tscn autosaves into the real last-played slot.
- Scripts that use autoloads (Audio, Profile) cannot be preloaded by a `-s` test script;
  `load()` them at run time.
- `Input.parse_input_event` is queued: read the result a few frames later. Headless runs
  are uncapped, so set `Pad.grace_ms = 0` in tests.
- Injected touch positions are window pixels and are scaled to game units; a headless window
  is small.
- Screenshots need a real window: run without `--headless` and with
  `--rendering-driver opengl3`.
- The machine has no python, node, jq, ffmpeg or ImageMagick. Use PowerShell (for example
  `ConvertFrom-Json`, a GifBitmapEncoder snippet for GIFs) or Godot scripts.

## Builds and tablet
- The PC build fails to overwrite `MechBrawler.exe` while the game is running: ask the
  parent to close it, or build to a new name.
- `tools/build_android.ps1` run from a worktree puts the APK in `.worktrees/builds`; export
  to the real `builds` folder by hand from a worktree.
- Install into the Kids profile (user 12) then `pm install-existing --user 0`. Amazon Kids
  can block a newly installed app ("Time Limits check") until the parent adds it to the
  child's profile (Settings > Profiles & Family Library > the child > Add Content > Share
  Content > Apps).
- `am start --user 0` does not show anything while the tablet is on the child's profile.
- Intent extras do not reach Godot (the launcher activity drops them); use export
  `extra_args` for the `--perf-test` build and restore it afterwards.
- Read the in-game PERF line with `adb logcat -d | Select-String -CaseSensitive "PERF x"`.
- Back up `D:\Workspace\AndroidDev\keystore`: without the same keystore, updates fail and the
  only way forward would wipe the saves.

## PixelLab traps (12-12)
- Loose-image animation (`animate_image`) turns the mech towards the camera. Use a rigged
  side-view character: `create_character_pro_flash` with the chosen picture as first frame,
  2 directions, side view, then `animate_character` skeleton v3, direction east only.
- Template fight clips (lead-jab, cross-punch, uppercut, taking-punch, jumping) also turn the
  mech to the camera. Use custom v3 actions that say "staying in side profile facing right".
  walking-8-frames and breathing-idle stay side-on.
- `create_character_pro_flash` from a style image alone came out blobby; the side-scroller
  template made a blob too.
- v3 often strikes with the wrong arm and mixes up "near" and "far" arm. Pick frames from
  several takes and mark sockets by hand; check every frame by eye.
- PixelLab's own west view looks like a different mech: flip the east picture instead.
- Frames include a drawn ground shadow: `pack_pixellab.gd` removes it (the game draws its own).
- PixelLab adds hand grips to guns even when told not to: erase them.
- Recolouring Rustback in PowerShell, then `edit_image_pro_flash`, works well for variants.
- Plan: 2000 generations a month, reset on the 11th; music and sound need a higher tier.
  Rustback took about 58, with weapons about 100.
