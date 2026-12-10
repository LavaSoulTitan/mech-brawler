extends RefCounted
## Backdrops for the stages outside the city (7-12): suburbs, country, desert and
## jungle. stage_layer.gd calls these from its own _draw (so `ci` is the layer
## being drawn), and main.gd bakes the result once into a picture, so all these
## shapes cost nothing per frame.
##
## Everything is flat shapes in the same placeholder style as the city. Colours
## come from the stage's theme in stages.gd, so a stage can be restyled by changing
## its theme (or this file can later be swapped for painted art).
##
## Layout (world units): the "far" layer is a distant horizon around y 470 that
## scrolls slowly; the "near" layer is the back of the street (y < 400) and the
## ground the robots fight on (lanes 470-680, drawn down to 940 for tall screens).

const Cfg = preload("res://scripts/config.gd")

const INK := Color(0.06, 0.05, 0.1)
const FrostArt = preload("res://scripts/frost_art.gd")
const EmberArt = preload("res://scripts/ember_art.gd")
const SkyArt = preload("res://scripts/sky_art.gd")
const DeepArt = preload("res://scripts/deep_art.gd")
const HollowArt = preload("res://scripts/hollow_art.gd")


static func _c(theme: Dictionary, key: String, i: int, fallback: String) -> Color:
	if theme.has(key):
		var v = theme[key]
		return Color(v[i % v.size()] if v is Array else v)
	return Color(fallback)


# ================================================================= far layer

static func draw_far(ci: CanvasItem, biome: String, theme: Dictionary) -> void:
	if biome == "frost":
		FrostArt.far(ci, theme)   # (Frostbite Harbour has its own file)
		return
	if biome == "ember":
		EmberArt.far(ci, theme)
		return
	if biome == "sky":
		SkyArt.far(ci, theme)
		return
	if biome == "deep":
		DeepArt.far(ci, theme)
		return
	if biome == "hollow":
		HollowArt.far(ci, theme)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var back := _c(theme, "far", 0, "7aa86a")
	var front := _c(theme, "far", 1, "5a8a55")
	var base := 470.0
	match biome:
		"suburbs", "country":
			# two rows of rolling hills, with little trees (and far-off farms or rooftops)
			_hills(ci, rng, base - 60.0, 90.0, back, 0.006)
			_hills(ci, rng, base - 10.0, 70.0, front, 0.009)
			var x := -60.0
			while x < 3400.0:
				var y := base - 20.0 - rng.randf_range(10.0, 60.0)
				if rng.randf() < 0.55:
					ci.draw_circle(Vector2(x, y), rng.randf_range(10.0, 18.0), front.darkened(0.2))
				elif biome == "suburbs":
					var w := rng.randf_range(30.0, 46.0)
					ci.draw_rect(Rect2(x, y - 14.0, w, 26.0), back.lightened(0.35))
					ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 4, y - 14), Vector2(x + w + 4, y - 14), Vector2(x + w * 0.5, y - 30)]), Color("8a4a3a"))
				else:
					# a far-off windmill or silo
					if rng.randf() < 0.5:
						ci.draw_rect(Rect2(x, y - 40.0, 6.0, 52.0), back.darkened(0.35))
						for a in 4:
							var ang := a * PI * 0.5 + 0.4
							ci.draw_line(Vector2(x + 3, y - 40), Vector2(x + 3, y - 40) + Vector2(cos(ang), sin(ang)) * 22.0, back.darkened(0.35), 3.0)
					else:
						ci.draw_rect(Rect2(x, y - 34.0, 18.0, 46.0), back.darkened(0.25))
						ci.draw_colored_polygon(Cfg.ellipse_points(Vector2(x + 9, y - 34), 9.0, 6.0, 10), back.darkened(0.25))
				x += rng.randf_range(70.0, 160.0)
			ci.draw_rect(Rect2(-100.0, base + 10.0, 3600.0, 500.0), front)
		"desert":
			# mesas and buttes, flat-topped, with striped rock layers
			var x := -100.0
			while x < 3400.0:
				var w := rng.randf_range(120.0, 320.0)
				var h := rng.randf_range(80.0, 230.0)
				var col := back if rng.randf() < 0.5 else front
				var top := base - h
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x, base + 20), Vector2(x + 20, top), Vector2(x + w - 24, top), Vector2(x + w, base + 20)]), col)
				for k in 3:
					ci.draw_rect(Rect2(x + 14.0, top + 20.0 + k * h * 0.25, w - 30.0, 4.0), col.darkened(0.12))
				ci.draw_rect(Rect2(x + 20.0, top, w - 44.0, 5.0), col.lightened(0.15))
				x += w + rng.randf_range(40.0, 260.0)
			# far dunes
			_hills(ci, rng, base, 40.0, _c(theme, "pavement", 0, "e0bc78").darkened(0.08), 0.01)
			ci.draw_rect(Rect2(-100.0, base + 20.0, 3600.0, 500.0), _c(theme, "pavement", 0, "e0bc78").darkened(0.08))
		"jungle":
			# layers of tree tops; a river glinting at the bottom
			for row in 3:
				var col := back.lerp(front, row / 2.0).darkened(0.1 * row)
				var x := -100.0
				var y := base - 210.0 + row * 70.0
				while x < 3400.0:
					var r := rng.randf_range(36.0, 70.0)
					ci.draw_circle(Vector2(x, y + rng.randf_range(-20.0, 20.0)), r, col)
					x += r * rng.randf_range(0.9, 1.4)
				ci.draw_rect(Rect2(-100.0, y, 3600.0, 600.0), col)
			ci.draw_rect(Rect2(-100.0, base - 12.0, 3600.0, 40.0), Color("3f8aa0"))
			for i in 120:
				ci.draw_rect(Rect2(rng.randf_range(-100.0, 3400.0), rng.randf_range(base - 10.0, base + 22.0), rng.randf_range(10.0, 30.0), 2.0), Color(1, 1, 1, 0.35))
			ci.draw_rect(Rect2(-100.0, base + 28.0, 3600.0, 500.0), front.darkened(0.3))


