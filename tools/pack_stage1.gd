extends SceneTree
## Packs the raw PixelLab pictures in tools/pixellab/stage1/ into art/stage1/ for stage 1
## (NEON STREET): a mirrored skyline, a strip of shop fronts and a mirrored road tile.
## Run: godot --headless --path . --quit-after 120 -s tools/pack_stage1.gd

const RAW := "res://tools/pixellab/stage1/"
const OUT := "res://art/stage1/"


func _load(name: String) -> Image:
	var im := Image.load_from_file(ProjectSettings.globalize_path(RAW + name))
	im.convert(Image.FORMAT_RGBA8)
	return im


func _save(im: Image, name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	im.save_png(ProjectSettings.globalize_path(OUT + name))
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
	_save(_mirrored(_load("skyline_raw.png")), "skyline.png")
	_save(_mirrored(_load("road_raw.png")), "road.png")
	# shop fronts: the top 40 rows (cut-off upper floors) are dropped, a roof is drawn in code
	var a := _load("shops_a_raw.png")
	var b := _load("shops_b_raw.png")
	var top := 40
	var h := a.get_height() - top
	var bx := 130   # b starts at the pawn shop (the diner is cut off at its left edge)
	var out := Image.create(a.get_width() + b.get_width() - bx, h, false, Image.FORMAT_RGBA8)
	out.blit_rect(a, Rect2i(0, top, a.get_width(), h), Vector2i(0, 0))
	out.blit_rect(b, Rect2i(bx, top, b.get_width() - bx, h), Vector2i(a.get_width(), 0))
	_save(out, "shops.png")
	for f in ["dumpster", "boxes", "bin", "cabinet", "barrier", "busstop"]:
		var p := _load("props/" + f + ".png")
		var used := p.get_used_rect()
		_save(p.get_region(used), "prop_" + f + ".png")
	for f in ["lamp_fg", "cables_fg"]:
		var p := _load(f + "_raw.png")
		_save(p.get_region(p.get_used_rect()), f + ".png")
	quit()
	return false
