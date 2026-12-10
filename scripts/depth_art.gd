extends RefCounted
## The extra parallax layers that give the street depth (both baked once by main.gd,
## like the rest of the backdrop, so they cost one picture each per frame):
##
##   "mid"   - a row between the far skyline and the street (scrolls at main.MID_SCROLL):
##             closer buildings in the city, tree lines, hedgerows, rock spires,
##             giant jungle trunks.
##   "front" - silhouettes IN FRONT of the fight (scrolls faster than the street,
##             main.FRONT_SCROLL): power poles and sagging wires, overhanging
##             branches, hanging vines, rocks and tall grass along the bottom edge.
##             Kept to the top and bottom edges so they never hide a robot for long.
##
## Colours come from the stage theme (stages.gd), so every stage gets its own.

const Cfg = preload("res://scripts/config.gd")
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


# ================================================================= mid layer

static func draw_mid(ci: CanvasItem, biome: String, theme: Dictionary) -> void:
	if biome == "frost":
		FrostArt.mid(ci, theme)
		return
	if biome == "ember":
		EmberArt.mid(ci, theme)
		return
	if biome == "sky":
		SkyArt.mid(ci, theme)
		return
	if biome == "deep":
		DeepArt.mid(ci, theme)
		return
	if biome == "hollow":
		HollowArt.mid(ci, theme)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 59
	var far := _c(theme, "far", 1, "262449")
	var base := Cfg.SIDEWALK_TOP + 10.0
	var width := Cfg.stage_width * 0.2 + 1800.0
	var night: bool = theme.get("night", false)
	match biome:
		"city":
			# a row of closer buildings: a bit lighter than the skyline, windows, roof clutter
			var col := far.lerp(_c(theme, "buildings", 0, "6d4c5c"), 0.35).darkened(0.15)
			var x := -100.0
			while x < width:
				var w := rng.randf_range(90.0, 170.0)
				var h := rng.randf_range(250.0, 400.0)
				var c := col.lightened(rng.randf_range(-0.05, 0.06))
				ci.draw_rect(Rect2(x, base - h, w, h), c)
				ci.draw_rect(Rect2(x, base - h, w, 4.0), c.lightened(0.18))
				ci.draw_rect(Rect2(x + w - 8.0, base - h, 8.0, h), c.darkened(0.2))
				if rng.randf() < 0.45:   # water tower
					var tx := x + rng.randf_range(10.0, w - 40.0)
					ci.draw_rect(Rect2(tx, base - h - 34.0, 30.0, 24.0), c.darkened(0.25))
					ci.draw_rect(Rect2(tx + 4.0, base - h - 10.0, 3.0, 10.0), c.darkened(0.3))
					ci.draw_rect(Rect2(tx + 23.0, base - h - 10.0, 3.0, 10.0), c.darkened(0.3))
				elif rng.randf() < 0.5:  # antenna with a red light
					ci.draw_rect(Rect2(x + w * 0.6, base - h - 50.0, 3.0, 50.0), c.darkened(0.25))
					ci.draw_rect(Rect2(x + w * 0.6 - 1.0, base - h - 54.0, 5.0, 5.0), Color(1.0, 0.3, 0.3))
				var lit := Color(1.0, 0.8, 0.45, 0.9) if night else Color(1.0, 0.85, 0.55, 0.6)
				var wy := base - h + 18.0
				while wy < base - 20.0:
					var wx := x + 10.0
					while wx < x + w - 18.0:
						var roll := rng.randf()
						ci.draw_rect(Rect2(wx, wy, 10.0, 12.0), lit if roll < (0.35 if night else 0.25) else c.darkened(0.3))
						wx += 20.0
					wy += 24.0
				x += w + rng.randf_range(4.0, 30.0)
		"suburbs", "country":
			# a line of round trees (and a hedgerow in the country)
			var tree := far.darkened(0.1)
			var x := -100.0
			while x < width:
				var r := rng.randf_range(34.0, 60.0)
				var y := base - 60.0 - rng.randf_range(0.0, 40.0)
				ci.draw_rect(Rect2(x - 4.0, y, 8.0, base - y), tree.darkened(0.4))
				for k in 4:
					var off := Vector2(rng.randf_range(-r, r) * 0.6, rng.randf_range(-r, 0.0) * 0.6)
					ci.draw_circle(Vector2(x, y) + off, r * rng.randf_range(0.6, 0.85), tree.lightened(0.04 * k))
				ci.draw_circle(Vector2(x - r * 0.3, y - r * 0.4), r * 0.3, tree.lightened(0.2))
				x += rng.randf_range(60.0, 150.0)
			if biome == "country":
				ci.draw_rect(Rect2(-100.0, base - 46.0, width + 100.0, 60.0), tree.darkened(0.2))
				var hx := -100.0
				while hx < width:
					ci.draw_circle(Vector2(hx, base - 46.0), rng.randf_range(12.0, 22.0), tree.darkened(0.2))
					hx += rng.randf_range(16.0, 30.0)
		"desert":
			# tall rock spires (hoodoos) with stripes
			var rock := _c(theme, "far", 0, "a8503a").lerp(_c(theme, "buildings", 0, "c0603a"), 0.4)
			var x := -60.0
			while x < width:
				var w := rng.randf_range(30.0, 70.0)
				var h := rng.randf_range(120.0, 260.0)
				var pts := PackedVector2Array([Vector2(x, base), Vector2(x + w * 0.2, base - h), Vector2(x + w * 0.8, base - h + rng.randf_range(-10.0, 10.0)), Vector2(x + w, base)])
				ci.draw_colored_polygon(pts, rock)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x + w * 0.62, base), Vector2(x + w * 0.8, base - h), Vector2(x + w, base)]), rock.darkened(0.2))
				ci.draw_rect(Rect2(x + w * 0.2, base - h, w * 0.6, 4.0), rock.lightened(0.2))
				for k in 3:
					ci.draw_rect(Rect2(x + w * 0.15, base - h * (0.7 - k * 0.2), w * 0.7, 3.0), rock.darkened(0.12))
				x += w + rng.randf_range(120.0, 360.0)
		"jungle":
			# giant tree trunks and a dark canopy
			var leaf := far.darkened(0.25)
			var x := -60.0
			while x < width:
				var w := rng.randf_range(26.0, 50.0)
				ci.draw_rect(Rect2(x, -40.0, w, base + 40.0), leaf.darkened(0.35).lerp(Color("3a2a1a"), 0.4))
				ci.draw_rect(Rect2(x, -40.0, 5.0, base + 40.0), leaf.darkened(0.2).lerp(Color("5a4028"), 0.4))
				x += rng.randf_range(130.0, 300.0)
			var cx := -100.0
			while cx < width:
				ci.draw_circle(Vector2(cx, rng.randf_range(-20.0, 40.0)), rng.randf_range(50.0, 90.0), leaf)
				cx += rng.randf_range(50.0, 90.0)