## A strip of rolling hills from y `top` to well below, `amp` tall.
static func _hills(ci: CanvasItem, rng: RandomNumberGenerator, top: float, amp: float, col: Color, freq: float) -> void:
	var pts := PackedVector2Array()
	var phase := rng.randf() * TAU
	var x := -100.0
	while x <= 3500.0:
		pts.append(Vector2(x, top - amp * 0.5 - sin(x * freq + phase) * amp * 0.5 - sin(x * freq * 2.7) * amp * 0.15))
		x += 40.0
	pts.append(Vector2(3500.0, top + 400.0))
	pts.append(Vector2(-100.0, top + 400.0))
	ci.draw_colored_polygon(pts, col)


# ================================================================= near layer

static func draw_near(ci: CanvasItem, biome: String, theme: Dictionary) -> void:
	if biome == "frost":
		FrostArt.near(ci, theme)
		return
	if biome == "ember":
		EmberArt.near(ci, theme)
		return
	if biome == "sky":
		SkyArt.near(ci, theme)
		return
	if biome == "deep":
		DeepArt.near(ci, theme)
		return
	if biome == "hollow":
		HollowArt.near(ci, theme)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	match biome:
		"suburbs": _near_suburbs(ci, rng, theme)
		"country": _near_country(ci, rng, theme)
		"desert": _near_desert(ci, rng, theme)
		"jungle": _near_jungle(ci, rng, theme)


static func _full_w() -> float:
	return Cfg.stage_width + 600.0


# ---------------------------------------------------------------- suburbs

