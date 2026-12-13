extends SceneTree
## Screenshots of Dreadferno in stage 1 (to check a new sprite sheet in the game): walking,
## then punching and firing, with a Grunt MK1 alongside for scale. Saves <out>_walk.png, <out>_c00.png ... (a picture every 3 frames through the claw combo), <out>_fire.png.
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
	for k in 3:     # the 3-hit claw combo
		if frames == 90 + k * 22:
			Input.action_press("attack")
		if frames == 93 + k * 22:
			Input.action_release("attack")
	if frames >= 90 and frames < 166 and (frames - 90) % 3 == 0:     # a picture every 3 frames through the combo
		_save("_c%02d" % ((frames - 90) / 3))
	if frames == 175:
		Input.action_press("fire")
	if frames == 184:
		_save("_fire")
	if frames == 187:
		Input.action_release("fire")
	# breathing fire on the move, level then aimed up: the flame must stay in the open jaws
	if frames == 200:
		Input.action_press("move_right")
		Input.action_press("aim_right")
	if frames == 214 or frames == 219 or frames == 224:
		_save("_wb%d" % frames)
	if frames == 226:
		Input.action_press("aim_up")
	if frames == 240 or frames == 245:
		_save("_wbu%d" % frames)
	if frames == 248:
		Input.action_release("aim_right")
	if frames == 262:
		_save("_wbup")
	# the special: the Rift Lance (the energy ball swells through the charge, then the beam)
	if frames == 264:     # straight down: the breath stops at BREATH_LOW below level
		Input.action_release("aim_up")
		Input.action_press("aim_down")
	if frames == 280:
		_save("_wbdown")
	if frames == 284:
		Input.action_release("aim_down")
		Input.action_release("move_right")
		game.player.energy = game.player.MAX_ENERGY
		game.player.special_cooldown = 0.0
	if frames == 290:
		game.player.try_special()
	for f in [298, 306, 314, 320, 324, 330, 342, 368]:
		if frames == f:
			_save("_beam%d" % f)
	if frames == 380:
		quit()
	return false


func _save(tag: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png(out + tag + ".png")
	print("saved ", out + tag + ".png")
