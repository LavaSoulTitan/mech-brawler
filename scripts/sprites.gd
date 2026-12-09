extends RefCounted
## Draws frames from the character sprite sheets in art/ (see sprite_defs.gd).

const Defs = preload("res://scripts/sprite_defs.gd")

static var _textures := {}


static func _texture(sheet: String) -> Texture2D:
	if not _textures.has(sheet):
		_textures[sheet] = load("res://art/" + sheet + ".png")
	return _textures[sheet]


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
	var src := Rect2(idx * w, 0, w, h)
	var dst := Rect2(-ox * 2.0, -h * 2.0 + 2.0, w * 2.0, h * 2.0)
	ci.draw_texture_rect_region(tex, dst, src, tint)
