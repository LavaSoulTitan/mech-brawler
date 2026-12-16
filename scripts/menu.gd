extends Control
## The main menu, built in code: Play (stage select), Hangar (choose and buy
## mechs), Armoury (choose your primary and secondary guns), Loot Boxes, Codes,
## and the daily reward pop-up. Everything is saved through the Profile autoload.

const Ui = preload("res://scripts/ui.gd")
const Mechs = preload("res://scripts/mechs.gd")
const Weapons = preload("res://scripts/weapons.gd")
const Stages = preload("res://scripts/stages.gd")
const Sprites = preload("res://scripts/sprites.gd")
const StageLayer = preload("res://scripts/stage_layer.gd")
const Main = preload("res://scripts/main.gd")
const ChestOpening = preload("res://scripts/chest_opening.gd")
const StarRow = preload("res://scripts/star_row.gd")
const World = preload("res://scripts/world.gd")
const WorldMap = preload("res://scripts/world_map.gd")
const Story = preload("res://scripts/story.gd")


## A little window that shows a mech's sprite, animated.
class MechView extends Control:
	var sheet := "rustback"
	var anim := "idle"
	var zoom := 1.0
	var dim := false

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var frame := int(Time.get_ticks_msec() * (0.004 if anim == "idle" else 0.01))
		draw_set_transform(Vector2(size.x * 0.5 - 10.0 * zoom, size.y - 6.0), 0.0, Vector2(zoom, zoom))
		Sprites.draw(self, sheet, anim, frame, Color(0.15, 0.15, 0.2) if dim else Color.WHITE)


## A weapon icon: a coloured gun shape.
class GunIcon extends Control:
	const ICON_MAX_SCALE := 1.3
	var gun := "blaster"
	var owned := true
	var _art: Texture2D = null     # a PixelLab picture (player.GUN_ART), loaded before drawing

	func _ready() -> void:
		var path := ("res://art/melee_" if Weapons.is_melee(gun) else "res://art/gun_") + gun + ".png"
		if Weapons.is_melee(gun) and ResourceLoader.exists("res://art/melee_" + gun + "_icon.png"):
			path = "res://art/melee_" + gun + "_icon.png"      # a weapon in two parts (Wrecking Ball) has a whole picture for icons
		if ResourceLoader.exists(path):
			_art = load(path)
			queue_redraw()

	func _draw() -> void:
		if _art == null and Weapons.is_melee(gun):
			_draw_melee()
			return
		if _art != null:
			var tex := _art
			var k := floorf(minf(size.x / tex.get_width(), size.y / tex.get_height()))
			if not Weapons.is_melee(gun):
				# one pixel size for every gun, so a small picture is not blown up to fill the card (it stays in step with its size in a fight)
				k = minf(minf((size.x - 14.0) / tex.get_width(), (size.y - 14.0) / tex.get_height()), ICON_MAX_SCALE)
			if k < 1.0:
				k = minf(size.x / tex.get_width(), size.y / tex.get_height())
			var s := tex.get_size() * k
			draw_texture_rect(tex, Rect2((size - s) * 0.5, s), false, Color.WHITE if owned else Color(0.3, 0.3, 0.36))
			return
		if Weapons.is_melee(gun):
			_draw_melee()
			return
		var g: Dictionary = Weapons.GUNS[gun]
		var col := Color(g.color) if owned else Color(0.25, 0.25, 0.3)
		var c := size * 0.5
		var o := Color(0.05, 0.04, 0.08)
		draw_rect(Rect2(c + Vector2(-26, -8), Vector2(46, 16)), o)
		draw_rect(Rect2(c + Vector2(-24, -6), Vector2(42, 12)), col)
		draw_rect(Rect2(c + Vector2(-24, -6), Vector2(42, 3)), col.lightened(0.35))
		match g.look:
			"tank":
				draw_rect(Rect2(c + Vector2(-30, -20), Vector2(14, 14)), col.darkened(0.2))
			"dish":
				draw_rect(Rect2(c + Vector2(18, -14), Vector2(5, 28)), col.lightened(0.2))
			"fusion":
				# the player's design: black body, red reactor box on top, grey rear barrel
				draw_rect(Rect2(c + Vector2(-40, -3), Vector2(16, 6)), Color("9aa0aa") if owned else col)
				draw_rect(Rect2(c + Vector2(-26, -8), Vector2(46, 16)), o)
				draw_rect(Rect2(c + Vector2(-24, -6), Vector2(42, 12)), Color("1c1a20") if owned else col)
				draw_rect(Rect2(c + Vector2(-20, -18), Vector2(24, 12)), o)
				draw_rect(Rect2(c + Vector2(-19, -17), Vector2(22, 10)), Color("8a1a12") if owned else col)
				if owned:
					draw_arc(c + Vector2(-13, -7), 4, PI, TAU, 6, Color("ffb030"), 2.0)
					draw_arc(c + Vector2(-3, -7), 4, PI, TAU, 6, Color("ffb030"), 2.0)
			"void":
				# the player's design: magenta barrel with purple streaks, a void orb in the mouth
				var pur := Color("8a2ae0") if owned else col
				draw_rect(Rect2(c + Vector2(-34, -9), Vector2(54, 18)), o)
				draw_rect(Rect2(c + Vector2(-32, -7), Vector2(50, 14)), col)
				for k in 4:
					draw_line(c + Vector2(-28 + k * 11, 5), c + Vector2(-22 + k * 11, -5), pur, 2.0)
				draw_circle(c + Vector2(22, 0), 10, o)
				draw_circle(c + Vector2(22, 0), 8, Color("ff7ad8") if owned else col)
				draw_circle(c + Vector2(23, 0), 5, Color(0.06, 0.0, 0.1))
				if owned:
					draw_arc(c + Vector2(23, 0), 7, 0.0, TAU, 10, Color(0.7, 0.3, 1.0), 1.5)
			"nuke":
				# the Nuclear Cannon: dark brown body, green window, red-rimmed core, forked muzzle
				var dark := Color("2e1c1e") if owned else col
				var body := PackedVector2Array([c + Vector2(-36, -9), c + Vector2(26, -11), c + Vector2(26, -6), c + Vector2(14, -3),
					c + Vector2(12, 0), c + Vector2(14, 3), c + Vector2(25, 7), c + Vector2(25, 11), c + Vector2(-36, 10)])
				var orim := Geometry2D.offset_polygon(body, 2.0)
				if not orim.is_empty():
					draw_colored_polygon(orim[0], o)
				draw_colored_polygon(body, dark)
				var win := PackedVector2Array()
				for k in 12:
					win.append(c + Vector2(-20, 0) + Vector2(cos(TAU * k / 12.0) * 9.0, sin(TAU * k / 12.0) * 4.5))
				draw_colored_polygon(win, Color("3aa85a") if owned else col.lightened(0.2))
				draw_circle(c + Vector2(4, -1), 6, Color("d6362f") if owned else col.lightened(0.2))
				draw_circle(c + Vector2(4, -1), 4, Color("7ddf3a") if owned else o)
				if owned:
					draw_circle(c + Vector2(3, -2), 1.5, Color("f4ffb0"))
			"fang":
				# the Glacier Fang: a dark frame holding a long ice crystal, frost crystals on top
				var ice := Color("dff6ff") if owned else col
				draw_rect(Rect2(c + Vector2(-34, -9), Vector2(40, 18)), o)
				draw_rect(Rect2(c + Vector2(-32, -7), Vector2(36, 14)), Color("2a3a5a") if owned else col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-12, -6), c + Vector2(30, 0), c + Vector2(-12, 6)]), o)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -4), c + Vector2(27, 0), c + Vector2(-10, 4)]), col)
				draw_line(c + Vector2(-8, 0), c + Vector2(24, 0), ice, 1.5)
				for k in 3:
					draw_colored_polygon(PackedVector2Array([c + Vector2(-28 + k * 9, -7), c + Vector2(-25 + k * 9, -17 - (k % 2) * 4),
						c + Vector2(-22 + k * 9, -7)]), ice)
			"rack":
				# the player's design: black launcher, fire box on top, flaming missile in open jaws
				var blk := Color("1c1a20") if owned else col
				draw_rect(Rect2(c + Vector2(-34, -9), Vector2(36, 20)), o)
				draw_rect(Rect2(c + Vector2(-32, -7), Vector2(32, 16)), blk)
				draw_rect(Rect2(c + Vector2(0, -9), Vector2(28, 5)), o)
				draw_rect(Rect2(c + Vector2(0, 6), Vector2(28, 5)), o)
				draw_rect(Rect2(c + Vector2(0, -4), Vector2(22, 10)), Color("ff8a1a") if owned else col)
				draw_rect(Rect2(c + Vector2(6, -2), Vector2(12, 5)), Color("ffe066") if owned else col)
				draw_rect(Rect2(c + Vector2(-28, -18), Vector2(22, 10)), o)
				draw_rect(Rect2(c + Vector2(-27, -17), Vector2(20, 8)), Color("c81e0a") if owned else col)
				if owned:
					for k in 4:
						draw_colored_polygon(PackedVector2Array([c + Vector2(-27 + k * 5, -17), c + Vector2(-25 + k * 5, -25 - (k % 2) * 3),
							c + Vector2(-23 + k * 5, -17)]), Color("ffb030"))
			"rocket", "tube":
				draw_rect(Rect2(c + Vector2(-28, -12), Vector2(50, 6)), col.darkened(0.3))
			"twin", "spread":
				draw_rect(Rect2(c + Vector2(18, -6), Vector2(8, 3)), o)
				draw_rect(Rect2(c + Vector2(18, 3), Vector2(8, 3)), o)

	## A melee weapon, drawn diagonally (handle bottom left, business end top right).
	func _draw_melee() -> void:
		var w: Dictionary = Weapons.MELEE[gun]
		var col := Color(w.color) if owned else Color(0.25, 0.25, 0.3)
		var metal := Color("9aa3ad") if owned else Color(0.3, 0.3, 0.35)
		var o := Color(0.05, 0.04, 0.08)
		var c := size * 0.5
		var d := Vector2(1.0, -0.6).normalized()
		var n := Vector2(-d.y, d.x)
		var g := c - d * 30.0
		var tip := c + d * 26.0
		draw_line(g - d * 4.0, tip, o, 9.0)
		draw_line(g, g + d * 14.0, Color("2c2f36"), 6.0)
		match w.look:
			"baton":
				draw_line(g + d * 14.0, tip, Color("3a4a6a"), 6.0)
				draw_circle(tip, 6.0, col)
				draw_circle(tip, 2.5, Color.WHITE)
			"wrench":
				draw_line(g + d * 14.0, tip, metal, 6.0)
				draw_circle(tip + d * 4.0, 11.0, o)
				draw_circle(tip + d * 4.0, 9.0, metal)
				draw_line(tip + d * 6.0, tip + d * 16.0, o, 7.0)
			"saber":
				draw_line(g + d * 14.0 - n * 7.0, g + d * 14.0 + n * 7.0, o, 4.0)
				draw_line(g + d * 15.0, tip + d * 10.0, Color(col.r, col.g, col.b, 0.4), 12.0)
				draw_line(g + d * 15.0, tip + d * 10.0, col, 6.0)
				draw_line(g + d * 15.0, tip + d * 10.0, Color(1.0, 0.92, 0.96) if owned else col, 2.0)
			"cleaver":
				var b0 := g + d * 14.0
				draw_colored_polygon(PackedVector2Array([b0 - n * 4.0, tip - n * 4.0, tip + n * 11.0, b0 + n * 13.0]), metal)
				draw_line(b0 - n * 2.0, tip - n * 2.0, col, 3.0)
			"lance":
				draw_line(g + d * 14.0, tip + d * 4.0, Color("6e7682"), 4.0)
				draw_line(g + d * 16.0, g + d * 30.0, col, 10.0)
				draw_colored_polygon(PackedVector2Array([tip - n * 6.0, tip + d * 18.0, tip + n * 6.0]), metal.lightened(0.2))
			"ball":
				for i in 4:
					draw_circle(g + d * (16.0 + i * 7.0), 3.0, metal)
				var b := tip + d * 6.0
				draw_circle(b, 15.0, o)
				draw_circle(b, 13.0, col)
				draw_circle(b + Vector2(-4, -4), 4.5, col.lightened(0.35))
			"flame_blade":
				var hot := owned
				draw_line(g + d * 8.0 - n * 9.0, g + d * 8.0 + n * 11.0, o, 6.0)
				var b := g + d * 12.0
				for i in 5:
					var p := b + d * (6.0 + i * 8.0)
					draw_colored_polygon(PackedVector2Array([p - n * 7.0, p - n * 4.0 + Vector2(0, -12.0 - (i % 2) * 5.0), p - n * 1.0]),
						Color(0.9, 0.2, 0.1) if hot and i % 2 == 0 else (Color(1.0, 0.55, 0.15) if hot else col))
					draw_colored_polygon(PackedVector2Array([p + n * 1.0, p + n * 4.0 + Vector2(0, -10.0 - ((i + 1) % 2) * 5.0), p + n * 7.0]),
						Color(1.0, 0.55, 0.15) if hot and i % 2 == 0 else (Color(0.9, 0.2, 0.1) if hot else col))
				draw_colored_polygon(PackedVector2Array([b - n * 5.0, tip + d * 10.0 - n * 2.0, tip + d * 12.0, b + n * 5.0]), Color("5e5a62"))
				draw_colored_polygon(PackedVector2Array([b - n * 3.5, tip + d * 9.0 - n * 1.0, tip + d * 10.0, b + n * 3.5]),
					Color("ffcf2a") if hot else metal)
			"hammer":
				draw_line(g + d * 14.0, tip, Color("5a3a24") if owned else metal, 5.0)
				draw_colored_polygon(PackedVector2Array([tip - n * 18.0 - d * 9.0, tip + n * 18.0 - d * 9.0,
					tip + n * 18.0 + d * 9.0, tip - n * 18.0 + d * 9.0]), o)
				draw_colored_polygon(PackedVector2Array([tip - n * 16.0 - d * 7.0, tip + n * 16.0 - d * 7.0,
					tip + n * 16.0 + d * 7.0, tip - n * 16.0 + d * 7.0]), metal)
				draw_line(tip - n * 11.0, tip + n * 11.0, col, 3.0)
			"rift_axe":
				# the Riftcleaver: a long dark haft, a big crescent axe head of purple rift crystal
				draw_line(g + d * 14.0, tip + d * 6.0, Color("2a1a3a") if owned else metal, 5.0)
				var hd := tip - d * 2.0
				var blade := PackedVector2Array([hd + n * 2.0 - d * 12.0, hd + n * 20.0 - d * 16.0, hd + n * 24.0,
					hd + n * 20.0 + d * 16.0, hd + n * 2.0 + d * 12.0])
				draw_colored_polygon(Geometry2D.offset_polygon(blade, 2.0)[0], o)
				draw_colored_polygon(blade, col)
				draw_line(hd + n * 20.0 - d * 14.0, hd + n * 22.0 + d * 14.0, Color("f0d8ff") if owned else metal, 2.0)
				draw_colored_polygon(PackedVector2Array([hd - n * 2.0 - d * 6.0, hd - n * 12.0, hd - n * 2.0 + d * 6.0]), col.darkened(0.3))


