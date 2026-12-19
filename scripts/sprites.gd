extends RefCounted
## Draws frames from the character sprite sheets in art/ (see sprite_defs.gd).

const Defs = preload("res://scripts/sprite_defs.gd")

static var _textures := {}


static func _texture(sheet: String) -> Texture2D:
	if not _textures.has(sheet):
		_textures[sheet] = load("res://art/" + sheet + ".png")
	return _textures[sheet]


static var _eyes := {}


## Where a character's glowing red eye is in its idle pose, in game units from the
## feet (facing right), found by looking for the bright red pixels in the sheet.
## null if it has none. Used by the light layer (glow.gd).
static func eye_point(sheet: String):
	if _eyes.has(sheet):
		return _eyes[sheet]
	_eyes[sheet] = null
	if not Defs.SHEETS.has(sheet):
		return null
	var tex := _texture(sheet)
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	var d: Dictionary = Defs.SHEETS[sheet]
	var at := Defs.frame_pos(sheet, Defs.frame_index(sheet, "idle", 0))
	var x0: int = at.x
	var sum := Vector2.ZERO
	var n := 0
	for y in int(d.h * 0.6):
		for x in d.w:
			var c := img.get_pixel(x0 + x, at.y + y)
			if c.a > 0.5 and c.r > 0.85 and c.g < 0.45 and c.b < 0.45:
				sum += Vector2(x, y)
				n += 1
	if n > 0 and n <= 40:
		var p := sum / n
		var ex: float = (p.x - d.ox) * 2.0
		if d.get("faces_left", false):
			ex = -ex   # the picture is mirrored when drawn
		_eyes[sheet] = Vector2(ex, (p.y - d.h) * 2.0 + 2.0)
	return _eyes[sheet]


static var _heads := {}


## The top of a character's head in one frame, in game units from the feet (facing right, like draw()), and the
## width of the head there: Vector3(x, y, width). Found from the highest solid pixels of the frame, so it follows
## every mech's own head (and its bobbing); cached per frame. Used by the PvP Santa hats (santa_hat.gd).
## Vector3.ZERO if the sheet has no picture.
static func head_top(sheet: String, anim: String, i: int) -> Vector3:
	if not Defs.SHEETS.has(sheet):
		return Vector3.ZERO
	var idx := Defs.frame_index(sheet, anim, i)
	var key := sheet + ":" + str(idx)
	if _heads.has(key):
		return _heads[key]
	_heads[key] = Vector3.ZERO
	var tex := _texture(sheet)
	if tex == null:
		return Vector3.ZERO
	var img := tex.get_image()
	if img == null:
		return Vector3.ZERO
	if img.is_compressed():
		img.decompress()
	var d: Dictionary = Defs.SHEETS[sheet]
	var at := Defs.frame_pos(sheet, idx)
	# the first row from the top with a real head's width of solid pixels (a lone aerial or spike is skipped)
	var need := maxi(5, int(d.w * 0.05))
	for y in d.h:
		var xs := []
		for x in d.w:
			if img.get_pixel(at.x + x, at.y + y).a > 0.5:
				xs.append(x)
		if xs.size() >= need:
			var sum := 0.0
			for x in xs:
				sum += x
			var u: float = d.get("unit", 2.0)
			var cx := sum / xs.size()
			var mirror := -1.0 if d.get("faces_left", false) else 1.0
			_heads[key] = Vector3((cx - d.ox) * u * mirror, (y - d.h) * u + 2.0, float(xs.back() - xs[0] + 1) * u)
			break
	return _heads[key]


## Draw one frame with the feet at (0, 0) of the current draw transform, facing
## right (flip the transform to face left). One sprite pixel = 2 game units.
## A tint brighter than white (like Color(4, 4, 4)) makes a white hit flash.
static func draw(ci: CanvasItem, sheet: String, anim: String, i: int, tint: Color = Color.WHITE) -> void:
	var tex := _texture(sheet)
	if tex == null:
		return
	var d: Dictionary = Defs.SHEETS[sheet]
	var w: int = d.w
	var h: int = d.h
	var ox: int = d.ox
	var idx := Defs.frame_index(sheet, anim, i)
	var src := Rect2(Vector2(Defs.frame_pos(sheet, idx)), Vector2(w, h))
	var u: float = d.get("unit", 2.0)
	var dst := Rect2(-ox * u, -h * u + 2.0, w * u, h * u)
	ci.draw_texture_rect_region(tex, dst, src, tint)


## Rows y0 to y1 (frame pixels) of a frame, moved shift_x frame pixels along: the top or the legs of a frame,
## for a mech striking while it walks (player._walk_strike).
static func draw_rows(ci: CanvasItem, sheet: String, anim: String, i: int, y0: int, y1: int, shift: Vector2, tint: Color = Color.WHITE, layer: String = "") -> void:
	var tex := _texture(sheet + layer)     # layer: another PNG with the same frame layout (art/<sheet><layer>.png)
	if tex == null:
		return
	var d: Dictionary = Defs.SHEETS[sheet]
	var w: int = d.w
	var h: int = d.h
	var ox: int = d.ox
	var pos := Vector2(Defs.frame_pos(sheet, Defs.frame_index(sheet, anim, i)))
	var src := Rect2(pos + Vector2(0, y0), Vector2(w, y1 - y0))
	var dst := Rect2((shift.x - ox) * 2.0, (y0 + shift.y - h) * 2.0 + 2.0, w * 2.0, (y1 - y0) * 2.0)
	ci.draw_texture_rect_region(tex, dst, src, tint)
