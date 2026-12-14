extends SceneTree
## The sprite painter: paints the pixel-art sprite sheets for the mech and the
## robots into art/, one pixel at a time. Run it (from the project folder) with:
##   godot --headless --path . -s tools/make_sprites.gd
## then let Godot import the new PNGs (open the editor, or run with --import).
##
## Characters are built cut-out style from shaded blocks (light from the top
## left), then every frame gets a dark outline. Poses are just numbers (how far
## a leg swings, how far a fist reaches), so new frames are easy to add.

const Defs = preload("res://scripts/sprite_defs.gd")
const OUT := "res://art/"
const OUTLINE := Color("140f1c")

# Colour ramps: [darkest, dark, base, light, highlight]
const RUST := [Color("4a2010"), Color("8a4220"), Color("c0642b"), Color("e88d4e"), Color("ffc08a")]
const RUST_DARK := [Color("3a180c"), Color("5e2c14"), Color("8a4220"), Color("b05e30"), Color("d8884f")]
const STEEL := [Color("1c1e26"), Color("2e323c"), Color("4a505c"), Color("6e7682"), Color("a0a8b4")]
const STEEL_DARK := [Color("121319"), Color("1e2028"), Color("2e323c"), Color("454a54"), Color("6a707c")]
const GOLD := [Color("6a440c"), Color("a8741a"), Color("f0b33f"), Color("ffd46e"), Color("fff0b8")]
const VISOR := [Color("0f4a5c"), Color("1f8fb0"), Color("5be3ff"), Color("b8f4ff"), Color("ffffff")]

const GREEN := [Color("1f3010"), Color("3c5a1e"), Color("6f8f3a"), Color("98b850"), Color("c8e07a")]
const LIME := [Color("4a5418"), Color("8a9a2a"), Color("d9e36b"), Color("eef09a"), Color("ffffd0")]
const BLUE := [Color("141c3a"), Color("2a3e72"), Color("4a6fa8"), Color("6f98d0"), Color("a8c8f0")]
const ICE := [Color("2a4a6a"), Color("5a8ab8"), Color("9fd0ff"), Color("cfe8ff"), Color("ffffff")]
const PURPLE := [Color("2a1030"), Color("54245c"), Color("8a4a8f"), Color("b070b4"), Color("d8a0d8")]
const PINK := [Color("6a2a5a"), Color("b0508e"), Color("ff9de2"), Color("ffc4ee"), Color("ffffff")]
const RED := [Color("4a0a0a"), Color("8a1a1a"), Color("ff3b3b"), Color("ff8a7a"), Color("ffe0d0")]

var img: Image
var ox := 0
var oy := 0
var sc := 1.0      # drawing scale (the Bruiser is drawn bigger)
var post := {}     # Vector2i -> Color: painted after shading and outline (fire stays bright)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for id in LOOKS:
		_sheet(LOOKS[id].sheet, _mech_frame.bind(LOOKS[id]))
	for id in BOSS_LOOKS:
		var look: Array = BOSS_LOOKS[id]
		_sheet(id, _boss_frame.bind(look[0], look[1], look[2] if look.size() > 2 else ""))
	_sheet("scrapper", _scrapper_frame)
	_sheet("gunner", _gunner_frame)
	_sheet("bruiser", _bruiser_frame)
	_sheet("hopper", _hopper_frame)
	_sheet("sniper", _sniper_frame)
	_sheet("mortar", _mortar_frame)
	_sheet("mech_inferno", _inferno_frame)
	_sheet("mech_rifttitan", _rift_frame)
	_sheet("chest", _chest_frame)
	_sheet("mech_dreadferno", _dread_frame)
	_sheet("mech_shivertail", _ally_frame.bind("shivertail"))
	_sheet("mech_voltwing", _ally_frame.bind("voltwing"))
	_sheet("mech_dreadblaze", _blaze_frame)
	print("Sprites painted into ", OUT)
	quit()


# ---------------------------------------------------------------- sheet building

## Paint every frame of a sheet with painter(anim, i, count) and save one PNG strip.
func _sheet(name: String, painter: Callable) -> void:
	var d: Dictionary = Defs.SHEETS[name]
	if d.get("pixellab", false):
		print("  ", name, ": made with PixelLab, run tools/pack_pixellab.gd")
		return
	var total := Defs.total_frames(name)
	var size := Defs.sheet_size(name)
	var strip := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var n := 0
	for a in d.anims:
		for i in a[1]:
			# "paint": painted on a smaller canvas [w, h, ox], then blown up to the frame size
			var base: Array = d.get("paint", [d.w, d.h, d.ox])
			img = Image.create(base[0], base[1], false, Image.FORMAT_RGBA8)
			ox = base[2]
			oy = base[1] - 1
			sc = 1.0
			painter.call(a[0], i, a[1])
			if d.has("paint"):
				_blow_up(d.w, d.h, base)
			if name != "chest":
				_form_shade()
				_relight()
			_outline()
			for k in post:      # unshaded, unoutlined pixels on top (Dreadferno's fire)
				if k.x >= 0 and k.y >= 0 and k.x < d.w and k.y < d.h:
					img.set_pixelv(k, post[k])
			post.clear()
			strip.blit_rect(img, Rect2i(0, 0, d.w, d.h), Defs.frame_pos(name, n))
			n += 1
	strip.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("  ", name, ": ", total, " frames")


## Blow the painted frame (and its fire pixels) up to w x h, nearest-pixel, before the
## shading and outline, so the bigger frame still gets crisp one-pixel edges.
func _blow_up(w: int, h: int, base: Array) -> void:
	img.resize(w, h, Image.INTERPOLATE_NEAREST)
	var fx: float = float(w) / base[0]
	var fy: float = float(h) / base[1]
	var big := {}
	for k in post:
		for y in range(int(floor(k.y * fy)), int(floor((k.y + 1) * fy))):
			for x in range(int(floor(k.x * fx)), int(floor((k.x + 1) * fx))):
				big[Vector2i(x, y)] = post[k]
	post = big


# ---------------------------------------------------------------- pixel tools
# Coordinates are relative to the feet centre, x to the right, y up is negative.

func _px(x: float, y: float, c: Color) -> void:
	var X := ox + int(round(x * sc))
	var Y := oy + int(round(y * sc))
	if X >= 0 and Y >= 0 and X < img.get_width() and Y < img.get_height():
		img.set_pixel(X, Y, c)


func _rect(x: float, y: float, w: float, h: float, c: Color) -> void:
	var x0 := ox + int(round(x * sc))
	var y0 := oy + int(round(y * sc))
	var x1 := ox + int(round((x + w) * sc))
	var y1 := oy + int(round((y + h) * sc))
	for Y in range(maxi(y0, 0), mini(y1, img.get_height())):
		for X in range(maxi(x0, 0), mini(x1, img.get_width())):
			img.set_pixel(X, Y, c)


## A shaded block: base colour, lit top and left edges, shaded bottom and right.
func _block(x: float, y: float, w: float, h: float, r: Array) -> void:
	_rect(x, y, w, h, r[2])
	_rect(x, y, w, 1, r[3])
	_rect(x, y, 1, h, r[3])
	_px(x, y, r[4])
	_rect(x, y + h - 1, w, 1, r[1])
	_rect(x + w - 1, y + 1, 1, h - 1, r[1])
	_px(x + w - 1, y + h - 1, r[0])


## A rounder block: like _block but with the corners nipped off.
func _pod(x: float, y: float, w: float, h: float, r: Array) -> void:
	_block(x, y, w, h, r)
	for c in [Vector2(x, y), Vector2(x + w - 1, y), Vector2(x, y + h - 1), Vector2(x + w - 1, y + h - 1)]:
		_clear(c.x, c.y)


func _clear(x: float, y: float) -> void:
	_px(x, y, Color(0, 0, 0, 0))


func _disc(cx: float, cy: float, r: float, c: Color) -> void:
	for y in range(int(-r), int(r) + 1):
		for x in range(int(-r), int(r) + 1):
			if x * x + y * y <= r * r + 0.5:
				_px(cx + x, cy + y, c)


func _rivet(x: float, y: float, r: Array) -> void:
	_px(x, y, r[4])
	_px(x + 1, y + 1, r[0])


## Outline around everything that has been painted (16-bit style "selective"
## outline): on the lit top and left sides the line is a deep shade of the colour
## it wraps, on the shadow side it is the dark outline colour.
func _outline() -> void:
	var w := img.get_width()
	var h := img.get_height()
	var src: Image = img.duplicate()
	var solid := []
	solid.resize(w * h)
	for y in h:
		for x in w:
			solid[y * w + x] = src.get_pixel(x, y).a > 0.5
	for y in h:
		for x in w:
			if solid[y * w + x]:
				continue
			var below: bool = y < h - 1 and solid[(y + 1) * w + x]    # the part is under us: we're its top edge
			var right: bool = x < w - 1 and solid[y * w + x + 1]      # the part is to our right: its left edge
			var left: bool = x > 0 and solid[y * w + x - 1]
			var above: bool = y > 0 and solid[(y - 1) * w + x]
			if not (below or right or left or above):
				continue
			var c := OUTLINE
			if (below or right) and not (left or above):
				var n := src.get_pixel(x, y + 1) if below else src.get_pixel(x + 1, y)
				c = Color.from_hsv(n.h, minf(n.s * 1.2 + 0.1, 1.0), n.v * 0.32).lerp(OUTLINE, 0.35)
			img.set_pixel(x, y, c)


## Form shading: every flat block of one colour gets a soft light-to-shadow ramp
## (lighter at the top and left, darker at the bottom and right), stepped and
## dithered so it still looks like hand-placed pixels, not a smooth gradient.
func _form_shade() -> void:
	var w := img.get_width()
	var h := img.get_height()
	var src: Image = img.duplicate()
	var vt := PackedFloat32Array()   # 0 at the top of the block, 1 at the bottom
	var ht := PackedFloat32Array()   # 0 at the left of the block, 1 at the right
	var vlen := PackedInt32Array()
	var hlen := PackedInt32Array()
	vt.resize(w * h)
	ht.resize(w * h)
	vlen.resize(w * h)
	hlen.resize(w * h)
	for x in w:
		var y := 0
		while y < h:
			var c := src.get_pixel(x, y)
			var e := y
			while e + 1 < h and src.get_pixel(x, e + 1) == c:
				e += 1
			for k in range(y, e + 1):
				vt[k * w + x] = float(k - y) / maxf(float(e - y), 1.0)
				vlen[k * w + x] = e - y + 1
			y = e + 1
	for y in h:
		var x := 0
		while x < w:
			var c := src.get_pixel(x, y)
			var e := x
			while e + 1 < w and src.get_pixel(e + 1, y) == c:
				e += 1
			for k in range(x, e + 1):
				ht[y * w + k] = float(k - x) / maxf(float(e - x), 1.0)
				hlen[y * w + k] = e - x + 1
			x = e + 1
	const BAYER := [0.0, 0.5, 0.75, 0.25]
	for y in h:
		for x in w:
			var i := y * w + x
			var c := src.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var s := 0.0
			if vlen[i] >= 6:
				s += (0.45 - vt[i]) * 0.5
			if hlen[i] >= 6:
				s += (0.4 - ht[i]) * 0.22
			# step it: 4 levels with an ordered dither between them
			var steps := s / 0.07
			var lo := floorf(steps)
			var q := lo + (1.0 if steps - lo > BAYER[(y % 2) * 2 + (x % 2)] else 0.0)
			var amt := q * 0.07
			if amt > 0.0:
				c = c.lerp(Color(1.0, 0.96, 0.82), amt * 0.8)
			elif amt < 0.0:
				c = c.lerp(Color(0.1, 0.08, 0.22), -amt)
			img.set_pixel(x, y, c)


## Light and colour pass over a painted frame, for a richer 16-bit look:
## - every edge facing the light (top and left) gets a bright rim,
## - edges facing away (bottom right) get a deeper shadow,
## - shadows lean cool (blue / purple) and highlights lean warm (cream).
func _relight() -> void:
	var w := img.get_width()
	var h := img.get_height()
	var src: Image = img.duplicate()
	var cool := Color(0.16, 0.12, 0.34)
	var warm := Color(1.0, 0.95, 0.78)
	for y in h:
		for x in w:
			var c := src.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var up_open := y == 0 or src.get_pixel(x, y - 1).a < 0.5
			var left_open := x == 0 or src.get_pixel(x - 1, y).a < 0.5
			var dr_open := x == w - 1 or y == h - 1 or src.get_pixel(x + 1, y + 1).a < 0.5
			var lum := c.get_luminance()
			# the top edge of a part sitting below a darker one (a panel seam) catches light too
			var seam: bool = not up_open and src.get_pixel(x, y - 1).get_luminance() < lum - 0.12
			if lum < 0.35:
				c = c.lerp(cool, 0.3 * (1.0 - lum / 0.35))
			elif lum > 0.7:
				c = c.lerp(warm, 0.12 * (lum - 0.7) / 0.3)
			if up_open:
				c = c.lerp(warm, 0.38).lightened(0.12)
			elif seam:
				c = c.lerp(warm, 0.2).lightened(0.06)
			elif left_open:
				c = c.lerp(warm, 0.22)
			elif dr_open:
				c = c.lerp(cool, 0.4).darkened(0.2)
			c.a = 1.0
			img.set_pixel(x, y, c)


