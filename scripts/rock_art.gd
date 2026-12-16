extends RefCounted
## Textured slabs and chunks of road for Colossus's TITANFALL (2026-12-16). The parent asked for the erupting
## rock to have the PixelLab look, not flat shapes: every slab has a lit face and a shadow face split at a
## ridge, strata lines, chips, grain, stepped colours with a dither between them, a dark outline, a strip of
## road surface (some with road paint) on top and a hot orange edge where it broke off. Painted once in code
## and kept (call warm() while a stage loads), then drawn as pictures at 1 pixel = 2 game units.

const SLABS := 6
const CHUNKS := 4
const ROCK := [Color8(30, 27, 31), Color8(56, 51, 54), Color8(86, 79, 77), Color8(120, 111, 103), Color8(158, 147, 133), Color8(196, 186, 168)]
const OUTLINE := Color8(18, 15, 18)
const ASPHALT := Color8(44, 45, 54)
const ASPHALT_LIGHT := Color8(64, 66, 78)
const PAINT := Color8(214, 200, 150)
const HOT := Color8(255, 140, 30)
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

static var _slabs: Array = []
static var _chunks: Array = []


static func warm() -> void:
	slabs()
	chunks()


## The slab pictures (ImageTexture), each standing on its bottom edge.
static func slabs() -> Array:
	if _slabs.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 4711
		for i in SLABS:
			_slabs.append(_slab(rng, 26 + rng.randi_range(0, 10), 52 + rng.randi_range(0, 22), i % 3 == 0))
	return _slabs


## Small faceted rocks that fly through the air.
static func chunks() -> Array:
	if _chunks.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 1299
		for i in CHUNKS:
			_chunks.append(_chunk(rng, 7 + i * 2))
	return _chunks


static func _shade(v: float, x: int, y: int) -> Color:
	var n := ROCK.size() - 1
	var idx := clampi(int(floor(clampf(v, 0.0, 1.0) * n + 0.25 + BAYER[(y % 4) * 4 + x % 4] / 32.0)), 0, n)
	return ROCK[idx]


static func _slab(rng: RandomNumberGenerator, w: int, h: int, paint: bool) -> ImageTexture:
	# the outline: a peaked top (left shoulder, tip, right shoulder), then straight sides down to a wider foot
	var tip_x := w * rng.randf_range(0.4, 0.6)
	var sh_l := rng.randf_range(4.0, 11.0)       # how far below the tip each shoulder is
	var sh_r := rng.randf_range(6.0, 14.0)
	var in_l := w * rng.randf_range(0.12, 0.2)   # how far the top is in from the foot
	var in_r := w * rng.randf_range(0.1, 0.2)
	var ridge := rng.randf_range(0.36, 0.58)
	var left: Array = []
	var right: Array = []
	for y in h:
		var xl := lerpf(in_l, 0.0, float(y) / h)
		var xr := lerpf(w - in_r, w - 1.0, float(y) / h)
		if y < sh_l:
			xl = lerpf(tip_x, xl, y / sh_l)
		if y < sh_r:
			xr = lerpf(tip_x, xr, y / sh_r)
		left.append(xl)
		right.append(xr)
	var strata: Array = []
	for k in 3:
		strata.append([h * (0.25 + 0.25 * k) + rng.randf_range(-3.0, 3.0), rng.randf_range(-0.3, 0.3)])
	var chips: Array = []
	for k in 4:
		chips.append(Vector2(rng.randf_range(4.0, w - 4.0), rng.randf_range(12.0, h - 6.0)))
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			if x < left[y] or x > right[y]:
				continue
			var span: float = maxf(right[y] - left[y], 1.0)
			var fx: float = (x - left[y]) / span
			var fy := float(y) / h
			var edge: bool = x - 1 < left[y] or x + 1 > right[y] or y == h - 1 or y == 0 or x < left[y - 1] or x > right[y - 1]
			if edge:
				img.set_pixel(x, y, OUTLINE)
				continue
			var v := (0.8 - fx * 0.2) if fx < ridge else (0.3 - (fx - ridge) * 0.15)
			v -= fy * 0.12
			if fx < ridge and fy < 0.22 + fx * 0.5:
				v += 0.16                                    # a brighter facet where the top catches the light
			if fx >= ridge and fy > 0.6:
				v -= 0.12                                    # the shadow side goes darker low down
			if fx < ridge and absf(fx - ridge) * span < 1.5:
				v += 0.22                                    # the lit ridge line
			v += (rng.randf() - 0.5) * 0.07                  # grain
			for s in strata:
				var d: float = y - s[0] - x * s[1]
				if absf(d) < 1.2:
					v -= 0.3
				elif absf(d - 2.0) < 0.8:
					v += 0.14
			for c in chips:
				var dd: float = Vector2(x, y).distance_squared_to(c)
				if dd < 5.0:
					v -= 0.3
				elif dd < 9.0 and y > c.y:
					v += 0.25
			var col := _shade(v, x, y)
			# the road surface it was torn from: a strip under the top edge
			var top_y: float = sh_l * (1.0 - (x - left[0]) / maxf(tip_x - left[0], 1.0)) if x < tip_x else sh_r * (x - tip_x) / maxf(right[int(sh_r)] - tip_x, 1.0)
			if y - top_y < 6.0:
				col = ASPHALT_LIGHT if (x + y) % 5 == 0 else ASPHALT
				if paint and fx > 0.3 and fx < 0.7:
					col = PAINT
			if fy > 0.86:
				col = col.lerp(HOT, (fy - 0.86) / 0.14 * 0.75)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _chunk(rng: RandomNumberGenerator, s: int) -> ImageTexture:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c := Vector2(s * 0.5 - 0.5, s * 0.5 - 0.5)
	var rad: Array = []
	for k in 8:
		rad.append(s * rng.randf_range(0.34, 0.5))
	for y in s:
		for x in s:
			var p := Vector2(x, y) - c
			var ang := fposmod(p.angle(), TAU) / TAU * 8.0
			var r: float = lerpf(rad[int(ang) % 8], rad[(int(ang) + 1) % 8], ang - floor(ang))
			var d := p.length()
			if d > r:
				continue
			if d > r - 1.0:
				img.set_pixel(x, y, OUTLINE)
				continue
			var v := 0.75 if p.x + p.y * 0.6 < 0.0 else 0.3     # lit top-left facet, shadow bottom-right
			if absf(p.x + p.y * 0.6) < 0.8:
				v = 0.95
			img.set_pixel(x, y, _shade(v + (rng.randf() - 0.5) * 0.08, x, y))
	return ImageTexture.create_from_image(img)
