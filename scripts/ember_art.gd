extends RefCounted
## Backdrops for EMBER ISLES (the Rift War, Act 2): volcanic islands where the rifts
## have woken the volcanoes. Called by biome_art.gd (far, near) and depth_art.gd
## (mid, front) for biome "ember", and baked once into pictures like every other backdrop.
##   far   - smoking volcanoes over a dark sea, lava running down their sides
##           (theme "rift": true adds the rift glowing in the crater of the biggest one)
##   mid   - black basalt columns, lava falls, burnt palm trees, an old research station
##   near  - the cliff at the back of the fight with glowing cracks and lava pools, and the
##           dark volcanic rock floor the fight happens on (cooled lava, glowing seams, ash)
##   front - hanging dark rock and smoke at the top, black boulders at the bottom
## Colours come from the stage theme (stages.gd) like the other biomes.

const Cfg = preload("res://scripts/config.gd")

const INK := Color(0.06, 0.04, 0.04)
const LAVA := Color("ff7a1a")
const HOT := Color("ffd23a")


static func _c(theme: Dictionary, key: String, i: int, fallback: String) -> Color:
	if theme.has(key):
		var v = theme[key]
		return Color(v[i % v.size()] if v is Array else v)
	return Color(fallback)


## A wiggly glowing lava line from a to b (a crack or a stream).
static func _lava_line(ci: CanvasItem, rng: RandomNumberGenerator, a: Vector2, b: Vector2, width: float) -> void:
	var pts := PackedVector2Array([a])
	for k in range(1, 6):
		pts.append(a.lerp(b, k / 6.0) + Vector2(rng.randf_range(-width, width), 0.0))
	pts.append(b)
	ci.draw_polyline(pts, Color(LAVA, 0.35), width * 2.4)
	ci.draw_polyline(pts, LAVA, width)
	ci.draw_polyline(pts, HOT, maxf(1.0, width * 0.35))


# ---------------------------------------------------------------- far

static func far(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 151
	var width := Cfg.stage_width * 0.4 + 1900.0
	var back := _c(theme, "far", 0, "5a3a3a")
	var front := _c(theme, "far", 1, "3a2626")
	var base := 470.0
	# the dark sea
	ci.draw_rect(Rect2(-100.0, base - 40.0, width + 200.0, 600.0), back.darkened(0.55))
	for i in 50:
		var p := Vector2(rng.randf_range(-100.0, width), rng.randf_range(base - 30.0, base + 60.0))
		ci.draw_line(p, p + Vector2(rng.randf_range(20.0, 60.0), 0.0), Color(1.0, 0.55, 0.25, 0.25), 2.0)   # lava light on the water
	# volcanoes: wide cones with a crater, a smoke plume and lava running down
	var x := -150.0
	var biggest := Vector2.ZERO
	var big_h := 0.0
	while x < width:
		var w := rng.randf_range(360.0, 620.0)
		var h := rng.randf_range(170.0, 290.0)
		var col := back if rng.randf() < 0.5 else back.lerp(front, 0.5)
		var top_w := w * 0.14
		var cx := x + w * 0.5
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x, base), Vector2(cx - top_w, base - h),
			Vector2(cx + top_w, base - h), Vector2(x + w, base)]), col)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(cx, base), Vector2(cx + top_w, base - h),
			Vector2(x + w, base)]), col.darkened(0.2))   # the shady side
		ci.draw_rect(Rect2(cx - top_w, base - h - 4.0, top_w * 2.0, 8.0), Color(LAVA, 0.8))   # glowing crater rim
		for k in 5:   # smoke plume
			var s := Vector2(cx + k * 16.0 + rng.randf_range(-6.0, 6.0), base - h - 30.0 - k * 34.0)
			ci.draw_circle(s, 26.0 + k * 9.0, Color(0.25, 0.22, 0.22, 0.45 - k * 0.06))
		for k in 1 + rng.randi() % 2:   # lava running down
			var sx := cx + rng.randf_range(-top_w, top_w)
			_lava_line(ci, rng, Vector2(sx, base - h), Vector2(sx + rng.randf_range(-90.0, 90.0), base - rng.randf_range(0.0, 50.0)), 3.0)
		if h > big_h:
			big_h = h
			biggest = Vector2(cx, base - h)
		x += w * rng.randf_range(0.55, 0.85)
	if theme.get("rift", false):   # the rift, opening in the biggest crater
		for k in 4:
			ci.draw_colored_polygon(Cfg.ellipse_points(biggest + Vector2(0, -40), 110.0 - k * 24.0, 80.0 - k * 17.0, 20), Color(0.69, 0.29, 0.88, 0.12 + k * 0.08))
		ci.draw_colored_polygon(Cfg.ellipse_points(biggest + Vector2(0, -40), 16.0, 40.0, 14), Color("1a0838"))
	# a nearer row of low black hills along the shore
	var pts := PackedVector2Array([Vector2(-100.0, base + 30.0)])
	var hx := -100.0
	while hx <= width + 100.0:
		pts.append(Vector2(hx, base - 20.0 - absf(sin(hx * 0.006)) * 40.0 - rng.randf_range(0.0, 10.0)))
		hx += 40.0
	pts.append(Vector2(width + 100.0, base + 30.0))
	ci.draw_colored_polygon(pts, front)


