extends SceneTree
## Colossus pose 3 (full thrust): the edit lost the visor/head, which in the base picture sits in the chest. Copies it from
## the base picture (rect SRC) onto the WORKING poses/frame_003.png at DST (run it after strip_cannon.gd and erase_mount.gd, which would erase it).
## godot --headless --path . --quit-after 60 -s tools/paste_head.gd
const SRC := Rect2i(109, 45, 26, 30)
var DST := Vector2i(86, 29)
func _initialize() -> void:
	var d := ProjectSettings.globalize_path("res://tools/pixellab/mech_colossus/")
	var base := Image.load_from_file(d + "concepts/base_redraw.png"); base.convert(Image.FORMAT_RGBA8)
	var p := Image.load_from_file(d + "poses/frame_003.png"); p.convert(Image.FORMAT_RGBA8)
	var head := base.get_region(SRC)
	for y in head.get_height():
		for x in head.get_width():
			var c := head.get_pixel(x, y)
			if c.a > 0.5:
				p.set_pixel(DST.x + x, DST.y + y, c)
	p.save_png(d + "poses/frame_003.png")
	quit()
