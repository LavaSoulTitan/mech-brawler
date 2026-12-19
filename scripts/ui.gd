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
	var hint_row := HBoxContainer.new()
	hint_row.add_theme_constant_override("separation", 12)
	var hl := label("CONTROL HINTS", 24)
	hl.custom_minimum_size.x = 230
	hint_row.add_child(hl)
	var h_toggle := button("", Callable(), 26, 140.0)
	var h_show := func(): h_toggle.text = "ON" if Audio.show_hints else "OFF"
	h_show.call()
	h_toggle.pressed.connect(func():
		Audio.set_show_hints(not Audio.show_hints)
		h_show.call())
	hint_row.add_child(h_toggle)
	hint_row.add_child(label("The button help line on screen in stages.\nOFF = a clean screen.", 16, Color("c0c4cc")))
	return panel("SETTINGS", ["Slide all the way left to turn it off."], [["DONE", on_done]], [music, sfx, game_row, fx_row, hint_row])


## A chunky slider (a big round knob and a thick bar, easy to drag with a finger). A controller moves it with the
## - and + buttons next to it (see slider_row), so the slider itself takes no focus.
static func make_slider(min_v: float, max_v: float, step_v: float, value: float) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.value = value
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
	return slider


static func _volume_row(text: String, value: float, on_change: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := label(text, 24)
	l.custom_minimum_size.x = 230
	row.add_child(l)
	var slider := make_slider(0, 10, 1, roundf(value * 10.0))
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


## An Xbox-style controller button, used for every button hint in the game so they all match:
## A green, B red, X blue and Y yellow circles; any other key ("LS", "RS", "LB/RB", "START", "D-pad")
## is a small grey pill with its name.
class ButtonBadge extends Control:
	const COLORS := {"A": Color("5fb02f"), "B": Color("d9443a"), "X": Color("3b78d8"), "Y": Color("f0b928")}
	var letter := "A"

	func _init(l: String = "A", px: float = 26.0) -> void:
		letter = l
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if COLORS.has(l):
			custom_minimum_size = Vector2(px, px)
		else:
			var w := ThemeDB.fallback_font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px * 0.5)).x
			custom_minimum_size = Vector2(w + px * 0.7, px * 0.8)

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		if not COLORS.has(letter):
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.22, 0.24, 0.3)
			sb.border_color = Color(1, 1, 1, 0.5)
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(int(size.y * 0.4))
			draw_style_box(sb, Rect2(Vector2.ZERO, size))
			var pfs := int(size.y * 0.58)
			var pw := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs).x
			draw_string(font, Vector2((size.x - pw) * 0.5, size.y * 0.5 + pfs * 0.35), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs, Color.WHITE)
			return
		var r := minf(size.x, size.y) * 0.5
		var c := size * 0.5
		draw_circle(c, r, Color(0, 0, 0, 0.55))
		draw_circle(c, r - 1.5, COLORS[letter])
		draw_arc(c, r - 1.5, 0.0, TAU, 24, Color(1, 1, 1, 0.45), 1.5)
		var fs := int(r * 1.25)
		var w := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(c.x - w * 0.5, c.y + fs * 0.35), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			Color(0.1, 0.08, 0.02) if letter == "Y" else Color.WHITE)


## A row of controller hints: a badge and what it does, e.g. [["A", "select"], ["B", "back"]].
static func pad_hints(items: Array, badge: float = 24.0, text_size: int = 14) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for it in items:
		row.add_child(ButtonBadge.new(it[0], badge))
		var l := label(it[1], text_size, Color("e8e8f0"))
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
		var gap := Control.new()
		gap.custom_minimum_size.x = 10
		row.add_child(gap)
	return row


## Put a badge on the left of a button (the controller button that presses it).
static func badge_button(b: Button, letter: String) -> void:
	var badge := ButtonBadge.new(letter, 32.0)
	badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	badge.offset_left = 12.0
	badge.offset_right = 44.0 + (badge.custom_minimum_size.x - 32.0)
	badge.offset_top = -16.0
	badge.offset_bottom = 16.0
	b.add_child(badge)
	b.text = "      " + b.text


# ---------------------------------------------------------------- option rows and a scrolling options panel
## (user, 2026-12-19: "sliders or toggles for adjusting values... ok if the menu scrolls vertically within its panel")

const ROW_LABEL_W := 230.0
const HELP_COLOR := Color("c0c4cc")


## A label with a small grey help line under it.
static func with_help(row: Control, help: String) -> Control:
	if help == "":
		return row
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.add_child(row)
	var h := label(help, 16, HELP_COLOR)
	h.custom_minimum_size.x = ROW_LABEL_W
	box.add_child(h)
	return box