# ================================================================= front layer

static func draw_front(ci: CanvasItem, biome: String, theme: Dictionary) -> void:
	if biome == "frost":
		FrostArt.front(ci, theme)
		return
	if biome == "ember":
		EmberArt.front(ci, theme)
		return
	if biome == "sky":
		SkyArt.front(ci, theme)
		return
	if biome == "deep":
		DeepArt.front(ci, theme)
		return
	if biome == "hollow":
		HollowArt.front(ci, theme)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var width := Cfg.stage_width * 1.3 + 300.0
	var dark := _c(theme, "far", 1, "262449").darkened(0.55)
	dark.a = 0.95
	match biome:
		"city":
			# power poles with sagging wires between them, the odd traffic light
			var x := 300.0
			var prev := Vector2.ZERO
			while x < width:
				var pole := Color(dark.r, dark.g, dark.b, 0.8)
				ci.draw_rect(Rect2(x - 6.0, -60.0, 12.0, 1000.0), pole)
				ci.draw_rect(Rect2(x - 6.0, -60.0, 2.0, 1000.0), pole.lightened(0.12))
				ci.draw_rect(Rect2(x - 40.0, 10.0, 80.0, 8.0), dark)     # cross bar
				for k in [-30.0, 0.0, 30.0]:
					ci.draw_rect(Rect2(x + k - 3.0, 4.0, 6.0, 8.0), Color(0.6, 0.6, 0.55, 0.9))   # insulators
				var top := Vector2(x, 14.0)
				if prev != Vector2.ZERO:
					for k in [-30.0, 0.0, 30.0]:
						_wire(ci, prev + Vector2(k, 0.0), top + Vector2(k, 0.0), 60.0 + absf(k), dark)
					if rng.randf() < 0.4:   # a traffic light hanging from the middle wire
						var mid := (prev + top) * 0.5 + Vector2(0.0, 55.0)
						ci.draw_rect(Rect2(mid.x - 2.0, mid.y, 4.0, 18.0), dark)
						ci.draw_rect(Rect2(mid.x - 12.0, mid.y + 18.0, 24.0, 60.0), dark)
						for k in 3:
							var lc: Color = [Color(1.0, 0.25, 0.2), Color(0.35, 0.3, 0.2), Color(0.25, 0.3, 0.25)][k]
							ci.draw_circle(Vector2(mid.x, mid.y + 30.0 + k * 18.0), 6.0, lc)
				prev = top
				x += rng.randf_range(1300.0, 1800.0)
		"suburbs", "country":
			# overhanging branches across the top, tall grass along the bottom
			var leaf := _c(theme, "grass", 0, "5fae48").darkened(0.6)
			var x := 0.0
			while x < width:
				if rng.randf() < 0.55:
					_branch(ci, rng, Vector2(x, -60.0), leaf)
				x += rng.randf_range(500.0, 900.0)
			_grass_edge(ci, rng, width, leaf, 22.0 if biome == "country" else 12.0)
		"desert":
			# rocks and cactus silhouettes along the bottom edge
			var x := 100.0
			while x < width:
				var w := rng.randf_range(80.0, 180.0)
				var h := rng.randf_range(40.0, 80.0)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x, 950.0), Vector2(x + w * 0.15, 720.0 - h), Vector2(x + w * 0.7, 712.0 - h), Vector2(x + w, 950.0)]), dark)
				if rng.randf() < 0.4:
					var cx := x + w + 60.0
					ci.draw_rect(Rect2(cx, 640.0, 22.0, 320.0), dark)
					ci.draw_rect(Rect2(cx - 26.0, 680.0, 26.0, 12.0), dark)
					ci.draw_rect(Rect2(cx - 26.0, 650.0, 12.0, 42.0), dark)
				x += w + rng.randf_range(500.0, 900.0)
		"jungle":
			# hanging vines and leaves at the top, ferns at the bottom
			var leaf := _c(theme, "far", 1, "1a5030").darkened(0.5)
			var x := 0.0
			while x < width:
				var vine_len := rng.randf_range(80.0, 220.0)
				for k in int(vine_len / 14.0):
					ci.draw_rect(Rect2(x + sin(k * 0.7) * 4.0, -60.0 + k * 14.0, 4.0, 14.0), leaf)
					if k % 2 == 0:
						ci.draw_colored_polygon(PackedVector2Array([Vector2(x, -54.0 + k * 14.0), Vector2(x + 18.0, -60.0 + k * 14.0), Vector2(x + 8.0, -46.0 + k * 14.0)]), leaf.lightened(0.08))
				x += rng.randf_range(160.0, 420.0)
			var bx := 0.0
			while bx < width:
				for k in 7:
					var a := PI * (0.15 + 0.7 * k / 6.0)
					var tip := Vector2(bx, 760.0) + Vector2(-cos(a), -sin(a)) * rng.randf_range(80.0, 120.0)
					ci.draw_line(Vector2(bx, 780.0), tip, leaf, 10.0)
				bx += rng.randf_range(600.0, 1100.0)


