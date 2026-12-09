extends Node2D
## A quick star where a punch or a shot lands. Lasts a blink.
## Shots tint it with their own colour (blue for blasters, purple for plasma...)
## and big hits add a ring that bursts outwards.

var lift := 100.0       # how high above the ground the hit landed
var big := false
var color := Color(1.0, 0.9, 0.35)
var ring := false       # a shock ring around the star (heavy hits)
var grow := 1.0         # size multiplier
var age := 0.0
var spin := 0.0

const DURATION := 0.12


func _ready() -> void:
	z_index = 45
	spin = randf() * TAU
	add_to_group("impacts")


func _process(delta: float) -> void:
	age += delta
	if age >= DURATION * (1.6 if ring else 1.0):
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := minf(age / DURATION, 1.0)
	var r := (46.0 if big else 30.0) * (0.6 + t * 0.6) * grow
	var c := Vector2(0.0, -lift)
	if t < 1.0:
		var pts := PackedVector2Array()
		var points := 8
		for i in points * 2:
			var a := spin + TAU * float(i) / float(points * 2)
			var rr := r if i % 2 == 0 else r * 0.38
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
		draw_colored_polygon(pts, Color(color.r, color.g, color.b, 1.0 - t))
		draw_circle(c, r * 0.35, Color(1.0, 1.0, 1.0, 1.0 - t))
	if ring:
		var rt := age / (DURATION * 1.6)
		draw_arc(c, r * 0.8 + rt * 60.0 * grow, 0.0, TAU, 20, Color(color.r, color.g, color.b, 1.0 - rt), 6.0 * (1.0 - rt) + 1.0)
