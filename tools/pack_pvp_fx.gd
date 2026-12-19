extends SceneTree
## Draws the floor pictures of the PvP variety pack (user, 2026-12-19), by code, in hard pixels like the geyser cracks:
##   art/pvp_arena/zone_ring.png     ZONE CONTROL's glowing zone (scripts/pvp_zone.gd): ZONE_FRAMES cells of ZONE_W x ZONE_H px.
##       Drawn in whites and greys so the game can tint it (nobody's, player 1's, player 2's, fought over).
##   art/pvp_arena/strike_mark.png   the CRYSTAL arena's lightning strike (scripts/pvp_lightning.gd): MARK_FRAMES cells of
##       MARK_W x MARK_H px: 0 to 3 the warning (crackling ring, tighter and brighter), 4 the flash, 5 and 6 the scorch (hot, cold).
## 1 pixel = 2 world units, like the mech sprites; both lie flat on the floor (a squashed ellipse).
## Run: godot --headless --path . --quit-after 120 -s tools/pack_pvp_fx.gd
## Add "-- sheet" for a labelled contact sheet (docs/concepts/pvp_variety/fx_sheet.png).

const OUT := "res://art/pvp_arena/"
const ZONE_W := 176
const ZONE_H := 88
const ZONE_FRAMES := 8
const MARK_W := 96
const MARK_H := 48
const MARK_FRAMES := 7

const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

const DARK := Color("0c1020")
const VIOLET_D := Color("3a1f7a")
const VIOLET := Color("8a4dff")
const CYAN := Color("5cf0ff")
const PALE := Color("d8fbff")
const WHITE := Color("ffffff")
const SCORCH := Color("141018")
const SCORCH2 := Color("2a2036")


func _process(_delta: float) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var zone := Image.create(ZONE_W * ZONE_FRAMES, ZONE_H, false, Image.FORMAT_RGBA8)
	for f in ZONE_FRAMES:
		_draw_zone(zone, f * ZONE_W, f)
	zone.save_png(ProjectSettings.globalize_path(OUT + "zone_ring.png"))
	var mark := Image.create(MARK_W * MARK_FRAMES, MARK_H, false, Image.FORMAT_RGBA8)
	for f in MARK_FRAMES:
		_draw_mark(mark, f * MARK_W, f)
	mark.save_png(ProjectSettings.globalize_path(OUT + "strike_mark.png"))
	print("saved zone_ring.png ", zone.get_size(), " and strike_mark.png ", mark.get_size())
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] == "sheet":
		_sheet(zone, mark)
	quit()
	return false


func _dither(x: int, y: int, level: float) -> bool:
	return level * 16.0 > float(BAYER[(y % 4) * 4 + (x % 4)]) + 0.5


