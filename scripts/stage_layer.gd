extends Node2D
## One layer of the street backdrop. main.gd creates three of these:
##   "sky"  - sunset gradient, pinned to the camera
##   "far"  - distant skyline, scrolls slowly (parallax)
##   "near" - building fronts, pavement and road, fixed in the world
## Everything is drawn once with shapes (Godot remembers the drawing), so it costs
## almost nothing per frame.

const Cfg = preload("res://scripts/config.gd")

var kind := "sky"
## Colours for this stage (from stages.gd). Missing keys fall back to stage 1.
var theme := {}
var stage_name := ""
## "city" (stages 1-6) or a biome drawn by biome_art.gd: suburbs, country, desert, jungle.
var biome := "city"

const BiomeArt = preload("res://scripts/biome_art.gd")


func _c(key: String, i: int, fallback: String) -> Color:
	if theme.has(key):
		var v = theme[key]
		return Color(v[i] if v is Array else v)
	return Color(fallback)


func _draw() -> void:
	if biome != "city":
		match kind:
			"sky":
				_draw_sky()
			"far":
				BiomeArt.draw_far(self, biome, theme)
			"near":
				BiomeArt.draw_near(self, biome, theme)
				_draw_boss_sign()
		return
	match kind:
		"sky":
			_draw_sky()
		"far":
			_draw_far()
		"near":
			_draw_near()


# ---------------------------------------------------------------- sky

func _draw_sky() -> void:
	# Banded sunset (hard colour steps, like an old console palette)
	var top := _c("sky", 0, "141838")
	var mid := _c("sky", 1, "6b2f63")
	var horizon := _c("sky", 2, "f08a5d")
	var moon: bool = theme.get("moon", false)
	var bands := 14
	var y0 := -400.0
	var y1 := 470.0
	var h := (y1 - y0) / float(bands)
	for i in bands:
		var t := float(i) / float(bands - 1)
		var col := top.lerp(mid, t * 2.0) if t < 0.5 else mid.lerp(horizon, (t - 0.5) * 2.0)
		draw_rect(Rect2(-300.0, y0 + i * h, 2600.0, h + 1.0), col)

	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	if theme.get("day", false):
		# a daytime sky: a high sun and fluffy white clouds, no stars
		var day_sun := _c("sun", 0, "fff8d0")
		draw_circle(Vector2(1500.0, -120.0), 110.0, Color(day_sun.r, day_sun.g, day_sun.b, 0.25))
		draw_circle(Vector2(1500.0, -120.0), 70.0, day_sun)
		for i in 9:
			var cp := Vector2(rng.randf_range(-250.0, 2200.0), rng.randf_range(-300.0, 250.0))
			var cw := rng.randf_range(90.0, 180.0)
			for k in 4:
				draw_circle(cp + Vector2(k * cw * 0.3, -sin(k * 1.1) * 18.0), cw * 0.22, Color(1.0, 1.0, 1.0, 0.85))
			draw_rect(Rect2(cp.x - cw * 0.15, cp.y, cw * 1.2, cw * 0.18), Color(1.0, 1.0, 1.0, 0.85))
			draw_rect(Rect2(cp.x - cw * 0.15, cp.y + cw * 0.14, cw * 1.2, 4.0), Color(0.8, 0.88, 1.0, 0.8))
		return

	# stars in the dark part
	for i in (140 if moon else 60):
		var p := Vector2(rng.randf_range(-300.0, 2300.0), rng.randf_range(-400.0, 220.0 if moon else 120.0))
		var s := 2.0 if rng.randf() < 0.8 else 4.0
		draw_rect(Rect2(p, Vector2(s, s)), Color(1.0, 0.95, 0.85, rng.randf_range(0.3, 0.9)))

	# big setting sun with stripes cut through it
	var sun_col := _c("sun", 0, "ffcf6a")
	if moon:
		var mp := Vector2(1000.0, 90.0)
		draw_circle(mp, 70.0, Color(sun_col.r, sun_col.g, sun_col.b, 0.15))
		draw_circle(mp, 46.0, sun_col)
		draw_circle(mp + Vector2(14.0, -6.0), 10.0, sun_col.darkened(0.12))
		draw_circle(mp + Vector2(-16.0, 14.0), 7.0, sun_col.darkened(0.12))
		return
	var sun := Vector2(900.0, 330.0)
	draw_circle(sun, 120.0, Color(sun_col.r, sun_col.g, sun_col.b, 0.25))
	draw_circle(sun, 90.0, sun_col)
	for i in 5:
		var sy := sun.y + 10.0 + i * 16.0
		draw_rect(Rect2(sun.x - 100.0, sy, 200.0, 3.0 + i * 1.5), horizon.lerp(mid, 0.3))

	# long thin clouds
	for c in [[Vector2(150, 150), 260.0], [Vector2(620, 90), 340.0], [Vector2(1180, 200), 300.0], [Vector2(1650, 120), 260.0]]:
		var cp: Vector2 = c[0]
		var cw: float = c[1]
		draw_rect(Rect2(cp, Vector2(cw, 10.0)), Color(1.0, 0.7, 0.6, 0.35))
		draw_rect(Rect2(cp + Vector2(40.0, -8.0), Vector2(cw * 0.5, 8.0)), Color(1.0, 0.75, 0.65, 0.3))


