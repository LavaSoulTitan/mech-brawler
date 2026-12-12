extends Control
## The world map on the PLAY screen (data in world.gd). A board of World.MAP_SIZE,
## scaled to the height of this control and panned sideways by dragging (finger or
## mouse), the mouse wheel, or by moving the controller highlight between pins.
## Every stage is a round pin button: the first tap picks it (the menu shows its name,
## stars and challenge), a second tap on the same pin plays it. With a controller the
## highlight picks a pin and A plays it.
## The land is drawn once (Board._draw, static), only the rift swirls and the ring
## around the picked pin animate.

const World = preload("res://scripts/world.gd")
const Stages = preload("res://scripts/stages.gd")
const Ui = preload("res://scripts/ui.gd")
const StarRow = preload("res://scripts/star_row.gd")

const PIN := 62.0                  # pin button size (map units)
const DRAG_START := 14.0           # a press that moves further than this is a drag, not a tap
const HARD_COLOR := Color(1.0, 0.55, 0.5)

signal picked(key)                 # a stage index (int), "secret", "evo" (the Evolution Chamber) or "r<region>_<n>" for a COMING SOON pin
signal play(index: int)
signal quest                       # the Evolution Chamber pin was played: open the Evolution Quest

var hard := false                  # show hard mode progress (set before adding)
var data: Dictionary = {}          # Profile.data (set before adding)
var board: Board
var pins := {}                     # key -> Button
var playable := {}                 # keys of the pins that can be played (open, cleared, secret once opened)
var selected = null
var scroll := 0.0
var _goal := -1.0                  # scroll position being slid to (-1 = none)
var _press = null                  # where a press started (screen position)
var _press_scroll := 0.0
var _dragged := false
var _center_pending := true        # centre the picked pin once the map knows its size
var ring: Ring


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	board = Board.new()
	board.data = data
	board.size = World.MAP_SIZE
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)
	for r in World.REGIONS.size():
		var reg: Dictionary = World.REGIONS[r]
		if reg.act > 1:
			board.add_child(Swirl.new().at(reg.label + Vector2(-26, -6), 13.0, Color("b04ae0")))
	if World.TEMPLE_STAGE in data.get("stages_cleared", []):
		board.add_child(Swirl.new().at(World.TEMPLE_RIFT, 20.0, Color("c060ff")))
	if World.evo_state(data) != "locked":
		board.add_child(Swirl.new().at(World.EVO_PIN + Vector2(46, 22), 11.0, Color("ff7a1a")))
	ring = Ring.new()
	ring.visible = false
	board.add_child(ring)
	_make_pins()
	resized.connect(_layout)
	_layout.call_deferred()


func _make_pins() -> void:
	var unlocked: int = data.hard_unlocked if hard else data.stages_unlocked
	var cleared: Array = data.hard_cleared if hard else data.stages_cleared
	var stars: Array = data.hard_stars if hard else data.stars
	for r in World.REGIONS.size():
		var reg: Dictionary = World.REGIONS[r]
		if reg.stages.is_empty():
			for n in reg.get("soon", 0):
				_pin("r%d_%d" % [r, n], "?", reg.pins[n], "soon")
			continue
		for n in reg.stages.size():
			var i: int = reg.stages[n]
			var state := "locked"
			if i in cleared:
				state = "cleared"
			elif i < unlocked:
				state = "open"
			var b := _pin(i, str(Stages.number(i)), reg.pins[n], state)
			if state != "locked":
				_stars(b, stars[i] if i < stars.size() else 0)
	var s := _pin("secret", "S", World.SECRET_PIN, "secret" if data.secret_open else "soon")
	if data.secret_open:
		_stars(s, stars[Stages.SECRET] if Stages.SECRET < stars.size() else 0)
	# the Evolution Chamber: open once Dreadferno is in the Hangar
	var evo := World.evo_state(data)
	_pin("evo", "E", World.EVO_PIN, {"open": "open_evo", "evolved": "evolved", "locked": "locked"}[evo])
	if evo != "locked":
		var track := Control.new()
		track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.position = Vector2(PIN * 0.5 - 25.0, PIN + 2.0)
		var done: int = 5 if evo == "evolved" else int(data.get("evo_trials", 0))
		for k in 5:   # five little bars: the trials beaten
			var bar := ColorRect.new()
			bar.size = Vector2(8, 6)
			bar.position = Vector2(k * 10.0, 0.0)
			bar.color = Color("ff7a1a") if k < done else Color(0, 0, 0, 0.6)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			track.add_child(bar)
		pins["evo"].add_child(track)