func _put(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


# ---------------------------------------------------------------- the zone

## One frame of the zone: a machined ring of light on the floor. From the outside in: a dark edge, a thick outer band
## cut into 12 plates (the cuts turn a step every frame), a thin dashed band turning the other way, a dithered glow that
## is brightest at the rim, four chevrons marching to the middle, and a diamond in the centre.
func _draw_zone(img: Image, ox: int, frame: int) -> void:
	var a := ZONE_W * 0.5 - 2.0
	var b := ZONE_H * 0.5 - 2.0
	var spin := float(frame) / ZONE_FRAMES
	for y in ZONE_H:
		for x in ZONE_W:
			var px := (x + 0.5 - ZONE_W * 0.5) / a
			var py := (y + 0.5 - ZONE_H * 0.5) / b
			var r := sqrt(px * px + py * py)
			if r > 1.03:
				continue
			var th := fposmod(atan2(py, px) / TAU, 1.0)
			var c := Color(0, 0, 0, 0)
			if r > 1.0:
				c = Color(DARK.r, DARK.g, DARK.b, 0.7)
			elif r > 0.92:
				# the outer band: 12 plates with a cut between them, a bright top edge and a darker inner edge
				var seg := fposmod(th * 12.0 + spin, 1.0)
				if seg < 0.1:
					c = Color(DARK.r, DARK.g, DARK.b, 0.55)
				else:
					var v := 1.0 if r > 0.955 else 0.78
					if seg > 0.45 and seg < 0.55 and r < 0.955:
						v = 1.0   # a rivet of light in the middle of each plate
					c = Color(v, v, v, 1.0)
			elif r > 0.9:
				c = Color(DARK.r, DARK.g, DARK.b, 0.5)
			elif r > 0.855:
				# the thin band: 24 dashes turning the other way
				var seg2 := fposmod(th * 24.0 - spin * 2.0, 1.0)
				if seg2 < 0.6:
					c = Color(0.9, 0.9, 0.9, 0.9)
			else:
				# the glow inside: strongest at the rim, dithered into hard pixels
				var level := 0.08 + 0.5 * pow(r / 0.855, 3.0)
				if _dither(x, y, level):
					c = Color(1, 1, 1, 0.42)
				# a faint dashed ring half way in
				if absf(r - 0.5) < 0.018 and fposmod(th * 16.0 + spin, 1.0) < 0.5:
					c = Color(1, 1, 1, 0.7)
				# chevrons marching to the middle, on the four axes (in the floor's own squashed space)
				var march := fposmod(spin * 2.0, 1.0)
				for k in 4:
					var ang := k * TAU / 4.0
					var ux := px * cos(ang) + py * sin(ang)      # along the axis, out from the centre
					var uy := absf(-px * sin(ang) + py * cos(ang))  # away from the axis
					for n in 2:
						var tip := 0.36 + 0.2 * n - 0.2 * march
						var d := ux - (tip + uy * 0.9)
						if uy < 0.11 and d > 0.0 and d < 0.045:
							c = Color(1, 1, 1, 0.95)
				# the diamond in the middle
				var dm := absf(px) * 1.0 + absf(py) * 1.0
				if dm < 0.13:
					c = Color(1, 1, 1, 1.0) if dm > 0.085 or dm < 0.04 else Color(DARK.r, DARK.g, DARK.b, 0.5)
			if c.a > 0.0:
				_put(img, ox + x, y, c)


# ---------------------------------------------------------------- the lightning strike

func _line(img: Image, ox: int, from: Vector2, to: Vector2, c: Color, thick := 1) -> void:
	var n := int(maxf(absf(to.x - from.x), absf(to.y - from.y))) + 1
	for i in n + 1:
		var p := from.lerp(to, float(i) / n)
		for t in thick:
			_put_cell(img, ox, int(round(p.x)), int(round(p.y)) + t, c)


func _put_cell(img: Image, ox: int, x: int, y: int, c: Color) -> void:
	if x >= 0 and x < MARK_W and y >= 0 and y < MARK_H:
		img.set_pixel(ox + x, y, c)


## Frames 0-3: the warning. Static crackles round an ellipse on the floor: jagged little arcs running along the rim and
## in towards the middle, more of them and brighter every frame. Frame 4: the flash. 5, 6: the scorch mark cooling.
func _draw_mark(img: Image, ox: int, frame: int) -> void:
	var a := 35.0
	var b := 19.0
	var mid := Vector2(MARK_W * 0.5, MARK_H * 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9100 + frame * 77
	if frame <= 3:
		var k := float(frame) / 3.0
		# a dithered pool of charge
		for y in MARK_H:
			for x in MARK_W:
				var px := (x + 0.5 - mid.x) / a
				var py := (y + 0.5 - mid.y) / b
				var r := sqrt(px * px + py * py)
				if r < 1.0 and _dither(x, y, (0.1 + 0.3 * k) * (0.4 + 0.6 * r)):
					_put_cell(img, ox, x, y, Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.55 + 0.25 * k))
				elif r >= 1.0 and r < 1.07:
					_put_cell(img, ox, x, y, Color(DARK.r, DARK.g, DARK.b, 0.6))
				elif r >= 0.93 and r < 1.0:
					var th := fposmod(atan2(py, px) / TAU * 20.0 + frame * 0.37, 1.0)
					if th < 0.45 + 0.4 * k:
						_put_cell(img, ox, x, y, CYAN if r < 0.965 else PALE)
		# crackles: jagged arcs from the rim towards the middle
		for i in 5 + frame * 3:
			var ang := rng.randf() * TAU
			var p := mid + Vector2(cos(ang) * a, sin(ang) * b) * rng.randf_range(0.75, 0.98)
			for s in rng.randi_range(2, 4):
				var q := p.lerp(mid, rng.randf_range(0.12, 0.3)) + Vector2(rng.randf_range(-5.0, 5.0), rng.randf_range(-3.0, 3.0))
				_line(img, ox, p, q, VIOLET, 2)
				_line(img, ox, p, q, PALE if rng.randf() < 0.4 + 0.5 * k else CYAN)
				p = q
		# sparks standing on the rim
		for i in 4 + frame * 2:
			var ang2 := rng.randf() * TAU
			var p2 := mid + Vector2(cos(ang2) * a, sin(ang2) * b)
			_put_cell(img, ox, int(p2.x), int(p2.y), WHITE)
			_put_cell(img, ox, int(p2.x), int(p2.y) - 1, PALE)
			_put_cell(img, ox, int(p2.x), int(p2.y) - 2, CYAN)
	elif frame == 4:
		# the flash: white-hot middle, cyan body, violet edge, rays to the rim
		for y in MARK_H:
			for x in MARK_W:
				var px2 := (x + 0.5 - mid.x) / (a * 1.25)
				var py2 := (y + 0.5 - mid.y) / (b * 1.25)
				var r2 := sqrt(px2 * px2 + py2 * py2)
				if r2 < 0.42:
					_put_cell(img, ox, x, y, WHITE)
				elif r2 < 0.62:
					_put_cell(img, ox, x, y, PALE if _dither(x, y, 0.6) else CYAN)
				elif r2 < 0.82:
					_put_cell(img, ox, x, y, CYAN if _dither(x, y, 0.5) else VIOLET)
				elif r2 < 1.0 and _dither(x, y, 0.55 * (1.0 - r2) / 0.18 + 0.15):
					_put_cell(img, ox, x, y, VIOLET)
		for i in 14:
			var ang3 := float(i) / 14.0 * TAU + rng.randf_range(-0.1, 0.1)
			var tip := mid + Vector2(cos(ang3) * a, sin(ang3) * b) * rng.randf_range(1.05, 1.3)
			var knee := mid.lerp(tip, 0.6) + Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-2.0, 2.0))
			_line(img, ox, mid, knee, PALE, 2)
			_line(img, ox, knee, tip, CYAN)
	else:
		# the scorch: a burnt, cracked patch; glowing cracks while it is hot (5), only soot once cold (6)
		var hot := frame == 5
		for y in MARK_H:
			for x in MARK_W:
				var px3 := (x + 0.5 - mid.x) / a
				var py3 := (y + 0.5 - mid.y) / b
				var r3 := sqrt(px3 * px3 + py3 * py3) + 0.08 * sin(atan2(py3, px3) * 7.0)
				if r3 < 0.55:
					_put_cell(img, ox, x, y, Color(SCORCH.r, SCORCH.g, SCORCH.b, 0.85))
				elif r3 < 0.8:
					_put_cell(img, ox, x, y, Color(SCORCH2.r, SCORCH2.g, SCORCH2.b, 0.8) if _dither(x, y, 0.75) else Color(SCORCH.r, SCORCH.g, SCORCH.b, 0.6))
				elif r3 < 1.0 and _dither(x, y, (1.0 - r3) / 0.2 * 0.6):
					_put_cell(img, ox, x, y, Color(SCORCH2.r, SCORCH2.g, SCORCH2.b, 0.6))
		rng.seed = 9555   # (the same cracks hot and cold)
		for i in 7:
			var ang4 := float(i) / 7.0 * TAU + rng.randf_range(-0.2, 0.2)
			var p4 := mid
			for s in 3:
				var q4 := mid + Vector2(cos(ang4) * a, sin(ang4) * b) * (0.25 * (s + 1)) + Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-2.0, 2.0))
				_line(img, ox, p4, q4, (CYAN if s == 0 else VIOLET) if hot else VIOLET_D)
				p4 = q4
		if hot:
			for dy in range(-2, 3):
				for dx in range(-4, 5):
					if absf(dx) / 4.5 + absf(dy) / 2.5 < 1.0:
						_put_cell(img, ox, int(mid.x) + dx, int(mid.y) + dy, PALE)


