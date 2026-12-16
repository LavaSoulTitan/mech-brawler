extends RefCounted
## Textured ice for Glacior's ABSOLUTE ZERO (2026-12-16). Like rock_art.gd, the pictures are painted once in
## code with the PixelLab look (the parent asked for textured effects, not flat shapes): every crystal has a
## lit facet and a shadow facet split at a ridge, stepped blues with a dither between them, a white glint
## down the lit edge, inner fracture lines and a dark blue outline. Drawn at 1 pixel = 2 game units.

const SHARDS := 6
const PATCHES := 3
const ICE := [Color8(24, 58, 112), Color8(42, 98, 164), Color8(70, 146, 214), Color8(118, 192, 244), Color8(176, 226, 255), Color8(228, 246, 255)]
const OUTLINE := Color8(14, 36, 78)
const GLINT := Color8(255, 255, 255)
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

static var _shards: Array = []
static var _patches: Array = []


static func warm() -> void:
	shards()
	patches()


## Crystal pictures (ImageTexture), each standing on its bottom edge, from short and stubby to tall and thin.
static func shards() -> Array:
	if _shards.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 2014
		for i in SHARDS:
			_shards.append(_shard(rng, 12 + (i % 3) * 4 + rng.randi_range(0, 3), 34 + i * 9))
	return _shards


## Flat patches of frost lying on the road.
static func patches() -> Array:
	if _patches.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 733
		for i in PATCHES:
			_patches.append(_patch(rng, 70 + i * 12, 20 + i * 3))
	return _patches


static func _shade(v: float, x: int, y: int) -> Color:
	var n := ICE.size() - 1
	return ICE[clampi(int(floor(clampf(v, 0.0, 1.0) * n + 0.25 + BAYER[(y % 4) * 4 + x % 4] / 32.0)), 0, n)]


static func _shard(rng: RandomNumberGenerator, w: int, h: int) -> ImageTexture:
	var tip_x := w * rng.randf_range(0.35, 0.65)
	var neck := h * rng.randf_range(0.22, 0.34)      # the pointed top is this tall
	var ridge := rng.randf_range(0.38, 0.6)
	var cracks: Array = []
	for k in 2:
		cracks.append([h * rng.randf_range(0.35, 0.85), rng.randf_range(-0.9, 0.9)])
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var xl := lerpf(w * 0.12, 0.0, float(y) / h)
		var xr := lerpf(w * 0.88, w - 1.0, float(y) / h)
		if y < neck:
			xl = lerpf(tip_x, xl, y / neck)
			xr = lerpf(tip_x, xr, y / neck)
		var rx := lerpf(tip_x, w * ridge, clampf(y / neck, 0.0, 1.0))
		for x in w:
			if x < floor(xl) or x > ceil(xr):
				continue
			var edge: bool = x <= floor(xl) or x >= ceil(xr) or y == h - 1
			var col: Color
			if edge:
				col = OUTLINE
			else:
				var lit := x < rx
				# brightest near the tip, deeper blue at the foot; the shadow facet is two steps darker
				var v := (0.95 if lit else 0.55) - 0.45 * float(y) / h
				if absf(x - rx) < 0.6:
					v += 0.25
				for c in cracks:
					if absf(y - c[0] - (x - rx) * c[1]) < 0.6 and not lit:
						v -= 0.3
				col = _shade(v, x, y)
				if lit and x - floor(xl) == 1 and y > neck * 0.5 and y % 7 != 0:
					col = GLINT
			col.a = 0.92 if edge else 0.82
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _patch(rng: RandomNumberGenerator, w: int, h: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var veins: Array = []
	for k in 4:
		veins.append([rng.randf_range(0.0, w), rng.randf_range(-0.5, 0.5), rng.randf_range(0.2, 0.8) * h])
	for y in h:
		for x in w:
			var dx := (x - w * 0.5) / (w * 0.5)
			var dy := (y - h * 0.5) / (h * 0.5)
			var d := dx * dx + dy * dy + 0.12 * sin(x * 0.7) * sin(y * 1.3)
			# a dithered edge: solid in the middle, breaking up into flecks at the rim
			if d > 0.55 + BAYER[(y % 4) * 4 + x % 4] / 34.0:
				continue
			var v := 0.75 - d * 0.5
			for vn in veins:
				if absf(y - vn[2] - (x - vn[0]) * vn[1]) < 0.6:
					v += 0.3
			var col := _shade(v, x, y)
			col.a = 0.6
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