func _pin(key, text: String, at: Vector2, state: String) -> Button:
	var b := Ui.button(text, func(): _tap(key), 26, PIN)
	b.custom_minimum_size = Vector2(PIN, PIN)
	b.size = Vector2(PIN, PIN)
	b.position = at - Vector2(PIN, PIN) * 0.5
	var fill: Color = {"cleared": Color("3a5a2a"), "open": Color("2f3a5c"), "locked": Color("1c1c26"),
		"soon": Color("18121f"), "secret": Color("5a4410"), "open_evo": Color("5a2410"), "evolved": Color("6a1a08")}[state]
	var edge: Color = {"cleared": Color("ffd34a"), "open": Color.WHITE, "locked": Color(1, 1, 1, 0.3),
		"soon": Color("b04ae0"), "secret": Color("ffd34a"), "open_evo": Color("ff7a1a"), "evolved": Color("ffd34a")}[state]
	if hard and state in ["cleared", "open"]:
		edge = HARD_COLOR
	for st in ["normal", "hover", "pressed", "focus"]:
		var box: StyleBoxFlat = b.get_theme_stylebox(st).duplicate()
		box.set_corner_radius_all(int(PIN))
		if st == "normal":
			box.bg_color = fill
			box.border_color = edge
			box.set_border_width_all(4)
		elif st == "hover":
			box.bg_color = fill.lightened(0.2)
			box.border_color = edge
		box.content_margin_left = 0
		box.content_margin_right = 0
		b.add_theme_stylebox_override(st, box)
	if state in ["locked", "soon"]:
		b.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.focus_entered.connect(func(): _focus(key))
	pins[key] = b
	if state in ["open", "cleared", "secret", "open_evo", "evolved"]:
		playable[key] = true
	board.add_child(b)
	return b


func _stars(b: Button, mask: int) -> void:
	var row = StarRow.new().setup(mask, 7.5)
	row.position = Vector2(PIN * 0.5 - row.custom_minimum_size.x * 0.5, PIN - 4.0)
	b.add_child(row)


# ---------------------------------------------------------------- picking

## Pick a pin (the menu fills in the info bar), slide the map to it.
func select(key, slide: bool = true) -> void:
	if not pins.has(key):
		return
	selected = key
	var b: Button = pins[key]
	ring.visible = true
	ring.position = b.position + b.size * 0.5
	ring.queue_redraw()
	if slide:
		show_pin(key)
	picked.emit(key)


func _tap(key) -> void:
	if _dragged:
		return
	if str(selected) == str(key) and playable.has(key):
		if str(key) == "evo":
			quest.emit()
		else:
			play.emit(key if key is int else Stages.SECRET)
		return
	select(key)


func _focus(key) -> void:
	if Pad.using_pad:
		select(key)


# ---------------------------------------------------------------- panning

func _scale() -> float:
	return size.y / World.MAP_SIZE.y if size.y > 0.0 else 1.0


func _max_scroll() -> float:
	return maxf(0.0, World.MAP_SIZE.x * _scale() - size.x)


func _layout() -> void:
	var s := _scale()
	board.scale = Vector2(s, s)
	_set_scroll(scroll)
	if _center_pending and size.x > 0.0 and selected != null:
		_center_pending = false
		show_pin(selected, true)


func _set_scroll(x: float) -> void:
	scroll = clampf(x, 0.0, _max_scroll())
	board.position = Vector2(-scroll, 0.0)
	if World.MAP_SIZE.x * _scale() < size.x:
		board.position.x = (size.x - World.MAP_SIZE.x * _scale()) * 0.5


## Slide the map so a pin is in view (near the middle).
func show_pin(key, instant: bool = false) -> void:
	if not pins.has(key):
		return
	var b: Button = pins[key]
	var x: float = (b.position.x + b.size.x * 0.5) * _scale() - size.x * 0.5
	if instant:
		_goal = -1.0
		_set_scroll(x)
	else:
		_goal = clampf(x, 0.0, _max_scroll())


