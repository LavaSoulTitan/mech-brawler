extends RefCounted
## Backdrops for STORMREACH SKYPORT (the Rift War, Act 2): a port for airships, high in
## the clouds, in a thunderstorm. Called by biome_art.gd (far, near) and depth_art.gd
## (mid, front) for biome "sky", and baked once into pictures like every other backdrop.
##   far   - towering storm clouds with lightning forks frozen in them, far-off airships
##           (theme "rift": true adds the rift swirling in the eye of the storm)
##   mid   - big airships at their moorings: gas bags, gondolas, propellers, mooring towers
##   near  - the back rail of the landing deck with signal lamps and cloud below it, and
##           the riveted metal deck the fight happens on (landing marks, hatches, puddles)
##   front - ropes and rigging hanging at the top, cloud puffs drifting past the bottom
## Colours come from the stage theme (stages.gd) like the other biomes.

const Cfg = preload("res://scripts/config.gd")

const INK := Color(0.05, 0.05, 0.08)
const BOLT := Color("e8f4ff")
const SPARK := Color("8fd8ff")


static func _c(theme: Dictionary, key: String, i: int, fallback: String) -> Color:
	if theme.has(key):
		var v = theme[key]
		return Color(v[i % v.size()] if v is Array else v)
	return Color(fallback)


## A forked lightning bolt from a downwards.
static func _lightning(ci: CanvasItem, rng: RandomNumberGenerator, a: Vector2, length: float) -> void:
	var pts := PackedVector2Array([a])
	var p := a
	for k in 7:
		p += Vector2(rng.randf_range(-26.0, 26.0), length / 7.0)
		pts.append(p)
		if k == 3:
			ci.draw_polyline(PackedVector2Array([p, p + Vector2(rng.randf_range(20.0, 50.0), 40.0), p + Vector2(rng.randf_range(30.0, 70.0), 80.0)]), Color(SPARK, 0.8), 2.0)
	ci.draw_polyline(pts, Color(SPARK, 0.35), 9.0)
	ci.draw_polyline(pts, BOLT, 3.0)


## A soft cloud: a cluster of circles with a lit top.
static func _cloud(ci: CanvasItem, rng: RandomNumberGenerator, c: Vector2, size: float, col: Color) -> void:
	for k in 7:
		var off := Vector2(rng.randf_range(-1.0, 1.0) * size, rng.randf_range(-0.35, 0.25) * size)
		var r := size * rng.randf_range(0.35, 0.6)
		ci.draw_circle(c + off, r, col)
		ci.draw_circle(c + off + Vector2(-r * 0.2, -r * 0.25), r * 0.7, col.lightened(0.12))


## An airship: a long gas bag, fins, a gondola underneath and a propeller.
static func _airship(ci: CanvasItem, c: Vector2, length: float, bag: Color, trim: Color) -> void:
	var h := length * 0.28
	ci.draw_colored_polygon(Cfg.ellipse_points(c, length * 0.5, h * 0.5, 24), bag)
	ci.draw_colored_polygon(Cfg.ellipse_points(c + Vector2(0, -h * 0.12), length * 0.45, h * 0.3, 20), bag.lightened(0.15))
	for k in 5:
		var x := c.x - length * 0.35 + k * length * 0.175
		ci.draw_line(Vector2(x, c.y - h * 0.48), Vector2(x, c.y + h * 0.48), bag.darkened(0.2), 2.0)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(length * 0.38, 0), c + Vector2(length * 0.6, -h * 0.55),
		c + Vector2(length * 0.55, 0), c + Vector2(length * 0.6, h * 0.55)]), trim)   # tail fins
	var g := Rect2(c.x - length * 0.15, c.y + h * 0.5, length * 0.3, h * 0.35)
	ci.draw_rect(g, trim)
	for k in 4:
		ci.draw_rect(Rect2(g.position.x + 6.0 + k * g.size.x / 4.0, g.position.y + 4.0, g.size.x / 4.0 - 10.0, g.size.y * 0.4), Color("ffe9a0"))
	ci.draw_line(c + Vector2(-length * 0.12, h * 0.45), g.position, trim.darkened(0.3), 2.0)
	ci.draw_line(c + Vector2(length * 0.12, h * 0.45), g.position + Vector2(g.size.x, 0), trim.darkened(0.3), 2.0)
	var prop := Vector2(g.end.x + 10.0, g.position.y + g.size.y * 0.5)
	ci.draw_line(prop + Vector2(0, -h * 0.25), prop + Vector2(0, h * 0.25), trim.darkened(0.4), 4.0)


