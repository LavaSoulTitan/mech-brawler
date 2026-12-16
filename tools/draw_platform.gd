extends SceneTree
## Colossus' weapon platform (the parent, 2026-12-16: redraw the old gun magazine as the mount that lifts the cannon above
## Colossus, like Rift Titan). Draws a clean armoured turntable on a pillar onto every working frame at the mount spot
## measured by find_mount.gd (mounts.json), AFTER strip_cannon + erase_mount (which clear the painted one).
## Coordinates are relative to idle 0's mount point (56, 26).
## godot --headless --path . --quit-after 300 -s tools/draw_platform.gd -- mech_colossus
var BASE := Vector2i(56, 26)
var LEG := true
var RUST := Color8(138, 74, 34)
var OUT := Color8(12, 10, 10)
var STEEL_D := Color8(36, 38, 44)
var STEEL_M := Color8(66, 70, 78)
var STEEL_L := Color8(108, 112, 122)
var ORANGE := Color8(178, 106, 42)
var ORANGE_D := Color8(120, 68, 30)
var ORANGE_L := Color8(226, 152, 72)

func _box(im: Image, sh: Vector2i, x0: int, y0: int, x1: int, y1: int, fill: Color, lit: Color, shade: Color) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var c := fill
			if y == y0 + 1:
				c = lit
			elif y == y1 - 1:
				c = shade
			if x == x0 or x == x1 or y == y0 or y == y1:
				c = OUT
			_put(im, sh, x, y, c)

func _put(im: Image, sh: Vector2i, x: int, y: int, c: Color) -> void:
	var px := x + sh.x
	var py := y + sh.y
	if px >= 0 and py >= 0 and px < im.get_width() and py < im.get_height():
		im.set_pixel(px, py, c)

func _platform(im: Image, sh: Vector2i) -> void:
	if LEG:
		_box(im, sh, 36, 40, 47, 49, STEEL_D, STEEL_M, OUT)        # leg down to the low shoulder
	_box(im, sh, 33, 30, 68, 42, ORANGE, ORANGE_L, ORANGE_D)    # armoured base plate
	_box(im, sh, 43, 20, 61, 30, STEEL_D, STEEL_M, STEEL_D)     # pillar
	for y in range(22, 29):
		_put(im, sh, 52, y, OUT)                                # panel seam
	_box(im, sh, 36, 13, 66, 20, STEEL_M, STEEL_L, STEEL_D)     # turntable the gun sits on
	for x in [40, 47, 54, 61]:
		_put(im, sh, x, 16, ORANGE_L)                           # rivets
	for x in [38, 64]:
		_put(im, sh, x, 34, STEEL_L)
	_grime(im, sh)

func _initialize() -> void:
	var dir := ProjectSettings.globalize_path("res://tools/pixellab/" + OS.get_cmdline_user_args()[0] + "/")
	_config(dir)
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
			_platform(img, sh)
			img.save_png(dir + folder + "/" + f)
	quit()

## Grime and wear so the code-drawn platform sits with the painted PixelLab art: speckled shading, dark dirt in the lower
## half and in vertical drip streaks, rust on the orange, chipped light edges and a few scratches. Hash noise in platform
## coordinates, so every frame gets the same marks.
func _h(x: int, y: int, k: int) -> int:
	return int(((x * 73856093) ^ (y * 19349663) ^ (k * 83492791)) & 0xffff) % 100

func _is_fill(c: Color) -> bool:
	for p in [STEEL_D, STEEL_M, STEEL_L, ORANGE, ORANGE_D, ORANGE_L]:
		if c.is_equal_approx(p):
			return true
	return false

## optional anchors.json "platform": {"base":[x,y] where the Colossus mount point (56,26) lands, "leg":false, "palette":"ice"}
func _config(dir: String) -> void:
	if not FileAccess.file_exists(dir + "anchors.json"):
		return
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "anchors.json"))
	var p: Dictionary = c.get("platform", {})
	if p.has("base"):
		BASE = Vector2i(int(p.base[0]), int(p.base[1]))
	LEG = p.get("leg", true)
	if p.get("palette", "") == "ice":
		OUT = Color8(10, 18, 38)
		STEEL_D = Color8(44, 62, 94)
		STEEL_M = Color8(88, 114, 150)
		STEEL_L = Color8(176, 206, 230)
		ORANGE = Color8(196, 224, 242)
		ORANGE_D = Color8(110, 150, 190)
		ORANGE_L = Color8(244, 252, 255)
		RUST = Color8(120, 160, 200)

func _grime(im: Image, sh: Vector2i) -> void:
	for y in range(13, 50):
		for x in range(33, 69):
			var px := x + sh.x
			var py := y + sh.y
			if px < 0 or py < 0 or px >= im.get_width() or py >= im.get_height():
				continue
			var c := im.get_pixel(px, py)
			if c.a < 0.5 or not _is_fill(c):
				continue
			var orange := c.r > c.b * 1.5
			var r := _h(x, y, 1)
			var streak := _h(x, 0, 2) < 16 and y > 22
			if r < 20:
				c = c.darkened(0.22)
			elif r < 27:
				c = c.lightened(0.14)
			elif r < 31 and orange:
				c = RUST                        # rust
			if streak and _h(x, y, 3) < 70:
				c = c.darkened(0.25)
			if y >= 34 and _h(x, y, 4) < 22:
				c = c.darkened(0.3)                            # dirt gathers low down
			if _h(x, y, 5) < 3:
				c = STEEL_L.lightened(0.1)                     # scratch / chip
			im.set_pixel(px, py, c)
