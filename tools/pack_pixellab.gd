extends SceneTree
## Packs mech frames made with PixelLab (from the designer's chosen concept) into a game sprite
## sheet with the layout in scripts/sprite_defs.gd. The raw PixelLab frames live in
## tools/pixellab/<sheet>/<anim>/frame_NNN.png (a .gdignore keeps Godot from importing them).
## Gun pictures in tools/pixellab/guns/ are copied to art/gun_<id>.png.
## For each animation it: picks the frames the game uses, removes the ground shadow PixelLab
## draws (the game draws its own), lines every animation up on the same anchor (the middle of
## the hull, the bottom of the feet), and copies the frames into the sheet.
##
## Run: godot --headless --path . --quit-after 300 -s tools/pack_pixellab.gd
## then: godot --headless --path . --import
## Pass "-- measure" to only print the size the frames need (to set w / h / ox in sprite_defs.gd).

const Defs = preload("res://scripts/sprite_defs.gd")
const SRC := "res://tools/pixellab/"
const OUT := "res://art/"

## sheet -> game animation -> [source folder, source frame numbers in order]
const PACKS := {
	"rustback": {
		"idle": ["idle", [0, 1, 2, 3]],
		"walk": ["walk", [0, 1, 2, 3, 4, 5, 6, 7]],
		"legs": ["legs", [0, 1, 2, 3, 4, 5, 6, 7]],     # the walk with everything above the hips painted out: legs for a strike on the move
		"jump": ["jump", [1, 4]],
		"jab": ["jab", [1, 2, 3]],
		"jab2": ["jab2", [2, 3, 4]],
		"upper": ["upper", [2, 3, 4]],
		"hurt": ["hurt", [1, 2, 4]],
		"shoot": ["idle", [0]],
		"shoot_walk": ["walk", [0, 1, 2, 3, 4, 5, 6, 7]],
		"shoot_idle": ["idle", [0, 1, 2, 3]],
		"shoot_jump": ["jump", [1, 4]],
		# the weapon combo (a melee weapon on the arm socket): every hit thrown with the RIGHT arm. Facing
		# right that is the near arm; facing left the game flips the picture, so the "_l" moves are thrown
		# with the far arm (PixelLab mixed up near and far in the names, so the folders are swapped).
		# facing right: PixelLab kept throwing these with the far arm, so each frame is picked by eye from
		# the takes where the near arm strikes ([folder, frame] pairs)
		"wthrust": [["wthrust_pod", 2], ["wthrust_far", 3], ["wthrust_far", 4]],
		"wswing": [["wswing_pod", 3], ["wthrust_pod", 3], ["upper", 4]],
		"wsmash": [["upper", 2], ["upper", 3], ["upper", 4]],     # facing right the 3rd hit is an uppercut
		"wthrust_l": ["wthrust_near", [2, 3, 4]],
		"wswing_l": ["jab2", [2, 3, 4]],
		"wsmash_l": ["wsmash_far", [2, 3, 4]],
	},
	# Sparrow-X: every move animated from the chosen concept picture (tools/pixellab/mech_sparrow/concept.png,
	# frame 0 of each take); walk frame 0 is that picture, so the walk uses 1-8
	# Dreadferno, Riftborn redesign (concept A): every move animated from the concept picture
	"mech_dreadferno": {
		"idle": ["idle", [0, 1, 2, 3]],
		"walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"jump": ["jump", [3, 4]],
		"jab": ["tween_lunge", [2, 3, 4, 5, 6]],     # PixelLab in-betweens from the standing pose to the lunge (end pose edited from the concept)
		"jab2": ["tween_down", [0, 1, 2, 3, 4, 6]],      # from the raised arm down to a low slash
		"upper": ["tween_up", [1, 2, 3, 4, 5, 6]],       # from the low hunch up to the claw raised overhead
		"hurt": ["hurt", [1, 2, 3]],
		# the head turned to each breath angle (jaws open; edited from the roar frame, tools/pixellab/mech_dreadferno/heads)
		"breath_down": ["heads", [1, 1]],
		"breath": ["heads", [0, 0]],
		"breath_up1": ["heads", [2, 2]],
		"breath_up2": ["heads", [3, 3]],
		"breath_up3": ["heads", [4, 4]],
		# breathing on the move: the walk, with the breath pose's head put on in _breath_heads
		"breath_down_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"breath_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"breath_up1_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"breath_up2_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"breath_up3_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
	},
	# Dreadblaze: every move is a PixelLab animation of the approved concept (tools/pixellab/mech_dreadblaze/concepts/base_redraw2.png);
	# the strikes' swoosh frames are skipped (the game draws its own claw slash)
	"mech_dreadblaze": {
		"idle": ["idle", [0, 1, 2, 3]],
		"walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"jump": ["jump", [3, 4]],
		"jab": ["jab", [0, 4, 5, 7, 8]],
		"jab2": ["jab2", [1, 3, 5, 7, 8, 8]],
		"upper": ["upper", [1, 2, 3, 8, 8, 8]],
		"hurt": ["hurt", [2, 3, 4]],
		"breath_down": ["heads", [1, 1]],
		"breath": ["heads", [0, 0]],
		"breath_up1": ["heads", [2, 2]],
		"breath_up2": ["heads", [3, 3]],
		"breath_up3": ["heads", [4, 4]],
		"breath_down_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"breath_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"breath_up1_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"breath_up2_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"breath_up3_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
	},
	# Shivertail: PixelLab animations of the approved concept B (tools/pixellab/mech_shivertail/concepts/base_redraw.png), drawn at about
	# Dreadferno's size; the strikes skip PixelLab's swoosh frames (the game draws its own claw slash)
	"mech_shivertail": {
		"idle": ["idle", [0, 1, 2, 3]],
		"walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"jump": ["jump", [3, 4]],
		"jab": ["jab", [0, 4, 5, 7, 8]],
		"jab2": ["jab2", [1, 3, 5, 7, 8, 8]],
		"upper": ["upper", [1, 2, 5, 6, 8, 8]],
		"hurt": ["hurt", [2, 3, 4]],
		"breath_down": ["heads", [1, 1]],
		"breath": ["heads", [0, 0]],
		"breath_up1": ["heads", [2, 2]],
		"breath_up2": ["heads", [3, 3]],
		"breath_up3": ["heads", [4, 4]],
		"breath_down_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"breath_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"breath_up1_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"breath_up2_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"breath_up3_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
	},
	# Voltwing: PixelLab animations of the approved concept B (tools/pixellab/mech_voltwing/concepts/base_redraw.png), drawn at about
	# Dreadferno's size; the strikes skip PixelLab's swoosh frames (the game draws its own claw slash)
	"mech_voltwing": {
		"idle": ["idle", [0, 1, 2, 3]],
		"walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"jump": ["jump", [2, 3]],
		"jab": ["jab", [0, 3, 5, 7, 8]],
		"jab2": ["jab2", [1, 3, 5, 7, 8, 8]],
		"upper": ["upper", [1, 2, 4, 6, 8, 8]],
		"hurt": ["hurt", [2, 3, 4]],
		"breath_down": ["heads", [1, 1]],
		"breath": ["heads", [0, 0]],
		"breath_up1": ["heads", [2, 2]],
		"breath_up2": ["heads", [3, 3]],
		"breath_up3": ["heads", [4, 4]],
		"breath_down_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"breath_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"breath_up1_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"breath_up2_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"breath_up3_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
	},
	"mech_sparrow": {
		"idle": ["idle", [0, 1, 2, 3]],
		"walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"legs": ["legs", [1, 2, 3, 4, 5, 6, 7, 8]],     # the walk with everything above the hips painted out: legs for a strike on the move
		"jump": ["jump", [3, 4]],
		"jab": ["jab", [2, 4, 1]],
		"jab2": ["cross", [1, 4, 0]],
		"upper": ["upper", [1, 2, 4]],
		"hurt": ["hurt", [1, 3, 4]],
		"shoot": ["idle", [0]],
		"shoot_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"shoot_idle": ["idle", [0, 1, 2, 3]],
		"shoot_jump": ["jump", [3, 4]],
		# facing right (the near arm, hanging at the hip): thrust, a low-to-high swing, and an overhead smash that
		# raises the arm up behind the hull first (PixelLab only ever raised the GUARD arm for an uppercut)
		"wthrust": [["wswing", 1], ["wswing", 3], ["wswing", 4]],
		"wswing": [["wthrust", 2], ["wswing", 4], ["wswing", 3]],
		"wsmash": [["wthrust", 3], ["wswing", 3], ["wthrust", 2]],
		"wthrust_l": ["jab", [2, 4, 1]],
		"wswing_l": [["wthrust_far", 2], ["jab", 1], ["jab", 4]],
		"wsmash_l": ["wsmash_far", [2, 1, 4]],
	},
	# Leviathan (Titan): concept A drawn natively at Titan size (tools/pixellab/leviathan/big). idle, walk, jump
	# and hurt are v3 takes from that picture; every strike is a pose drawn one at a time from it ("poses":
	# 0 the picture, 1 fist back, 2 half thrust, 3 full thrust, 4 straight punch, 5 arm up behind, 6 arm forward
	# high, 7 arm down forward, 8 fist overhead), because the animator kept turning the big mech to face the
	# camera. Facing left the game flips the same frames, so the weapon stays on the arm in front.
	"mech_leviathan": {
		"idle": ["idle", [0, 1, 2, 3]],
		"walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"legs": ["legs", [1, 2, 3, 4, 5, 6, 7, 8]],     # the walk cut off above the hips, hanging arm painted out: legs for a strike on the move
		"jump": ["jump", [1, 2]],
		"jab": ["poses", [1, 3, 2]],
		"jab2": ["poses", [2, 4, 2]],
		"upper": ["poses", [1, 2, 8]],
		"hurt": ["hurt", [1, 2, 3]],
		"shoot": ["idle", [0]],
		"shoot_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"shoot_idle": ["idle", [0, 1, 2, 3]],
		"shoot_jump": ["jump", [1, 2]],
		"wthrust": ["poses", [1, 2, 3]],
		"wswing": ["poses", [5, 6, 7]],
		"wsmash": ["poses", [8, 6, 7]],
		"wthrust_l": ["poses", [1, 2, 3]],
		"wswing_l": ["poses", [5, 6, 7]],
		"wsmash_l": ["poses", [8, 6, 7]],
	},
	# Rift Titan (Mythical, 2026-12-14): drawn natively at 184 px like Leviathan; same layout of takes and poses.
	# poses: 0 the picture, 1 fist back, 2 half thrust, 3 full thrust, 4 straight punch, 5 arm up behind, 6 arm
	# forward high, 7 arm down forward, 8 fist overhead. legs = tools/prep_legs.gd on the walk.
	"mech_rifttitan": {
		"idle": ["idle", [0, 1, 2, 3]],
		"walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"legs": ["legs", [1, 2, 3, 4, 5, 6, 7, 8]],
		"jump": ["jump", [1, 3]],
		"jab": ["poses", [1, 3, 2]],
		"jab2": ["poses", [2, 4, 2]],
		"upper": ["poses", [1, 2, 8]],
		"hurt": ["hurt", [1, 2, 3]],
		"shoot": ["idle", [0]],
		"shoot_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"shoot_idle": ["idle", [0, 1, 2, 3]],
		"shoot_jump": ["jump", [1, 3]],
		"wthrust": ["poses", [1, 2, 3]],
		"wswing": ["poses", [5, 6, 7]],
		"wsmash": ["poses", [8, 6, 7]],
		"wthrust_l": ["poses", [1, 2, 3]],
		"wswing_l": ["poses", [5, 6, 7]],
		"wsmash_l": ["poses", [8, 6, 7]],
	},
	# Colossus (Titan, 2026-12-16): concept B drawn natively at 200 px like Leviathan; same layout of takes and poses (tools/pixellab/mech_colossus: idle, walk, jump, hurt = pixminimax takes, poses = single edits where only the front arm moves)
	"mech_colossus": {
		"idle": ["idle", [0, 1, 2, 3]],
		"walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"legs": ["legs", [1, 2, 3, 4, 5, 6, 7, 8]],
		"jump": ["jump", [3, 4]],
		"jab": ["poses", [1, 3, 2]],
		"jab2": ["poses", [2, 4, 2]],
		"upper": ["poses", [1, 2, 8]],
		"hurt": ["hurt", [1, 2, 3]],
		"shoot": ["idle", [0]],
		"shoot_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"shoot_idle": ["idle", [0, 1, 2, 3]],
		"shoot_jump": ["jump", [3, 4]],
		"wthrust": ["poses", [1, 2, 3]],
		"wswing": ["poses", [5, 6, 7]],
		"wsmash": ["poses", [8, 6, 7]],
		"wthrust_l": ["poses", [1, 2, 3]],
		"wswing_l": ["poses", [5, 6, 7]],
		"wsmash_l": ["poses", [8, 6, 7]],
	},
	# Glacior (Mythical, 2026-12-16): concept B (far-shoulder cannon) drawn natively at 200 px; the base picture was redrawn without its painted cannon (PixelLab edit) and every take and pose made from that, so there is nothing to erase; the weapon platform on the far shoulder is drawn by tools/draw_platform.gd. Hurt uses takes 2 to 4 (take 1 has a red flash).
	"mech_glacior": {
		"idle": ["idle", [0, 1, 2, 3]],
		"walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"legs": ["legs", [1, 2, 3, 4, 5, 6, 7, 8]],
		"jump": ["jump", [3, 4]],
		"jab": ["poses", [1, 3, 2]],
		"jab2": ["poses", [2, 4, 2]],
		"upper": ["poses", [1, 2, 8]],
		"hurt": ["hurt", [2, 3, 4]],
		"shoot": ["idle", [0]],
		"shoot_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"shoot_idle": ["idle", [0, 1, 2, 3]],
		"shoot_jump": ["jump", [3, 4]],
		"wthrust": ["poses", [1, 2, 3]],
		"wswing": ["poses", [5, 6, 7]],
		"wsmash": ["poses", [8, 6, 7]],
		"wthrust_l": ["poses", [1, 2, 3]],
		"wswing_l": ["poses", [5, 6, 7]],
		"wsmash_l": ["poses", [8, 6, 7]],
	},
	"mech_inferno": {
		"idle": ["idle", [0, 1, 2, 3]],
		"walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"legs": ["legs", [1, 2, 3, 4, 5, 6, 7, 8]],
		"jump": ["jump", [1, 3]],
		"jab": ["poses", [1, 3, 2]],
		"jab2": ["poses", [2, 4, 2]],
		"upper": ["poses", [1, 2, 8]],
		"hurt": ["hurt", [1, 2, 3]],
		"shoot": ["idle", [0]],
		"shoot_walk": ["walk", [1, 2, 3, 4, 5, 6, 7, 8]],
		"shoot_idle": ["idle", [0, 1, 2, 3]],
		"shoot_jump": ["jump", [1, 3]],
		"wthrust": ["poses", [1, 2, 3]],
		"wswing": ["poses", [5, 6, 7]],
		"wsmash": ["poses", [8, 6, 7]],
		"wthrust_l": ["poses", [1, 2, 3]],
		"wswing_l": ["poses", [5, 6, 7]],
		"wsmash_l": ["poses", [8, 6, 7]],
	},
}


