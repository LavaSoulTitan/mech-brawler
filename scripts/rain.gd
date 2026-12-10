extends Node2D
## Rain for a stormy night stage: streaks falling past the camera and little
## splashes on the street. One node draws it all each frame (two batches), and it
## follows the camera, so it costs about the same however long the stage is.

const DROPS := 160
const SPLASHES := 24
const AREA := Vector2(1500.0, 900.0)     # covers the view (taller tablets too)
const FALL := Vector2(-160.0, 1500.0)    # wind from the right
const STREAK := 0.022                    # how long a streak looks (seconds of fall)

var camera: Camera2D
var drops := PackedVector2Array()
var splashes: Array = []                 # [position, age]
var _lines := PackedVector2Array()


func _ready() -> void:
	z_index = 55
	for i in DROPS:
		drops.append(Vector2(randf() * AREA.x, randf() * AREA.y))
	for i in SPLASHES:
		splashes.append([Vector2(randf_range(0.0, AREA.x), randf_range(420.0, 820.0)), randf()])
	_lines.resize(DROPS * 2)


func _process(delta: float) -> void:
	for i in DROPS:
		var d := drops[i] + FALL * delta * randf_range(0.85, 1.15)
		if d.y > AREA.y:
			d = Vector2(randf() * AREA.x, d.y - AREA.y)
		if d.x < 0.0:
			d.x += AREA.x
		drops[i] = d
	for s in splashes:
		s[1] += delta * 3.0
		if s[1] >= 1.0:
			s[0] = Vector2(randf_range(0.0, AREA.x), randf_range(420.0, 820.0))
			s[1] = 0.0
	queue_redraw()


func _draw() -> void:
	if camera == null:
		return
	var origin := Vector2(camera.get_screen_center_position().x - AREA.x * 0.5, -100.0)
	for i in DROPS:
		var p := origin + drops[i]
		_lines[i * 2] = p
		_lines[i * 2 + 1] = p - FALL * STREAK
	draw_multiline(_lines, Color(0.7, 0.8, 1.0, 0.35), 2.0)
	for s in splashes:
		var t: float = s[1]
		var p: Vector2 = origin + Vector2(s[0].x, s[0].y + 100.0)
		var r := 4.0 + t * 10.0
		draw_arc(p, r, PI, TAU, 6, Color(0.75, 0.85, 1.0, 0.5 * (1.0 - t)), 2.0)
