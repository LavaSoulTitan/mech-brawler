extends RefCounted
## The body-fitting shield of Ironclad's BULWARK and Leviathan's AEGIS (2026-12-16): a shell of hard light
## that follows the mech's own outline instead of a plain circle. It is made once per mech from its sprite
## sheet: the idle and walking frames laid over each other, grown by GROW sprite pixels, filled with a
## honeycomb of plates and given a bright rim. player._draw_overlays draws it over the mech.

const Sprites = preload("res://scripts/sprites.gd")

const GROW := 9          # how far the shell stands off the body, in sprite pixels
const RIM := 2
const HEX := 9.0         # size of one plate

static var _made := {}


## [texture, margin]: the shell for this sheet in sprite pixels, with `margin` pixels added all round the
## frame. Empty if the sheet has no picture.
static func shell(sheet: String, col: Color) -> Array:
	var key := sheet + col.to_html()
	if _made.has(key):
		return _made[key]
	_made[key] = []
	var Defs = Sprites.Defs
	if not Defs.SHEETS.has(sheet):
		return []
	var tex := Sprites._texture(sheet)
	if tex == null:
		return []
	var img := tex.get_image()
	if img == null:
		return []
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var d: Dictionary = Defs.SHEETS[sheet]
	var w: int = d.w
	var h: int = d.h
	var m := GROW + 4
	var size := Vector2i(w + m * 2, h + m * 2)
	# the body: idle and a few walking frames on top of each other
	var body := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var frames := [Defs.frame_index(sheet, "idle", 0)]
	var walk: int = Defs.frame_count(sheet, "walk")
	for i in range(0, walk, maxi(1, walk / 3)):
		frames.append(Defs.frame_index(sheet, "walk", i))
	for f in frames:
		body.blend_rect(img, Rect2i(Defs.frame_pos(sheet, f), Vector2i(w, h)), Vector2i(m, m))
	var mask := BitMap.new()
	mask.create_from_image_alpha(body, 0.3)
	var all := Rect2i(Vector2i.ZERO, size)
	mask.grow_mask(GROW, all)
	var inner: BitMap = mask.duplicate()
	inner.grow_mask(-RIM, all)
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var fill := Color(col.r, col.g, col.b, 0.2)
	var line := col.lerp(Color.WHITE, 0.45)
	line.a = 0.6
	for y in size.y:
		for x in size.x:
			if not mask.get_bit(x, y):
				continue
			if not inner.get_bit(x, y):
				out.set_pixel(x, y, Color.WHITE)
			elif _on_hex_edge(x, y):
				out.set_pixel(x, y, line)
			else:
				out.set_pixel(x, y, fill)
	_made[key] = [ImageTexture.create_from_image(out), m]
	return _made[key]


## Is this pixel on a line of the honeycomb?
static func _on_hex_edge(x: int, y: int) -> bool:
	var px := float(x)
	var py := float(y)
	var row_h := HEX * 1.5
	var col_w := HEX * 1.7320508
	var best := INF
	var second := INF
	var r0 := int(floor(py / row_h))
	for r in [r0 - 1, r0, r0 + 1]:
		var off := col_w * 0.5 if posmod(r, 2) == 1 else 0.0
		var c0 := int(floor((px - off) / col_w))
		for c in [c0, c0 + 1]:
			var dd := Vector2(px - (c * col_w + off), py - r * row_h).length_squared()
			if dd < best:
				second = best
				best = dd
			elif dd < second:
				second = dd
	return sqrt(second) - sqrt(best) < 1.3
