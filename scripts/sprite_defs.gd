extends RefCounted
## Layout of every character sprite sheet in art/. Shared by the sprite painter
## (tools/make_sprites.gd) and the game (sprites.gd), so they always agree.
##
## Each sheet is one PNG strip of equal-sized frames, in the order the animations
## are listed. w x h = one frame in pixels. ox = the x pixel of the character's
## feet centre (the feet are on the bottom row). Characters face right.
## One sprite pixel = 2 game units, so it lines up with the chunky-pixel screen.
##
## To replace a sheet with real art later, keep the same frame size, order and
## feet position, and just swap the PNG.

const MECH_ANIMS := [["idle", 4], ["walk", 12], ["jump", 2], ["jab", 3], ["jab2", 3], ["upper", 3], ["hurt", 3], ["shoot", 1], ["shoot_walk", 12],
	["shoot_idle", 4], ["shoot_jump", 2]]
## "shoot_*" = the idle / walk / jump pose with the arm blaster raised. The mech
## stays in these while its gun is out (Player.stance == "gun").
## Dreadferno, the Riftborn kaiju the player can pilot: no gun poses, "breath" = jaws open
## for the fire breath (one pose per head angle). Its frames are wide (long arms in front, a long tail behind), so the
## sheet is laid out in rows of 25 frames ("cols") to stay under the tablet's 8192 px texture limit.
## Mechs drawn with PixelLab (tools/pack_pixellab.gd): the same animations, walking on 8 frames.
const PIXELLAB_MECH_ANIMS := [["idle", 4], ["walk", 8], ["jump", 2], ["jab", 3], ["jab2", 3], ["upper", 3], ["hurt", 3], ["shoot", 1],
	["shoot_walk", 8], ["shoot_idle", 4], ["shoot_jump", 2],
	["wthrust", 3], ["wswing", 3], ["wsmash", 3], ["wthrust_l", 3], ["wswing_l", 3], ["wsmash_l", 3]]
## Mechs that strike on the move: the mech moves plus "legs", their walk with everything above the hips painted out (sprite_defs "legs")
const WALK_STRIKE_ANIMS := PIXELLAB_MECH_ANIMS + [["legs", 8]]
const CREATURE_ANIMS := [["idle", 4], ["walk", 8], ["jump", 2], ["jab", 3], ["jab2", 3], ["upper", 3], ["hurt", 3],
	["breath_down", 2], ["breath", 2], ["breath_up1", 2], ["breath_up2", 2], ["breath_up3", 2],
	# the same five head angles while walking (the legs keep stepping while it breathes)
	["breath_down_walk", 8], ["breath_walk", 8], ["breath_up1_walk", 8], ["breath_up2_walk", 8], ["breath_up3_walk", 8]]
## Dreadferno drawn with PixelLab: the same, but each claw strike has 5-6 frames so the arm swings smoothly.
const PIXELLAB_CREATURE_ANIMS := [["idle", 4], ["walk", 8], ["jump", 2], ["jab", 5], ["jab2", 6], ["upper", 6], ["hurt", 3],
	["breath_down", 2], ["breath", 2], ["breath_up1", 2], ["breath_up2", 2], ["breath_up3", 2],
	["breath_down_walk", 8], ["breath_walk", 8], ["breath_up1_walk", 8], ["breath_up2_walk", 8], ["breath_up3_walk", 8]]
## The breath poses turn the head to where the fire goes: degrees, up is positive
## (player.gd picks the one nearest the aim).
const BREATH_PITCH := {"breath_down": -30.0, "breath": 0.0, "breath_up1": 25.0, "breath_up2": 50.0, "breath_up3": 75.0}
const BOSS_ANIMS := [["idle", 2], ["walk", 8], ["windup", 1], ["strike", 2], ["hurt", 1], ["fire", 2], ["charge", 2], ["slam", 2]]

