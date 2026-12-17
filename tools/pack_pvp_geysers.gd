extends SceneTree
## Draws the LAVA GEYSER pictures of the volcanic PvP arena (scripts/pvp_geyser.gd), by code, in hard pixels
## (user, 2026-12-17: not a brick ring and pedestal: "a crack in the ground has opened and fire erupts out").
##   art/pvp_arena/geyser_cracks.png   3 crack shapes (rows) x 7 states (columns), each cell CRACK_W x CRACK_H px
##       states: 0 idle hairline ember, 1 and 2 warning (two pulses), 3 and 4 open and glowing (two pulses),
##               5 cooling (red), 6 cooling (dim)
##   art/pvp_arena/geyser_column.png   FRAMES fire and lava column frames side by side, each COL_W x COL_H px
## 1 pixel = 2 world units, like the mech sprites. The crack lies flat on the floor (a long squashed sliver), the column
## stands up from its middle. Run: godot --headless --path . --quit-after 120 -s tools/pack_pvp_geysers.gd
## Add "-- sheet" for a labelled contact sheet of every picture (docs/concepts/pvp_arenas/shots/geyser/geyser_sheet.png).

const OUT := "res://art/pvp_arena/"
const CRACK_W := 96
const CRACK_H := 48
const STATES := 7
const VARIANTS := 3
const COL_W := 96
const COL_H := 144
const FRAMES := 8

# the palette of the floor (A3) and the old eruption picture: charcoal rim, maroon, red, orange, yellow, near white
const CHAR := Color("17101a")
const CHAR2 := Color("2c1f2c")
const MAROON := Color("5a1424")
const RED := Color("c8321a")
const ORANGE := Color("ff7a1a")
const AMBER := Color("ffb02e")
const YELLOW := Color("ffe45a")
const WHITE := Color("fff6c0")
const SMOKE := Color("2a2128")


func _process(_delta: float) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var cracks := Image.create(CRACK_W * STATES, CRACK_H * VARIANTS, false, Image.FORMAT_RGBA8)
	for v in VARIANTS:
		for s in STATES:
			_draw_crack(cracks, s * CRACK_W, v * CRACK_H, v, s)
	cracks.save_png(ProjectSettings.globalize_path(OUT + "geyser_cracks.png"))
	var col := Image.create(COL_W * FRAMES, COL_H, false, Image.FORMAT_RGBA8)
	for f in FRAMES:
		_draw_column(col, f * COL_W, f)
	col.save_png(ProjectSettings.globalize_path(OUT + "geyser_column.png"))
	print("saved geyser_cracks.png ", cracks.get_size(), " and geyser_column.png ", col.get_size())
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] == "sheet":
		_contact_sheet(cracks, col)
	quit()
	return false


# ---------------------------------------------------------------- the crack

