extends SceneTree
## Measures where the shoulder cannon's swivel mount is in every source frame of a natively drawn mech (Colossus: the
## drum and block that carried the painted cannon). Cuts MOUNT_BOX out of idle frame 0, finds it again in each frame
## (sum of colour differences) and writes tools/pixellab/<sheet>/mounts.json: folder -> frame -> [x, y] (source
## pixels). Overlays go to tools/pixellab/<sheet>/mounts_check/.
## Run: godot --headless --path . --quit-after 600 -s tools/find_mount.gd -- mech_colossus
var MOUNT_BOX := Rect2i(27, 8, 44, 40)       # the block in idle frame 0
var MOUNT_AT := Vector2(56.0, 26.0)          # the cannon base, in idle frame 0 pixels
var FOLDERS := {"idle": [0, 1, 2, 3], "walk": [1, 2, 3, 4, 5, 6, 7, 8], "jump": [3, 4], "hurt": [1, 2, 3], "poses": [0, 1, 2, 3, 4, 5, 6, 7, 8]}

func _initialize() -> void:
	var sheet := OS.get_cmdline_user_args()[0]
	var dir := ProjectSettings.globalize_path("res://tools/pixellab/" + sheet + "/")
	_config(dir)
	var ref := Image.load_from_file(dir + "idle/frame_000.png")
	ref.convert(Image.FORMAT_RGBA8)
	var tpl := ref.get_region(MOUNT_BOX)
	DirAccess.make_dir_recursive_absolute(dir + "mounts_check")
	var out := {}
	for folder in FOLDERS:
		out[folder] = {}
		for n in FOLDERS[folder]:
			var img := Image.load_from_file(dir + "%s/frame_%03d.png" % [folder, n])
			img.convert(Image.FORMAT_RGBA8)
			var best := MOUNT_BOX.position
			var best_s := 1e18
			for y in range(maxi(0, MOUNT_BOX.position.y - 14), MOUNT_BOX.position.y + 20):
				for x in range(MOUNT_BOX.position.x - 20, MOUNT_BOX.position.x + 30):
					var s := _sad(img, tpl, x, y, best_s)
					if s < best_s:
						best_s = s
						best = Vector2i(x, y)
			var at := Vector2(best - MOUNT_BOX.position) + MOUNT_AT
			out[folder][str(int(n))] = [snappedf(at.x, 0.1), snappedf(at.y, 0.1)]
			var o := img.duplicate()
			for d in range(-3, 4):
				o.set_pixel(clampi(int(at.x) + d, 0, 199), clampi(int(at.y), 0, 199), Color(1, 0, 1))
				o.set_pixel(clampi(int(at.x), 0, 199), clampi(int(at.y) + d, 0, 199), Color(1, 0, 1))
			o.save_png(dir + "mounts_check/%s_%03d.png" % [folder, n])
			print("%s %d shift %s" % [folder, n, best - MOUNT_BOX.position])
	var f := FileAccess.open(dir + "mounts.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "    "))
	f.close()
	quit()

## optional tools/pixellab/<sheet>/anchors.json: {"mount_box":[x,y,w,h], "mount_at":[x,y], "folders":{...}} replaces the Colossus numbers
func _config(dir: String) -> void:
	if not FileAccess.file_exists(dir + "anchors.json"):
		return
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "anchors.json"))
	if c.has("mount_box"):
		MOUNT_BOX = Rect2i(int(c.mount_box[0]), int(c.mount_box[1]), int(c.mount_box[2]), int(c.mount_box[3]))
	if c.has("mount_at"):
		MOUNT_AT = Vector2(c.mount_at[0], c.mount_at[1])
	if c.has("folders"):
		FOLDERS = c.folders

func _sad(img: Image, tpl: Image, ox: int, oy: int, limit: float) -> float:
	if ox < 0 or oy < 0 or ox + tpl.get_width() > img.get_width() or oy + tpl.get_height() > img.get_height():
		return 1e18
	var total := 0.0
	for y in tpl.get_height():
		for x in tpl.get_width():
			var a := tpl.get_pixel(x, y)
			var b := img.get_pixel(ox + x, oy + y)
			total += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) + absf(a.a - b.a) * 2.0
		if total > limit:
			return total
	return total
