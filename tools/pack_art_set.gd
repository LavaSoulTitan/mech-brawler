extends SceneTree
## Packs the raw PixelLab pictures of one backdrop set (tools/pixellab/<set>/) into art/<set>/.
## The set's theme in stages.gd points at it with "art": "<set>". Raw files: skyline_raw.png,
## shops_a_raw.png, shops_b_raw.png (a strip of buildings, or of trees and fences...), road_raw.png,
## cables_fg_raw.png, optional lamp_fg_raw.png, and props/props_a..f.png.
## Run: godot --headless --path . --quit-after 120 -s tools/pack_art_set.gd -- <set> [top_rows_to_cut] [b_start_x]
## (the top rows of a building strip are cut because the roof is drawn in code; use 0 for trees and hills)

var set_name := ""


func _load(name: String) -> Image:
	var im := Image.load_from_file(ProjectSettings.globalize_path("res://tools/pixellab/%s/%s" % [set_name, name]))
	im.convert(Image.FORMAT_RGBA8)
	return im


func _save(im: Image, name: String) -> void:
	var dir := ProjectSettings.globalize_path("res://art/%s/" % set_name)
	DirAccess.make_dir_recursive_absolute(dir)
	im.save_png(dir + name)
	print("saved ", name, " ", im.get_size())


## A picture followed by its mirror image, so it can repeat with no visible seam.
func _mirrored(src: Image) -> Image:
	var w := src.get_width()
	var out := Image.create(w * 2, src.get_height(), false, Image.FORMAT_RGBA8)
	out.blit_rect(src, Rect2i(0, 0, w, src.get_height()), Vector2i(0, 0))
	var flip := src.duplicate()
	flip.flip_x()
	out.blit_rect(flip, Rect2i(0, 0, w, src.get_height()), Vector2i(w, 0))
	return out


func _process(_delta: float) -> bool:
	var args := OS.get_cmdline_user_args()
	set_name = args[0]
	var top := int(args[1]) if args.size() > 1 else 40
	var bx := int(args[2]) if args.size() > 2 else 0
	_save(_mirrored(_load("skyline_raw.png")), "skyline.png")
	_save(_mirrored(_load("road_raw.png")), "road.png")
	var a := _load("shops_a_raw.png")
	var b := _load("shops_b_raw.png")
	var h := a.get_height() - top
	var out := Image.create(a.get_width() + b.get_width() - bx, h, false, Image.FORMAT_RGBA8)
	out.blit_rect(a, Rect2i(0, top, a.get_width(), h), Vector2i(0, 0))
	out.blit_rect(b, Rect2i(bx, top, b.get_width() - bx, h), Vector2i(a.get_width(), 0))
	_save(out, "shops.png")
	for f in ["a", "b", "c", "d", "e", "f"]:
		var p := _load("props/props_" + f + ".png")
		_save(p.get_region(p.get_used_rect()), "props_" + f + ".png")
	for f in ["lamp_fg", "cables_fg"]:
		if FileAccess.file_exists(ProjectSettings.globalize_path("res://tools/pixellab/%s/%s_raw.png" % [set_name, f])):
			var p := _load(f + "_raw.png")
			_save(p.get_region(p.get_used_rect()), f + ".png")
	quit()
	return false
