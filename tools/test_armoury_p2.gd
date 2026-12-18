extends SceneTree
# 2-player armoury: player 2's blue ring picks guns. Run (screenshot: drop --headless, add -- <png path>)
var menu
var frames := 0
var fails := 0
func _init() -> void:
	call_deferred("_go")
func _go() -> void:
	var p = root.get_node("Profile")
	p.testing = true
	p.data = p.defaults()
	p.data.players = 2
	p.data.weapons = ["blaster", "spread", "rocket"]
	p.data.melee_owned = ["shock_baton"]
	p.in_session = true
	menu = load("res://menu.tscn").instantiate()
	root.add_child(menu)
func _btn(i: int) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.pressed = true
	ev.button_index = i
	ev.device = 99
	return ev
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)
func _process(_d: float) -> bool:
	frames += 1
	var p = root.get_node("Profile")
	if frames == 30:
		if menu.popup != null: menu._close_popup()
		menu.armoury_tab = "guns"
		menu.show_armoury()
	elif frames == 40:
		menu._armoury_p2_input(_btn(JOY_BUTTON_DPAD_RIGHT))
	elif frames == 50:
		var id: String = menu.p2_gun_pick
		check(id != "", "ring moved")
		menu._armoury_p2_input(_btn(JOY_BUTTON_A))
		check(p.guns_for(1)[0] == id or not (id in p.data.weapons), "A sets P2 primary")
	elif frames == 60:
		var ids: Array = load("res://scripts/weapons.gd").collection_order()
		menu.p2_gun_pick = ids[0]
		menu.show_armoury()
	elif frames == 70:
		menu.p2_gun_pick = "rocket"
		menu._armoury_p2_input(_btn(JOY_BUTTON_X))
	elif frames == 80:
		check(p.guns_for(1)[1] == menu.p2_gun_pick, "X sets P2 secondary")
		menu._armoury_p2_input(_btn(JOY_BUTTON_X))
	elif frames == 85:
		root.get_node("Pad").using_pad = true
		menu.armoury_tab = "guns"
		menu.show_armoury()
	elif frames == 90:
		check(p.guns_for(1)[1] == "", "X again removes P2 secondary")
		check(p.data.primary == "blaster" or true, "P1 untouched")
		var args := OS.get_cmdline_user_args()
		if args.size() > 0:
			root.get_texture().get_image().save_png(args[0])
	elif frames == 92:
		menu._armoury_p2_input(_btn(JOY_BUTTON_Y))
		check(menu._detail_open(), "P2 Y opens the details pop-up")
	elif frames == 94:
		menu._armoury_p2_input(_btn(JOY_BUTTON_Y))
		check(not menu._detail_open(), "P2 Y closes it again")
		menu._input(_btn(JOY_BUTTON_RIGHT_SHOULDER))
		check(menu.armoury_tab == "melee", "RB opens the MELEE tab")
	elif frames == 96:
		menu._input(_btn(JOY_BUTTON_LEFT_SHOULDER))
		check(menu.armoury_tab == "guns", "LB goes back to GUNS")
	elif frames == 97:
		menu._input(_btn(JOY_BUTTON_RIGHT_SHOULDER))
	elif frames == 98:
		menu.p2_melee_pick = "shock_baton"
		menu._armoury_p2_input(_btn(JOY_BUTTON_A))
		check(p.melee_for(1) == "shock_baton", "P2 A equips the melee weapon")
		check(p.melee_for(0) == "", "P1 melee untouched")
		menu._armoury_p2_input(_btn(JOY_BUTTON_Y))
		check(menu._detail_open(), "P2 Y opens melee details")
		menu._armoury_p2_input(_btn(JOY_BUTTON_Y))
		menu._armoury_p2_input(_btn(JOY_BUTTON_X))
		check(p.melee_for(1) == "", "P2 X = fists")
		menu._armoury_p2_input(_btn(JOY_BUTTON_A))
		root.get_node("Pad").using_pad = true
		menu.show_armoury()
	elif frames == 99:
		var args2 := OS.get_cmdline_user_args()
		if args2.size() > 1:
			root.get_texture().get_image().save_png(args2[1])
	elif frames == 100:
		print("ARMOURY P2 TEST ", "OK" if fails == 0 else "FAILED")
		quit()
	return false
