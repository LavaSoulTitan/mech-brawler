extends RefCounted
## Backdrops for the ABYSSAL TRENCH (the Rift War, Act 3): the deep sea floor, where the
## great rift at the bottom of the ocean glows. The fight is on the walkways of a deep-sea
## research station. Called by biome_art.gd (far, near) and depth_art.gd (mid, front)
## for biome "deep", and baked once into pictures like every other backdrop.
##   far   - dark water with shafts of light from far above, the trench walls, glowing
##           jellyfish drifting (theme "rift": true adds the great rift glowing below)
##   mid   - rocks, coral and kelp on the sea bed, a sunken ship, the station's domes
##   near  - the station's back wall with round portholes, pipes and warning lights,
##           and the metal walkway the fight happens on (grilles, sand drifts, shells)
##   front - kelp hanging and swaying at the top, coral and rocks at the bottom
## Colours come from the stage theme (stages.gd) like the other biomes.

const Cfg = preload("res://scripts/config.gd")

const INK := Color(0.02, 0.04, 0.07)
const GLOW := Color("5affd0")
const PINK := Color("ff7ad8")


static func _c(theme: Dictionary, key: String, i: int, fallback: String) -> Color:
	if theme.has(key):
		var v = theme[key]
		return Color(v[i % v.size()] if v is Array else v)
	return Color(fallback)


## A glowing jellyfish: a dome and wavy trailing legs.
static func _jelly(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c, r * 1.8, Color(col, 0.12))
	var dome := PackedVector2Array()
	for k in 9:
		var a := PI + k * PI / 8.0
		dome.append(c + Vector2(cos(a), sin(a) * 0.8) * r)
	ci.draw_colored_polygon(dome, Color(col, 0.7))
	for k in 4:
		var x := c.x - r * 0.6 + k * r * 0.4
		var leg := PackedVector2Array()
		for s in 5:
			leg.append(Vector2(x + sin(s * 1.3 + k) * 4.0, c.y + s * r * 0.45))
		ci.draw_polyline(leg, Color(col, 0.5), 2.0)


## A kelp strand from the bottom up, gently curving.
static func _kelp(ci: CanvasItem, base: Vector2, h: float, col: Color, bend: float) -> void:
	var pts := PackedVector2Array()
	for s in 9:
		var f := s / 8.0
		pts.append(base + Vector2(sin(f * 3.0 + bend) * 14.0 * f, -h * f))
	ci.draw_polyline(pts, col, 6.0)
	for s in range(2, 8, 2):
		var p := pts[s]
		ci.draw_colored_polygon(Cfg.ellipse_points(p + Vector2(10, -4), 12.0, 4.0, 8), col.lightened(0.1))


# ---------------------------------------------------------------- far

static func far(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 197
	var width := Cfg.stage_width * 0.4 + 1900.0
	var back := _c(theme, "far", 0, "1a3a5a")
	var front := _c(theme, "far", 1, "0e2236")
	# shafts of light from the surface, far above
	var lx := 0.0
	while lx < width:
		var w := rng.randf_range(40.0, 110.0)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(lx, -100.0), Vector2(lx + w, -100.0),
			Vector2(lx + w * 2.2 + 60.0, 480.0), Vector2(lx + 60.0, 480.0)]), Color(0.6, 0.9, 1.0, 0.07))
		lx += rng.randf_range(260.0, 520.0)
	# the trench walls: tall jagged cliffs either side of the deep water
	var x := -150.0
	while x < width:
		var w := rng.randf_range(140.0, 260.0)
		var h := rng.randf_range(220.0, 360.0)
		var top := 480.0 - h
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x, 520.0), Vector2(x + w * 0.2, top + 40.0), Vector2(x + w * 0.45, top),
			Vector2(x + w * 0.7, top + 50.0), Vector2(x + w, 520.0)]), back)
		x += w * rng.randf_range(0.6, 0.95)
	if theme.get("rift", false):   # the great rift, glowing up from the deep
		var rc := Vector2(width * 0.55, 470.0)
		for k in 4:
			ci.draw_colored_polygon(Cfg.ellipse_points(rc, 240.0 - k * 50.0, 60.0 - k * 12.0, 24), Color(0.69, 0.29, 0.88, 0.14 + k * 0.08))
		ci.draw_colored_polygon(Cfg.ellipse_points(rc, 60.0, 12.0, 16), Color("1a0838"))
	for i in int(width / 260.0):   # glowing jellyfish drifting
		var col := GLOW if rng.randf() < 0.6 else PINK
		_jelly(ci, Vector2(rng.randf_range(0.0, width), rng.randf_range(90.0, 380.0)), rng.randf_range(8.0, 16.0), col)
	# the sea bed far off
	var pts := PackedVector2Array([Vector2(-100.0, 900.0)])
	var sx := -100.0
	while sx <= width + 100.0:
		pts.append(Vector2(sx, 460.0 - absf(sin(sx * 0.008)) * 30.0 - rng.randf_range(0.0, 8.0)))
		sx += 40.0
	pts.append(Vector2(width + 100.0, 900.0))
	ci.draw_colored_polygon(pts, front)