# ---------------------------------------------------------------- the player's mechs
# Every mech uses the same body plan (poses below), with its own colours, size
# and extras (wings, fins, cannons...). LOOKS maps a mech id to its look.

const WHITE := [Color("5a6070"), Color("9098a8"), Color("d0d6e2"), Color("eef2f8"), Color("ffffff")]
const TEAL := [Color("0a2a28"), Color("14504a"), Color("1f8a78"), Color("3fbfa0"), Color("9af0d8")]
const BLACK := [Color("0c0a12"), Color("1a1622"), Color("2c2638"), Color("443a56"), Color("6a5a84")]
const BRONZE := [Color("2a1a0a"), Color("5a3a18"), Color("8a6030"), Color("b8884a"), Color("e8c080")]
const OCEAN := [Color("0a1a3a"), Color("153a6a"), Color("1f5ea0"), Color("3f8ad0"), Color("9ad0ff")]
const FIRE := [Color("5a1a00"), Color("b04000"), Color("ff8a1a"), Color("ffc04a"), Color("fff0a0")]

const LOOKS := {
	"rustback": {"sheet": "rustback", "body": RUST, "plate": GOLD, "frame": STEEL, "visor": VISOR, "size": 1.0, "extra": ""},
	"sparrow": {"sheet": "mech_sparrow", "body": WHITE, "plate": RED, "frame": STEEL, "visor": ICE, "size": 0.9, "extra": "wings"},
	"grunt": {"sheet": "mech_grunt", "body": GREEN, "plate": LIME, "frame": STEEL, "visor": GOLD, "size": 1.1, "extra": "helmet"},
	"stormcaller": {"sheet": "mech_stormcaller", "body": BLUE, "plate": GOLD, "frame": STEEL, "visor": ICE, "size": 1.05, "extra": "coils"},
	"viper": {"sheet": "mech_viper", "body": TEAL, "plate": LIME, "frame": STEEL, "visor": RED, "size": 1.0, "extra": "fin"},
	"ironclad": {"sheet": "mech_ironclad", "body": STEEL, "plate": RED, "frame": STEEL_DARK, "visor": GOLD, "size": 1.15, "extra": "pads"},
	"medic": {"sheet": "mech_medic", "body": WHITE, "plate": RED, "frame": STEEL, "visor": ICE, "size": 1.1, "extra": ""},
	"phoenix": {"sheet": "mech_phoenix", "body": RED, "plate": GOLD, "frame": STEEL, "visor": FIRE, "size": 1.1, "extra": "flame"},
	"specter": {"sheet": "mech_specter", "body": BLACK, "plate": PURPLE, "frame": STEEL_DARK, "visor": PINK, "size": 1.05, "extra": "fin"},
	"colossus": {"sheet": "mech_colossus", "body": BRONZE, "plate": STEEL, "frame": STEEL_DARK, "visor": RED, "size": 1.3, "extra": "cannons"},
	"leviathan": {"sheet": "mech_leviathan", "body": OCEAN, "plate": ICE, "frame": STEEL, "visor": VISOR, "size": 1.3, "extra": "dome"},
	# GLACIOR (Mythical): frost-white armour, ice-blue plates, crystal spikes on its back,
	# head and shoulder
	"glacior": {"sheet": "mech_glacior", "body": WHITE, "plate": ICE, "frame": BLUE, "visor": VISOR, "size": 1.3, "extra": "crystals"},
}


## An ice crystal spike standing up from (x, y): w wide at the base, h tall, leaning
## by `lean` at the tip. Lit facet on the left, shaded facet on the right.
func _spike(x: float, y: float, w: float, h: float, lean: float = 0.0) -> void:
	for i in int(h):
		var f := float(i) / h
		var rw := maxf(w * (1.0 - f), 1.0)
		var cx := x + w * 0.5 + lean * f
		_rect(cx - rw * 0.5, y - i - 1, rw * 0.5, 1, ICE[3] if f < 0.7 else ICE[4])
		_rect(cx, y - i - 1, rw * 0.5, 1, ICE[1] if f < 0.7 else ICE[2])

# the look being painted right now
var body: Array = RUST
var body_dark: Array = RUST_DARK
var plate: Array = GOLD
var frame: Array = STEEL
var frame_dark: Array = STEEL_DARK
var visor: Array = VISOR
var extra := ""


static func _darker(r: Array) -> Array:
	var out := []
	for c in r:
		out.append((c as Color).darkened(0.3))
	return out


func _mech_frame(anim: String, i: int, count: int, look: Dictionary) -> void:
	body = look.body
	body_dark = RUST_DARK if look.body == RUST else _darker(look.body)
	plate = look.plate
	frame = look.frame
	frame_dark = STEEL_DARK if look.frame == STEEL else _darker(look.frame)
	visor = look.visor
	extra = look.extra
	sc = look.size
	_rustback_frame(anim, i, count)


func _rustback_frame(anim: String, i: int, count: int) -> void:
	_paint_rustback(_mech_pose(anim, i, count))


## The pose of a mech frame (shared by every mech sheet).
func _mech_pose(anim: String, i: int, count: int) -> Dictionary:
	var p := {"bob": 0, "bdx": 0, "blift": 0, "fdx": 0, "flift": 0,
		"near": "rest", "nreach": 0, "far": "rest", "freach": 0, "hurt": false, "hlean": -2, "tuck": 0}
	# Gun poses: the body and legs of idle / walk / jump with the arm blaster raised
	# ("shoot" alone is the still, standing pose).
	if anim.begins_with("shoot"):
		anim = "still" if anim == "shoot" else anim.trim_prefix("shoot_")
		p.near = "gun"
		p.far = "brace"
	match anim:
		"idle":
			p.bob = [0, 0, 1, 1][i]
		"walk":
			var ph := TAU * float(i) / float(count)
			p.bdx = int(round(sin(ph) * 7.0))
			p.fdx = -p.bdx
			p.blift = maxi(0, int(round(cos(ph) * 4.0)))
			p.flift = maxi(0, int(round(-cos(ph) * 4.0)))
			p.bob = -int(round(absf(sin(ph)) * 2.0))
		"jump":
			p.tuck = 7 if i == 0 else 3
			p.blift = p.tuck
			p.flift = p.tuck + 2
			p.fdx = 3
			p.bdx = -2
		"jab":
			p.near = "jab"
			p.nreach = [5, 22, 10][i]
		"jab2":
			p.far = "jab"
			p.freach = [6, 24, 10][i]
			p.near = "guard"
		"upper":
			p.near = "upper"
			p.nreach = [3, 26, 14][i]
		"hurt":
			p.hurt = true
			# 3 frames: the jolt of the hit, rocking back, then settling
			p.bob = [3, 2, 1][i % 3]
			p.hlean = [-3, -2, -1][i % 3]
	return p


func _paint_rustback(p: Dictionary) -> void:
	var b: int = p.bob
	var lean: int = p.hlean if p.hurt else 0

	# extras that sit behind everything
	match extra:
		"wings":
			for k in 4:
				_block(-40 + k * 3 + lean, -70 + b + k * 5, 16 - k * 2, 4, plate)
		"flame":
			for k in 5:
				var fl: Color = [FIRE[2], FIRE[3], FIRE[2], FIRE[1], FIRE[3]][k]
				_block(-42 + k * 3 + lean, -78 + b + k * 6, 20 - k * 2, 5, [FIRE[0], FIRE[1], fl, FIRE[3], FIRE[4]])
		"dome":
			_block(-36 + lean, -76 + b, 12, 30, frame_dark)
			_disc(-30 + lean, -80 + b, 5, visor[2])
			_disc(-30 + lean, -80 + b, 2, visor[4])
		"crystals":
			# a ridge of ice crystals growing out of the back, leaning backwards
			_spike(-34 + lean, -56 + b, 8, 16, -6)
			_spike(-32 + lean, -66 + b, 9, 22, -7)
			_spike(-27 + lean, -72 + b, 8, 18, -5)

	# far arm (behind everything)
	if p.far == "jab":
		var r: int = p.freach
		_block(-4, -55 + b, 16 + r, 8, body_dark)
		_block(10 + r, -58 + b, 13, 13, plate)
		_rect(10 + r, -52 + b, 13, 1, plate[1])
	elif p.far == "brace":
		# far hand steadies the blaster from underneath
		_block(-4, -52 + b, 22, 8, body_dark)
		_block(16, -52 + b, 10, 9, [plate[0], plate[0], plate[1], plate[2], plate[3]])
	else:
		_block(-24 + lean, -56 + b, 10, 22, body_dark)
		_block(-25 + lean, -35 + b, 12, 10, frame_dark)

	# backpack with exhaust pipes
	_block(-29 + lean, -63 + b, 11, 28, frame_dark)
	_block(-27 + lean, -70 + b, 4, 8, frame)
	_block(-22 + lean, -68 + b, 3, 6, frame)
	_rect(-27 + lean, -71 + b, 4, 1, frame_dark[0])

	# legs: back leg darker
	_leg(-13 + p.bdx, p.blift, frame_dark, p.tuck)
	_leg(3 + p.fdx, p.flift, frame, p.tuck)

	# hips
	_block(-15 + lean, -39 + b, 30, 10, frame)
	_rect(-13 + lean, -35 + b, 26, 1, frame[1])

	# torso
	_block(-19 + lean, -66 + b, 38, 30, body)
	_rect(-17 + lean, -40 + b, 34, 2, body[1])            # belly shadow
	for k in 3:
		_rect(-15 + lean, -46 + b + k * 2, 8, 1, body[0])    # side vents
	_block(-11 + lean, -62 + b, 23, 12, plate)              # chest plate
	for k in 4:
		_rect(-8 + lean + k * 5, -59 + b, 2, 6, plate[1])
	_rivet(-17 + lean, -64 + b, body)
	_rivet(15 + lean, -64 + b, body)

	# head with visor and antenna
	var hx := -9 + lean * 2
	_block(hx, -81 + b, 21, 16, frame)
	_rect(hx + 1, -68 + b, 19, 2, frame[1])
	_rect(hx + 10, -77 + b, 10, 5, visor[2])
	_rect(hx + 10, -77 + b, 10, 1, visor[3])
	_px(hx + 17, -76 + b, visor[4])
	_rect(hx + 10, -73 + b, 10, 1, visor[1])
	match extra:
		"helmet":
			_block(hx - 2, -84 + b, 25, 6, body)
		"coils":
			for ax in [hx + 3, hx + 15]:
				_rect(ax, -90 + b, 2, 9, frame[3])
				_disc(ax + 1, -91 + b, 2, GOLD[3])
		"fin":
			for k in 4:
				_rect(hx + 4 + k * 2, -84 - (4 - k) * 2 + b, 3, 4 + (4 - k) * 2, plate[2])
		"crystals":
			# a crown of ice crystals
			_spike(hx + 1, -80 + b, 5, 8, -1)
			_spike(hx + 6, -80 + b, 6, 12, 0)
			_spike(hx + 12, -80 + b, 5, 8, 1)
		_:
			_rect(hx + 3, -86 + b, 1, 5, frame[3])
			_px(hx + 3, -87 + b, RED[2])

	# near shoulder and arm (in front)
	_block(9 + lean, -66 + b, 14, 12, body)
	_rect(10 + lean, -57 + b, 12, 1, body[1])
	match extra:
		"pads":
			_block(6 + lean, -70 + b, 20, 9, plate)
			_rivet(9 + lean, -68 + b, plate)
		"crystals":
			# an ice-blue shoulder plate with crystals on top
			_block(6 + lean, -70 + b, 20, 8, plate)
			_spike(8 + lean, -70 + b, 6, 10, -2)
			_spike(15 + lean, -70 + b, 7, 13, 0)
		"cannons":
			_block(2 + lean, -78 + b, 26, 9, frame)
			_block(26 + lean, -77 + b, 6, 7, frame_dark)
			_rect(4 + lean, -76 + b, 20, 1, frame[3])
	var r2: int = p.nreach
	match p.near:
		"jab":
			_block(14, -56 + b, 16 + r2, 9, body)
			_fist(28 + r2, -59 + b, 14)
		"upper":
			var rise := int(r2 * 0.7)
			_block(14, -58 + b - rise / 2, 12 + r2, 10, body)
			_fist(24 + r2, -66 + b - rise, 18)
		"guard":
			_block(14, -58 + b, 12, 9, body)
			_fist(22, -62 + b, 13)
		"gun":
			# the forearm opens into the arm blaster
			_block(14, -58 + b, 10, 9, body)
			_block(22, -60 + b, 20, 12, frame)
			_rect(23, -51 + b, 18, 1, frame[1])
			_block(26, -64 + b, 9, 5, visor)             # glowing power cell
			_block(41, -58 + b, 7, 8, frame_dark)        # barrel
			_rect(47, -56 + b, 1, 4, frame_dark[0])
		_:
			if p.hurt:
				_block(12, -62 + b, 8, 14, body)
				_fist(12, -72 + b, 13)
			else:
				_block(14, -56 + b, 15, 9, body)
				_fist(27, -59 + b, 14)