## The melee socket sits on the RIGHT arm. In the attack moves ("w..." above) that is always the fist
## furthest forward, found by _save_sockets. In the other moves the arms are marked by hand (checked by
## eye on an enlarged, gridded picture of every frame): sheet -> anim -> one entry per frame,
## [x, y, forearm angle] in frame pixels. NEAR = the right arm facing right (the arm nearer the screen,
## hanging from the round shoulder pod). FAR = the right arm facing left (the picture is flipped, so it
## is the far arm, the guard arm out in front): {frame: [x, y, angle, behind]} only where it is hidden
## (behind = draw the weapon behind the body), the rest are found like the attack moves.
const NEAR_ARM := {
	"rustback": {
		"idle": [[51, 60, 0.8], [48, 60, 0.8], [51, 61, 0.8], [51, 61, 0.8]],
		"walk": [[45, 59, 0.9], [50, 59, 0.9], [49, 58, 0.9], [46, 58, 0.9], [41, 59, 1.0], [42, 58, 1.0], [40, 61, 1.0], [42, 61, 1.0]],
		"jump": [[43, 65, 1.2], [32, 82, 1.7]],
		"hurt": [[42, 65, 1.0], [9, 45, 3.0], [35, 66, 1.8]],
		# the weapon combo facing right, marked by hand too (PixelLab often struck with the far arm)
		"wthrust": [[54, 62, 0.5], [96, 63, 0.0], [105, 61, -0.05]],
		"wswing": [[36, 62, 2.5], [111, 56, 0.0], [105, 61, 0.0]],
		"wsmash": [[76, 69, -0.9], [115, 55, -0.1], [105, 61, 0.0]],
		# facing left (the picture unflipped, the right arm is the far one): the smash raises that arm behind
		# the head first, so the weapon goes behind the body pointing up ([x, y, angle, behind])
		"wsmash_l": [[61, 8, -1.57, true], [104, 63, 0.35], [101, 70, 0.45]],
	},
	"mech_sparrow": {
		"idle": [[51, 81, 1.4], [48, 81, 1.4], [50, 81, 1.4], [57, 80, 1.3]],
		"walk": [[60, 80, 1.3], [76, 72, 0.6], [86, 70, 0.4], [86, 66, 0.3], [82, 69, 0.4], [84, 72, 0.4], [52, 78, 1.3], [41, 78, 1.4]],
		"jump": [[32, 77, 2.0], [35, 69, 2.3]],
		"hurt": [[50, 74, 1.3], [15, 71, 2.8], [36, 76, 1.5]],
		"wthrust": [[46, 82, 1.4], [102, 52, 0.0], [105, 52, 0.0]],
		"wswing": [[72, 71, 0.8], [105, 52, 0.0], [102, 52, 0.0]],
		"wsmash": [[35, 11, -2.0], [102, 52, 0.0], [72, 71, 0.8]],
		# facing left: null = found by _save_sockets (the guard fist is the one furthest forward)
		"wthrust_l": [[90, 72, 0.1], null, null],
		"wswing_l": [[97, 72, 0.5], null, null],
		"wsmash_l": [[95, 11, -1.4], [106, 24, -0.8], [97, 69, 0.5]],
	},
}
const FAR_ARM := {
	"rustback": {
		"idle": {0: [88, 50, 0.0, true]},
		"jump": {0: [86, 52, 0.0, true]},
		"hurt": {0: [90, 55, 0.3, true], 1: [78, 50, 0.3, true], 2: [90, 50, 0.3, true]},
	},
	"mech_sparrow": {
		"walk": {1: [98, 58, 0.2, true], 2: [98, 58, 0.2, true], 3: [98, 58, 0.2, true], 4: [98, 58, 0.2, true], 5: [98, 58, 0.2, true], 6: [98, 58, 0.2, true]},
		"jump": {0: [72, 70, 0.5, true], 1: [92, 60, 0.3, false]},
		"hurt": {0: [95, 62, 0.3, true], 1: [90, 60, 0.3, true], 2: [82, 65, 0.5, false]},
	},
}