## A kaiju sheet is the boss frames plus "vent": the chest open, venting heat (kaiju.gd draws it after an attack).
const KAIJU_ANIMS := [["idle", 2], ["walk", 8], ["windup", 1], ["strike", 2], ["hurt", 1], ["fire", 2], ["charge", 2], ["slam", 2], ["vent", 2]]

const SHEETS := {
	# the player's mechs (all share the same animations; bigger mechs have bigger frames)
	# "pixellab": made with PixelLab from the designer's chosen concept and packed by tools/pack_pixellab.gd
	# (make_sprites.gd leaves it alone)
	"rustback": {"w": 144, "h": 128, "ox": 64, "anims": WALK_STRIKE_ANIMS, "pixellab": true, "legs": "legs",
		"mount_off": Vector2(-20.5, -0.5), "gun_pivot": Vector2(-6.0, 196.0), "waist": 61},     # waist: the row where a strike's top meets walking legs: the hip belt (row 80 cut through the thighs and tore)
	"mech_sparrow": {"w": 144, "h": 128, "ox": 64, "anims": WALK_STRIKE_ANIMS, "pixellab": true, "mount_top": true, "mount_off": Vector2(-9.0, -4.33), "legs": "legs",
		"gun_pivot": Vector2(-6.0, 196.0), "waist": 64},
	"mech_grunt": {"w": 144, "h": 128, "ox": 64, "anims": WALK_STRIKE_ANIMS, "pixellab": true, "mount_top": true, "mount_off": Vector2(-19.46, -52.18), "legs": "legs",     # Rustback's frames restyled as Grunt MK1 (tools/prep_mech.gd, pack_pixellab ALIAS)
		"gun_pivot": Vector2(-6.0, 196.0), "waist": 61},
	"mech_stormcaller": {"w": 144, "h": 128, "ox": 64, "anims": WALK_STRIKE_ANIMS, "pixellab": true, "mount_top": true, "mount_off": Vector2(-7.33, -38.86), "legs": "legs",     # Rustback's frames restyled as Stormcaller (tools/prep_mech.gd, pack_pixellab ALIAS)
		"gun_pivot": Vector2(-6.0, 196.0), "waist": 61},
	"mech_viper": {"w": 144, "h": 128, "ox": 64, "anims": WALK_STRIKE_ANIMS, "pixellab": true, "mount_top": true, "mount_off": Vector2(-25, -32), "legs": "legs",     # Rustback's frames restyled as Viper Frame (tools/prep_mech.gd, pack_pixellab ALIAS)
		"gun_pivot": Vector2(-6.0, 196.0), "waist": 61},
	"mech_ironclad": {"w": 144, "h": 128, "ox": 64, "anims": WALK_STRIKE_ANIMS, "pixellab": true, "mount_top": true, "mount_off": Vector2(-14.0, -48.17), "legs": "legs",     # Rustback's frames restyled as Ironclad (tools/prep_mech.gd, pack_pixellab ALIAS)
		"gun_pivot": Vector2(-6.0, 196.0), "waist": 61},
	"mech_medic": {"w": 144, "h": 128, "ox": 64, "anims": WALK_STRIKE_ANIMS, "pixellab": true, "legs": "legs",     # Rustback's frames restyled as Medic (tools/prep_mech.gd keep, pack_pixellab ALIAS)
		"mount_off": Vector2(-29.0, -5.09), "gun_pivot": Vector2(-6.0, 196.0), "waist": 61},
	"mech_phoenix": {"w": 144, "h": 128, "ox": 64, "anims": WALK_STRIKE_ANIMS, "pixellab": true, "legs": "legs",     # Rustback's frames restyled as Phoenix Prime (tools/prep_mech.gd keep, pack_pixellab ALIAS)
		"mount_off": Vector2(-8.55, -49.82), "gun_pivot": Vector2(-6.0, 196.0), "waist": 61},
	"mech_specter": {"w": 144, "h": 128, "ox": 64, "anims": WALK_STRIKE_ANIMS, "pixellab": true, "mount_top": true, "mount_off": Vector2(-20.19, -22.76), "legs": "legs",     # Rustback's frames restyled as Specter Zero (tools/prep_mech.gd, pack_pixellab ALIAS)
		"gun_pivot": Vector2(-6.0, 196.0), "waist": 61},
	"mech_colossus": {"w": 208, "h": 200, "ox": 80, "anims": WALK_STRIKE_ANIMS, "pixellab": true, "legs": "legs", "waist": 104, "arm_ref": ["wthrust", 1],
		"gun_pivot": Vector2(-58.0, 340.0), "prescaled": 1.3, "mount_off": Vector2(-9, 23.5)},     # Titan class like Leviathan (Colossus: concept B, 2026-12-16); the cannon base per frame is in mounts.json
	"mech_leviathan": {"w": 200, "h": 200, "ox": 68, "anims": WALK_STRIKE_ANIMS, "pixellab": true, "legs": "legs", "waist": 104, "arm_ref": ["wthrust", 1],
		"mount_off": Vector2(-7, -14), "gun_pivot": Vector2(-4.0, 296.0), "prescaled": 1.3, "hull_dome": true, "dome_box": Rect2i(15, 30, 50, 30), "left_handed": true},     # prescaled: drawn at Titan size (size 1.3), so weapon positions are not scaled again. legs: the walk drawn under a strike on the move, with everything above the hips cut away
	"mech_dreadferno": {"w": 192, "h": 168, "ox": 100, "anims": PIXELLAB_CREATURE_ANIMS, "cols": 25, "pixellab": true,
		"strike": {"jab": 4, "jab2": 3, "upper": 3},     # the frame each claw strike lands on (player.sprite_pose)
		"swing": 1.35,     # its claw combo takes this much longer than a mech's punches (player.combo_move), so the swing reads
		"mouth": Vector2(76.0, 180.0)},     # where its jaws are (game units from the feet; the head does not turn, so one spot for every breath pose)
	"mech_inferno": {"w": 160, "h": 160, "ox": 60, "anims": WALK_STRIKE_ANIMS, "pixellab": true, "legs": "legs", "waist": 110, "arm_ref": ["wthrust", 1], "mount_top": true, "mount_off": Vector2(-17, -57), "prescaled": 1.2,
		"gun_pivot": Vector2(10.0, 250.0)},     # drawn natively at Mythical size, like Leviathan and Rift Titan (tools/prep_legs.gd, pack_pixellab PACKS)
	"mech_rifttitan": {"w": 200, "h": 200, "ox": 84, "anims": WALK_STRIKE_ANIMS, "pixellab": true, "legs": "legs", "waist": 104, "arm_ref": ["wthrust", 1],
		"gun_pivot": Vector2(20.0, 322.0), "prescaled": 1.3, "mount_off": Vector2(-1.5, -17.5), "left_handed": true},     # drawn natively at Titan-class size like Leviathan (tools/prep_legs.gd, pack_pixellab PACKS), weapon positions not scaled again
	"mech_glacior": {"w": 184, "h": 200, "ox": 64, "anims": WALK_STRIKE_ANIMS, "pixellab": true, "legs": "legs", "waist": 112, "arm_ref": ["wthrust", 1],
		"gun_pivot": Vector2(-58.0, 340.0), "prescaled": 1.3, "mount_off": Vector2(0.0, -20.0), "gun_behind": true},     # ice titan (Glacior: concept B, 2026-12-16); gun on a platform on the FAR shoulder (mounts.json per frame)
	# more friendly Riftborn: same frame and head position as Dreadferno, so the breath comes
	# out of the jaws in the same place (player.mouth_offset)
	"mech_shivertail": {"w": 256, "h": 204, "ox": 143, "anims": PIXELLAB_CREATURE_ANIMS, "cols": 25, "pixellab": true,
		"strike": {"jab": 3, "jab2": 4, "upper": 4}, "swing": 1.35,
		"mouth": Vector2(76.0, 180.0)},     # (placeholder size and mouth; packed by tools/pack_pixellab.gd, which writes the real mouth json)
	"mech_voltwing": {"w": 256, "h": 252, "ox": 94, "anims": PIXELLAB_CREATURE_ANIMS, "cols": 25, "pixellab": true,
		"strike": {"jab": 3, "jab2": 4, "upper": 4}, "swing": 1.35,
		"mouth": Vector2(76.0, 180.0)},     # (placeholder size and mouth; packed by tools/pack_pixellab.gd, which writes the real mouth json)
	# Dreadferno EVOLVED: painted on the same skeleton at "paint" [w, h, ox] (a little more room for its
	# long tail and crest), then blown up 1.25x (Mechs "art") before the shading and outline.
	"mech_dreadblaze": {"w": 256, "h": 236, "ox": 141, "anims": PIXELLAB_CREATURE_ANIMS, "cols": 25, "pixellab": true,
		"strike": {"jab": 3, "jab2": 4, "upper": 4}, "swing": 1.35,
		"mouth": Vector2(76.0, 180.0)},     # (placeholder size and mouth; packed by tools/pack_pixellab.gd, which writes the real mouth json)
	# bosses
	"kaiju_scorchback": {"w": 195, "h": 190, "ox": 92, "unit": 2.89, "pixellab": true, "anims": KAIJU_ANIMS},   # PixelLab SCORCHBACK (tools/pack_kaiju_scorchback.gd), drawn by kaiju._draw_sheet
	"kaiju_stormwing": {"w": 187, "h": 175, "ox": 94, "unit": 3.23, "pixellab": true, "anims": KAIJU_ANIMS},   # PixelLab STORMWING (tools/pack_kaiju_stormwing.gd), drawn by kaiju._draw_sheet
	"kaiju_tidefang": {"w": 190, "h": 180, "ox": 95, "unit": 3.4, "pixellab": true, "anims": KAIJU_ANIMS},   # PixelLab TIDEFANG (tools/pack_kaiju_tidefang.gd), drawn by kaiju._draw_sheet
	"kaiju_riftmother": {"w": 184, "h": 192, "ox": 92, "unit": 3.29, "pixellab": true, "anims": KAIJU_ANIMS},   # PixelLab RIFT MOTHER (tools/pack_kaiju_riftmother.gd), drawn by kaiju._draw_sheet
	"kaiju_pyraxis": {"w": 185, "h": 186, "ox": 88, "unit": 3.4, "pixellab": true, "anims": KAIJU_ANIMS},   # PixelLab PYRAXIS (tools/pack_kaiju_pyraxis.gd), drawn by kaiju._draw_sheet
	"kaiju_glacimaw": {"w": 178, "h": 189, "ox": 83, "unit": 2.64, "pixellab": true, "anims": KAIJU_ANIMS},   # PixelLab GLACIMAW (tools/pack_kaiju_glacimaw.gd), drawn by kaiju._draw_sheet
	"boss_wrecker": {"w": 156, "h": 156, "ox": 78, "unit": 1.9, "pixellab": true, "anims": BOSS_ANIMS},   # PixelLab WRECKER-01 (tools/pack_boss_wrecker.gd); attack poses are tilted in code (boss._pose)
	"boss_volt": {"w": 144, "h": 159, "ox": 68, "unit": 1.6, "pixellab": true, "anims": BOSS_ANIMS},   # PixelLab VOLT HOUND (tools/pack_boss_volt.gd), tinted for the Act 2 hounds
	"boss_crusher": {"w": 187, "h": 159, "ox": 76, "unit": 1.7, "pixellab": true, "anims": BOSS_ANIMS},   # PixelLab CRUSHER (tools/pack_boss_crusher.gd), tinted for the Act 2 crushers
	"boss_wrecker2": {"w": 154, "h": 157, "ox": 73, "unit": 1.9, "pixellab": true, "anims": BOSS_ANIMS},   # PixelLab WRECKER MK2 (tools/pack_boss_wrecker2.gd)
	"boss_volt2": {"w": 144, "h": 158, "ox": 62, "unit": 2.0, "pixellab": true, "anims": BOSS_ANIMS},   # PixelLab VOLT KING (tools/pack_boss_volt2.gd)
	"boss_overlord": {"w": 112, "h": 161, "ox": 55, "unit": 2.0, "pixellab": true, "anims": BOSS_ANIMS},   # PixelLab THE OVERLORD (tools/pack_boss_overlord.gd), tinted gold for the Scrap King
	"boss_mower": {"w": 159, "h": 167, "ox": 69, "unit": 1.9, "pixellab": true, "anims": BOSS_ANIMS},   # PixelLab LAWN TYRANT (tools/pack_boss_mower.gd)
	"boss_harvester": {"w": 113, "h": 152, "ox": 47, "unit": 2.1, "pixellab": true, "anims": BOSS_ANIMS},   # PixelLab THRESHER (tools/pack_boss_harvester.gd)
	"boss_stinger": {"w": 129, "h": 155, "ox": 61, "unit": 2.0, "pixellab": true, "anims": BOSS_ANIMS},   # PixelLab SAND STINGER (tools/pack_boss_stinger.gd)
	"boss_warden": {"w": 118, "h": 163, "ox": 57, "unit": 2.0, "pixellab": true, "anims": BOSS_ANIMS},   # PixelLab DUNE WARDEN (tools/pack_boss_warden.gd), tinted for the Act 2 wardens
	"boss_ape": {"w": 172, "h": 153, "ox": 74, "unit": 2.1, "pixellab": true, "anims": BOSS_ANIMS},   # PixelLab IRON APE (tools/pack_boss_ape.gd), tinted for the Act 2 apes
	"boss_idol": {"w": 131, "h": 156, "ox": 62, "unit": 2.0, "pixellab": true, "anims": BOSS_ANIMS},   # PixelLab STONE IDOL (tools/pack_boss_idol.gd)
	# enemy robots of the early Earth stages: Riftborn machines drawn with PixelLab (tools/pack_riftborn_enemies.gd).
	# "unit" = game units per sprite pixel (default 2): the pictures are bigger than the old ones, so they are drawn smaller.
	"scrapper": {"w": 124, "h": 115, "ox": 61, "unit": 1.4, "pixellab": true,
		"anims": [["idle", 2], ["walk", 8], ["windup", 1], ["strike", 2], ["hurt", 2]]},
	"gunner": {"w": 124, "h": 118, "ox": 64, "unit": 1.35, "pixellab": true,
		"anims": [["idle", 2], ["walk", 8], ["windup", 2], ["fire", 3], ["hurt", 2]]},
	"bruiser": {"w": 161, "h": 162, "ox": 80, "unit": 1.3, "pixellab": true,
		"anims": [["idle", 2], ["walk", 8], ["windup", 1], ["strike", 2], ["hurt", 2]]},
	# robots met beyond the city (stages 7-12): Riftborn machines too, same pipeline as above
	"hopper": {"w": 116, "h": 112, "ox": 57, "unit": 1.3, "pixellab": true, "faces_left": true,
		"anims": [["idle", 2], ["walk", 8], ["windup", 1], ["strike", 2], ["hurt", 2]]},
	"sniper": {"w": 119, "h": 114, "ox": 64, "unit": 1.4, "pixellab": true,
		"anims": [["idle", 2], ["walk", 8], ["windup", 2], ["fire", 3], ["hurt", 2]]},
	"mortar": {"w": 139, "h": 128, "ox": 65, "unit": 1.4, "pixellab": true,
		"anims": [["idle", 2], ["walk", 8], ["windup", 2], ["fire", 3], ["hurt", 2]]},
	# the rooted Riftborn creatures (tools/pack_riftborn_creatures.gd): drawn by riftborn.gd
	"tendrilpod": {"w": 97, "h": 127, "ox": 48, "unit": 1.3, "pixellab": true,
		"anims": [["idle", 8], ["lash", 9], ["spit", 9], ["hurt", 5]]},
	"broodegg": {"w": 83, "h": 90, "ox": 41, "unit": 1.25, "pixellab": true,
		"anims": [["idle", 8], ["hurt", 5]]},
	"rift": {"w": 82, "h": 105, "ox": 41, "unit": 1.8, "pixellab": true,
		"anims": [["idle", 8]]},
	"skitterwing": {"w": 90, "h": 59, "ox": 41, "unit": 1.45, "pixellab": true,
		"anims": [["idle", 8], ["screech", 7], ["swoop", 9], ["hurt", 5]]},
	"spitbloat": {"w": 97, "h": 84, "ox": 49, "unit": 1.15, "pixellab": true,
		"anims": [["idle", 8], ["windup", 9], ["spit", 9], ["hurt", 5]]},
	"shellback": {"w": 121, "h": 86, "ox": 58, "unit": 1.3, "pixellab": true,
		"anims": [["idle", 1], ["walk", 8], ["windup", 9], ["charge", 8], ["hurt", 5]]},
	"riftbrute": {"w": 123, "h": 122, "ox": 58, "unit": 1.8, "pixellab": true,
		"anims": [["idle", 1], ["walk", 8], ["windup", 9], ["slam", 6], ["throw", 9], ["hurt", 5]]},
	# the loot box: a futuristic treasure chest (menu.gd ChestView). "glow" = seams lit up,
	# "open" = the lid swinging up, last frame fully open with light pouring out.
	"chest": {"w": 72, "h": 64, "ox": 36, "anims": [["closed", 1], ["glow", 2], ["open", 4]]},
}