func _leg(x: float, lift: float, ramp: Array, tuck: int) -> void:
	var top := -31.0 + tuck * 0.5
	_block(x, top - lift, 12, 27 - tuck * 0.5, ramp)
	_block(x + 1, -21 - lift, 10, 5, plate if ramp == frame else frame)   # knee pad
	_block(x - 1, -5 - lift, 19, 5, frame_dark)                          # foot
	_rect(x + 13, -5 - lift, 4, 1, frame[3])


func _fist(x: float, y: float, s: float) -> void:
	_block(x, y, s, s, plate)
	_rect(x + 2, y + s * 0.5, s - 4, 1, plate[1])
	_rect(x + 2, y + s * 0.5 + 3, s - 4, 1, plate[1])


# ---------------------------------------------------------------- Inferno (Mythical)
# Drawn from the designer's own side-view picture: a huge hunched body like a
# boulder, dark brown and black with brown sheen, a mane of fire (red outside,
# orange, then yellow next to the body) running over its back and down behind it,
# a glowing seam where the body meets the thick leg, and one stubby arm with a
# square fist reaching forward from low on the front. Its body plan is its own,
# but the fist and shoulder sit where the game hangs guns and melee weapons.

const BEAST := [Color("0c0808"), Color("1a110e"), Color("2a1a14"), Color("45291b"), Color("6a4228")]
const BEAST_DARK := [Color("070505"), Color("110b09"), Color("1e130e"), Color("321e14"), Color("4e301e")]
const MANE := [Color("8a1208"), Color("d8280e"), Color("ff6a14"), Color("ffae2a"), Color("ffe680")]


func _inferno_frame(anim: String, i: int, count: int) -> void:
	sc = 1.2
	var p := _mech_pose(anim, i, count)
	var b: int = p.bob
	var lean: int = p.hlean - 1 if p.hurt else 0
	var flick := float(i) * 1.7 + float(anim.length()) * 0.9   # flames differ frame to frame

	# far arm, only seen when it punches (jab2)
	if p.far == "jab":
		var r: int = p.freach
		_block(14, -52 + b, 14 + r, 7, BEAST_DARK)
		_block(26 + r, -56 + b, 11, 11, BEAST_DARK)

	# the mane of fire behind the body: tongues sweeping up and back off the back and rump
	_inferno_mane(lean, b, flick, false)

	# legs: back leg darker, both thick and widening into heavy feet
	_inferno_leg(-14 + p.bdx, p.blift, BEAST_DARK, p.tuck)

	# the hunched body: a big round back with the front sloping down like a head
	_inferno_oval(0 + lean, -64 + b, 31, 22, BEAST)
	_inferno_oval(20 + lean, -54 + b, 16, 13, BEAST)
	# brown sheen streaks like the scribbled shading in the drawing
	for k in 4:
		_rect(-18 + k * 9 + lean, -76 + b + absi(k - 1) * 3, 5, 10 - k, BEAST[3])
	_rect(-4 + lean, -58 + b, 10, 4, BEAST[3])
	_rect(16 + lean, -60 + b, 8, 3, BEAST[4])
	_inferno_leg(-6 + p.fdx, p.flift, BEAST, p.tuck)   # the near leg's haunch bulges in front of the body
	# the glowing seam where the body meets the hip, and a smouldering ember eye low on the front
	for k in 18:
		_px(-21 + k + lean, -47 + b + int(absf(k - 9.0) * 0.25), MANE[2 + int(k % 3 == 0)])
	_rect(30 + lean, -57 + b, 3, 2, MANE[3])
	_px(32 + lean, -57 + b, MANE[4])

	# front flames: the yellow inner layer that hugs the top of the back
	_inferno_mane(lean, b, flick, true)

	# the stubby arm and square fist, reaching forward from low on the front
	var r2: int = p.nreach
	match p.near:
		"jab":
			_block(24, -53 + b, 10 + r2, 7, BEAST)
			_inferno_fist(32 + r2, -57 + b)
		"upper":
			var rise := int(r2 * 0.7)
			for k in 5:   # the arm swings up in a diagonal to the raised fist
				_block(24 + (r2 + 4) * k / 5.0, -55 + b - rise * k / 5.0, 7, 8, BEAST)
			_inferno_fist(28 + r2, -62 + b - rise)
		"guard":
			_block(24, -54 + b, 8, 7, BEAST)
			_inferno_fist(30, -58 + b)
		_:
			if p.hurt:
				_block(22, -60 + b, 7, 12, BEAST)
				_inferno_fist(21, -69 + b)
			else:
				_block(24, -53 + b, 10, 7, BEAST)
				_inferno_fist(32, -57 + b)


func _inferno_oval(cx: float, cy: float, rx: float, ry: float, r: Array) -> void:
	for y in range(int(-ry), int(ry) + 1):
		var half := rx * sqrt(maxf(1.0 - (y * y) / (ry * ry), 0.0))
		for x in range(int(-half), int(half) + 1):
			var c: Color = r[2]
			if y < -ry * 0.55:
				c = r[3]
			elif y > ry * 0.6 or x > half - 2:
				c = r[1]
			_rect(cx + x, cy + y, 1, 1, c)


func _inferno_leg(x: float, lift: float, ramp: Array, tuck: int) -> void:
	var t := tuck * 0.5
	_inferno_oval(x + 7, -38 + t - lift, 14, 12, ramp)   # the big haunch that bulges out of the body
	_block(x, -30 + t - lift, 17, 25 - t, ramp)          # thick shin
	_rect(x + 3, -24 - lift, 4, 12, ramp[3])             # sheen
	_rect(x + 13, -26 - lift, 3, 14, ramp[1])
	_pod(x - 5, -7 - lift, 28, 7, ramp)                  # heavy foot, wider at the front


func _inferno_fist(x: float, y: float) -> void:
	_block(x, y, 10, 10, BEAST)
	_rect(x + 1, y + 1, 8, 1, BEAST[4])
	_rect(x + 2, y + 5, 6, 1, BEAST[0])


## Flame tongues along the back. inner = the yellow layer close to the body (drawn
## over it), otherwise the big red and orange outer flames (drawn behind it).
func _inferno_mane(lean: int, b: int, flick: float, inner: bool) -> void:
	var n := 13
	for k in n:
		# from the front of the top (a = 0.35 rad) round over the back to the rump (a = 3.5)
		var a := lerpf(0.35, 3.55, float(k) / (n - 1))
		var base := Vector2(lean + cos(a) * 29.0, -62 + b - sin(a) * 21.0)
		var out := Vector2(cos(a), -sin(a))
		var sweep := Vector2(-0.8, -0.55)                 # flames stream up and back
		var dir := (out + sweep).normalized()
		var wob := sin(flick + k * 2.1)
		var length := (20.0 + 7.0 * wob) if not inner else (7.0 + 2.0 * wob)
		if a > 2.9:
			length *= 0.75                               # smaller down the rump
		var layers: Array = [[MANE[0], 1.0, 7.0], [MANE[1], 0.8, 5.5], [MANE[2], 0.55, 3.5]]
		if inner:
			layers = [[MANE[3], 1.0, 3.5], [MANE[4], 0.5, 2.0]]
		for L in layers:
			var len2: float = length * L[1]
			var w: float = L[2]
			var steps := int(len2) + 1
			for s in steps:
				var f := float(s) / maxf(len2, 1.0)
				var half := w * (1.0 - f)
				var c2: Vector2 = base + dir * float(s) + Vector2(wob * f * 2.0, 0.0)
				for o in range(int(-half), int(half) + 1):
					_rect(c2.x + (-dir.y) * o, c2.y + dir.x * o, 1, 1, L[0])


# ---------------------------------------------------------------- Rift Titan (Mythical)
# Drawn from the designer's own picture: a tall, lean, athletic Titan. Bright pink
# armour scribbled all over with purple slashes (rift energy), a boxy dark purple
# head with a glowing pink visor across it, wide shoulders tapering to a slim waist,
# long legs, and a boxy fist held up in front like a boxer. Same pose numbers as every
# other mech, so its shoulder and fists sit where the game hangs guns and melee weapons.

const RT := [Color("6a0a48"), Color("a8186e"), Color("e8359e"), Color("ff6cc0"), Color("ffb0e0")]
const RT_DARK := [Color("4a0632"), Color("76104e"), Color("b02478"), Color("d04c98"), Color("e888c0")]
const RT_SLASH := [Color("2a0848"), Color("4a1478"), Color("6a24a8"), Color("8a44c8"), Color("b07ce8")]
const RT_HEAD := [Color("12061e"), Color("22103a"), Color("3a1a5c"), Color("562a82"), Color("7a46a8")]


func _rift_frame(anim: String, i: int, count: int) -> void:
	sc = 1.35
	body = RT
	body_dark = RT_DARK
	plate = RT
	frame = RT_HEAD
	frame_dark = RT_HEAD
	visor = PINK
	var p := _mech_pose(anim, i, count)
	var b: int = p.bob
	var lean: int = p.hlean if p.hurt else 0

	# far arm (behind everything)
	if p.far == "jab":
		var r: int = p.freach
		_block(-2, -63 + b, 14 + r, 6, RT_DARK)
		_rt_fist(10 + r, -67 + b, 12, RT_DARK)
	elif p.far == "brace":
		_block(-2, -60 + b, 20, 6, RT_DARK)
		_block(16, -61 + b, 9, 8, RT_DARK)
	else:
		_block(-17 + lean, -66 + b, 7, 18, RT_DARK)
		_block(-16 + lean, -49 + b, 7, 13, RT_DARK)
		_rt_fist(-17 + lean, -37 + b, 9, RT_DARK)

	# the back leg (darker), then the slim body
	_rt_leg(-9 + p.bdx, p.blift, RT_DARK, p.tuck)
	_block(-10 + lean, -45 + b, 20, 7, RT_HEAD)          # pelvis
	_block(-8 + lean, -53 + b, 16, 9, RT)               # slim waist
	for k in 4:
		_rect(-6 + lean, -51 + b + k * 2, 12, 1, RT[1])  # athletic abs
	# the chest widens up to broad shoulders (a V shape)
	for y in range(-72, -52):
		var w := lerpf(32.0, 17.0, float(y + 72) / 19.0)
		_rect(-w * 0.5 + 1 + lean, y + b, w, 1, RT[2] if y > -70 else RT[3])
	_block(-3 + lean, -68 + b, 14, 8, RT)                # chest plate
	_block(-19 + lean, -74 + b, 12, 9, RT)               # the back shoulder flares out behind
	_block(-2 + lean, -76 + b, 7, 5, RT_HEAD)            # neck
	_rt_slash(lean, b, [[-14, -70, -2, -56], [-6, -71, 6, -57], [2, -69, 10, -60], [-13, -66, 4, -62],
		[-18, -73, -9, -66], [-7, -52, 3, -45], [1, -66, 9, -54]])

	# the boxy head, dark purple, a glowing pink visor right across it
	var hx := -6 + lean * 2
	_block(hx, -90 + b, 17, 15, RT_HEAD)
	_rect(hx + 2, -92 + b, 9, 2, RT_HEAD[3])
	_rect(hx + 1, -78 + b, 15, 2, RT_HEAD[1])
	_post_rect(hx + 2, -85 + b, 15, 3, Color("e0209a"))
	_post_rect(hx + 4, -84 + b, 12, 1, Color("ff7ad8"))
	_post_rect(hx + 11, -84 + b, 4, 1, Color("ffe0f6"))

	# the near leg in front
	_rt_leg(1 + p.fdx, p.flift, RT, p.tuck)

	# near shoulder and arm with its big boxy fist
	_block(7 + lean, -74 + b, 13, 10, RT)
	_rt_slash(lean, b, [[8, -73, 18, -66], [11, -74, 19, -70]])
	var r2: int = p.nreach
	match p.near:
		"jab":
			_block(14, -64 + b, 14 + r2, 7, RT)
			_rt_fist(26 + r2, -68 + b, 15, RT)
		"upper":
			var rise := int(r2 * 0.7)
			_block(14, -65 + b - rise / 2, 10 + r2, 7, RT)
			_rt_fist(22 + r2, -75 + b - rise, 16, RT)
		"guard":
			_block(14, -64 + b, 10, 7, RT)
			_rt_fist(20, -70 + b, 14, RT)
		"gun":
			_block(14, -64 + b, 10, 7, RT)
			_block(22, -66 + b, 20, 11, RT_HEAD)
			_block(26, -70 + b, 9, 5, PINK)
			_block(41, -64 + b, 7, 8, RT_HEAD)
		_:
			if p.hurt:
				_block(12, -68 + b, 7, 14, RT)
				_rt_fist(11, -80 + b, 14, RT)
			else:
				# the boxer's guard from the drawing: forearm up, fist forward in front of the face
				_block(14, -64 + b, 11, 7, RT)
				_block(20, -72 + b, 7, 10, RT)
				_rt_fist(20, -80 + b, 14, RT)