## A mech made by restyling another mech's approved frames (same poses) shares that mech's frame list
## and hand-marked arm sockets: sheet -> the sheet whose PACKS / NEAR_ARM / FAR_ARM entries it uses.
## Its raw frames (tools/pixellab/<sheet>/, same folder and frame names) come from tools/prep_mech.gd.
const ALIAS := {"mech_grunt": "rustback", "mech_stormcaller": "rustback", "mech_viper": "rustback", "mech_ironclad": "rustback", "mech_phoenix": "rustback", "mech_specter": "rustback", "mech_medic": "rustback"}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var measure := "measure" in args
	var only := ""
	for a in args:
		if a.begins_with("only="):
			only = a.substr(5)
	if only != "":     # "-- only=mech_grunt": pack one sheet and leave the others alone
		_pack(only, measure)
		quit()
		return
	for sheet in PACKS:
		_pack(sheet, measure)
	if not measure:
		_copy_guns()
	quit()


## Gun pictures (tools/pixellab/guns/<id>.png) go to art/gun_<id>.png as they are
## (player.GUN_ART says where each one turns and where its muzzle is).
func _copy_guns() -> void:
	for kind in [["guns/", "gun_"], ["melee/", "melee_"]]:     # melee: arm-socket weapons (player.MELEE_ART)
		var dir: String = SRC + kind[0]
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".png"):
				_load(dir + f).save_png(ProjectSettings.globalize_path(OUT + kind[1] + f))
				print("saved ", OUT + kind[1] + f)


