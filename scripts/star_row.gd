extends Control
## A row of 3 stars (drawn, so they look the same on every device): gold for an
## earned star, dark for one still to get. `fresh` stars (just earned) get a white rim.

var mask := 0          # bit 1 = star 1, 2 = star 2, 4 = star 3
var fresh := 0         # stars earned this run
var star_size := 24.0  # radius of one star


func setup(stars: int, radius: float, new_stars: int = 0) -> Control:
	mask = stars
	fresh = new_stars
	star_size = radius
	custom_minimum_size = Vector2(radius * 6.6, radius * 2.1)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self


func _draw() -> void:
	var gap := star_size * 2.2
	var start := Vector2(size.x * 0.5 - gap, size.y * 0.5 + star_size * 0.08)
	for i in 3:
		var on := (mask >> i) & 1 == 1
		var pts := _star(start + Vector2(gap * i, 0.0), star_size)
		draw_colored_polygon(pts, Color("ffd34a") if on else Color(0.18, 0.18, 0.26))
		var rim := Color.WHITE if (fresh >> i) & 1 == 1 else (Color("a0701a") if on else Color(0.42, 0.42, 0.55))
		pts.append(pts[0])
		draw_polyline(pts, rim, maxf(2.0, star_size * 0.1), true)


static func _star(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI * 0.5 + k * PI / 5.0
		var rad := r if k % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	return pts
