extends SceneTree
## Screenshots of any mech (arg "mech=<id>", default rustback) in stage 1 (to check a new sprite sheet in the game): walking,
## then punching and firing, with a Grunt MK1 alongside for scale. Saves <out>_walk.png, <out>_swing.png, <out>_punch.png, <out>_fire.png.
## Optional second argument: a melee weapon to equip (e.g. shock_baton).
## Needs a display (not --headless), on a throwaway profile (never the real saves):
##   godot --path . --rendering-driver opengl3 --quit-after 600 -s tools/shot_rustback.gd -- C:/temp/rb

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
		out = args[0] if args.size() > 0 else "user://rustback"
		for a in args:
			if a.begins_with("mech="):
				profile.data.owned.append(a.trim_prefix("mech="))
				profile.data.selected = a.trim_prefix("mech=")
		if args.size() > 1 and not args[1].begins_with("mech="):     # a melee weapon to try, e.g. shock_baton
			profile.data.melee_owned = [args[1]]
			profile.data.melee = args[1]
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames == 40:
		var Player = load("res://scripts/player.gd")
		var other = Player.new()
		other.setup("grunt", "", "")
		other.position = game.player.position + Vector2(-170.0, 60.0)
		game.world.add_child(other)
		other.set_physics_process(false)
		Input.action_press("move_right")
	if frames == 75:
		_save("_walk")
	if frames == 80:
		Input.action_release("move_right")
	if frames == 90:
		Input.action_press("attack")
	if frames == 96:
		Input.action_release("attack")
	if frames == 99:
		_save("_punch")
	if frames == 94:
		_save("_swing")
	if frames == 104:
		Input.action_press("fire")
	if frames == 113:
		_save("_fire")
	if frames == 116:
		Input.action_release("fire")
	if frames == 130:
		quit()
	return false


func _save(tag: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png(out + tag + ".png")
	print("saved ", out + tag + ".png")
