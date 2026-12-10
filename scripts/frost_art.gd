extends RefCounted
## Backdrops for FROSTBITE HARBOUR (the Rift War, Act 2): a frozen sea port at the
## edge of the ice. Called by biome_art.gd (far, near) and depth_art.gd (mid, front)
## for biome "frost", and baked once into pictures like every other backdrop.
##   far   - white-capped ice mountains, the frozen sea with icebergs, far-off cranes
##           (theme "rift": true adds the rift glowing purple out on the ice)
##   mid   - the harbour: ships frozen in, big gantry cranes, stacks of containers
##   near  - the warehouses at the back of the dock, snowy rooftops, bollards and the
##           snowy concrete quay the fight happens on (yellow dock lines, ice patches)
##   front - icicles and frozen chains hanging at the top, snow drifts at the bottom
## Colours come from the stage theme (stages.gd) like the other biomes.

const Cfg = preload("res://scripts/config.gd")

const INK := Color(0.06, 0.05, 0.1)
const SNOW := Color("eef6fc")
const ICE := Color("bfe4f4")


static func _c(theme: Dictionary, key: String, i: int, fallback: String) -> Color:
	if theme.has(key):
		var v = theme[key]
		return Color(v[i % v.size()] if v is Array else v)
	return Color(fallback)


# ---------------------------------------------------------------- far

static func far(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 131
	var width := Cfg.stage_width * 0.4 + 1900.0
	var back := _c(theme, "far", 0, "7a9ab8")
	var front := _c(theme, "far", 1, "5a7a98")
	var base := 470.0
	# two rows of jagged mountains with snowy tops
	for row in 2:
		var col := back if row == 0 else front
		var top := base - (230.0 if row == 0 else 150.0)
		var x := -100.0
		while x < width:
			var w := rng.randf_range(160.0, 300.0)
			var h := rng.randf_range(0.6, 1.0) * (base - top)
			var peak := Vector2(x + w * rng.randf_range(0.4, 0.6), base - h)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x, base + 20.0), peak, Vector2(x + w, base + 20.0)]), col)
			var cap := 0.28
			ci.draw_colored_polygon(PackedVector2Array([peak, peak.lerp(Vector2(x + w, base), cap),
				peak.lerp(Vector2(x + w * 0.5, base), cap * 0.7), peak.lerp(Vector2(x, base), cap)]), SNOW.lerp(col, 0.15 + row * 0.15))
			x += w * rng.randf_range(0.45, 0.75)
	if theme.get("rift", false):   # the rift out on the ice
		var c := Vector2(width * 0.55, base - 70.0)
		for k in 4:
			ci.draw_colored_polygon(Cfg.ellipse_points(c, 120.0 - k * 26.0, 70.0 - k * 15.0, 20), Color(0.69, 0.29, 0.88, 0.12 + k * 0.08))
		ci.draw_colored_polygon(Cfg.ellipse_points(c, 20.0, 40.0, 14), Color("1a0838"))
	# the frozen sea, with icebergs
	ci.draw_rect(Rect2(-100.0, base, width + 200.0, 500.0), ICE.darkened(0.25))
	ci.draw_rect(Rect2(-100.0, base, width + 200.0, 6.0), SNOW)
	for i in 40:
		var p := Vector2(rng.randf_range(-100.0, width), rng.randf_range(base + 10.0, base + 60.0))
		ci.draw_line(p, p + Vector2(rng.randf_range(20.0, 70.0), 0.0), Color(1, 1, 1, 0.4), 2.0)
	var bx := 0.0
	while bx < width:
		var w := rng.randf_range(40.0, 90.0)
		var h := rng.randf_range(18.0, 46.0)
		var b := Vector2(bx, base + rng.randf_range(4.0, 30.0))
		ci.draw_colored_polygon(PackedVector2Array([b, b + Vector2(w * 0.3, -h), b + Vector2(w * 0.7, -h * 0.8), b + Vector2(w, 0.0)]), SNOW)
		ci.draw_colored_polygon(PackedVector2Array([b + Vector2(w * 0.5, 0.0), b + Vector2(w * 0.7, -h * 0.8), b + Vector2(w, 0.0)]), ICE)
		bx += rng.randf_range(260.0, 520.0)
	# far-off cranes on the shore
	var cx := 200.0
	while cx < width:
		var col := front.darkened(0.3)
		ci.draw_rect(Rect2(cx, base - 120.0, 8.0, 120.0), col)
		ci.draw_rect(Rect2(cx - 50.0, base - 120.0, 110.0, 6.0), col)
		ci.draw_line(Vector2(cx + 4.0, base - 150.0), Vector2(cx + 58.0, base - 118.0), col, 2.0)
		ci.draw_line(Vector2(cx + 4.0, base - 150.0), Vector2(cx - 48.0, base - 118.0), col, 2.0)
		cx += rng.randf_range(600.0, 900.0)


