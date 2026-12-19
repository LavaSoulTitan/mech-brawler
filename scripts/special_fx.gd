extends Node2D
## Short-lived pictures for special abilities (and the boss's quake):
##   wave  - a shockwave rolling along the lane in front
##   ring  - a ring spreading out along the ground
##   trail - speed streaks for a dash
##   bolt  - a lightning bolt from `from` to `to`
##   thunder - the THUNDERSTRIKE's lightning from `from` to `to`: thick, forked, flickering, with a burst where it lands
##             (`width` scales it, `life` is how long it shows; a negative age waits before it starts)
##   firewave - Inferno's FIRE WAVE: a ring of flame tongues racing out in every direction
##              (a negative age waits that long before it starts)
## The damage itself is done by whoever made the effect.

const LIFE := 0.45

var kind := "ring"
var color := Color.WHITE
var reach := 300.0
var dir := 1.0
var from := Vector2.ZERO
var to := Vector2.ZERO
var age := 0.0
var life := LIFE         # how long it shows
var width := 1.0         # "thunder": how thick
var seed_ := 0           # "thunder": its own shape
var glow := Color(1.0, 0.62, 0.12)   # "thunder": the wide glow round the bolt (orange for the Thunderstrike gun)


func _ready() -> void:
	seed_ = randi() % 100000
	if kind == "bolt" or kind == "thunder":
		position = Vector2(0.0, maxf(from.y, to.y) + 200.0)   # draw in front for y-sorting
		from -= position
		to -= position


func _process(delta: float) -> void:
	age += delta
	if age >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if age < 0.0:
		return
	var t := age / life
	var a := 1.0 - t
	match kind:
		"thunder":
			_draw_thunder(t)
		"firewave":
			# flame tongues on an expanding ellipse (flat, because it runs along the street);
			# the tongues point outwards and up, and shrink as the wave burns out
			var r := reach * (1.0 - pow(1.0 - minf(t * 1.25, 1.0), 2.0))
			var n := 28
			var rx := 0.42     # the depth squash of the ring
			for i in n:
				var ang := TAU * (i + 0.5 * (i % 2)) / n
				var p := Vector2(cos(ang) * r, sin(ang) * r * rx)
				var h := (60.0 + 30.0 * sin(i * 2.3 + age * 40.0)) * a
				var w := 18.0 * (0.4 + a)
				var out := Vector2(cos(ang), 0.0) * h * 0.35
				var tip := p + out + Vector2(0.0, -h)
				draw_colored_polygon(PackedVector2Array([p + Vector2(-w, 0.0), tip, p + Vector2(w, 0.0)]),
					Color(color.r, color.g, color.b, a * 0.85))
				draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.45, 0.0), p + out * 0.5 + Vector2(0.0, -h * 0.55),
					p + Vector2(w * 0.45, 0.0)]), Color(1.0, 0.95, 0.6, a * 0.7))
			var pts := PackedVector2Array()
			for i in 33:
				var ang := TAU * i / 32.0
				pts.append(Vector2(cos(ang) * r, sin(ang) * r * rx))
			draw_polyline(pts, Color(color.r, color.g, color.b, a * 0.6), 10.0 * a + 2.0)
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


## The THUNDERSTRIKE's lightning: a thick jagged bolt (orange glow, yellow body, white core) that changes shape 30
## times a second, with forks splitting off it and a burst of sparks where it lands. It is at its fattest for the
## first third of its life, then thins away. Kept to a few dozen lines so a whole chain is cheap on the tablet.
func _draw_thunder(t: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ + int(age * 30.0) * 7919
	var fat := width * (1.0 if t < 0.33 else 1.0 - (t - 0.33) / 0.67)
	var a := clampf(1.3 - t, 0.0, 1.0)
	var span := to - from
	var length := span.length()
	if length < 1.0:
		return
	var along := span / length
	var across := Vector2(-along.y, along.x)
	var n := clampi(int(length / 38.0), 3, 36)
	var wobble := minf(20.0, length * 0.16) * width
	var pts := PackedVector2Array()
	for i in n + 1:
		var p := from + span * (float(i) / n)
		if i > 0 and i < n:
			p += across * rng.randf_range(-wobble, wobble) + along * rng.randf_range(-8.0, 8.0)
		pts.append(p)
	draw_polyline(pts, Color(glow.r, glow.g, glow.b, 0.32 * a), 30.0 * fat)
	draw_polyline(pts, Color(color.r, color.g, color.b, 0.9 * a), 13.0 * fat)
	draw_polyline(pts, Color(1.0, 1.0, 0.92, a), 5.0 * fat)
	# forks splitting off the bolt
	for f in clampi(int(length / 140.0) + 1, 1, 4):
		var at: Vector2 = pts[rng.randi_range(1, n - 1)]
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var reach_f := rng.randf_range(34.0, 80.0) * width
		var mid := at + along * reach_f * 0.5 + across * side * reach_f * rng.randf_range(0.3, 0.6)
		var tip := mid + along * reach_f * 0.4 + across * side * reach_f * rng.randf_range(0.2, 0.7)
		var fork := PackedVector2Array([at, mid, tip])
		draw_polyline(fork, Color(color.r, color.g, color.b, 0.8 * a), 5.0 * fat)
		draw_polyline(fork, Color(1.0, 1.0, 0.92, a), 2.0 * fat)
	# the burst where it lands: a glow, a white-hot middle and sparks crackling out of it
	var burst := 1.0 - t
	var halo := glow.lerp(Color(1.0, 1.0, 0.4), 0.6)
	draw_circle(to, (26.0 + 34.0 * t) * width, Color(halo.r, halo.g, halo.b, 0.3 * burst))
	draw_circle(to, 15.0 * width * burst, Color(1.0, 0.97, 0.7, 0.9 * burst))
	draw_circle(to, 8.0 * width * burst, Color.WHITE)
	for i in 6:
		var ang := rng.randf() * TAU
		var d := Vector2(cos(ang), sin(ang))
		var r := rng.randf_range(26.0, 58.0) * width * (0.6 + t)
		var arc := PackedVector2Array([to + d * 6.0, to + d * r * 0.55 + d.orthogonal() * rng.randf_range(-12.0, 12.0), to + d * r])
		draw_polyline(arc, Color(1.0, 0.97, 0.6, a), 2.5)
	draw_circle(from, 11.0 * fat, Color(1.0, 0.95, 0.6, 0.7 * a))
