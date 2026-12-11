extends RefCounted
## Two more parallax layers far behind the fight (graphics upgrade 2, 2026-12-11), both
## baked once by main.gd like the rest of the backdrop:
##
##   "clouds" - soft clouds (smoke, mist or storm banks, by region) that drift slowly
##              across the sky by themselves, even while the mech stands still.
##              Baked as one tile that main.gd repeats and slides (main.CLOUD_W).
##   "haze"   - the most distant land: mountain ridges, mesas, volcano cones, ice peaks,
##              a faint far-off skyline. Scrolls at main.HAZE_SCROLL (slower than the
##              far layer) and is washed out towards the sky colour, so it reads as far away.
##
## Both are only made when Audio.extra_effects is on (SETTINGS > EXTRA EFFECTS).

const Cfg = preload("res://scripts/config.gd")

const BASE := 470.0        # the horizon: where the far layer's buildings and hills stand


static func _c(theme: Dictionary, key: String, i: int, fallback: String) -> Color:
	if theme.has(key):
		var v = theme[key]
		return Color(v[i % v.size()] if v is Array else v)
	return Color(fallback)


## The colour of the distant land: the far layer's colour washed out into the sky.
static func _haze_col(theme: Dictionary, row: int) -> Color:
	var sky_low := _c(theme, "sky", 2, "f08a5d")
	var sky_mid := _c(theme, "sky", 1, "6b2f63")
	var far := _c(theme, "far", 0, "3a2f5c")
	var air := sky_mid.lerp(sky_low, 0.55)
	return far.lerp(air, 0.62 if row == 0 else 0.42)


# ================================================================= haze

static func draw_haze(ci: CanvasItem, biome: String, theme: Dictionary, width: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	for row in 2:
		var col := _haze_col(theme, row)
		var x := -200.0
		match biome:
			"city":
				# a faint skyline of very tall towers, further away than the far layer
				while x < width:
					var w := rng.randf_range(40.0, 110.0)
					var h := rng.randf_range(300.0, 470.0) if row == 0 else rng.randf_range(220.0, 400.0)
					ci.draw_rect(Rect2(x, BASE - h, w, h + 300.0), col)
					if rng.randf() < 0.35:   # a spire
						ci.draw_rect(Rect2(x + w * 0.45, BASE - h - 50.0, 4.0, 50.0), col)
					if rng.randf() < 0.25:   # a stepped crown
						ci.draw_rect(Rect2(x + w * 0.15, BASE - h - 16.0, w * 0.7, 16.0), col)
					x += w + rng.randf_range(4.0, 40.0)
			"desert":
				_mesas(ci, rng, col, width, row)
			"ember":
				_peaks(ci, rng, col, width, row, 420.0, Color(0, 0, 0, 0), true)
			"frost":
				_peaks(ci, rng, col, width, row, 440.0, _snow(theme), false)
			"sky":
				_cloud_banks(ci, rng, col, width, row)
			"deep":
				_spires(ci, rng, col.darkened(0.2), width, row)
			"hollow":
				_islands(ci, rng, col, width, row)
			_:
				# suburbs, country, jungle: soft rolling hills
				_hills(ci, rng, col, width, row)


## Rolling hills: a wavy line made of thin columns (cheap to draw, baked once anyway).
static func _hills(ci: CanvasItem, rng: RandomNumberGenerator, col: Color, width: float, row: int) -> void:
	var a := rng.randf_range(0.0, TAU)
	var top := 300.0 if row == 0 else 200.0
	var x := -200.0
	while x < width:
		var h := top * (0.6 + 0.25 * sin(x * 0.0021 + a) + 0.15 * sin(x * 0.0057 + a * 2.0))
		ci.draw_rect(Rect2(x, BASE - h, 8.0, h + 300.0), col)
		x += 8.0


## Pointed mountains (or volcano cones with a flat top and a smoke plume).
static func _peaks(ci: CanvasItem, rng: RandomNumberGenerator, col: Color, width: float, row: int,
		tall: float, cap: Color, volcano: bool) -> void:
	var x := -300.0
	while x < width:
		var w := rng.randf_range(260.0, 520.0)
		var h := rng.randf_range(tall * 0.5, tall) * (1.0 if row == 0 else 0.7)
		var peak := Vector2(x + w * rng.randf_range(0.4, 0.6), BASE - h)
		if volcano and rng.randf() < 0.5:
			var cw := w * 0.09
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x, BASE + 300.0), Vector2(x, BASE),
				peak + Vector2(-cw, 0.0), peak + Vector2(cw, 0.0), Vector2(x + w, BASE), Vector2(x + w, BASE + 300.0)]), col)
			# a lazy plume of smoke drifting up from the crater
			for k in 6:
				var p := peak + Vector2(k * 14.0, -20.0 - k * 26.0)
				ci.draw_circle(p, 12.0 + k * 5.0, Color(col.r, col.g, col.b, 0.35 - k * 0.04))
			# a faint glow in the crater
			ci.draw_rect(Rect2(peak.x - cw, peak.y, cw * 2.0, 4.0), Color(1.0, 0.45, 0.2, 0.55))
		else:
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x, BASE + 300.0), Vector2(x, BASE),
				peak, Vector2(x + w, BASE), Vector2(x + w, BASE + 300.0)]), col)
			if cap.a > 0.0:   # a snowy cap on the peak
				var s := h * 0.22
				var lx := (peak.x - x) / h * s
				var rx := (x + w - peak.x) / h * s
				ci.draw_colored_polygon(PackedVector2Array([peak, peak + Vector2(rx, s), peak + Vector2(0.0, s * 0.8), peak + Vector2(-lx, s)]), cap)
		x += w * rng.randf_range(0.45, 0.8)