# ---------------------------------------------------------------- far skyline

func _draw_far() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var base := 470.0
	# a hazy back row, then the main row
	for row in 2:
		var x := -100.0
		var col := _c("far", 0, "3a2f5c") if row == 0 else _c("far", 1, "262449")
		var lit := Color(1.0, 0.82, 0.48, 0.45 if row == 0 else 0.75)
		while x < 3200.0:
			var w := rng.randf_range(60.0, 140.0)
			var h := rng.randf_range(160.0, 360.0) if row == 0 else rng.randf_range(110.0, 300.0)
			draw_rect(Rect2(x, base - h, w, h + 400.0), col)
			# rooftop bits: antenna, water tower or a stepped top
			var roll := rng.randf()
			if roll < 0.3:
				draw_rect(Rect2(x + w * 0.5, base - h - 40.0, 3.0, 40.0), col)
				draw_rect(Rect2(x + w * 0.5 - 1.0, base - h - 42.0, 5.0, 4.0), Color(1.0, 0.3, 0.3, 0.9))
			elif roll < 0.5:
				draw_rect(Rect2(x + 10.0, base - h - 24.0, 26.0, 18.0), col)
				draw_rect(Rect2(x + 14.0, base - h - 6.0, 3.0, 6.0), col)
				draw_rect(Rect2(x + 29.0, base - h - 6.0, 3.0, 6.0), col)
			elif roll < 0.7:
				draw_rect(Rect2(x + w * 0.2, base - h - 20.0, w * 0.6, 20.0), col)
			# windows in a neat grid
			var wy := base - h + 14.0
			while wy < base - 10.0:
				var wx := x + 8.0
				while wx < x + w - 12.0:
					if rng.randf() < 0.3:
						draw_rect(Rect2(wx, wy, 6.0, 8.0), lit)
					wx += 14.0
				wy += 18.0
			x += w + rng.randf_range(0.0, 12.0)


# ---------------------------------------------------------------- near street