static func _near_suburbs(ci: CanvasItem, rng: RandomNumberGenerator, theme: Dictionary) -> void:
	var ground := Cfg.SIDEWALK_TOP
	var grass := _c(theme, "grass", 0, "5fae48")
	# houses with pitched roofs, set back behind their front lawns
	var x := -100.0
	while x < Cfg.stage_width + 200.0:
		var w := rng.randf_range(260.0, 360.0)
		var h := rng.randf_range(120.0, 170.0)
		var wall := _c(theme, "buildings", rng.randi(), "e8d8b0")
		var roof := _c(theme, "roof", rng.randi(), "a04a3a")
		var base := ground - 40.0
		Cfg.shaded_box(ci, Rect2(x, base - h, w, h), wall)
		for k in int(h / 12.0):   # siding boards
			ci.draw_line(Vector2(x + 2.0, base - h + 8.0 + k * 12.0), Vector2(x + w - 6.0, base - h + 8.0 + k * 12.0), wall.darkened(0.08), 1.0)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 20, base - h), Vector2(x + w + 20, base - h), Vector2(x + w * 0.5, base - h - 90)]), roof)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x + w * 0.5, base - h - 90), Vector2(x + w + 20, base - h), Vector2(x + w * 0.5, base - h)]), roof.darkened(0.15))
		ci.draw_line(Vector2(x - 20, base - h), Vector2(x + w + 20, base - h), INK, 2.0)
		if rng.randf() < 0.6:   # chimney
			Cfg.shaded_box(ci, Rect2(x + w * 0.7, base - h - 80.0, 22.0, 50.0), Color("8a4a3a"))
		# windows with shutters, a front door, maybe a garage
		for k in 2:
			var wx := x + 30.0 + k * (w * 0.5)
			Cfg.shaded_box(ci, Rect2(wx, base - h + 30.0, 44.0, 40.0), Color("9fd0ff"))
			ci.draw_line(Vector2(wx + 22.0, base - h + 30.0), Vector2(wx + 22.0, base - h + 70.0), Color.WHITE, 2.0)
			ci.draw_rect(Rect2(wx - 10.0, base - h + 30.0, 8.0, 40.0), roof.darkened(0.2))
			ci.draw_rect(Rect2(wx + 46.0, base - h + 30.0, 8.0, 40.0), roof.darkened(0.2))
		Cfg.shaded_box(ci, Rect2(x + w * 0.5 - 18.0, base - 64.0, 36.0, 64.0), roof.darkened(0.3))
		ci.draw_circle(Vector2(x + w * 0.5 + 10.0, base - 32.0), 3.0, Color("ffcf3a"))
		if rng.randf() < 0.5 and w > 300.0:
			Cfg.shaded_box(ci, Rect2(x + w - 110.0, base - 70.0, 96.0, 70.0), wall.darkened(0.1))
			for k in 5:
				ci.draw_line(Vector2(x + w - 108.0, base - 60.0 + k * 13.0), Vector2(x + w - 16.0, base - 60.0 + k * 13.0), wall.darkened(0.25), 2.0)
		# a tree between houses
		var tx := x + w + rng.randf_range(10.0, 30.0)
		Cfg.shaded_box(ci, Rect2(tx - 8.0, base - 110.0, 16.0, 110.0), Color("6a4a2a"))
		for k in 4:
			ci.draw_circle(Vector2(tx + rng.randf_range(-30.0, 30.0), base - 140.0 + rng.randf_range(-30.0, 20.0)), rng.randf_range(30.0, 44.0), grass.darkened(0.25 + rng.randf() * 0.1))
		x += w + rng.randf_range(50.0, 90.0)
	# front lawns and hedges, then the pavement and the road
	ci.draw_rect(Rect2(-300.0, ground - 40.0, _full_w(), 60.0), grass)
	for i in 500:
		var p := Vector2(rng.randf_range(-300.0, Cfg.stage_width + 300.0), rng.randf_range(ground - 38.0, ground + 16.0))
		ci.draw_rect(Rect2(p, Vector2(2.0, 4.0)), grass.darkened(0.15) if rng.randf() < 0.5 else grass.lightened(0.12))
	var hx := 0.0
	while hx < Cfg.stage_width + 200.0:
		var hw := rng.randf_range(80.0, 160.0)
		ci.draw_rect(Rect2(hx, ground - 30.0, hw, 30.0), grass.darkened(0.3))
		for k in int(hw / 14.0):
			ci.draw_circle(Vector2(hx + 7.0 + k * 14.0, ground - 30.0), 8.0, grass.darkened(0.3))
		hx += hw + rng.randf_range(120.0, 260.0)
	_pavement_and_road(ci, rng, theme, ground + 20.0, true)
	# a basketball hoop and some street signs
	var sx := 600.0
	while sx < Cfg.stage_width:
		Cfg.shaded_box(ci, Rect2(sx, ground - 160.0, 8.0, 180.0), Color("6e7682"))
		if rng.randf() < 0.5:
			Cfg.shaded_box(ci, Rect2(sx - 30.0, ground - 190.0, 68.0, 44.0), Color("f2f0e8"))
			ci.draw_rect(Rect2(sx - 8.0, ground - 160.0, 26.0, 4.0), Color("e04a40"))
		else:
			Cfg.shaded_box(ci, Rect2(sx - 22.0, ground - 180.0, 52.0, 24.0), Color("3f9a3a"))
			ci.draw_rect(Rect2(sx - 16.0, ground - 172.0, 40.0, 3.0), Color.WHITE)
		sx += rng.randf_range(700.0, 1000.0)


