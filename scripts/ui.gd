extends RefCounted
## Little helpers for building menus and pop-up panels in code, all in one
## chunky style with big buttons that are easy to hit with a thumb.

const BG := Color(0.07, 0.06, 0.12, 0.94)
const EDGE := Color("e0a63a")
const BUTTON := Color("2f3a5c")
const BUTTON_HOVER := Color("44548a")
const BUTTON_DOWN := Color("e0a63a")
## Buttons that mean "go back / close": a controller B button presses them (see pad.gd).
const BACK_WORDS := ["< BACK", "NO, KEEP IT", "OK", "DONE", "RESUME"]


static func label(text: String, size: int = 20, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _box(color: Color, edge: Color, radius: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = edge
	s.set_border_width_all(3)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


static func button(text: String, on_press: Callable, size: int = 26, min_w: float = 220.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 64.0)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", _box(BUTTON, Color(1, 1, 1, 0.35)))
	b.add_theme_stylebox_override("hover", _box(BUTTON_HOVER, Color(1, 1, 1, 0.6)))
	b.add_theme_stylebox_override("pressed", _box(BUTTON_DOWN, Color.WHITE))
	b.add_theme_stylebox_override("disabled", _box(Color(0.15, 0.15, 0.18), Color(1, 1, 1, 0.15)))
	# the controller highlight (Pad.gd); hidden again after a tap or click
	var focus := _box(Color(0, 0, 0, 0), Color("ffe066"))
	focus.set_border_width_all(5)
	focus.set_expand_margin_all(4)
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_color_override("font_focus_color", Color("ffe066"))
	if text in BACK_WORDS:
		b.set_meta("pad_back", true)   # the controller B button presses this
	b.add_theme_color_override("font_pressed_color", Color("1a1426"))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	b.pressed.connect(func(): Audio.play("click"))
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


static func panel_style() -> StyleBoxFlat:
	var s := _box(BG, EDGE, 14)
	s.set_border_width_all(4)
	s.content_margin_left = 30
	s.content_margin_right = 30
	s.content_margin_top = 20
	s.content_margin_bottom = 24
	return s


## A pop-up in the middle of the screen: a title, some lines of text and a row of
## buttons ([text, callable] pairs). The rest of the screen is dimmed.
## extras: more controls to show above the buttons (like the volume sliders).
static func panel(title: String, lines: Array, buttons: Array, extras: Array = []) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_to_group("pad_scope")              # a controller highlight stays inside it
	root.set_meta("born", Time.get_ticks_msec())
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", panel_style())
	center.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pc.add_child(v)
	var t := label(title, 48, Color("ffe066"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	for line in lines:
		var l := label(line, 22, Color("ffe066") if String(line).begins_with("LEVEL UP") or String(line).begins_with("NEW") else Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	for c in extras:
		v.add_child(c)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	for b in buttons:
		row.add_child(button(b[0], b[1]))
	return root


## The SETTINGS pop-up: volume sliders for the music and the sound effects (0 = off),
## and a switch for the music during stages.
## Used by the menu and by the pause screen. on_done closes it.
static func settings_panel(on_done: Callable) -> Control:
	var music := _volume_row("MUSIC", Audio.music_volume, func(v): Audio.set_music_volume(v))
	var sfx := _volume_row("SOUND EFFECTS", Audio.sfx_volume, func(v):
		Audio.set_sfx_volume(v)
		Audio.play("coin"))   # a little sample of how loud the effects are
	var game_row := HBoxContainer.new()
	game_row.add_theme_constant_override("separation", 12)
	var gl := label("IN-GAME MUSIC", 24)
	gl.custom_minimum_size.x = 230
	game_row.add_child(gl)
	var toggle := button("", Callable(), 26, 140.0)
	var show := func(): toggle.text = "ON" if Audio.game_music else "OFF"
	show.call()
	toggle.pressed.connect(func():
		Audio.set_game_music(not Audio.game_music)
		show.call())
	game_row.add_child(toggle)
	game_row.add_child(label("Music in stages and boss fights.\nOFF = sound effects only.", 16, Color("c0c4cc")))
	var fx_row := HBoxContainer.new()
	fx_row.add_theme_constant_override("separation", 12)
	var fl := label("EXTRA EFFECTS", 24)
	fl.custom_minimum_size.x = 230
	fx_row.add_child(fl)
	var fx_toggle := button("", Callable(), 26, 140.0)
	var fx_show := func(): fx_toggle.text = "ON" if Audio.extra_effects else "OFF"
	fx_show.call()
	fx_toggle.pressed.connect(func():
		Audio.set_extra_effects(not Audio.extra_effects)
		fx_show.call())
	fx_row.add_child(fx_toggle)
	fx_row.add_child(label("Drifting clouds, far hills, lava and rift glow.\nOFF = smoother on a slow tablet.", 16, Color("c0c4cc")))
	return panel("SETTINGS", ["Slide all the way left to turn it off."], [["DONE", on_done]], [music, sfx, game_row, fx_row])


static func _volume_row(text: String, value: float, on_change: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := label(text, 24)
	l.custom_minimum_size.x = 230
	row.add_child(l)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 10
	slider.step = 1
	slider.value = roundf(value * 10.0)
	slider.custom_minimum_size = Vector2(380, 64)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.process_mode = Node.PROCESS_MODE_ALWAYS
	slider.focus_mode = Control.FOCUS_NONE
	# a big round knob and a thick bar, easy to drag with a finger
	var knob := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var d := Vector2(x - 23.5, y - 23.5).length()
			if d < 23.5:
				knob.set_pixel(x, y, Color.WHITE if d > 19.0 else EDGE)
	var tex := ImageTexture.create_from_image(knob)
	slider.add_theme_icon_override("grabber", tex)
	slider.add_theme_icon_override("grabber_highlight", tex)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.15, 0.15, 0.2)
	track.set_corner_radius_all(8)
	track.content_margin_top = 8
	track.content_margin_bottom = 8
	slider.add_theme_stylebox_override("slider", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = EDGE
	fill.set_corner_radius_all(8)
	fill.content_margin_top = 8
	fill.content_margin_bottom = 8
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	var shown := label("", 24, Color("ffe066"))
	shown.custom_minimum_size.x = 60
	var show_value := func(v: float): shown.text = "OFF" if v <= 0.0 else str(int(v))
	show_value.call(slider.value)
	slider.value_changed.connect(func(v: float):
		show_value.call(v)
		on_change.call(v / 10.0))
	var minus := button("-", func(): slider.value -= 1, 30, 64.0)
	var plus := button("+", func(): slider.value += 1, 30, 64.0)
	row.add_child(minus)
	row.add_child(slider)
	row.add_child(plus)
	row.add_child(shown)
	return row
