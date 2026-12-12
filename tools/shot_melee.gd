extends SceneTree
## Frame-by-frame pictures of Rustback's 3-hit combo with an arm-socket melee weapon, facing right
## then facing left (to check the weapon stays on the right arm). Saves <out>/r_NNN.png and <out>/l_NNN.png,
## cropped round the mech. Needs a display (not --headless), on a throwaway profile (never the real saves):
##   godot --path . --rendering-driver opengl3 --fixed-fps 60 --quit-after 900 -s tools/shot_melee.gd -- C:/temp/melee [shock_baton] [walk] [mech=sparrow]
##   "walk" = walk forward while striking (the strike drawn over walking legs)

var frames := 0
var game
var out := ""
var walking := false
const HITS := [0, 16, 32]      # frames after the start of a run to press ATTACK
const RUN := 66                # frames recorded for each facing


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		var args := OS.get_cmdline_user_args()
		out = args[0] if args.size() > 0 else "user://melee"
		var weapon: String = args[1] if args.size() > 1 else "shock_baton"
		walking = "walk" in args
		for a in args:     # mech=<id>: another mech than Rustback
			if a.begins_with("mech="):
				profile.data.owned.append(a.trim_prefix("mech="))
				profile.data.selected = a.trim_prefix("mech=")
		profile.data.melee_owned = [weapon]
		profile.data.melee = weapon
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	_run(60, "r")
	# turn round: a short tap of move_left
	if frames == 140:
		Input.action_press("move_left")
	if frames == 143:
		Input.action_release("move_left")
	_run(170, "l")
	if frames == 170 + RUN + 4:
		quit()
	return false


func _run(start: int, tag: String) -> void:
	var t := frames - start
	if walking:
		var act := "move_right" if tag == "r" else "move_left"
		if t == -2:
			Input.action_press(act)
		if t == RUN:
			Input.action_release(act)
	for h in HITS:
		if t == h:
			Input.action_press("attack")
		if t == h + 3:
			Input.action_release("attack")
	if t >= 0 and t < RUN:
		# the world is drawn at low resolution and scaled up by main.PIXEL_SCALE
		var p: Vector2 = game.player.get_global_transform_with_canvas().origin * game.PIXEL_SCALE
		var img := root.get_texture().get_image()
		var r := Rect2i(int(p.x) - 260, int(p.y) - 290, 520, 310).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		img.get_region(r).save_png(out + "/%s_%03d.png" % [tag, t])