## The middle line of crack `variant`: a jagged path left to right, as points (x, y) inside the cell.
func _crack_path(variant: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7001 + variant * 313
	var pts: Array = []
	var n := 22
	var y := CRACK_H * 0.5
	var drift: float = [0.0, 0.25, -0.2][variant]
	for i in n:
		var t := float(i) / float(n - 1)
		var x := 5.0 + t * (CRACK_W - 10.0)
		y += rng.randf_range(-2.4, 2.4) + drift * sin(t * 6.0 + variant)
		y = clampf(y, 10.0, CRACK_H - 10.0)
		pts.append(Vector2(x, y))
	return pts


## Branches off the main crack (small side cracks), per variant.
func _branches(variant: int, path: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9100 + variant * 71
	var out: Array = []
	for k in 3:
		var at: Vector2 = path[rng.randi_range(4, path.size() - 5)]
		var dir := Vector2(rng.randf_range(0.5, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(-0.9, 0.9)).normalized()
		var b: Array = []
		var p := at
		for j in rng.randi_range(5, 9):
			b.append(p)
			p += dir * 2.0 + Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.9, 0.9))
		out.append(b)
	return out


func _put(im: Image, ox: int, oy: int, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < CRACK_W and y < CRACK_H:
		im.set_pixel(ox + x, oy + y, c)


## One crack picture. `open` (0..1) is how wide it is split, `glow` which colours its inside shows.
func _draw_crack(im: Image, ox: int, oy: int, variant: int, state: int) -> void:
	var path := _crack_path(variant)
	var rng := RandomNumberGenerator.new()
	rng.seed = 555 + variant * 17 + state
	# [half width in pixels at the middle, glow 0..1, rim?]
	var half: float = [0.0, 1.7, 2.6, 5.5, 6.0, 4.5, 3.0][state]
	var glow: float = [0.18, 0.55, 0.75, 1.0, 0.95, 0.5, 0.22][state]
	var rim: bool = state >= 3
	# the glow patch on the floor around it (warning and open): a soft dither of orange
	if state >= 1 and state <= 5:
		var spread: float = [0.0, 5.0, 8.0, 12.0, 12.0, 8.0, 0.0][state]
		for p in path:
			for k in 10:
				var q: Vector2 = p + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.6, 0.6)) * spread
				if rng.randf() < 0.55 * glow:
					_put(im, ox, oy, int(q.x), int(q.y), MAROON if rng.randf() < 0.6 else RED)
	# the charred rim, then the molten inside
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var t := float(i) / float(path.size() - 2)
		var taper := pow(sin(PI * clampf(t, 0.04, 0.96)), 0.8)
		var w: float = half * taper
		var steps := int(a.distance_to(b)) * 2 + 1
		for s in steps:
			var p := a.lerp(b, float(s) / float(steps))
			if rim:
				var rw: float = w + 1.6
				for dy in range(-int(ceil(rw)), int(ceil(rw)) + 1):
					if absf(dy) <= rw:
						_put(im, ox, oy, int(p.x), int(p.y) + dy, CHAR if absf(dy) > rw - 1.0 else CHAR2)
			var iw := maxf(w, 0.0)
			if state == 0:
				# hairline: single ember pixels along the line, mostly dark red, a few bright
				if rng.randf() < 0.55:
					_put(im, ox, oy, int(p.x), int(p.y), MAROON if rng.randf() < 0.8 else ORANGE)
				continue
			for dy in range(-int(ceil(iw)), int(ceil(iw)) + 1):
				var d := absf(float(dy)) / maxf(iw, 0.8)
				if d > 1.0:
					continue
				var c := _lava_colour(d, glow, rng)
				_put(im, ox, oy, int(p.x), int(p.y) + dy, c)
	# side cracks
	for b in _branches(variant, path):
		for p in b:
			var c: Color = MAROON if state == 0 else (RED if glow > 0.45 else MAROON)
			if state >= 3 and state <= 4 and rng.randf() < 0.4:
				c = ORANGE
			_put(im, ox, oy, int(p.x), int(p.y), c)
	# rock chips beside the open crack
	if state >= 3 and state <= 5:
		for k in 14:
			var p: Vector2 = path[rng.randi_range(2, path.size() - 3)]
			var q: Vector2 = p + Vector2(rng.randf_range(-7.0, 7.0), rng.randf_range(-7.0, 7.0))
			var dist := absf(q.y - p.y)
			if dist > half + 2.5:
				_put(im, ox, oy, int(q.x), int(q.y), CHAR2)
				_put(im, ox, oy, int(q.x) + 1, int(q.y), CHAR)


## The inside colour of a crack: d is 0 in the middle and 1 at the edge.
func _lava_colour(d: float, glow: float, rng: RandomNumberGenerator) -> Color:
	var heat := (1.0 - d) * glow + rng.randf_range(-0.08, 0.08)
	if heat > 0.85:
		return WHITE if heat > 0.95 else YELLOW
	if heat > 0.62:
		return AMBER
	if heat > 0.42:
		return ORANGE
	if heat > 0.25:
		return RED
	return MAROON


# ---------------------------------------------------------------- the column

