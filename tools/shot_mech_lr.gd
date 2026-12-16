extends SceneTree
## Contact sheet of one mech in the game facing RIGHT and then LEFT (check weapons and cannon sit on the arm and mount
## in both): stand, walk, punch (3 hits with a melee weapon), fire the gun, jump, special. Saves <out>_right.png and
## <out>_left.png (each a row of crops round the mech) on a throwaway profile (never the real saves).
## Needs a display (not --headless):
##   godot --path . --rendering-driver opengl3 --quit-after 2400 -s tools/shot_mech_lr.gd -- C:/temp/col mech=colossus melee=shock_baton gun=rapid
const CROP := Rect2i(300, 30, 620, 620)
var frames := 0
var game
var out := ""
var shots: Array = []
var side := "right"
var queue: Array = []     # [frame, kind]
var t0 := 0

func _process(_d: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		var args := OS.get_cmdline_user_args()
		out = args[0]
		for a in args:
			if a.begins_with("mech="):
				profile.data.owned.append(a.trim_prefix("mech="))
				profile.data.selected = a.trim_prefix("mech=")
			if a.begins_with("melee="):
				profile.data.melee_owned = [a.trim_prefix("melee=")]
				profile.data.melee = a.trim_prefix("melee=")
			if a.begins_with("gun="):
				var g: String = a.trim_prefix("gun=")
				if not profile.data.has("guns_owned"):
					pass
				profile.data["primary"] = g
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames < 40:
		return false
	if t0 == 0:
		game.player.position.x = 1400.0     # mid-street so the camera can show both facings
		t0 = frames + 30
		_plan()
	if frames < t0:
		return false
	var f := frames - t0
	for q in queue:
		if q[0] == f:
			_do(q[1])
	return false

func _plan() -> void:
	queue = [
		[0, "shot"],
		[1, "press move_" + side], [26, "shot"], [28, "release move_" + side],
		[60, "press attack"], [63, "release attack"], [67, "shot"],
		[90, "press attack"], [93, "release attack"], [97, "shot"],
		[120, "press attack"], [123, "release attack"], [127, "shot"],
		[160, "press fire"], [172, "shot"], [190, "release fire"],
		[220, "press jump"], [223, "release jump"], [236, "shot"],
		[290, "press special"], [293, "release special"], [300, "shot"],
		[360, "save"],
	]

func _do(kind: String) -> void:
	if kind == "shot":
		shots.append(await _grab())
	elif kind == "save":
		_save()
	elif kind.begins_with("press "):
		Input.action_press(kind.substr(6))
	elif kind.begins_with("release "):
		Input.action_release(kind.substr(8))

func _grab() -> Image:
	await process_frame
	return root.get_texture().get_image().get_region(CROP)

func _save() -> void:
	var sheet := Image.create(CROP.size.x * 4, CROP.size.y * 3, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.2, 0.2, 0.25))
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, CROP.size), Vector2i((i % 4) * CROP.size.x, (i / 4) * CROP.size.y))
	sheet.save_png(out + "_" + side + ".png")
	print("saved ", out + "_" + side + ".png")
	if side == "right":
		side = "left"
		shots = []
		t0 = frames + 5
		_plan()
	else:
		quit()
