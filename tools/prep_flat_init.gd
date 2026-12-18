extends SceneTree
## Pads each code-drawn reference (docs/concepts/props_flat/ref) onto a clear canvas PixelLab accepts (sides in
## multiples of 4, a margin all round; small props doubled) for img2img: docs/concepts/props_flat/init/<kind>.png
##   godot --headless --path . --quit-after 60 -s tools/prep_flat_init.gd
const REF := "res://docs/concepts/props_flat/ref/"
const OUT := "res://docs/concepts/props_flat/init/"


func _process(_delta: float) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for f in DirAccess.get_files_at(REF):
		if not f.ends_with(".png"):
			continue
		var im := Image.load_from_file(ProjectSettings.globalize_path(REF + f))
		im.convert(Image.FORMAT_RGBA8)
		var z := 2 if maxi(im.get_width(), im.get_height()) < 70 else 1
		im.resize(im.get_width() * z, im.get_height() * z, Image.INTERPOLATE_NEAREST)
		var w := int(ceil((im.get_width() + 16) / 4.0)) * 4
		var h := int(ceil((im.get_height() + 16) / 4.0)) * 4
		var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
		out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i((w - im.get_width()) / 2, h - 8 - im.get_height()))
		out.save_png(ProjectSettings.globalize_path(OUT + f))
		print(f, " ", w, "x", h, " z", z)
	quit()
	return true