## A pavement strip at y `top` (with a kerb), then a road with lane markings.
static func _pavement_and_road(ci: CanvasItem, rng: RandomNumberGenerator, theme: Dictionary, top: float, markings: bool) -> void:
	var pave := _c(theme, "pavement", 0, "b8b4aa")
	var road := _c(theme, "road", 0, "3f4148")
	ci.draw_rect(Rect2(-300.0, top, _full_w(), 40.0), pave)
	var px := -300.0
	while px < Cfg.stage_width + 300.0:
		ci.draw_line(Vector2(px, top), Vector2(px - 12.0, top + 38.0), Color(0, 0, 0, 0.15), 2.0)
		px += 80.0
	ci.draw_rect(Rect2(-300.0, top + 38.0, _full_w(), 6.0), pave.lightened(0.2))
	ci.draw_rect(Rect2(-300.0, top + 44.0, _full_w(), 8.0), pave.darkened(0.5))
	ci.draw_rect(Rect2(-300.0, top + 52.0, _full_w(), 700.0), road)
	for i in 700:
		var p := Vector2(rng.randf_range(-300.0, Cfg.stage_width + 300.0), rng.randf_range(top + 56.0, 760.0))
		ci.draw_rect(Rect2(p, Vector2(3.0, 2.0)), road.lightened(0.08) if rng.randf() < 0.5 else road.darkened(0.15))
	if markings:
		var lx := -300.0
		while lx < Cfg.stage_width + 300.0:
			ci.draw_rect(Rect2(lx, 590.0, 80.0, 6.0), Color(1.0, 0.95, 0.6, 0.6))
			lx += 160.0


# ---------------------------------------------------------------- country

