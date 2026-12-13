extends SceneTree
## Screenshots of a stage's backdrop (throwaway profile). Needs a display:
##   godot --path . --rendering-driver opengl3 --quit-after 400 -s tools/shot_stage_bg.gd -- C:/temp/bg
var frames := 0
var game
var out := ""

func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		var args := OS.get_cmdline_user_args()
		out = args[0] if args.size() > 0 else "user://bg"
		if args.size() > 1:     # which stage to look at (0 = stage 1)
			profile.current_stage = int(args[1])
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames == 40:
		_save("_start")
	if frames == 41:
		Input.action_press("move_right")
	if frames == 200:
		_save("_mid")
	if frames == 205:
		Input.action_release("move_right")
		quit()
	return false

func _save(tag: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png(out + tag + ".png")
	print("saved ", out + tag + ".png")
