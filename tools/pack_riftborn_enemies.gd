extends SceneTree
## Packs the PixelLab pictures of the Riftborn robots of the early Earth stages (grunt, shooter, heavy) into the
## game's sprite sheets art/scrapper.png, art/gunner.png and art/bruiser.png (layout in scripts/sprite_defs.gd).
## Raw frames: tools/pixellab/riftborn_<kind>/<anim>/frame_NNN.png.
## Per frame it removes the flat ground shadow PixelLab draws (the game draws its own), recolours a few stray
## colours to the Riftborn palette, lines every frame up on the same anchor (middle of the feet, bottom of the
## feet) and crops all frames to one common size.
##
## Run: godot --headless --path . --quit-after 600 -s tools/pack_riftborn_enemies.gd
## then: godot --headless --path . --import
## It prints the w / h / ox for sprite_defs.gd.

const SRC := "res://tools/pixellab/"
const OUT := "res://art/"

## sheet -> [raw folder, animation -> list of [folder, frame number]], in the order sprite_defs.gd lists them.
## The idle bobs: its second frame is the first one 1 pixel lower ("bob").
const PACKS := {
	"scrapper": {"dir": "riftborn_grunt", "anims": [
		["idle", [["walk", 0], ["walk", 0, "bob"]]],
		["walk", [["walk", 1], ["walk", 2], ["walk", 3], ["walk", 4], ["walk", 5], ["walk", 6], ["walk", 7], ["walk", 8]]],
		["windup", [["windup", 3]]],
		["strike", [["strike", 1], ["strike", 3]]],
		["hurt", [["hurt", 3], ["hurt", 4]]]]},
	"gunner": {"dir": "riftborn_shooter", "anims": [
		["idle", [["walk", 0], ["walk", 0, "bob"]]],
		["walk", [["walk", 1], ["walk", 2], ["walk", 3], ["walk", 4], ["walk", 5], ["walk", 6], ["walk", 7], ["walk", 8]]],
		["windup", [["fire", 1], ["fire", 1]]],
		["fire", [["fire", 2], ["fire", 3], ["fire", 4]]],
		["hurt", [["hurt", 3], ["hurt", 4]]]]},
	# PixelLab drew the heavy's raised-fists pose in the "strike" take and the fist thrust in the "windup" one
	"bruiser": {"dir": "riftborn_heavy", "anims": [
		["idle", [["walk", 0], ["walk", 0, "bob"]]],
		["walk", [["walk", 1], ["walk", 2], ["walk", 3], ["walk", 4], ["walk", 5], ["walk", 6], ["walk", 7], ["walk", 8]]],
		["windup", [["strike", 3]]],
		["strike", [["windup", 3], ["windup", 4]]],
		["hurt", [["hurt", 3], ["hurt", 4]]]]},
	# stages 7-12 (PixelLab: hopper "leap" take = stretched out in the air; the sniper's and mortar's fire takes have
	# one frame with a flat pink blob or a glow outline that is skipped / used as the charge)
	"hopper": {"dir": "riftborn_hopper", "anims": [
		["idle", [["walk", 0], ["walk", 0, "bob"]]],
		["walk", [["walk", 1], ["walk", 2], ["walk", 3], ["walk", 4], ["walk", 5], ["walk", 6], ["walk", 7], ["walk", 8]]],
		["windup", [["windup", 4]]],
		["strike", [["leap", 3], ["leap", 4]]],
		["hurt", [["hurt", 3], ["hurt", 4]]]]},
	"sniper": {"dir": "riftborn_sniper", "anims": [
		["idle", [["walk", 0], ["walk", 0, "bob"]]],
		["walk", [["walk", 1], ["walk", 2], ["walk", 3], ["walk", 4], ["walk", 5], ["walk", 6], ["walk", 7], ["walk", 8]]],
		["windup", [["fire", 1], ["fire", 1]]],
		["fire", [["fire", 1], ["fire", 3], ["fire", 4]]],
		["hurt", [["hurt", 3], ["hurt", 4]]]]},
	"mortar": {"dir": "riftborn_mortar", "anims": [
		["idle", [["walk", 0], ["walk", 0, "bob"]]],
		["walk", [["walk", 1], ["walk", 2], ["walk", 3], ["walk", 4], ["walk", 5], ["walk", 6], ["walk", 7], ["walk", 8]]],
		["windup", [["fire", 1], ["fire", 2]]],
		["fire", [["fire", 2], ["fire", 3], ["fire", 4]]],
		["hurt", [["hurt", 3], ["hurt", 4]]]]},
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
	var ref: Image = _load(p.dir, "walk", 0)
	_strip_shadow(ref)
	var ref_rect := _bounds(ref)
	var anchor := Vector2i(ref_rect.position.x + ref_rect.size.x / 2, ref_rect.end.y)
	for a in p.anims:
		for pick in a[1]:
			var img := _load(p.dir, pick[0], pick[1])
			_strip_shadow(img)
			_recolour(img)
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
		out.blit_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), at)
	out.save_png(ProjectSettings.globalize_path(OUT + sheet + ".png"))
	print("%s: w %d, h %d, ox %d, %d frames" % [sheet, w, h, left, frames.size()])
