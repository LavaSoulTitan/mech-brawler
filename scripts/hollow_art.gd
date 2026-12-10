extends RefCounted
## Backdrops for THE HOLLOW DEEP (the Rift War, Act 3, the finale): the invaders' own
## world, through the great rift. Called by biome_art.gd (far, near) and depth_art.gd
## (mid, front) for biome "hollow", and baked once into pictures like every other backdrop.
##   far   - a purple void full of stars, floating rock islands, a giant glowing rift-moon
##           (theme "rift": true makes it the Rift Mother's huge open eye of light)
##   mid   - towering crystal spires and twisted hive towers with glowing windows
##   near  - the living hive wall behind the fight (pulsing pods, glowing veins, crystals)
##           and the crystal-and-rock ground the fight happens on (glowing cracks, shards)
##   front - tendrils and crystals hanging at the top, spore plants at the bottom
## Colours come from the stage theme (stages.gd) like the other biomes.

const Cfg = preload("res://scripts/config.gd")

const INK := Color(0.04, 0.02, 0.06)
const RIFT := Color("c86aff")
const GREEN := Color("7aff9a")


static func _c(theme: Dictionary, key: String, i: int, fallback: String) -> Color:
	if theme.has(key):
		var v = theme[key]
		return Color(v[i % v.size()] if v is Array else v)
	return Color(fallback)


## A glowing crystal: a tall six-sided shard with a lit face.
static func _crystal(ci: CanvasItem, base: Vector2, w: float, h: float, col: Color, lean: float) -> void:
	var tip := base + Vector2(lean, -h)
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-w, 0), base + Vector2(-w * 0.8, -h * 0.7), tip,
		base + Vector2(w * 0.8, -h * 0.7), base + Vector2(w, 0)]), col)
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-w * 0.2, 0), base + Vector2(-w * 0.1, -h * 0.7), tip,
		base + Vector2(w * 0.8, -h * 0.7), base + Vector2(w, 0)]), col.lightened(0.25))
	ci.draw_line(base + Vector2(-w * 0.1, -h * 0.65), tip, Color(1, 1, 1, 0.6), 2.0)


# ---------------------------------------------------------------- far

static func far(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 227
	var width := Cfg.stage_width * 0.4 + 1900.0
	var back := _c(theme, "far", 0, "3a2050")
	var front := _c(theme, "far", 1, "221232")
	for i in int(width / 8.0):   # stars in the void
		var p := Vector2(rng.randf_range(0.0, width), rng.randf_range(-100.0, 400.0))
		ci.draw_rect(Rect2(p, Vector2(2.0, 2.0)), Color(1.0, 0.9, 1.0, rng.randf_range(0.3, 0.9)))
	# the rift-moon (or, on the last stage, the Rift Mother's great eye of light)
	var mc := Vector2(width * 0.55, 180.0)
	if theme.get("rift", false):
		for k in 6:
			ci.draw_colored_polygon(Cfg.ellipse_points(mc, 260.0 - k * 36.0, 120.0 - k * 17.0, 32), Color(RIFT, 0.1 + k * 0.08))
		ci.draw_colored_polygon(Cfg.ellipse_points(mc, 34.0, 80.0, 18), Color("1a0838"))
		ci.draw_colored_polygon(Cfg.ellipse_points(mc, 10.0, 46.0, 12), Color(1.0, 0.9, 1.0, 0.9))
	else:
		ci.draw_circle(mc, 150.0, Color(RIFT, 0.12))
		ci.draw_circle(mc, 110.0, back.lightened(0.3))
		for k in 6:
			ci.draw_arc(mc, 30.0 + k * 13.0, rng.randf() * TAU, rng.randf() * TAU + 2.0, 16, Color(RIFT, 0.5), 3.0)
	# floating rock islands with crystals on top and roots hanging below
	var x := -100.0
	while x < width:
		var w := rng.randf_range(80.0, 180.0)
		var c := Vector2(x, rng.randf_range(160.0, 380.0))
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-w * 0.5, 0), c + Vector2(w * 0.5, 0),
			c + Vector2(w * 0.2, w * 0.5), c + Vector2(-w * 0.1, w * 0.7)]), front)
		ci.draw_rect(Rect2(c + Vector2(-w * 0.5, -6.0), Vector2(w, 8.0)), back.lightened(0.15))
		_crystal(ci, c + Vector2(rng.randf_range(-w * 0.3, w * 0.3), -2.0), 8.0, rng.randf_range(24.0, 50.0), Color(RIFT, 0.85), 0.0)
		x += rng.randf_range(220.0, 420.0)
	# the far ground: a jagged ridge of black rock
	var pts := PackedVector2Array([Vector2(-100.0, 900.0)])
	var sx := -100.0
	while sx <= width + 100.0:
		pts.append(Vector2(sx, 470.0 - rng.randf_range(0.0, 60.0)))
		sx += rng.randf_range(30.0, 70.0)
	pts.append(Vector2(width + 100.0, 900.0))
	ci.draw_colored_polygon(pts, back.darkened(0.3))


