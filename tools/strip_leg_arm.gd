extends SceneTree
## Erases the forward arm left in a native mech's legs/ frames (anything above the feet band that
## Run after tools/prep_legs.gd: godot --headless --path . --quit-after 60 -s tools/strip_leg_arm.gd -- mech_inferno 9
## reaches further forward than the front foot), so a strike drawn over walking legs shows only one fist.
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var dir := "res://tools/pixellab/" + a[0] + "/legs/"
	var band := int(a[1])
	for i in range(1, 9):
		var p := ProjectSettings.globalize_path(dir + "frame_%03d.png" % i)
		var img := Image.load_from_file(p)
		img.convert(Image.FORMAT_RGBA8)
		var r := img.get_used_rect()
		var fx := 0
		for y in range(r.end.y - band, r.end.y):
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.5:
					fx = maxi(fx, x)
		for y in range(0, r.end.y - band):
			for x in range(fx - 2, img.get_width()):
				img.set_pixel(x, y, Color(0, 0, 0, 0))
		img.save_png(p)
		print(i, " front foot x ", fx)
	quit()
