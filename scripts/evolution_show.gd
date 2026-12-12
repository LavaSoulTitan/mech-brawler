extends Control
## The EVOLUTION: the end of Dreadferno's Evolution Quest, in the Riftborn Evolution
## Chamber (main._show_trial_clear). Drawn in code over the stage:
##   1. the chamber goes dark and a pillar of rift fire rises behind Dreadferno
##   2. CHARGE (CHARGE_TIME): it shakes, glows hotter and hotter, embers pour upwards,
##      rings of fire pulse out from it
##   3. a white FLASH, and DREADBLAZE stands there, roaring (jaws open), in a storm of flame
##   4. its name; a tap (or A) after that ends the show (or it ends by itself)
## A tap during the charge skips to the flash. Emits `finished` at the end.

signal finished

const Sprites = preload("res://scripts/sprites.gd")

const FADE_IN := 0.6
const CHARGE_TIME := 3.4
const FLASH_TIME := 0.9
const ROAR_TIME := 1.4
const END_TIME := 9.0           # it finishes by itself this long after the start
const FROM_SHEET := "mech_dreadferno"
const TO_SHEET := "mech_dreadblaze"
const ZOOM := 0.95              # sprite zoom (1 sprite pixel = 2 units before this)

var t := 0.0
var embers: Array = []          # [position, velocity, life, size]
var boomed := false             # the flash has happened
var ended := false
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	rng.seed = 77
	Audio.play("boss_angry", 0.8)


func _process(delta: float) -> void:
	t += delta
	var charge_end := FADE_IN + CHARGE_TIME
	if not boomed and t >= charge_end:
		_boom()
	# embers: slow at first, a torrent near the end of the charge, a burst at the flash
	var rate := 0.0
	if t > FADE_IN and not boomed:
		rate = lerpf(10.0, 70.0, clampf((t - FADE_IN) / CHARGE_TIME, 0.0, 1.0))
	elif boomed:
		rate = 30.0
	var n := int(rate * delta + rng.randf())
	for i in n:
		_ember(false)
	for e in embers:
		e[0] += e[1] * delta
		e[1].y -= 120.0 * delta
		e[2] -= delta
	embers = embers.filter(func(e): return e[2] > 0.0)
	if t >= END_TIME:
		_end()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		_tap()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A:
		_tap()
		get_viewport().set_input_as_handled()


func _tap() -> void:
	if not boomed and t > FADE_IN:
		t = FADE_IN + CHARGE_TIME     # skip the charge
	elif boomed and t > FADE_IN + CHARGE_TIME + FLASH_TIME + 0.6:
		_end()


func _end() -> void:
	if ended:
		return
	ended = true
	finished.emit()


func _boom() -> void:
	boomed = true
	t = maxf(t, FADE_IN + CHARGE_TIME)
	for i in 70:
		_ember(true)
	Audio.play("explosion", 0.7)
	Audio.play("inferno", 0.8, 4.0)
	Audio.play("level_up")
	Audio.play("boss_angry", 0.65, 2.0)


## Where the creature's feet are on screen.
func _feet() -> Vector2:
	return Vector2(size.x * 0.5 - 30.0, size.y * 0.88)


func _ember(burst: bool) -> void:
	var f := _feet()
	var p := f + Vector2(rng.randf_range(-220.0, 220.0), rng.randf_range(-260.0, 0.0))
	var v := Vector2(rng.randf_range(-40.0, 40.0), rng.randf_range(-260.0, -90.0))
	if burst:
		var a := rng.randf() * TAU
		p = f + Vector2(0.0, -150.0)
		v = Vector2(cos(a), sin(a)) * rng.randf_range(250.0, 900.0)
	embers.append([p, v, rng.randf_range(0.6, 1.6), rng.randf_range(2.0, 6.0)])


