extends RefCounted
## Textured fire for Dreadblaze's BLAZE LANCE and SUPERNOVA (2026-12-16). Like rock_art.gd and ice_art.gd, the
## pictures are painted once in code with the PixelLab look (the parent asked for more texture on the flames):
## licking S-curved tongues and a beam in stepped colour bands, dithered between the bands, hottest in the
## middle, with a dark red outline. Drawn at 1 pixel = 2 game units.

const TONGUES := 6
const BEAM_W := 128     # the beam strip repeats every BEAM_W pixels, so it can scroll for ever
const BEAM_H := 72
const FIRE := [Color8(120, 16, 10), Color8(196, 34, 12), Color8(244, 84, 16), Color8(255, 142, 28), Color8(255, 200, 64), Color8(255, 240, 160), Color8(255, 255, 240)]
const OUTLINE := Color8(86, 10, 8)
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

static var _tongues: Array = []
static var _beam: ImageTexture


static func warm() -> void:
	tongues()
	beam()


static func _shade(v: float, x: int, y: int) -> Color:
	var n := FIRE.size() - 1
	return FIRE[clampi(int(floor(clampf(v, 0.0, 1.0) * n + 0.25 + BAYER[(y % 4) * 4 + x % 4] / 32.0)), 0, n)]


## Flame pictures (ImageTexture), each standing on its bottom edge, short to tall.
static func tongues() -> Array:
	if _tongues.is_empty():
		for i in TONGUES:
			_tongues.append(_tongue(10.0 + (i % 3) * 3.0, 40 + i * 10, i * 1.7))
	return _tongues


static func _tongue(w: float, h: int, r: float) -> ImageTexture:
	var iw := int(w * 2.0 + w * 0.8) + 2
	var img := Image.create(iw, h, false, Image.FORMAT_RGBA8)
	var solid: Array = []
	for y in h:
		var f := 1.0 - float(y) / (h - 1)                 # 0 at the foot, 1 at the tip
		var cx := iw * 0.5 + sin(f * 5.0 + r) * w * 0.35 * f
		var hw := w * pow(1.0 - f, 0.7)
		solid.append([cx - hw, cx + hw, cx, hw])
	for y in h:
		var s: Array = solid[y]
		var f := 1.0 - float(y) / (h - 1)
		for x in iw:
			if x < s[0] or x > s[1]:
				continue
			var edge: bool = x - s[0] < 1.0 or s[1] - x < 1.0 or y == 0
			if edge:
				img.set_pixel(x, y, OUTLINE)
				continue
			# hottest low down in the middle, cooling to red at the sides and the tip
			var v := (1.0 - absf(x - s[2]) / maxf(s[3], 1.0)) * (0.95 - 0.55 * f) + 0.12 + 0.06 * sin(y * 0.9 + x * 0.7 + r)
			img.set_pixel(x, y, _shade(v, x, y))
	return ImageTexture.create_from_image(img)


## The beam strip: a white-hot core out to dark red, turbulence rolling along it, ragged tongues off both edges.
static func beam() -> ImageTexture:
	if _beam == null:
		var img := Image.create(BEAM_W, BEAM_H, false, Image.FORMAT_RGBA8)
		var mid := BEAM_H * 0.5
		var w := TAU / BEAM_W          # (every wave fits the strip a whole number of times, so it tiles)
		for x in BEAM_W:
			var edge := 19.0 + 3.0 * sin(x * w * 3.0) + 2.0 * sin(x * w * 7.0 + 1.3)
			for y in BEAM_H:
				var dy := y + 0.5 - mid
				var side := signf(dy)
				var lick := 12.0 * clampf(sin(x * w * 4.0 + side * 1.1) * 0.5 + 0.5 + 0.3 * sin(x * w * 2.0), 0.0, 1.3)
				lick *= 1.0 + 0.4 * sin(x * w + side)
				var ady := absf(dy)
				if ady >= edge + lick:
					continue
				if ady >= edge + lick - 1.0:
					img.set_pixel(x, y, OUTLINE)
					continue
				var v: float
				if ady < edge:
					v = 0.3 + 0.7 * (1.0 - ady / edge)
				else:
					v = 0.24 * (1.0 - (ady - edge) / maxf(lick, 1.0))
				v += 0.1 * sin(x * w * 3.0 - ady * 0.45) + 0.06 * sin(x * w * 8.0 + dy * 0.3)
				img.set_pixel(x, y, _shade(v, x, y))
		_beam = ImageTexture.create_from_image(img)
	return _beam
