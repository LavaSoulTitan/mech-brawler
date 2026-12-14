extends SceneTree
## Prepares tools/pixellab/mech_<id>/ (default mech_grunt) for tools/pack_pixellab.gd:
##  - every frame was made by restyling the approved Rustback frame (same pose) with PixelLab, so a few
##    orange leftovers (Rustback's joint caps) are recoloured to steel grey below the head;
##  - the "legs" folder (the walk without anything above the hips and without the hanging arm) is the new
##    walk frame cut with the alpha of Rustback's legs frame (grown by MASK_GROW pixels).
## Run: godot --headless --path . --quit-after 300 -s tools/prep_mech.gd -- mech_<id>
var DIR := "res://tools/pixellab/mech_grunt/"
var keep_orange := false     # "-- mech_x keep": the mech itself is orange / gold, so leave its colours alone
const RUST := "res://tools/pixellab/rustback/"
const MASK_GROW := 3

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():     # "-- mech_stormcaller [keep]": the folder under tools/pixellab/ (default mech_grunt)
		if a == "keep":
			keep_orange = true
			continue
		DIR = "res://tools/pixellab/" + a + "/"
	for folder in DirAccess.get_directories_at(DIR):
		for f in DirAccess.get_files_at(DIR + folder):
			if f.begins_with("frame_") and f.ends_with(".png"):
				var img := _load(DIR + folder + "/" + f)
				var n := 0 if keep_orange else _recolour(img)
				img.save_png(ProjectSettings.globalize_path(DIR + folder + "/" + f))
				if n > 0:
					print(folder, "/", f, ": ", n, " orange pixels recoloured")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR + "legs"))
	for i in 8:
		var walk := _load(DIR + "walk/frame_%03d.png" % i)
		var legs := _load(RUST + "legs/frame_%03d.png" % i)
		var out := Image.create(walk.get_width(), walk.get_height(), false, Image.FORMAT_RGBA8)
		var w := mini(walk.get_width(), legs.get_width())
		var h := mini(walk.get_height(), legs.get_height())
		for y in h:
			for x in w:
				if walk.get_pixel(x, y).a > 0.5 and _near(legs, x, y, w, h):
					out.set_pixel(x, y, walk.get_pixel(x, y))
		out.save_png(ProjectSettings.globalize_path(DIR + "legs/frame_%03d.png" % i))
	quit()

func _near(img: Image, x: int, y: int, w: int, h: int) -> bool:
	for dy in range(-MASK_GROW, MASK_GROW + 1):
		for dx in range(-MASK_GROW, MASK_GROW + 1):
			var nx := x + dx
			var ny := y + dy
			if nx >= 0 and ny >= 0 and nx < w and ny < h and img.get_pixel(nx, ny).a > 0.5:
				return true
	return false

func _load(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.convert(Image.FORMAT_RGBA8)
	return img

## Orange (hue 0.04 to 0.13, strong colour) below the head becomes steel grey of the same brightness.
func _recolour(img: Image) -> int:
	var r := img.get_used_rect()
	var head_bottom := r.position.y + int(r.size.y * 0.3)
	var n := 0
	for y in range(head_bottom, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.h > 0.04 and c.h < 0.13 and c.s > 0.55 and c.v > 0.35:
				var v := c.v * 0.85
				img.set_pixel(x, y, Color(v * 0.8, v * 0.85, v * 1.0, c.a))
				n += 1
	return n