var header: Control
var content: Control
var res_label: Label
var level_label: Label
var xp_bar: ProgressBar
var popup = null
var hangar_pick := ""
var armoury_pick := ""
var armoury_tab := "guns"      # "guns" or "melee"
var melee_pick := ""
var code_msg: Label
var code_edit: LineEdit


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	Main.setup_input_actions()
	add_to_group("pad_menu")    # a controller highlight is kept on this screen (pad.gd)
	# Hidden speed test (launched over adb with --perf-test): plays stage 1 by itself on a
	# throwaway profile, never touching a save slot. --perf-pvp plays the PvP arena instead.
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	if "--perf-test" in args and not Profile.autoplay:
		Profile.testing = true
		Profile.slot = 0
		Profile.data = Profile.defaults()
		for a in args:   # --perf-gun=inferno tests with that gun, --perf-mech=colossus with that mech
			if a.begins_with("--perf-gun="):
				Profile.data.primary = a.get_slice("=", 1)
				Profile.data.weapons.append(Profile.data.primary)
			elif a.begins_with("--perf-mech="):
				Profile.data.selected = a.get_slice("=", 1)
				Profile.data.owned.append(Profile.data.selected)
			elif a == "--perf-pvp":   # the PvP arena instead of stage 1 (player 2 just stands there)
				Profile.pvp = true
		Profile.autoplay = true
		Profile.current_stage = 0
		get_tree().change_scene_to_file.call_deferred("res://main.tscn")
		return
	Audio.play_music("menu")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	header = _build_header()
	v.add_child(header)
	content = MarginContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		content.add_theme_constant_override("margin_" + side, 20)
	v.add_child(content)
	# coming back from a stage goes straight to the menu; a fresh start shows the title
	if Profile.in_session:
		_enter_home()
	else:
		show_title()


func _build_background() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	for kind in ["sky", "far"]:
		var l = StageLayer.new()
		l.kind = kind
		l.theme = Stages.STAGES[0].theme
		l.position = Vector2(0.0, 120.0)
		layer.add_child(l)
	var ground := ColorRect.new()
	ground.color = Color("1e1a2e")
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ground.offset_top = 580.0
	layer.add_child(ground)


func _build_header() -> Control:
	var pc := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.04, 0.09, 0.85)
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	pc.add_theme_stylebox_override("panel", st)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	pc.add_child(h)
	h.add_child(Ui.label("MECH BRAWLER", 34, Color("ffe066")))
	var lv := VBoxContainer.new()
	level_label = Ui.label("", 18)
	lv.add_child(level_label)
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(180, 12)
	xp_bar.show_percentage = false
	lv.add_child(xp_bar)
	h.add_child(lv)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(spacer)
	res_label = Ui.label("", 24)
	h.add_child(res_label)
	_refresh_header()
	return pc


func _refresh_header() -> void:
	var d: Dictionary = Profile.data
	level_label.text = "LEVEL %d   XP %d / %d" % [d.level, d.xp, Profile.xp_for_level(d.level)]
	xp_bar.max_value = Profile.xp_for_level(d.level)
	xp_bar.value = d.xp
	res_label.text = "GOLD %d    IRON %d    TITANIUM %d    LOOT BOXES %d" % [d.gold, d.iron, d.titanium, d.loot_boxes]


func _clear() -> void:
	content.visible = true    # (hidden while a loot box chest is being opened)
	team_on = false
	for c in content.get_children():
		c.queue_free()
	_refresh_header()


func _back_row(parent: Control) -> void:
	var b := Ui.button("< BACK", show_home, 22, 160.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	parent.add_child(b)


# ---------------------------------------------------------------- title screen

## The first screen: 3 save slots. A filled slot has PLAY and a small DELETE
## (which asks first). An empty slot has NEW GAME. Nothing here can overwrite a
## filled slot, so progress is only lost by deleting it on purpose.
func show_title() -> void:
	_clear()
	header.visible = false
	var center := CenterContainer.new()
	content.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	center.add_child(v)
	var logo := Ui.label("MECH BRAWLER", 84, Color("ffe066"))
	logo.add_theme_constant_override("outline_size", 14)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(logo)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for n in range(1, Profile.SLOTS + 1):
		row.add_child(_slot_card(n))
	var note := Ui.label("The game saves by itself as you play.", 16, Color("c0c4cc"))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)
	# PC (the full-screen build has no window to close): a way out of the game
	if not OS.has_feature("mobile"):
		var quit := Ui.button("QUIT GAME", func(): Profile.save_game(); get_tree().quit(), 16, 160.0)
		quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(quit)