# ---------------------------------------------------------------- mid

static func mid(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 157
	var width := Cfg.stage_width * 0.2 + 1800.0
	var base := Cfg.SIDEWALK_TOP + 10.0
	var rock := _c(theme, "buildings", 0, "3a2e2e").darkened(0.3)
	var x := -100.0
	while x < width:
		var r := rng.randf()
		if r < 0.4:
			# basalt columns: a block of six-sided stone pillars, flat tops
			var n := 3 + rng.randi() % 4
			for k in n:
				var h := rng.randf_range(90.0, 220.0)
				var col := rock.lightened(rng.randf_range(0.0, 0.12))
				ci.draw_rect(Rect2(x + k * 30.0, base - h, 28.0, h), col)
				ci.draw_rect(Rect2(x + k * 30.0, base - h, 28.0, 5.0), col.lightened(0.2))
				ci.draw_rect(Rect2(x + k * 30.0 + 20.0, base - h, 8.0, h), col.darkened(0.25))
			if rng.randf() < 0.5:   # a lava fall pouring down between them
				var lx := x + rng.randi_range(1, n - 1) * 30.0 - 2.0
				ci.draw_rect(Rect2(lx - 6.0, base - 200.0, 16.0, 200.0), Color(LAVA, 0.35))
				ci.draw_rect(Rect2(lx - 2.0, base - 200.0, 8.0, 200.0), LAVA)
				ci.draw_rect(Rect2(lx, base - 200.0, 3.0, 200.0), HOT)
				ci.draw_colored_polygon(Cfg.ellipse_points(Vector2(lx + 2.0, base), 30.0, 8.0, 12), LAVA)
			x += n * 30.0 + rng.randf_range(60.0, 160.0)
		elif r < 0.7:
			# a burnt palm tree: bent black trunk, a few scorched fronds
			var top := Vector2(x + rng.randf_range(-30.0, 30.0), base - rng.randf_range(160.0, 230.0))
			var trunk := PackedVector2Array([Vector2(x, base), Vector2(x, base).lerp(top, 0.5) + Vector2(12, 0), top])
			ci.draw_polyline(trunk, rock.darkened(0.2), 10.0)
			for k in 5:
				var a := -PI * 0.9 + k * PI * 0.45
				var tip := top + Vector2(cos(a) * 70.0, sin(a) * 30.0 + 30.0)
				ci.draw_polyline(PackedVector2Array([top, top.lerp(tip, 0.5) + Vector2(0, -12), tip]), Color("2a2020"), 4.0)
			x += rng.randf_range(120.0, 220.0)
		else:
			# an old research station on stilts, a red light on the roof
			var w := rng.randf_range(150.0, 220.0)
			ci.draw_rect(Rect2(x + 10.0, base - 60.0, 8.0, 60.0), rock)
			ci.draw_rect(Rect2(x + w - 18.0, base - 60.0, 8.0, 60.0), rock)
			ci.draw_rect(Rect2(x, base - 140.0, w, 80.0), _c(theme, "buildings", 1, "5a4a48").darkened(0.2))
			ci.draw_rect(Rect2(x, base - 144.0, w, 6.0), Color("8a7a70"))
			for k in int(w / 40.0):
				ci.draw_rect(Rect2(x + 12.0 + k * 40.0, base - 120.0, 22.0, 16.0), Color("ffb070"))
			ci.draw_rect(Rect2(x + w * 0.5 - 2.0, base - 176.0, 4.0, 32.0), INK)
			ci.draw_circle(Vector2(x + w * 0.5, base - 178.0), 5.0, Color("ff3a2a"))
			x += w + rng.randf_range(80.0, 200.0)


# ---------------------------------------------------------------- near

static func near(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 163
	var full := Cfg.stage_width + 600.0
	var ground := Cfg.SIDEWALK_TOP
	var cliff := _c(theme, "buildings", 0, "3a2e2e")
	# the cliff at the back: jagged black rock with glowing cracks and the odd lava pool
	var pts := PackedVector2Array([Vector2(-300.0, ground + 4.0)])
	var x := -300.0
	while x <= Cfg.stage_width + 300.0:
		pts.append(Vector2(x, ground - rng.randf_range(150.0, 250.0)))
		x += rng.randf_range(50.0, 110.0)
	pts.append(Vector2(Cfg.stage_width + 300.0, ground + 4.0))
	ci.draw_colored_polygon(pts, cliff)
	for i in range(1, pts.size() - 1):   # rocky shading under each peak
		var p := pts[i]
		ci.draw_colored_polygon(PackedVector2Array([p, p + Vector2(40.0, 60.0), p + Vector2(-10.0, 90.0)]), cliff.darkened(0.25))
		ci.draw_line(p, p + Vector2(-26.0, 30.0), cliff.lightened(0.15), 3.0)
	var cx := -200.0
	while cx < Cfg.stage_width + 300.0:   # glowing cracks running down the cliff
		var top := Vector2(cx, ground - rng.randf_range(100.0, 170.0))
		_lava_line(ci, rng, top, top + Vector2(rng.randf_range(-30.0, 30.0), rng.randf_range(60.0, 110.0)), 2.5)
		cx += rng.randf_range(180.0, 420.0)
	# the floor: cooled lava rock, a ledge at the back with lava running along it
	var floor_col := _c(theme, "road", 0, "3e3434")
	ci.draw_rect(Rect2(-300.0, ground, full, 900.0), floor_col)
	ci.draw_rect(Rect2(-300.0, ground, full, 30.0), _c(theme, "pavement", 0, "4e4242"))
	ci.draw_rect(Rect2(-300.0, ground + 30.0, full, 6.0), floor_col.darkened(0.4))
	var lx := -250.0
	while lx < Cfg.stage_width + 300.0:   # lava pools along the back ledge
		var w := rng.randf_range(60.0, 140.0)
		var p := Vector2(lx, ground + 14.0)
		ci.draw_colored_polygon(Cfg.ellipse_points(p, w * 0.5 + 6.0, 11.0, 16), Color(LAVA, 0.35))
		ci.draw_colored_polygon(Cfg.ellipse_points(p, w * 0.5, 8.0, 16), LAVA)
		ci.draw_colored_polygon(Cfg.ellipse_points(p + Vector2(-w * 0.1, -1.0), w * 0.25, 3.0, 12), HOT)
		lx += rng.randf_range(300.0, 600.0)
	for i in 600:   # ash, grit and pumice on the rock
		var p := Vector2(rng.randf_range(-300.0, Cfg.stage_width + 300.0), rng.randf_range(ground + 40.0, 900.0))
		var col := floor_col.lightened(rng.randf_range(0.05, 0.25)) if rng.randf() < 0.6 else floor_col.darkened(0.3)
		ci.draw_rect(Rect2(p, Vector2(rng.randf_range(3.0, 8.0), 2.0)), col)
	for i in int(Cfg.stage_width / 200.0):   # glowing seams in the floor and patches of pale ash
		var p := Vector2(rng.randf_range(-200.0, Cfg.stage_width + 200.0), rng.randf_range(480.0, 700.0))
		if rng.randf() < 0.55:
			var len := rng.randf_range(40.0, 110.0)
			var seam := PackedVector2Array()
			for k in 6:
				seam.append(p + Vector2(k * len / 5.0, rng.randf_range(-5.0, 5.0)))
			ci.draw_polyline(seam, floor_col.darkened(0.5), 6.0)
			ci.draw_polyline(seam, Color(LAVA, 0.9), 2.5)
		else:
			ci.draw_colored_polygon(Cfg.ellipse_points(p, rng.randf_range(30.0, 70.0), rng.randf_range(6.0, 12.0), 14),
				Color(0.6, 0.56, 0.54, 0.35))


# ---------------------------------------------------------------- front

static func front(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 167
	var width := Cfg.stage_width * 1.3 + 300.0
	var dark := _c(theme, "far", 1, "2a1e1e").darkened(0.65)
	dark.a = 0.96
	# overhanging rock and drifting smoke at the top
	var x := -200.0
	while x < width:
		var w := rng.randf_range(260.0, 560.0)
		var pts := PackedVector2Array([Vector2(x, -80.0), Vector2(x + w, -80.0)])
		var k := w
		while k > 0.0:
			pts.append(Vector2(x + k, rng.randf_range(10.0, 50.0)))
			k -= rng.randf_range(30.0, 70.0)
		pts.append(Vector2(x, 10.0))
		ci.draw_colored_polygon(pts, dark)
		if rng.randf() < 0.5:
			ci.draw_line(Vector2(x + w * 0.4, 20.0), Vector2(x + w * 0.55, 34.0), Color(LAVA, 0.8), 3.0)   # a glowing crack
		for s in 3:
			ci.draw_circle(Vector2(x + w * (0.2 + s * 0.3), 60.0 + s * 8.0), 30.0 + s * 6.0, Color(0.18, 0.15, 0.15, 0.35))
		x += w + rng.randf_range(250.0, 700.0)
	# black boulders along the bottom edge
	var bx := -200.0
	while bx < width:
		var r := rng.randf_range(40.0, 80.0)
		var c := Vector2(bx, 780.0 - rng.randf_range(0.0, 30.0))
		ci.draw_colored_polygon(Cfg.ellipse_points(c, r * 1.3, r, 14), dark)
		ci.draw_line(c + Vector2(-r * 0.6, -r * 0.6), c + Vector2(-r * 0.1, -r * 0.85), Color(0.35, 0.3, 0.3, 0.9), 4.0)
		bx += rng.randf_range(160.0, 420.0)