func _process(delta: float) -> void:
	if _goal >= 0.0:
		_set_scroll(lerpf(scroll, _goal, minf(1.0, delta * 8.0)))
		if absf(scroll - _goal) < 1.0:
			_set_scroll(_goal)
			_goal = -1.0


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().get_nodes_in_group("pad_scope").size() > 0:
		return   # a pop-up (or a story scene) is open over the map
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_LEFT:
			if event.pressed and get_global_rect().has_point(event.position):
				_goal = -1.0
				_set_scroll(scroll - 60.0)
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN or event.button_index == MOUSE_BUTTON_WHEEL_RIGHT:
			if event.pressed and get_global_rect().has_point(event.position):
				_goal = -1.0
				_set_scroll(scroll + 60.0)
			return
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		if event.pressed and get_global_rect().has_point(event.position):
			_press = event.position
			_press_scroll = scroll
			_dragged = false
		elif not event.pressed:
			_press = null
			if _dragged:
				# let the button that is released over ignore this release, then forget the drag
				(func(): _dragged = false).call_deferred()
	elif event is InputEventMouseMotion and _press != null:
		var moved: float = event.position.x - _press.x
		if not _dragged and absf(moved) > DRAG_START:
			_dragged = true
			_goal = -1.0
		if _dragged:
			_set_scroll(_press_scroll - moved)


# ---------------------------------------------------------------- pictures