func _rt_leg(x: float, lift: float, ramp: Array, tuck: int) -> void:
	var t := tuck * 0.5
	_block(x, -44 + t - lift, 9, 20 - t, ramp)            # long thigh
	_block(x + 1, -27 - lift, 8, 5, RT_HEAD)              # knee
	_block(x + 1, -23 - lift, 7, 18, ramp)                # long shin
	_block(x - 1, -5 - lift, 14, 5, RT_HEAD)              # foot
	_rect(x + 10, -4 - lift, 4, 3, RT_HEAD[3])
	_rt_slash(0, 0, [[x, -42 + t - lift, x + 8, -33 - lift], [x + 1, -36 - lift, x + 9, -28 - lift],
		[x + 1, -21 - lift, x + 7, -14 - lift], [x + 2, -15 - lift, x + 8, -8 - lift]])


func _rt_fist(x: float, y: float, s: float, ramp: Array) -> void:
	_block(x, y, s, s, ramp)
	_rect(x + 2, y + s * 0.5, s - 4, 1, ramp[1])
	for k in 3:
		_rect(x + s - 3, y + 2 + k * (s - 4) / 3.0, 2, 1, ramp[1])   # knuckles
	_rt_slash(0, 0, [[x + 1, y + 3, x + s - 5, y + s - 2]])


## Purple scribble slashes over the pink armour (only where pink is already painted).
func _rt_slash(lean: float, b: float, lines: Array) -> void:
	for L in lines:
		var a := Vector2(L[0] + lean, L[1] + b)
		var e := Vector2(L[2] + lean, L[3] + b)
		var n := int(a.distance_to(e) * 2.0) + 1
		for k in n + 1:
			var q := a.lerp(e, float(k) / n)
			for o in [0.0, 0.7]:
				_px_on_pink(q.x, q.y + o, RT_SLASH[2] if o == 0.0 else RT_SLASH[1])


func _px_on_pink(x: float, y: float, c: Color) -> void:
	var X := ox + int(round(x * sc))
	var Y := oy + int(round(y * sc))
	if X < 0 or Y < 0 or X >= img.get_width() or Y >= img.get_height():
		return
	var cur := img.get_pixel(X, Y)
	if cur.a > 0.5 and cur.r > 0.4 and cur.r > cur.g * 1.6:
		img.set_pixel(X, Y, c)


## A rectangle painted after shading and outline, so it glows (the visor).
func _post_rect(x: float, y: float, w: float, h: float, c: Color) -> void:
	var x0 := ox + int(round(x * sc))
	var y0 := oy + int(round(y * sc))
	var x1 := ox + int(round((x + w) * sc))
	var y1 := oy + int(round((y + h) * sc))
	for Y in range(y0, y1):
		for X in range(x0, x1):
			post[Vector2i(X, Y)] = c


# ---------------------------------------------------------------- bosses
# A boss is a huge robot (drawn at sc 1.9) with missile pods and a glowing core.

const BOSS_LOOKS := {
	"boss_wrecker": [RED, STEEL], "boss_volt": [BLUE, ICE], "boss_crusher": [PURPLE, PINK],
	"boss_wrecker2": [BRONZE, RED], "boss_volt2": [TEAL, ICE], "boss_overlord": [BLACK, GOLD],
	# beyond the city: [body, trim, extra part]
	"boss_mower": [LAWN, GOLD, "blades"], "boss_harvester": [FIRE, GOLD, "reel"],
	"boss_stinger": [SAND, RED, "tail"], "boss_warden": [SAND_PALE, TEAL, "horns"],
	"boss_ape": [BLACK, FIRE, "hump"], "boss_idol": [STONE, JADE, "mask"],
}

const LAWN := [Color("123a12"), Color("1f5e1f"), Color("3f9a3a"), Color("6ac85a"), Color("b0f0a0")]
const SAND := [Color("4a2a14"), Color("8a5434"), Color("c0784a"), Color("e0a070"), Color("ffd8b0")]
const SAND_PALE := [Color("5a4020"), Color("9a7a48"), Color("d8b070"), Color("f0d098"), Color("fff0d0")]
const STONE := [Color("2a3024"), Color("4a5440"), Color("7a8a6a"), Color("9aaa88"), Color("c8d4b8")]
const JADE := [Color("0a3a24"), Color("147a4a"), Color("2fd08a"), Color("8af0c0"), Color("e0fff0")]
const ARMY := [Color("1a2410"), Color("34481e"), Color("5a7a4a"), Color("7a9a64"), Color("aac88a")]


## Extra parts that make each new boss its own machine. `front` = drawn in front of
## the body (after it), otherwise behind it.
func _boss_extra(extra: String, front: bool, anim: String, i: int, b: int, bod: Array, trim: Array) -> void:
	match extra:
		"blades":   # a mower deck with spinning blades at its feet, a grass bag on its back
			if front:
				_block(12, -14, 30, 9, STEEL)
				for k in 4:
					_rect(14 + k * 7 + (i % 2) * 3, -6, 4, 3, STEEL[4])
				_rect(12, -15, 30, 2, trim[2])
			else:
				_block(-36, -52 + b, 13, 26, LAWN)
				_rect(-34, -46 + b, 9, 1, LAWN[4])
		"reel":     # a spiked threshing drum held out in front
			if front:
				var cx := 40.0
				var cy := -30.0 + b
				_disc(cx, cy, 11, trim[1])
				_disc(cx, cy, 8, trim[2])
				for k in 6:
					var ang := (k + (i % 2) * 0.5) * TAU / 6.0
					_rect(cx + cos(ang) * 11.0 - 1.0, cy + sin(ang) * 11.0 - 1.0, 3, 3, STEEL[4])
				_disc(cx, cy, 3, STEEL[3])
		"tail":     # a segmented scorpion tail curling over its back, stinger glowing
			if not front:
				var pts := [Vector2(-22, -40), Vector2(-30, -54), Vector2(-32, -68), Vector2(-27, -79),
					Vector2(-16, -85), Vector2(-4, -86)]
				for k in pts.size() - 1:
					for s in 3:
						var q: Vector2 = pts[k].lerp(pts[k + 1], s / 3.0)
						_pod(q.x - 5, q.y - 5 + b, 11, 11, bod if s == 0 else [bod[0], bod[1], bod[1], bod[2], bod[3]])
				_block(-2, -88 + b, 8, 8, trim)
				_block(4, -82 + b, 4, 7, trim)
				_disc(6, -74 + b, 2, trim[3] if anim != "windup" else RED[4])
		"horns":    # tall horns and a striped head-dress
			if front:
				_block(-13, -88 + b, 4, 14, trim)
				_block(11, -88 + b, 4, 14, trim)
				for k in 3:
					_rect(-17, -62 + b + k * 4, 6, 2, trim[2])
					_rect(11, -62 + b + k * 4, 6, 2, trim[2])
		"hump":     # a big hunched back and heavy brow
			if not front:
				_pod(-34, -76 + b, 26, 26, bod)
				_rect(-30, -70 + b, 18, 1, bod[4])
			else:
				_block(-10, -76 + b, 22, 4, bod)
		"mask":     # a carved stone face on its chest, eyes glowing jade, vines
			if front:
				_block(-12, -60 + b, 24, 20, STONE)
				_rect(-8, -54 + b, 5, 3, trim[3] if anim != "hurt" else STONE[1])
				_rect(4, -54 + b, 5, 3, trim[3] if anim != "hurt" else STONE[1])
				_rect(-6, -46 + b, 12, 2, STONE[0])
				for k in 4:
					_rect(-16 + k * 9, -66 + b + (k % 2) * 6, 2, 14, LAWN[2])


func _boss_frame(anim: String, i: int, count: int, bod: Array, trim: Array, extra: String = "") -> void:
	sc = 1.9
	var a := anim
	var p: Dictionary
	match anim:
		"charge":
			p = _robot_pose("walk", i * 2, 4)
			p.arm = 12
			p.bob = -2
		"slam":
			p = _robot_pose("idle", 0, 2)
			p.bob = 5 if i == 0 else -3
			p.arm = -10 if i == 0 else 16
		_:
			p = _robot_pose(a, i, count)
	var b: int = p.bob
	# far arm
	_block(-27, -58 + b, 10, 22, [bod[0], bod[0], bod[1], bod[2], bod[3]])
	# missile pods on the back
	_block(-30, -74 + b, 18, 18, STEEL_DARK)
	for k in 3:
		_block(-28 + k * 5, -80 + b, 4, 7, RED if anim != "hurt" else STEEL)
	_boss_extra(extra, false, anim, i, b, bod, trim)
	_robot_legs(p, bod)
	_robot_body(p, bod, trim)
	_boss_extra(extra, true, anim, i, b, bod, trim)
	# armour: shoulder pads, glowing core, jaw grill
	_block(-24, -66 + b, 15, 12, STEEL)
	_block(9, -66 + b, 15, 12, STEEL)
	_rivet(-22, -64 + b, STEEL)
	_rivet(11, -64 + b, STEEL)
	_disc(0, -38 + b, 4, trim[2])
	_disc(0, -38 + b, 2, trim[4])
	for k in 3:
		_rect(-2 + k * 3, -64 + b, 2, 3, STEEL[0])
	_robot_fist_arm(p, bod, trim)


# ---------------------------------------------------------------- robots

func _robot_pose(anim: String, i: int, count: int) -> Dictionary:
	var p := {"bob": 0, "dx": 0, "lift_b": 0, "lift_f": 0, "arm": 0, "eye": "on", "hurt": false, "hlean": -2, "glow": 0, "flash": false}
	match anim:
		"idle":
			p.bob = i
		"walk":
			var ph := TAU * float(i) / float(count)
			p.dx = int(round(sin(ph) * 5.0))
			p.lift_b = maxi(0, int(round(cos(ph) * 3.0)))
			p.lift_f = maxi(0, int(round(-cos(ph) * 3.0)))
			p.bob = -int(round(absf(sin(ph)) * 2.0))
		"windup":
			p.arm = -9
			p.eye = "red"
			p.glow = 3 + i * 3
			p.bob = 1
		"strike":
			p.arm = [20, 8][i]
		"fire":
			p.arm = [-3, -1, -2][i % 3]   # kick back, then ease forward
			p.bob = [0, 1, 0][i % 3]
			p.flash = i == 0
		"hurt":
			p.hurt = true
			p.bob = [3, 2][i % 2]   # knocked back, then rocking
			p.hlean = [-3, -2][i % 2]
			p.eye = "off"
	return p


func _robot_legs(p: Dictionary, body: Array) -> void:
	_block(-13 + p.dx, -27 - p.lift_b, 10, 23, STEEL_DARK)
	_block(-16 + p.dx, -5 - p.lift_b, 16, 5, body)
	_block(3 - p.dx, -27 - p.lift_f, 10, 23, STEEL)
	_block(1 - p.dx, -5 - p.lift_f, 16, 5, body)


