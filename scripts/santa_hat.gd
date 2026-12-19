extends RefCounted
## The PvP SANTA HATS option (user, 2026-12-19): a red Santa hat on every mech's head, drawn in code on top of the
## sprite. Sprites.head_top finds where the head is in the current frame, so the hat sits right on every mech
## (and moves with the walk bob). Drawn in the mech's own transform, so it flips and squashes with the body.

const RED := Color(0.80, 0.07, 0.10)
const RED_LIGHT := Color(0.95, 0.24, 0.22)
const RED_DARK := Color(0.50, 0.03, 0.08)
const FUR := Color(0.97, 0.96, 0.93)
const FUR_SHADE := Color(0.76, 0.76, 0.80)
const OUTLINE := Color(0.22, 0.02, 0.05)


## Draw the hat on the head found at `head` (Sprites.head_top), sized for a mech `tall` units high. `t` = seconds (the tip sways).
static func draw(ci: CanvasItem, head: Vector3, tall: float, t: float) -> void:
	if head == Vector3.ZERO:
		return
	var s := clampf(maxf(head.z * 0.55, tall * 0.2) / 50.0, 0.7, 2.6)   # 1.0 = a hat 50 units wide
	var base := Vector2(head.x - 2.0 * s, head.y + 7.0 * s)             # middle of the fur band, sunk onto the head
	var sway := sin(t * 3.0) * 3.0 * s
	var half := 25.0 * s
	# the cone: curved edges from the brim up to a tip that flops back behind the head and down
	var tip := base + Vector2(-33.0 * s + sway, -26.0 * s + absf(sway) * 0.3)
	var p_l := base + Vector2(-half + 2.0 * s, -3.0 * s)
	var p_r := base + Vector2(half - 2.0 * s, -3.0 * s)
	var p_m := base + Vector2(0.0, -3.0 * s)
	var front := _curve(p_r, base + Vector2(8.0 * s, -62.0 * s), tip)
	var back := _curve(p_l, base + Vector2(-34.0 * s, -8.0 * s), tip)
	var middle := _curve(p_m, base + Vector2(-10.0 * s, -40.0 * s), tip)
	var body := PackedVector2Array(front)
	var rb := back.duplicate()
	rb.reverse()
	body.append_array(rb)
	ci.draw_colored_polygon(body, RED)
	var shade := PackedVector2Array(back)
	var rm := middle.duplicate()
	rm.reverse()
	shade.append_array(rm)
	ci.draw_colored_polygon(shade, RED_DARK)
	var lit := _curve(p_r + Vector2(-5.0 * s, 0.0), base + Vector2(4.0 * s, -52.0 * s), tip + Vector2(2.0 * s, 1.0 * s))
	ci.draw_polyline(lit, RED_LIGHT, 3.0 * s)
	ci.draw_polyline(front, OUTLINE, 1.6 * s)
	ci.draw_polyline(back, OUTLINE, 1.6 * s)
	# the fur band
	var band := Rect2(base + Vector2(-half - 3.0 * s, -6.0 * s), Vector2((half + 3.0 * s) * 2.0, 12.0 * s))
	_pill(ci, band, OUTLINE, 1.6 * s)
	_pill(ci, band, FUR_SHADE, 0.0)
	_pill(ci, Rect2(band.position, Vector2(band.size.x, band.size.y * 0.62)), FUR, 0.0)
	for k in 5:     # fluffy bumps along the band
		var bx := band.position.x + band.size.x * (0.1 + 0.2 * k)
		ci.draw_circle(Vector2(bx, band.position.y + 2.5 * s), 2.2 * s, Color(1, 1, 1, 0.9))
		ci.draw_circle(Vector2(bx + 2.5 * s, band.position.y + 8.5 * s), 1.6 * s, Color(0.66, 0.66, 0.72, 0.8))
	# the bobble
	var br := 7.0 * s
	ci.draw_circle(tip + Vector2(-1.0 * s, 9.0 * s), br + 1.6 * s, OUTLINE)
	ci.draw_circle(tip + Vector2(-1.0 * s, 9.0 * s), br, FUR_SHADE)
	ci.draw_circle(tip + Vector2(-2.0 * s, 7.5 * s), br * 0.82, FUR)
	ci.draw_circle(tip + Vector2(-4.0 * s, 5.0 * s), br * 0.35, Color.WHITE)


## A rounded bar (a stadium) in a rect, grown by `grow` on all sides.
static func _pill(ci: CanvasItem, r: Rect2, col: Color, grow: float) -> void:
	var rr := r.grow(grow)
	var rad := rr.size.y * 0.5
	var pts := PackedVector2Array()
	for k in 9:
		var a := -PI * 0.5 + PI * k / 8.0
		pts.append(Vector2(rr.end.x - rad, rr.position.y + rad) + Vector2(cos(a), sin(a)) * rad)
	for k in 9:
		var a := PI * 0.5 + PI * k / 8.0
		pts.append(Vector2(rr.position.x + rad, rr.position.y + rad) + Vector2(cos(a), sin(a)) * rad)
	ci.draw_colored_polygon(pts, col)


## Points along a curve from a to b bent towards c (a quadratic Bezier with control point c).
static func _curve(a: Vector2, c: Vector2, b: Vector2) -> PackedVector2Array:
	var o := PackedVector2Array()
	for k in 11:
		var t := k / 10.0
		o.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	return o