func _slot_card(n: int) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.panel_style())
	card.custom_minimum_size = Vector2(340, 300)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var title := Ui.label("SAVE %d" % n, 30, Color("ffe066"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	if Profile.slot_exists(n):
		var d := Profile.read_slot(n)
		var mech_name: String = Mechs.MECHS[d.selected].name if Mechs.MECHS.has(d.selected) else "?"
		for line in ["Level %d" % d.level, mech_name, "%d gold   %d iron   %d titanium" % [d.gold, d.iron, d.titanium],
				"%d mechs   %d guns   %d stars" % [d.owned.size(), d.weapons.size(), Profile.stars_in(d)],
				("%d of %d HARD stages cleared" % [d.hard_cleared.size(), Stages.count()]) if d.stages_cleared.size() >= Stages.count()
					else ("%d of %d stages cleared" % [d.stages_cleared.size(), Stages.count()])]:
			var l := Ui.label(line, 18)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(spacer)
		var play := Ui.button("PLAY", func(): _play_slot(n), 32, 280.0)
		play.custom_minimum_size.y = 76.0
		play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(play)
		var del := Ui.button("delete", func(): _ask_delete(n), 14, 90.0)
		del.custom_minimum_size.y = 34.0
		del.size_flags_horizontal = Control.SIZE_SHRINK_END
		v.add_child(del)
	else:
		var l := Ui.label("Empty", 22, Color("c0c4cc"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(spacer)
		var ng := Ui.button("NEW GAME", func(): _new_game(n), 28, 280.0)
		ng.custom_minimum_size.y = 76.0
		ng.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ng)
	return card


func _play_slot(n: int) -> void:
	Profile.load_slot(n)
	_enter_home()


func _new_game(n: int) -> void:
	if Profile.new_game_in(n):
		_enter_home()
	else:
		show_title()   # the slot is not empty after all: never overwrite it


## Deleting takes two deliberate taps: "delete", then a red confirm.
func _ask_delete(n: int) -> void:
	var d := Profile.read_slot(n)
	_popup("DELETE SAVE %d?" % n, ["Level %d, %d gold, %d mechs, %d guns." % [d.level, d.gold, d.owned.size(), d.weapons.size()],
		"This save will be gone for good. It can't be undone!"],
		[["NO, KEEP IT", _close_popup], ["YES, DELETE IT", func(): _delete_slot(n)]])


func _delete_slot(n: int) -> void:
	_close_popup()
	Profile.delete_slot(n)
	show_title()

func _enter_home() -> void:
	Profile.in_session = true
	header.visible = true
	show_home()
	# back from an Evolution Quest trial: straight to the quest (or to the Hangar to meet Dreadblaze)
	match Profile.menu_screen:
		"evolution":
			show_evolution()
		"hangar":
			hangar_pick = Profile.EVO_TO
			show_hangar()
		"team_hangar":   # (from the PvP arena's end screen)
			show_team_hangar()
	Profile.menu_screen = ""
	if not Profile.daily_waiting().is_empty():
		_show_daily()
	else:
		_check_gift()


# ---------------------------------------------------------------- home

func show_home() -> void:
	_clear()
	evo_from_map = false
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 40)
	content.add_child(h)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(col)
	var play := Ui.button("PLAY", show_stages, 40, 360.0)
	play.custom_minimum_size.y = 90.0
	col.add_child(play)
	# the two arenas side by side (the column is full): robots, or each other
	var arenas := HBoxContainer.new()
	arenas.add_theme_constant_override("separation", 12)
	arenas.add_child(Ui.button("SURVIVAL", show_survival, 24, 174.0))
	arenas.add_child(Ui.button("PVP ARENA", show_pvp, 24, 174.0))
	col.add_child(arenas)
	if Profile.data.players == 2:
		col.add_child(Ui.button("TEAM HANGAR  (2 players)", show_team_hangar, 26, 360.0))
	else:
		col.add_child(Ui.button("HANGAR  (mechs)", show_hangar, 26, 360.0))
	col.add_child(Ui.button("ARMOURY  (guns)", show_armoury, 26, 360.0))
	if Profile.quest_open() and not Profile.evolved():   # Dreadferno's side quest
		col.add_child(Ui.button("EVOLUTION QUEST  (%d / %d)" % [Profile.quest_next(), Stages.QUEST_TRIALS], show_evolution, 22, 360.0))
	col.add_child(Ui.button("LOOT BOXES  (%d)" % Profile.data.loot_boxes, show_loot, 26, 360.0))
	col.add_child(Ui.button("CODES", show_codes, 26, 360.0))
	col.add_child(Ui.button("SETTINGS", show_sound, 26, 360.0))
	# the selected mech, big, on the right
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(right)
	var m: Dictionary = Profile.mech()
	var view := MechView.new()
	view.sheet = _sheet_for(Profile.data.selected)
	view.zoom = 1.6 * m.get("view", 1.0)
	view.custom_minimum_size = Vector2(420, 330)
	right.add_child(view)
	var name_l := Ui.label(m.name, 32, Color("ffe066"))
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(name_l)
	var guns := "%s" % Weapons.GUNS[Profile.data.primary].name
	if Profile.data.secondary != "":
		guns += "  +  " + Weapons.GUNS[Profile.data.secondary].name
	if m.get("creature", false):
		var kit := _ally_kit(Profile.data.selected)
		guns = kit[0] + "  +  " + kit[1]
	var g_l := Ui.label(guns, 18)
	g_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(g_l)
	var title_b := Ui.button("TITLE SCREEN", show_title, 14, 150.0)
	title_b.custom_minimum_size.y = 36.0
	title_b.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(title_b)


func _sheet_for(id: String) -> String:
	return "rustback" if id == "rustback" else "mech_" + id


## A Riftborn ally's own weapons: [its claws, its breath] (they have no guns).
func _ally_kit(id: String) -> Array:
	var m: Dictionary = Mechs.MECHS[id]
	var claws: String = {"freeze": "FROST CLAWS", "shock": "THUNDER CLAWS"}.get(m.get("claw", "burn"), "FLAMING CLAWS")
	return [claws, Weapons.GUNS[m.get("breath", "dread_breath")].name]


# ---------------------------------------------------------------- stages

## The PLAY screen is the WORLD MAP (world_map.gd, data and story in world.gd).
## Pick a pin to see the stage below the map, tap it again (or PLAY) to play.
## The first visit in a save shows the story intro; clearing the Lost Temple shows
## "The Rift Opens" (each once per save, Profile.data.story_seen; STORY replays them).
var map_view = null
var map_info := {}         # the labels of the info bar under the map
var map_pick = null        # the picked pin (stage index, "secret" or "r<region>")


func show_stages() -> void:
	_clear()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	content.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	v.add_child(head)
	var back := Ui.button("< BACK", show_home, 20, 130.0)
	head.add_child(back)
	head.add_child(Ui.label("WORLD MAP", 30, Color("ffe066")))
	# 1 or 2 players (co-op: two mechs on one screen, a controller for player 2)
	var two: bool = Profile.data.players == 2
	head.add_child(Ui.button("2 PLAYERS" if two else "1 PLAYER", _toggle_players, 20, 170.0))
	if two:
		head.add_child(Ui.button("TEAM HANGAR", show_team_hangar, 18, 170.0))
	# NORMAL / HARD MODE (hard mode opens once every stage is cleared)
	var hard: bool = Profile.playing_hard()
	if Profile.hard_open():
		var hb := Ui.button("HARD MODE" if hard else "NORMAL", _toggle_hard, 20, 170.0)
		if hard:
			hb.modulate = HARD_COLOR
		head.add_child(hb)
	head.add_child(Ui.button("STORY", _replay_story, 20, 120.0))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var stars_box := VBoxContainer.new()
	head.add_child(stars_box)
	stars_box.add_child(Ui.label("STARS: %d" % Profile.total_stars(), 22, Color("ffd34a")))
	var next: Array = Profile.next_star_reward()
	if not next.is_empty():
		stars_box.add_child(Ui.label("next reward at %d" % next[0], 14, Color("c0c4cc")))
	# the map
	var frame := PanelContainer.new()
	var fs := Ui.panel_style()
	for side in ["left", "right", "top", "bottom"]:
		fs.set("content_margin_" + side, 4)
	frame.add_theme_stylebox_override("panel", fs)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(frame)
	map_view = WorldMap.new()
	map_view.hard = hard
	map_view.data = Profile.data
	map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_view.picked.connect(_map_picked)
	map_view.play.connect(_play)
	map_view.quest.connect(_open_evolution_from_map)
	frame.add_child(map_view)
	# the info bar under the map: the picked stage and PLAY
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", Ui.panel_style())
	bar.custom_minimum_size.y = 118.0
	v.add_child(bar)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	bar.add_child(h)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	h.add_child(col)
	map_info = {"title": Ui.label("", 26, Color("ffe066")), "line": Ui.label("", 18), "story": Ui.label("", 16, Color("c0c4cc"))}
	map_info.story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for k in ["title", "line", "story"]:
		col.add_child(map_info[k])
	map_info.stars = StarRow.new().setup(0, 13.0)
	h.add_child(map_info.stars)
	map_info.play = Ui.button("PLAY", func(): _play_pick(), 34, 220.0)
	map_info.play.custom_minimum_size.y = 78.0
	h.add_child(map_info.play)
	var unlocked: int = Profile.data.hard_unlocked if hard else Profile.data.stages_unlocked
	# start on the stage last played (this session) if it is open, else the newest one
	var start = Profile.current_stage if Profile.map_stage >= 0 else -1   # (NEXT STAGE moves current_stage on)
	if start == Stages.SECRET and Profile.data.secret_open:
		start = "secret"
	elif start < 0 or start >= unlocked or World.region_of(start) < 0:
		start = 0
		for i in World.route():   # the newest open stage on the route
			if i < unlocked:
				start = i
	map_view.select(start, false)   # the map centres on it once it knows its size
	_focus_pick()
	_story_check()


func _map_picked(key) -> void:
	map_pick = key
	var hard: bool = Profile.playing_hard()
	var coop: bool = Profile.data.players == 2
	var can_play := false
	var mask := 0
	if key is int:
		var st: Dictionary = Stages.STAGES[key]
		var reg: Dictionary = World.REGIONS[World.region_of(key)]
		var unlocked: bool = key < (Profile.data.hard_unlocked if hard else Profile.data.stages_unlocked)
		can_play = unlocked
		mask = Profile.stars_of(key, hard)
		map_info.title.text = "STAGE %d: %s" % [Stages.number(key), st.name] + ("   (HARD)" if hard else "")
		var route: Array = World.route()
		var before: int = route[maxi(0, route.find(key) - 1)]
		map_info.line.text = ("CHALLENGE: " + Stages.challenge_text(key, coop)) if unlocked \
			else "LOCKED: beat stage %d's boss to open it." % Stages.number(before)
		map_info.story.text = reg.name + ".  " + reg.story
	elif str(key) == "secret":
		can_play = Profile.data.secret_open
		var st: Dictionary = Stages.STAGES[Stages.SECRET]
		map_info.title.text = ("SECRET: %s" % st.name) if can_play else "SECRET STAGE"
		if can_play:
			mask = Profile.stars_of(Stages.SECRET, hard)
			map_info.line.text = "CHALLENGE: " + Stages.challenge_text(Stages.SECRET, coop)
			map_info.story.text = "The robots' hidden factory: every robot, and the golden SCRAP KING."
		else:
			map_info.line.text = "Collect %d stars to open it." % _secret_stars()
			map_info.story.text = "Nobody knows what is up on this hill..."
	elif str(key) == "evo":
		var evo := World.evo_state(Profile.data)
		can_play = evo != "locked"
		map_info.title.text = "RIFTBORN EVOLUTION CHAMBER"
		if evo == "evolved":
			map_info.line.text = "EVOLVED! Dreadferno became DREADBLAZE. Replay the trials any time."
		elif can_play:
			map_info.line.text = "EVOLUTION QUEST: trial %d of %d next. Played as Dreadferno." % [mini(Profile.quest_next() + 1, Stages.QUEST_TRIALS), Stages.QUEST_TRIALS]
		elif Profile.rift_found():
			map_info.line.text = "LOCKED: recruit DREADFERNO in the Hangar to enter."
		else:
			map_info.line.text = "LOCKED: find the rift under the LOST TEMPLE, then recruit DREADFERNO."
		map_info.story.text = "Five tough trials through the rifts lead here, where a Riftborn can EVOLVE."
	else:
		var reg: Dictionary = World.REGIONS[int(String(key).substr(1).get_slice("_", 0))]
		map_info.title.text = reg.name
		map_info.line.text = World.ACT_NAMES[reg.act]
		map_info.story.text = reg.story
	map_info.stars.mask = mask
	map_info.stars.visible = key is int or (can_play and str(key) == "secret")
	map_info.stars.queue_redraw()
	map_info.play.disabled = not can_play
	map_info.play.text = "PLAY" if can_play else ("SOON" if key is String and key.begins_with("r") else "LOCKED")
	if str(key) == "evo" and can_play:
		map_info.play.text = "ENTER"


func _play_pick() -> void:
	if map_pick is int:
		_play(map_pick)
	elif str(map_pick) == "secret" and Profile.data.secret_open:
		_play(Stages.SECRET)
	elif str(map_pick) == "evo" and World.evo_state(Profile.data) != "locked":
		_open_evolution_from_map()


## With a controller, the highlight starts on the picked pin (A then plays it).
func _focus_pick() -> void:
	if Pad.using_pad and map_view != null and is_instance_valid(map_view) and map_view.pins.has(map_pick):
		map_view.pins[map_pick].grab_focus.call_deferred()


## The star total that opens the secret stage (from Stages.STAR_REWARDS).
func _secret_stars() -> int:
	for r in Stages.STAR_REWARDS:
		if r[1].has("secret"):
			return r[0]
	return 0


## Show the story scenes this save has not seen yet (the intro, then the rift).
func _story_check() -> void:
	var due: Array = []
	for id in World.STORY_ORDER:
		if not (id in Profile.data.story_seen) and World.story_open(id, Profile.data):
			due.append(id)
	if due.is_empty():
		return
	for id in due:
		Profile.data.story_seen.append(id)
	Profile.save_game()
	add_child(Story.make(due, _focus_pick))


## STORY on the map: watch the scenes this save has reached again.
func _replay_story() -> void:
	var open: Array = []
	for id in World.STORY_ORDER:
		if World.story_open(id, Profile.data):
			open.append(id)
	add_child(Story.make(open, _focus_pick))


## Three little stars in the bottom right corner of a stage button.
func _add_stars(b: Control, mask: int) -> void:
	var row = StarRow.new().setup(mask, 9.0)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	row.offset_left = -64.0
	row.offset_top = -24.0
	row.offset_right = -4.0
	row.offset_bottom = -4.0
	b.add_child(row)


## Hard mode buttons are tinted red.
const HARD_COLOR := Color(1.0, 0.55, 0.5)


func _toggle_hard() -> void:
	Profile.set_hard(not Profile.playing_hard())
	show_stages()


## The region each stage is in, shown under its name on the stage select.
const REGION_NAMES := {"city": "CITY", "suburbs": "SUBURBS", "country": "COUNTRYSIDE", "desert": "DESERT", "jungle": "JUNGLE"}


func _toggle_players() -> void:
	Profile.set_players(1 if Profile.data.players == 2 else 2)
	show_stages()


func _play(index: int) -> void:
	Profile.map_stage = index
	Profile.current_stage = index
	Profile.survival = false
	Profile.pvp = false
	Profile.save_game()
	get_tree().change_scene_to_file("res://main.tscn")


# ---------------------------------------------------------------- hangar

func show_hangar() -> void:
	_clear()
	if hangar_pick == "":
		hangar_pick = Profile.data.selected
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	content.add_child(h)
	var left := VBoxContainer.new()
	h.add_child(left)
	if Profile.data.players == 2:   # the MECH SHOP of the Team Hangar: back goes there
		var b := Ui.button("< BACK", show_team_hangar, 22, 160.0)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		left.add_child(b)
	else:
		_back_row(left)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	left.add_child(grid)
	for id in Mechs.ORDER:
		var m: Dictionary = Mechs.MECHS[id]
		var b := Ui.button("", _pick_mech.bind(id), 14, 112.0)
		b.custom_minimum_size = Vector2(112, 140)
		if id == hangar_pick:
			b.add_theme_stylebox_override("normal", Ui._box(Color("5a4a2a"), Color("ffe066")))
		var view := MechView.new()
		view.sheet = _sheet_for(id)
		view.zoom = 0.55 / m.size * m.get("view", 1.0)
		view.dim = not Profile.owns(id)
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		view.offset_bottom = -26.0
		b.add_child(view)
		var n := Ui.label(m.name, 12, _tier_color(m.tier))
		n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		n.offset_top = -24.0
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(n)
		grid.add_child(b)

	# details of the picked mech
	var m: Dictionary = Mechs.MECHS[hangar_pick]
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	h.add_child(right)
	var top := HBoxContainer.new()
	right.add_child(top)
	var view2 := MechView.new()
	view2.sheet = _sheet_for(hangar_pick)
	view2.zoom = 1.1 * m.get("view", 1.0)
	view2.anim = "walk"
	view2.dim = not Profile.owns(hangar_pick)
	view2.custom_minimum_size = Vector2(230, 240)
	top.add_child(view2)
	var info := VBoxContainer.new()
	top.add_child(info)
	info.add_child(Ui.label(m.name, 30, Color("ffe066")))
	info.add_child(Ui.label("RIFTBORN ALLY" if m.get("creature", false) else m.tier.to_upper() + " MECH", 18, _tier_color(m.tier)))
	var info_l := Ui.label(m.info, 16)
	info_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	info_l.custom_minimum_size.x = 300
	info.add_child(info_l)
	info.add_child(_stat_bar("HEALTH", m.hp / 300.0, str(m.hp)))
	info.add_child(_stat_bar("SPEED", m.speed / 1.4, ""))
	info.add_child(_stat_bar("POWER", m.power / 2.2, ""))
	info.add_child(_stat_bar("JUMP", m.jump / 1.2, ""))
	var sp := Ui.label("SPECIAL: " + Mechs.SPECIALS[m.special], 16, Color("8fb8ff"))
	sp.autowrap_mode = TextServer.AUTOWRAP_WORD
	sp.custom_minimum_size.x = 520
	right.add_child(sp)
	if m.get("double_jump", false):
		right.add_child(Ui.label("Can DOUBLE JUMP (jump again in the air)", 16, Color("b8f4ff")))
	if m.get("revive", false):
		right.add_child(Ui.label("Comes back to life once per stage", 16, Color("ffb347")))
	if m.special == "inferno_burst":
		var setl := Ui.label("With the INFERNO BLADE + INFERNO BEAM: blazes with flame, DOUBLE damage!", 16, Color("ff8a3a"))
		setl.autowrap_mode = TextServer.AUTOWRAP_WORD
		setl.custom_minimum_size.x = 520
		right.add_child(setl)
	if m.special == "blizzard":
		var setg := Ui.label("With the GLACIER FANG: the FROZEN SET. A frosty aura, DOUBLE damage and longer freezes!", 16, Color("9fe4ff"))
		setg.autowrap_mode = TextServer.AUTOWRAP_WORD
		setg.custom_minimum_size.x = 520
		right.add_child(setg)
	if m.get("glide", false):
		right.add_child(Ui.label("Hold JUMP in the air to GLIDE", 16, Color("fff08a")))
	# buy or select
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	right.add_child(row)
	if Profile.owns(hangar_pick):
		var sel := Ui.button("SELECTED" if Profile.data.selected == hangar_pick else "SELECT", _select_mech.bind(hangar_pick), 26)
		sel.disabled = Profile.data.selected == hangar_pick
		row.add_child(sel)
		if hangar_pick in [Profile.EVO_FROM, Profile.EVO_TO]:   # Dreadferno's side quest
			row.add_child(Ui.button("EVOLUTION QUEST", show_evolution, 20, 230.0))
	elif m.get("evolved", false):
		# Dreadferno's evolved form: only the Evolution Quest gives it
		row.add_child(Ui.button("EVOLUTION QUEST", show_evolution, 22, 230.0))
		var el := Ui.label("EVOLVE DREADFERNO: win all %d trials of its Evolution Quest (%d done)." % [Stages.QUEST_TRIALS, Profile.quest_next()]
			if Profile.quest_open() else "Recruit DREADFERNO first, then take on its Evolution Quest.", 16, Color("ffb040"))
		el.autowrap_mode = TextServer.AUTOWRAP_WORD
		el.custom_minimum_size.x = 300
		row.add_child(el)
	elif m.get("rift", false):
		# a Riftborn ally: free, but only once the rift in its own region is reached
		var found: bool = Profile.ally_ready(hangar_pick)
		var join := Ui.button("RECRUIT", _buy_mech.bind(hangar_pick), 26, 180.0)
		join.disabled = not found
		row.add_child(join)
		var msg := "It has left the Hollow Deep to fight on our side. Free!" if found \
			else "LOCKED: %s and find its rift first." % Profile.ally_where(hangar_pick).to_upper()
		var ml := Ui.label(msg, 16, Color("9dff5a") if found else Color("ff8a7a"))
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD
		ml.custom_minimum_size.x = 320
		row.add_child(ml)
	else:
		var c: Array = m.cost
		var price := "%d GOLD" % c[0]
		if c[1] > 0:
			price += " + %d IRON" % c[1]
		if c[2] > 0:
			price += " + %d TITANIUM" % c[2]
		var reason := Profile.buy_block_reason(hangar_pick)
		var buy := Ui.button("BUY", _buy_mech.bind(hangar_pick), 26, 160.0)
		buy.disabled = reason != ""
		row.add_child(buy)
		var pv := VBoxContainer.new()
		pv.add_child(Ui.label(price, 18))
		pv.add_child(Ui.label("Needs level %d  (you are level %d)" % [m.level, Profile.data.level], 16,
			Color("ff8a7a") if Profile.data.level < m.level else Color("9dff5a")))
		if m.tier == "Titan":
			pv.add_child(Ui.label("Titans always need titanium.", 14, Color("5be3ff")))
		elif m.tier == "Mythical":
			pv.add_child(Ui.label("Mythical: the rarest mech of all!", 14, Color("ff5cf0")))
		row.add_child(pv)


func _stat_bar(name: String, frac: float, text: String) -> Control:
	var h := HBoxContainer.new()
	var l := Ui.label(name, 14)
	l.custom_minimum_size.x = 80
	h.add_child(l)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(200, 14)
	bar.max_value = 1.0
	bar.value = clampf(frac, 0.05, 1.0)
	bar.show_percentage = false
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bar)
	if text != "":
		h.add_child(Ui.label(text, 14))
	return h


func _tier_color(tier: String) -> Color:
	return {"Common": Color("c0c4cc"), "Rare": Color("6fb6ff"), "Legendary": Color("ffb030"), "Titan": Color("ff6a5a"),
		"Riftborn": Color("ff8a3a"),
		"Mythical": Color("ff5cf0")}.get(tier, Color.WHITE)


func _pick_mech(id: String) -> void:
	hangar_pick = id
	show_hangar()


func _select_mech(id: String) -> void:
	Profile.select_mech(id)
	show_hangar()



func _buy_mech(id: String) -> void:
	if Profile.buy_mech(id):
		Audio.play("buy")
		Profile.select_mech(id)
		if Mechs.MECHS[id].get("creature", false):
			var sp_name: String = Mechs.SPECIALS[Mechs.MECHS[id].special].get_slice(":", 0)
			_popup("NEW ALLY!", [Mechs.MECHS[id].name + " joined the Titan Guard!", "It fights with %s, and SPECIAL unleashes its %s." % [_ally_kit(id)[0], sp_name]],
				[["ROAR!", func(): _close_popup(); show_hangar()]])
		else:
			_popup("NEW MECH!", [Mechs.MECHS[id].name + " joined your hangar!"], [["GREAT!", func(): _close_popup(); show_hangar()]])
	show_hangar()


# ---------------------------------------------------------------- team hangar (2 players)

## 2-player mode: the screen is split down the middle, player 1 (yellow) on the left
## and player 2 (blue) on the right. Each side has its own mech, gun 1 and gun 2,
## changed with < > arrows. Each controller drives its own side at the same time:
## up / down picks a line, left / right changes it, B goes back. Controllers are
## shared out the same way as in a stage (main._assign_controllers): with one
## controller it is player 2's, and player 1 uses the mouse, touch or keyboard
## (WASD / arrows). Buying mechs is in the MECH SHOP (the 1-player Hangar).
const TEAM_ROWS := ["mech", "primary", "secondary", "melee"]
const TEAM_COLORS := [Color("ffd34a"), Color("5be3ff")]
var team_on := false
var team_row := [0, 0]      # the highlighted line on each side


func show_team_hangar() -> void:
	_clear()
	team_on = true
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	content.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	v.add_child(top)
	var back := Ui.button("< BACK", _leave_team, 22, 160.0)
	top.add_child(back)
	top.add_child(Ui.label("TEAM HANGAR", 30, Color("ffe066")))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	top.add_child(Ui.button("MECH SHOP  (Y)", _open_shop, 20, 200.0))
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 16)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(halves)
	for pid in 2:
		halves.add_child(_team_side(pid))
	v.add_child(Ui.label(_team_help(), 15, Color("c0c4cc")))