# ---------------------------------------------------------------- contact sheet

func _sheet(zone: Image, mark: Image) -> void:
	var s := 3
	var sheet := Image.create(maxi(ZONE_W * 4, MARK_W * MARK_FRAMES) * s + 40, (ZONE_H * 2 + MARK_H) * s + 80, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("3a3550"))
	for f in ZONE_FRAMES:
		var cell := zone.get_region(Rect2i(f * ZONE_W, 0, ZONE_W, ZONE_H))
		cell.resize(ZONE_W * s, ZONE_H * s, Image.INTERPOLATE_NEAREST)
		sheet.blend_rect(cell, Rect2i(0, 0, ZONE_W * s, ZONE_H * s), Vector2i(20 + (f % 4) * ZONE_W * s, 20 + (f / 4) * ZONE_H * s))
	for f in MARK_FRAMES:
		var cell2 := mark.get_region(Rect2i(f * MARK_W, 0, MARK_W, MARK_H))
		cell2.resize(MARK_W * s, MARK_H * s, Image.INTERPOLATE_NEAREST)
		sheet.blend_rect(cell2, Rect2i(0, 0, MARK_W * s, MARK_H * s), Vector2i(20 + f * MARK_W * s, 60 + ZONE_H * 2 * s))
	var dir := "res://docs/concepts/pvp_variety/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	sheet.save_png(ProjectSettings.globalize_path(dir + "fx_sheet.png"))
	print("saved ", dir, "fx_sheet.png")
