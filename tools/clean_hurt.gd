extends SceneTree
## Hurt frames: the leaning-back cannon magazine left slivers at the top left (x < 20). Clears them (the hull starts at
## x 14, y 45 there). Run on the working hurt/ frames after erase_mount.
func _initialize() -> void:
	var d := ProjectSettings.globalize_path("res://tools/pixellab/mech_colossus/hurt/")
	for f in DirAccess.open(d).get_files():
		if not f.ends_with(".png"):
			continue
		var im := Image.load_from_file(d + f); im.convert(Image.FORMAT_RGBA8)
		for y in range(0, 52):
			for x in range(0, 20):
				if x < 14 or y < 45:
					im.set_pixel(x, y, Color(0, 0, 0, 0))
		im.save_png(d + f)
	quit()