## A wire hanging between two points, sagging in the middle.
static func _wire(ci: CanvasItem, a: Vector2, b: Vector2, sag: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		pts.append(a.lerp(b, t) + Vector2(0.0, sag * 4.0 * t * (1.0 - t)))
	ci.draw_polyline(pts, col, 3.0)


## A leafy branch reaching down from the top edge.
static func _branch(ci: CanvasItem, rng: RandomNumberGenerator, at: Vector2, leaf: Color) -> void:
	var dir := Vector2(rng.randf_range(0.6, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0), 0.45).normalized()
	var p := at
	for k in 6:
		var q := p + dir * 50.0
		ci.draw_line(p, q, leaf.darkened(0.3), 10.0 - k)
		ci.draw_circle(q + Vector2(0.0, 10.0), rng.randf_range(24.0, 38.0), leaf)
		ci.draw_circle(q + Vector2(-10.0, 0.0), rng.randf_range(14.0, 22.0), leaf.lightened(0.07))
		p = q
		dir = dir.rotated(rng.randf_range(-0.3, 0.3))


## Tall grass blades poking up along the bottom edge of the screen.
static func _grass_edge(ci: CanvasItem, rng: RandomNumberGenerator, width: float, col: Color, height_: float) -> void:
	var x := 0.0
	while x < width:
		if rng.randf() < 0.35:
			for k in 9:
				var bx := x + k * 7.0
				var h := rng.randf_range(height_, height_ * 3.0)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(bx - 4.0, 950.0), Vector2(bx + rng.randf_range(-6.0, 6.0), 712.0 - h), Vector2(bx + 4.0, 950.0)]), col)
		x += rng.randf_range(120.0, 260.0)