static func _near_country(ci: CanvasItem, rng: RandomNumberGenerator, theme: Dictionary) -> void:
	var ground := Cfg.SIDEWALK_TOP
	var grass := _c(theme, "grass", 0, "7ab850")
	var field := _c(theme, "field", 0, "e0c060")
	# a wheat field with rows, and the odd big tree or farm building behind it
	ci.draw_rect(Rect2(-300.0, ground - 120.0, _full_w(), 120.0), field)
	for k in 8:
		var y := ground - 116.0 + k * 15.0
		ci.draw_line(Vector2(-300.0, y), Vector2(Cfg.stage_width + 300.0, y), field.darkened(0.12), 2.0)
	for i in 900:
		var p := Vector2(rng.randf_range(-300.0, Cfg.stage_width + 300.0), rng.randf_range(ground - 120.0, ground - 4.0))
		ci.draw_line(p, p + Vector2(0.0, -8.0), field.lightened(0.15) if rng.randf() < 0.5 else field.darkened(0.2), 2.0)
	var x := 100.0
	while x < Cfg.stage_width + 200.0:
		match rng.randi() % 3:
			0:   # a red barn
				var w := 180.0
				var bx := x
				var by := ground - 120.0
				var red := _c(theme, "buildings", 0, "b03a2a")
				Cfg.shaded_box(ci, Rect2(bx, by - 120.0, w, 120.0), red)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(bx - 12, by - 120), Vector2(bx + w + 12, by - 120), Vector2(bx + w - 30, by - 175), Vector2(bx + 30, by - 175)]), red.darkened(0.3))
				Cfg.shaded_box(ci, Rect2(bx + 55.0, by - 80.0, 70.0, 80.0), red.darkened(0.2))
				ci.draw_line(Vector2(bx + 55, by - 80), Vector2(bx + 125, by), Color("f2f0e8"), 4.0)
				ci.draw_line(Vector2(bx + 125, by - 80), Vector2(bx + 55, by), Color("f2f0e8"), 4.0)
				ci.draw_rect(Rect2(bx + 70.0, by - 108.0, 40.0, 20.0), Color("f2f0e8"))
			1:   # a silo
				var sx := x
				var gy := ground - 120.0
				Cfg.shaded_box(ci, Rect2(sx, gy - 200.0, 60.0, 200.0), Color("9aa3ad"))
				ci.draw_colored_polygon(Cfg.ellipse_points(Vector2(sx + 30.0, gy - 200.0), 32.0, 22.0, 16), Color("6e7682"))
				for k in 6:
					ci.draw_line(Vector2(sx, gy - 30.0 - k * 30.0), Vector2(sx + 60.0, gy - 30.0 - k * 30.0), Color("6e7682"), 2.0)
			2:   # a big round tree
				var tx := x
				var gy2 := ground - 110.0
				Cfg.shaded_box(ci, Rect2(tx - 12.0, gy2 - 120.0, 24.0, 120.0), Color("6a4a2a"))
				for k in 6:
					ci.draw_circle(Vector2(tx + rng.randf_range(-50.0, 50.0), gy2 - 160.0 + rng.randf_range(-40.0, 30.0)), rng.randf_range(36.0, 54.0), grass.darkened(0.2 + rng.randf() * 0.15))
		x += rng.randf_range(420.0, 700.0)
	# a grass verge with a wooden fence, then the dirt farm track
	ci.draw_rect(Rect2(-300.0, ground - 10.0, _full_w(), 70.0), grass)
	var fx := -300.0
	while fx < Cfg.stage_width + 300.0:
		Cfg.shaded_box(ci, Rect2(fx, ground - 50.0, 10.0, 54.0), Color("8a5a2a"))
		fx += 90.0
	ci.draw_rect(Rect2(-300.0, ground - 40.0, _full_w(), 6.0), Color("9a6a3a"))
	ci.draw_rect(Rect2(-300.0, ground - 20.0, _full_w(), 6.0), Color("9a6a3a"))
	for i in 600:
		var p := Vector2(rng.randf_range(-300.0, Cfg.stage_width + 300.0), rng.randf_range(ground - 8.0, ground + 58.0))
		ci.draw_line(p, p + Vector2(rng.randf_range(-2.0, 2.0), -6.0), grass.darkened(0.2) if rng.randf() < 0.5 else grass.lightened(0.15), 2.0)
	_dirt_ground(ci, rng, theme, ground + 60.0, Color("8a6a48"))


## Dirt or sand ground from `top` down, with wheel ruts, pebbles and tufts of grass.
static func _dirt_ground(ci: CanvasItem, rng: RandomNumberGenerator, theme: Dictionary, top: float, fallback: Color) -> void:
	var dirt := _c(theme, "road", 0, fallback.to_html(false))
	ci.draw_rect(Rect2(-300.0, top, _full_w(), 800.0), dirt)
	ci.draw_rect(Rect2(-300.0, top, _full_w(), 6.0), dirt.darkened(0.25))
	for y in [540.0, 610.0]:
		ci.draw_rect(Rect2(-300.0, y, _full_w(), 10.0), dirt.darkened(0.12))
	for i in 900:
		var p := Vector2(rng.randf_range(-300.0, Cfg.stage_width + 300.0), rng.randf_range(top + 8.0, 900.0))
		var r := rng.randf()
		if r < 0.6:
			ci.draw_rect(Rect2(p, Vector2(3.0, 2.0)), dirt.lightened(0.1) if rng.randf() < 0.5 else dirt.darkened(0.15))
		elif r < 0.9:
			ci.draw_colored_polygon(Cfg.ellipse_points(p, 4.0, 2.5, 8), dirt.darkened(0.3))
		else:
			ci.draw_line(p, p + Vector2(-3.0, -7.0), Color("6a9a40"), 2.0)
			ci.draw_line(p, p + Vector2(3.0, -6.0), Color("6a9a40"), 2.0)