func _robot_body(p: Dictionary, body: Array, trim: Array) -> void:
	var b: int = p.bob
	var lean: int = p.hlean if p.hurt else 0
	_pod(-18 + lean, -61 + b, 36, 36, body)
	_rect(-17 + lean, -47 + b, 34, 5, trim[2])
	_rect(-17 + lean, -47 + b, 34, 1, trim[3])
	_rect(-17 + lean, -43 + b, 34, 1, trim[1])
	_rect(-16 + lean, -31 + b, 32, 2, body[1])
	_rivet(-15 + lean, -58 + b, body)
	_rivet(13 + lean, -58 + b, body)
	_rivet(-15 + lean, -38 + b, body)
	_rivet(13 + lean, -38 + b, body)
	# head and the big eye
	_pod(-9 + lean * 2, -73 + b, 19, 13, body if p.hurt else [body[0], body[0], body[1], body[2], body[3]])
	var eye_c: Color = RED[2] if p.eye == "red" else (STEEL[1] if p.eye == "off" else trim[2])
	_disc(4 + lean * 2, -67 + b, 3, eye_c)
	if p.eye != "off":
		_px(3 + lean * 2, -68 + b, Color.WHITE)
	if p.eye == "red":
		_disc(4, -67 + b, 1, RED[4])
	# antenna
	_rect(-5 + lean * 2, -77 + b, 1, 4, STEEL[3])
	_px(-5 + lean * 2, -78 + b, trim[3])


func _robot_fist_arm(p: Dictionary, body: Array, trim: Array) -> void:
	var b: int = p.bob
	if p.hurt:
		_block(8, -62 + b, 8, 12, body)
		_block(7, -71 + b, 12, 11, trim)
		return
	var a: int = p.arm
	_block(8, -52 + b, 16 + a, 8, [body[0], body[0], body[1], body[2], body[3]])
	_block(21 + a, -55 + b, 13, 13, trim)
	_rect(23 + a, -50 + b, 9, 1, trim[1])


func _scrapper_frame(anim: String, i: int, count: int) -> void:
	var p := _robot_pose(anim, i, count)
	# far arm stub
	_block(-24, -55 + p.bob, 8, 18, [GREEN[0], GREEN[0], GREEN[1], GREEN[2], GREEN[3]])
	_robot_legs(p, GREEN)
	_robot_body(p, GREEN, LIME)
	# a dent and some rust on the scrappy one
	_rect(-6, -55 + p.bob, 3, 2, GREEN[1])
	_px(8, -35 + p.bob, Color("8a4220"))
	_px(9, -34 + p.bob, Color("8a4220"))
	_robot_fist_arm(p, GREEN, LIME)


## Hopper: an orange Scrapper on big spring legs (it crouches before it leaps).
func _hopper_frame(anim: String, i: int, count: int) -> void:
	var p := _robot_pose(anim, i, count)
	if anim == "windup":
		p.bob = 5            # crouched low, about to spring
	elif anim == "strike":
		p.bob = -6           # stretched out in the air
		p.arm = 14
	var b: int = p.bob
	_block(-24, -55 + b, 8, 18, [FIRE[0], FIRE[0], FIRE[1], FIRE[2], FIRE[3]])
	# spring legs: coils between the hips and big flat feet
	for leg in [[-13 + p.dx, p.lift_b, STEEL_DARK], [3 - p.dx, p.lift_f, STEEL]]:
		var lx: int = leg[0]
		var lift: int = leg[1]
		var top := -27 + b
		var coil_h := (-5 - lift) - top + 1
		for k in int(coil_h / 3):
			_rect(lx + (k % 2), top + k * 3, 10, 2, leg[2][3] if k % 2 == 0 else leg[2][1])
		_block(lx - 3, -5 - lift, 16, 5, FIRE)
	_robot_body(p, FIRE, GOLD)
	_rect(-17, -58 + b, 3, 6, GOLD[2])   # racing stripes
	_rect(-12, -58 + b, 3, 6, GOLD[2])
	_robot_fist_arm(p, FIRE, GOLD)


## Sniper: a sandy Gunner with a long rifle and a red scope.
func _sniper_frame(anim: String, i: int, count: int) -> void:
	var p := _robot_pose(anim, i, count)
	var b: int = p.bob
	_block(-24, -55 + b, 8, 18, [SAND[0], SAND[0], SAND[1], SAND[2], SAND[3]])
	_robot_legs(p, SAND)
	_robot_body(p, SAND, RED)
	if p.hurt:
		_block(6, -64 + b, 30, 7, STEEL)
		return
	var a: int = p.arm
	_block(4 + a, -52 + b, 46, 6, STEEL)            # long barrel
	_rect(6 + a, -49 + b, 42, 1, STEEL[1])
	_block(48 + a, -54 + b, 5, 10, STEEL_DARK)      # muzzle brake
	_block(14 + a, -59 + b, 14, 6, STEEL_DARK)      # scope
	_disc(27 + a, -56 + b, 2, RED[2])
	var muzzle := Vector2(54 + a, -49 + b)
	if p.glow > 0:
		_disc(muzzle.x, muzzle.y, maxf(1.0, p.glow - 2.0), RED[3])
	if p.flash:
		for k in 12:
			_rect(muzzle.x + k, muzzle.y - (5 - k / 3), 1, (5 - k / 3) * 2 + 1, Color(1.0, 0.85, 0.3) if k > 2 else Color(1.0, 0.97, 0.8))


## Mortar: a stocky army-green robot with a bomb tube on its back.
func _mortar_frame(anim: String, i: int, count: int) -> void:
	sc = 1.15
	var p := _robot_pose(anim, i, count)
	var b: int = p.bob
	# the tube, angled up and forward over its shoulder
	for k in 7:
		_block(-20 + k * 3, -66 + b - k * 4, 9, 9, STEEL_DARK if k < 6 else STEEL)
	if p.flash:
		_disc(2, -96 + b, 6, Color(1.0, 0.85, 0.3))
		_disc(2, -96 + b, 3, Color(1.0, 0.97, 0.8))
	elif p.glow > 0:
		_disc(2, -92 + b, 2, GOLD[3])
	_block(-25, -56 + b, 9, 20, [ARMY[0], ARMY[0], ARMY[1], ARMY[2], ARMY[3]])
	_robot_legs(p, ARMY)
	_robot_body(p, ARMY, GOLD)
	_block(-8, -40 + b, 16, 7, STEEL_DARK)     # ammo belt
	for k in 4:
		_rect(-7 + k * 4, -38 + b, 2, 3, GOLD[2])
	_robot_fist_arm(p, ARMY, GOLD)


func _gunner_frame(anim: String, i: int, count: int) -> void:
	var p := _robot_pose(anim, i, count)
	var b: int = p.bob
	_block(-24, -55 + b, 8, 18, [BLUE[0], BLUE[0], BLUE[1], BLUE[2], BLUE[3]])
	_robot_legs(p, BLUE)
	_robot_body(p, BLUE, ICE)
	# shoulder-mounted blaster arm
	if p.hurt:
		_block(6, -64 + b, 24, 8, STEEL)
		return
	var a: int = p.arm
	_block(6 + a, -53 + b, 28, 9, STEEL)
	_rect(8 + a, -49 + b, 24, 1, STEEL[1])
	_block(32 + a, -56 + b, 8, 15, STEEL_DARK)
	_block(14 + a, -57 + b, 10, 5, ICE)          # power cell
	var muzzle := Vector2(42 + a, -49 + b)
	if p.glow > 0:
		_disc(muzzle.x, muzzle.y, p.glow, Color(1.0, 0.45, 0.3))
		_disc(muzzle.x, muzzle.y, maxf(1.0, p.glow - 2.0), Color(1.0, 0.9, 0.7))
	if p.flash:
		for k in 14:
			_rect(muzzle.x + k, muzzle.y - (7 - k / 2), 1, (7 - k / 2) * 2 + 1, Color(1.0, 0.85, 0.3) if k > 3 else Color(1.0, 0.97, 0.8))


func _bruiser_frame(anim: String, i: int, count: int) -> void:
	sc = 1.3
	var p := _robot_pose(anim, i, count)
	var b: int = p.bob
	_block(-25, -56 + b, 9, 20, [PURPLE[0], PURPLE[0], PURPLE[1], PURPLE[2], PURPLE[3]])
	_robot_legs(p, PURPLE)
	_robot_body(p, PURPLE, PINK)
	# big shoulder pads and a belly plate
	_block(-23, -64 + b, 14, 11, STEEL)
	_block(9, -64 + b, 14, 11, STEEL)
	_rivet(-21, -62 + b, STEEL)
	_rivet(11, -62 + b, STEEL)
	_block(-8, -40 + b, 16, 8, STEEL_DARK)
	_robot_fist_arm(p, PURPLE, PINK)


# ---------------------------------------------------------------- the loot box chest
# A hovering sci-fi treasure chest: steel body with gold corner caps, cyan light
# strips, a glowing hex lock and two little thrusters. The rarity colour is not
# painted in: the menu draws a coloured glow and light rays around it.

func _chest_frame(anim: String, i: int, _count: int) -> void:
	var lit := anim == "glow" or anim == "open"
	var strip: Color = VISOR[4] if lit else VISOR[2]
	if anim == "glow" and i == 1:
		strip = Color("fffbe0")
	var open_t := float(i + 1) / 4.0 if anim == "open" else 0.0
	# thrusters and their flames
	_pod(-24, -6, 11, 5, STEEL_DARK)
	_pod(13, -6, 11, 5, STEEL_DARK)
	for x in [-21, -17, 16, 20]:
		_px(x, -1, VISOR[3])
		_px(x, 0, VISOR[2])
	# body
	_block(-28, -32, 56, 27, STEEL)
	_block(-28, -32, 9, 27, STEEL_DARK)
	_block(19, -32, 9, 27, STEEL_DARK)
	_rect(-19, -30, 38, 1, STEEL[3])
	for y in [-27, -11]:
		_rivet(-25, y, STEEL)
		_rivet(23, y, STEEL)
	# light strips across the front
	_rect(-18, -24, 11, 2, strip)
	_rect(7, -24, 11, 2, strip)
	_rect(-18, -11, 36, 2, strip)
	_rect(-18, -9, 36, 1, VISOR[1])
	# the hex lock
	_disc(0, -19, 6, STEEL_DARK[1])
	_disc(0, -19, 5, GOLD[1])
	_disc(0, -19, 4, GOLD[2])
	_disc(0, -19, 2, strip if lit else VISOR[1])
	_px(-2, -22, GOLD[4])
	# gold corner caps
	for c in [Vector2(-29, -33), Vector2(22, -33), Vector2(-29, -11), Vector2(22, -11)]:
		_block(c.x, c.y, 7, 7, GOLD)
	if anim != "open":
		_chest_lid(-43, 10, strip, lit)
		if lit:
			_rect(-26, -33, 52, 1, strip)   # light leaking out of the seam
		return
	# open: a dark mouth full of light, the lid swung up and back
	_rect(-25, -35, 50, 3, Color("2a2440"))
	var lift := open_t * 16.0
	var lid_h := maxf(10.0 - open_t * 7.0, 3.0)
	var lid_y := -35.0 - lift - lid_h
	var beam := Color(1.0, 0.97, 0.75, 0.25 + open_t * 0.2)   # see-through, so it gets no outline
	for y in range(int(lid_y) - 6, -34):
		var spread := (float(-34 - y) / maxf(-34.0 - lid_y, 1.0)) * 5.0 * open_t
		_rect(-22 - spread, y, 44 + spread * 2.0, 1, beam)
	_rect(-22, -35, 44, 2, Color("fff6c8"))
	_chest_lid(lid_y, lid_h, strip, true)
	if lid_h < 9.0:
		_rect(-27, lid_y + lid_h, 54, 1, STEEL_DARK[1])   # the lid's underside


func _chest_lid(y: float, h: float, strip: Color, lit: bool) -> void:
	_block(-30, y, 60, h, STEEL)
	_rect(-30, y + h - 3, 60, 2, GOLD[2])
	_rect(-30, y + h - 3, 60, 1, GOLD[3])
	if h >= 7.0:
		_rect(-20, y + 3, 40, 1, strip)
		_block(-6, y - 2, 12, 3, GOLD)          # carry handle
		_px(0, y + 4, VISOR[4] if lit else VISOR[3])


