extends SceneTree
## Packs the PixelLab pictures of RIFTMOTHER (first kaiju) into art/kaiju_riftmother.png (layout in scripts/sprite_defs.gd).
## Raw frames: tools/pixellab/boss_ape/<anim>/frame_NNN.png.
## Per frame it removes the flat ground shadow PixelLab draws (the game draws its own), lines every frame up on the same anchor (middle of the feet, bottom of the
## feet) and crops all frames to one common size.
##
## Run: godot --headless --path . --quit-after 600 -s tools/pack_kaiju_riftmother.gd
## then: godot --headless --path . --import
## It prints the w / h / ox for sprite_defs.gd.

const SRC := "res://tools/pixellab/"
const OUT := "res://art/"

## sheet -> [raw folder, animation -> list of [folder, frame number]], in the order sprite_defs.gd lists them.
## The idle bobs: its second frame is the first one 1 pixel lower ("bob").
const PACKS := {
	"kaiju_riftmother": {"dir": "boss_riftmother", "anims": [
		["idle", [["s_walk", 0], ["s_walk", 0, "bob"]]],
		["walk", [["s_walk", 1], ["s_walk", 2], ["s_walk", 3], ["s_walk", 4], ["s_walk", 5], ["s_walk", 6], ["s_walk", 7], ["s_walk", 8]]],
		["windup", [["s_strike", 1]]],
		["strike", [["s_strike", 1], ["s_walk", 0]]],
		["hurt", [["s_walk", 0]]],
		["fire", [["s_walk", 0], ["s_walk", 0, "bob"]]],
		["charge", [["s_walk", 3], ["s_walk", 7]]],
		["slam", [["s_strike", 1], ["s_walk", 0]]],
		["vent", [["vent", 0], ["vent", 1, "bob"]]]]},
}
const PAD := 2


func _init() -> void:
	for sheet in PACKS:
		_pack(sheet)
	quit()


func _load(dir: String, anim: String, n: int) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path("%s%s/%s/frame_%03d.png" % [SRC, dir, anim, n]))
	img.convert(Image.FORMAT_RGBA8)
	return img


func _bounds(img: Image) -> Rect2i:
	var r := img.get_used_rect()
	return r


## Remove stray specks (dust PixelLab drew round a slam): pieces of fewer than 40 pixels that touch nothing big.
func _despeckle(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var seen := {}
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a < 0.5 or seen.has(Vector2i(x, y)):
				continue
			var comp := [Vector2i(x, y)]
			seen[Vector2i(x, y)] = true
			var i := 0
			while i < comp.size():
				var p: Vector2i = comp[i]
				i += 1
				for d in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1), Vector2i(1,1), Vector2i(-1,-1), Vector2i(1,-1), Vector2i(-1,1)]:
					var q: Vector2i = p + d
					if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and not seen.has(q) and img.get_pixel(q.x, q.y).a >= 0.5:
						seen[q] = true
						comp.append(q)
			if comp.size() < 40:
				for p in comp:
					img.set_pixel(p.x, p.y, Color(0, 0, 0, 0))


## Remove the flat shadow: the most common colour in the lowest rows, if it is dull and flat.
func _strip_shadow(img: Image) -> void:
	var r := _bounds(img)
	var counts := {}
	for y in range(maxi(r.position.y, r.end.y - 4), r.end.y):
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				counts[c] = counts.get(c, 0) + 1
	var best := Color(0, 0, 0, 0)
	var best_n := 0
	for c in counts:
		if counts[c] > best_n:
			best_n = counts[c]
			best = c
	if best_n < 12 or best.s > 0.25 or best.v < 0.2 or best.v > 0.6:
		return
	for y in range(maxi(0, r.end.y - 14), r.end.y):
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and absf(c.r - best.r) < 0.06 and absf(c.g - best.g) < 0.06 and absf(c.b - best.b) < 0.06:
				img.set_pixel(x, y, Color(0, 0, 0, 0))


## Green eyes become Riftborn purple; yellow toe caps become dull steel.
func _recolour(img: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.5 or c.s < 0.3:
				continue
			if c.h > 0.22 and c.h < 0.5:
				img.set_pixel(x, y, Color.from_hsv(0.78, c.s, c.v, c.a))
			elif c.h > 0.07 and c.h < 0.2:
				img.set_pixel(x, y, Color.from_hsv(0.72, 0.18, c.v * 0.9, c.a))


func _pack(sheet: String) -> void:
	var p: Dictionary = PACKS[sheet]
	var frames := []        # Image per frame, in sheet order
	var ref: Image = _load(p.dir, "s_walk", 0)
	_strip_shadow(ref)
	var ref_rect := _bounds(ref)
	var anchor := Vector2i(ref_rect.position.x + ref_rect.size.x / 2, ref_rect.end.y)
	for a in p.anims:
		for pick in a[1]:
			var img := _load(p.dir, pick[0], pick[1])
			_strip_shadow(img)
			_despeckle(img)
			var shifted := Image.create(img.get_width(), img.get_height() + 4, false, Image.FORMAT_RGBA8)
			shifted.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(0, 2 if pick.size() > 2 else 0))
			frames.append(shifted)
	# common crop around the anchor (feet at the bottom edge, anchor x in the middle column ox)
	var left := 0
	var right := 0
	var top := 0
	for f in frames:
		var r: Rect2i = f.get_used_rect()
		left = maxi(left, anchor.x - r.position.x)
		right = maxi(right, r.end.x - anchor.x)
		top = maxi(top, anchor.y - r.position.y)
	left += PAD
	right += PAD
	top += PAD
	var w := left + right
	var h := top + 2
	var out := Image.create(w * frames.size(), h, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		var src: Image = frames[i]
		var at := Vector2i(i * w + left - anchor.x, top - anchor.y)
		out.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), at)
	out.save_png(ProjectSettings.globalize_path(OUT + sheet + ".png"))
	print("%s: w %d, h %d, ox %d, %d frames" % [sheet, w, h, left, frames.size()])