## The 1-player Hangar, where mechs are bought. A controller's Y (or M on the keyboard)
## opens it too: the controllers work the two halves here, so they can't reach the button.
func _open_shop() -> void:
	team_on = false
	show_hangar()


func _leave_team() -> void:
	team_on = false
	show_home()


func _team_help() -> String:
	var n := Input.get_connected_joypads().size()
	if n >= 2:
		return "Each controller works its own side: up/down picks a line, left/right changes it.  Y = MECH SHOP,  B = back."
	if n == 1:
		return "P1: mouse, touch or keyboard (WASD, M = shop).  P2: the controller (up/down, left/right, Y = shop)."
	return "Tap the < > arrows to change.  Keyboard: WASD for player 1, M = MECH SHOP.  Plug in a controller for player 2."


func _team_mech(pid: int) -> String:
	return Profile.data.selected if pid == 0 else Profile.p2_mech()


func _team_side(pid: int) -> Control:
	var col: Color = TEAM_COLORS[pid]
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", Ui._box(Color(0.06, 0.06, 0.1, 0.85), col))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	box.add_child(v)
	var id := _team_mech(pid)
	var m: Dictionary = Mechs.MECHS[id]
	var title := Ui.label("PLAYER %d" % (pid + 1), 26, col)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var view := MechView.new()
	view.sheet = _sheet_for(id)
	view.zoom = 0.62 / m.size * m.get("view", 1.0)
	view.anim = "walk"
	view.custom_minimum_size = Vector2(0, 118)   # (smaller since the MELEE line came in)
	v.add_child(view)
	var info := Ui.label("%s  -  HEALTH %d  -  %s" % [m.tier.to_upper(), m.hp, Mechs.SPECIALS[m.special].get_slice(":", 0)], 14, _tier_color(m.tier))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.clip_text = true
	v.add_child(info)
	var guns: Array = Profile.guns_for(pid)
	v.add_child(_team_line(pid, 0, "MECH", m.name, _tier_color(m.tier)))
	if m.get("creature", false):
		# a Riftborn kaiju has no guns or melee weapons: it fights with its own fire and claws
		# (the guns chosen here are kept for when this player goes back to a mech)
		var fire := _tier_color(m.tier)
		var kit := _ally_kit(id)
		v.add_child(_team_line(pid, 1, "GUN 1", kit[1], fire))
		v.add_child(_team_line(pid, 2, "GUN 2", "(none)", Color("c0c4cc")))
		v.add_child(_team_line(pid, 3, "MELEE", kit[0], fire))
		return box
	v.add_child(_team_line(pid, 1, "GUN 1", Weapons.GUNS[guns[0]].name, Weapons.RARITY_COLOR[Weapons.GUNS[guns[0]].rarity]))
	var g2: String = Weapons.GUNS[guns[1]].name if guns[1] != "" else "(none)"
	var c2: Color = Weapons.RARITY_COLOR[Weapons.GUNS[guns[1]].rarity] if guns[1] != "" else Color("c0c4cc")
	v.add_child(_team_line(pid, 2, "GUN 2", g2, c2))
	var mel := Profile.melee_for(pid)
	v.add_child(_team_line(pid, 3, "MELEE", Weapons.MELEE[mel].name if mel != "" else "FISTS",
		Weapons.RARITY_COLOR[Weapons.MELEE[mel].rarity] if mel != "" else Color("c0c4cc")))
	return box


