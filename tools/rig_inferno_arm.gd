extends SceneTree
## Inferno's arm is a jointed cut-out, not drawn by PixelLab (which kept drawing a different arm in every frame):
## one armless body (rig/body.png, idle frame 0 with the arm painted out) and one arm (rig/fore.png, cut from idle
## frame 0: elbow ball, forearm, cuff, fist). The upper arm is the forearm's plain tube, stretched. The shoulder is the
## spiral pod on the shell (SH); each frame turns the upper arm and the forearm to the angles in POSES (radians in the
## picture, 0 = forward, positive = down). Rules (parent, 2026-12-16): the elbow never sits on a leg and the forearm
## never folds back over the upper arm, or the arm stops reading as connected.
## Writes idle/ walk/ jump/ hurt/ poses/ frames and marks.json (the cuff, exact, from the rig). Then run
## tools/pack_pixellab.gd -- only=mech_inferno.
## Run: godot --headless --path . --quit-after 300 -s tools/rig_inferno_arm.gd
const DIR := "res://tools/pixellab/mech_inferno/"
const SH := Vector2(74, 85)       # the shoulder pod's centre in rig/body.png
const P := Vector2(89.5, 103.5)   # the elbow ball's centre in rig/fore.png
const A0 := 0.34                  # the forearm's own direction in rig/fore.png
const UP_LEN := 30.0
const FORE_EXT := 8.0
const T_CUT := 15.0               # a spot on the plain tube: stretched from here
const T_CUFF := 27.7              # elbow to the cuff mark along the forearm, before FORE_EXT
const POSE_SIZE := Vector2i(216, 180)
## strike poses 1-8 (tools/pack_pixellab.gd PACKS): [upper arm, forearm]
const STRIKES := [[0.95, 0.2], [0.6, -0.85], [0.75, -0.35], [0.35, 0.0], [0.7, 0.4], [-0.1, -1.2], [0.2, -0.25], [0.8, 0.6], [-0.2, -1.35]]
const IDLE := [[0.95, 0.2], [0.93, 0.15], [0.92, 0.12], [0.94, 0.18]]
const JUMP := {1: [0.5, -0.4], 3: [0.85, 0.35]}
const HURT := {1: [0.4, -0.9, -1], 2: [0.2, -1.1, -3], 3: [0.6, -0.5, -2]}

var body: Image
var fore: Image
var marks := {}


func _load(p: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(DIR + p))
	img.convert(Image.FORMAT_RGBA8)
	return img


func _save(img: Image, p: String) -> void:
	img.save_png(ProjectSettings.globalize_path(DIR + p))


func _stamp(dst: Image, at: Vector2, ang: float, tmin: float, tmax: float, ext: float) -> void:
	var done := {}
	var axis := Vector2.from_angle(A0)
	var perp := axis.orthogonal()
	var dax := Vector2.from_angle(ang)
	var dpe := dax.orthogonal()
	for y in dst.get_height():
		for x in dst.get_width():
			var v := Vector2(x + 0.5, y + 0.5) - at
			var t := v.dot(dax)
			var s := v.dot(dpe)
			if t < tmin or t > tmax or absf(s) > 16.0:
				continue
			var ts := t
			if t > T_CUT + ext:
				ts = t - ext
			elif t > T_CUT:
				ts = T_CUT
			var q := P + axis * ts + perp * s
			var qi := Vector2i(floori(q.x), floori(q.y))
			if qi.x < 0 or qi.y < 0 or qi.x >= fore.get_width() or qi.y >= fore.get_height():
				continue
			var c := fore.get_pixelv(qi)
			if c.a > 0.5:
				dst.set_pixel(x, y, c)
				done[Vector2i(x, y)] = true
	for p in done:
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q2: Vector2i = p + o
			if not done.has(q2) and q2.x >= 0 and q2.y >= 0 and q2.x < dst.get_width() and q2.y < dst.get_height():
				dst.set_pixelv(q2, Color(0.04, 0.03, 0.03))
		if not done.has(p + Vector2i(0, -1)):      # a light top edge, so the arm reads over dark armour
			dst.set_pixelv(p, dst.get_pixelv(p).lerp(Color(0.62, 0.5, 0.36), 0.45))


## `base` (an armless body) on a canvas of `size`, moved by `off`, with the arm on: saves it and its cuff mark.
func _pose(base: Image, size: Vector2i, off: Vector2i, sh: Vector2, ua: float, fa: float, folder: String, i: int) -> void:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.blend_rect(base, Rect2i(Vector2i.ZERO, base.get_size()), off)
	var s := sh + Vector2(off)
	_stamp(img, s, ua, 6.0, UP_LEN - 4.0, 40.0)
	for y in range(-9, 10):                        # the pod stays on top of the upper arm's root
		for x in range(-10, 11):
			if Vector2(x, y).length() <= 9.5:
				var pp := Vector2i(int(sh.x) + x, int(sh.y) + y)
				img.set_pixelv(pp + off, base.get_pixelv(pp))
	var elbow := s + Vector2.from_angle(ua) * UP_LEN
	_stamp(img, elbow, fa, -12.0, 99.0, FORE_EXT)
	_save(img, "%s/frame_%03d.png" % [folder, i])
	var cuff := elbow + Vector2.from_angle(fa) * (T_CUFF + FORE_EXT)
	if not marks.has(folder):
		marks[folder] = {}
	marks[folder][str(i)] = [snappedf(cuff.x, 0.1), snappedf(cuff.y, 0.1), snappedf(fa, 0.01)]


