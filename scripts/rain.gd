extends Node2D
## Rain for a stormy night stage: streaks falling past the camera and little
## splashes on the street. One node draws it all each frame (two batches), and it
## follows the camera, so it costs about the same however long the stage is.
## snow = true (theme "snow", Frostbite Harbour): slow, drifting flakes instead.
## ash = true as well (theme "ash", Ember Isles): grey volcanic ash drifting down, with
## a few glowing orange embers among it.
## storm = true (theme "storm", Stormreach Skyport): now and then a flash of lightning
## lights up the whole screen, with a crack of thunder.
## bubbles = true (theme "bubbles", the Abyssal Trench): bubbles rising instead (with snow
## = true for the slow drifting movement).
## spores = true (theme "spores", the Hollow Deep): with ash = true, glowing purple spores
## and green sparks drifting instead of grey ash.

const DROPS := 160
const SPLASHES := 24
const AREA := Vector2(1500.0, 900.0)     # covers the view (taller tablets too)
const FALL := Vector2(-160.0, 1500.0)    # wind from the right
const SNOW_FALL := Vector2(-50.0, 120.0)
const STREAK := 0.022                    # how long a streak looks (seconds of fall)

var camera: Camera2D
var snow := false
var ash := false
var storm := false
var bubbles := false
var spores := false
const BUBBLE_RISE := Vector2(10.0, -110.0)
var flash := 0.0
var flash_wait := 3.0
var _embers := PackedVector2Array()
var drops := PackedVector2Array()
var splashes: Array = []                 # [position, age]
var _lines := PackedVector2Array()
var _t := 0.0


func _ready() -> void:
	z_index = 55
	for i in DROPS:
		drops.append(Vector2(randf() * AREA.x, randf() * AREA.y))
	for i in SPLASHES:
		splashes.append([Vector2(randf_range(0.0, AREA.x), randf_range(420.0, 820.0)), randf()])
	_lines.resize(DROPS * 2)


func _process(delta: float) -> void:
	_t += delta
	if storm:
		flash = maxf(flash - delta, 0.0)
		flash_wait -= delta
		if flash_wait <= 0.0:
			flash_wait = randf_range(5.0, 10.0)
			flash = 0.22
			Audio.play("lightning", randf_range(0.5, 0.7), -8.0)
	var fall := BUBBLE_RISE if bubbles else (SNOW_FALL if snow else FALL)
	for i in DROPS:
		var d := drops[i] + fall * delta * (0.6 + 0.8 * float(i % 5) / 4.0 if snow else randf_range(0.85, 1.15))
		if snow:
			d.x += sin(_t * 1.3 + i) * 20.0 * delta   # flakes sway as they drift down
		if d.y > AREA.y:
			d = Vector2(randf() * AREA.x, d.y - AREA.y)
		elif d.y < 0.0:
			d = Vector2(randf() * AREA.x, d.y + AREA.y)
		if d.x > AREA.x:
			d.x -= AREA.x
		if d.x < 0.0:
			d.x += AREA.x
		drops[i] = d
	if not snow:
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
	if flash > 0.0:   # lightning: the whole sky flashes (twice, quickly)
		var a := 0.35 if (flash > 0.15 or flash < 0.07) else 0.1
		draw_rect(Rect2(origin, AREA), Color(0.9, 0.95, 1.0, a))
	if snow:
		for i in DROPS:
			var p := origin + drops[i]
			_lines[i * 2] = p
			_lines[i * 2 + 1] = p + Vector2(0.0, 2.0 + float(i % 3))
		if bubbles:
			for i in range(0, DROPS, 2):   # half of them as little rings, the rest as specks
				draw_arc(_lines[i * 2], 2.0 + float(i % 3), 0.0, TAU, 6, Color(0.75, 0.95, 1.0, 0.5), 1.5)
			draw_multiline(_lines, Color(0.8, 0.95, 1.0, 0.35), 2.0)
			return
		if not ash:
			draw_multiline(_lines, Color(1.0, 1.0, 1.0, 0.85), 3.0)
			return
		# ash: most flakes grey, every 6th a glowing ember
		_embers.resize(0)
		for i in range(0, DROPS, 6):
			_embers.append(_lines[i * 2])
			_embers.append(_lines[i * 2 + 1] + Vector2(1.0, 0.0))
		draw_multiline(_lines, Color(0.78, 0.45, 1.0, 0.7) if spores else Color(0.55, 0.52, 0.5, 0.7), 3.0)
		draw_multiline(_embers, Color(0.5, 1.0, 0.6, 0.95) if spores else Color(1.0, 0.6, 0.2, 0.95), 3.0)
		return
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
