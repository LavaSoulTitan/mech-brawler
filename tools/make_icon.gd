extends SceneTree
## Makes the app icons from the first idle frame of the Rustback sprite sheet.
## Run: godot --headless --path . --quit-after 60 -s tools/make_icon.gd
## Writes icon.png (project icon, 512), art/icon_192.png (Android launcher icon) and
## art/icon_fg_432.png + art/icon_bg_432.png (Android adaptive icon layers).

const BG := Color(0.09, 0.11, 0.2)
const BG_EDGE := Color(0.95, 0.55, 0.12)

func _init() -> void:
	_save(_icon(512, 0.8, true), "res://icon.png")
	_save(_icon(192, 0.8, true), "res://art/icon_192.png")
	# adaptive icons: the launcher crops to the middle ~66%, so keep the mech small
	_save(_icon(432, 0.55, false), "res://art/icon_fg_432.png")
	var bg := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	bg.fill(BG)
	_save(bg, "res://art/icon_bg_432.png")
	print("icons written")
	quit()

func _icon(size: int, fill: float, with_bg: bool) -> Image:
	var sheet := Image.load_from_file(ProjectSettings.globalize_path("res://art/rustback.png"))
	var frame := sheet.get_region(Rect2i(0, 0, 128, 96))
	var mech := frame.get_region(frame.get_used_rect())
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	if with_bg:
		img.fill(BG_EDGE)
		var b := maxi(2, size / 32)
		img.fill_rect(Rect2i(b, b, size - 2 * b, size - 2 * b), BG)
	else:
		img.fill(Color(0, 0, 0, 0))
	# whole-number scale so the pixel art stays crisp
	var s := maxi(1, int(floor(size * fill / maxf(mech.get_width(), mech.get_height()))))
	mech.resize(mech.get_width() * s, mech.get_height() * s, Image.INTERPOLATE_NEAREST)
	var pos := Vector2i((size - mech.get_width()) / 2, (size - mech.get_height()) / 2)
	img.blend_rect(mech, Rect2i(Vector2i.ZERO, mech.get_size()), pos)
	return img

func _save(img: Image, path: String) -> void:
	img.save_png(ProjectSettings.globalize_path(path))