## Frame f of the eruption: flame tongues that sway and flicker, a bright core, a splash at the foot, smoke at the top,
## sparks and lava droplets. Bottom middle of the cell is the vent.
func _draw_column(im: Image, ox: int, f: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31337 + f * 977
	var cx := COL_W / 2
	var base := COL_H - 14   # the vent's row in the cell (the splash sits round it)
	var phase := float(f) / float(FRAMES) * TAU
	# smoke first (behind): dark puffs at the top, drifting sideways with the frame
	for k in 9:
		var sy := 6 + rng.randi_range(0, 22)
		var sx := cx + int(sin(phase + k) * 10.0) + rng.randi_range(-9, 9)
		var r := rng.randi_range(4, 8)
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dy * dy <= r * r and rng.randf() < 0.55:
					_col_put(im, ox, sx + dx, sy + dy, SMOKE if (dx + dy + f) % 3 != 0 else CHAR2)
	# flame tongues, outer layers first: [colour, width scale, height scale]
	var layers := [[RED, 1.0, 1.0], [ORANGE, 0.78, 0.94], [AMBER, 0.55, 0.86], [YELLOW, 0.34, 0.72], [WHITE, 0.16, 0.5]]
	var tongues := 7
	for layer in layers:
		for k in tongues:
			var kk := float(k) / float(tongues - 1) - 0.5
			var h: float = (86.0 + 34.0 * sin(phase * 2.0 + k * 1.9) + rng.randf_range(-8.0, 8.0)) * (1.0 - absf(kk) * 0.7) * layer[2]
			var w0: float = (7.0 + 3.0 * cos(phase + k)) * layer[1]
			var x0 := cx + kk * 30.0 * (1.0 if layer[0] != WHITE else 0.3)
			for y in range(0, int(h)):
				var u: float = float(y) / h
				var sway: float = sin(phase + u * 4.0 + k * 1.3) * (3.0 + 7.0 * u) * (1.0 + kk * 0.5)
				var hw: float = w0 * pow(1.0 - u, 0.7) + 0.6
				var yy := base - y
				for dx in range(-int(hw), int(hw) + 1):
					# ragged edges: the outer layers flake away
					if absf(float(dx)) > hw - 1.0 and rng.randf() < 0.35:
						continue
					_col_put(im, ox, int(x0 + sway) + dx, yy, layer[0])
	# the splash at the foot: a bright squashed ellipse of lava
	for y in range(-5, 6):
		for x in range(-30, 31):
			var e := (float(x) / 30.0) * (float(x) / 30.0) + (float(y) / 5.0) * (float(y) / 5.0)
			if e <= 1.0:
				var heat := 1.0 - e
				var c := YELLOW if heat > 0.65 else (AMBER if heat > 0.4 else (ORANGE if heat > 0.2 else RED))
				_col_put(im, ox, cx + x, base + y, c)
	# lava droplets arcing out and falling back, and sparks
	for k in 10:
		var ang := rng.randf_range(-1.2, 1.2)
		var life := rng.randf_range(0.2, 1.0)
		var px := cx + int(sin(ang) * 46.0 * life)
		var py := base - int((1.0 - (life * 2.0 - 1.0) * (life * 2.0 - 1.0)) * 70.0) - 6
		_col_put(im, ox, px, py, ORANGE)
		_col_put(im, ox, px + 1, py, AMBER)
		_col_put(im, ox, px, py + 1, RED)
	for k in 12:
		_col_put(im, ox, cx + rng.randi_range(-34, 34), base - rng.randi_range(10, 120), YELLOW if k % 3 != 0 else WHITE)


func _col_put(im: Image, ox: int, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < COL_W and y < COL_H:
		im.set_pixel(ox + x, y, c)


# ---------------------------------------------------------------- contact sheet

func _contact_sheet(cracks: Image, col: Image) -> void:
	var scale := 3
	var margin := 18
	var w: float = maxi(cracks.get_width(), col.get_width()) * scale + 20
	var h: float = (cracks.get_height() + col.get_height()) * scale + 3 * margin + 20
	var sheet := Image.create(w, h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.22, 0.2, 0.26))
	var a: Image = cracks.duplicate()
	a.resize(a.get_width() * scale, a.get_height() * scale, Image.INTERPOLATE_NEAREST)
	var b: Image = col.duplicate()
	b.resize(b.get_width() * scale, b.get_height() * scale, Image.INTERPOLATE_NEAREST)
	sheet.blend_rect(a, Rect2i(0, 0, a.get_width(), a.get_height()), Vector2i(10, margin))
	sheet.blend_rect(b, Rect2i(0, 0, b.get_width(), b.get_height()), Vector2i(10, a.get_height() + 2 * margin))
	var dir := "res://docs/concepts/pvp_arenas/shots/geyser/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	sheet.save_png(ProjectSettings.globalize_path(dir + "geyser_sheet_raw.png"))
