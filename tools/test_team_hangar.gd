extends SceneTree
## Checks the 2-player Team Hangar on a throwaway profile (never the real saves):
## each side changes only its own mech and guns, the keyboard drives player 1's
## side, and a stage then gives player 2 its own mech and guns.
##   godot --headless --path . --fixed-fps 60 --quit-after 600 -s tools/test_team_hangar.gd
## Without --headless (and with --rendering-driver opengl3) it also saves a
## screenshot: pass a folder after "--", e.g.  -- C:/temp/shots

var frames := 0
var menu
var game
var shots := ""
var problems: Array = []


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.owned = ["rustback", "sparrow", "grunt"]
		profile.data.weapons = ["blaster"]
		for g in load("res://scripts/weapons.gd").collection_order().slice(0, 4):
			if not g in profile.data.weapons:
				profile.data.weapons.append(g)
		profile.data.players = 2
		profile.in_session = true
		var args := OS.get_cmdline_user_args()
		shots = args[0] if args.size() > 0 else ""
		menu = load("res://menu.tscn").instantiate()
		root.add_child(menu)
	elif frames == 10:
		if menu.popup != null:
			menu._close_popup()   # the daily reward
		menu.show_team_hangar()
	elif frames == 15:
		# player 2: next mech, then next gun 1, then a gun 2
		menu._team_change(1, 0, 1)
		menu._team_change(1, 1, 1)
		menu._team_change(1, 2, 1)
	elif frames == 20:
		var g1: Array = profile.guns_for(0)
		var g2: Array = profile.guns_for(1)
		print("P1: %s %s   P2: %s %s" % [profile.data.selected, g1, profile.p2_mech(), g2])
		if profile.data.selected != "rustback" or g1 != ["blaster", ""]:
			problems.append("player 2's changes touched player 1")
		if profile.p2_mech() != "sparrow" or g2[0] == "blaster" or g2[1] == "" or g2[0] == g2[1]:
			problems.append("player 2's mech / guns did not change as expected")
		# player 1 on the keyboard: down (to GUN 1), right (next gun)
		_key(KEY_S)
		_key(KEY_D)
	elif frames == 26:
		var g1: Array = profile.guns_for(0)
		print("P1 after keyboard: ", g1)
		if g1[0] == "blaster":
			problems.append("the keyboard did not change player 1's gun 1")
		if profile.guns_for(1)[0] == "blaster":
			problems.append("player 2's guns were lost")
		_shot("team_hangar")
		# a controller's Y opens the MECH SHOP (the buttons can't get the controller highlight here)
		var y := InputEventJoypadButton.new()
		y.device = 0
		y.button_index = JOY_BUTTON_Y
		y.pressed = true
		Input.parse_input_event(y)
	elif frames == 29:
		var y := InputEventJoypadButton.new()
		y.device = 0
		y.button_index = JOY_BUTTON_Y
		Input.parse_input_event(y)
		var shop_shown := false
		for b in menu.find_children("*", "Button", true, false):
			if b.text == "BUY" or b.text == "SELECT" or b.text == "SELECTED":
				shop_shown = true
		print("MECH SHOP open after Y: ", shop_shown)
		if menu.team_on or not shop_shown:
			problems.append("Y did not open the MECH SHOP")
	elif frames == 30:
		menu.queue_free()
		profile.current_stage = 0
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
	elif frames == 34:
		game._join_p2()
		var p2 = game.players[1]
		print("in the stage, P2: %s %s" % [p2.mech_id, p2.slots])
		if p2.mech_id != profile.p2_mech() or p2.slots != profile.guns_for(1):
			problems.append("the stage did not give player 2 its own mech and guns")
		if game.players[0].slots != profile.guns_for(0):
			problems.append("the stage did not give player 1 its own guns")
	elif frames == 40:
		print("PROBLEMS: ", problems if not problems.is_empty() else "none")
		quit(1 if not problems.is_empty() else 0)
	return false


func _key(k: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = pressed
		Input.parse_input_event(e)


func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png(shots.path_join(name + ".png"))