## One line of a side: LABEL  <  value  >. The highlighted line has a coloured frame.
func _team_line(pid: int, row: int, what: String, value: String, value_col: Color) -> Control:
	var frame := PanelContainer.new()
	var lit: bool = team_row[pid] == row
	frame.add_theme_stylebox_override("panel", Ui._box(Color(0.12, 0.12, 0.18) if lit else Color(0, 0, 0, 0), TEAM_COLORS[pid] if lit else Color(0, 0, 0, 0), 8))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	frame.add_child(h)
	var l := Ui.label(what, 18)
	l.custom_minimum_size.x = 70
	h.add_child(l)
	var left := Ui.button("<", _team_change.bind(pid, row, -1), 22, 54.0)
	left.focus_mode = Control.FOCUS_NONE
	left.custom_minimum_size.y = 50.0
	h.add_child(left)
	var val := Ui.label(value, 20, value_col)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val.clip_text = true
	h.add_child(val)
	var right := Ui.button(">", _team_change.bind(pid, row, 1), 22, 54.0)
	right.focus_mode = Control.FOCUS_NONE
	right.custom_minimum_size.y = 50.0
	h.add_child(right)
	return frame


## Step a side's mech or gun to the next / previous one it owns.
func _team_change(pid: int, row: int, step: int) -> void:
	team_row[pid] = row
	match TEAM_ROWS[row]:
		"mech":
			var owned: Array = Mechs.ORDER.filter(func(i): return Profile.owns(i))
			var next: String = owned[wrapi(owned.find(_team_mech(pid)) + step, 0, owned.size())]
			if pid == 0:
				Profile.select_mech(next)
			else:
				Profile.select_p2_mech(next)
		"primary", "secondary":
			var slot: String = TEAM_ROWS[row]
			var guns: Array = Profile.guns_for(pid)
			var choices: Array = Weapons.collection_order().filter(func(g): return g in Profile.data.weapons)
			if slot == "secondary":
				choices = [""] + choices.filter(func(g): return g != guns[0])
			var cur: String = guns[0] if slot == "primary" else guns[1]
			var next: String = choices[wrapi(choices.find(cur) + step, 0, choices.size())]
			Profile.equip_for(pid, slot, next)
		"melee":
			var choices: Array = [""] + Weapons.MELEE_LOOT.filter(func(w): return w in Profile.data.melee_owned)
			var next: String = choices[wrapi(choices.find(Profile.melee_for(pid)) + step, 0, choices.size())]
			Profile.equip_melee_for(pid, next)
	Audio.play("click")
	show_team_hangar()


## Which side a controller belongs to on the Team Hangar (-1 = none), like in a stage.
func _team_side_of(device: int) -> int:
	var pads := Input.get_connected_joypads()
	if pads.size() >= 2:
		return pads.find(device) if pads.find(device) < 2 else -1
	return 1 if pads.size() == 1 and device == pads[0] else -1


