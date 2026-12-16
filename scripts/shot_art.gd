extends RefCounted
## Textured pictures for the guns' shots (2026-12-16, the parent picked all ten concepts on
## weapon_fx_concepts_1.png): blaster bolt, bullet tracer, shotgun pellet, rocket, flame and frost
## puffs, plasma orb, laser beam, rail slug and acid glob. Like flame_art.gd they are painted once
## in code with the PixelLab look (stepped colour bands, dithered between the bands, brightest in
## the middle, a dark outline) and kept as textures, so a shot in flight is one or two draw calls.
## Drawn at 1 pixel = 2 game units, facing right; player_shot.gd flips and turns them.
##
## Every picture has an ANCHOR: the pixel that sits on the shot's position (its head).

const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const PUFFS := 5          # flame / frost puffs, small and hot to big and spent
const LASER_W := 24       # the laser strip repeats every LASER_W pixels
const LASER_H := 12

static var _cache := {}   # name -> [ImageTexture, anchor Vector2]


## Paint everything now (main.gd calls this while the stage is being built, so the first shot
## of a fight does not stutter on the tablet).
static func warm() -> void:
	for name in ["bolt", "bullet", "shell", "rocket0", "rocket1", "plasma0", "plasma1", "rail", "acid0", "acid1", "laser", "laser_tip",
			"spread", "sonic", "saw0", "saw1", "saw2", "zap0", "zap1", "zap2", "grenade0", "grenade1"]:
		get_art(name)
	for i in PUFFS:
		get_art("flame%d" % i)
		get_art("frost%d" % i)
	get_art("shard")


## Draw a picture with its anchor on `at` (in the canvas item's own space), `scale` x the usual size.
## max_back: nothing is drawn further than this (game units) behind the anchor, so a shot's trail
## does not show behind the muzzle it has just left (below 0 cuts into the head too).
static func draw(ci: CanvasItem, name: String, at: Vector2, scale := 1.0, tint := Color.WHITE, max_back := INF) -> void:
	var art: Array = get_art(name)
	var tex: ImageTexture = art[0]
	var px := 2.0 * scale     # game units per picture pixel
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	var x0 := clampf(art[1].x - max_back / px, 0.0, w)   # first picture column that shows
	if x0 >= w:
		return
	ci.draw_texture_rect_region(tex, Rect2(at + Vector2(x0 - art[1].x, -art[1].y) * px, Vector2(w - x0, h) * px),
		Rect2(x0, 0.0, w - x0, h), tint)


static func get_art(name: String) -> Array:
	if not _cache.has(name):
		_cache[name] = _paint(name)
	return _cache[name]


static func _paint(name: String) -> Array:
	match name:
		"bolt":
			return _bolt()
		"bullet":
			return _bullet()
		"shell":
			return _shell()
		"rocket0", "rocket1":
			return _rocket(int(name.right(1)))
		"plasma0", "plasma1":
			return _plasma(int(name.right(1)))
		"rail":
			return _rail()
		"acid0", "acid1":
			return _acid(int(name.right(1)))
		"laser":
			return _laser()
		"laser_tip":
			return _laser_tip()
		"shard":
			return _shard()
		"spread":
			return _spread()
		"sonic":
			return _sonic()
		"saw0", "saw1", "saw2":
			return _saw(int(name.right(1)))
		"zap0", "zap1", "zap2":
			return _zap(int(name.right(1)))
		"grenade0", "grenade1":
			return _grenade(int(name.right(1)))
	if name.begins_with("flame"):
		return _puff(int(name.right(1)), false)
	return _puff(int(name.right(1)), true)


# ---------------------------------------------------------------- painting helpers

static func _img(w: int, h: int) -> Image:
	return Image.create(w, h, false, Image.FORMAT_RGBA8)


static func _px(img: Image, x: float, y: float, col: Color) -> void:
	var xi := int(round(x))
	var yi := int(round(y))
	if xi >= 0 and yi >= 0 and xi < img.get_width() and yi < img.get_height():
		img.set_pixel(xi, yi, col)


