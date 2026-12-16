extends SceneTree
## Builds tools/pixellab/<mech>/legs/ from its walk frames for a mech drawn natively (not restyled from Rustback):
## everything more than ROWS pixels above the lowest foot pixel is erased, so only the legs are left (the game
## draws a strike's upper body over them while the mech walks, see sprite_defs "waist").
## Run: godot --headless --path . --quit-after 300 -s tools/prep_legs.gd -- mech_rifttitan 100
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := "res://tools/pixellab/" + args[0] + "/"
	var rows := int(args[1])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir + "legs"))
	for i in range(1, 9):
		var img := Image.load_from_file(ProjectSettings.globalize_path(dir + "walk/frame_%03d.png" % i))
		img.convert(Image.FORMAT_RGBA8)
		var r := img.get_used_rect()
		var cut := r.end.y - rows
		for y in mini(cut, img.get_height()):
			for x in img.get_width():
				img.set_pixel(x, y, Color(0, 0, 0, 0))
		img.save_png(ProjectSettings.globalize_path(dir + "legs/frame_%03d.png" % i))
	quit()
