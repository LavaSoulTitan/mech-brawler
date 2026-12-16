extends SceneTree
## After strip_cannon.gd: also erases the leftover rear drum and block of the painted cannon (the parent wanted no remains
## of it). Uses mounts.json (find_mount.gd) for where the block sits in each frame. Region is measured on idle 0:
## columns 26..72 above y 46 (x < 49) / y 38 (x >= 49); the hull's outline is put back under the cut.
## godot --headless --path . --quit-after 300 -s tools/erase_mount.gd -- mech_colossus
const BASE := Vector2i(56, 26)
const OUTLINE := Color(0.04, 0.03, 0.03, 1.0)

func _initialize() -> void:
	var dir := ProjectSettings.globalize_path("res://tools/pixellab/" + OS.get_cmdline_user_args()[0] + "/")
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "mounts.json"))
	for folder in ["idle", "walk", "jump", "hurt", "poses"]:
		for f in DirAccess.open(dir + folder).get_files():
			if not f.ends_with(".png"):
				continue
			var n := str(int(f.get_basename().trim_prefix("frame_")))
			var at: Array = m.get(folder, {}).get(n, [56.0, 26.0])
			var sh := Vector2i(int(at[0]) - BASE.x, int(at[1]) - BASE.y)
			var img := Image.load_from_file(dir + folder + "/" + f)
			img.convert(Image.FORMAT_RGBA8)
			for x in range(26, 73):
				var cut := 46 if x < 49 else 38
				for y in range(4, cut):
					var px := x + sh.x
					var py := y + sh.y
					if px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height():
						img.set_pixel(px, py, Color(0, 0, 0, 0))
				var ox := x + sh.x
				var oy := cut + sh.y
				if ox >= 0 and oy >= 0 and ox < img.get_width() and img.get_pixel(ox, oy).a > 0.5:
					img.set_pixel(ox, oy - 1, OUTLINE)
			img.save_png(dir + folder + "/" + f)
	quit()
