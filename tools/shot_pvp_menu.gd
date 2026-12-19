extends SceneTree
## Screenshots of the PvP menus (the PVP ARENA pop-up and the scrolling PVP OPTIONS, top and bottom), and a check that no
## panel is wider or taller than the screen:
##   godot --path . --rendering-driver opengl3 --resolution 1920x1080 --quit-after 400 -s tools/shot_pvp_menu.gd -- <folder>
## (needs a display: xvfb-run on a server). Without a folder it only does the size check.

var frames := 0
var menu
var shots := ""
var problems: Array = []


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		var args := OS.get_cmdline_user_args()
		shots = args[0] if args.size() > 0 else ""
		profile.testing = true
		profile.data = profile.defaults()
		profile.in_session = true
		menu = load("res://menu.tscn").instantiate()
		root.add_child(menu)
	elif frames == 20:
		menu.show_pvp()
	elif frames == 40:
		_check("PVP ARENA")
		_shot("pvp_menu")
		menu.show_pvp_options()
	elif frames == 60:
		_check("PVP OPTIONS")
		_shot("pvp_options_top")
		var sc = _find(menu.popup, "ScrollContainer")
		if sc == null:
			problems.append("no scroll area in PVP OPTIONS")
			return _finish()
		print("options: scroll area ", sc.size, " content ", sc.get_child(0).size)
		sc.scroll_vertical = 100000
	elif frames == 80:
		_shot("pvp_options_bottom")
		# a slider changes the saved option, a toggle too
		var sliders: Array = []
		_all(menu.popup, "HSlider", sliders)
		print("sliders: ", sliders.size())
		if sliders.size() != 3:
			problems.append("expected 3 sliders (best of, round time, damage), got %d" % sliders.size())
		else:
			sliders[2].value = 50.0
			sliders[1].value = 120.0
			sliders[0].value = 3.0
			var o: Dictionary = profile.pvp_opts()
			if o.dmg != 50 or o.time != 120 or o.wins != 3:
				problems.append("sliders did not change the options: %s" % [o])
		var buttons: Array = []
		_all(menu.popup, "Button", buttons)
		# controller: right goes to the + on the same row, left stays, up / down change row
		var minus = null
		for b in buttons:
			if b.text == "-":
				minus = b
				break
		if minus == null:
			problems.append("no - button found")
		else:
			var rt = minus.get_node(minus.focus_neighbor_right)
			var lt = minus.get_node(minus.focus_neighbor_left)
			var dn = minus.get_node(minus.focus_neighbor_bottom)
			if rt.text != "+" or abs(rt.global_position.y - minus.global_position.y) > 4.0:
				problems.append("right of - is not the + on its row")
			if lt != minus:
				problems.append("left of the first button should stay on it")
			if abs(dn.global_position.y - minus.global_position.y) < 20.0:
				problems.append("down did not change row")
			var plus = rt
			var plus_dn = plus.get_node(plus.focus_neighbor_bottom)
			if abs(plus_dn.global_position.y - plus.global_position.y) < 20.0 or plus.get_node(plus.focus_neighbor_left) != minus:
				problems.append("from + : left should go to -, down to another row")
			print("nav: - right=%s left=same down=%s at y %s" % [rt.text, dn.text, dn.global_position.y])
		for b in buttons:
			if b.text == "ON" or b.text == "OFF":
				b.pressed.emit()   # EVEN MATCH
		if profile.data.get("pvp_even", true):
			problems.append("the EVEN MATCH switch did not turn it off")
		for b in buttons:
			if b.text == "DONE":
				b.pressed.emit()
	elif frames == 100:
		_check("PVP ARENA again")
		_shot("pvp_menu_after")
		return _finish()
	return false


func _find(n: Node, cls: String):
	if n.get_class() == cls:
		return n
	for c in n.get_children():
		var r = _find(c, cls)
		if r != null:
			return r
	return null


func _all(n: Node, cls: String, out: Array) -> void:
	if n.get_class() == cls:
		out.append(n)
	for c in n.get_children():
		_all(c, cls, out)


## The panel (the biggest PanelContainer in the pop-up) must lie wholly inside the screen.
func _check(what: String) -> void:
	var panel = _find(menu.popup, "PanelContainer")
	var r: Rect2 = panel.get_global_rect()
	var screen: Rect2 = menu.get_viewport_rect()
	print("%s: panel %s on screen %s" % [what, r, screen])
	if r.position.x < 0.0 or r.position.y < 0.0 or r.end.x > screen.size.x + 0.5 or r.end.y > screen.size.y + 0.5:
		problems.append("%s draws off screen: %s" % [what, r])


func _shot(name: String) -> void:
	if shots == "":
		return
	DirAccess.make_dir_recursive_absolute(shots)
	root.get_texture().get_image().save_png("%s/%s.png" % [shots, name])


func _finish() -> bool:
	print("PROBLEMS: ", problems if not problems.is_empty() else "none")
	quit(1 if not problems.is_empty() else 0)
	return true