# ---------------------------------------------------------------- mid

static func mid(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 137
	var width := Cfg.stage_width * 0.2 + 1800.0
	var base := Cfg.SIDEWALK_TOP + 10.0
	var steel := _c(theme, "buildings", 0, "4a6a8a").darkened(0.35)
	var x := -100.0
	while x < width:
		var r := rng.randf()
		if r < 0.35:
			# a ship frozen in the ice: a long hull and a bridge tower
			var w := rng.randf_range(260.0, 380.0)
			var hull := _c(theme, "buildings", rng.randi() % 3, "8a3a3a").darkened(0.3)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x, base - 70.0), Vector2(x + w, base - 70.0),
				Vector2(x + w - 30.0, base), Vector2(x + 20.0, base)]), hull)
			ci.draw_rect(Rect2(x, base - 74.0, w, 6.0), SNOW)
			ci.draw_rect(Rect2(x + w * 0.65, base - 150.0, 70.0, 80.0), steel.lightened(0.2))
			ci.draw_rect(Rect2(x + w * 0.65, base - 154.0, 70.0, 6.0), SNOW)
			for k in 3:
				ci.draw_rect(Rect2(x + w * 0.65 + 8.0 + k * 21.0, base - 136.0, 14.0, 10.0), Color("ffe9a0"))
			ci.draw_rect(Rect2(x + w * 0.3, base - 120.0, 14.0, 50.0), steel)   # funnel
			x += w + rng.randf_range(40.0, 120.0)
		elif r < 0.6:
			# a gantry crane: two legs and a long arm
			ci.draw_rect(Rect2(x, base - 220.0, 12.0, 220.0), steel)
			ci.draw_rect(Rect2(x + 90.0, base - 220.0, 12.0, 220.0), steel)
			ci.draw_rect(Rect2(x - 80.0, base - 232.0, 260.0, 14.0), steel.lightened(0.1))
			ci.draw_rect(Rect2(x - 80.0, base - 236.0, 260.0, 4.0), SNOW)
			for k in 7:
				ci.draw_line(Vector2(x - 70.0 + k * 36.0, base - 232.0), Vector2(x - 52.0 + k * 36.0, base - 218.0), steel.darkened(0.3), 2.0)
			ci.draw_line(Vector2(x + 140.0, base - 218.0), Vector2(x + 140.0, base - 120.0), INK, 2.0)   # hook cable
			ci.draw_rect(Rect2(x + 132.0, base - 122.0, 16.0, 10.0), Color("e0b030"))
			x += 300.0 + rng.randf_range(0.0, 140.0)
		else:
			# a stack of shipping containers with snow on top
			var cols := 2 + rng.randi() % 2
			for cxi in cols:
				var rows := 1 + rng.randi() % 3
				for ry in rows:
					var col := Color(["b84a3a", "3a7ab8", "d8a030", "4a9a5a", "8a8a90"][rng.randi() % 5]).darkened(0.25)
					var rect := Rect2(x + cxi * 96.0, base - 46.0 * (ry + 1), 94.0, 44.0)
					ci.draw_rect(rect, col)
					for k in 6:
						ci.draw_line(Vector2(rect.position.x + 8.0 + k * 14.0, rect.position.y + 4.0),
							Vector2(rect.position.x + 8.0 + k * 14.0, rect.end.y - 4.0), col.darkened(0.25), 2.0)
					if ry == rows - 1:
						ci.draw_rect(Rect2(rect.position.x, rect.position.y - 4.0, 94.0, 6.0), SNOW)
			x += cols * 96.0 + rng.randf_range(60.0, 160.0)


