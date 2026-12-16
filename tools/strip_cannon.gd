extends SceneTree
## Colossus' concept had its twin cannon painted into the hull. The game draws the equipped gun itself, so this erases
## the barrels from every source frame (columns FROM_X..TO_X, everything above the hull's first orange pixel) and keeps
## the rear drum and block as the swivel mount the gun sits on. The hull's top outline is put back.
## Run once on the raw frames: godot --headless --path . --quit-after 300 -s tools/strip_cannon.gd -- mech_colossus
const FROM_X := 71
const TO_X := 163
const SCAN_FROM_Y := 32
const OUTLINE := Color(0.04, 0.03, 0.03, 1.0)
const FOLDERS := ["idle", "walk", "jump", "hurt", "poses"]
## the hurt takes lean back, so the cannon sits this many pixels further left there
const X_SHIFT := {"hurt": -18}

func _initialize() -> void:
	var dir := ProjectSettings.globalize_path("res://tools/pixellab/" + OS.get_cmdline_user_args()[0] + "/")
	for folder in FOLDERS:
		var d := DirAccess.open(dir + folder)
		for f in d.get_files():
			if not f.ends_with(".png"):
				continue
			var img := Image.load_from_file(dir + folder + "/" + f)
			img.convert(Image.FORMAT_RGBA8)
			var shift: int = X_SHIFT.get(folder, 0)
			for x in range(FROM_X + shift, mini(TO_X + shift, img.get_width() - 1) + 1):
				var y0 := -1
				for y in range(SCAN_FROM_Y, img.get_height()):
					var c := img.get_pixel(x, y)
					if c.a > 0.5 and c.r > c.g * 1.12 and c.g > c.b * 1.05 and c.r > 0.35:
						y0 = y
						break
				if y0 < 0:
					if x >= 150 + shift:     # past the hull: the barrel tip, nothing else lives up there
						for y in range(8, 39):
							img.set_pixel(x, y, Color(0, 0, 0, 0))
					continue
				for y in range(0, y0 - 1):
					img.set_pixel(x, y, Color(0, 0, 0, 0))
				if img.get_pixel(x, y0 - 1).a > 0.5 or y0 - 1 >= SCAN_FROM_Y:
					img.set_pixel(x, y0 - 1, OUTLINE)
			img.save_png(dir + folder + "/" + f)
	quit()