# ---------------------------------------------------------------- DREADFERNO
# The first friendly Riftborn, a kaiju drawn by the designer: a hunched, two-legged
# beast with a long neck and big toothed jaws, a red eye with a flame over it, a mane
# of red and yellow fire down its back, very long arms that end in flaming claws,
# flaming toes and a long tail that curls up at the tip. Painted from shapes (discs,
# limbs, polygons), then shaded like the mechs; the fire is painted last into `post`,
# so it stays bright and has no outline, like the scribbled fire on the drawing.

const DREAD_HIDE := [Color("120c0e"), Color("2a1c1c"), Color("46302c"), Color("624640"), Color("886252")]
const DREAD_FAR := Color("2e1e1e")
const DREAD_BELLY := Color("5a403a")
const DREAD_CLAW := Color("cbb894")
const DREAD_TOOTH := Color("f2ecdc")
const FLAME_RED := Color("c01e18")
const FLAME_DEEP := Color("7e0e0c")
const FLAME_ORANGE := Color("f2601a")
const FLAME_YELLOW := Color("ffc83a")
const FLAME_CORE := Color("fff2a8")


## The colours _paint_dread uses now (Dreadferno's, or Dreadblaze's darker hide).
var dh: Array = DREAD_HIDE
var dfar: Color = DREAD_FAR
var dbelly: Color = DREAD_BELLY
var blaze := false


func _dread_frame(anim: String, i: int, count: int) -> void:
	_paint_dread(_creature_pose(anim, i, count))


# ---------------------------------------------------------------- DREADBLAZE (Dreadferno evolved)
# The designer's drawing of Dreadferno's evolution: the same hunched beast, but bigger and
# near-black, with a crest of flaming spikes on its head, hands and feet wrapped in fire,
# and a HUGE mane of red, orange and yellow fire running from its shoulders all the way
# down a long, low, sweeping tail. Painted on Dreadferno's skeleton (so the poses and the
# head match), on a roomier canvas (sprite_defs "paint"), then blown up 1.25x.
const BLAZE_HIDE := [Color("0a0608"), Color("1a1012"), Color("2c1c1c"), Color("44302a"), Color("62443a")]
const BLAZE_TAIL := [Vector2(-26, -60), Vector2(-60, -40), Vector2(-94, -24), Vector2(-116, -20)]
## The crest's spikes on the head: [root, tip] from the head point (like _dread_head's points).
const BLAZE_CREST := [[Vector2(-4, -6), Vector2(-16, -26)], [Vector2(2, -9), Vector2(-8, -32)],
	[Vector2(8, -11), Vector2(1, -31)], [Vector2(14, -11), Vector2(10, -26)]]


func _blaze_frame(anim: String, i: int, count: int) -> void:
	dh = BLAZE_HIDE
	dfar = Color("1e1214")
	dbelly = Color("3a2622")
	blaze = true
	_paint_dread(_creature_pose(anim, i, count))
	dh = DREAD_HIDE
	dfar = DREAD_FAR
	dbelly = DREAD_BELLY
	blaze = false


## The pose of a friendly Riftborn frame (Dreadferno, Shivertail, Voltwing share it).
func _creature_pose(anim: String, i: int, count: int) -> Dictionary:
	var p := {"b": 0, "lean": 0, "near_dx": 0, "near_lift": 0, "far_dx": 0, "far_lift": 0, "tuck": 0,
		"near": "rest", "nr": 0, "far": "rest", "fr": 0, "jaw": 0.0, "sway": 0.0, "flick": i, "hot": 0, "pitch": 0.0}
	match anim:
		"idle":
			p.b = [0, 0, 1, 1][i]
			p.sway = [0.0, 1.0, 2.0, 1.0][i]
		"walk":
			var ph := TAU * float(i) / float(count)
			p.near_dx = int(round(sin(ph) * 10.0))
			p.far_dx = -p.near_dx
			p.near_lift = maxi(0, int(round(cos(ph) * 5.0)))
			p.far_lift = maxi(0, int(round(-cos(ph) * 5.0)))
			p.b = -int(round(absf(sin(ph)) * 2.0))
			p.sway = sin(ph) * 3.0
		"jump":
			p.tuck = 8 if i == 0 else 4
			p.near_lift = p.tuck
			p.far_lift = p.tuck + 2
			p.near_dx = 4
			p.far_dx = -3
			p.sway = -3.0
		"jab":
			p.near = "slash"
			p.nr = [4, 52, 26][i]
			p.hot = 1 if i > 0 else 0
		"jab2":
			p.far = "slash"
			p.fr = [6, 54, 26][i]
			p.near = "guard"
			p.hot = 1 if i > 0 else 0
		"upper":
			p.near = "rake"
			p.far = "rake"
			p.nr = [2, 50, 34][i]
			p.fr = [0, 40, 30][i]
			p.jaw = [0.0, 0.3, 0.15][i]
			p.hot = 1 if i > 0 else 0
		"hurt":
			p.lean = [-5, -4, -2][i % 3]
			p.b = [3, 2, 1][i % 3]
			p.near = "flinch"
			p.far = "flinch"
			p.jaw = 0.35
		_ when anim.begins_with("breath") and anim.ends_with("_walk"):
			# breathing on the move: the walk's legs and bob, with the breath pose's head and arm
			var ph := TAU * float(i) / float(count)
			p.near_dx = int(round(sin(ph) * 10.0))
			p.far_dx = -p.near_dx
			p.near_lift = maxi(0, int(round(cos(ph) * 5.0)))
			p.far_lift = maxi(0, int(round(-cos(ph) * 5.0)))
			p.b = -int(round(absf(sin(ph)) * 2.0))
			p.sway = sin(ph) * 3.0
			p.jaw = [0.45, 0.6][i % 2]
			p.near = "guard"
			p.lean = 3
			p.pitch = deg_to_rad(Defs.BREATH_PITCH[anim.trim_suffix("_walk")])
		_ when anim.begins_with("breath"):
			# the breath poses: the head turned to where the fire goes (Defs.BREATH_PITCH)
			p.jaw = [0.45, 0.6][i]
			p.near = "guard"
			p.lean = 3
			p.sway = [1.0, -1.0][i]
			p.pitch = deg_to_rad(Defs.BREATH_PITCH[anim])
	p["anim"] = anim
	p["i"] = i
	return p


func _paint_dread(p: Dictionary) -> void:
	var b: float = p.b
	var lean: float = p.lean
	var hide: Color = dh[2]
	# the tail first (behind everything): sweeps back and down, then rises and curls up
	var sw: float = p.sway
	var t0 := Vector2(-26, -60 + b)
	var t1 := Vector2(-62, -36 + b)
	var t2 := Vector2(-104, -44 + b + sw)
	var t3 := Vector2(-100, -78 + b + sw * 1.5)
	if blaze:   # Dreadblaze: a long, low tail sweeping out behind (no curl), under a river of fire
		t1 = BLAZE_TAIL[1] + Vector2(0, b)
		t2 = BLAZE_TAIL[2] + Vector2(0, b + sw)
		t3 = BLAZE_TAIL[3] + Vector2(0, b + sw * 1.5)
	var last := t0
	for k in 41:
		var t := k / 40.0
		var q := t0 * pow(1 - t, 3) + t1 * 3 * pow(1 - t, 2) * t + t2 * 3 * (1 - t) * t * t + t3 * pow(t, 3)
		_disc(q.x, q.y, lerpf(15.0 if blaze else 14.0, 4.0 if blaze else 5.0, t), hide)
		last = q
	if not blaze:
		var cc := last + Vector2(9, -5)
		var a0 := atan2(last.y - cc.y, last.x - cc.x)
		for k in 25:
			var t := k / 24.0
			var r := lerpf(10.0, 3.0, t)
			var a := a0 + t * PI * 1.5
			_disc(cc.x + cos(a) * r, cc.y + sin(a) * r, lerpf(5.0, 2.0, t), hide)

	# the far arm and leg (darker, behind the body)
	_dread_arm(p.far, p.fr, Vector2(18 + lean, -76 + b), dfar, false)
	_dread_leg(-14 + p.far_dx, p.far_lift, p.tuck, b, dfar, false)

	# the body: a big hunched barrel, the front raised, a paler belly
	_ellipse(Vector2(4 + lean * 0.5, -70 + b), 34, 21, -0.32, hide)
	_ellipse(Vector2(10 + lean * 0.5, -60 + b), 22, 9, -0.25, dbelly)
	# neck and head
	var pitch: float = p.pitch
	# the neck stretches up a little when it looks up, and dips when it looks down
	var hd := Vector2(44 + lean * 1.5 - maxf(pitch, 0.0) * 5.0, -98 + b - absf(lean) * 0.5 - pitch * 6.0)
	_limb(Vector2(22 + lean, -82 + b), hd + Vector2(0, 2), 12, 9, hide)
	_dread_head(hd, p.jaw, pitch)
	if blaze:   # a crest of dark spikes standing up off the back of its skull (flames on their tips later)
		for s in BLAZE_CREST:
			var base_a: Vector2 = hd + (s[0] as Vector2).rotated(-pitch)
			var tip_a: Vector2 = hd + (s[1] as Vector2).rotated(-pitch)
			var side := (tip_a - base_a).orthogonal().normalized() * 4.5
			_poly([base_a - side, tip_a, base_a + side], dh[1])

	# near leg and arm
	_dread_leg(-4 + p.near_dx, p.near_lift, p.tuck, b, hide, true)
	_dread_arm(p.near, p.nr, Vector2(26 + lean, -74 + b), hide, true)

	# FIRE (painted last, bright): the mane down the back, the flame over the eye
	var s0 := Vector2(-30 + lean * 0.5, -64 + b)
	var s1 := Vector2(-8 + lean, -100 + b)
	var s2 := Vector2(30 + lean, -92 + b)
	var fl: int = p.flick
	if blaze:
		# the river of fire down the long tail first (so the back's mane overlaps it): tall at
		# the hip, shrinking to the tip, every tongue swept back
		for k in 15:
			var t := k / 14.0
			var q: Vector2 = t0 * pow(1 - t, 3) + t1 * 3 * pow(1 - t, 2) * t + t2 * 3 * (1 - t) * t * t + t3 * pow(t, 3)
			var h := lerpf(30.0, 9.0, t) + 4.0 * sin(fl * 1.9 + k * 2.1)
			_flame(q + Vector2(0, 2), Vector2(-0.9 * h, -h), lerpf(13.0, 6.0, t))
	for k in 11:
		var t := k / 10.0
		var base := s0 * (1 - t) * (1 - t) + s1 * 2 * (1 - t) * t + s2 * t * t
		var h := 14.0 + 16.0 * sin(PI * minf(t * 1.15, 1.0)) + 3.0 * sin(fl * 1.7 + k * 2.3)
		if blaze:
			h *= 1.6
		_flame(base + Vector2(0, 3), Vector2(-0.6 * h, -h), 13.0 if blaze else 10.0)
	if blaze:
		# flames on the crest's spike tips, a hotter flame over the eye
		for s in BLAZE_CREST:
			var tip_a: Vector2 = hd + (s[1] as Vector2).rotated(-pitch)
			_flame(tip_a + Vector2(0, 2), Vector2(-3 + (fl % 3), -9 - (fl % 2) * 2), 6.0)
		_flame(hd + Vector2(13, -10).rotated(-pitch), Vector2(-2 + (fl % 2), -18), 9.0)
	else:
		# a few smaller flames running onto the top of the tail
		for k in 3:
			_flame(Vector2(-36 - k * 9, -58 + b + k * 2), Vector2(-8 + k, -10 + k * 2), 6.0)
		_flame(hd + Vector2(13, -10).rotated(-pitch), Vector2(-2 + (fl % 2), -15), 7.0)
	# glowing cracks in the hide
	for c in [[Vector2(-14, -72), Vector2(-4, -66), Vector2(2, -69)], [Vector2(6, -80), Vector2(14, -76)],
			[Vector2(-20, -62), Vector2(-12, -58)]]:
		for k in c.size() - 1:
			_fline(c[k] + Vector2(lean * 0.5, b), c[k + 1] + Vector2(lean * 0.5, b), FLAME_ORANGE)
	# flaming claws and toes
	_claw_fire(p.near, p.nr, Vector2(26 + lean, -74 + b), p.hot, fl)
	_claw_fire(p.far, p.fr, Vector2(18 + lean, -76 + b), p.hot, fl + 1)
	# fire in the open mouth
	if p.jaw > 0.4:
		_fdisc(hd + Vector2(24, 3).rotated(-pitch), 3.0, FLAME_YELLOW)
		_fdisc(hd + Vector2(26, 3).rotated(-pitch), 1.6, FLAME_CORE)