# ---------------------------------------------------------------- mid

static func mid(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 199
	var width := Cfg.stage_width * 0.2 + 1800.0
	var base := Cfg.SIDEWALK_TOP + 10.0
	var rock := _c(theme, "buildings", 0, "1e3448").darkened(0.3)
	var kelp := Color("1e5a44")
	var x := -100.0
	while x < width:
		var r := rng.randf()
		if r < 0.3:
			# a sunken ship on its side, half buried
			var w := rng.randf_range(260.0, 360.0)
			var hull := Color("3a3a40").lerp(rock, 0.4)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x, base), Vector2(x + 20.0, base - 90.0), Vector2(x + w, base - 120.0),
				Vector2(x + w - 30.0, base)]), hull)
			for k in 4:
				ci.draw_circle(Vector2(x + 60.0 + k * 60.0, base - 70.0 - k * 6.0), 9.0, INK)
			ci.draw_line(Vector2(x + w * 0.6, base - 110.0), Vector2(x + w * 0.75, base - 220.0), hull.darkened(0.2), 8.0)   # a broken mast
			x += w + rng.randf_range(60.0, 140.0)
		elif r < 0.55:
			# a station dome on legs, lit portholes
			var w := rng.randf_range(160.0, 220.0)
			var c := Vector2(x + w * 0.5, base - 60.0)
			ci.draw_rect(Rect2(x + 20.0, base - 60.0, 10.0, 60.0), rock)
			ci.draw_rect(Rect2(x + w - 30.0, base - 60.0, 10.0, 60.0), rock)
			var dome := PackedVector2Array()
			for k in 13:
				var a := PI + k * PI / 12.0
				dome.append(c + Vector2(cos(a) * w * 0.5, sin(a) * w * 0.45))
			ci.draw_colored_polygon(dome, Color("3a5a6a"))
			for k in 3:
				ci.draw_circle(c + Vector2(-40.0 + k * 40.0, -40.0), 10.0, Color("ffe9a0"))
			ci.draw_circle(c + Vector2(0, -w * 0.45 - 6.0), 5.0, Color("ff3a2a"))
			x += w + rng.randf_range(80.0, 200.0)
		else:
			# rocks with coral and a stand of kelp
			var w := rng.randf_range(100.0, 180.0)
			ci.draw_colored_polygon(Cfg.ellipse_points(Vector2(x + w * 0.5, base), w * 0.5, rng.randf_range(40.0, 80.0), 14), rock)
			for k in 3:
				var cc := Vector2(x + rng.randf_range(10.0, w - 10.0), base - rng.randf_range(20.0, 50.0))
				ci.draw_circle(cc, rng.randf_range(8.0, 14.0), [Color("d0507a"), Color("e0904a"), Color("8a5ad0")][k])
			for k in 1 + rng.randi() % 3:
				_kelp(ci, Vector2(x + w * 0.3 + k * 26.0, base), rng.randf_range(140.0, 240.0), kelp, rng.randf() * 6.0)
			x += w + rng.randf_range(40.0, 120.0)


# ---------------------------------------------------------------- near