# ---------------------------------------------------------------- desert

static func _near_desert(ci: CanvasItem, rng: RandomNumberGenerator, theme: Dictionary) -> void:
	var ground := Cfg.SIDEWALK_TOP
	var rock := _c(theme, "buildings", 0, "c0603a")
	var ruins: bool = theme.get("ruins", false)
	# a wall of layered sandstone cliffs along the back, broken up by gaps
	var x := -200.0
	while x < Cfg.stage_width + 200.0:
		var w := rng.randf_range(220.0, 420.0)
		var h := rng.randf_range(120.0, 260.0)
		var col := _c(theme, "buildings", rng.randi(), rock.to_html(false))
		var top := ground - h
		var pts := PackedVector2Array([Vector2(x, ground + 10), Vector2(x + 16, top + 30), Vector2(x + 40, top),
			Vector2(x + w - 50, top + 8), Vector2(x + w - 14, top + 40), Vector2(x + w, ground + 10)])
		ci.draw_colored_polygon(pts, col)
		for k in int(h / 26.0):
			var ly := top + 18.0 + k * 26.0
			ci.draw_rect(Rect2(x + 14.0, ly, w - 28.0, 5.0), col.darkened(0.12))
			ci.draw_rect(Rect2(x + 14.0, ly + 5.0, w - 28.0, 2.0), col.lightened(0.1))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x + w * 0.6, top + 4), Vector2(x + w - 50, top + 8), Vector2(x + w - 14, top + 40), Vector2(x + w, ground + 10), Vector2(x + w * 0.7, ground + 10)]), Color(0, 0, 0, 0.15))
		if ruins and rng.randf() < 0.6:
			_desert_ruin(ci, rng, x + w * 0.3, ground)
		# a saguaro in front of the cliff now and then
		if rng.randf() < 0.6:
			var cx := x + w + rng.randf_range(-40.0, 20.0)
			var g := Color("4a9a4a")
			Cfg.shaded_box(ci, Rect2(cx - 10.0, ground - 120.0, 20.0, 130.0), g)
			Cfg.shaded_box(ci, Rect2(cx - 32.0, ground - 90.0, 12.0, 40.0), g)
			Cfg.shaded_box(ci, Rect2(cx - 32.0, ground - 56.0, 24.0, 10.0), g)
			Cfg.shaded_box(ci, Rect2(cx + 20.0, ground - 104.0, 12.0, 44.0), g)
			Cfg.shaded_box(ci, Rect2(cx + 8.0, ground - 66.0, 24.0, 10.0), g)
		x += w + rng.randf_range(-30.0, 60.0)
	# bleached bones and a faded old road sign
	var bx := 450.0
	while bx < Cfg.stage_width:
		Cfg.shaded_box(ci, Rect2(bx, ground - 110.0, 8.0, 120.0), Color("8a6a4a"))
		Cfg.shaded_box(ci, Rect2(bx - 34.0, ground - 130.0, 76.0, 32.0), Color("d8c098"))
		ci.draw_rect(Rect2(bx - 26.0, ground - 120.0, 50.0, 4.0), Color("6a4a2a"))
		ci.draw_rect(Rect2(bx - 26.0, ground - 110.0, 36.0, 4.0), Color("6a4a2a"))
		bx += rng.randf_range(900.0, 1300.0)
	# the sand: ripples, stones and the half-buried road
	var sand := _c(theme, "pavement", 0, "e0bc78")
	ci.draw_rect(Rect2(-300.0, ground, _full_w(), 900.0), sand)
	for i in 160:
		var p := Vector2(rng.randf_range(-300.0, Cfg.stage_width + 300.0), rng.randf_range(ground + 6.0, 900.0))
		ci.draw_arc(p, rng.randf_range(20.0, 40.0), PI * 1.15, PI * 1.85, 8, sand.darkened(0.12), 2.0)
	var road := _c(theme, "road", 0, "d8b070")
	ci.draw_rect(Rect2(-300.0, 520.0, _full_w(), 110.0), road)
	ci.draw_rect(Rect2(-300.0, 520.0, _full_w(), 4.0), road.darkened(0.2))
	ci.draw_rect(Rect2(-300.0, 626.0, _full_w(), 4.0), road.darkened(0.2))
	var lx := -300.0
	while lx < Cfg.stage_width + 300.0:
		if rng.randf() < 0.7:
			ci.draw_rect(Rect2(lx, 572.0, 60.0, 5.0), Color(1.0, 1.0, 0.9, 0.35))
		lx += 140.0
	for i in 60:   # sand drifting over the road
		var p := Vector2(rng.randf_range(-300.0, Cfg.stage_width + 300.0), rng.randf_range(515.0, 630.0))
		ci.draw_colored_polygon(Cfg.ellipse_points(p, rng.randf_range(20.0, 60.0), 6.0, 12), sand)
	for i in 500:
		var p := Vector2(rng.randf_range(-300.0, Cfg.stage_width + 300.0), rng.randf_range(ground + 6.0, 900.0))
		ci.draw_rect(Rect2(p, Vector2(2.0, 2.0)), sand.darkened(0.2) if rng.randf() < 0.6 else sand.lightened(0.15))


