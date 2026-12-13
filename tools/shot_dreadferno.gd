extends SceneTree
## Screenshots of Dreadferno in stage 1 (to check a new sprite sheet in the game): walking,
## then punching and firing, with a Grunt MK1 alongside for scale. Saves <out>_walk.png, <out>_hit1_a.png ... <out>_hit3_b.png (the claw combo), <out>_fire.png.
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
		profile.data.selected = "dreadferno"
		profile.data.owned = ["rustback", "dreadferno"]
		var args := OS.get_cmdline_user_args()
		out = args[0] if args.size() > 0 else "user://dreadferno"
		if args.size() > 1:     # a melee weapon to try, e.g. shock_baton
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
	for k in 3:     # the 3-hit claw combo, two pictures of each hit
		if frames == 90 + k * 16:
			Input.action_press("attack")
		if frames == 93 + k * 16:
			Input.action_release("attack")
		if frames == 95 + k * 16:
			_save("_hit%d_a" % (k + 1))
		if frames == (99 if k < 2 else 103) + k * 16:     # the uppercut is slower
			_save("_hit%d_b" % (k + 1))
	if frames == 145:
		Input.action_press("fire")
	if frames == 154:
		_save("_fire")
	if frames == 157:
		Input.action_release("fire")
	if frames == 170:
		quit()
	return false


func _save(tag: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png(out + tag + ".png")
	print("saved ", out + tag + ".png")