## The head: a long skull with a heavy brow, a row of teeth, a red eye and a jaw that
## swings open (ang in radians) for the fire breath. pitch (radians, up is positive)
## turns the whole head about the neck, so the breath poses look where the fire goes.
func _dread_head(hd: Vector2, ang: float, pitch: float = 0.0) -> void:
	var hide: Color = dh[2]
	var at := func(v: Vector2) -> Vector2: return hd + v.rotated(-pitch)
	# lower jaw first, swung down from its hinge
	var jaw := [Vector2(0, 0), Vector2(27, 0), Vector2(26, 4), Vector2(8, 8), Vector2(-3, 5)]
	var pts := []
	for v in jaw:
		pts.append(at.call(Vector2(1, 1) + (v as Vector2).rotated(ang)))
	_poly(pts, dh[1])
	for k in 6:
		for dy in [1, 2]:
			var tp: Vector2 = at.call(Vector2(1, 1) + Vector2(7 + k * 3.5, 0).rotated(ang) + Vector2(0, -dy))
			_px(tp.x, tp.y, DREAD_TOOTH)
	# skull and snout
	var skull := []
	for v in [Vector2(-6, -6), Vector2(6, -12), Vector2(20, -11), Vector2(30, -6), Vector2(32, -1), Vector2(30, 1),
			Vector2(0, 2), Vector2(-7, -1)]:
		skull.append(at.call(v))
	_poly(skull, hide)
	var brow := []
	for v in [Vector2(4, -11), Vector2(18, -13), Vector2(22, -9), Vector2(8, -8)]:
		brow.append(at.call(v))
	_poly(brow, dh[3])  # brow ridge
	for k in 7:
		var x := 6.0 + k * 3.6
		for v in [Vector2(x, 2), Vector2(x, 3), Vector2(x + 1, 2)]:
			var tp: Vector2 = at.call(v)
			_px(tp.x, tp.y, DREAD_TOOTH)
	var nose: Vector2 = at.call(Vector2(28, -4))
	_px(nose.x, nose.y, dh[0])     # nostril
	# the red eye (glows in the game: Sprites.eye_point finds its red pixels)
	var eye: Vector2 = at.call(Vector2(14, -6))
	_disc(eye.x, eye.y, 2.2, Color("ff2a1a"))
	_px(eye.x + 1, eye.y, Color("2a0404"))


## A long arm: shoulder, elbow, a wrist far out in front, and three hooked claws.
## mode: rest (claws hanging), slash (swiped forward by r), rake (swept up and
## forward by r), guard (pulled in), flinch (thrown up).
func _dread_arm(mode: String, r: float, sh: Vector2, col: Color, near: bool) -> void:
	var w := _wrist(mode, r, sh)
	var el := _elbow(mode, r, sh, w)
	_disc(sh.x, sh.y, 8.0, col)
	_limb(sh, el, 7.0, 6.0, col)
	_limb(el, w, 6.0, 4.5, col)
	_disc(w.x, w.y, 5.0, col)
	var claw := DREAD_CLAW if near else DREAD_CLAW.darkened(0.35)
	for k in 3:
		var dirs := _claw_dirs(mode)
		var d: Vector2 = dirs[k]
		var root := w + Vector2(2, k * 1.5 - 1).rotated(d.angle() - PI * 0.5) * 0.6
		_limb(root, root + d * 12.0, 2.2, 1.0, claw)


func _wrist(mode: String, r: float, sh: Vector2) -> Vector2:
	match mode:
		"slash":
			return Vector2(sh.x + 18 + r, sh.y + 6 - r * 0.08)
		"rake":
			return Vector2(sh.x + 16 + r * 0.8, sh.y + 10 - r * 0.55)
		"guard":
			return Vector2(sh.x + 22, sh.y + 2)
		"flinch":
			return Vector2(sh.x + 10, sh.y - 16)
	return Vector2(sh.x + 44, sh.y + 22)


func _elbow(mode: String, r: float, sh: Vector2, w: Vector2) -> Vector2:
	match mode:
		"slash", "rake":
			return sh.lerp(w, 0.45) + Vector2(0, 6 - r * 0.05)
		"guard":
			return sh + Vector2(10, 14)
		"flinch":
			return sh + Vector2(10, 2)
	return sh + Vector2(18, 14)


## Which way the three claws point (length 1).
func _claw_dirs(mode: String) -> Array:
	match mode:
		"slash":
			return [Vector2(1, -0.25).normalized(), Vector2(1, 0.1).normalized(), Vector2(0.9, 0.45).normalized()]
		"rake":
			return [Vector2(0.55, -1).normalized(), Vector2(0.85, -0.7).normalized(), Vector2(1, -0.3).normalized()]
		"guard":
			return [Vector2(0.6, -0.8).normalized(), Vector2(0.9, -0.3).normalized(), Vector2(1, 0.2).normalized()]
		"flinch":
			return [Vector2(-0.2, -1).normalized(), Vector2(0.2, -1).normalized(), Vector2(0.6, -0.8).normalized()]
	return [Vector2(0.35, 1).normalized(), Vector2(0.15, 1).normalized(), Vector2(-0.1, 1).normalized()]


## Flames round the claws (bigger and hotter while striking).
func _claw_fire(mode: String, r: float, sh: Vector2, hot: int, fl: int) -> void:
	var w := _wrist(mode, r, sh)
	var dirs := _claw_dirs(mode)
	var size := 1.6 if hot > 0 and (mode == "slash" or mode == "rake") else 1.0
	if blaze:   # Dreadblaze's whole hand is wrapped in fire
		size *= 1.5
		_flame(w + Vector2(-2, 2), Vector2(-4 + fl % 3, -12), 9.0)
	for k in 3:
		var tip: Vector2 = w + (dirs[k] as Vector2) * 10.0
		_flame(tip, Vector2(-2 + (fl + k) % 3, -9 - (fl + k * 2) % 4) * size, 5.0 * size)


## A leg like a big bird's: thick thigh, knee forward, shin back, then a long foot with
## three clawed toes in flames.
func _dread_leg(x: float, lift: float, tuck: int, b: float, col: Color, near: bool) -> void:
	var hip := Vector2(x, -56 + b)
	var knee := Vector2(x + 13 + tuck * 0.6, -32 - lift * 0.6 - tuck)
	var ankle := Vector2(x + 2 - tuck * 0.4, -9 - lift - tuck * 0.5)
	var toe := ankle + Vector2(15, 8)
	_disc(hip.x + 1, hip.y + 2, 14.0, col)
	_limb(hip, knee, 12.0, 7.0, col)
	_limb(knee, ankle, 6.0, 4.0, col)
	_limb(ankle, toe, 4.0, 2.5, col)
	var claw := DREAD_CLAW if near else DREAD_CLAW.darkened(0.35)
	for k in 3:
		var tp := toe + Vector2(-k * 5, 0)
		_limb(tp + Vector2(0, -1), tp + Vector2(4, 0), 1.6, 0.8, claw)
	# flaming toes (fire painted on top later would hide the outline, so mark them now)
	for k in 3:
		_flame(toe + Vector2(-k * 5 - 2, -1), Vector2(-3, -7 - (k % 2) * 2) * (1.7 if blaze else 1.0), 6.0 if blaze else 4.0)


# ---- shape tools for Dreadferno

func _limb(a: Vector2, b: Vector2, ra: float, rb: float, c: Color) -> void:
	var n := maxi(int(a.distance_to(b)), 1)
	for k in n + 1:
		var t := float(k) / n
		var q := a.lerp(b, t)
		_disc(q.x, q.y, lerpf(ra, rb, t), c)


func _ellipse(c: Vector2, rx: float, ry: float, ang: float, col: Color) -> void:
	var pts := []
	for k in 32:
		var a := TAU * k / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(ang))
	_poly(pts, col)


func _poly(pts: Array, c: Color) -> void:
	var poly := PackedVector2Array(pts)
	var r := Rect2(poly[0], Vector2.ZERO)
	for v in poly:
		r = r.expand(v)
	for y in range(int(floor(r.position.y)), int(ceil(r.end.y)) + 1):
		for x in range(int(floor(r.position.x)), int(ceil(r.end.x)) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x, y), poly):
				_px(x, y, c)


## Fire pixels (painted after the shading and the outline).
func _fpx(x: float, y: float, c: Color) -> void:
	post[Vector2i(ox + int(round(x)), oy + int(round(y)))] = c


func _fdisc(c: Vector2, r: float, col: Color) -> void:
	for y in range(int(-r), int(r) + 1):
		for x in range(int(-r), int(r) + 1):
			if x * x + y * y <= r * r + 0.5:
				_fpx(c.x + x, c.y + y, col)


func _fline(a: Vector2, b: Vector2, col: Color) -> void:
	var n := maxi(int(a.distance_to(b)), 1)
	for k in n + 1:
		var q := a.lerp(b, float(k) / n)
		_fpx(q.x, q.y, col)


func _fpoly(pts: Array, c: Color) -> void:
	var poly := PackedVector2Array(pts)
	var r := Rect2(poly[0], Vector2.ZERO)
	for v in poly:
		r = r.expand(v)
	for y in range(int(floor(r.position.y)), int(ceil(r.end.y)) + 1):
		for x in range(int(floor(r.position.x)), int(ceil(r.end.x)) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x, y), poly):
				_fpx(x, y, c)


## One tongue of flame from `base`, reaching out along `reach`, `w` wide at the root:
## deep red outside, then orange, yellow and a pale core at the root, with darker red
## streaks running up it like the scribbled fire on the drawing.
func _flame(base: Vector2, reach: Vector2, w: float) -> void:
	var side := Vector2(-reach.y, reach.x).normalized()
	var layers := [[1.0, 1.0, FLAME_RED], [0.72, 0.68, FLAME_ORANGE], [0.45, 0.4, FLAME_YELLOW], [0.22, 0.18, FLAME_CORE]]
	for L in layers:
		var ww: float = w * 0.5 * L[0]
		var tip: Vector2 = base + reach * L[1]
		var mid: Vector2 = base + reach * L[1] * 0.45 + side * ww * 0.25
		_fpoly([base - side * ww, mid - side * ww * 0.8, tip, mid + side * ww * 0.9, base + side * ww], L[2])
	_fline(base + side * w * 0.2, base + reach * 0.8 + side * w * 0.1, FLAME_DEEP)
	_fline(base - side * w * 0.25, base + reach * 0.6 - side * w * 0.2, FLAME_DEEP)


# ---------------------------------------------------------------- SHIVERTAIL and VOLTWING
# Two more friendly Riftborn, built on Dreadferno's skeleton (same poses, and the head in
# the same place so the breath comes out of the jaws where player.mouth_offset expects).
# SHIVERTAIL: a lean frost raptor from Frostbite Harbour. Deep blue hide with a pale belly,
# a long whip of a tail tipped with a crystal, a ridge of ice crystals down its back, a
# crystal crest behind its narrow head, icy cyan eyes and short, quick clawed arms.
# VOLTWING: a storm creature from Stormreach. Slate-dark hide with glowing yellow lightning
# stripes, two swept-back horns, big bat-like wings (folded on the ground, spread wide in the
# air: it glides), and a tail ending in a zig-zag lightning fin.

const SHIVER_HIDE := [Color("0c1628"), Color("1a2e50"), Color("2c4e82"), Color("4c7cb4"), Color("8ab8e4")]
const SHIVER_BELLY := Color("a8c8e8")
const SHIVER_EYE := Color("7ff0ff")
const VOLT_HIDE := [Color("0a0c16"), Color("181c2c"), Color("2a3046"), Color("434c6a"), Color("6c7898")]
const VOLT_BELLY := Color("3e4460")
const VOLT_WING := Color("202a44")
const VOLT_BONE := Color("56628a")
const VOLT_YELLOW := Color("ffd83a")
const VOLT_HOT := Color("fff6b0")
const VOLT_EYE := Color("ffe84a")
const ALLY_CLAW := {"shivertail": Color("e4f2ff"), "voltwing": Color("e8dca0")}


func _ally_frame(anim: String, i: int, count: int, who: String) -> void:
	_paint_ally(_creature_pose(anim, i, count), who)