## Broken columns and a fallen lintel (old ruins) standing against the cliffs.
static func _desert_ruin(ci: CanvasItem, rng: RandomNumberGenerator, x: float, ground: float) -> void:
	var stone := Color("e8d0a0")
	for k in 3:
		var h := rng.randf_range(70.0, 170.0)
		var cx := x + k * 60.0
		Cfg.shaded_box(ci, Rect2(cx, ground - h, 28.0, h), stone)
		for j in int(h / 30.0):
			ci.draw_line(Vector2(cx + 2.0, ground - h + 10.0 + j * 30.0), Vector2(cx + 24.0, ground - h + 10.0 + j * 30.0), stone.darkened(0.2), 2.0)
		Cfg.shaded_box(ci, Rect2(cx - 6.0, ground - h - 8.0, 40.0, 10.0), stone.darkened(0.05))
	Cfg.shaded_box(ci, Rect2(x - 10.0, ground - 20.0, 120.0, 20.0), stone.darkened(0.1))


# ---------------------------------------------------------------- jungle

static func _near_jungle(ci: CanvasItem, rng: RandomNumberGenerator, theme: Dictionary) -> void:
	var ground := Cfg.SIDEWALK_TOP
	var leaf := _c(theme, "buildings", 0, "2f7a3a")
	var ruins: bool = theme.get("ruins", false)
	# temple ruins behind the trees (Lost Temple), or more jungle
	if ruins:
		var rx := 200.0
		while rx < Cfg.stage_width + 200.0:
			_temple_block(ci, rng, rx, ground, theme)
			rx += rng.randf_range(520.0, 760.0)
	# giant tree trunks with roots, hanging vines and big leaves
	var x := -100.0
	while x < Cfg.stage_width + 200.0:
		var w := rng.randf_range(40.0, 80.0)
		var bark := Color("5a3a22").lerp(Color("3a2a1a"), rng.randf())
		Cfg.shaded_box(ci, Rect2(x, -40.0, w, ground + 10.0 + 40.0), bark)
		for k in 6:
			ci.draw_line(Vector2(x + rng.randf_range(4.0, w - 4.0), rng.randf_range(0.0, ground - 40.0)), Vector2(x + rng.randf_range(4.0, w - 4.0), rng.randf_range(0.0, ground)), bark.darkened(0.25), 2.0)
		# roots spreading on the ground
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 30, ground + 12), Vector2(x, ground - 40), Vector2(x + w, ground - 40), Vector2(x + w + 30, ground + 12)]), bark)
		# vines hanging from the canopy
		for k in 2:
			var vx := x + w + rng.randf_range(10.0, 120.0)
			var vy := rng.randf_range(120.0, 300.0)
			ci.draw_line(Vector2(vx, -40.0), Vector2(vx + rng.randf_range(-10.0, 10.0), vy), Color("3f8a2a"), 3.0)
			for j in int(vy / 40.0):
				ci.draw_colored_polygon(Cfg.ellipse_points(Vector2(vx + 6.0, j * 40.0 + 10.0), 8.0, 4.0, 8), Color("4fa03a"))
		x += w + rng.randf_range(160.0, 320.0)
	# the canopy across the top
	var cx := -300.0
	while cx < Cfg.stage_width + 300.0:
		var r := rng.randf_range(50.0, 90.0)
		ci.draw_circle(Vector2(cx, rng.randf_range(-40.0, 20.0)), r, leaf.darkened(rng.randf() * 0.25))
		cx += r * 0.9
	# ferns and bushes along the back of the path
	var fx := -300.0
	while fx < Cfg.stage_width + 300.0:
		var col := leaf.lightened(rng.randf() * 0.15)
		for k in 5:
			var ang := -PI * 0.5 + (k - 2) * 0.45
			var tip := Vector2(fx, ground + 10.0) + Vector2(cos(ang), sin(ang)) * rng.randf_range(40.0, 70.0)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(fx - 6, ground + 10), tip, Vector2(fx + 6, ground + 10)]), col)
		fx += rng.randf_range(40.0, 90.0)
	# the muddy path, with roots and puddles
	var mud := _c(theme, "road", 0, "6a4a2a")
	ci.draw_rect(Rect2(-300.0, ground + 10.0, _full_w(), 40.0), _c(theme, "pavement", 0, "4a7a2a"))
	_dirt_ground(ci, rng, theme, ground + 50.0, mud)
	var px := 200.0
	while px < Cfg.stage_width:
		var p := Vector2(px, rng.randf_range(500.0, 680.0))
		if rng.randf() < 0.5:
			ci.draw_colored_polygon(Cfg.ellipse_points(p, 50.0, 10.0, 16), Color(0.3, 0.5, 0.45, 0.6))
			ci.draw_rect(Rect2(p.x - 24.0, p.y - 2.0, 26.0, 2.0), Color(1, 1, 1, 0.35))
		else:
			ci.draw_polyline(PackedVector2Array([p, p + Vector2(30, -6), p + Vector2(70, -4), p + Vector2(110, 4)]), mud.darkened(0.35), 6.0)
		px += rng.randf_range(260.0, 420.0)


