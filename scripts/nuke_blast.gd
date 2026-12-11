extends Node2D
## The Nuclear Cannon's blast (just the picture: main.nuke does the damage).
## A blinding green-white flash, a shock ring racing along the ground, a glowing green
## fireball, then a little mushroom cloud that rises and fades. Kid friendly: glow,
## smoke and sparkles. About 30 shapes a frame for under 2 seconds (fine on the tablet).

const Cfg = preload("res://scripts/config.gd")

const DURATION := 1.7

var radius := 280.0
var age := 0.0
var puffs: Array = []      # the cap of the mushroom: [offset, size]
var sparks: Array = []     # glowing bits flung out: [direction, speed]


func _ready() -> void:
	z_index = 45
	for i in 10:
		var a := TAU * i / 10.0
		puffs.append([Vector2(cos(a) * 0.55, sin(a) * 0.28) * radius * 0.5, randf_range(0.18, 0.26) * radius])
	for i in 12:
		sparks.append([Vector2.from_angle(randf_range(-PI, 0.0)), randf_range(300.0, 620.0)])


func _process(delta: float) -> void:
	age += delta
	if age >= DURATION:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := age / DURATION
	var grow := 1.0 - pow(1.0 - minf(t * 2.2, 1.0), 3.0)   # fast at first, then slows
	var fade := 1.0 - t
	var green := Color("7dff6a")
	var hot := Color("f4ffb0")

	# a scorched, glowing crater on the ground
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, radius * 0.9, radius * 0.24), Color(0.05, 0.08, 0.02, 0.5 * fade))
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, radius * 0.5 * grow, radius * 0.12 * grow),
		Color(0.5, 1.0, 0.3, 0.45 * fade))

	# two shock rings racing out along the ground
	for k in 2:
		var ring := clampf((t - k * 0.08) / 0.45, 0.0, 1.0)
		if ring > 0.0 and ring < 1.0:
			var pts := Cfg.ellipse_points(Vector2.ZERO, radius * 1.5 * ring, radius * 0.4 * ring, 32)
			pts.append(pts[0])
			draw_polyline(pts, Color(0.85, 1.0, 0.7, 1.0 - ring), 9.0 * (1.0 - ring) + 1.5)

	# the stem of the mushroom cloud
	var top := -60.0 - 260.0 * grow - 60.0 * t
	var fire := clampf(1.0 - t * 1.8, 0.0, 1.0)
	var smoke := Color(0.3, 0.36, 0.28, 0.8 * fade)
	var stem_w := radius * 0.16
	draw_colored_polygon(PackedVector2Array([Vector2(-stem_w * 1.6, -10.0), Vector2(-stem_w * 0.7, top + 30.0),
		Vector2(stem_w * 0.7, top + 30.0), Vector2(stem_w * 1.6, -10.0)]), smoke.lerp(Color(0.6, 1.0, 0.3, 0.9), fire))
	draw_colored_polygon(PackedVector2Array([Vector2(-stem_w * 0.6, -10.0), Vector2(-stem_w * 0.25, top + 30.0),
		Vector2(stem_w * 0.25, top + 30.0), Vector2(stem_w * 0.6, -10.0)]), Color(hot.r, hot.g, hot.b, 0.8 * fire))

	# the cap: a ring of puffs round a glowing core, green fire turning to smoke
	var cap := Vector2(0.0, top)
	var spread := 0.6 + grow * 0.7
	for puff in puffs:
		var off: Vector2 = puff[0]
		var r: float = puff[1] * (0.6 + grow * 0.6)
		draw_circle(cap + off * spread, r, smoke.lerp(Color(0.45, 0.95, 0.25, 0.95), fire))
	draw_circle(cap, radius * 0.24 * (0.6 + grow * 0.6), Color(0.6, 1.0, 0.35, 0.9 * maxf(fire, 0.25 * fade)))
	draw_circle(cap, radius * 0.12 * (0.6 + grow * 0.6), Color(hot.r, hot.g, hot.b, fire))
	# a red rim on the core, like the glowing heart of the gun
	draw_arc(cap, radius * 0.25 * (0.6 + grow * 0.6), 0.0, TAU, 20, Color(1.0, 0.25, 0.15, 0.7 * fire), 4.0)

	# glowing bits flung out
	for s in sparks:
		var d: Vector2 = s[0]
		var p: Vector2 = d * s[1] * age + Vector2(0.0, -40.0 + 500.0 * age * age)
		draw_circle(p, 5.0 * fade + 1.0, Color(green.r, green.g, green.b, fade))

	# the first instant: a blinding flash
	if t < 0.12:
		var f := 1.0 - t / 0.12
		draw_circle(Vector2(0.0, -80.0), radius * 1.5, Color(0.85, 1.0, 0.8, 0.75 * f))
		draw_circle(Vector2(0.0, -80.0), radius * 0.7, Color(1.0, 1.0, 1.0, f))