# ---------------------------------------------------------------- far

static func far(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 173
	var width := Cfg.stage_width * 0.4 + 1900.0
	var back := _c(theme, "far", 0, "4a5470")
	var front := _c(theme, "far", 1, "323a52")
	# towering storm clouds
	var x := -200.0
	while x < width:
		var size := rng.randf_range(90.0, 160.0)
		var c := Vector2(x, rng.randf_range(250.0, 380.0))
		_cloud(ci, rng, c, size, back)
		_cloud(ci, rng, c + Vector2(size * 0.6, -size * 0.9), size * 0.8, back.lightened(0.05))
		x += size * rng.randf_range(1.2, 1.8)
	# lightning caught in the clouds
	var lx := 150.0
	while lx < width:
		_lightning(ci, rng, Vector2(lx, rng.randf_range(120.0, 220.0)), rng.randf_range(160.0, 260.0))
		lx += rng.randf_range(700.0, 1200.0)
	if theme.get("rift", false):   # the rift, in the eye of the storm
		var rc := Vector2(width * 0.55, 200.0)
		for k in 5:
			ci.draw_arc(rc, 150.0 - k * 26.0, 0.0, TAU, 32, Color(0.69, 0.29, 0.88, 0.18 + k * 0.08), 14.0)
		ci.draw_colored_polygon(Cfg.ellipse_points(rc, 24.0, 44.0, 14), Color("1a0838"))
	# far-off airships
	var ax := 300.0
	while ax < width:
		_airship(ci, Vector2(ax, rng.randf_range(160.0, 300.0)), rng.randf_range(90.0, 140.0), front.lightened(0.1), front.darkened(0.2))
		ax += rng.randf_range(600.0, 1100.0)
	# a sea of cloud below, near the horizon
	var pts := PackedVector2Array([Vector2(-100.0, 900.0)])
	var cx := -100.0
	while cx <= width + 100.0:
		pts.append(Vector2(cx, 420.0 - absf(sin(cx * 0.01)) * 24.0 - rng.randf_range(0.0, 10.0)))
		cx += 30.0
	pts.append(Vector2(width + 100.0, 900.0))
	ci.draw_colored_polygon(pts, front.lightened(0.18))


# ---------------------------------------------------------------- mid

static func mid(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 179
	var width := Cfg.stage_width * 0.2 + 1800.0
	var base := Cfg.SIDEWALK_TOP + 10.0
	var steel := _c(theme, "buildings", 0, "4a5466").darkened(0.35)
	var x := -100.0
	while x < width:
		if rng.randf() < 0.55:
			# a big airship moored beside the port
			var length := rng.randf_range(300.0, 420.0)
			var bag := Color(["8a4a3a", "5a6a8a", "a08a5a", "6a7a5a"][rng.randi() % 4]).darkened(0.25)
			_airship(ci, Vector2(x + length * 0.5, base - rng.randf_range(190.0, 250.0)), length, bag, steel)
			x += length + rng.randf_range(80.0, 160.0)
		else:
			# a mooring tower: a lattice mast with a cone on top and a red light
			var h := rng.randf_range(200.0, 260.0)
			ci.draw_rect(Rect2(x, base - h, 10.0, h), steel)
			ci.draw_rect(Rect2(x + 40.0, base - h, 10.0, h), steel)
			var k := 0.0
			while k < h:
				ci.draw_line(Vector2(x + 5.0, base - k), Vector2(x + 45.0, base - k - 30.0), steel.lightened(0.1), 2.0)
				ci.draw_line(Vector2(x + 45.0, base - k), Vector2(x + 5.0, base - k - 30.0), steel.lightened(0.1), 2.0)
				k += 30.0
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 6.0, base - h), Vector2(x + 56.0, base - h), Vector2(x + 25.0, base - h - 40.0)]), steel.lightened(0.15))
			ci.draw_circle(Vector2(x + 25.0, base - h - 44.0), 5.0, Color("ff3a2a"))
			x += rng.randf_range(160.0, 280.0)