func _input(event: InputEvent) -> void:
	if not team_on or popup != null:
		return
	var pid := -1
	var dir := Vector2i.ZERO
	var back := false
	var shop := false
	if event is InputEventJoypadButton and event.pressed:
		pid = _team_side_of(event.device)
		match event.button_index:
			JOY_BUTTON_DPAD_UP: dir = Vector2i(0, -1)
			JOY_BUTTON_DPAD_DOWN: dir = Vector2i(0, 1)
			JOY_BUTTON_DPAD_LEFT: dir = Vector2i(-1, 0)
			JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_A: dir = Vector2i(1, 0)
			JOY_BUTTON_B, JOY_BUTTON_BACK: back = true
			JOY_BUTTON_Y: shop = true
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		pid = _team_side_of(event.device)
		# one step per push of the stick: act when it crosses 0.6, re-arm below 0.3
		var key := "%d_%d" % [event.device, event.axis]
		if absf(event.axis_value) < 0.3:
			_stick_armed[key] = true
		elif absf(event.axis_value) > 0.6 and _stick_armed.get(key, true):
			_stick_armed[key] = false
			var s := 1 if event.axis_value > 0.0 else -1
			dir = Vector2i(s, 0) if event.axis == JOY_AXIS_LEFT_X else Vector2i(0, s)
	elif event is InputEventKey and event.pressed and not event.echo:
		pid = 0
		match event.physical_keycode:
			KEY_W, KEY_UP: dir = Vector2i(0, -1)
			KEY_S, KEY_DOWN: dir = Vector2i(0, 1)
			KEY_A, KEY_LEFT: dir = Vector2i(-1, 0)
			KEY_D, KEY_RIGHT, KEY_ENTER, KEY_SPACE: dir = Vector2i(1, 0)
			KEY_ESCAPE, KEY_BACKSPACE: back = true
			KEY_M: shop = true
	else:
		return
	if event is InputEventJoypadButton or event is InputEventJoypadMotion or dir != Vector2i.ZERO or back or shop:
		get_viewport().set_input_as_handled()   # the controller works this screen, not the menu highlight
	if shop:
		Audio.play("click")
		_open_shop.call_deferred()
	elif back:
		_leave_team()
	elif pid >= 0 and dir.y != 0:
		team_row[pid] = wrapi(team_row[pid] + dir.y, 0, TEAM_ROWS.size())
		Audio.play("click")
		show_team_hangar()
	elif pid >= 0 and dir.x != 0:
		_team_change(pid, team_row[pid], dir.x)


var _stick_armed := {}


# ---------------------------------------------------------------- armoury (guns)

func show_armoury() -> void:
	_clear()
	if armoury_pick == "":
		armoury_pick = Profile.data.primary
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	content.add_child(h)
	var left := VBoxContainer.new()
	h.add_child(left)
	_back_row(left)
	# two tabs: guns (primary / secondary) and melee weapons (the ATTACK button)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	left.add_child(tabs)
	for t in [["GUNS", "guns"], ["MELEE", "melee"]]:
		var tb := Ui.button(t[0], func(): armoury_tab = t[1]; show_armoury(), 18, 150.0)
		tb.custom_minimum_size.y = 40.0
		if armoury_tab == t[1]:
			tb.add_theme_stylebox_override("normal", Ui._box(Color("5a4a2a"), Color("ffe066")))
		tabs.add_child(tb)
	if armoury_tab == "melee":
		_show_melee_armoury(left, h)
		return
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	left.add_child(grid)
	for id in Weapons.collection_order():
		var g: Dictionary = Weapons.GUNS[id]
		var owned: bool = id in Profile.data.weapons
		var b := Ui.button("", _pick_gun.bind(id), 12, 104.0)
		b.custom_minimum_size = Vector2(104, 86)
		if id == armoury_pick:
			b.add_theme_stylebox_override("normal", Ui._box(Color("5a4a2a"), Color("ffe066")))
		var icon := GunIcon.new()
		icon.gun = id
		icon.owned = owned
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.offset_bottom = -22.0
		b.add_child(icon)
		var tag := ""
		if id == Profile.data.primary:
			tag = "[1] "
		elif id == Profile.data.secondary:
			tag = "[2] "
		var for_sale := not owned and not Weapons.buy_cost(id).is_empty()   # Mythical guns show their name
		var n := Ui.label(tag + (g.name if owned or for_sale else "???"), 10,
			Weapons.RARITY_COLOR[g.rarity] if owned or for_sale else Color(0.5, 0.5, 0.55))
		n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		n.offset_top = -22.0
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.clip_text = true
		b.add_child(n)
		grid.add_child(b)
	left.add_child(Ui.label("%d / %d guns collected. Get more from LOOT BOXES." % [Profile.data.weapons.size(), Weapons.collection_order().size()], 16))

	var g2: Dictionary = Weapons.GUNS[armoury_pick]
	var owned2: bool = armoury_pick in Profile.data.weapons
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(right)
	right.add_child(Ui.label("YOUR GUNS", 22, Color("ffe066")))
	right.add_child(Ui.label("PRIMARY:  " + Weapons.GUNS[Profile.data.primary].name, 18))
	right.add_child(Ui.label("SECONDARY:  " + (Weapons.GUNS[Profile.data.secondary].name if Profile.data.secondary != "" else "(none)"), 18))
	right.add_child(Ui.label("In a fight, SWAP (or Q) switches between them.", 14, Color("c0c4cc")))
	var sep := HSeparator.new()
	right.add_child(sep)
	if owned2:
		right.add_child(Ui.label(g2.name, 28, Weapons.RARITY_COLOR[g2.rarity]))
		right.add_child(Ui.label("%s   %s weapon" % [g2.rarity.to_upper(), g2.type.to_upper()], 16, Weapons.RARITY_COLOR[g2.rarity]))
		var inf := Ui.label(g2.get("info", ""), 18)
		inf.autowrap_mode = TextServer.AUTOWRAP_WORD
		inf.custom_minimum_size.x = 360
		right.add_child(inf)
		right.add_child(_stat_bar("FIRE RATE", 0.1 / g2.rate, ""))
		right.add_child(_stat_bar("HEAT", g2.heat / 40.0, ""))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		right.add_child(row)
		var p := Ui.button("SET PRIMARY", _equip.bind("primary", armoury_pick), 20, 180.0)
		p.disabled = Profile.data.primary == armoury_pick
		row.add_child(p)
		var s := Ui.button("SET SECONDARY", _equip.bind("secondary", armoury_pick), 20, 180.0)
		s.disabled = Profile.data.secondary == armoury_pick
		row.add_child(s)
		if Profile.data.secondary != "":
			var rm := Ui.button("REMOVE SECONDARY", _equip.bind("secondary", ""), 16, 180.0)
			rm.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			right.add_child(rm)
		if Weapons.uses_cores(armoury_pick):
			# a super weapon's ammo: nuke cores (Weapons.CORE_*), cheap and shared by both players
			var crow := HBoxContainer.new()
			crow.add_theme_constant_override("separation", 10)
			right.add_child(crow)
			crow.add_child(Ui.label("NUKE CORES: %d" % int(Profile.data.cores), 20, Color("7dff6a")))
			var bc := Ui.button("BUY %d FOR %d GOLD" % [Weapons.CORE_PACK, Weapons.CORE_PRICE], _buy_cores, 18, 220.0)
			bc.disabled = Profile.data.gold < Weapons.CORE_PRICE
			crow.add_child(bc)
			var ci := Ui.label("One core a shot. +%d for every stage you clear. No cores = a smaller blast." % Weapons.CORE_STAGE,
				14, Color("c0c4cc"))
			ci.autowrap_mode = TextServer.AUTOWRAP_WORD
			ci.custom_minimum_size.x = 360
			right.add_child(ci)
	elif not Weapons.buy_cost(armoury_pick).is_empty():
		# Mythical guns are for sale too, so the player can save up for one
		var c: Array = Weapons.buy_cost(armoury_pick)
		right.add_child(Ui.label(g2.name, 28, Weapons.RARITY_COLOR[g2.rarity]))
		right.add_child(Ui.label("%s   %s weapon" % [g2.rarity.to_upper(), g2.type.to_upper()], 16, Weapons.RARITY_COLOR[g2.rarity]))
		var inf2 := Ui.label(g2.get("info", ""), 18)
		inf2.autowrap_mode = TextServer.AUTOWRAP_WORD
		inf2.custom_minimum_size.x = 360
		right.add_child(inf2)
		right.add_child(Ui.label("Find it in a loot box, or build it now:", 18))
		right.add_child(Ui.label("%d GOLD   %d IRON   %d TITANIUM" % [c[0], c[1], c[2]], 20, Color("ffe066")))
		var buy := Ui.button("BUY", _buy_gun.bind(armoury_pick), 24, 180.0)
		buy.disabled = not Profile.can_afford(c)
		buy.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		right.add_child(buy)
		if buy.disabled:
			var need := []
			for i in 3:
				var have: int = Profile.data[["gold", "iron", "titanium"][i]]
				if have < c[i]:
					need.append("%d %s" % [c[i] - have, ["GOLD", "IRON", "TITANIUM"][i]])
			right.add_child(Ui.label("You need " + ", ".join(need) + " more.", 16, Color("c0c4cc")))
	else:
		right.add_child(Ui.label("???", 28, Color(0.6, 0.6, 0.65)))
		right.add_child(Ui.label("A %s %s weapon. Find it in a loot box!" % [g2.rarity.to_lower(), g2.type], 18))


func _buy_cores() -> void:
	if Profile.buy_cores():
		Audio.play("buy")
		show_armoury()


func _buy_gun(id: String) -> void:
	if Profile.buy_gun(id):
		Audio.play("buy")
		Profile.equip("primary", id)
		show_armoury()
		_popup("NEW MYTHICAL GUN!", [Weapons.GUNS[id].name + " is yours, and it is your PRIMARY gun now."],
			[["AWESOME!", _close_popup]])


## The one-time gift for saves from before the Mythical meter: pick a Mythical gun you
## don't have yet. Shown on the home screen (after the daily reward, if there is one).
func _check_gift() -> void:
	var choices := Profile.gift_choices()
	if choices.is_empty():
		return
	var buttons := []
	for id in choices:
		buttons.append([Weapons.GUNS[id].name, _claim_gift.bind(id)])
	_popup("A GIFT FOR YOU!", ["Mythical guns are now easier to get.", "To say sorry for the wait, pick one to keep for ever:"], buttons)


func _claim_gift(id: String) -> void:
	Profile.claim_gift(id)
	Audio.play("reward")
	_close_popup()
	show_home()
	_popup("NEW MYTHICAL GUN!", [Weapons.GUNS[id].name + " is yours, and it is your PRIMARY gun now.",
		"Every loot box fills the MYTHICAL METER, and you can buy Mythical guns in the ARMOURY."],
		[["AWESOME!", _close_popup]])


func _pick_gun(id: String) -> void:
	armoury_pick = id
	show_armoury()