# ---------------------------------------------------------------- near

static func near(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 139
	var full := Cfg.stage_width + 600.0
	var ground := Cfg.SIDEWALK_TOP
	# warehouses along the back of the dock: corrugated walls, big doors, snowy roofs
	var x := -300.0
	while x < Cfg.stage_width + 300.0:
		var w := rng.randf_range(320.0, 520.0)
		var h := rng.randf_range(170.0, 250.0)
		var col := _c(theme, "buildings", rng.randi() % 3, "6a7a8a")
		var r := Rect2(x, ground - h, w, h)
		ci.draw_rect(r, col)
		var k := 0.0
		while k < w:
			ci.draw_rect(Rect2(x + k, ground - h, 4.0, h), col.darkened(0.15))   # ribs of the metal wall
			k += 14.0
		ci.draw_rect(Rect2(x, ground - h, w, 4.0), col.lightened(0.25))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 10.0, ground - h), Vector2(x + w + 10.0, ground - h),
			Vector2(x + w - 6.0, ground - h - 14.0), Vector2(x + 6.0, ground - h - 16.0)]), SNOW)   # snow on the roof
		for i in 6:   # icicles off the roof edge
			var ix := x + 20.0 + i * (w - 40.0) / 5.0
			ci.draw_colored_polygon(PackedVector2Array([Vector2(ix - 4.0, ground - h + 2.0), Vector2(ix + 4.0, ground - h + 2.0),
				Vector2(ix, ground - h + rng.randf_range(12.0, 28.0))]), ICE)
		# a roller door and a number
		var door := Rect2(x + w * 0.5 - 60.0, ground - 120.0, 120.0, 120.0)
		ci.draw_rect(door, col.darkened(0.35))
		for i in 10:
			ci.draw_line(Vector2(door.position.x, door.position.y + 12.0 * i), Vector2(door.end.x, door.position.y + 12.0 * i), col.darkened(0.5), 2.0)
		ci.draw_rect(Rect2(x + 30.0, ground - h + 30.0, 60.0, 34.0), Color("e0b030"))
		ci.draw_rect(Rect2(x + 40.0, ground - h + 38.0, 10.0, 18.0), INK)
		ci.draw_rect(Rect2(x + 60.0, ground - h + 38.0, 10.0, 18.0), INK)
		# a lamp over the door
		ci.draw_rect(Rect2(x + w * 0.5 - 10.0, ground - 140.0, 20.0, 8.0), INK)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x + w * 0.5 - 8.0, ground - 132.0), Vector2(x + w * 0.5 + 8.0, ground - 132.0),
			Vector2(x + w * 0.5 + 60.0, ground), Vector2(x + w * 0.5 - 60.0, ground)]), Color(1.0, 0.95, 0.7, 0.12))
		x += w + rng.randf_range(10.0, 60.0)
	# the quay: snowy concrete, a kerb with bollards, yellow dock lines, ice patches
	var quay := _c(theme, "road", 0, "8a96a4")
	ci.draw_rect(Rect2(-300.0, ground, full, 900.0), quay)
	ci.draw_rect(Rect2(-300.0, ground, full, 30.0), _c(theme, "pavement", 0, "a8b4c0"))
	ci.draw_rect(Rect2(-300.0, ground + 30.0, full, 6.0), quay.darkened(0.35))
	var bx := -250.0
	while bx < Cfg.stage_width + 300.0:
		ci.draw_rect(Rect2(bx - 9.0, ground + 6.0, 18.0, 22.0), Color("2a2e38"))
		ci.draw_rect(Rect2(bx - 12.0, ground + 4.0, 24.0, 6.0), Color("3a3e48"))
		ci.draw_rect(Rect2(bx - 12.0, ground + 1.0, 24.0, 4.0), SNOW)
		bx += 260.0
	var lx := -300.0
	while lx < Cfg.stage_width + 300.0:
		ci.draw_rect(Rect2(lx, 520.0, 120.0, 6.0), Color(0.95, 0.8, 0.2, 0.7))
		ci.draw_rect(Rect2(lx + 60.0, 650.0, 120.0, 6.0), Color(0.95, 0.8, 0.2, 0.7))
		lx += 240.0
	for i in 500:   # snow lying on the concrete, and grit
		var p := Vector2(rng.randf_range(-300.0, Cfg.stage_width + 300.0), rng.randf_range(ground + 40.0, 900.0))
		if rng.randf() < 0.7:
			ci.draw_rect(Rect2(p, Vector2(rng.randf_range(3.0, 8.0), 2.0)), SNOW.lerp(quay, rng.randf_range(0.0, 0.4)))
		else:
			ci.draw_rect(Rect2(p, Vector2(3.0, 2.0)), quay.darkened(0.2))
	for i in int(Cfg.stage_width / 260.0):   # slippery-looking ice patches and snow drifts
		var p := Vector2(rng.randf_range(-200.0, Cfg.stage_width + 200.0), rng.randf_range(470.0, 700.0))
		if rng.randf() < 0.5:
			ci.draw_colored_polygon(Cfg.ellipse_points(p, rng.randf_range(40.0, 90.0), rng.randf_range(8.0, 14.0), 14), Color(ICE, 0.75))
			ci.draw_line(p + Vector2(-20.0, -2.0), p + Vector2(10.0, -4.0), Color(1, 1, 1, 0.8), 2.0)
		else:
			ci.draw_colored_polygon(Cfg.ellipse_points(p, rng.randf_range(30.0, 70.0), rng.randf_range(6.0, 12.0), 14), SNOW)