# ---------------------------------------------------------------- near

static func near(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 181
	var full := Cfg.stage_width + 600.0
	var ground := Cfg.SIDEWALK_TOP
	var steel := _c(theme, "buildings", 0, "4a5466")
	# cloud rolling past below the deck's edge, behind the back rail
	var cx := -300.0
	while cx < Cfg.stage_width + 300.0:
		_cloud(ci, rng, Vector2(cx, ground - rng.randf_range(10.0, 50.0)), rng.randf_range(50.0, 90.0), _c(theme, "far", 0, "6a7490").lightened(0.15))
		cx += rng.randf_range(90.0, 160.0)
	# hangar buildings now and then, with big numbers and windows
	var hx := -200.0
	while hx < Cfg.stage_width + 300.0:
		if rng.randf() < 0.6:
			var w := rng.randf_range(260.0, 400.0)
			var h := rng.randf_range(150.0, 210.0)
			var col := _c(theme, "buildings", rng.randi() % 3, "5a6478")
			ci.draw_rect(Rect2(hx, ground - h, w, h), col)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(hx - 8.0, ground - h), Vector2(hx + w + 8.0, ground - h),
				Vector2(hx + w * 0.5, ground - h - 40.0)]), col.darkened(0.2))   # arched roof
			ci.draw_rect(Rect2(hx + w * 0.5 - 70.0, ground - 130.0, 140.0, 130.0), col.darkened(0.45))   # the hangar door
			for i in 8:
				ci.draw_line(Vector2(hx + w * 0.5 - 70.0, ground - 130.0 + i * 16.0), Vector2(hx + w * 0.5 + 70.0, ground - 130.0 + i * 16.0), col.darkened(0.6), 2.0)
			for i in int(w / 50.0):
				ci.draw_rect(Rect2(hx + 10.0 + i * 50.0, ground - h + 20.0, 30.0, 18.0), Color("ffe9a0"))
			ci.draw_rect(Rect2(hx + 20.0, ground - 120.0, 50.0, 30.0), Color("e0b030"))
			ci.draw_rect(Rect2(hx + 30.0, ground - 114.0, 8.0, 18.0), INK)
			ci.draw_rect(Rect2(hx + 48.0, ground - 114.0, 8.0, 18.0), INK)
			hx += w + rng.randf_range(120.0, 300.0)
		else:
			hx += rng.randf_range(200.0, 360.0)
	# the back rail with signal lamps
	var rail := steel.darkened(0.3)
	ci.draw_rect(Rect2(-300.0, ground - 40.0, full, 5.0), rail)
	ci.draw_rect(Rect2(-300.0, ground - 20.0, full, 4.0), rail)
	var px := -300.0
	while px < Cfg.stage_width + 300.0:
		ci.draw_rect(Rect2(px, ground - 44.0, 6.0, 44.0), rail)
		px += 60.0
	var sx := -250.0
	while sx < Cfg.stage_width + 300.0:
		ci.draw_rect(Rect2(sx - 3.0, ground - 70.0, 6.0, 70.0), rail)
		ci.draw_circle(Vector2(sx, ground - 74.0), 7.0, Color("ffb03a"))
		ci.draw_circle(Vector2(sx, ground - 74.0), 14.0, Color(1.0, 0.7, 0.2, 0.25))
		sx += 420.0
	# the deck: riveted plates, landing marks, hatches, puddles of rain
	var deck := _c(theme, "road", 0, "5a6270")
	ci.draw_rect(Rect2(-300.0, ground, full, 900.0), deck)
	ci.draw_rect(Rect2(-300.0, ground, full, 24.0), _c(theme, "pavement", 0, "6e7686"))
	ci.draw_rect(Rect2(-300.0, ground + 24.0, full, 5.0), deck.darkened(0.35))
	var y := ground + 60.0
	while y < 900.0:   # plate seams and rivets
		ci.draw_line(Vector2(-300.0, y), Vector2(Cfg.stage_width + 300.0, y), deck.darkened(0.18), 2.0)
		y += 70.0
	var vx := -300.0
	while vx < Cfg.stage_width + 300.0:
		var off := 0.0 if int(vx / 160.0) % 2 == 0 else 35.0
		var vy := ground + 30.0 + off
		while vy < 900.0:
			ci.draw_line(Vector2(vx, vy), Vector2(vx, vy + 68.0), deck.darkened(0.18), 2.0)
			ci.draw_rect(Rect2(vx + 4.0, vy + 4.0, 3.0, 3.0), deck.lightened(0.2))
			vy += 70.0
		vx += 160.0
	var mx := 600.0
	while mx < Cfg.stage_width:   # yellow and black landing stripes
		for k in 8:
			ci.draw_colored_polygon(PackedVector2Array([Vector2(mx + k * 24.0, 640.0), Vector2(mx + k * 24.0 + 12.0, 640.0),
				Vector2(mx + k * 24.0 + 2.0, 660.0), Vector2(mx + k * 24.0 - 10.0, 660.0)]), Color(0.95, 0.8, 0.2, 0.75))
		mx += 1400.0
	for i in int(Cfg.stage_width / 300.0):   # hatches and rain puddles
		var p := Vector2(rng.randf_range(-200.0, Cfg.stage_width + 200.0), rng.randf_range(490.0, 700.0))
		if rng.randf() < 0.4:
			ci.draw_rect(Rect2(p, Vector2(60.0, 26.0)), deck.darkened(0.3))
			ci.draw_rect(Rect2(p + Vector2(4.0, 4.0), Vector2(52.0, 18.0)), deck.darkened(0.15))
		else:
			ci.draw_colored_polygon(Cfg.ellipse_points(p, rng.randf_range(30.0, 70.0), rng.randf_range(6.0, 11.0), 14), Color(0.7, 0.8, 0.95, 0.25))


