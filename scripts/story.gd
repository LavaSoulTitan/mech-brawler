extends Control
## A story scene: comic-style pages (a picture, who is talking, a line of text) shown
## over the menu. Tap the picture or NEXT for the next page; SKIP (or controller B)
## ends it. The pages are in world.gd (STORY). Pictures are drawn in code in the
## game's chunky style (Art below), with a little movement so they feel alive.
##   Story.make(["intro", "rift_opens"], on_done) shows scenes one after another.

const World = preload("res://scripts/world.gd")
const Ui = preload("res://scripts/ui.gd")
const Sprites = preload("res://scripts/sprites.gd")

var pages: Array = []
var page := 0
var on_done: Callable
var art: Art
var who_l: Label
var text_l: Label
var next_b: Button


static func make(scenes: Array, done: Callable) -> Control:
	var s = load("res://scripts/story.gd").new()
	for id in scenes:
		s.pages.append_array(World.STORY[id])
	s.on_done = done
	return s


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("pad_scope")              # the controller highlight stays in here (pad.gd)
	set_meta("born", Time.get_ticks_msec())
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.05, 0.96)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	center.add_child(v)
	var frame := PanelContainer.new()
	var st := Ui.panel_style()
	st.content_margin_left = 6
	st.content_margin_right = 6
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	frame.add_theme_stylebox_override("panel", st)
	v.add_child(frame)
	art = Art.new()
	art.custom_minimum_size = Art.SIZE
	art.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			_next())
	frame.add_child(art)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Ui.panel_style())
	box.custom_minimum_size = Vector2(Art.SIZE.x + 12.0, 130.0)
	v.add_child(box)
	var tv := VBoxContainer.new()
	box.add_child(tv)
	who_l = Ui.label("", 22, Color("ffd34a"))
	tv.add_child(who_l)
	text_l = Ui.label("", 24)
	text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_l.custom_minimum_size = Vector2(Art.SIZE.x - 50.0, 0.0)
	tv.add_child(text_l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var skip := Ui.button("SKIP", _finish, 20, 150.0)
	skip.set_meta("pad_back", true)        # controller B skips
	row.add_child(skip)
	next_b = Ui.button("NEXT >", _next, 24, 220.0)
	row.add_child(next_b)
	_show()


func _show() -> void:
	var p: Dictionary = pages[page]
	var sp: Array = World.SPEAKERS[p.who]
	who_l.text = sp[0]
	who_l.add_theme_color_override("font_color", Color(sp[1]))
	who_l.visible = sp[0] != ""
	text_l.text = p.text
	art.kind = p.art
	art.t0 = Time.get_ticks_msec()
	next_b.text = "NEXT >" if page < pages.size() - 1 else "LET'S GO!"
	if Pad.using_pad:
		next_b.grab_focus.call_deferred()


func _next() -> void:
	Audio.play("click")
	page += 1
	if page >= pages.size():
		_finish()
	else:
		_show()


func _finish() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	if on_done.is_valid():
		on_done.call()


# ---------------------------------------------------------------- the pictures

class Art extends Control:
	const SIZE := Vector2(760.0, 300.0)
	var kind := "city_red"
	var t0 := 0

	func _ready() -> void:
		clip_contents = true

	func _process(_d: float) -> void:
		queue_redraw()

	func _t() -> float:
		return (Time.get_ticks_msec() - t0) * 0.001

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, SIZE), Color("0a0814"))
		match kind:
			"city_red": _city(true)
			"vega": _vega()
			"bolt": _bolt()
			"mech": _mech()
			"temple_rift": _temple()
			"rift": _rift(SIZE * 0.5, 120.0)
			"kaiju": _kaiju()
			"world": _world()
			"hollow": _hollow()
			"victory": _victory()

	func _sky(top: Color, bottom: Color) -> void:
		var bands := 8
		for k in bands:
			draw_rect(Rect2(0, SIZE.y * k / bands, SIZE.x, SIZE.y / bands + 1), top.lerp(bottom, float(k) / (bands - 1)))

	func _skyline(base: float, col: Color, seed_n: int, lit: bool) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_n
		var x := -10.0
		while x < SIZE.x:
			var w := rng.randf_range(40, 90)
			var h := rng.randf_range(60, 170)
			draw_rect(Rect2(x, base - h, w - 4, h), col)
			if lit:
				for wy in range(int(base - h + 10), int(base - 10), 16):
					for wx in range(int(x + 6), int(x + w - 12), 12):
						if rng.randf() < 0.35:
							draw_rect(Rect2(wx, wy, 5, 7), Color("ffd880", 0.8))
			x += w

	func _city(red: bool) -> void:
		_sky(Color("140820"), Color("6a1a2a") if red else Color("2a3a6a"))
		_skyline(250.0, Color("1e1828"), 3, true)
		draw_rect(Rect2(0, 250, SIZE.x, 50), Color("201c24"))
		# robots in a row, red eyes blinking
		for k in 5:
			var x := 120.0 + k * 130.0
			var bob := sin(_t() * 3.0 + k) * 2.0
			draw_rect(Rect2(x - 22, 196 + bob, 44, 50), Color("2a2a34"))
			draw_rect(Rect2(x - 16, 176 + bob, 32, 24), Color("34343f"))
			draw_rect(Rect2(x - 20, 246, 12, 14), Color("2a2a34"))
			draw_rect(Rect2(x + 8, 246, 12, 14), Color("2a2a34"))
			var eye := Color(1.0, 0.15, 0.1, 0.6 + 0.4 * sin(_t() * 5.0 + k))
			draw_circle(Vector2(x + 6, 186 + bob), 9.0, Color(1, 0.1, 0.1, 0.25))
			draw_circle(Vector2(x + 6, 186 + bob), 4.0, eye)

	func _vega() -> void:
		_sky(Color("0e1a34"), Color("1e3a5e"))
		for k in 6:   # briefing room screens
			draw_rect(Rect2(30 + k * 125, 30, 100, 60), Color("123048"))
			draw_rect(Rect2(36 + k * 125, 36 + (int(_t() * 20 + k * 9) % 40), 88, 3), Color("5be3ff", 0.6))
		var c := Vector2(380, 190 + sin(_t() * 2.0) * 2.0)
		draw_rect(Rect2(c.x - 130, c.y + 40, 260, 80), Color("2a3448"))        # shoulders
		draw_rect(Rect2(c.x - 130, c.y + 40, 260, 10), Color("3e4c66"))
		draw_rect(Rect2(c.x + 60, c.y + 60, 34, 30), Color("ffd34a"))          # Titan Guard badge
		draw_rect(Rect2(c.x + 70, c.y + 68, 14, 14), Color("8a6a10"))
		draw_rect(Rect2(c.x - 30, c.y + 10, 60, 40), Color("c89070"))          # neck
		draw_rect(Rect2(c.x - 62, c.y - 110, 124, 130), Color("c89070"))      # face
		draw_rect(Rect2(c.x - 72, c.y - 150, 144, 62), Color("3e4c66"))       # helmet
		draw_rect(Rect2(c.x - 72, c.y - 150, 144, 10), Color("5a6a88"))
		draw_rect(Rect2(c.x - 80, c.y - 96, 160, 12), Color("2a3448"))        # helmet rim
		draw_rect(Rect2(c.x - 40, c.y - 66, 22, 10), Color("1a1420"))         # eyes
		draw_rect(Rect2(c.x + 18, c.y - 66, 22, 10), Color("1a1420"))
		draw_rect(Rect2(c.x - 48, c.y - 80, 34, 6), Color("5a3a2a"))          # brows
		draw_rect(Rect2(c.x + 14, c.y - 80, 34, 6), Color("5a3a2a"))
		var talk := 4.0 + absf(sin(_t() * 9.0)) * 6.0
		draw_rect(Rect2(c.x - 20, c.y - 14, 40, talk), Color("5a2a2a"))       # mouth
		draw_rect(Rect2(c.x + 72, c.y - 140, 8, 50), Color("5a6a88"))         # headset
		draw_rect(Rect2(c.x + 40, c.y - 30, 40, 6), Color("5a6a88"))

	func _bolt() -> void:
		_sky(Color("0e1a34"), Color("2a4a6a"))
		var c := Vector2(380 + sin(_t() * 1.5) * 30.0, 160 + sin(_t() * 3.0) * 10.0)
		var spin := absf(sin(_t() * 30.0))
		draw_rect(Rect2(c.x - 70 * spin, c.y - 100, 140 * spin, 8), Color("c0c8d0"))   # rotor
		draw_rect(Rect2(c.x - 4, c.y - 96, 8, 30), Color("6a7080"))
		draw_circle(c, 72.0, Color("1a1c24"))
		draw_circle(c, 66.0, Color("8a94a4"))
		draw_circle(c + Vector2(-14, -18), 30.0, Color("a8b4c4"))
		draw_circle(c, 36.0, Color("1a1c24"))
		draw_circle(c, 30.0, Color("5be3ff"))
		var look := Vector2(sin(_t() * 2.0) * 10.0, 0.0)
		draw_circle(c + look, 12.0, Color("0a3a4a"))
		draw_circle(c + look + Vector2(-5, -5), 4.0, Color.WHITE)
		draw_rect(Rect2(c.x + 40, c.y + 50, 10, 30), Color("6a7080"))        # little arm
		draw_circle(Vector2(c.x + 45, c.y + 84), 8.0, Color("ffd34a"))
		draw_circle(c, 120.0 + spin * 4.0, Color("5be3ff", 0.06))

	func _mech() -> void:
		_sky(Color("1a2a5a"), Color("f0a060"))
		draw_circle(Vector2(600, 210), 60.0, Color("ffe0a0"))
		_skyline(240.0, Color("2a2440"), 9, false)
		draw_rect(Rect2(0, 240, SIZE.x, 60), Color("34343f"))
		draw_set_transform(Vector2(330, 284), 0.0, Vector2(2.6, 2.6))
		Sprites.draw(self, "rustback", "idle", int(_t() * 4.0))
		draw_set_transform(Vector2.ZERO)

	func _temple() -> void:
		_sky(Color("0a1a24"), Color("1f3a30"))
		var glow := 0.5 + 0.5 * sin(_t() * 3.0)
		draw_circle(Vector2(380, 250), 160.0 + glow * 10.0, Color("a040ff", 0.15 + glow * 0.1))
		for k in 5:   # stepped temple
			var w := 420.0 - k * 70.0
			draw_rect(Rect2(380 - w * 0.5, 250 - k * 36, w, 36), Color("5a6a50").darkened(k * 0.05))
			draw_rect(Rect2(380 - w * 0.5, 250 - k * 36, w, 4), Color("7a8a6a"))
		draw_rect(Rect2(350, 214, 60, 36), Color("140a1e"))                  # doorway
		var crack := PackedVector2Array([Vector2(380, 300), Vector2(370, 280), Vector2(392, 266), Vector2(376, 250)])
		draw_polyline(crack, Color("e0a0ff"), 4.0)
		draw_rect(Rect2(0, 250, SIZE.x, 50), Color("1a3020"))
		for k in 8:   # rubble of the idol
			draw_rect(Rect2(120 + k * 70, 262 + (k % 3) * 8, 26, 18), Color("6a6a5a"))

	func _rift(c: Vector2, r: float) -> void:
		var t := _t()
		draw_circle(c, r * 1.4, Color("6020a0", 0.25))
		for k in 7:
			var a := t * (1.0 + k * 0.2) + k
			draw_arc(c, r * (0.25 + k * 0.12), a, a + PI * 1.3, 24, Color("c060ff").lerp(Color("5be3ff"), k / 7.0), 6.0)
		draw_circle(c, r * 0.22, Color("05020a"))
		for k in 14:   # sparks flying out
			var a := k * 2.4
			var d := fmod(t * 80.0 + k * 37.0, r * 1.5)
			draw_circle(c + Vector2(cos(a), sin(a)) * d, 3.0, Color("e0c0ff", 1.0 - d / (r * 1.5)))

	## The kaiju, from the player's own drawings: a big-jawed beast on two legs with
	## clawed arms, a row of glowing spines down its back and a long curling tail.
	func _kaiju() -> void:
		_sky(Color("08060e"), Color("1a1030"))
		_rift(Vector2(560, 120), 110.0)
		var bob := sin(_t() * 1.6) * 3.0
		var pulse := 0.6 + 0.4 * sin(_t() * 4.0)
		draw_set_transform(Vector2(0, bob))
		var spine := Color("4ab8ff")
		var back := [Vector2(300, 62), Vector2(340, 80), Vector2(380, 100), Vector2(420, 117), Vector2(460, 131),
			Vector2(500, 145), Vector2(540, 162), Vector2(580, 182), Vector2(620, 198), Vector2(660, 208), Vector2(700, 206)]
		for k in back.size():   # glow behind the spines
			draw_circle(back[k] + Vector2(0, -16), 22.0, Color(spine, 0.12 * pulse))
		for k in back.size():
			var h := 46.0 - absf(k - 3.0) * 3.5
			var p: Vector2 = back[k]
			draw_colored_polygon(PackedVector2Array([p + Vector2(-14, 6), p + Vector2(10, -h), p + Vector2(14, 6)]), spine.darkened(0.3))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-6, 4), p + Vector2(8, -h * 0.75), p + Vector2(8, 4)]), spine.lerp(Color.WHITE, 0.3 * pulse))
		var body := PackedVector2Array([
			Vector2(165, 96), Vector2(230, 70), Vector2(270, 54), Vector2(310, 60), Vector2(360, 88), Vector2(430, 120),
			Vector2(520, 150), Vector2(600, 190), Vector2(690, 206), Vector2(736, 196), Vector2(700, 224), Vector2(600, 232), Vector2(560, 242),
			Vector2(572, 272), Vector2(548, 300), Vector2(570, 318), Vector2(610, 322), Vector2(510, 322), Vector2(496, 296),
			Vector2(486, 258), Vector2(445, 236), Vector2(436, 262), Vector2(452, 300), Vector2(476, 322), Vector2(396, 322),
			Vector2(398, 296), Vector2(388, 242), Vector2(350, 190), Vector2(300, 152), Vector2(268, 144), Vector2(198, 132),
			Vector2(184, 122), Vector2(256, 118), Vector2(240, 104), Vector2(172, 101)])
		draw_colored_polygon(PackedVector2Array([Vector2(172, 101), Vector2(240, 104), Vector2(256, 118), Vector2(184, 122)]), Color("5a0a18"))
		# the tip of the tail curls up (a thick stroke, like the drawing)
		var curl := PackedVector2Array([Vector2(722, 206), Vector2(748, 186), Vector2(756, 152), Vector2(744, 122),
			Vector2(720, 112), Vector2(704, 124), Vector2(712, 142)])
		draw_polyline(curl, Color("05040a"), 18.0)
		draw_polyline(curl, Color("17141f"), 12.0)
		draw_colored_polygon(body, Color("17141f"))
		var outline := body.duplicate()
		outline.append(body[0])
		draw_polyline(outline, Color("05040a"), 3.0)
		for k in 6:   # teeth
			var x := 182.0 + k * 12.0
			draw_colored_polygon(PackedVector2Array([Vector2(x, 102), Vector2(x + 8, 102), Vector2(x + 4, 113)]), Color("e8e8f0"))
			draw_colored_polygon(PackedVector2Array([Vector2(x + 4, 121), Vector2(x + 12, 121), Vector2(x + 8, 111)]), Color("e8e8f0"))
		draw_circle(Vector2(252, 76), 5.0, Color(spine, pulse))              # eye
		draw_circle(Vector2(252, 76), 12.0, Color(spine, 0.2 * pulse))
		for v in [[Vector2(330, 120), Vector2(390, 160), Vector2(430, 220)], [Vector2(480, 170), Vector2(530, 210), Vector2(520, 260)],
				[Vector2(600, 210), Vector2(660, 205), Vector2(705, 160)]]:   # glowing veins
			draw_polyline(PackedVector2Array(v), Color(spine, 0.5 * pulse), 2.0)
		# the clawed arm reaching forward
		var arm := PackedVector2Array([Vector2(340, 170), Vector2(300, 196), Vector2(262, 212)])
		draw_polyline(arm, Color("05040a"), 20.0)
		draw_polyline(arm, Color("221e2c"), 14.0)
		for k in 3:
			var base := Vector2(262, 212) + Vector2(0, k * 6)
			draw_colored_polygon(PackedVector2Array([base + Vector2(4, -4), base + Vector2(-34, 8 + k * 9), base + Vector2(2, 8)]), Color("c8d0e0").lerp(spine, 0.4 * pulse))
		draw_set_transform(Vector2.ZERO)
		_skyline(330.0, Color("0c0a12"), 5, true)   # tiny city in front for size

	## Through the great rift: the invaders' own world, purple, with floating rocks,
	## giant crystals and, far off, a huge glowing eye.
	func _hollow() -> void:
		_sky(Color("0a0414"), Color("3a1a5a"))
		var t := _t()
		var eye := Vector2(560, 110)
		draw_circle(eye, 90.0, Color("c86aff", 0.18 + 0.06 * sin(t * 2.0)))
		draw_colored_polygon(PackedVector2Array([eye + Vector2(-80, 0), eye + Vector2(0, -36), eye + Vector2(80, 0), eye + Vector2(0, 36)]), Color("e0b0ff"))
		draw_circle(eye + Vector2(sin(t) * 14.0, 0), 22.0, Color("1a0828"))
		draw_circle(eye + Vector2(sin(t) * 14.0, 0), 7.0, Color("ffe08a"))
		for k in 4:   # floating rocks
			var c := Vector2(90 + k * 120, 80 + (k % 2) * 60 + sin(t * 1.2 + k) * 6.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-40, 0), c + Vector2(40, 0), c + Vector2(10, 34), c + Vector2(-14, 26)]), Color("221232"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(0, -26), c + Vector2(6, 0)]), Color("c86aff"))
		draw_rect(Rect2(0, 250, SIZE.x, 50), Color("221232"))
		for k in 9:   # crystals on the ground
			var b := Vector2(30 + k * 88, 256)
			var h := 40.0 + (k * 37) % 50
			draw_colored_polygon(PackedVector2Array([b + Vector2(-12, 0), b + Vector2(0, -h), b + Vector2(12, 0)]), Color("7aff9a") if k % 3 == 0 else Color("b05ae0"))

	## The end: the rift shrinks shut over a city at sunrise, fireworks, the mech waving.
	func _victory() -> void:
		_sky(Color("2a3a7a"), Color("ffb070"))
		var t := _t()
		draw_circle(Vector2(380, 200), 90.0, Color("ffe8a0", 0.35))
		draw_circle(Vector2(380, 200), 64.0, Color("ffe8a0"))
		_rift(Vector2(560, 90), maxf(70.0 - t * 18.0, 0.0))
		for k in 6:   # fireworks
			var age := fmod(t * 0.7 + k * 0.37, 1.6)
			var c := Vector2(80 + k * 120, 60 + (k * 53) % 70)
			var col: Color = [Color("ffd34a"), Color("5be3ff"), Color("ff6ad0"), Color("7aff9a")][k % 4]
			if age < 1.0:
				for s in 10:
					var a := s * TAU / 10.0
					draw_circle(c + Vector2(cos(a), sin(a)) * age * 50.0, 3.0, Color(col, 1.0 - age))
		_skyline(250.0, Color("2a2440"), 9, true)
		draw_rect(Rect2(0, 250, SIZE.x, 50), Color("34343f"))
		draw_set_transform(Vector2(170, 290), 0.0, Vector2(1.8, 1.8))
		Sprites.draw(self, "rustback", "idle", int(t * 4.0))
		draw_set_transform(Vector2.ZERO)

	func _world() -> void:
		draw_rect(Rect2(Vector2.ZERO, SIZE), Color("0e2442"))
		for c in [[Vector2(160, 160), 110.0, "6fb04f"], [Vector2(330, 120), 80.0, "d89050"], [Vector2(420, 220), 70.0, "2f8a45"],
				[Vector2(560, 100), 60.0, "d8eef8"], [Vector2(620, 230), 60.0, "6a3a30"]]:
			draw_circle(c[0], c[1] + 6.0, Color("c8b880"))
			draw_circle(c[0], c[1], Color(c[2]))
		var t := _t()
		var spots := [Vector2(200, 120), Vector2(340, 160), Vector2(440, 230), Vector2(560, 110), Vector2(640, 240), Vector2(120, 200)]
		for k in spots.size():
			var grow := clampf(t * 1.5 - k * 0.35, 0.0, 1.0)
			if grow <= 0.0:
				continue
			var a := t * 3.0 + k
			draw_circle(spots[k], 26.0 * grow, Color("b04ae0", 0.3))
			draw_arc(spots[k], 16.0 * grow, a, a + PI * 1.3, 12, Color("e0a0ff"), 4.0)
			draw_arc(spots[k], 9.0 * grow, a + PI, a + PI * 2.2, 10, Color("5be3ff"), 3.0)
