extends SceneTree
## Checks the treasure chest loot box opening on a throwaway profile (never the
## real saves): the chest row, the opening show, OPEN NEXT, EQUIP and OK.
##   godot --headless --path . --fixed-fps 60 --quit-after 2000 -s tools/test_chest.gd
## Without --headless (and with --rendering-driver opengl3) it also saves
## screenshots: pass a folder after "--", e.g.  -- C:/temp/shots

var frames := 0
var menu
var shots := ""
var problems: Array = []
var last_gun := ""


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.loot_boxes = 11
		profile.in_session = true
		var args := OS.get_cmdline_user_args()
		shots = args[0] if args.size() > 0 else ""
		menu = load("res://menu.tscn").instantiate()
		root.add_child(menu)
	elif frames == 10:
		menu.show_loot()
	elif frames == 20:
		_shot("1_chests")
		var chests := _buttons_with_text("")
		print("chest buttons shown: ", chests.size())
		if chests.size() != 8:
			problems.append("expected 8 chests, got %d" % chests.size())
		chests[0].pressed.emit()
	elif frames == 60:
		_shot("2_charge")
	elif frames == 120:
		_shot("3_charge_late")
	elif frames == 140:
		_shot("4_burst")
	elif frames == 200:
		_shot("5_reveal")
		var o = menu.popup
		print("after 200 frames the show is at: ", o.stage, "  gun: ", o.weapon)
		if o.stage != "done":
			problems.append("show not finished after ~3 s")
		if profile.data.loot_boxes != 10:
			problems.append("box count %d, expected 10" % profile.data.loot_boxes)
		var next := _buttons_starting("OPEN NEXT")
		if next.is_empty():
			problems.append("no OPEN NEXT button")
		else:
			next[0].pressed.emit()
	elif frames == 225:
		# skip the charge with a tap
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = Vector2(100, 100)
		Input.parse_input_event(ev)
	elif frames == 290:
		var o = menu.popup
		print("second show after skip: ", o.stage, "  t=", o.t)
		if o.stage != "done":
			problems.append("tap did not skip the charge (%s)" % o.stage)
		last_gun = o.weapon
		var eq := _buttons_starting("EQUIP")   # "EQUIP AS PRIMARY" for a gun, "EQUIP" for a melee weapon
		eq[0].pressed.emit()
	elif frames == 295:
		print("primary now: ", profile.data.primary, "  boxes left: ", profile.data.loot_boxes)
		if profile.data.primary != last_gun and profile.data.melee != last_gun:
			problems.append("equip did not set primary / melee")
		if menu.popup != null:
			problems.append("show not closed after EQUIP")
		print("menu music ducked: ", root.get_node("Audio")._ducked)
		if root.get_node("Audio")._ducked:
			problems.append("music still ducked")
		_shot("6_after")
		# open all the rest, to see every rarity come up without errors
		profile.data.loot_boxes = 1
		menu.show_loot()
	elif frames == 310:
		_buttons_with_text("")[0].pressed.emit()
	elif frames == 510:
		var ok := _buttons_starting("OK")
		ok[0].pressed.emit()
	elif frames == 530:
		print("boxes: ", profile.data.loot_boxes, "  guns: ", profile.data.weapons)
		print("PROBLEMS: ", problems if not problems.is_empty() else "none")
		quit()
	return false


func _buttons(node: Node, out: Array) -> void:
	for c in node.get_children():
		if c is Button and c.is_visible_in_tree() and not c.is_queued_for_deletion():
			out.append(c)
		_buttons(c, out)


func _buttons_with_text(t: String) -> Array:
	var all := []
	_buttons(menu, all)
	return all.filter(func(b): return b.text == t)


func _buttons_starting(t: String) -> Array:
	var all := []
	_buttons(menu, all)
	return all.filter(func(b): return b.text.begins_with(t))


func _shot(n: String) -> void:
	if shots == "":
		return
	await process_frame
	root.get_texture().get_image().save_png(shots + "/" + n + ".png")