static func near(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 211
	var full := Cfg.stage_width + 600.0
	var ground := Cfg.SIDEWALK_TOP
	var wall := _c(theme, "buildings", 0, "2a4456")
	# the station's back wall: panels, round portholes looking out into the deep, pipes
	ci.draw_rect(Rect2(-300.0, ground - 230.0, full, 230.0), wall)
	var px := -300.0
	while px < Cfg.stage_width + 300.0:
		ci.draw_rect(Rect2(px, ground - 230.0, 3.0, 230.0), wall.darkened(0.25))   # panel seams
		if rng.randf() < 0.55:
			var c := Vector2(px + 60.0, ground - 140.0)
			ci.draw_circle(c, 34.0, wall.darkened(0.4))
			ci.draw_circle(c, 28.0, _c(theme, "far", 1, "0e2236").lightened(0.1))   # the dark water outside
			if rng.randf() < 0.4:
				ci.draw_circle(c + Vector2(rng.randf_range(-10.0, 10.0), rng.randf_range(-8.0, 8.0)), 6.0, Color(GLOW, 0.7))   # a fish
			ci.draw_arc(c, 31.0, 0.0, TAU, 18, wall.lightened(0.25), 3.0)
			for k in 6:
				var a := k * TAU / 6.0
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * 31.0, 2.5, wall.lightened(0.35))   # rivets
		px += 120.0
	for k in 3:   # pipes along the top of the wall
		var y := ground - 222.0 + k * 14.0
		ci.draw_rect(Rect2(-300.0, y, full, 9.0), Color("4a5a64").darkened(k * 0.1))
		ci.draw_rect(Rect2(-300.0, y, full, 2.0), Color("7a8a94"))
	var lx := -250.0
	while lx < Cfg.stage_width + 300.0:   # yellow warning lamps in cages
		ci.draw_circle(Vector2(lx, ground - 70.0), 18.0, Color(1.0, 0.8, 0.2, 0.18))
		ci.draw_circle(Vector2(lx, ground - 70.0), 7.0, Color("ffd23a"))
		ci.draw_rect(Rect2(lx - 9.0, ground - 79.0, 18.0, 18.0), INK, false, 2.0)
		lx += 380.0
	# the walkway: metal grille plates with sand drifted onto them
	var floor_col := _c(theme, "road", 0, "3e5260")
	ci.draw_rect(Rect2(-300.0, ground, full, 900.0), floor_col)
	ci.draw_rect(Rect2(-300.0, ground, full, 22.0), _c(theme, "pavement", 0, "536a78"))
	ci.draw_rect(Rect2(-300.0, ground + 22.0, full, 5.0), floor_col.darkened(0.4))
	var gx := -300.0
	while gx < Cfg.stage_width + 300.0:   # grille lines
		ci.draw_line(Vector2(gx, ground + 30.0), Vector2(gx - 60.0, 900.0), floor_col.darkened(0.15), 2.0)
		gx += 40.0
	var y := ground + 80.0
	while y < 900.0:
		ci.draw_line(Vector2(-300.0, y), Vector2(Cfg.stage_width + 300.0, y), floor_col.darkened(0.25), 3.0)
		y += 90.0
	var sand := Color("c8b48a").lerp(floor_col, 0.35)
	for i in int(Cfg.stage_width / 180.0):   # sand drifts, shells and starfish
		var p := Vector2(rng.randf_range(-200.0, Cfg.stage_width + 200.0), rng.randf_range(480.0, 700.0))
		var r := rng.randf()
		if r < 0.6:
			ci.draw_colored_polygon(Cfg.ellipse_points(p, rng.randf_range(30.0, 80.0), rng.randf_range(6.0, 12.0), 14), sand)
		elif r < 0.8:
			for k in 5:
				var a := -PI * 0.5 + k * TAU / 5.0
				ci.draw_line(p, p + Vector2(cos(a), sin(a) * 0.6) * 9.0, Color("e0704a"), 4.0)
		else:
			ci.draw_colored_polygon(Cfg.ellipse_points(p, 7.0, 4.0, 8), Color("f0e0d0"))


# ---------------------------------------------------------------- front

static func front(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 223
	var width := Cfg.stage_width * 1.3 + 300.0
	var dark := Color("0a2a22")
	dark.a = 0.92
	# kelp hanging down from the top
	var x := -200.0
	while x < width:
		for k in 2 + rng.randi() % 3:
			var top := Vector2(x + k * 22.0, -40.0)
			var len := rng.randf_range(70.0, 160.0)
			var pts := PackedVector2Array()
			for s in 7:
				var f := s / 6.0
				pts.append(top + Vector2(sin(f * 4.0 + k) * 10.0, len * f))
			ci.draw_polyline(pts, dark, 9.0)
		x += rng.randf_range(260.0, 620.0)
	# coral and rocks along the bottom
	var bx := -200.0
	while bx < width:
		var c := Vector2(bx, 790.0 - rng.randf_range(0.0, 20.0))
		ci.draw_colored_polygon(Cfg.ellipse_points(c, rng.randf_range(50.0, 90.0), rng.randf_range(30.0, 50.0), 14), Color(0.04, 0.1, 0.12, 0.95))
		for k in 3:
			var stem := c + Vector2(-20.0 + k * 20.0, -20.0)
			ci.draw_line(stem, stem + Vector2(rng.randf_range(-12.0, 12.0), -rng.randf_range(20.0, 40.0)), Color(0.5, 0.2, 0.35, 0.95), 6.0)
		bx += rng.randf_range(180.0, 420.0)