## The MELEE tab: collectable melee weapons. The equipped one replaces the bare fists
## for the ATTACK combo.
func _show_melee_armoury(left: VBoxContainer, h: HBoxContainer) -> void:
	if melee_pick == "":
		melee_pick = Profile.data.melee if Profile.data.melee != "" else Weapons.MELEE_LOOT[0]
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	left.add_child(grid)
	for id in Weapons.MELEE_LOOT:
		var w: Dictionary = Weapons.MELEE[id]
		var owned: bool = id in Profile.data.melee_owned
		var b := Ui.button("", func(): melee_pick = id; show_armoury(), 12, 120.0)
		b.custom_minimum_size = Vector2(120, 96)
		if id == melee_pick:
			b.add_theme_stylebox_override("normal", Ui._box(Color("5a4a2a"), Color("ffe066")))
		var icon := GunIcon.new()
		icon.gun = id
		icon.owned = owned
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.offset_bottom = -22.0
		b.add_child(icon)
		var n := Ui.label(("[E] " if id == Profile.data.melee else "") + (w.name if owned else "???"), 10,
			Weapons.RARITY_COLOR[w.rarity] if owned else Color(0.5, 0.5, 0.55))
		n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		n.offset_top = -22.0
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.clip_text = true
		b.add_child(n)
		grid.add_child(b)
	left.add_child(Ui.label("%d / %d melee weapons collected. Get more from LOOT BOXES." % [Profile.data.melee_owned.size(), Weapons.MELEE_LOOT.size()], 16))

	var w2: Dictionary = Weapons.MELEE[melee_pick]
	var owned2: bool = melee_pick in Profile.data.melee_owned
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(right)
	right.add_child(Ui.label("YOUR MELEE WEAPON", 22, Color("ffe066")))
	right.add_child(Ui.label(Weapons.MELEE[Profile.data.melee].name if Profile.data.melee != "" else "FISTS", 18))
	right.add_child(Ui.label("ATTACK (or J / X) swings it in a 3-hit combo.", 14, Color("c0c4cc")))
	right.add_child(HSeparator.new())
	if owned2:
		right.add_child(Ui.label(w2.name, 28, Weapons.RARITY_COLOR[w2.rarity]))
		right.add_child(Ui.label("%s   MELEE weapon" % w2.rarity.to_upper(), 16, Weapons.RARITY_COLOR[w2.rarity]))
		var inf := Ui.label(w2.info, 18)
		inf.autowrap_mode = TextServer.AUTOWRAP_WORD
		inf.custom_minimum_size.x = 360
		right.add_child(inf)
		right.add_child(_stat_bar("POWER", (w2.damage + 1) / 5.0, ""))
		right.add_child(_stat_bar("REACH", w2.reach / 120.0, ""))
		right.add_child(_stat_bar("SPEED", w2.speed / 1.2, ""))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		right.add_child(row)
		var e := Ui.button("EQUIP", func(): Profile.equip("melee", melee_pick); show_armoury(), 20, 180.0)
		e.disabled = Profile.data.melee == melee_pick
		row.add_child(e)
		if Profile.data.melee != "":
			row.add_child(Ui.button("USE FISTS", func(): Profile.equip("melee", ""); show_armoury(), 20, 180.0))
	else:
		right.add_child(Ui.label("???", 28, Color(0.6, 0.6, 0.65)))
		right.add_child(Ui.label("A %s melee weapon. Find it in a loot box!" % w2.rarity.to_lower(), 18))


func _equip(slot: String, id: String) -> void:
	Profile.equip(slot, id)
	show_armoury()


# ---------------------------------------------------------------- loot boxes

const MAX_CHESTS_SHOWN := 8

## The loot box room: one treasure chest for each box you own. Tap one (or pick it
## with the controller and press A) to open it (chest_opening.gd).
func show_loot() -> void:
	_clear()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	content.add_child(v)
	_back_row(v)
	var n: int = Profile.data.loot_boxes
	v.add_child(Ui.label("LOOT BOXES", 30, Color("ffe066")))
	if n <= 0:
		v.add_child(Ui.label("No loot boxes right now. Win them by clearing stages, from daily rewards, and from big robots.", 20))
	else:
		v.add_child(Ui.label("You have %d! %s" % [n, "Press A on a chest to open it." if Pad.using_pad else "Tap a chest to open it."], 22))
	v.add_child(Ui.label("Each one holds a gun to keep for ever. If you already have it, it turns into iron.", 16, Color("c0c4cc")))
	if Profile.data.lucky_boxes > 0:
		v.add_child(Ui.label("%d of them are LUCKY boxes from hard mode: better odds of a Rare or Legendary!" % Profile.data.lucky_boxes, 18, Color("ffb030")))
	v.add_child(_mythic_meter())
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 16)
	row.add_theme_constant_override("v_separation", 8)
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	var clear := StyleBoxEmpty.new()
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(1, 1, 1, 0.08)
	hover.set_corner_radius_all(14)
	for i in mini(n, MAX_CHESTS_SHOWN):
		var b := Ui.button("", _open_box, 26, 170.0)
		b.custom_minimum_size = Vector2(170, 170)
		b.add_theme_stylebox_override("normal", clear)
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_stylebox_override("pressed", hover)
		var c := ChestOpening.ChestView.new()
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.zoom = 1.0
		c.phase = i * 1.3
		c.glow = 0.25
		b.add_child(c)
		row.add_child(b)
	if n > MAX_CHESTS_SHOWN:
		var more := Ui.label("+%d MORE" % (n - MAX_CHESTS_SHOWN), 30, Color("ffe066"))
		more.custom_minimum_size = Vector2(170, 170)
		more.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(more)


## The MYTHICAL METER: a pink bar that fills with every box opened; when it is full the
## box is a Mythical gun the player doesn't have yet (Weapons.PITY_BOXES, Profile.boxes_to_mythic).
func _mythic_meter() -> Control:
	var pink: Color = Weapons.RARITY_COLOR["Mythical"]
	var left := Profile.boxes_to_mythic()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	if left == 0:
		h.add_child(Ui.label("MYTHICAL METER: you have every Mythical gun. Amazing!", 20, pink))
		return h
	h.add_child(Ui.label("MYTHICAL METER", 20, pink))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(320, 26)
	bar.max_value = Weapons.PITY_BOXES
	bar.value = Weapons.PITY_BOXES - left
	bar.show_percentage = false
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = pink
	fill.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("fill", fill)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.15, 0.08, 0.18)
	back.border_color = pink
	back.set_border_width_all(2)
	back.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", back)
	h.add_child(bar)
	var text := "THE NEXT BOX IS A NEW MYTHICAL GUN!" if left == 1 else "A new Mythical gun in %d boxes!" % left
	h.add_child(Ui.label(text, 20, pink if left == 1 else Color.WHITE))
	return h


## Open one box: the gun is picked and saved straight away, then the show plays.
func _open_box() -> void:
	if popup != null and is_instance_valid(popup):
		_close_popup()
	var result := Profile.open_loot_box()
	if result.is_empty():
		return
	_refresh_header()
	var icon := GunIcon.new()
	icon.gun = result.weapon
	var opening := ChestOpening.new()
	opening.setup(result, icon, Profile.data.loot_boxes)
	opening.chosen.connect(func(what: String):
		match what:
			"next":
				_open_box()
				return
			"equip":
				Profile.equip("melee" if result.get("melee", false) else "primary", result.weapon)
		_close_popup()
		show_loot())
	add_child(opening)
	content.visible = false
	popup = opening


# ---------------------------------------------------------------- codes

func show_codes() -> void:
	_clear()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	content.add_child(v)
	_back_row(v)
	v.add_child(Ui.label("CODES", 30, Color("ffe066")))
	v.add_child(Ui.label("Know a secret code? Type it here. (Hint: try a mech's name!)", 20))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	code_edit = LineEdit.new()
	code_edit.custom_minimum_size = Vector2(420, 64)
	code_edit.add_theme_font_size_override("font_size", 30)
	code_edit.placeholder_text = "TYPE A CODE"
	code_edit.max_length = 20
	code_edit.text_submitted.connect(func(_t): _redeem())
	row.add_child(code_edit)
	row.add_child(Ui.button("ENTER", _redeem, 28, 160.0))
	code_msg = Ui.label("", 24, Color("ffe066"))
	v.add_child(code_msg)


func _redeem() -> void:
	code_msg.text = Profile.redeem_code(code_edit.text)
	Audio.play("unlock" if code_msg.text.begins_with("UNLOCKED") else "error")
	code_edit.text = ""
	_refresh_header()


# ---------------------------------------------------------------- daily reward

func _show_daily() -> void:
	var r: Dictionary = Profile.daily_waiting()
	var day: int = 1 if Profile.data.daily_last != Profile.today() - 1 else Profile.data.daily_streak + 1
	_popup("DAILY REWARD", ["Day %d of your streak!" % day, _reward_text(r), "Come back tomorrow for more. Days 3 and 7 give titanium!"],
		[["CLAIM!", _claim_daily]])


func _claim_daily() -> void:
	Profile.claim_daily()
	Audio.play("reward")
	_close_popup()
	show_home()
	_check_gift()


func _reward_text(r: Dictionary) -> String:
	var parts := []
	for k in r:
		parts.append("+%d %s" % [r[k], k.replace("_", " ").to_upper()])
	return "  ".join(parts)


# ---------------------------------------------------------------- settings

func show_sound() -> void:
	_close_popup()
	popup = Ui.settings_panel(_close_popup)
	add_child(popup)


# ---------------------------------------------------------------- pop-ups

func _popup(title: String, lines: Array, buttons: Array) -> void:
	_close_popup()
	popup = Ui.panel(title, lines, buttons)
	add_child(popup)


func _close_popup() -> void:
	if popup != null and is_instance_valid(popup):
		popup.queue_free()
	popup = null
	_refresh_header()


# ---------------------------------------------------------------- survival arena

## The SURVIVAL ARENA pop-up: what it is, the high scores, 1 or 2 players, START.
func show_survival() -> void:
	var two: bool = Profile.data.players == 2
	var lines := ["Endless waves of robots on one screen. They get tougher every wave,",
		"and every %d waves a boss turns up. How long can you last?" % Main.SV_BOSS_EVERY, "",
		"HIGH SCORES (%s)" % ("2 PLAYERS" if two else "1 PLAYER")]
	var table: Array = Profile.survival_scores(2 if two else 1)
	if table.is_empty():
		lines.append("No scores yet. Be the first!")
	for i in table.size():
		var row: Dictionary = table[i]
		lines.append("%d.  %d   wave %d   %s" % [i + 1, int(row.score), int(row.wave), row.mech])
	_popup("SURVIVAL ARENA", lines, [["START", _start_survival],
		["2 PLAYERS" if two else "1 PLAYER", _toggle_survival_players], ["< BACK", _close_popup]])


func _toggle_survival_players() -> void:
	Profile.set_players(1 if Profile.data.players == 2 else 2)
	show_home()   # the home screen's Hangar button follows the 1 / 2 player choice
	show_survival()


## Start a run on a random street from the stages played so far (a different backdrop each time).
func _start_survival() -> void:
	Profile.survival = true
	Profile.current_stage = randi() % clampi(Profile.data.stages_unlocked, 1, Stages.count())
	Profile.save_game()
	get_tree().change_scene_to_file("res://main.tscn")