func _draw_near() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var ground := Cfg.SIDEWALK_TOP
	var palette := []
	for i in 5:
		palette.append(_c("buildings", i, ["6d4c5c", "4f6a7a", "7a6a4f", "5c4f7a", "4f7a62"][i]))
	var road := _c("road", 0, "34343f")
	var pave := _c("pavement", 0, "8d8a96")
	var neon := [Color("ff4fd8"), Color("4ff0ff"), Color("ffe14f"), Color("7dff6a")]
	var outline := Color(0.06, 0.05, 0.1)

	# building fronts
	var x := 0.0
	while x < Cfg.STAGE_WIDTH + 200.0:
		var w := rng.randf_range(260.0, 420.0)
		var h := rng.randf_range(230.0, 330.0)
		var col: Color = palette[rng.randi() % palette.size()]
		draw_rect(Rect2(x, ground - h, w, h), col)
		# brick texture: short dark dashes
		for i in int(w * h / 1800.0):
			var bx := x + rng.randf_range(4.0, w - 20.0)
			var by := ground - h + rng.randf_range(20.0, h - 110.0)
			draw_rect(Rect2(bx, by, 14.0, 3.0), col.darkened(0.12))
		# side shading and roof ledge
		draw_rect(Rect2(x + w - 10.0, ground - h, 10.0, h), col.darkened(0.25))
		draw_rect(Rect2(x - 4.0, ground - h - 6.0, w + 8.0, 16.0), col.darkened(0.35))
		draw_rect(Rect2(x - 4.0, ground - h - 6.0, w + 8.0, 4.0), col.lightened(0.15))
		# rooftop: water tank or air-con boxes
		if rng.randf() < 0.5:
			var tx := x + rng.randf_range(30.0, w - 80.0)
			draw_rect(Rect2(tx, ground - h - 56.0, 48.0, 40.0), Color("5a3b2a"))
			draw_rect(Rect2(tx, ground - h - 56.0, 48.0, 6.0), Color("7a5238"))
			draw_rect(Rect2(tx + 6.0, ground - h - 16.0, 4.0, 10.0), outline)
			draw_rect(Rect2(tx + 38.0, ground - h - 16.0, 4.0, 10.0), outline)
		else:
			var ax := x + rng.randf_range(20.0, w - 60.0)
			Cfg.shaded_box(self, Rect2(ax, ground - h - 26.0, 40.0, 20.0), Color("8d8a96"))

		# windows with frames, sills and the odd curtain
		var cols := int(w / 70.0)
		var rows := int((h - 186.0) / 70.0) + 1
		for r in rows:
			for c in cols:
				var wx := x + (w - cols * 70.0) * 0.5 + 17.0 + c * 70.0
				var wy := ground - h + 40.0 + r * 70.0
				var lit := rng.randf() < 0.45
				draw_rect(Rect2(wx - 3.0, wy - 3.0, 42.0, 52.0), col.darkened(0.4))
				draw_rect(Rect2(wx, wy, 36.0, 46.0), Color("ffd98a") if lit else Color("1e2238"))
				if lit:
					draw_rect(Rect2(wx, wy, 36.0, 10.0), Color("ffefb8"))
					if rng.randf() < 0.4:
						draw_rect(Rect2(wx, wy, 12.0, 46.0), Color("c45a5a"))
				else:
					draw_line(Vector2(wx + 6.0, wy + 36.0), Vector2(wx + 26.0, wy + 8.0), Color(1.0, 1.0, 1.0, 0.12), 3.0)
				draw_line(Vector2(wx + 18.0, wy), Vector2(wx + 18.0, wy + 46.0), col.darkened(0.4), 2.0)
				draw_rect(Rect2(wx - 5.0, wy + 46.0, 46.0, 5.0), col.lightened(0.2))

		# fire escape on some buildings
		if rng.randf() < 0.4 and rows >= 2:
			var fx := x + w - 110.0
			for r in rows:
				var fy := ground - h + 92.0 + r * 70.0
				draw_rect(Rect2(fx, fy, 80.0, 4.0), outline)
				draw_line(Vector2(fx, fy - 18.0), Vector2(fx + 80.0, fy - 18.0), outline, 2.0)
				for k in 9:
					draw_line(Vector2(fx + k * 10.0, fy - 18.0), Vector2(fx + k * 10.0, fy), outline, 1.0)
				if r < rows - 1:
					draw_line(Vector2(fx + 10.0, fy), Vector2(fx + 60.0, fy + 70.0), outline, 3.0)

		# shop front: door, window, awning, glowing sign
		var door_x := x + w * 0.5 - 24.0
		draw_rect(Rect2(door_x - 4.0, ground - 80.0, 56.0, 80.0), col.darkened(0.45))
		draw_rect(Rect2(door_x, ground - 76.0, 48.0, 76.0), Color("2b2018"))
		draw_rect(Rect2(door_x + 6.0, ground - 70.0, 36.0, 30.0), Color("ffd98a", 0.5))
		var shop_w := minf(110.0, w * 0.5 - 50.0)
		if shop_w > 50.0:
			draw_rect(Rect2(x + 24.0, ground - 74.0, shop_w, 56.0), Color("1e2238"))
			draw_rect(Rect2(x + 24.0, ground - 74.0, shop_w, 56.0), col.darkened(0.45), false, 4.0)
			draw_rect(Rect2(x + 30.0, ground - 40.0, shop_w * 0.4, 16.0), Color("ffd98a", 0.35))
		var awning := Color("c94f4f") if rng.randf() < 0.5 else Color("e0a63a")
		draw_rect(Rect2(x + 14.0, ground - 102.0, w - 28.0, 22.0), awning)
		var sx2 := x + 14.0
		while sx2 < x + w - 28.0:
			draw_rect(Rect2(sx2, ground - 102.0, 14.0, 22.0), awning.lightened(0.25))
			sx2 += 28.0
		draw_rect(Rect2(x + 14.0, ground - 80.0, w - 28.0, 4.0), awning.darkened(0.4))
		var sign_col: Color = neon[rng.randi() % neon.size()]
		var sign_w := rng.randf_range(80.0, 140.0)
		var sign_x := x + rng.randf_range(20.0, w - sign_w - 20.0)
		draw_rect(Rect2(sign_x - 6.0, ground - 142.0, sign_w + 12.0, 32.0), Color(sign_col.r, sign_col.g, sign_col.b, 0.18))
		draw_rect(Rect2(sign_x, ground - 136.0, sign_w, 20.0), Color("1a1426"))
		draw_rect(Rect2(sign_x, ground - 136.0, sign_w, 20.0), sign_col, false, 3.0)
		var dash := sign_x + 10.0
		while dash < sign_x + sign_w - 14.0:
			draw_rect(Rect2(dash, ground - 129.0, rng.randf_range(6.0, 14.0), 6.0), sign_col)
			dash += 18.0
		x += w + rng.randf_range(0.0, 8.0)

	var full_w := Cfg.STAGE_WIDTH + 600.0

	# pavement: slabs, curb with a shadow underneath
	draw_rect(Rect2(-300.0, ground, full_w, 60.0), pave)
	draw_rect(Rect2(-300.0, ground, full_w, 4.0), pave.darkened(0.25))
	var px := -300.0
	while px < Cfg.STAGE_WIDTH + 300.0:
		draw_line(Vector2(px, ground), Vector2(px - 18.0, ground + 58.0), Color(0.0, 0.0, 0.0, 0.18), 2.0)
		px += 90.0
	draw_line(Vector2(-300.0, ground + 30.0), Vector2(Cfg.STAGE_WIDTH + 300.0, ground + 30.0), Color(0.0, 0.0, 0.0, 0.1), 2.0)
	draw_rect(Rect2(-300.0, ground + 58.0, full_w, 6.0), Color("c9c6d2"))
	draw_rect(Rect2(-300.0, ground + 64.0, full_w, 8.0), Color("24242d"))

	# road: asphalt with speckles, lane markings, manholes, cracks and puddles
	draw_rect(Rect2(-300.0, ground + 72.0, full_w, 700.0), road)
	for i in 900:
		var p := Vector2(rng.randf_range(-300.0, Cfg.STAGE_WIDTH + 300.0), rng.randf_range(ground + 76.0, 760.0))
		draw_rect(Rect2(p, Vector2(3.0, 2.0)), road.lightened(0.08) if rng.randf() < 0.5 else road.darkened(0.15))
	var lx := -300.0
	while lx < Cfg.STAGE_WIDTH + 300.0:
		draw_rect(Rect2(lx, 560.0, 90.0, 6.0), Color(1.0, 1.0, 1.0, 0.5))
		draw_rect(Rect2(lx + 40.0, 650.0, 90.0, 6.0), Color(1.0, 1.0, 1.0, 0.5))
		lx += 170.0
	var mx := 300.0
	while mx < Cfg.STAGE_WIDTH:
		var mp := Vector2(mx + rng.randf_range(-60.0, 60.0), rng.randf_range(500.0, 690.0))
		match rng.randi() % 3:
			0:   # manhole
				draw_colored_polygon(Cfg.ellipse_points(mp, 30.0, 10.0, 16), Color("22222a"))
				draw_colored_polygon(Cfg.ellipse_points(mp, 26.0, 8.0, 16), Color("4a4a56"))
				draw_line(mp - Vector2(18.0, 0.0), mp + Vector2(18.0, 0.0), Color("22222a"), 2.0)
			1:   # crack
				draw_polyline(PackedVector2Array([mp, mp + Vector2(20, 6), mp + Vector2(34, 2), mp + Vector2(52, 10)]), Color("1e1e26"), 2.0)
			2:   # puddle reflecting the sunset
				draw_colored_polygon(Cfg.ellipse_points(mp, 44.0, 9.0, 16), Color(0.45, 0.32, 0.5, 0.6))
				draw_rect(Rect2(mp.x - 20.0, mp.y - 2.0, 24.0, 2.0), Color(1.0, 0.7, 0.5, 0.5))
		mx += rng.randf_range(260.0, 420.0)

	# street lamps along the pavement edge, with a pool of light on the ground
	var lamp_x := 150.0
	while lamp_x < Cfg.STAGE_WIDTH:
		var base := Vector2(lamp_x, ground + 54.0)
		draw_colored_polygon(Cfg.ellipse_points(base + Vector2(30.0, 60.0), 120.0, 34.0, 20), Color("403d46"))
		draw_rect(Rect2(base.x - 4.0, base.y - 230.0, 8.0, 230.0), Color("2c2f36"))
		draw_rect(Rect2(base.x - 8.0, base.y - 10.0, 16.0, 10.0), Color("2c2f36"))
		draw_rect(Rect2(base.x - 4.0, base.y - 230.0, 46.0, 6.0), Color("2c2f36"))
		draw_rect(Rect2(base.x + 26.0, base.y - 226.0, 22.0, 10.0), Color("454a54"))
		draw_circle(Vector2(base.x + 37.0, base.y - 212.0), 22.0, Color(1.0, 0.85, 0.5, 0.25))
		draw_rect(Rect2(base.x + 28.0, base.y - 216.0, 18.0, 5.0), Color("fff2c0"))
		lamp_x += 620.0

	_draw_boss_sign()


## The sign at the far end of every stage.
func _draw_boss_sign() -> void:
	var ground := Cfg.SIDEWALK_TOP
	var sx := Cfg.STAGE_WIDTH - 420.0
	draw_rect(Rect2(sx + 20.0, ground - 190.0, 10.0, 190.0), Color("2b2018"))
	draw_rect(Rect2(sx + 270.0, ground - 190.0, 10.0, 190.0), Color("2b2018"))
	Cfg.shaded_box(self, Rect2(sx, ground - 230.0, 300.0, 70.0), Color("e0a63a"))
	draw_string(ThemeDB.fallback_font, Vector2(sx + 14.0, ground - 184.0), "DANGER: BOSS!", HORIZONTAL_ALIGNMENT_LEFT, 272, 32, Color("2b2018"))