# ---------------------------------------------------------------- front

static func front(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 149
	var width := Cfg.stage_width * 1.3 + 300.0
	var dark := _c(theme, "far", 1, "3a4a68").darkened(0.6)
	dark.a = 0.95
	# frozen pipes along the top with icicles and hanging chains
	var x := -200.0
	while x < width:
		var w := rng.randf_range(300.0, 600.0)
		ci.draw_rect(Rect2(x, -60.0, w, 70.0), dark)
		ci.draw_rect(Rect2(x, 4.0, w, 8.0), SNOW.darkened(0.2))
		var ix := x + 10.0
		while ix < x + w - 10.0:
			var len := rng.randf_range(16.0, 60.0)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(ix - 5.0, 10.0), Vector2(ix + 5.0, 10.0), Vector2(ix, 10.0 + len)]), Color(ICE, 0.9))
			ix += rng.randf_range(14.0, 40.0)
		if rng.randf() < 0.5:
			var cx := x + w * 0.5
			var hang := rng.randf_range(80.0, 170.0)
			for k in int(hang / 14.0):
				ci.draw_rect(Rect2(cx - 4.0, 10.0 + k * 14.0, 8.0, 10.0), dark)
		x += w + rng.randf_range(250.0, 700.0)
	# snow drifts along the bottom edge
	var pts := PackedVector2Array()
	var sx := -200.0
	while sx <= width:
		pts.append(Vector2(sx, 760.0 - absf(sin(sx * 0.004)) * 40.0 - absf(sin(sx * 0.013)) * 16.0))
		sx += 50.0
	pts.append(Vector2(width, 1000.0))
	pts.append(Vector2(-200.0, 1000.0))
	ci.draw_colored_polygon(pts, Color(SNOW, 0.95))