# ---------------------------------------------------------------- mid

static func mid(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 229
	var width := Cfg.stage_width * 0.2 + 1800.0
	var base := Cfg.SIDEWALK_TOP + 10.0
	var tower := _c(theme, "buildings", 0, "3a2448").darkened(0.35)
	var x := -100.0
	while x < width:
		if rng.randf() < 0.5:
			# a cluster of giant crystals
			for k in 3 + rng.randi() % 3:
				_crystal(ci, Vector2(x + k * 34.0, base), rng.randf_range(14.0, 26.0), rng.randf_range(90.0, 240.0),
					Color(RIFT if rng.randf() < 0.7 else GREEN, 0.75).darkened(0.25), rng.randf_range(-20.0, 20.0))
			x += rng.randf_range(160.0, 280.0)
		else:
			# a twisted hive tower, wider at the bottom, glowing windows
			var w := rng.randf_range(70.0, 110.0)
			var h := rng.randf_range(200.0, 280.0)
			var pts := PackedVector2Array()
			for s in 9:
				var f := s / 8.0
				pts.append(Vector2(x + w * 0.5 + sin(f * 5.0) * 18.0 - w * 0.5 * (1.0 - f * 0.6), base - h * f))
			for s in range(8, -1, -1):
				var f := s / 8.0
				pts.append(Vector2(x + w * 0.5 + sin(f * 5.0) * 18.0 + w * 0.5 * (1.0 - f * 0.6), base - h * f))
			ci.draw_colored_polygon(pts, tower)
			for k in 4:
				ci.draw_colored_polygon(Cfg.ellipse_points(Vector2(x + w * 0.5 + sin(k * 1.2) * 14.0, base - 40.0 - k * 50.0), 8.0, 12.0, 10),
					Color(GREEN, 0.85))
			x += w + rng.randf_range(80.0, 200.0)


# ---------------------------------------------------------------- near

static func near(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 233
	var full := Cfg.stage_width + 600.0
	var ground := Cfg.SIDEWALK_TOP
	var wall := _c(theme, "buildings", 0, "3a2448")
	# the living hive wall: bulging lumps, glowing veins and pods
	var pts := PackedVector2Array([Vector2(-300.0, ground + 4.0)])
	var x := -300.0
	while x <= Cfg.stage_width + 300.0:
		pts.append(Vector2(x, ground - 200.0 - sin(x * 0.01) * 30.0 - rng.randf_range(0.0, 20.0)))
		x += 40.0
	pts.append(Vector2(Cfg.stage_width + 300.0, ground + 4.0))
	ci.draw_colored_polygon(pts, wall)
	var lx := -300.0
	while lx < Cfg.stage_width + 300.0:   # bulges of the wall
		ci.draw_colored_polygon(Cfg.ellipse_points(Vector2(lx, ground - rng.randf_range(60.0, 160.0)), rng.randf_range(50.0, 90.0),
			rng.randf_range(30.0, 50.0), 14), wall.lightened(0.07))
		lx += rng.randf_range(90.0, 160.0)
	var vx := -280.0
	while vx < Cfg.stage_width + 300.0:   # glowing veins branching up the wall
		var p := Vector2(vx, ground)
		var vein := PackedVector2Array([p])
		for s in 5:
			p += Vector2(rng.randf_range(-30.0, 30.0), -rng.randf_range(25.0, 45.0))
			vein.append(p)
		ci.draw_polyline(vein, Color(RIFT, 0.3), 8.0)
		ci.draw_polyline(vein, RIFT, 3.0)
		vx += rng.randf_range(140.0, 300.0)
	var px := -200.0
	while px < Cfg.stage_width + 300.0:   # egg pods set in the wall, glowing inside
		var c := Vector2(px, ground - rng.randf_range(70.0, 150.0))
		ci.draw_colored_polygon(Cfg.ellipse_points(c, 22.0, 30.0, 14), wall.darkened(0.35))
		ci.draw_colored_polygon(Cfg.ellipse_points(c, 14.0, 20.0, 12), Color(GREEN, 0.75))
		ci.draw_colored_polygon(Cfg.ellipse_points(c + Vector2(-4, -6), 5.0, 7.0, 8), Color(1, 1, 1, 0.6))
		px += rng.randf_range(260.0, 520.0)
	# the ground: dark rock shot through with crystal and glowing cracks
	var floor_col := _c(theme, "road", 0, "2e2238")
	ci.draw_rect(Rect2(-300.0, ground, full, 900.0), floor_col)
	ci.draw_rect(Rect2(-300.0, ground, full, 24.0), _c(theme, "pavement", 0, "40304e"))
	ci.draw_rect(Rect2(-300.0, ground + 24.0, full, 5.0), floor_col.darkened(0.4))
	for i in 500:
		var p := Vector2(rng.randf_range(-300.0, Cfg.stage_width + 300.0), rng.randf_range(ground + 30.0, 900.0))
		ci.draw_rect(Rect2(p, Vector2(rng.randf_range(3.0, 7.0), 2.0)), floor_col.lightened(rng.randf_range(0.05, 0.2)))
	for i in int(Cfg.stage_width / 180.0):   # glowing cracks and little crystal shards
		var p := Vector2(rng.randf_range(-200.0, Cfg.stage_width + 200.0), rng.randf_range(480.0, 700.0))
		if rng.randf() < 0.55:
			var crack := PackedVector2Array()
			for k in 6:
				crack.append(p + Vector2(k * 18.0, rng.randf_range(-5.0, 5.0)))
			ci.draw_polyline(crack, floor_col.darkened(0.5), 6.0)
			ci.draw_polyline(crack, Color(RIFT, 0.9), 2.5)
		else:
			_crystal(ci, p, 6.0, rng.randf_range(14.0, 26.0), Color(GREEN if rng.randf() < 0.4 else RIFT, 0.9), rng.randf_range(-4.0, 4.0))


# ---------------------------------------------------------------- front

static func front(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 239
	var width := Cfg.stage_width * 1.3 + 300.0
	var dark := _c(theme, "far", 1, "221232").darkened(0.6)
	dark.a = 0.95
	# tendrils and crystals hanging from the top
	var x := -200.0
	while x < width:
		ci.draw_colored_polygon(Cfg.ellipse_points(Vector2(x, -30.0), rng.randf_range(120.0, 220.0), 60.0, 16), dark)
		for k in 3:
			var top := Vector2(x - 60.0 + k * 60.0, 10.0)
			var len := rng.randf_range(60.0, 150.0)
			var t := PackedVector2Array()
			for s in 6:
				var f := s / 5.0
				t.append(top + Vector2(sin(f * 4.0 + k) * 12.0, len * f))
			ci.draw_polyline(t, dark, 8.0 - k)
			ci.draw_circle(t[t.size() - 1], 5.0, Color(GREEN, 0.8))
		x += rng.randf_range(300.0, 700.0)
	# spore plants and crystals along the bottom
	var bx := -200.0
	while bx < width:
		var c := Vector2(bx, 790.0)
		ci.draw_colored_polygon(Cfg.ellipse_points(c, rng.randf_range(50.0, 80.0), 40.0, 14), dark)
		for k in 3:
			var stem := c + Vector2(-24.0 + k * 24.0, -24.0)
			var head := stem + Vector2(rng.randf_range(-10.0, 10.0), -rng.randf_range(24.0, 44.0))
			ci.draw_line(stem, head, dark, 5.0)
			ci.draw_circle(head, 7.0, Color(RIFT, 0.85))
		bx += rng.randf_range(200.0, 460.0)
