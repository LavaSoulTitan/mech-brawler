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
		check(menu.top_hint_slot != null, "1P controller mode: the button hints take the place of BACK")
		check(f.focus_neighbor_top.is_empty(), "1P: nothing above the top row")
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
	elif frames == 60:
		# follow-up: BACK goes down to the top row, B opens the Evolution Quest, armoury A / B
		profile.data.players = 1
		profile.data.owned.append("dreadferno")
		profile.data.selected = "grunt"
		menu.hangar_pick = ""
		menu._hangar_enter()
	elif frames == 70:
		var f := root.gui_get_focus_owner()
		check(menu.armoury_back == null and menu.top_hint_slot != null, "controller mode has no BACK button")
		menu.hangar_btns["dreadferno"].grab_focus()
	elif frames == 74:
		var ev := InputEventJoypadButton.new()
		ev.pressed = true
		ev.button_index = JOY_BUTTON_X
		menu._input(ev)
		check(menu.content.get_child_count() > 0 and not menu.hangar_on, "X on Dreadferno opens the Evolution Quest")
		profile.data.weapons = ["blaster", "spread", "rocket"]
		menu.armoury_pick = ""
		menu.show_armoury()
	elif frames == 84:
		var f := root.gui_get_focus_owner()
		check(f != null and f.get_meta("gun", "") == profile.data.primary, "armoury: highlight starts on the primary gun (got %s)" % (str(f.get_meta("gun", "")) if f else "none"))
		# armoury focus order and fit

		check(menu.armoury_tabs[0].focus_neighbor_right == menu.armoury_tabs[0].get_path_to(menu.armoury_tabs[1]), "armoury: right from GUNS is MELEE")
		var gids: Array = load("res://scripts/weapons.gd").collection_order()
		var g0: Control = menu.armoury_btns[gids[0]]
		check(g0.get_node(g0.focus_neighbor_right) == menu.armoury_btns[gids[1]], "armoury: right from the first gun is the second gun")
		check(g0.get_node(g0.focus_neighbor_top) == menu.armoury_tabs[0], "armoury: up from the first gun is the GUNS tab")
		var g5: Control = menu.armoury_btns[gids[5]]
		check(g5.get_node(g5.focus_neighbor_right) == g0, "armoury: right from the end of the row wraps to its start")
		var first: Control = menu.armoury_tabs[0].get_node(menu.armoury_tabs[0].focus_neighbor_bottom)
		check(first.has_meta("gun"), "armoury: down from the GUNS tab enters the grid")
		check(first.get_node(first.focus_neighbor_top) == menu.armoury_tabs[0], "armoury: up from the top row is the GUNS tab")
		var hh: float = root.get_visible_rect().size.y
		for id in menu.armoury_btns:
			check(menu.armoury_btns[id].get_global_rect().end.y <= hh, "armoury: %s box on screen" % id)
		var ids: Array = menu.armoury_btns.keys()
		var other: String = ""
		for i in ids:
			if i in profile.data.weapons and i != profile.data.primary:
				other = i
				break
		menu.armoury_btns[other].grab_focus()
		menu.set_meta("other", other)
	elif frames == 88:
		var other: String = menu.get_meta("other")
		var f := root.gui_get_focus_owner()
		check(menu.armoury_pick == other, "armoury: details follow the highlight")
		f.pressed.emit()
		check(profile.data.primary == other, "armoury: A sets the primary gun")
	elif frames == 92:
		var other: String = menu.get_meta("other")
		var f := root.gui_get_focus_owner()
		check(f != null and f.get_meta("gun", "") == other, "armoury: highlight stays on the gun after A")
		var third: String = ""
		for i in menu.armoury_btns:
			if i in profile.data.weapons and i != other:
				third = i
				break
		menu.armoury_btns[third].grab_focus()
		menu.set_meta("third", third)
	elif frames == 96:
		var third: String = menu.get_meta("third")
		var ev := InputEventJoypadButton.new()
		ev.pressed = true
		ev.button_index = JOY_BUTTON_X
		menu._input(ev)
		check(profile.data.secondary == third, "armoury: X sets the secondary gun")
	elif frames == 98:
		var ev := InputEventJoypadButton.new()
		ev.pressed = true
		ev.button_index = JOY_BUTTON_X
		menu._input(ev)
		check(profile.data.secondary == "", "armoury: X again on the secondary gun removes it")
	elif frames == 100:
		_shot("armoury")
		_press_y()
	elif frames == 105:
		check(menu._detail_open(), "armoury: Y opens the detail overview")
		_shot("armoury_modal")
		_press_y()
	elif frames == 115:
		check(not menu._detail_open(), "armoury: Y again closes it")
		var f := root.gui_get_focus_owner()
		check(f != null and f.has_meta("gun"), "armoury: the highlight is back on a gun tile")
		profile.data.players = 2
		menu.hangar_pick = ""
		menu.p2_pick = ""
		menu._hangar_enter()
	elif frames == 125:
		_shot("garage_2p_card")
		_press_y()
	elif frames == 130:
		check(menu._detail_open(), "garage: Y opens the detail overview")
		_shot("garage_modal")
		_press_y()
	elif frames == 140:
		check(not menu._detail_open(), "garage: Y again closes it")
		profile.data.players = 1
		menu.hangar_pick = ""
		menu._hangar_enter()
	elif frames == 150:
		_shot("garage_1p_card")
	elif frames == 160:
		root.get_node("Pad").using_pad = false
		menu.hangar_pick = ""
		menu._hangar_enter()
	elif frames == 170:
		check(menu.top_hint_slot == null, "touch mode: a BACK button, no hint row")
		var any: Control = menu.hangar_btns["rustback"]
		check(any.focus_neighbor_top.is_empty() == false, "touch mode: up from the top row is BACK")
	elif frames == 200:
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


func _press_y() -> void:
	var ev := InputEventJoypadButton.new()
	ev.pressed = true
	ev.device = 99   # not a real pad (a pad plugged into this PC would count as player 2 in the 2-player garage)
	ev.button_index = JOY_BUTTON_Y
	menu._input(ev)
