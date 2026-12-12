extends SceneTree
## Packs mech frames made with PixelLab (from the designer's chosen concept) into a game sprite
## sheet with the layout in scripts/sprite_defs.gd. The raw PixelLab frames live in
## tools/pixellab/<sheet>/<anim>/frame_NNN.png (a .gdignore keeps Godot from importing them).
## Gun pictures in tools/pixellab/guns/ are copied to art/gun_<id>.png.
## For each animation it: picks the frames the game uses, removes the ground shadow PixelLab
## draws (the game draws its own), lines every animation up on the same anchor (the middle of
## the hull, the bottom of the feet), and copies the frames into the sheet.
##
## Run: godot --headless --path . --quit-after 300 -s tools/pack_pixellab.gd
## then: godot --headless --path . --import
## Pass "-- measure" to only print the size the frames need (to set w / h / ox in sprite_defs.gd).

const Defs = preload("res://scripts/sprite_defs.gd")
const SRC := "res://tools/pixellab/"
const OUT := "res://art/"

## sheet -> game animation -> [source folder, source frame numbers in order]
const PACKS := {
	"rustback": {
		"idle": ["idle", [0, 1, 2, 3]],
		"walk": ["walk", [0, 1, 2, 3, 4, 5, 6, 7]],
		"jump": ["jump", [1, 4]],
		"jab": ["jab", [1, 2, 3]],
		"jab2": ["jab2", [2, 3, 4]],
		"upper": ["upper", [2, 3, 4]],
		"hurt": ["hurt", [1, 2, 4]],
		"shoot": ["idle", [0]],
		"shoot_walk": ["walk", [0, 1, 2, 3, 4, 5, 6, 7]],
		"shoot_idle": ["idle", [0, 1, 2, 3]],
		"shoot_jump": ["jump", [1, 4]],
	},
}


## sheet -> anim -> {frame: [anim, frame]}: where the fist is hidden (behind the hull, or flung back in
## a hit), the melee socket borrows another frame's. Checked by eye on a picture of every frame.
const SOCKET_FROM := {
	"rustback": {},     # every frame's own fist (or the front of the hull where the fist hides) looked right
}


func _initialize() -> void:
	var measure := "measure" in OS.get_cmdline_user_args()
	for sheet in PACKS:
		_pack(sheet, measure)
	if not measure:
		_copy_guns()
	quit()


## Gun pictures (tools/pixellab/guns/<id>.png) go to art/gun_<id>.png as they are
## (player.GUN_ART says where each one turns and where its muzzle is).
func _copy_guns() -> void:
	for kind in [["guns/", "gun_"], ["melee/", "melee_"]]:     # melee: arm-socket weapons (player.MELEE_ART)
		var dir: String = SRC + kind[0]
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".png"):
				_load(dir + f).save_png(ProjectSettings.globalize_path(OUT + kind[1] + f))
				print("saved ", OUT + kind[1] + f)