func _load(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.convert(Image.FORMAT_RGBA8)
	return img


## The drawn ground shadow: soft blue-grey pixels near the bottom of the picture.
func _strip_shadow(img: Image) -> void:
	var bottom := -1
	for y in range(img.get_height() - 1, -1, -1):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				bottom = y
				break
		if bottom >= 0:
			break
	for y in range(maxi(0, bottom - 10), bottom + 1):
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0 and c.b - c.r >= 0.07 and c.b >= c.g + 0.03 and c.v > 0.2 and c.v < 0.6:
				img.set_pixel(x, y, Color(0, 0, 0, 0))


## [middle of the hull (x), bottom of the feet (y)] of a frame.
func _anchor(img: Image) -> Vector2i:
	var r := img.get_used_rect()
	var top := r.position.y
	var hull_rows := int(r.size.y * 0.3)
	var sum := 0
	var n := 0
	for y in range(top, top + hull_rows):
		for x in range(r.position.x, r.end.x):
			if img.get_pixel(x, y).a > 0.5:
				sum += x
				n += 1
	return Vector2i(sum / maxi(n, 1), r.end.y - 1)


func _pack(sheet: String, measure: bool) -> void:
	var d: Dictionary = Defs.SHEETS[sheet]
	var pack: Dictionary = PACKS[ALIAS.get(sheet, sheet)]
	# every frame, shadow removed, with its offset so the animation's anchor sits at (0, 0)
	var frames := {}
	var union := Rect2i()
	var first := true
	for anim in pack:
		# [folder, [frames]] or a list of [folder, frame] pairs (frames picked from several takes)
		var picks := []
		if pack[anim][0] is Array:
			picks = pack[anim]
		else:
			for i in pack[anim][1]:
				picks.append([pack[anim][0], i])
		var list := []
		for pick in picks:
			var folder: String = pick[0]
			var i: int = pick[1]
			# every take starts from the same standing pose (frame 0): line them all up on it
			var ref := _load(SRC + sheet + "/" + ANCHOR_FROM.get(folder, folder) + "/frame_000.png")
			_strip_shadow(ref)
			var anchor := _anchor(ref)
			var img := _load(SRC + sheet + "/" + folder + "/frame_%03d.png" % i)
			_strip_shadow(img)
			if folder in FX_FOLDERS.get(sheet, []):
				_strip_fx(img)
			_drop_specks(img)
			if sheet in LARGEST_ONLY or folder == "legs":     # legs: drop bits of the cut-away top left behind
				_keep_largest(img)
			var a2 := anchor
			if anim.ends_with("jump"):
				# the game lifts the mech itself while it jumps: stand each jump frame on its own feet
				a2 = Vector2i(anchor.x, _anchor(img).y)
			_src_picks[sheet + "/" + anim] = _src_picks.get(sheet + "/" + anim, []) + [[folder, i, a2]]
			var used := img.get_used_rect()
			var rect := Rect2i(used.position - a2, used.size)
			union = rect if first else union.merge(rect)
			first = false
			list.append([img, a2])
			print("  %s %d: %d x %d" % [anim, i, used.size.x, used.size.y])
		frames[anim] = list
	print("%s needs %d x %d px, feet at x %d (the frame: w %d h %d ox %d)" % [sheet,
		union.size.x, union.size.y, -union.position.x, d.w, d.h, d.ox])
	if measure:
		return
	var size := Defs.sheet_size(sheet)
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var feet := Vector2i(int(d.ox), int(d.h) - 1)
	for a in d.anims:
		var anim: String = a[0]
		var list: Array = frames[anim]
		if list.size() != int(a[1]):
			push_error("%s %s: %d frames packed, sprite_defs wants %d" % [sheet, anim, list.size(), a[1]])
		for i in list.size():
			var img: Image = list[i][0]
			var anchor: Vector2i = list[i][1]
			var at := Defs.frame_pos(sheet, Defs.frame_index(sheet, anim, i))
			var used := img.get_used_rect()
			var dst := at + feet + used.position - anchor
			# keep inside the frame (clip anything past its edges)
			var src := used
			var lo := at - dst
			if lo.x > 0:
				src.position.x += lo.x; src.size.x -= lo.x; dst.x += lo.x
			if lo.y > 0:
				src.position.y += lo.y; src.size.y -= lo.y; dst.y += lo.y
			src.size.x = mini(src.size.x, at.x + int(d.w) - dst.x)
			src.size.y = mini(src.size.y, at.y + int(d.h) - dst.y)
			if src.size.x > 0 and src.size.y > 0:
				out.blend_rect(img, src, dst)
	if d.has("mouth"):
		_breath_heads(sheet, out)
	if d.has("legs"):
		# the legs under a strike on the move: nothing above the waist (the strike's top covers it; a belt plate
		# left there would stick out from under a top drawn a little to one side)
		for i in Defs.frame_count(sheet, d.legs):
			var at := Defs.frame_pos(sheet, Defs.frame_index(sheet, d.legs, i))
			out.fill_rect(Rect2i(at.x, at.y, int(d.w), maxi(0, int(d.waist) - LEGS_OVERLAP)), Color(0, 0, 0, 0))
	out.save_png(ProjectSettings.globalize_path(OUT + sheet + ".png"))
	print("saved ", OUT + sheet + ".png ", size)
	if d.has("legs"):
		_save_arms(sheet, out)
	if pack.has("wthrust"):
		_save_sockets(sheet, out)


## Where the right fist is in every frame (the socket a melee weapon fits onto, see player.MELEE_ART),
## pointing the way the forearm points. Saved as art/<sheet>_sockets.json: anim -> [[x, y, angle, behind], ...]
## for facing right, and anim + "@l" for facing left (the flipped picture), in game units from the feet
## (x forward, y down = negative is up), angle in radians (0 = straight ahead), behind = 1 when the weapon
## is drawn behind the body. Attack moves: the fist furthest forward; other moves: NEAR_ARM / FAR_ARM.
func _save_sockets(sheet: String, out: Image) -> void:
	var d: Dictionary = Defs.SHEETS[sheet]
	_frame = Vector2i(int(d.w), int(d.h))
	var foot_y := int(d.h) - 1
	var data := {}
	for a in d.anims:
		# the arm band: well above the legs (knees reach ~55), below the top of the hull; the weapon
		# moves reach higher (the smash) and lower
		var wide := _is_weapon_move(a[0])
		var y0 := 5 if wide else foot_y - 100
		var y1 := foot_y - 45 if wide else foot_y - 60
		var list := []
		for i in int(a[1]):
			var at := Defs.frame_pos(sheet, Defs.frame_index(sheet, a[0], i))
			var tip := Vector2(-1, -1)
			for x in range(int(d.w) - 1, -1, -1):
				for y in range(y0, y1 + 1):
					if out.get_pixel(at.x + x, at.y + y).a > 0.5:
						tip = Vector2(x, y)
						break
				if tip.x >= 0:
					break
			# the middle of the fist's front edge, and the forearm behind it
			var ys := 0.0
			var n := 0
			for y in range(int(tip.y) - 10, int(tip.y) + 11):
				if y >= 0 and y < int(d.h) and out.get_pixel(at.x + int(tip.x) - 2, at.y + y).a > 0.5:
					ys += y
					n += 1
			tip.y = ys / maxi(n, 1)
			var back := Vector2.ZERO
			n = 0
			for x in range(int(tip.x) - 18, int(tip.x) - 7):
				for y in range(int(tip.y) - 9, int(tip.y) + 10):
					if x >= 0 and y >= 0 and y < int(d.h) and out.get_pixel(at.x + x, at.y + y).a > 0.5:
						back += Vector2(x, y)
						n += 1
			var dir := Vector2(1, 0)
			if n > 0:
				dir = (tip - back / n).normalized()
			var sock := tip - dir * (4.0 + float(d.get("cuff_back", 0.0))) + Vector2(0.0, float(d.get("cuff_down", 0.0)))     # cuff_back: a big fist puts the wrist further behind its front edge
			list.append(_entry(d, sock.x, sock.y, dir.angle(), false))
		data[a[0]] = list
	# the other moves: the right arm marked by hand, for facing right (near) and left (far)
	var near: Dictionary = NEAR_ARM.get(ALIAS.get(sheet, sheet), {})
	# Rustback's hand marks sit on Rustback's cuff. A redraw with other arms ("cuff_shift": picture pixels, and
	# "auto_cuff": weapon moves use the fist found in the picture, "cuff_back" behind its front edge) fixes them.
	if d.has("cuff_shift") or d.get("auto_cuff", false):
		var shifted := {}
		for k in near:
			if d.get("auto_cuff", false) and str(k).begins_with("w"):
				continue
			var lst := []
			for m in near[k]:
				if m == null:
					lst.append(null)
				else:
					var sv: Vector2 = d.get("cuff_shift", Vector2.ZERO)
					lst.append([m[0] + sv.x, m[1] + sv.y] + m.slice(2))
			shifted[k] = lst
		near = shifted
	var far: Dictionary = FAR_ARM.get(ALIAS.get(sheet, sheet), {})
	for a in d.anims:
		var anim: String = a[0]
		var base: String = "idle" if anim == "shoot" else anim.trim_prefix("shoot_")
		if not _is_weapon_move(anim):     # an attack move is one way only (it has its own "_l" move)
			var left: Array = data[anim].duplicate()
			var hidden: Dictionary = far.get(base, {})
			for i in hidden:
				if i < left.size():
					var h: Array = hidden[i]
					left[i] = _entry(d, h[0], h[1], h[2], h[3])
			data[anim + "@l"] = left
		if near.has(base):
			var list := []
			for i in int(a[1]):
				if near[base][i % near[base].size()] == null:     # null: keep the one found above
					list.append(data[anim][i])
					continue
				var m: Array = near[base][i % near[base].size()]
				if base in TRACKED and not (sheet in NO_LOCK):     # lock the mark onto the same spot of the cuff as idle frame 0
					var r0: Array = near.idle[0]
					var hit := _match(out, Defs.frame_pos(sheet, 0), Vector2(r0[0], r0[1]), Defs.frame_pos(sheet, Defs.frame_index(sheet, anim, i)), Vector2(m[0], m[1]), CUFF_R, CUFF_SEARCH)
					m = [hit.x, hit.y, m[2]]
				list.append(_entry(d, m[0], m[1], m[2], m.size() > 3 and m[3]))
			data[anim] = list
	# facing left the right arm is the far one: lock its marks onto idle frame 0's spot too
	for a in d.anims:
		var anim2: String = a[0]
		var base2: String = "idle" if anim2 == "shoot" else anim2.trim_prefix("shoot_")
		if base2 in TRACKED and not (sheet in NO_LOCK) and data.has(anim2 + "@l") and data.has("idle@l"):
			var ref: Array = data["idle@l"][0]
			var rp := Vector2(ref[0] / 2.0 + float(d.ox), ref[1] / 2.0 + float(foot_y))
			var fixed := []
			for i in data[anim2 + "@l"].size():
				var e: Array = data[anim2 + "@l"][i]
				var g := Vector2(e[0] / 2.0 + float(d.ox), e[1] / 2.0 + float(foot_y))
				var hit := _match(out, Defs.frame_pos(sheet, 0), rp, Defs.frame_pos(sheet, Defs.frame_index(sheet, anim2, i)), g, CUFF_R, CUFF_SEARCH)
				fixed.append(_entry(d, hit.x, hit.y, e[2], e[3] == 1))
			data[anim2 + "@l"] = fixed
	# A sheet with tools/pixellab/<sheet>/marks.json: the cuff of the weapon arm in every SOURCE frame, found from a
	# marker painted on the cuff before animating (tools/pixellab/leviathan/prep notes) or placed on a zoomed picture.
	# It overrides everything above, both ways (facing left the picture is flipped, the same arm stays in front).
	var marks := _src_marks(sheet)
	if not marks.is_empty():
		for a in d.anims:
			var list := []
			for pick in _src_picks.get(sheet + "/" + a[0], []):
				var m = marks.get(pick[0], marks.get(MARKS_FROM.get(pick[0], ""), {})).get(str(pick[1]))
				if m == null:
					push_error("%s %s: no cuff mark for %s frame %d" % [sheet, a[0], pick[0], pick[1]])
					m = [0, 0, 0]
				var p: Vector2 = Vector2(int(d.ox), foot_y) + Vector2(float(m[0]), float(m[1])) - Vector2(pick[2])
				list.append(_entry(d, p.x, p.y, float(m[2]), false))
			data[a[0]] = list
			if not _is_weapon_move(a[0]):
				data[a[0] + "@l"] = list.duplicate()
	# A sheet with tools/pixellab/<sheet>/mounts.json (same layout as marks.json, [x, y] per source frame): where the
	# shoulder cannon's base sits in every frame, found by tools (the dark socket of Rift Titan's arch platform).
	# Saved as data["mount"][anim] -> [[x, y], ...] in game units from the feet (x forward, y UP).
	var mpath := ProjectSettings.globalize_path(SRC + sheet + "/mounts.json")
	if FileAccess.file_exists(mpath):
		var mounts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(mpath))
		var mount := {}
		for a in d.anims:
			var mlist := []
			for pick in _src_picks.get(sheet + "/" + a[0], []):
				var mm = mounts.get(pick[0], mounts.get(MARKS_FROM.get(pick[0], ""), {})).get(str(pick[1]))
				if mm == null:
					push_error("%s %s: no mount mark for %s frame %d" % [sheet, a[0], pick[0], pick[1]])
					mm = [0, 0]
				var mp: Vector2 = Vector2(int(d.ox), foot_y) + Vector2(float(mm[0]), float(mm[1])) - Vector2(pick[2])
				mlist.append([snappedf((mp.x - float(d.ox)) * 2.0, 0.1), snappedf(-(mp.y - float(foot_y)) * 2.0, 0.1)])
			mount[a[0]] = mlist
		data["mount"] = mount
	# the shoulder gun rides on the hull: how far the hull top has moved from idle frame 0 in every frame
	if d.has("gun_pivot"):
		var gp: Vector2 = d.gun_pivot
		var hp := Vector2(gp.x / 2.0 + float(d.ox), float(foot_y) - gp.y / 2.0 + HULL_DOWN)
		var hull := {}
		var dome0 := _dome_centre(out, Defs.frame_pos(sheet, 0), d.get("dome_box", Rect2i(30, 5, 70, 45)))
		for a in d.anims:
			if d.get("hull_dome", false):     # a rigid glass dome on the hull: follow its middle (steadier than matching pictures)
				var ds := []
				for i in int(a[1]):
					var c := _dome_centre(out, Defs.frame_pos(sheet, Defs.frame_index(sheet, a[0], i)), d.get("dome_box", Rect2i(30, 5, 70, 45)))
					ds.append([(c.x - dome0.x) * 2.0, -(c.y - dome0.y) * 2.0])
				hull[a[0]] = ds
				continue
			# the move's first frame against idle frame 0, then each frame against the move's first frame (frames of one
			# move look alike, so the match is steady; matching every frame to idle 0 jumped about on the walk)
			var first_at := Defs.frame_pos(sheet, Defs.frame_index(sheet, a[0], 0))
			var first := _match(out, Defs.frame_pos(sheet, 0), hp, first_at, hp, HULL_R, HULL_SEARCH)
			var shifts := []
			for i in int(a[1]):
				var hit := first if i == 0 else _match(out, first_at, first, Defs.frame_pos(sheet, Defs.frame_index(sheet, a[0], i)), first, HULL_R_MOVE, HULL_SEARCH_MOVE)
				shifts.append([(hit.x - hp.x) * 2.0, -(hit.y - hp.y) * 2.0])     # game units, x forward, y up
			hull[a[0]] = shifts
		data["hull"] = hull
		# "mount_top": the cannon rests ON the hull top in every frame: from the tracked pivot, the highest picture
		# pixel in a narrow window (not above the head by more than MOUNT_UP picture pixels, so a raised arm is ignored)
		if d.get("mount_top", false) and not FileAccess.file_exists(ProjectSettings.globalize_path(SRC + sheet + "/mounts.json")):
			var mt := {}
			for a in d.anims:
				var ml := []
				for i in int(a[1]):
					var at2 := Defs.frame_pos(sheet, Defs.frame_index(sheet, a[0], i))
					var sh: Array = hull[a[0]][i]
					var cx2 := hp.x + float(sh[0]) / 2.0
					var cy2 := hp.y - float(sh[1]) / 2.0
					var top_y := int(cy2) + 12
					for x2 in range(int(cx2) - MOUNT_WIN, int(cx2) + MOUNT_WIN + 1):
						for y2 in range(maxi(0, int(cy2) - MOUNT_UP), int(cy2) + 16):
							if x2 >= 0 and x2 < int(d.w) and out.get_pixel(at2.x + x2, at2.y + y2).a > 0.5 and not (d.get("mount_skip_fire", false) and _is_fire(out.get_pixel(at2.x + x2, at2.y + y2))):
								top_y = mini(top_y, y2)
								break
					ml.append([snappedf((cx2 - float(d.ox)) * 2.0, 0.1), snappedf((float(foot_y) - float(top_y)) * 2.0, 0.1)])
				mt[a[0]] = ml
			data["mount"] = mt
	# striking while walking (player._walk_strike): the top of an attack frame is drawn over the legs of a walk
	# frame, cut at the waist row; the middle of the body just above and below the cut lines the two halves up
	if d.has("waist"):
		var cut := int(d.waist)
		var waist := {}
		for a in d.anims:
			var mids := []
			for i in int(a[1]):
				var at := Defs.frame_pos(sheet, Defs.frame_index(sheet, a[0], i))
				mids.append([_row_middle(out, at, cut - 2), _row_middle(out, at, cut + 2)])
			waist[a[0]] = mids
		data["waist"] = waist
	var f := FileAccess.open(ProjectSettings.globalize_path(OUT + sheet + "_sockets.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t"))
	print("saved ", OUT + sheet + "_sockets.json")