## A chunk of old stone temple: stepped wall, carved face, moss.
static func _temple_block(ci: CanvasItem, rng: RandomNumberGenerator, x: float, ground: float, theme: Dictionary) -> void:
	var stone := _c(theme, "buildings", rng.randi(), "6a7a5a")
	var w := rng.randf_range(220.0, 320.0)
	for k in 3:
		var inset := k * 26.0
		var h := 70.0
		Cfg.shaded_box(ci, Rect2(x + inset, ground - (k + 1) * h, w - inset * 2.0, h), stone.darkened(k * 0.05))
		var bx := x + inset + 4.0
		while bx < x + w - inset - 30.0:
			ci.draw_rect(Rect2(bx, ground - (k + 1) * h + 30.0, 26.0, 3.0), stone.darkened(0.25))
			bx += 36.0
	# a carved face in the middle
	var fx := x + w * 0.5
	var fy := ground - 160.0
	Cfg.shaded_box(ci, Rect2(fx - 30.0, fy - 30.0, 60.0, 60.0), stone.lightened(0.08))
	ci.draw_rect(Rect2(fx - 20.0, fy - 14.0, 12.0, 8.0), INK)
	ci.draw_rect(Rect2(fx + 8.0, fy - 14.0, 12.0, 8.0), INK)
	ci.draw_rect(Rect2(fx - 14.0, fy + 8.0, 28.0, 6.0), INK)
	for k in 6:   # moss and vines
		ci.draw_circle(Vector2(x + rng.randf_range(0.0, w), ground - rng.randf_range(20.0, 200.0)), rng.randf_range(8.0, 16.0), Color("3f8a2a"))
