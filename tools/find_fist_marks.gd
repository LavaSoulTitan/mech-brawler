extends SceneTree
## Finds the near fist of a natively drawn mech in every source frame by matching a fist picture cut from one
## frame, and writes tools/pixellab/<sheet>/marks.json (folder -> frame -> [x, y, angle]: the wrist cuff in source
## pixels and the way the forearm points) plus overlay pictures in tools/pixellab/<sheet>/marks_check/.
## The cuff is FIST_BACK pixels behind the fist's middle on the line from the shoulder joint.
## Run: godot --headless --path . --quit-after 600 -s tools/find_fist_marks.gd -- mech_colossus
var FIST := Rect2i(155, 118, 28, 28)       # the fist in idle frame 0 (source pixels)
var SHOULDER := Vector2(134, 84)           # the near shoulder joint in idle frame 0
var FIST_BACK := 14.0
## Frames the matcher gets wrong (the arm is hidden or turned): cuff set by eye on zoomed pictures [x, y, angle]
var OVERRIDE := {"poses/1": [134.0, 99.0, 1.2], "poses/3": [158.0, 62.0, 0.0], "poses/6": [169.5, 58.7, -0.72]}
var FOLDERS := {"idle": [0, 1, 2, 3], "walk": [1, 2, 3, 4, 5, 6, 7, 8], "jump": [3, 4], "hurt": [1, 2, 3], "poses": [0, 1, 2, 3, 4, 5, 6, 7, 8]}

func _initialize() -> void:
	var sheet := OS.get_cmdline_user_args()[0]
	var dir := ProjectSettings.globalize_path("res://tools/pixellab/" + sheet + "/")
	_config(dir)
	var ref := Image.load_from_file(dir + "idle/frame_000.png")
	ref.convert(Image.FORMAT_RGBA8)
	var tpl := ref.get_region(FIST)
	var marks := {}
	DirAccess.make_dir_recursive_absolute(dir + "marks_check")
	for folder in FOLDERS:
		marks[folder] = {}
		for n in FOLDERS[folder]:
			var img := Image.load_from_file(dir + "%s/frame_%03d.png" % [folder, n])
			img.convert(Image.FORMAT_RGBA8)
			var best := Vector2i.ZERO
			var best_s := 1e18
			for y in range(0, img.get_height() - FIST.size.y, 2):
				for x in range(0, img.get_width() - FIST.size.x, 2):
					var s := _sad(img, tpl, x, y, best_s)
					if s < best_s:
						best_s = s
						best = Vector2i(x, y)
			for y in range(best.y - 2, best.y + 3):
				for x in range(best.x - 2, best.x + 3):
					if x < 0 or y < 0 or x + FIST.size.x > img.get_width() or y + FIST.size.y > img.get_height():
						continue
					var s := _sad(img, tpl, x, y, best_s)
					if s < best_s:
						best_s = s
						best = Vector2i(x, y)
			var centre := Vector2(best) + Vector2(FIST.size) * 0.5
			var axis := (centre - SHOULDER).normalized()
			var cuff := centre - axis * FIST_BACK
			marks[folder][str(int(n))] = OVERRIDE.get("%s/%d" % [folder, int(n)], [snappedf(cuff.x, 0.1), snappedf(cuff.y, 0.1), snappedf(axis.angle(), 0.01)])
			cuff = Vector2(marks[folder][str(int(n))][0], marks[folder][str(int(n))][1])
			print("%s %d fist %s score %.0f cuff %s" % [folder, n, centre, best_s / (FIST.size.x * FIST.size.y), cuff])
			var o := img.duplicate()
			for dy in range(-2, 3):
				o.set_pixel(clampi(int(cuff.x), 2, 197), clampi(int(cuff.y) + dy, 0, 199), Color(1, 0, 1))
				o.set_pixel(clampi(int(cuff.x) + dy, 0, 199), clampi(int(cuff.y), 2, 197), Color(1, 0, 1))
			for r in range(-1, 2):
				o.set_pixel(clampi(best.x, 0, 199), clampi(best.y + r + 14, 0, 199), Color(0, 1, 0))
			o.save_png(dir + "marks_check/%s_%03d.png" % [folder, n])
	var f := FileAccess.open(dir + "marks.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(marks, "    "))
	f.close()
	quit()

## optional tools/pixellab/<sheet>/anchors.json: {"fist":[x,y,w,h], "shoulder":[x,y], "fist_back":n, "override":{"poses/1":[x,y,a]}, "folders":{...}} replaces the Colossus numbers
func _config(dir: String) -> void:
	if not FileAccess.file_exists(dir + "anchors.json"):
		return
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "anchors.json"))
	if c.has("fist"):
		FIST = Rect2i(int(c.fist[0]), int(c.fist[1]), int(c.fist[2]), int(c.fist[3]))
	if c.has("shoulder"):
		SHOULDER = Vector2(c.shoulder[0], c.shoulder[1])
	if c.has("fist_back"):
		FIST_BACK = float(c.fist_back)
	if c.has("override"):
		OVERRIDE = c.override
	if c.has("folders"):
		FOLDERS = c.folders

func _sad(img: Image, tpl: Image, ox: int, oy: int, limit: float) -> float:
	var total := 0.0
	for y in tpl.get_height():
		for x in tpl.get_width():
			var a := tpl.get_pixel(x, y)
			var b := img.get_pixel(ox + x, oy + y)
			total += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) + absf(a.a - b.a) * 2.0
		if total > limit:
			return total
	return total
