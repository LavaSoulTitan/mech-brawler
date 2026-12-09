extends Node2D
## A quick white-and-yellow star where a punch lands. Lasts a blink.

var lift := 100.0       # how high above the ground the hit landed
var big := false
var age := 0.0
var spin := 0.0

const DURATION := 0.12


func _ready() -> void:
	z_index = 45
	spin = randf() * TAU


func _process(delta: float) -> void:
	age += delta
	if age >= DURATION:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := age / DURATION
	var r := (46.0 if big else 30.0) * (0.6 + t * 0.6)
	var c := Vector2(0.0, -lift)
	var pts := PackedVector2Array()
	var points := 8
	for i in points * 2:
		var a := spin + TAU * float(i) / float(points * 2)
		var rr := r if i % 2 == 0 else r * 0.38
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, Color(1.0, 0.9, 0.35, 1.0 - t))
	draw_circle(c, r * 0.35, Color(1.0, 1.0, 1.0, 1.0 - t))