static func _dith(x: int, y: int, f: float) -> bool:
	return f * 16.0 > BAYER[(posmod(y, 4)) * 4 + posmod(x, 4)]


static func _rect(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			_px(img, x, y, col)


## A lump in colour bands from the outside in (cols: outside first), dithered between the bands.
## noise: how ragged its edge is (0 = a smooth oval). seed: which ragged shape.
static func _blob(img: Image, cx: float, cy: float, rx: float, ry: float, cols: Array, noise := 0.0, seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + 1
	var p0 := rng.randf() * TAU
	var p1 := rng.randf() * TAU
	var p2 := rng.randf() * TAU
	var n := cols.size()
	for y in range(int(cy - ry * 1.6) - 2, int(cy + ry * 1.6) + 3):
		for x in range(int(cx - rx * 1.6) - 2, int(cx + rx * 1.6) + 3):
			var a := atan2(y - cy, x - cx)
			var wob := 1.0 + noise * (sin(3.0 * a + p0) + 0.6 * sin(5.0 * a + p1) + 0.4 * sin(9.0 * a + p2)) * 0.5
			var d := Vector2((x - cx) / rx, (y - cy) / ry).length() / wob
			if d > 1.0:
				continue
			var v := (1.0 - d) * n
			var i := mini(n - 1, int(v))
			if i + 1 < n and _dith(x, y, (v - int(v)) * 0.7):
				i += 1
			_px(img, x, y, cols[i])


## A tapering, dithered trail from x1 (thick and bright) back to x0 (thin and faint).
static func _streak(img: Image, x0: int, x1: int, y: float, h: float, cols: Array) -> void:
	for x in range(x0, x1):
		var f := float(x - x0) / maxf(1.0, x1 - x0)
		var hh := h * f
		for yy in range(int(y - hh) - 1, int(y + hh) + 2):
			var d := absf(yy - y) / maxf(0.6, hh)
			if d > 1.0:
				continue
			var v := f * (1.0 - d * 0.6)
			if _dith(x, yy, v * 1.2):
				_px(img, x, yy, cols[mini(cols.size() - 1, int(v * cols.size()))])


## A one-pixel outline round everything painted so far.
static func _outline(img: Image, col: Color) -> void:
	var src: Image = img.duplicate()
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var xx: int = x + o.x
				var yy: int = y + o.y
				if xx >= 0 and yy >= 0 and xx < w and yy < h and src.get_pixel(xx, yy).a > 0.0:
					img.set_pixel(x, y, col)
					break


static func _done(img: Image, anchor: Vector2) -> Array:
	return [ImageTexture.create_from_image(img), anchor]


static func _c(r: int, g: int, b: int) -> Color:
	return Color8(r, g, b)


# ---------------------------------------------------------------- the pictures

## Blaster bolt: a white-hot capsule in a cyan shell with a long tapering trail and sparkles.
static func _bolt() -> Array:
	var img := _img(84, 14)
	_streak(img, 2, 66, 7.0, 3.5, [_c(20, 60, 110), _c(30, 110, 170), _c(70, 190, 235), _c(150, 235, 255)])
	_blob(img, 72.0, 7.0, 9.0, 3.6, [_c(40, 130, 200), _c(91, 227, 255), _c(200, 248, 255), Color.WHITE])
	_outline(img, _c(12, 40, 80))
	for p in [Vector2(22, 2), Vector2(37, 12), Vector2(48, 3), Vector2(12, 9)]:
		_px(img, p.x, p.y, _c(200, 248, 255))
	return _done(img, Vector2(72, 7))


## Machine gun: a brass slug on a thin orange tracer.
static func _bullet() -> Array:
	var img := _img(84, 9)
	_streak(img, 2, 69, 4.0, 1.6, [_c(120, 60, 20), _c(200, 110, 30), _c(255, 180, 60), _c(255, 235, 150)])
	_rect(img, 69, 2, 76, 6, _c(186, 140, 52))
	_rect(img, 69, 2, 76, 2, _c(240, 205, 110))
	_rect(img, 69, 6, 76, 6, _c(120, 84, 30))
	_rect(img, 77, 3, 79, 5, _c(214, 170, 70))
	_px(img, 80, 4, _c(255, 240, 190))
	_outline(img, _c(60, 36, 10))
	return _done(img, Vector2(74, 4))


## Shotgun: a glowing pellet with a short streak.
static func _shell() -> Array:
	var img := _img(26, 9)
	_streak(img, 2, 18, 4.0, 1.2, [_c(140, 70, 20), _c(230, 130, 40), _c(255, 200, 90)])
	_blob(img, 20.0, 4.0, 2.8, 2.4, [_c(230, 130, 40), _c(255, 200, 90), _c(255, 250, 220)])
	_outline(img, _c(60, 30, 8))
	return _done(img, Vector2(20, 4))


## Rocket: an olive body with fins and a red nose, and a roaring exhaust flame (2 frames).
static func _rocket(frame: int) -> Array:
	var img := _img(64, 22)
	_blob(img, 14.0 - frame * 2.0, 11.0, 12.0 + frame * 2.0, 4.5 - frame * 0.6,
		[_c(200, 60, 20), _c(255, 140, 30), _c(255, 220, 90), _c(255, 255, 230)], 0.35, 9 + frame * 4)
	_rect(img, 28, 7, 52, 15, _c(86, 100, 48))
	_rect(img, 28, 7, 52, 8, _c(140, 156, 84))
	_rect(img, 28, 14, 52, 15, _c(50, 60, 28))
	_rect(img, 40, 7, 41, 15, _c(50, 60, 28))
	_rect(img, 34, 10, 37, 12, _c(225, 215, 160))
	for i in 5:   # nose cone
		_rect(img, 53 + i * 2, 7 + i, 54 + i * 2, 15 - i, _c(204, 54, 44))
	_px(img, 54, 9, _c(255, 140, 120))
	for i in 5:   # fins
		_rect(img, 24 + i, 6 - i, 30 - i, 6 - i, _c(60, 72, 34))
		_rect(img, 24 + i, 16 + i, 30 - i, 16 + i, _c(60, 72, 34))
	_outline(img, _c(20, 24, 12))
	return _done(img, Vector2(40, 11))


## One puff of a flamethrower's stream (stage 0 = white-hot at the nozzle ... PUFFS-1 = dark smoke),
## or of a frost sprayer's mist. They overlap in flight and make a billowing stream.
static func _puff(stage: int, frost: bool) -> Array:
	var r := 5.0 + stage * 3.4
	var size := int(r * 3.4) + 6
	var img := _img(size, size)
	var mid := size * 0.5
	var fire := [[_c(255, 140, 28), _c(255, 214, 80), _c(255, 244, 170), _c(255, 255, 240)],
		[_c(226, 70, 16), _c(255, 140, 28), _c(255, 214, 80), _c(255, 244, 170)],
		[_c(150, 24, 12), _c(226, 70, 16), _c(255, 140, 28), _c(255, 214, 80)],
		[_c(110, 20, 12), _c(170, 40, 14), _c(226, 80, 20)],
		[_c(40, 36, 40), _c(62, 56, 60), _c(84, 78, 80)]]
	var ice := [[_c(175, 215, 250), _c(210, 236, 255), _c(240, 250, 255), Color.WHITE],
		[_c(120, 170, 225), _c(175, 215, 250), _c(220, 240, 255), Color.WHITE],
		[_c(70, 110, 170), _c(120, 170, 225), _c(175, 215, 250), _c(225, 242, 255)],
		[_c(60, 96, 150), _c(100, 146, 200), _c(150, 196, 240)],
		[_c(70, 96, 130), _c(100, 130, 170), _c(136, 166, 204)]]
	var cols: Array = (ice if frost else fire)[stage]
	_blob(img, mid, mid, r * 1.25, r, cols, 0.25 + stage * 0.1, stage * 7 + (50 if frost else 0))
	_outline(img, _c(30, 56, 100) if frost else (_c(70, 10, 6) if stage < 4 else _c(22, 20, 24)))
	if stage >= 1 and stage <= 3:   # embers / snow specks thrown off it
		var rng := RandomNumberGenerator.new()
		rng.seed = stage * 13 + (5 if frost else 0)
		for i in 3:
			_px(img, rng.randi_range(1, size - 2), rng.randi_range(1, size - 2), Color.WHITE if frost else _c(255, 214, 80))
	return _done(img, Vector2(mid, mid))


## An ice crystal carried in the frost mist.
static func _shard() -> Array:
	var img := _img(15, 9)
	for y in 9:
		var half := int((4 - absi(y - 4)) * 1.6)
		_rect(img, 7 - half, y, 7 + half, y, _c(235, 248, 255))
	_px(img, 7, 4, Color.WHITE)
	_rect(img, 4, 5, 9, 5, _c(190, 225, 250))
	_outline(img, _c(60, 110, 170))
	return _done(img, Vector2(7, 4))


## Plasma: a swirling orb with a white heart, sparks orbiting it and wisps trailing (2 frames).
static func _plasma(frame: int) -> Array:
	var img := _img(72, 36)
	for i in 3:
		_blob(img, 10.0 + i * 12.0, 18.0 + (3.0 if (i + frame) % 2 == 0 else -3.0), 6.0 + i, 3.0 + i, [_c(60, 26, 96), _c(110, 52, 160)], 0.5, i + frame * 3)
	_blob(img, 54.0, 18.0, 15.0, 14.0, [_c(64, 26, 104), _c(118, 54, 176), _c(200, 107, 255), _c(236, 200, 255), Color.WHITE], 0.1, 5 + frame)
	_outline(img, _c(30, 10, 56))
	for i in 9:
		var a := TAU * i / 9.0 + frame * 0.35
		_px(img, 54.0 + cos(a) * 10.0, 18.0 + sin(a) * 9.0, Color.WHITE)
		_px(img, 55.0 + cos(a) * 10.0, 18.0 + sin(a) * 9.0, _c(236, 200, 255))
	return _done(img, Vector2(54, 18))


## Laser: one LASER_W-wide piece of the beam (it repeats): a white core in a pink sheath that pulses.
static func _laser() -> Array:
	var img := _img(LASER_W, LASER_H)
	for x in LASER_W:
		var w := 3 + (1 if (x / 6) % 2 == 0 else 0)
		for y in range(6 - w, 6 + w + 1):
			var d := absi(y - 6)
			var col := _c(150, 30, 60)
			if d == 0:
				col = Color.WHITE
			elif d == 1:
				col = _c(255, 208, 216)
			elif d <= 2 or _dith(x, y, 0.5):
				col = _c(255, 74, 106)
			_px(img, x, y, col)
		_px(img, x, 6 - w - 1, _c(70, 10, 30))
		_px(img, x, 6 + w + 1, _c(70, 10, 30))
	return _done(img, Vector2(0, 6))


## The flare at the front of the laser.
static func _laser_tip() -> Array:
	var img := _img(26, 26)
	_blob(img, 13.0, 13.0, 9.0, 9.0, [_c(150, 30, 60), _c(255, 74, 106), _c(255, 208, 216), Color.WHITE], 0.6, 2)
	_outline(img, _c(70, 10, 30))
	return _done(img, Vector2(13, 13))


## Rail gun: a steel-blue slug with a long trail and shock rings round it.
static func _rail() -> Array:
	var img := _img(136, 26)
	_streak(img, 2, 106, 13.0, 4.0, [_c(20, 44, 90), _c(40, 90, 160), _c(110, 170, 230), _c(207, 232, 255)])
	for x in [36, 58, 80, 100]:
		var r: float = 3.0 + (x - 36) / 16.0
		for i in 30:
			var a := TAU * i / 30.0
			_px(img, x + cos(a) * r * 0.4, 13.0 + sin(a) * r * 1.6, _c(207, 232, 255))
	_rect(img, 106, 10, 124, 16, _c(50, 110, 180))
	_rect(img, 106, 10, 124, 11, _c(150, 200, 245))
	_rect(img, 106, 15, 124, 16, _c(24, 60, 110))
	for i in 4:   # the point
		_rect(img, 125 + i * 2, 10 + i, 126 + i * 2, 16 - i, _c(207, 232, 255))
	_outline(img, _c(10, 26, 60))
	return _done(img, Vector2(118, 13))


## Acid: a wobbling glob with a shine, and drips falling off behind it (2 frames).
static func _acid(frame: int) -> Array:
	var img := _img(56, 30)
	for i in 3:
		_blob(img, 8.0 + i * 9.5, 13.0 + i + frame, 3.0 + i * 0.7, 2.0 + i * 0.7, [_c(40, 120, 20), _c(80, 190, 30)], 0.4, i + frame * 5)
	_blob(img, 42.0, 11.0, 10.0, 8.0 - frame, [_c(30, 96, 16), _c(64, 160, 24), _c(125, 230, 60), _c(200, 255, 140)], 0.2, 11 + frame)
	_outline(img, _c(14, 50, 8))
	for p in [Vector2(38, 7), Vector2(39, 7), Vector2(38, 8)]:
		_px(img, p.x, p.y, _c(240, 255, 210))
	for p in [Vector2(20, 22 + frame * 2), Vector2(12, 25 - frame), Vector2(32, 24 + frame)]:
		_px(img, p.x, p.y, _c(125, 230, 60))
		_px(img, p.x, p.y + 1, _c(64, 160, 24))
	return _done(img, Vector2(42, 11))


# ---------------------------------------------------------------- round 2 (concepts 11 to 15, weapon_fx_concepts_2.png)

## Spread Blaster / Scatter Cannon: a green pellet with a white heart and a dithered trail.
static func _spread() -> Array:
	var img := _img(46, 13)
	_streak(img, 2, 34, 6.0, 2.6, [_c(30, 80, 20), _c(70, 150, 30), _c(130, 220, 60), _c(200, 255, 140)])
	_blob(img, 37.0, 6.0, 5.5, 4.5, [_c(70, 160, 30), _c(157, 255, 90), _c(230, 255, 190), Color.WHITE], 0.15, 3)
	_outline(img, _c(16, 50, 10))
	_px(img, 14, 2, _c(230, 255, 190))
	_px(img, 22, 11, _c(230, 255, 190))
	return _done(img, Vector2(37, 6))


## Sonic Boomer: four sound-wave arcs, the front one tallest and brightest, the back ones breaking up.
static func _sonic() -> Array:
	var img := _img(72, 50)
	for i in 4:
		var cx := 56.0 - i * 15.0
		var r := 20.0 - i * 3.5
		for step in 235:
			var deg := -58.0 + step * 0.5
			var a := deg_to_rad(deg)
			var edge := absf(deg) / 58.0
			for t in (3 if i < 2 else 2):
				var x := cx + cos(a) * (r - t) * 0.55
				var y := 25.0 + sin(a) * (r - t) * 1.15
				var col: Color = [_c(255, 250, 210), _c(255, 224, 102), _c(214, 150, 40)][mini(2, t + (1 if i > 1 else 0))]
				if i < 3 or _dith(int(x), int(y), 0.6 - edge * 0.3):
					_px(img, x, y, col)
	_outline(img, _c(96, 60, 10))
	return _done(img, Vector2(60, 25))


## Saw Launcher: a toothed steel disc with a dark hub and a bright rim (3 frames = one tooth of spin),
## trailing a thin streak of filings.
static func _saw(frame: int) -> Array:
	var img := _img(72, 34)
	var mid := Vector2(54, 17)
	_streak(img, 4, 42, 17.0, 2.2, [_c(60, 62, 70), _c(120, 124, 134), _c(200, 204, 214)])
	var teeth := 10
	var spin := frame * TAU / teeth / 3.0
	for y in 34:
		for x in range(36, 72):
			var v := Vector2(x, y) - mid
			var d := v.length()
			var saw_edge := 11.0 + 4.5 * fposmod((v.angle() + spin) * teeth / TAU, 1.0)   # sawtooth rim
			if d > saw_edge:
				continue
			var col := _c(160, 166, 178)
			if d > 11.0:
				col = _c(226, 230, 238)          # teeth
			elif d > 9.0:
				col = _c(110, 116, 128)          # dark ring under the teeth
			elif d < 3.5:
				col = _c(50, 54, 64)             # hub
			elif d < 5.0:
				col = _c(96, 100, 112)
			elif v.y < -2.0 and _dith(x, y, 0.5):
				col = _c(200, 204, 214)          # light from above
			_px(img, x, y, col)
	_px(img, 50, 11, Color.WHITE)
	_px(img, 51, 10, Color.WHITE)
	_outline(img, _c(26, 28, 36))
	return _done(img, mid)


## Storm Coil: a forked lightning bolt with a white core and a ball of sparks at its head (3 frames).
static func _zap(frame: int) -> Array:
	var img := _img(100, 36)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 + frame * 17
	var pts: Array = []
	for i in 13:
		pts.append(Vector2(4.0 + i * 7.0, 18.0 + (rng.randf_range(-6.0, 6.0) if i > 0 and i < 12 else 0.0)))
	var forks: Array = []
	for i in [4, 7, 9]:
		var up := -1.0 if rng.randf() < 0.5 else 1.0
		forks.append([pts[i], pts[i] + Vector2(7.0, 6.0 * up), pts[i] + Vector2(13.0, 11.0 * up)])
	for layer in 3:   # glow, blue, white core
		var col: Color = [_c(40, 90, 160), _c(120, 200, 255), Color.WHITE][layer]
		var half: float = [2.0, 1.0, 0.0][layer]
		for i in 12:
			_line(img, pts[i], pts[i + 1], half, col)
		for f in forks:
			_line(img, f[0], f[1], maxf(half - 1.0, 0.0), col if layer < 2 else _c(220, 245, 255))
			_line(img, f[1], f[2], maxf(half - 1.0, 0.0), col if layer < 2 else _c(220, 245, 255))
	_blob(img, 90.0, 18.0, 6.0, 6.0, [_c(60, 130, 210), _c(160, 225, 255), Color.WHITE], 0.5, 4 + frame)
	_outline(img, _c(14, 36, 80))
	return _done(img, Vector2(90, 18))


## A line `half` pixels thick either side.
static func _line(img: Image, a: Vector2, b: Vector2, half: float, col: Color) -> void:
	var n := int(a.distance_to(b) * 2.0) + 1
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		for dy in range(-int(half), int(half) + 1):
			for dx in range(-int(half), int(half) + 1):
				_px(img, p.x + dx, p.y + dy, col)


## Grenade: a ribbed olive bomb with a steel cap and a fuse that sparks (2 frames).
static func _grenade(frame: int) -> Array:
	var img := _img(26, 26)
	_blob(img, 12.0, 15.0, 9.0, 8.0, [_c(28, 40, 22), _c(52, 72, 36), _c(84, 112, 56), _c(130, 160, 90)], 0.05, 1)
	_rect(img, 5, 14, 19, 15, _c(28, 40, 22))
	_rect(img, 11, 5, 14, 7, _c(120, 124, 134))
	_rect(img, 14, 4, 17, 5, _c(170, 174, 184))
	_outline(img, _c(12, 18, 10))
	_blob(img, 19.0, 3.5, 2.5 + frame * 0.8, 2.5 + frame * 0.8, [_c(255, 60, 40), _c(255, 160, 90), _c(255, 255, 220)], 0.3, 2 + frame)
	_px(img, 8, 10, _c(200, 225, 160))
	_px(img, 9, 10, _c(200, 225, 160))
	_px(img, 8, 11, _c(200, 225, 160))
	return _done(img, Vector2(12, 15))