static func _snow(theme: Dictionary) -> Color:
	var snow := _c(theme, "sky", 2, "f4f8fc").lerp(Color.WHITE, 0.5)
	snow.a = 0.75
	return snow


## Flat-topped mesas and buttes for the desert.
static func _mesas(ci: CanvasItem, rng: RandomNumberGenerator, col: Color, width: float, row: int) -> void:
	var x := -200.0
	while x < width:
		var w := rng.randf_range(120.0, 360.0)
		var h := rng.randf_range(220.0, 360.0) * (1.0 if row == 0 else 0.75)
		var lip := rng.randf_range(16.0, 40.0)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x, BASE + 300.0), Vector2(x, BASE),
			Vector2(x + lip, BASE - h), Vector2(x + w - lip, BASE - h), Vector2(x + w, BASE), Vector2(x + w, BASE + 300.0)]), col)
		ci.draw_rect(Rect2(x + lip, BASE - h, w - lip * 2.0, 4.0), col.lightened(0.12))
		x += w + rng.randf_range(80.0, 400.0)


## Towering banks of cloud for the skyport (lit edges on top).
static func _cloud_banks(ci: CanvasItem, rng: RandomNumberGenerator, col: Color, width: float, row: int) -> void:
	var x := -200.0
	while x < width:
		var r := rng.randf_range(60.0, 120.0) * (1.0 if row == 0 else 0.75)
		var y := BASE - rng.randf_range(200.0, 340.0) * (1.0 if row == 0 else 0.7)
		ci.draw_circle(Vector2(x, y), r, col)
		ci.draw_rect(Rect2(x - r, y, r * 2.0, BASE + 300.0 - y), col)
		ci.draw_arc(Vector2(x, y), r, PI * 1.1, PI * 1.6, 10, col.lightened(0.15), 4.0)
		x += r * rng.randf_range(0.9, 1.5)


## Rock spires rising from the sea floor.
static func _spires(ci: CanvasItem, rng: RandomNumberGenerator, col: Color, width: float, row: int) -> void:
	var x := -200.0
	while x < width:
		var w := rng.randf_range(40.0, 110.0)
		var h := rng.randf_range(160.0, 420.0) * (1.0 if row == 0 else 0.7)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x, BASE + 300.0), Vector2(x, BASE),
			Vector2(x + w * 0.35, BASE - h), Vector2(x + w * 0.6, BASE - h * 0.92), Vector2(x + w, BASE), Vector2(x + w, BASE + 300.0)]), col)
		x += w + rng.randf_range(40.0, 260.0)


