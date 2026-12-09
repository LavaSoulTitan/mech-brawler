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


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for id in LOOKS:
		_sheet(LOOKS[id].sheet, _mech_frame.bind(LOOKS[id]))
	for id in BOSS_LOOKS:
		_sheet(id, _boss_frame.bind(BOSS_LOOKS[id][0], BOSS_LOOKS[id][1]))
	_sheet("scrapper", _scrapper_frame)
	_sheet("gunner", _gunner_frame)
	_sheet("bruiser", _bruiser_frame)
	_sheet("chest", _chest_frame)
	print("Sprites painted into ", OUT)
	quit()


# ---------------------------------------------------------------- sheet building

## Paint every frame of a sheet with painter(anim, i, count) and save one PNG strip.
func _sheet(name: String, painter: Callable) -> void:
	var d: Dictionary = Defs.SHEETS[name]
	var total := Defs.total_frames(name)
	var strip := Image.create(d.w * total, d.h, false, Image.FORMAT_RGBA8)
	var n := 0
	for a in d.anims:
		for i in a[1]:
			img = Image.create(d.w, d.h, false, Image.FORMAT_RGBA8)
			ox = d.ox
			oy = d.h - 1
			sc = 1.0
			painter.call(a[0], i, a[1])
			_outline()
			strip.blit_rect(img, Rect2i(0, 0, d.w, d.h), Vector2i(n * d.w, 0))
			n += 1
	strip.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("  ", name, ": ", total, " frames")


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


## Dark outline around everything that has been painted.
func _outline() -> void:
	var w := img.get_width()
	var h := img.get_height()
	var solid := []
	solid.resize(w * h)
	for y in h:
		for x in w:
			solid[y * w + x] = img.get_pixel(x, y).a > 0.5
	for y in h:
		for x in w:
			if solid[y * w + x]:
				continue
			var touch: bool = (x > 0 and solid[y * w + x - 1]) or (x < w - 1 and solid[y * w + x + 1]) \
				or (y > 0 and solid[(y - 1) * w + x]) or (y < h - 1 and solid[(y + 1) * w + x])
			if touch:
				img.set_pixel(x, y, OUTLINE)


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
	"phoenix": {"sheet": "mech_phoenix", "body": RED, "plate": GOLD, "frame": STEEL, "visor": FIRE, "size": 1.1, "extra": "flame"},
	"specter": {"sheet": "mech_specter", "body": BLACK, "plate": PURPLE, "frame": STEEL_DARK, "visor": PINK, "size": 1.05, "extra": "fin"},
	"colossus": {"sheet": "mech_colossus", "body": BRONZE, "plate": STEEL, "frame": STEEL_DARK, "visor": RED, "size": 1.3, "extra": "cannons"},
	"leviathan": {"sheet": "mech_leviathan", "body": OCEAN, "plate": ICE, "frame": STEEL, "visor": VISOR, "size": 1.3, "extra": "dome"},
}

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
	var p := {"bob": 0, "bdx": 0, "blift": 0, "fdx": 0, "flift": 0,
		"near": "rest", "nreach": 0, "far": "rest", "freach": 0, "hurt": false, "tuck": 0}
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
			p.bob = 2
	_paint_rustback(p)


func _paint_rustback(p: Dictionary) -> void:
	var b: int = p.bob
	var lean := -2 if p.hurt else 0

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


# ---------------------------------------------------------------- bosses
# A boss is a huge robot (drawn at sc 1.9) with missile pods and a glowing core.

const BOSS_LOOKS := {
	"boss_wrecker": [RED, STEEL], "boss_volt": [BLUE, ICE], "boss_crusher": [PURPLE, PINK],
	"boss_wrecker2": [BRONZE, RED], "boss_volt2": [TEAL, ICE], "boss_overlord": [BLACK, GOLD],
}


func _boss_frame(anim: String, i: int, count: int, bod: Array, trim: Array) -> void:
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
	_robot_legs(p, bod)
	_robot_body(p, bod, trim)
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
	var p := {"bob": 0, "dx": 0, "lift_b": 0, "lift_f": 0, "arm": 0, "eye": "on", "hurt": false, "glow": 0, "flash": false}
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
			p.arm = [-3, -1][i]
			p.flash = i == 0
		"hurt":
			p.hurt = true
			p.bob = 3
			p.eye = "off"
	return p


func _robot_legs(p: Dictionary, body: Array) -> void:
	_block(-13 + p.dx, -27 - p.lift_b, 10, 23, STEEL_DARK)
	_block(-16 + p.dx, -5 - p.lift_b, 16, 5, body)
	_block(3 - p.dx, -27 - p.lift_f, 10, 23, STEEL)
	_block(1 - p.dx, -5 - p.lift_f, 16, 5, body)


func _robot_body(p: Dictionary, body: Array, trim: Array) -> void:
	var b: int = p.bob
	var lean := -2 if p.hurt else 0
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