## Index of frame i of an animation within its sheet (i wraps around).
static func frame_index(sheet: String, anim: String, i: int) -> int:
	var start := 0
	for a in SHEETS[sheet].anims:
		if a[0] == anim:
			return start + posmod(i, a[1])
		start += a[1]
	return 0


static func frame_count(sheet: String, anim: String) -> int:
	for a in SHEETS[sheet].anims:
		if a[0] == anim:
			return a[1]
	return 1


static func total_frames(sheet: String) -> int:
	var n := 0
	for a in SHEETS[sheet].anims:
		n += a[1]
	return n


## Where frame number idx sits in its sheet, in pixels (top-left corner). A sheet is one
## strip, or several rows of "cols" frames when a single strip would pass the tablet's
## 8192 px texture limit.
static func frame_pos(sheet: String, idx: int) -> Vector2i:
	var d: Dictionary = SHEETS[sheet]
	var cols := columns(sheet)
	if cols <= 0:
		return Vector2i(idx * d.w, 0)
	return Vector2i((idx % cols) * d.w, (idx / cols) * d.h)


## The size of a sheet's PNG in pixels.
static func sheet_size(sheet: String) -> Vector2i:
	var d: Dictionary = SHEETS[sheet]
	var total := total_frames(sheet)
	var cols := columns(sheet)
	if cols <= 0:
		return Vector2i(total * d.w, d.h)
	return Vector2i(mini(cols, total) * d.w, ceili(float(total) / cols) * d.h)


## How many frames sit side by side in a sheet: its "cols", or 0 = one strip. A sheet
## without "cols" that would be wider than MAX_WIDTH is wrapped into rows by itself.
const MAX_WIDTH := 8192
static func columns(sheet: String) -> int:
	var d: Dictionary = SHEETS[sheet]
	var cols: int = d.get("cols", 0)
	if cols <= 0 and total_frames(sheet) * int(d.w) > MAX_WIDTH:
		cols = MAX_WIDTH / int(d.w)
	return cols
