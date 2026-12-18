extends SceneTree
## Checks the mech garage (menu.show_hangar) with a controller, 1 and 2 players, on a throwaway profile:
## the highlight starts on the selected mech, A selects and the highlight stays, player 2's blue ring
## selects its own mech, and the bottom row fits the screen. Without --headless (and with
## --rendering-driver opengl3) it also saves screenshots: pass a folder after "--".
##   godot --headless --path . --fixed-fps 60 --quit-after 600 -s tools/test_garage_nav.gd

var frames := 0
var menu
var shots := ""
var problems: Array = []


func check(ok: bool, what: String) -> void:
	if not ok:
		problems.append(what)
		print("FAIL: ", what)


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	var pad = root.get_node("Pad")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.owned = ["rustback", "sparrow", "grunt", "stormcaller", "viper", "ironclad", "medic"]
		profile.data.selected = "grunt"
		profile.data.gold = 1000000
		profile.data.iron = 100000
		profile.data.titanium = 5000
		profile.data.level = 10
		profile.in_session = true
		var args := OS.get_cmdline_user_args()
		shots = args[0] if args.size() > 0 else ""
		menu = load("res://menu.tscn").instantiate()
		root.add_child(menu)
	elif frames == 10:
		if menu.popup != null:
			menu._close_popup()
		pad.using_pad = true
		menu._hangar_enter()
	elif frames == 20:
		var f := root.gui_get_focus_owner()
		check(f != null and f.get_meta("mech", "") == "grunt", "1P: highlight starts on the selected mech (got %s)" % (f.get_meta("mech", f.text) if f else "none"))
		# step right with the focus neighbours: next mech, then back to BACK from the top row
		var b: Control = f.get_node(f.focus_neighbor_right)
		check(b.get_meta("mech", "") == "stormcaller", "1P: right of Grunt is Stormcaller")
		var up: Control = f.get_node(f.focus_neighbor_top)
		check(up.text == "< BACK", "1P: up from the top row is BACK")
		var dn: Control = up.get_node(up.focus_neighbor_bottom)
		check(dn.get_meta("mech", "") == "grunt", "1P: down from BACK returns to the picked mech")
		b.grab_focus()
	elif frames == 24:
		var f := root.gui_get_focus_owner()
		check(f.get_meta("mech", "") == "stormcaller", "1P: focus moved to Stormcaller")
		check(menu.hangar_pick == "stormcaller", "1P: details follow the highlight")
		f.pressed.emit()   # A
	elif frames == 28:
		var f := root.gui_get_focus_owner()
		check(profile.data.selected == "stormcaller", "1P: A selected the mech")
		check(f != null and f.get_meta("mech", "") == "stormcaller", "1P: the highlight stays on the mech after selecting")
		# a mech that is not owned: A shows it, then the highlight jumps to BUY
		menu.hangar_btns["phoenix"].grab_focus()
	elif frames == 32:
		var f := root.gui_get_focus_owner()
		f.pressed.emit()
		check(profile.data.selected == "stormcaller", "1P: A on a mech you do not own selects nothing")
	elif frames == 36:
		var f := root.gui_get_focus_owner()
		check(f != null and f.text == "BUY", "1P: highlight jumps to BUY")
		_check_fit("1P")

		# 2 players
		profile.data.players = 2
		profile.data.selected = "grunt"
		menu.hangar_pick = ""
		menu.p2_pick = ""
		menu._hangar_enter()
	elif frames == 44:
		var f := root.gui_get_focus_owner()
		check(f != null and f.get_meta("mech", "") == "grunt", "2P: P1 highlight starts on P1's selected mech")
		check(menu.p2_pick == "grunt", "2P: P2's ring starts on P2's mech (= P1's until picked)")
		var ev := InputEventJoypadButton.new()
		ev.device = 1
		ev.pressed = true
		ev.button_index = JOY_BUTTON_DPAD_RIGHT
		menu._hangar_p2_input(ev)
		check(menu.p2_pick == "stormcaller", "2P: P2 D-pad right moves the blue ring")
		check(menu.hangar_pick == "grunt", "2P: P1's highlight did not move")
		ev = InputEventJoypadButton.new()
		ev.device = 1
		ev.pressed = true
		ev.button_index = JOY_BUTTON_A
		menu._hangar_p2_input(ev)
		check(profile.data.p2_selected == "stormcaller", "2P: P2's A selected for player 2")
		check(profile.data.selected == "grunt", "2P: player 1's mech unchanged")
		_check_fit("2P")

	elif frames == 35:
		_shot("garage_1p")
	elif frames == 48:
		_shot("garage_2p")
	elif frames == 52:
		if problems.is_empty():
			print("GARAGE TEST OK")
		else:
			print("GARAGE TEST FAILED: ", problems.size())
		quit(0 if problems.is_empty() else 1)
	return false


func _check_fit(tag: String) -> void:
	var h: float = root.get_visible_rect().size.y
	for id in menu.hangar_btns:
		var b: Control = menu.hangar_btns[id]
		var r := b.get_global_rect()
		check(r.end.y <= h and r.end.x <= root.get_visible_rect().size.x, "%s: %s box on screen (bottom %.0f of %.0f)" % [tag, id, r.end.y, h])


func _shot(name: String) -> void:
	if shots != "" and DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png(shots + "/" + name + ".png")