func _load(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.convert(Image.FORMAT_RGBA8)
	return img


## The drawn ground shadow: soft blue-grey pixels near the bottom of the picture.
func _strip_shadow(img: Image) -> void:
	var bottom := -1
	for y in range(img.get_height() - 1, -1, -1):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				bottom = y
				break
		if bottom >= 0:
			break
	for y in range(maxi(0, bottom - 10), bottom + 1):
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0 and c.b - c.r >= 0.07 and c.b >= c.g + 0.03 and c.v > 0.2 and c.v < 0.6:
				img.set_pixel(x, y, Color(0, 0, 0, 0))


## [middle of the hull (x), bottom of the feet (y)] of a frame.
func _anchor(img: Image) -> Vector2i:
	var r := img.get_used_rect()
	var top := r.position.y
	var hull_rows := int(r.size.y * 0.3)
	var sum := 0
	var n := 0
	for y in range(top, top + hull_rows):
		for x in range(r.position.x, r.end.x):
			if img.get_pixel(x, y).a > 0.5:
				sum += x
				n += 1
	return Vector2i(sum / maxi(n, 1), r.end.y - 1)


func _pack(sheet: String, measure: bool) -> void:
	var d: Dictionary = Defs.SHEETS[sheet]
	var pack: Dictionary = PACKS[sheet]
	# every frame, shadow removed, with its offset so the animation's anchor sits at (0, 0)
	var frames := {}
	var union := Rect2i()
	var first := true
	for anim in pack:
		var folder: String = pack[anim][0]
		var ref := _load(SRC + sheet + "/" + folder + "/frame_000.png")
		_strip_shadow(ref)
		var anchor := _anchor(ref)
		var list := []
		for i in pack[anim][1]:
			var img := _load(SRC + sheet + "/" + folder + "/frame_%03d.png" % i)
			_strip_shadow(img)
			var a2 := anchor
			if anim.ends_with("jump"):
				# the game lifts the mech itself while it jumps: stand each jump frame on its own feet
				a2 = Vector2i(anchor.x, _anchor(img).y)
			var used := img.get_used_rect()
			var rect := Rect2i(used.position - a2, used.size)
			union = rect if first else union.merge(rect)
			first = false
			list.append([img, a2])
			print("  %s %d: %d x %d" % [anim, i, used.size.x, used.size.y])
		frames[anim] = list
	print("%s needs %d x %d px, feet at x %d (the frame: w %d h %d ox %d)" % [sheet,
		union.size.x, union.size.y, -union.position.x, d.w, d.h, d.ox])
	if measure:
		return
	var size := Defs.sheet_size(sheet)
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var feet := Vector2i(int(d.ox), int(d.h) - 1)
	for a in d.anims:
		var anim: String = a[0]
		var list: Array = frames[anim]
		if list.size() != int(a[1]):
			push_error("%s %s: %d frames packed, sprite_defs wants %d" % [sheet, anim, list.size(), a[1]])
		for i in list.size():
			var img: Image = list[i][0]
			var anchor: Vector2i = list[i][1]
			var at := Defs.frame_pos(sheet, Defs.frame_index(sheet, anim, i))
			var used := img.get_used_rect()
			var dst := at + feet + used.position - anchor
			# keep inside the frame (clip anything past its edges)
			var src := used
			var lo := at - dst
			if lo.x > 0:
				src.position.x += lo.x; src.size.x -= lo.x; dst.x += lo.x
			if lo.y > 0:
				src.position.y += lo.y; src.size.y -= lo.y; dst.y += lo.y
			src.size.x = mini(src.size.x, at.x + int(d.w) - dst.x)
			src.size.y = mini(src.size.y, at.y + int(d.h) - dst.y)
			if src.size.x > 0 and src.size.y > 0:
				out.blend_rect(img, src, dst)
	out.save_png(ProjectSettings.globalize_path(OUT + sheet + ".png"))
	print("saved ", OUT + sheet + ".png ", size)
	_save_sockets(sheet, out)


## Where the fist is in every frame (the socket a melee weapon fits onto, see player.MELEE_ART):
## the front-most pixel of the arm band, pointing the way the forearm points. Saved as
## art/<sheet>_sockets.json: anim -> [[x, y, angle], ...] in game units from the feet
## (x forward, y down = negative is up), angle in radians (0 = straight ahead).
func _save_sockets(sheet: String, out: Image) -> void:
	var d: Dictionary = Defs.SHEETS[sheet]
	var foot_y := int(d.h) - 1
	var y0 := foot_y - 100      # the arm band: well above the legs (knees reach ~55), below the top of the hull
	var y1 := foot_y - 60
	var data := {}
	for a in d.anims:
		var list := []
		for i in int(a[1]):
			var at := Defs.frame_pos(sheet, Defs.frame_index(sheet, a[0], i))
			var tip := Vector2(-1, -1)
			for x in range(int(d.w) - 1, -1, -1):
				for y in range(y0, y1 + 1):
					if out.get_pixel(at.x + x, at.y + y).a > 0.5:
						tip = Vector2(x, y)
						break
				if tip.x >= 0:
					break
			# the middle of the fist's front edge, and the forearm behind it
			var ys := 0.0
			var n := 0
			for y in range(int(tip.y) - 10, int(tip.y) + 11):
				if y >= 0 and y < int(d.h) and out.get_pixel(at.x + int(tip.x) - 2, at.y + y).a > 0.5:
					ys += y
					n += 1
			tip.y = ys / maxi(n, 1)
			var back := Vector2.ZERO
			n = 0
			for x in range(int(tip.x) - 18, int(tip.x) - 7):
				for y in range(int(tip.y) - 9, int(tip.y) + 10):
					if x >= 0 and y >= 0 and y < int(d.h) and out.get_pixel(at.x + x, at.y + y).a > 0.5:
						back += Vector2(x, y)
						n += 1
			var dir := Vector2(1, 0)
			if n > 0:
				dir = (tip - back / n).normalized()
			var sock := tip - dir * 4.0
			list.append([(sock.x - float(d.ox)) * 2.0, (sock.y - foot_y) * 2.0, snappedf(dir.angle(), 0.01)])
		data[a[0]] = list
	# frames where the fist hides behind the hull: borrow another frame's socket (SOCKET_FROM)
	var fixes: Dictionary = SOCKET_FROM.get(sheet, {})
	for anim in data:
		var base: String = "idle" if anim == "shoot" else anim.trim_prefix("shoot_")
		for i in fixes.get(base, {}):
			if i < data[anim].size():
				var from: Array = fixes[base][i]
				data[anim][i] = data[from[0]][from[1]]
	var f := FileAccess.open(ProjectSettings.globalize_path(OUT + sheet + "_sockets.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t"))
	print("saved ", OUT + sheet + "_sockets.json")