# ---------------------------------------------------------------- front

static func front(ci: CanvasItem, theme: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 191
	var width := Cfg.stage_width * 1.3 + 300.0
	var dark := _c(theme, "far", 1, "2a3044").darkened(0.6)
	dark.a = 0.95
	# girders and hanging ropes along the top
	var x := -200.0
	while x < width:
		var w := rng.randf_range(260.0, 520.0)
		ci.draw_rect(Rect2(x, -60.0, w, 76.0), dark)
		var k := 0.0
		while k < w - 20.0:
			ci.draw_line(Vector2(x + k, 14.0), Vector2(x + k + 20.0, -40.0), Color(dark.lightened(0.15), 0.9), 3.0)
			k += 40.0
		for r in 2:   # a sagging rope
			var a := Vector2(x + w * (0.2 + r * 0.5), 14.0)
			var b := a + Vector2(rng.randf_range(160.0, 280.0), 0.0)
			var rope := PackedVector2Array()
			for s in 9:
				var f := s / 8.0
				rope.append(a.lerp(b, f) + Vector2(0.0, sin(f * PI) * rng.randf_range(40.0, 70.0)))
			ci.draw_polyline(rope, dark, 4.0)
		x += w + rng.randf_range(250.0, 650.0)
	# cloud puffs drifting past along the bottom
	var cx := -200.0
	while cx < width:
		_cloud(ci, rng, Vector2(cx, 790.0), rng.randf_range(60.0, 100.0), Color(0.85, 0.88, 0.95, 0.9))
		cx += rng.randf_range(220.0, 520.0)