## sheet/anim -> [[folder, source frame, anchor], ...] as packed (for the source-frame cuff marks)
var _src_picks := {}
## Sheets whose frames keep only their biggest piece (PixelLab drew stray puffs beside the mech).
const MOUNT_WIN := 9      # mount_top: half width of the window (picture pixels)
const MOUNT_UP := 22      # mount_top: how far above the tracked pivot a pixel still counts
const LARGEST_ONLY := ["mech_voltwing", "mech_shivertail", "mech_dreadblaze", "mech_leviathan", "mech_rifttitan", "mech_inferno", "mech_colossus", "mech_glacior"]


## folders that are an edited copy of another take use its marks
const MARKS_FROM := {"legs": "walk"}
## folders that are an edited copy of another take line up on that take's first frame (their own has no top)
const ANCHOR_FROM := {"legs": "walk"}


func _src_marks(sheet: String) -> Dictionary:
	var path := ProjectSettings.globalize_path(SRC + sheet + "/marks.json")
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _keep_largest(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var label := PackedInt32Array()
	label.resize(w * h)
	label.fill(-1)
	var sizes := []
	for sy in h:
		for sx in w:
			if label[sy * w + sx] >= 0 or img.get_pixel(sx, sy).a == 0.0:
				continue
			var id := sizes.size()
			var part := [Vector2i(sx, sy)]
			label[sy * w + sx] = id
			var i := 0
			while i < part.size():
				var p: Vector2i = part[i]
				i += 1
				for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
					var q: Vector2i = p + o
					if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and label[q.y * w + q.x] < 0 and img.get_pixel(q.x, q.y).a > 0.0:
						label[q.y * w + q.x] = id
						part.append(q)
			sizes.append(part.size())
	if sizes.size() < 2:
		return
	var best := sizes.find(sizes.max())
	for y in h:
		for x in w:
			if label[y * w + x] >= 0 and label[y * w + x] != best:
				img.set_pixel(x, y, Color(0, 0, 0, 0))


## Moves whose right-arm marks are locked onto idle frame 0's cuff by matching pictures (_match).
const TRACKED := ["idle", "walk"]
## Sheets whose marks are placed exactly by hand (the cuff picture changes too much between frames to lock onto).
const NO_LOCK := ["mech_leviathan", "mech_rifttitan", "mech_inferno", "mech_colossus", "mech_glacior"]
const CUFF_R := 6           # half size of the cuff picture matched
const CUFF_SEARCH := 5      # how far from the hand mark it looks
const HULL_R := 9           # half size of the hull-top picture matched for the gun
const HULL_SEARCH := 8
const HULL_R_MOVE := 14     # within one move: a bigger picture, a shorter look
const HULL_SEARCH_MOVE := 4
const HULL_DOWN := 6.0      # the hull picture sits a little under the gun's pivot (on the armour, not in the air)


## Where the picture round `ref` in the frame at `at_ref` best fits in the frame at `at`, looking up to
## `search` pixels from `guess` (frame pixels; least squared colour difference, empty counts as black).
func _match(img: Image, at_ref: Vector2i, ref: Vector2, at: Vector2i, guess: Vector2, r: int, search: int) -> Vector2:
	var best := guess
	var best_d := INF
	var rx := roundi(ref.x)
	var ry := roundi(ref.y)
	var gx := roundi(guess.x)
	var gy := roundi(guess.y)
	for oy in range(-search, search + 1):
		for ox in range(-search, search + 1):
			var dist := 0.0
			for py in range(-r, r + 1):
				for px in range(-r, r + 1):
					var a := _px(img, at_ref, rx + px, ry + py)
					var b := _px(img, at, gx + ox + px, gy + oy + py)
					dist += (a.r - b.r) * (a.r - b.r) + (a.g - b.g) * (a.g - b.g) + (a.b - b.b) * (a.b - b.b) + (a.a - b.a) * (a.a - b.a)
					if dist >= best_d:
						break
				if dist >= best_d:
					break
			if dist < best_d - 0.0001 or (is_equal_approx(dist, best_d) and Vector2(ox, oy).length() < (best - guess).length()):
				best_d = dist
				best = guess + Vector2(ox + (gx - guess.x), oy + (gy - guess.y)) + (ref - Vector2(rx, ry))
	return best


## The middle of the body's pixels on one row of a frame (frame pixels).
func _row_middle(img: Image, at: Vector2i, y: int) -> float:
	var sum := 0.0
	var n := 0
	for x in _frame.x:
		if img.get_pixel(at.x + x, at.y + y).a > 0.5:
			sum += x
			n += 1
	return sum / n if n > 0 else float(_frame.x) * 0.5


var _frame := Vector2i.ZERO     # the sheet's frame size, set by _save_sockets

func _px(img: Image, at: Vector2i, x: int, y: int) -> Color:
	if x < 0 or y < 0 or x >= _frame.x or y >= _frame.y:
		return Color(0, 0, 0, 0)
	var c := img.get_pixel(at.x + x, at.y + y)
	return c if c.a > 0.0 else Color(0, 0, 0, 0)


## The weapon combo's moves (and their "_l" ones for facing left).
func _is_weapon_move(anim: String) -> bool:
	return anim.trim_suffix("_l") in ["wthrust", "wswing", "wsmash"]


## Takes where PixelLab drew effects into the mech (a white swoosh on a hit, a purple glow): sheet -> folders.
const FX_FOLDERS := {"mech_sparrow": ["hurt", "wthrust"]}
const FX_MIN := 30     # a patch of near-white pixels at least this big is a swoosh, not a highlight

func _strip_fx(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	for sy in h:
		for sx in w:
			var c := img.get_pixel(sx, sy)
			if c.a > 0.0 and c.b > c.g + 0.25 and c.r > c.g + 0.15:     # purple glow
				img.set_pixel(sx, sy, Color(0, 0, 0, 0))
	for sy in h:
		for sx in w:
			if seen[sy * w + sx] or not _is_white(img.get_pixel(sx, sy)):
				continue
			var part := [Vector2i(sx, sy)]
			seen[sy * w + sx] = 1
			var i := 0
			while i < part.size():
				var p: Vector2i = part[i]
				i += 1
				for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = p + o
					if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and not seen[q.y * w + q.x] and _is_white(img.get_pixel(q.x, q.y)):
						seen[q.y * w + q.x] = 1
						part.append(q)
			if part.size() >= FX_MIN:
				for p in part:
					img.set_pixel(p.x, p.y, Color(0, 0, 0, 0))


func _is_white(c: Color) -> bool:
	return c.a > 0.0 and c.s < 0.12 and c.v > 0.88


## Removes stray specks PixelLab sometimes leaves floating beside the mech (bits under MIN_SPECK
## pixels that touch nothing else).
const MIN_SPECK := 200

func _drop_specks(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	for sy in h:
		for sx in w:
			if seen[sy * w + sx] or img.get_pixel(sx, sy).a == 0.0:
				continue
			var part := [Vector2i(sx, sy)]
			seen[sy * w + sx] = 1
			var i := 0
			while i < part.size():
				var p: Vector2i = part[i]
				i += 1
				for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = p + o
					if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and not seen[q.y * w + q.x] and img.get_pixel(q.x, q.y).a > 0.0:
						seen[q.y * w + q.x] = 1
						part.append(q)
			if part.size() < MIN_SPECK:
				for p in part:
					img.set_pixel(p.x, p.y, Color(0, 0, 0, 0))

## One socket in game units from the feet: [x, y, angle, behind (1 or 0)].
func _entry(d: Dictionary, px: float, py: float, angle: float, behind: bool) -> Array:
	return [(px - float(d.ox)) * 2.0, (py - float(int(d.h) - 1)) * 2.0, snappedf(angle, 0.01), 1 if behind else 0]


## The middle of the light-blue glass dome of a frame (frame pixels): the cyan pixels above the roof, left of the cockpit glass.
func _dome_centre(img: Image, at: Vector2i, box: Rect2i) -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var c := img.get_pixel(at.x + x, at.y + y)
			if c.a > 0.5 and c.b > 0.8 and c.g > 0.5 and c.r < 0.6:
				sum += Vector2(x, y)
				n += 1
	return sum / maxi(n, 1)
## A PixelLab creature breathing fire on the move (sprite_defs "mouth"): each "breath_<angle>_walk" frame is the walk
## frame with the head and neck of the standing "breath_<angle>" pose put on its shoulders (moved by the bob of the
## walk's own head, so the breath head rides the same bob). Also saves where the open jaws are in every breath frame,
## art/<sheet>_mouth.json: anim -> [[x, y], ...] in game units from the feet (x forward, y up), so the fire comes out
## of the mouth however the head is turned. HEAD_BOX is in the roar picture (tools/pixellab/<sheet>/heads/frame_000).
const HEAD_BOX := Vector2i(100, 92)     # the head and neck: right of x - HEAD_LEFT and above y
const HEAD_LEFT := 12
const HEAD_BOX_OF := {"mech_dreadblaze": Vector2i(210, 146), "mech_shivertail": Vector2i(205, 172), "mech_voltwing": Vector2i(190, 175)}     # per-sheet head box (Dreadblaze is drawn bigger, on a 256 picture)
const HEAD_LEFT_OF := {"mech_dreadblaze": 42, "mech_shivertail": 40, "mech_voltwing": 40}
const MOUTH_PX_OF := {"mech_voltwing": {"breath_down": Vector2(180, 162), "breath": Vector2(177, 150), "breath_up1": Vector2(182, 127), "breath_up2": Vector2(167, 105), "breath_up3": Vector2(170, 92)},
	"mech_shivertail": {"breath_down": Vector2(197, 155), "breath": Vector2(185, 141), "breath_up1": Vector2(195, 119), "breath_up2": Vector2(192, 105), "breath_up3": Vector2(175, 95)},
	"mech_dreadblaze": {"breath_down": Vector2(208, 134), "breath": Vector2(202, 124), "breath_up1": Vector2(199, 84), "breath_up2": Vector2(203, 70), "breath_up3": Vector2(187, 67)}}
const PITCHES := {"breath_down": -30.0, "breath": 0.0, "breath_up1": 25.0, "breath_up2": 50.0, "breath_up3": 75.0}
## Between the open jaws in each head picture (tools/pixellab/<sheet>/heads/frame_00N, picture pixels), picked by eye
## (user, 2026-12-13: the fire must come out from between the jaws, not the snout tip or the neck)
const MOUTH_PX := {"breath_down": Vector2(130, 98), "breath": Vector2(128, 83), "breath_up1": Vector2(131, 46),
	"breath_up2": Vector2(139, 38), "breath_up3": Vector2(115, 36)}

func _breath_heads(sheet: String, out: Image) -> void:
	var d: Dictionary = Defs.SHEETS[sheet]
	_frame = Vector2i(int(d.w), int(d.h))
	var roar := _load(SRC + sheet + "/heads/frame_000.png")
	_strip_shadow(roar)
	var shift := Vector2i(int(d.ox), int(d.h) - 1) - _anchor(roar)     # where the head pictures landed in their frames (_pack)
	var head_left: int = HEAD_LEFT_OF.get(sheet, HEAD_LEFT)
	var mouth_px: Dictionary = MOUTH_PX_OF.get(sheet, MOUTH_PX)
	var box: Vector2i = HEAD_BOX_OF.get(sheet, HEAD_BOX) + shift
	var mouths := {}
	# how far the head bobs in each walk frame: a patch of the walk's own head (frame 0) tracked through the walk
	# (the same art in every frame, so the match is steady); the breath heads ride exactly that bob
	var w0 := Defs.frame_pos(sheet, Defs.frame_index(sheet, "walk", 0))
	var head0 := _tip(out.get_region(Rect2i(w0, _frame)), box, Vector2.RIGHT, head_left) - Vector2(14.0, -4.0)
	var bob := []
	for i in Defs.frame_count(sheet, "walk"):
		var at_w := Defs.frame_pos(sheet, Defs.frame_index(sheet, "walk", i))
		var hit := _match(out, w0, head0, at_w, head0, 7, 14)
		var bx := roundi(hit.x - head0.x)
		var by := roundi(hit.y - head0.y)
		if sheet in ["mech_dreadblaze", "mech_shivertail", "mech_voltwing"]:     # the tracked patch slips on its big walk (a head jumping 14 px): keep it to a small bob
			bx = clampi(bx, -3, 3) if absi(bx) <= 4 else 0
			by = clampi(by, -6, 6)
		bob.append(Vector2i(bx, by))
	print("head bob ", bob)
	for pose in PITCHES:
		var at_h := Defs.frame_pos(sheet, Defs.frame_index(sheet, pose, 0))
		var head := out.get_region(Rect2i(at_h, _frame))
		var tip: Vector2 = mouth_px[pose] + Vector2(shift)
		mouths[pose] = [_units(d, tip), _units(d, tip)]
		var list := []
		for i in Defs.frame_count(sheet, pose + "_walk"):
			var at := Defs.frame_pos(sheet, Defs.frame_index(sheet, pose + "_walk", i))
			var off: Vector2i = bob[i % bob.size()]
			# clear the walk's own head, then put the breath pose's head on (both boxes ride the shoulder)
			for y in _frame.y:
				for x in _frame.x:
					if x >= box.x - head_left + off.x and y <= box.y + off.y:
						out.set_pixel(at.x + x, at.y + y, Color(0, 0, 0, 0))
			for y in _frame.y:
				for x in _frame.x:
					if x >= box.x - head_left and y <= box.y:
						var c := head.get_pixel(x, y)
						var tx := x + off.x
						var ty := y + off.y
						if c.a > 0.0 and tx >= 0 and ty >= 0 and tx < _frame.x and ty < _frame.y:
							out.set_pixel(at.x + tx, at.y + ty, c)
			list.append(_units(d, tip + Vector2(off)))
		mouths[pose + "_walk"] = list
	var f := FileAccess.open(ProjectSettings.globalize_path(OUT + sheet + "_mouth.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(mouths, "\t"))
	print("saved ", OUT + sheet + "_mouth.json")


## The tip of the open jaws: the head pixel furthest along the way the head points.
func _tip(img: Image, box: Vector2i, dir: Vector2, head_left: int = HEAD_LEFT) -> Vector2:
	var best := Vector2(box)
	var best_d := -INF
	for y in range(0, box.y + 1):
		for x in range(box.x - head_left, img.get_width()):
			if img.get_pixel(x, y).a > 0.5:
				var dd := Vector2(x, y).dot(dir)
				if dd > best_d:
					best_d = dd
					best = Vector2(x, y)
	return best


## Frame pixels -> game units from the feet, x forward, y UP.
func _units(d: Dictionary, p: Vector2) -> Array:
	return [(p.x - float(d.ox)) * 2.0, (float(int(d.h) - 1) - p.y) * 2.0]


## A strike on the move draws the strike's top over walking legs (player._walk_strike, sprite_defs "legs"
## and "waist"). An arm that swings down past the waist would lose its lower part there, so its pixels below
## the cut go into art/<sheet>_arms.png (same frame layout), drawn over the walking legs. The arm is what
## differs from a strike frame whose arms stay above the waist (sprite_defs "arm_ref"; the legs of every
## strike pose are the same drawing), with specks (tiny shading differences) opened away.
## rows above the waist the arm layer starts at: a strike frame whose body sits higher ends its top a little higher
const ARM_OVERLAP := 8
const NOT_STRIKES := ["idle", "walk", "jump", "hurt", "shoot", "shoot_walk", "shoot_idle", "shoot_jump"]

func _save_arms(sheet: String, out: Image) -> void:
	var d: Dictionary = Defs.SHEETS[sheet]
	var w := int(d.w)
	var h := int(d.h)
	var cut := int(d.waist)
	var arms := Image.create(out.get_width(), out.get_height(), false, Image.FORMAT_RGBA8)
	if not d.has("arm_ref"):
		_side_arms(sheet, out, arms)
		arms.save_png(ProjectSettings.globalize_path(OUT + sheet + "_arms.png"))
		print("saved ", OUT + sheet + "_arms.png")
		return
	var ref_pick: Array = d.arm_ref
	var ref := Defs.frame_pos(sheet, Defs.frame_index(sheet, ref_pick[0], ref_pick[1]))
	for a in d.anims:
		if a[0] in NOT_STRIKES or a[0] == d.legs:
			continue
		for i in int(a[1]):
			var at := Defs.frame_pos(sheet, Defs.frame_index(sheet, a[0], i))
			var mask := PackedByteArray()
			mask.resize(w * h)
			for y in range(cut - ARM_OVERLAP, h):
				for x in w:
					var p := out.get_pixel(at.x + x, at.y + y)
					var q := out.get_pixel(ref.x + x, ref.y + y)
					if p.a > 0.5 and (q.a <= 0.5 or absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) > 0.15):
						mask[y * w + x] = 1
			mask = _grow(_grow(mask, w, h, false), w, h, false)     # open: shrink twice ...
			mask = _big_parts(mask, w, h, 60)
			for k in 3:                                             # ... grow back, plus a pixel for the outline
				mask = _grow(mask, w, h, true)
			# an arm that hangs over a leg of nearly the same colour: follow it while it differs a little
			for k in 30:
				var more := _grow(mask, w, h, true)
				var added := false
				for y in range(cut - ARM_OVERLAP, h):
					for x in w:
						var j := y * w + x
						if more[j] == 1 and mask[j] == 0:
							var p := out.get_pixel(at.x + x, at.y + y)
							var q := out.get_pixel(ref.x + x, ref.y + y)
							if p.a > 0.5 and (q.a <= 0.5 or absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) > 0.06):
								mask[j] = 1
								added = true
				if not added:
					break
			# that also creeps into the legs as specks (their shading differs a little): open those away again
			mask = _grow(_grow(mask, w, h, false), w, h, false)
			mask = _big_parts(mask, w, h, 60)
			mask = _grow(_grow(mask, w, h, true), w, h, true)
			for y in range(cut - ARM_OVERLAP, h):
				for x in w:
					if mask[y * w + x] == 1:
						var p := out.get_pixel(at.x + x, at.y + y)
						if p.a > 0.5:
							arms.set_pixel(at.x + x, at.y + y, p)
	arms.save_png(ProjectSettings.globalize_path(OUT + sheet + "_arms.png"))
	print("saved ", OUT + sheet + "_arms.png")


## One step of growing (true) or shrinking (false) a 0/1 mask by its 8 neighbours.
func _grow(m: PackedByteArray, w: int, h: int, grow: bool) -> PackedByteArray:
	var r := m.duplicate()
	for y in h:
		for x in w:
			var any := false
			var all := true
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var xx := x + dx
					var yy := y + dy
					var v := 0 if xx < 0 or yy < 0 or xx >= w or yy >= h else m[yy * w + xx]
					any = any or v == 1
					all = all and v == 1
			r[y * w + x] = 1 if (any if grow else all) else 0
	return r


## Only the 4-connected parts of a 0/1 mask with at least `least` pixels.
func _big_parts(m: PackedByteArray, w: int, h: int, least: int) -> PackedByteArray:
	var r := PackedByteArray()
	r.resize(w * h)
	var seen := PackedByteArray()
	seen.resize(w * h)
	for s in w * h:
		if m[s] != 1 or seen[s] == 1:
			continue
		var part := [s]
		seen[s] = 1
		var k := 0
		while k < part.size():
			var c: int = part[k]
			k += 1
			var cx := c % w
			var cy := c / w
			for n in [[cx + 1, cy], [cx - 1, cy], [cx, cy + 1], [cx, cy - 1]]:
				if n[0] >= 0 and n[1] >= 0 and n[0] < w and n[1] < h:
					var j: int = n[1] * w + n[0]
					if m[j] == 1 and seen[j] == 0:
						seen[j] = 1
						part.append(j)
		if part.size() >= least:
			for j in part:
				r[j] = 1
	return r


const LEGS_OVERLAP := 16    # rows of the legs frames kept above the waist, under the strike's top (the walk bobs a few rows)

## Arms past the waist on a sheet whose strike poses have legs of their own (sprite_defs "arm_side": rows):
## a hand hanging by the hips is beside them, so the pixels between the waist and arm_side rows below it
## that lie outside the hips' width (measured on the row below them) are the arm, and the part of an arm
## reaching further down hangs from those.
func _side_arms(sheet: String, out: Image, arms: Image) -> void:
	var d: Dictionary = Defs.SHEETS[sheet]
	var w := int(d.w)
	var h := int(d.h)
	var top := int(d.waist) - 4
	var deep := int(d.waist) + int(d.get("arm_side", 12))
	for a in d.anims:
		if a[0] in NOT_STRIKES or a[0] == d.legs:
			continue
		for i in int(a[1]):
			var at := Defs.frame_pos(sheet, Defs.frame_index(sheet, a[0], i))
			# the hips' width: the biggest run of body pixels on the row under the hands
			var best := Vector2i(w, -1)
			var run := -1
			for x in w + 1:
				var on := x < w and out.get_pixel(at.x + x, at.y + deep).a > 0.5
				if on and run < 0:
					run = x
				elif not on and run >= 0:
					if x - run > best.y - best.x:
						best = Vector2i(run, x - 1)
					run = -1
			var mask := PackedByteArray()
			mask.resize(w * h)
			for y in range(top, deep):
				for x in w:
					if (x < best.x - 1 or x > best.y + 1) and out.get_pixel(at.x + x, at.y + y).a > 0.5:
						mask[y * w + x] = 1
			mask = _big_parts(mask, w, h, 8)
			# whatever of the arm hangs lower still: body pixels joined to it, below `deep`, outside the hips
			for y in range(deep, h):
				for x in w:
					if (x < best.x - 1 or x > best.y + 1) and mask[(y - 1) * w + x] == 1 and out.get_pixel(at.x + x, at.y + y).a > 0.5:
						mask[y * w + x] = 1
			for y in h:
				for x in w:
					if mask[y * w + x] == 1:
						arms.set_pixel(at.x + x, at.y + y, out.get_pixel(at.x + x, at.y + y))

## Flame orange (Inferno's back spikes): "mount_skip_fire" ignores it so the cannon sits on the armour under the spikes.
func _is_fire(c: Color) -> bool:
	return c.r > 0.42 or c.g > 0.5     # anything bright: flame, sparks, gold
