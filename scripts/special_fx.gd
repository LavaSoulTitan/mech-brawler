extends Node2D
## Short-lived pictures for special abilities (and the boss's quake):
##   wave  - a shockwave rolling along the lane in front
##   ring  - a ring spreading out along the ground
##   trail - speed streaks for a dash
##   bolt  - a lightning bolt from `from` to `to`
## The damage itself is done by whoever made the effect.

const LIFE := 0.45

var kind := "ring"
var color := Color.WHITE
var reach := 300.0
var dir := 1.0
var from := Vector2.ZERO
var to := Vector2.ZERO
var age := 0.0


func _ready() -> void:
	if kind == "bolt":
		position = Vector2(0.0, maxf(from.y, to.y) + 200.0)   # draw in front for y-sorting
		from -= position
		to -= position


func _process(delta: float) -> void:
	age += delta
	if age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := age / LIFE
	var a := 1.0 - t
	match kind:
		"wave":
			var x := reach * minf(t * 1.6, 1.0)
			for i in 4:
				var px := (x - i * 30.0) * dir
				var h := 70.0 - i * 12.0
				draw_rect(Rect2(Vector2(minf(px, px + dir * 20.0), -h - 10.0), Vector2(20.0, h)), Color(color.r, color.g, color.b, a * (1.0 - i * 0.2)))
			draw_line(Vector2.ZERO, Vector2(x * dir, 0.0), Color(color.r, color.g, color.b, a * 0.6), 6.0)
		"ring":
			var r := reach * minf(t * 1.4, 1.0)
			var pts := PackedVector2Array()
			for i in 33:
				var ang := TAU * i / 32.0
				pts.append(Vector2(cos(ang) * r, sin(ang) * r * 0.3))
			draw_polyline(pts, Color(color.r, color.g, color.b, a), 8.0 * a + 2.0)
			draw_polyline(pts, Color(1.0, 1.0, 1.0, a * 0.7), 2.0)
		"trail":
			for i in 6:
				var y := -30.0 - i * 18.0
				draw_line(Vector2(-dir * 40.0, y), Vector2(-dir * (120.0 + i * 20.0), y), Color(color.r, color.g, color.b, a * 0.8), 4.0)
		"bolt":
			var pts := PackedVector2Array()
			var n := 8
			for i in n + 1:
				var p := from.lerp(to, float(i) / n)
				if i > 0 and i < n:
					p += Vector2(randf_range(-18.0, 18.0), randf_range(-18.0, 18.0))
				pts.append(p)
			draw_polyline(pts, Color(color.r, color.g, color.b, a * 0.6), 10.0)
			draw_polyline(pts, Color(1.0, 1.0, 1.0, a), 3.0)