## How far `img` is moved from `ref` (img(p + o) looks like ref(p)), judged inside `box` of ref.
func _match(img: Image, ref: Image, box: Rect2i, reach: int) -> Vector2i:
	var best := Vector2i.ZERO
	var best_d := INF
	for oy in range(-reach, reach + 1):
		for ox in range(-reach, reach + 1):
			var d := 0.0
			for y in range(box.position.y, box.end.y, 2):
				for x in range(box.position.x, box.end.x, 2):
					var q := Vector2i(x + ox, y + oy)
					if q.x < 0 or q.y < 0 or q.x >= img.get_width() or q.y >= img.get_height():
						d += 1.0
						continue
					var a := ref.get_pixel(x, y)
					var b := img.get_pixelv(q)
					d += absf(a.a - b.a) + (absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)) * a.a * b.a
			if d < best_d:
				best_d = d
				best = Vector2i(ox, oy)
	return best


func _initialize() -> void:
	body = _load("rig/body.png")
	fore = _load("rig/fore.png")
	var hole := _load("rig/hole.png")
	var bsize := body.get_size()
	# idle: frames 1-3 keep PixelLab's breathing and flames; the arm's patch comes from the armless body
	for k in 4:
		var base := body
		var o := Vector2i.ZERO
		if k > 0:
			var src := _load("rig/src/idle_%d.png" % k)
			o = _match(src, body, Rect2i(40, 30, 100, 50), 5)
			base = Image.create(bsize.x, bsize.y, false, Image.FORMAT_RGBA8)
			for y in bsize.y:
				for x in bsize.x:
					var near := false
					for d in [Vector2i(0, 0), Vector2i(5, 0), Vector2i(-5, 0), Vector2i(0, 5), Vector2i(0, -5), Vector2i(4, 4), Vector2i(-4, 4), Vector2i(4, -4), Vector2i(-4, -4)]:
						var h: Vector2i = Vector2i(x, y) + d
						if h.x >= 0 and h.y >= 0 and h.x < bsize.x and h.y < bsize.y and hole.get_pixelv(h).r > 0.5:
							near = true
							break
					var q := Vector2i(x, y) + o
					if near or q.x < 0 or q.y < 0 or q.x >= src.get_width() or q.y >= src.get_height():
						base.set_pixel(x, y, body.get_pixel(x, y))
					else:
						base.set_pixel(x, y, src.get_pixelv(q))
			print("idle %d moved %s" % [k, o])
		_pose(base, bsize, o, SH, IDLE[k][0], IDLE[k][1], "idle", k)
	# walk: the armless standing body on the walking legs (legs/, already cut at the waist), riding the walk's bob
	for i in range(1, 9):
		var src := _load("rig/src/walk_%d.png" % i)
		var legs := _load("legs/frame_%03d.png" % i)
		var o := _match(src, body, Rect2i(40, 30, 100, 45), 12)
		var cut := legs.get_used_rect().position.y
		var base := Image.create(legs.get_width(), legs.get_height(), false, Image.FORMAT_RGBA8)
		for y in legs.get_height():
			for x in legs.get_width():
				if y >= cut:
					base.set_pixel(x, y, legs.get_pixel(x, y))
				else:
					var q := Vector2i(x, y) - o
					if q.x >= 0 and q.y >= 0 and q.x < bsize.x and q.y < bsize.y:
						base.set_pixel(x, y, body.get_pixelv(q))
		var sw := sin(float(i - 1) / 8.0 * TAU)
		print("walk %d moved %s cut %d" % [i, o, cut])
		_pose(base, base.get_size(), Vector2i.ZERO, SH + Vector2(o), 0.93 + 0.05 * sw, 0.2 - 0.12 * sw, "walk", i)
	for i in [0, 2, 4]:
		_pose(body, bsize, Vector2i.ZERO, SH, IDLE[0][0], IDLE[0][1], "jump", i)
	for i in JUMP:
		_pose(body, bsize, Vector2i.ZERO, SH, JUMP[i][0], JUMP[i][1], "jump", i)
	for i in [0, 4]:
		_pose(body, bsize, Vector2i.ZERO, SH, IDLE[0][0], IDLE[0][1], "hurt", i)
	for i in HURT:
		_pose(body, bsize, Vector2i(int(HURT[i][2]), 0), SH, HURT[i][0], HURT[i][1], "hurt", i)
	for i in STRIKES.size():
		_pose(body, POSE_SIZE, Vector2i.ZERO, SH, STRIKES[i][0], STRIKES[i][1], "poses", i)
	var f := FileAccess.open(ProjectSettings.globalize_path(DIR + "marks.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(marks, "  "))
	f.close()
	quit()