## Floating rock islands in the void, with roots hanging under them.
static func _islands(ci: CanvasItem, rng: RandomNumberGenerator, col: Color, width: float, row: int) -> void:
	var x := -100.0
	while x < width:
		var w := rng.randf_range(80.0, 200.0) * (1.0 if row == 0 else 0.7)
		var y := rng.randf_range(80.0, 330.0)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + w, y),
			Vector2(x + w * 0.7, y + w * 0.45), Vector2(x + w * 0.45, y + w * 0.7), Vector2(x + w * 0.25, y + w * 0.4)]), col)
		ci.draw_rect(Rect2(x, y - 6.0, w, 6.0), col.lightened(0.1))
		for k in 3:
			ci.draw_rect(Rect2(x + w * (0.3 + k * 0.15), y + w * 0.3, 2.0, w * 0.3 + k * 10.0), col)
		# a faint rift-glow under some of them
		if rng.randf() < 0.4:
			ci.draw_circle(Vector2(x + w * 0.45, y + w * 0.5), w * 0.3, Color(0.8, 0.4, 1.0, 0.12))
		x += w + rng.randf_range(120.0, 420.0)


# ================================================================= clouds

## One tile of drifting cloud, CLOUD_W wide (main.gd repeats it and slides it along).
static func draw_clouds(ci: CanvasItem, biome: String, theme: Dictionary, tile_w: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 83
	var sky_low := _c(theme, "sky", 2, "f08a5d")
	var sky_mid := _c(theme, "sky", 1, "6b2f63")
	var day: bool = theme.get("day", false)
	var lit: Color
	var shade: Color
	var count := 7
	var big := 1.0
	match biome:
		"ember":
			lit = Color("5a4440")
			shade = Color("2e2222")      # drifting smoke and ash clouds
			count = 6
			big = 1.4
		"sky":
			lit = sky_low.lerp(Color("c8d0e0"), 0.5)
			shade = sky_mid.darkened(0.35)     # heavy storm cloud
			count = 9
			big = 1.6
		"deep":
			lit = sky_low.lerp(Color("a0f0ff"), 0.4)   # far-off drifting murk in the water
			shade = sky_mid.darkened(0.2)
			count = 5
		"hollow":
			lit = Color("9a5ad0")
			shade = Color("3a1a5a")    # purple rift mist
			count = 6
			big = 1.3
		_:
			if day:
				lit = Color(1.0, 1.0, 1.0)
				shade = sky_low.lerp(Color("b8c8e0"), 0.6)
			else:
				lit = sky_low.lerp(Color.WHITE, 0.25)
				shade = sky_mid.lerp(sky_low, 0.3)
	for i in count:
		# spread evenly over the tile (with a little wobble) so the repeat isn't obvious
		var cx := (float(i) + rng.randf_range(0.1, 0.7)) * tile_w / float(count)
		var cy := rng.randf_range(-320.0, 200.0)
		var w := rng.randf_range(140.0, 280.0) * big
		_puff(ci, Vector2(cx, cy), w, lit, shade, rng)
		# the same cloud again one tile to the left, so it wraps round seamlessly
		if cx + w > tile_w:
			_puff(ci, Vector2(cx - tile_w, cy), w, lit, shade, rng)


## A chunky pixel-art cloud: a flat-bottomed row of round puffs, shaded underneath.
static func _puff(ci: CanvasItem, at: Vector2, w: float, lit: Color, shade: Color, rng: RandomNumberGenerator) -> void:
	var seed_state := rng.state
	var n := 4 + int(w / 70.0)
	for pass_i in 2:
		rng.state = seed_state
		var col := shade if pass_i == 0 else lit
		var dy := 6.0 if pass_i == 0 else 0.0
		for k in n:
			var t := float(k) / float(n - 1)
			var r := w * (0.13 + 0.12 * sin(t * PI)) * rng.randf_range(0.85, 1.15)
			ci.draw_circle(at + Vector2(t * w, dy - r * 0.35), r, col)
		ci.draw_rect(Rect2(at.x - w * 0.05, at.y + dy - 2.0, w * 1.1, w * 0.09), col)


## How see-through the cloud layer is (main.gd sets it on the picture, so overlapping
## puffs don't build up darker patches).
static func cloud_alpha(biome: String, theme: Dictionary) -> float:
	if biome in ["deep", "hollow"]:
		return 0.28
	if theme.get("night", false):
		return 0.42
	return 0.75 if theme.get("day", false) else 0.55