## NAME  [-] ====o==== [+]  value. `fmt`: Callable(value) -> String for the number shown. on_change gets the value.
static func slider_row(text: String, min_v: float, max_v: float, step_v: float, value: float, fmt: Callable, on_change: Callable, help := "") -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := label(text, 24)
	l.custom_minimum_size.x = ROW_LABEL_W
	row.add_child(l)
	var slider := make_slider(min_v, max_v, step_v, value)
	slider.custom_minimum_size.x = 300.0
	var shown := label(fmt.call(slider.value), 24, Color("ffe066"))
	shown.custom_minimum_size.x = 120.0
	slider.value_changed.connect(func(v: float):
		shown.text = fmt.call(v)
		on_change.call(v))
	row.add_child(button("-", func(): slider.value -= step_v, 30, 64.0))
	row.add_child(slider)
	row.add_child(button("+", func(): slider.value += step_v, 30, 64.0))
	row.add_child(shown)
	return with_help(row, help)


## NAME  [ON]  : a switch. on_change gets true / false.
static func toggle_row(text: String, value: bool, on_change: Callable, help := "") -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := label(text, 24)
	l.custom_minimum_size.x = ROW_LABEL_W
	row.add_child(l)
	var b := button("", Callable(), 26, 140.0)
	var state := [value]
	var show := func(): b.text = "ON" if state[0] else "OFF"
	show.call()
	b.pressed.connect(func():
		state[0] = not state[0]
		show.call()
		on_change.call(state[0]))
	row.add_child(b)
	return with_help(row, help)


## NAME  [<]  choice  [>] : steps through a few named choices. on_change gets the new index.
static func choice_row(text: String, names: Array, index: int, on_change: Callable, help := "") -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := label(text, 24)
	l.custom_minimum_size.x = ROW_LABEL_W
	row.add_child(l)
	var state := [index]
	var shown := label(names[index], 24, Color("ffe066"))
	shown.custom_minimum_size.x = 250.0
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var step := func(d: int):
		state[0] = posmod(state[0] + d, names.size())
		shown.text = names[state[0]]
		on_change.call(state[0])
	row.add_child(button("<", func(): step.call(-1), 30, 64.0))
	row.add_child(shown)
	row.add_child(button(">", func(): step.call(1), 30, 64.0))
	return with_help(row, help)


## A pop-up like panel(), but its rows sit in a scrolling area `scroll_h` tall (never wider than the screen, never taller
## than it): the title and the buttons stay put, the rows scroll up and down (mouse wheel, a finger, or the controller
## highlight moving down the rows). `rows` are controls such as slider_row / toggle_row / choice_row.
static func scroll_panel(title: String, lines: Array, rows: Array, buttons: Array, scroll_h: float) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_to_group("pad_scope")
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
		var l := label(line, 22)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.custom_minimum_size = Vector2(880.0, scroll_h)
	scroll.process_mode = Node.PROCESS_MODE_ALWAYS
	v.add_child(scroll)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 12)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(inner)
	for r in rows:
		inner.add_child(r)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	for b in buttons:
		row.add_child(button(b[0], b[1]))
	# controller: left / right stay on the row (the -/+ or </> buttons), up / down only change row
	root.ready.connect(func(): _wire_rows(rows + [row]))
	return root


## The controls on a row the highlight can land on (buttons and text boxes, left to right).
static func _row_stops(node: Node, out: Array) -> void:
	for c in node.get_children():
		if c is Control and (c.focus_mode != Control.FOCUS_NONE) and (c is BaseButton or c is LineEdit) \
				and not (c is BaseButton and c.disabled):
			out.append(c)
		_row_stops(c, out)


## Sets the focus neighbours of scroll_panel rows: left / right go along the row and stop at its ends,
## up / down go to the row above / below, to the same position along the row (or its last control).
static func _wire_rows(rows: Array) -> void:
	var table := []
	for r in rows:
		var stops := []
		_row_stops(r, stops)
		if not stops.is_empty():
			table.append(stops)
	for i in table.size():
		var stops: Array = table[i]
		for j in stops.size():
			var c: Control = stops[j]
			var left: Control = stops[maxi(j - 1, 0)]
			var right: Control = stops[mini(j + 1, stops.size() - 1)]
			var up: Array = table[maxi(i - 1, 0)]
			var down: Array = table[mini(i + 1, table.size() - 1)]
			c.focus_neighbor_left = c.get_path_to(left)
			c.focus_neighbor_right = c.get_path_to(right)
			c.focus_neighbor_top = c.get_path_to(up[mini(j, up.size() - 1)])
			c.focus_neighbor_bottom = c.get_path_to(down[mini(j, down.size() - 1)])
