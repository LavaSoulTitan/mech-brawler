extends Control
## On-screen controls: a floating joystick (touch the left half of the screen)
## and buttons on the right. A mouse click works as a single finger on PC.
## FIRE is held down to keep shooting (fire_held), and is also the right-hand aim stick:
## drag your thumb from its middle to aim (aim_vector), even straight up. The others are taps.
## SWAP shows which gun is out (GUN 1 / GUN 2).
## SPECIAL shows a ring that fills up as the special recharges.

signal jump_pressed
signal attack_pressed
signal special_pressed
signal swap_pressed
signal pause_pressed

const Mechs = preload("res://scripts/mechs.gd")
const MOUSE_INDEX := 1000
const STICK_RADIUS := 90.0
const DEADZONE := 0.15
const AIM_RADIUS := 80.0        # drag this far from the middle of FIRE to aim fully
const BUTTONS := ["attack", "jump", "fire", "special", "swap", "pause"]

var move_vector := Vector2.ZERO
var fire_held := false
var aim_vector := Vector2.ZERO  # FIRE is also an aim stick: drag from its middle to aim (screen direction)
var always_show := false        # co-op on the tablet: player 2 has the controller, player 1 still needs these
var player = null              # set by main.gd (for the special's ring and the swap button)

var _stick_index := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _button_finger := {"attack": -1, "jump": -1, "fire": -1, "special": -1, "swap": -1, "pause": -1}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		_press(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif event.device == InputEvent.DEVICE_ID_EMULATION:
		return   # a mouse event made from a touch (for menu buttons): already handled above
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_press(MOUSE_INDEX, event.position, event.pressed)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_drag(MOUSE_INDEX, event.position)


## Is this button being held down right now? (Voltwing glides while JUMP is held.)
func is_held(button: String) -> bool:
	return visible and _button_finger.get(button, -1) != -1


func _button_center(button: String) -> Vector2:
	var s := get_viewport_rect().size
	match button:
		"attack":
			return Vector2(s.x - 150.0, s.y - 190.0)
		"fire":
			return Vector2(s.x - 300.0, s.y - 310.0)
		"special":
			return Vector2(s.x - 130.0, s.y - 370.0)
		"swap":
			return Vector2(s.x - 470.0, s.y - 80.0)
		"pause":
			return Vector2(s.x - 44.0, 40.0)
	return Vector2(s.x - 320.0, s.y - 120.0)


func _button_radius(button: String) -> float:
	match button:
		"attack":
			return 82.0
		"special":
			return 60.0
		"swap":
			return 44.0
		"pause":
			return 30.0
	return 66.0


func _button_shown(button: String) -> bool:
	if button == "swap":
		return player != null and player.slots[1] != ""
	return true


func _press(index: int, pos: Vector2, pressed: bool) -> void:
	if pressed:
		for b in BUTTONS:
			if _button_shown(b) and pos.distance_to(_button_center(b)) <= _button_radius(b) * 1.2:
				_button_finger[b] = index
				match b:
					"attack":
						attack_pressed.emit()
					"jump":
						jump_pressed.emit()
					"fire":
						fire_held = true
						aim_vector = Vector2.ZERO
					"special":
						special_pressed.emit()
					"swap":
						swap_pressed.emit()
					"pause":
						_button_finger[b] = -1
						pause_pressed.emit()
				return
		if pos.x < get_viewport_rect().size.x * 0.5 and _stick_index == -1:
			_stick_index = index
			_stick_origin = pos
			_stick_pos = pos
			move_vector = Vector2.ZERO
	else:
		if index == _stick_index:
			_stick_index = -1
			move_vector = Vector2.ZERO
		for b in _button_finger:
			if _button_finger[b] == index:
				_button_finger[b] = -1
				if b == "fire":
					fire_held = false
					aim_vector = Vector2.ZERO


func _drag(index: int, pos: Vector2) -> void:
	if index == _button_finger["fire"]:
		var v := (pos - _button_center("fire")) / AIM_RADIUS
		aim_vector = Vector2.ZERO if v.length() < 0.3 else v.limit_length(1.0)
		return
	if index != _stick_index:
		return
	var offset := pos - _stick_origin
	var dist := offset.length()
	if dist > STICK_RADIUS:
		# the stick follows your thumb if you drag past its edge
		_stick_origin += offset.normalized() * (dist - STICK_RADIUS)
		offset = pos - _stick_origin
	_stick_pos = pos
	var v := offset / STICK_RADIUS
	move_vector = Vector2.ZERO if v.length() < DEADZONE else v.limit_length(1.0)


func _draw() -> void:
	if Pad.using_pad and not always_show:
		return   # playing with a controller: hide the touch buttons (a tap brings them back)
	var s := get_viewport_rect().size
	var active := _stick_index != -1
	var origin := _stick_origin if active else Vector2(190.0, s.y - 170.0)
	var knob_pos := _stick_pos if active else origin
	var alpha := 0.55 if active else 0.25
	draw_circle(origin, STICK_RADIUS, Color(1.0, 1.0, 1.0, alpha * 0.4))
	draw_arc(origin, STICK_RADIUS, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, alpha), 3.0)
	draw_circle(origin + (knob_pos - origin).limit_length(STICK_RADIUS), 38.0, Color(1.0, 1.0, 1.0, alpha + 0.15))

	var font := ThemeDB.fallback_font
	var colors := {"attack": Color(1.0, 0.45, 0.2), "jump": Color(0.3, 0.7, 1.0), "fire": Color(1.0, 0.85, 0.2),
		"special": Color(0.45, 0.4, 1.0), "swap": Color(0.6, 0.6, 0.65), "pause": Color(0.3, 0.3, 0.35)}
	var labels := {"attack": "HIT", "jump": "JUMP", "fire": "FIRE", "special": "SPECIAL", "swap": "SWAP", "pause": "II"}
	for b in BUTTONS:
		if not _button_shown(b):
			continue
		var c := _button_center(b)
		var r := _button_radius(b)
		var down: bool = _button_finger[b] != -1
		var fill: Color = colors[b]
		var ready := true
		if b == "special" and player != null:
			ready = player.special_ready()
		fill.a = (0.55 if down else 0.3) * (1.0 if ready else 0.5)
		draw_circle(c, r, fill)
		draw_arc(c, r, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.6 if ready else 0.25), 3.0)
		if b == "special" and player != null:
			# the ring fills with energy; it glows when the special is ready
			var frac: float = player.special_meter()
			draw_arc(c, r + 7.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 48, Color(0.55, 0.75, 1.0, 0.95), 7.0)
			if ready:
				draw_circle(c, r + 14.0 + 3.0 * sin(Time.get_ticks_msec() * 0.01), Color(0.55, 0.75, 1.0, 0.15))
		if b == "fire":
			# FIRE is an aim stick too: a faint ring shows how far to drag, a knob shows the aim
			draw_arc(c, AIM_RADIUS + r * 0.3, 0.0, TAU, 48, Color(1.0, 0.85, 0.2, 0.25 if down else 0.12), 2.0)
			if down and aim_vector != Vector2.ZERO:
				draw_circle(c + aim_vector * AIM_RADIUS, 26.0, Color(1.0, 0.9, 0.4, 0.6))
		var label: String = labels[b]
		if b == "swap" and player != null:
			label = "GUN %d" % (player.active_slot + 1)
		var fs := 26 if r >= 60.0 else 20
		if b == "special":
			fs = 20
		var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, c + Vector2(-tw * 0.5, fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 1.0, 1.0, 0.9 if ready else 0.5))
