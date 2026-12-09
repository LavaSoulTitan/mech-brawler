extends Node2D
## The fireball from an explosive barrel (just the picture: main.gd does the damage).
## A white flash, a shock ring along the ground, a rolling fireball, then dark smoke.

const Cfg = preload("res://scripts/config.gd")

const DURATION := 0.9

var radius := 150.0
var age := 0.0
var puffs: Array = []      # [offset, size, rise speed] for each smoke and fire blob


func _ready() -> void:
	z_index = 40
	for i in 9:
		puffs.append([Vector2(randf_range(-0.5, 0.5), randf_range(-0.35, 0.1)) * radius,
			randf_range(0.25, 0.42) * radius, randf_range(60.0, 140.0)])


func _process(delta: float) -> void:
	age += delta
	if age >= DURATION:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := age / DURATION
	var grow := 1.0 - pow(1.0 - minf(t * 1.6, 1.0), 3.0)   # fast at first, then slows
	var fade := 1.0 - t

	# scorch mark and shock ring on the ground
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, radius * 0.8, radius * 0.22), Color(0.08, 0.04, 0.0, 0.45 * fade))
	if t < 0.4:
		var ring := t / 0.4
		var pts := Cfg.ellipse_points(Vector2.ZERO, radius * 1.3 * ring, radius * 0.35 * ring, 28)
		pts.append(pts[0])
		draw_polyline(pts, Color(1.0, 0.9, 0.6, 1.0 - ring), 6.0 * (1.0 - ring) + 1.0)

	# blobs: fire early, turning to smoke as they rise
	for puff in puffs:
		var off: Vector2 = puff[0]
		var size: float = puff[1]
		var rise: float = puff[2]
		var c := Vector2(off.x * grow, -55.0 + off.y - rise * age)
		var r := size * (0.6 + grow * 0.6)
		var fire := clampf(1.0 - t * 2.2, 0.0, 1.0)
		var smoke := Color(0.22, 0.2, 0.24, 0.75 * fade)
		var flame := Color(1.0, 0.5, 0.12, 0.95)
		draw_circle(c, r, smoke.lerp(flame, fire))
		if fire > 0.0:
			draw_circle(c, r * 0.55, Color(1.0, 0.9, 0.45, fire))

	# the first instant: a bright flash
	if t < 0.1:
		draw_circle(Vector2(0.0, -60.0), radius * 1.1, Color(1.0, 1.0, 0.9, 0.7 * (1.0 - t / 0.1)))