func _draw() -> void:
	var dark := clampf(t / FADE_IN, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.0, 0.03, 0.88 * dark))
	var f := _feet()
	var charge := clampf((t - FADE_IN) / CHARGE_TIME, 0.0, 1.0)
	var after := t - (FADE_IN + CHARGE_TIME)    # time since the flash (< 0 before it)
	# the pillar of rift fire behind it, wider and brighter as it charges
	var heat := 1.0 if boomed else charge
	var pw := lerpf(60.0, 340.0, heat)
	for k in 4:
		var w: float = pw * [1.0, 0.7, 0.42, 0.18][k]
		var col: Color = [Color(0.5, 0.08, 0.35, 0.35), Color(0.9, 0.25, 0.1, 0.4), Color(1.0, 0.6, 0.15, 0.45),
			Color(1.0, 0.95, 0.7, 0.55)][k]
		col.a *= dark
		draw_rect(Rect2(Vector2(f.x - w * 0.5, 0.0), Vector2(w, f.y + 20.0)), col)
	# rings of fire pulsing out along the floor
	for k in 3:
		var ph := fmod(t * 0.8 + k / 3.0, 1.0)
		var r := lerpf(40.0, 520.0, ph)
		var a := (1.0 - ph) * (0.35 + 0.5 * heat) * dark
		_ring(f, r, Color(1.0, 0.5, 0.12, a), 5.0)
	# the creature: shaking and glowing as it charges, then the evolved form
	var shake := Vector2.ZERO
	if not boomed and charge > 0.0:
		shake = Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * charge * charge * 14.0
	if not boomed:
		var glow := 1.0 + charge * charge * 3.5
		draw_set_transform(f + shake, 0.0, Vector2(ZOOM, ZOOM))
		Sprites.draw(self, FROM_SHEET, "idle" if charge < 0.6 else "upper", int(t * 6.0), Color(glow, glow * 0.8, glow * 0.6))
	else:
		var roaring := after < ROAR_TIME
		draw_set_transform(f, 0.0, Vector2(ZOOM, ZOOM))
		Sprites.draw(self, TO_SHEET, "breath_up1" if roaring else "idle", int(t * (12.0 if roaring else 4.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# embers
	for e in embers:
		var life: float = e[2]
		var c := Color(1.0, 0.45 + 0.5 * minf(life, 1.0), 0.1, minf(life, 1.0))
		draw_circle(e[0], e[3], c)
	# the flash
	if boomed and after < FLASH_TIME:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.97, 0.85, 1.0 - after / FLASH_TIME))
	# the words
	var font := ThemeDB.fallback_font
	if not boomed and t > FADE_IN:
		_text(font, "DREADFERNO IS EVOLVING...", Vector2(size.x * 0.5, 90.0), 40, Color(1.0, 0.8, 0.4, 0.6 + 0.4 * sin(t * 8.0)))
	elif boomed and after > FLASH_TIME * 0.6:
		var a := clampf((after - FLASH_TIME * 0.6) / 0.5, 0.0, 1.0)
		_text(font, "DREADFERNO EVOLVED INTO", Vector2(size.x * 0.5, 80.0), 32, Color(1.0, 0.85, 0.5, a))
		_text(font, "DREADBLAZE!", Vector2(size.x * 0.5, 150.0), 64, Color(1.0, 0.55, 0.15, a))
		if after > FLASH_TIME + 0.6:
			_text(font, "TAP TO CONTINUE", Vector2(size.x * 0.5, size.y - 30.0), 22, Color(1, 1, 1, 0.5 + 0.5 * sin(t * 5.0)))


func _ring(c: Vector2, r: float, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * r, sin(a) * r * 0.25))
	draw_polyline(pts, col, w)


func _text(font: Font, s: String, centre: Vector2, fsize: int, col: Color) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	draw_string(font, centre + Vector2(-w * 0.5 + 3.0, 3.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0, 0, 0, col.a * 0.8))
	draw_string(font, centre + Vector2(-w * 0.5, 0.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)