func _paint_ally(p: Dictionary, who: String) -> void:
	var frost := who == "shivertail"
	var hide_r: Array = SHIVER_HIDE if frost else VOLT_HIDE
	var hide: Color = hide_r[2]
	var far_c: Color = hide_r[1]
	var b: float = p.b
	var lean: float = p.lean
	var sw: float = p.sway
	var air: bool = p.anim == "jump"

	# Voltwing's wings: behind everything. Folded back on the ground, spread in the air.
	if not frost:
		_volt_wing(Vector2(6 + lean, -86 + b), air, p.i, true)
		_volt_wing(Vector2(-2 + lean, -84 + b), air, p.i, false)

	# the tail
	var t0 := Vector2(-22, -58 + b)
	var t1 := Vector2(-56, -50 + b)
	var t2 := Vector2(-90, -50 + b + sw)
	var t3 := Vector2(-104, -62 + b + sw * 1.6) if frost else Vector2(-98, -70 + b + sw * 1.4)
	var last := t0
	var prev := t0
	for k in 41:
		var t := k / 40.0
		var q := t0 * pow(1 - t, 3) + t1 * 3 * pow(1 - t, 2) * t + t2 * 3 * (1 - t) * t * t + t3 * pow(t, 3)
		_disc(q.x, q.y, lerpf(11.0 if frost else 12.0, 3.0, t), hide)
		prev = last
		last = q
	var tail_dir := (last - prev).normalized()
	if frost:
		# a crystal blade on the tip of the tail
		var tip := last + tail_dir * 14.0
		var side := Vector2(-tail_dir.y, tail_dir.x)
		_poly([last - side * 5.0, tip, last + side * 5.0, last - tail_dir * 4.0], ICE[2])
		_poly([last - side * 3.0, tip - side * 1.0, last], ICE[4])
	else:
		# a zig-zag lightning fin on the tail tip (bright: painted after shading)
		var z := [last, last + Vector2(-6, -8), last + Vector2(0, -10), last + Vector2(-5, -20), last + Vector2(4, -12),
			last + Vector2(-1, -10), last + Vector2(6, -2)]
		_fpoly(z, VOLT_YELLOW)
		_fline(last + Vector2(-3, -8), last + Vector2(-3, -15), VOLT_HOT)

	# far arm and leg
	_ally_arm(p.far, p.fr, Vector2(18 + lean, -74 + b), far_c, false, frost, who)
	_ally_leg(-12 + p.far_dx, p.far_lift, p.tuck, b, far_c, false, who)

	# the body: leaner than Dreadferno's, a paler belly
	_ellipse(Vector2(4 + lean * 0.5, -68 + b), 30 if frost else 32, 17 if frost else 19, -0.34, hide)
	_ellipse(Vector2(10 + lean * 0.5, -60 + b), 19, 7, -0.25, SHIVER_BELLY if frost else VOLT_BELLY)
	# neck and head (the head sits where Dreadferno's does)
	var pitch: float = p.pitch
	var hd := Vector2(44 + lean * 1.5 - maxf(pitch, 0.0) * 5.0, -98 + b - absf(lean) * 0.5 - pitch * 6.0)
	_limb(Vector2(22 + lean, -80 + b), hd + Vector2(0, 2), 9 if frost else 11, 7 if frost else 8, hide)
	_ally_head(hd, p.jaw, pitch, who)

	# near leg and arm
	_ally_leg(-2 + p.near_dx, p.near_lift, p.tuck, b, hide, true, who)
	_ally_arm(p.near, p.nr, Vector2(26 + lean, -72 + b), hide, true, frost, who)

	if frost:
		# a ridge of ice crystals down the back (shaded and outlined like the body)
		var s0 := Vector2(-28 + lean * 0.5, -66 + b)
		var s1 := Vector2(-4 + lean, -92 + b)
		var s2 := Vector2(26 + lean, -86 + b)
		for k in 7:
			var t := (k + 0.5) / 7.0
			var base := s0 * (1 - t) * (1 - t) + s1 * 2 * (1 - t) * t + s2 * t * t
			var h := 8.0 + 9.0 * sin(PI * t)
			var w := 3.5
			_poly([base + Vector2(-w, 2), base + Vector2(-h * 0.45, -h), base + Vector2(w, 2)], ICE[2])
			_poly([base + Vector2(-w * 0.4, 1), base + Vector2(-h * 0.45, -h + 2), base + Vector2(-w, 2)], ICE[4])
		# frost glittering on the claws and toes (bright, unshaded)
		var fl: int = p.flick
		for k in 3:
			_fpx(-2 + p.near_dx + 16 - k * 4, -1 - p.near_lift + (fl + k) % 2, Color(1, 1, 1))
	else:
		# glowing lightning stripes across the hide (bright, unshaded)
		var stripes := [[Vector2(-18, -76), Vector2(-12, -70), Vector2(-16, -64)], [Vector2(-4, -82), Vector2(2, -75), Vector2(-2, -68)],
			[Vector2(10, -84), Vector2(16, -77), Vector2(12, -70)], [Vector2(-34, -58), Vector2(-28, -54)]]
		for st in stripes:
			for k in st.size() - 1:
				_fline(st[k] + Vector2(lean * 0.5, b), st[k + 1] + Vector2(lean * 0.5, b), VOLT_YELLOW)
		# sparks at the claws while striking
		if p.hot > 0:
			var w := _ally_wrist(p.near, p.nr, Vector2(26 + lean, -72 + b), false)
			for k in 3:
				_fline(w + Vector2(4, -2 + k * 3), w + Vector2(10 + k * 2, -6 + k * 4), VOLT_HOT)
		if p.jaw > 0.4:
			_fdisc(hd + Vector2(24, 3).rotated(-pitch), 2.5, VOLT_YELLOW)
			_fdisc(hd + Vector2(25, 3).rotated(-pitch), 1.2, VOLT_HOT)


## Voltwing's wing from the shoulder `sh`: a fan of three long finger bones with dark
## membrane between them. Folded (bones swept back and up) or spread (wide, for gliding).
func _volt_wing(sh: Vector2, spread: bool, i: int, far: bool) -> void:
	var flap := 0.0 if not spread else (0.15 if i == 0 else -0.1)
	var dirs: Array
	var lens: Array
	if spread:
		dirs = [Vector2(-0.25, -1.0), Vector2(-0.8, -0.75), Vector2(-1.0, -0.15)]
		lens = [62.0, 72.0, 64.0]
	else:
		dirs = [Vector2(-0.35, -1.0), Vector2(-0.75, -0.75), Vector2(-1.0, -0.35)]
		lens = [36.0, 44.0, 40.0]
	var off := Vector2(-8, 2) if far else Vector2.ZERO
	var root := sh + off
	var tips := []
	for k in 3:
		tips.append(root + (dirs[k] as Vector2).normalized().rotated(flap) * lens[k])
	var mem := VOLT_WING.darkened(0.3) if far else VOLT_WING
	_poly([root, tips[0], tips[1]], mem)
	_poly([root, tips[1], tips[2]], mem)
	_poly([root, tips[2], root + Vector2(-22, 18)], mem)
	var bone := VOLT_BONE.darkened(0.3) if far else VOLT_BONE
	for k in 3:
		_limb(root, tips[k], 2.5, 1.2, bone)
	if not far:
		# a glowing yellow edge along the wing (bright, unshaded)
		_fline(tips[0], tips[1], VOLT_YELLOW)
		_fline(tips[1], tips[2], VOLT_YELLOW)


## The head: a narrow skull, a jaw that swings open (ang), teeth, an eye, and a crest
## (Shivertail: a fan of ice crystals) or two swept-back horns (Voltwing).
func _ally_head(hd: Vector2, ang: float, pitch: float, who: String) -> void:
	var frost := who == "shivertail"
	var hide_r: Array = SHIVER_HIDE if frost else VOLT_HIDE
	var at := func(v: Vector2) -> Vector2: return hd + v.rotated(-pitch)
	# crest / horns first (behind the skull)
	if frost:
		for c in [[Vector2(-4, -6), Vector2(-16, -16), 4.0], [Vector2(-2, -9), Vector2(-10, -22), 4.0], [Vector2(2, -10), Vector2(-2, -20), 3.0]]:
			var a: Vector2 = at.call(c[0])
			var t: Vector2 = at.call(c[1])
			var side := (t - a).normalized().orthogonal() * float(c[2])
			_poly([a - side, t, a + side], ICE[2])
			_poly([a - side * 0.5, t, a], ICE[4])
	else:
		for c in [[Vector2(2, -9), Vector2(-14, -20)], [Vector2(-2, -6), Vector2(-18, -12)]]:
			_limb(at.call(c[0]), at.call(c[1]), 2.5, 1.0, VOLT_BONE)
			var tp: Vector2 = at.call(c[1])
			_fpx(tp.x, tp.y, VOLT_YELLOW)
	# lower jaw, swung down from its hinge
	var jaw := [Vector2(0, 0), Vector2(26, 0), Vector2(25, 3), Vector2(8, 6), Vector2(-3, 4)]
	var pts := []
	for v in jaw:
		pts.append(at.call(Vector2(1, 1) + (v as Vector2).rotated(ang)))
	_poly(pts, hide_r[1])
	for k in 6:
		var tp: Vector2 = at.call(Vector2(1, 1) + Vector2(7 + k * 3.4, 0).rotated(ang) + Vector2(0, -1))
		_px(tp.x, tp.y, DREAD_TOOTH)
	# skull: narrower and more pointed than Dreadferno's
	var skull := []
	var shape := [Vector2(-6, -5), Vector2(6, -9), Vector2(20, -8), Vector2(30, -4), Vector2(33, -1), Vector2(30, 1),
		Vector2(0, 2), Vector2(-7, -1)]
	if not frost:
		shape = [Vector2(-6, -6), Vector2(6, -11), Vector2(18, -10), Vector2(29, -5), Vector2(31, -1), Vector2(29, 1),
			Vector2(0, 2), Vector2(-7, -1)]
	for v in shape:
		skull.append(at.call(v))
	_poly(skull, hide_r[2])
	_poly([at.call(Vector2(4, -8)), at.call(Vector2(18, -9)), at.call(Vector2(20, -6)), at.call(Vector2(8, -6))], hide_r[3])
	for k in 7:
		var tp: Vector2 = at.call(Vector2(6.0 + k * 3.5, 2))
		_px(tp.x, tp.y, DREAD_TOOTH)
	var nose: Vector2 = at.call(Vector2(29, -3))
	_px(nose.x, nose.y, hide_r[0])
	var eye: Vector2 = at.call(Vector2(14, -5))
	_disc(eye.x, eye.y, 1.8, SHIVER_EYE if frost else VOLT_EYE)
	_px(eye.x + 1, eye.y, Color("04101a") if frost else Color("1a1404"))


## An arm with three claws. Shivertail's are short and quick, Voltwing's longer.
func _ally_arm(mode: String, r: float, sh: Vector2, col: Color, near: bool, short: bool, who: String) -> void:
	var w := _ally_wrist(mode, r, sh, short)
	var el := sh.lerp(w, 0.45) + Vector2(0, 7)
	_disc(sh.x, sh.y, 6.0, col)
	_limb(sh, el, 5.5, 4.5, col)
	_limb(el, w, 4.5, 3.5, col)
	_disc(w.x, w.y, 4.0, col)
	var claw: Color = ALLY_CLAW[who] if near else (ALLY_CLAW[who] as Color).darkened(0.35)
	var dirs := _claw_dirs(mode)
	for k in 3:
		var d: Vector2 = dirs[k]
		var root := w + Vector2(2, k * 1.5 - 1).rotated(d.angle() - PI * 0.5) * 0.6
		_limb(root, root + d * (8.0 if short else 10.0), 1.8, 0.8, claw)


func _ally_wrist(mode: String, r: float, sh: Vector2, short: bool) -> Vector2:
	var full := _wrist(mode, r, sh)
	return sh.lerp(full, 0.72 if short else 0.85)


## A leg like a running bird's: thigh, knee forward, shin back, a long clawed foot.
func _ally_leg(x: float, lift: float, tuck: int, b: float, col: Color, near: bool, who: String) -> void:
	var hip := Vector2(x, -54 + b)
	var knee := Vector2(x + 12 + tuck * 0.6, -32 - lift * 0.6 - tuck)
	var ankle := Vector2(x + 1 - tuck * 0.4, -9 - lift - tuck * 0.5)
	var toe := ankle + Vector2(14, 8)
	_disc(hip.x + 1, hip.y + 2, 11.0, col)
	_limb(hip, knee, 9.0, 5.5, col)
	_limb(knee, ankle, 4.5, 3.5, col)
	_limb(ankle, toe, 3.5, 2.2, col)
	var claw: Color = ALLY_CLAW[who] if near else (ALLY_CLAW[who] as Color).darkened(0.35)
	for k in 3:
		var tp := toe + Vector2(-k * 5, 0)
		_limb(tp + Vector2(0, -1), tp + Vector2(4, 0), 1.5, 0.8, claw)
