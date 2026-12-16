extends SceneTree
## Colossus pose 6 (arm forward high) had a vertical gap between upper arm and forearm (x 146..147, y 44..83) and a dotted
## vertical line above it. Fills the gap from the pixel to its left and clears the strays. Run on the WORKING poses/frame_006.png.
## godot --headless --path . --quit-after 60 -s tools/fix_tear.gd
func _initialize() -> void:
	var f := ProjectSettings.globalize_path("res://tools/pixellab/mech_colossus/poses/frame_006.png")
	var im := Image.load_from_file(f); im.convert(Image.FORMAT_RGBA8)
	for y in range(0, 40):
		for x in range(144, 152):
			im.set_pixel(x, y, Color(0, 0, 0, 0))
	for y in range(40, 90):
		var l := im.get_pixel(145, y)
		var r := im.get_pixel(149, y)
		if l.a > 0.5 or r.a > 0.5:
			for x in range(146, 149):
				if im.get_pixel(x, y).a < 0.5:
					im.set_pixel(x, y, l if l.a > 0.5 else r)
	im.save_png(f)
	quit()