# ---------------------------------------------------------------- PvP arena

## The PVP ARENA pop-up (main.gd "PvP arena"): what it is, who plays with what, FIGHT.
func show_pvp() -> void:
	var pads := Input.get_connected_joypads().size()
	var lines := ["Two mechs, one arena: battle each other! Best of 3 rounds.",
		"Hide behind the cover, but it won't last for ever.",
		"Pick each player's mech and guns in the TEAM HANGAR.", "",
		"Controllers: one each" if pads >= 2 else "P1: keyboard or touch.  P2: the controller" if pads == 1
			else "Player 2 needs a controller: plug one in"]
	var even: bool = Profile.data.get("pvp_even", true)
	lines.insert(3, "EVEN MATCH is %s: %s" % ["ON" if even else "OFF", "both mechs get the same health." if even else "every mech keeps its own health."])
	_popup("PVP ARENA", lines, [["FIGHT!", _start_pvp], ["EVEN MATCH: " + ("ON" if even else "OFF"), _toggle_pvp_even], ["OPTIONS", show_pvp_options], ["TEAM HANGAR", _pvp_hangar], ["< BACK", _close_popup]])


## PVP options (user, 2026-12-16): best of 1/3/5 rounds, round length, and the two players' names
## (typed on a keyboard; blank = PLAYER 1 / PLAYER 2).
const PVP_TIMES := [60, 90, 120, 180]
var pvp_name_edits: Array = []


func show_pvp_options() -> void:
	var o: Dictionary = Profile.pvp_opts()
	pvp_name_edits = []
	var rows: Array = []
	for i in 2:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		row.add_child(Ui.label("PLAYER %d NAME" % (i + 1), 22))
		var edit := LineEdit.new()
		edit.custom_minimum_size = Vector2(260, 48)
		edit.add_theme_font_size_override("font_size", 24)
		edit.max_length = 12
		edit.text = o.p1 if i == 0 else o.p2
		edit.placeholder_text = "PLAYER %d" % (i + 1)
		row.add_child(edit)
		pvp_name_edits.append(edit)
		rows.append(row)
	_popup("PVP OPTIONS", ["Best of %d rounds  (first to %d wins)" % [o.wins * 2 - 1, o.wins], "Round length: %d seconds" % o.time, "Names: type on a keyboard (up to 12 letters)."],
		[["BEST OF", _cycle_pvp_rounds], ["ROUND TIME", _cycle_pvp_time], ["DONE", _pvp_options_done]])
	var v: VBoxContainer = popup.get_child(1).get_child(0).get_child(0)
	for i in rows.size():
		v.add_child(rows[i])
		v.move_child(rows[i], v.get_child_count() - 2)


func _save_pvp_names() -> void:
	if pvp_name_edits.size() == 2 and is_instance_valid(pvp_name_edits[0]):
		Profile.set_pvp_opt("p1", pvp_name_edits[0].text.to_upper())
		Profile.set_pvp_opt("p2", pvp_name_edits[1].text.to_upper())


func _cycle_pvp_rounds() -> void:
	_save_pvp_names()
	var w: int = Profile.pvp_opts().wins
	Profile.set_pvp_opt("wins", 1 if w >= 3 else w + 1)   # best of 1, 3, 5
	Profile.save_game()
	show_pvp_options()


func _cycle_pvp_time() -> void:
	_save_pvp_names()
	var i: int = PVP_TIMES.find(int(Profile.pvp_opts().time))
	Profile.set_pvp_opt("time", PVP_TIMES[(i + 1) % PVP_TIMES.size()])
	Profile.save_game()
	show_pvp_options()


func _pvp_options_done() -> void:
	_save_pvp_names()
	Profile.save_game()
	show_pvp()


func _toggle_pvp_even() -> void:
	Profile.data.pvp_even = not Profile.data.get("pvp_even", true)
	Profile.save_game()
	show_pvp()


func _pvp_hangar() -> void:
	_close_popup()
	show_team_hangar()


func _start_pvp() -> void:
	Profile.pvp = true
	Profile.survival = false
	Profile.save_game()
	get_tree().change_scene_to_file("res://main.tscn")


# ---------------------------------------------------------------- the Evolution Quest

## DREADFERNO'S EVOLUTION QUEST (stages.gd QUEST_*): five trials, one after the other, played
## only as Dreadferno, ending in the Riftborn Evolution Chamber where it evolves into
## DREADBLAZE. This screen shows the progress (a track of 5 blocks, a card per trial: DONE,
## NEXT or LOCKED, the guardian, a tip) and starts a trial, from its saved checkpoint if it
## has one. Reached from the home screen and from Dreadferno / Dreadblaze in the Hangar.
var evo_pick := -1   # the trial card picked (0-4)
var evo_from_map := false   # opened from the world map's Evolution Chamber pin (BACK goes to the map)


## The world map's Evolution Chamber pin was played: the quest screen, whose BACK returns to the map.
func _open_evolution_from_map() -> void:
	show_evolution()
	evo_from_map = true


## BACK on the quest screen: to the map (on the chamber's pin) if it came from there, else home.
func _evolution_back() -> void:
	if not evo_from_map:
		show_home()
		return
	show_stages()
	map_view.select("evo", false)
	_focus_pick()


func show_evolution() -> void:
	_clear()
	var done := Profile.quest_next()
	if evo_pick < 0 or evo_pick > done or evo_pick >= Stages.QUEST_TRIALS:
		evo_pick = mini(done, Stages.QUEST_TRIALS - 1)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	content.add_child(h)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 8)
	h.add_child(left)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	left.add_child(top)
	var back := Ui.button("< BACK", _evolution_back, 22, 160.0)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(back)
	top.add_child(Ui.label("DREADFERNO'S EVOLUTION QUEST", 30, Color("ff9a3a")))
	var about := Ui.label("Five tough trials through the rifts, played as Dreadferno. Beat each GUARDIAN to reach the "
		+ "RIFTBORN EVOLUTION CHAMBER, where Dreadferno EVOLVES! Every trial has %d checkpoints that are saved." % Stages.QUEST_CHECKPOINTS.size(), 16)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD
	about.custom_minimum_size.x = 820
	left.add_child(about)
	var track_row := HBoxContainer.new()
	track_row.add_theme_constant_override("separation", 14)
	left.add_child(track_row)
	track_row.add_child(Ui.label("EVOLUTION  %d / %d" % [done, Stages.QUEST_TRIALS], 20, Color("ffd84a")))
	track_row.add_child(Main.quest_track(done))
	if not Profile.quest_open():
		var lock := Ui.label("LOCKED: recruit DREADFERNO in the Hangar first (clear THE LOST TEMPLE to find the rift).", 20, Color("ff8a7a"))
		lock.autowrap_mode = TextServer.AUTOWRAP_WORD
		lock.custom_minimum_size.x = 820
		left.add_child(lock)
	# a card for each trial
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 8)
	left.add_child(cards)
	var bosses: Dictionary = load("res://scripts/boss.gd").BOSSES
	for i in Stages.QUEST_TRIALS:
		var st: Dictionary = Stages.STAGES[Stages.QUEST_FIRST + i]
		var status := "DONE" if i < done else ("NEXT" if i == done else "LOCKED")
		var b := Ui.button("", _pick_trial.bind(i), 14, 160.0)
		b.custom_minimum_size = Vector2(160, 118)
		b.disabled = i > done or not Profile.quest_open()
		if i == evo_pick:
			b.add_theme_stylebox_override("normal", Ui._box(Color("5a3a1a"), Color("ffb040")))
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		for line in [["TRIAL %d" % (i + 1), 14, Color("c0c4cc")], [st.name, 15, Color("ffe066")],
				["Guardian: " + bosses[st.boss].name, 12, Color("ff9a6a")],
				[status, 16, {"DONE": Color("9dff5a"), "NEXT": Color("ffb040")}.get(status, Color("8a8a96"))]]:
			var l := Ui.label(line[0], line[1], line[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD
			l.custom_minimum_size.x = 150
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(l)
		b.add_child(v)
		cards.add_child(b)
	# the picked trial: its tip, its checkpoint, and PLAY
	var index := Stages.QUEST_FIRST + evo_pick
	var tip := Ui.label("TIP: " + Stages.STAGES[index].tip, 16, Color("b8f4ff"))
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD
	tip.custom_minimum_size.x = 820
	left.add_child(tip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	left.add_child(row)
	var cp := Profile.quest_checkpoint(index)
	if Profile.quest_open():
		if not cp.is_empty():
			var reached := Stages.QUEST_CHECKPOINTS.filter(func(w): return w <= int(cp.wave)).size()
			row.add_child(Ui.button("GO ON FROM CHECKPOINT %d" % reached, _play_trial.bind(index, true), 22, 330.0))
			row.add_child(Ui.button("START OVER", _play_trial.bind(index, false), 22, 200.0))
		else:
			row.add_child(Ui.button(("PLAY AGAIN: TRIAL %d" if evo_pick < done else "PLAY TRIAL %d") % (evo_pick + 1),
				_play_trial.bind(index, false), 24, 330.0))
		var who := Ui.label("You play as %s." % Mechs.MECHS[Profile.quest_mech()].name, 16)
		who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(who)
	# Dreadferno, and what it becomes (a dark shape until it has evolved)
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 2)
	h.add_child(right)
	var from := MechView.new()
	from.sheet = "mech_dreadferno"
	from.zoom = 0.55
	from.custom_minimum_size = Vector2(300, 170)
	right.add_child(from)
	var arrow := Ui.label("EVOLVES INTO", 18, Color("ffb040"))
	arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(arrow)
	var to := MechView.new()
	to.sheet = "mech_dreadblaze"
	to.zoom = 0.45
	to.anim = "walk" if Profile.evolved() else "idle"
	to.dim = not Profile.evolved()
	to.custom_minimum_size = Vector2(300, 190)
	right.add_child(to)
	var name_l := Ui.label("DREADBLAZE" if Profile.evolved() else "? ? ?", 24, Color("ff7a1a"))
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(name_l)


func _pick_trial(i: int) -> void:
	evo_pick = i
	show_evolution()


## Start a trial (from its saved checkpoint, or from the beginning).
func _play_trial(index: int, from_checkpoint: bool) -> void:
	Profile.current_stage = index
	Profile.survival = false
	Profile.pvp = false
	Profile.checkpoint = Profile.quest_checkpoint(index).duplicate() if from_checkpoint else {}
	Profile.use_checkpoint = from_checkpoint
	Profile.save_game()
	get_tree().change_scene_to_file("res://main.tscn")