## The map itself: sea, the land of each region, the route between the pins,
## region names. Drawn once.
class Board extends Control:
	var data: Dictionary = {}

	func _draw() -> void:
		var sz := World.MAP_SIZE
		draw_rect(Rect2(Vector2.ZERO, sz), Color("0e2442"))
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for k in 140:   # little waves
			var p := Vector2(rng.randf() * sz.x, rng.randf() * sz.y)
			draw_arc(p, 7.0, PI * 1.15, PI * 1.85, 5, Color(0.5, 0.75, 1.0, 0.18), 2.0)
		# land: a dark coast first, then each region's colour, as overlapping blobs
		var blobs := []
		for reg in World.REGIONS:
			var col := Color(reg.land)
			if reg.stages.is_empty():
				col = col.darkened(0.45)
			for p in _blob_points(reg.pins):
				blobs.append([p, col, reg.look])
		blobs.append([World.SECRET_PIN, Color("6a6478"), "city"])
		blobs.append([World.TEMPLE_RIFT, Color("2f8a45"), "jungle"])
		blobs.append([World.EVO_PIN, Color("4a2420"), "chamber"])
		for b in blobs:
			if b[2] in ["sky", "trench"]:
				continue
			draw_circle(b[0], 84.0, Color("e8d8a0").darkened(0.2) if b[2] != "hollow" else Color("1a0a2a"))
		for b in blobs:
			match b[2]:
				"sky":
					for k in 5:   # clouds instead of land
						draw_circle(b[0] + Vector2(-50 + k * 25, sin(k * 1.7) * 14.0), 42.0 - absf(k - 2) * 6.0, b[1])
				"trench":
					draw_circle(b[0], 70.0, b[1])
				_:
					draw_circle(b[0], 76.0, b[1])
		_details(rng)
		# the route: gold up to the last stage cleared, dashed white after it
		var route: Array = []
		for reg in World.REGIONS:
			for n in (reg.stages.size() if not reg.stages.is_empty() else reg.get("soon", 0)):
				route.append([reg.pins[n], reg.stages[n] if n < reg.stages.size() else -1])
		var cleared: Array = data.get("stages_cleared", [])
		for k in route.size() - 1:
			var a: Vector2 = route[k][0]
			var b: Vector2 = route[k + 1][0]
			var done: bool = route[k + 1][1] >= 0 and route[k + 1][1] in cleared
			if done:
				draw_line(a, b, Color(0, 0, 0, 0.5), 9.0)
				draw_line(a, b, Color("ffd34a"), 5.0)
			else:
				draw_dashed_line(a, b, Color(1, 1, 1, 0.55) if route[k + 1][1] >= 0 else Color("b04ae0", 0.6), 4.0, 12.0)
		# region names and the acts
		var font := ThemeDB.fallback_font
		for reg in World.REGIONS:
			_text(font, reg.label, reg.name, 20, Color.WHITE if not reg.stages.is_empty() else Color(0.75, 0.65, 0.9))
		_text(font, Vector2(20, 34), World.ACT_NAMES[1], 24, Color("ffd34a"))
		_text(font, Vector2(1100, 34), World.ACT_NAMES[2], 24, Color("d090ff"))
		_text(font, Vector2(1860, 34), World.ACT_NAMES[3], 24, Color("d090ff"))
		_text(font, World.SECRET_PIN + Vector2(-44, -40), "SECRET", 16, Color("ffd34a"))
		# the Evolution Chamber, reached from the first rift (where Dreadferno came from)
		var evo := World.evo_state(data)
		draw_dashed_line(World.TEMPLE_RIFT, World.EVO_PIN, Color("ff7a1a", 0.75 if evo != "locked" else 0.3), 4.0, 10.0)
		_text(font, World.EVO_PIN + Vector2(-78, -42), "EVOLUTION CHAMBER", 15, Color("ff9a3a") if evo != "locked" else Color(0.8, 0.7, 0.65))

	func _text(font: Font, at: Vector2, s: String, fsize: int, col: Color) -> void:
		draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 6, Color(0, 0, 0, 0.85))
		draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)

	## The pins and the points between them, so a region's land joins up.
	func _blob_points(pins: Array) -> Array:
		var out: Array = []
		for k in pins.size():
			out.append(pins[k])
			if k > 0:
				out.append((pins[k] + pins[k - 1]) * 0.5)
		return out

	## Little pictures on the land: towers, trees, dunes, snow peaks, volcanoes.
	func _details(rng: RandomNumberGenerator) -> void:
		for reg in World.REGIONS:
			var dim: float = 0.45 if reg.stages.is_empty() else 0.0
			for p in _blob_points(reg.pins):
				for k in 3:
					var q: Vector2 = p + Vector2(rng.randf_range(-60, 60), rng.randf_range(-50, 50))
					match reg.look:
						"city":
							var h := rng.randf_range(14, 34)
							draw_rect(Rect2(q - Vector2(5, h), Vector2(10, h)), Color("4a4458").darkened(dim))
							draw_rect(Rect2(q - Vector2(3, h - 4), Vector2(2, 2)), Color("ffe080"))
						"farm":
							draw_circle(q, 7.0, Color("3f8a35").darkened(dim))
						"desert":
							draw_arc(q, 12.0, PI * 1.1, PI * 1.9, 6, Color("b06a35").darkened(dim), 3.0)
						"jungle":
							draw_circle(q, 9.0, Color("1a5a2a").darkened(dim))
							draw_circle(q + Vector2(-3, -3), 4.0, Color("3fa050").darkened(dim))
						"ice":
							draw_colored_polygon(PackedVector2Array([q + Vector2(-12, 6), q + Vector2(0, -16), q + Vector2(12, 6)]), Color("90a8b8").darkened(dim))
						"volcano":
							if k == 0:
								draw_colored_polygon(PackedVector2Array([q + Vector2(-22, 10), q + Vector2(-6, -20), q + Vector2(6, -20), q + Vector2(22, 10)]), Color("3a2420"))
								draw_circle(q + Vector2(0, -20), 5.0, Color("c04020"))
						"hollow":
							draw_circle(q, 5.0, Color("7040a0"))


## A rift: a slowly turning swirl.
class Swirl extends Control:
	var radius := 14.0
	var col := Color("b04ae0")

	func at(p: Vector2, r: float, c: Color) -> Control:
		position = p
		radius = r
		col = c
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() * 0.002
		draw_circle(Vector2.ZERO, radius * 1.3, Color(col, 0.25))
		for k in 3:
			var a := t + k * TAU / 3.0
			draw_arc(Vector2.ZERO, radius * (0.4 + k * 0.25), a, a + PI * 1.2, 10, col.lightened(0.3 * k), 3.0)
		draw_circle(Vector2.ZERO, radius * 0.25, Color("1a0a2a"))


## The pulsing ring round the picked pin.
class Ring extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		if visible:
			queue_redraw()

	func _draw() -> void:
		var r := 40.0 + sin(Time.get_ticks_msec() * 0.008) * 4.0
		draw_arc(Vector2.ZERO, r + 2.0, 0.0, TAU, 32, Color(0, 0, 0, 0.6), 7.0)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color("ffe066"), 4.0)
