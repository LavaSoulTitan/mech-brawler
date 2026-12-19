extends SceneTree
## Packs the raw PixelLab pictures in tools/pixellab/pvp_arena/ into art/pvp_arena/ for the
## PvP ARENA (main._start_pvp, pvp_arena_art.gd):
##   stands.png             the grandstand behind the arena (a picture and its mirror, so it tiles)
##   floor.png              two steel deck panels (they tile edge to edge)
##   kerb.png               a hazard-striped kerb (along the foot of the grandstand)
##   barrier_0..3.png       the low cover block, clean and then three stages of damage
##   drums, barrels, crates, container, container_end _0..3.png: the other cover pieces (COVER_SEEDS), the same
##   (the container is drawn as a 3D box from its long side and its door end, so the patch of ground
##   PixelLab put under it is cut off: _trim_base)
## The damage stages are drawn here (not by PixelLab): scorch marks, cracks, chipped-off
## chunks and bent rebar, each stage keeping everything from the one before, so a block
## gets steadily more wrecked as it is hit.
## Run: godot --headless --path . --quit-after 120 -s tools/pack_pvp_arena.gd

const RAW := "res://tools/pixellab/pvp_arena/"
const OUT := "res://art/pvp_arena/"
const STAGES := 3   # damage stages after the clean picture

const OUTLINE := Color(0.07, 0.06, 0.08)
const CRACK := Color(0.09, 0.07, 0.07)
const SOOT := Color(0.12, 0.09, 0.08)
const REBAR := Color(0.62, 0.36, 0.2)


## New arenas (volcanic, crystal): the picked concept pictures, by the name the cover/arena code uses.
const CONCEPTS := "res://tools/pixellab/pvp_arenas_concepts/"
const CONCEPT_FILES := {"slab_raw.png": "A_cover1.png", "basalt_raw.png": "A_cover2.png", "crystal_cluster_raw.png": "B_cluster1.png",
	"crystal_wall_raw.png": "B_wall.png", "crystal_spire_raw.png": "B_spire.png", "crystal_small_raw.png": "B_cluster2.png",
	"volcanic_back_raw.png": "A_back1.png", "volcanic_floor_raw.png": "A_floor1.png", "crystal_back_raw.png": "B_back1.png",
	"crystal_floor_raw.png": "B_floor1.png",
	# FROST arena (user picks 2026-12-19: C2 backdrop, C11 floor, C7 ice pillar, C8 snow rocks, C10 slippery ice)
	"frost_back_raw.png": "C_back2.png", "frost_floor_raw.png": "C_floor7.png", "ice_pillar_raw.png": "C_cover3.png",
	"snow_rocks_raw.png": "C_cover4.png", "frost_ice_raw.png": "C_ice2.png"}

func _load(name: String) -> Image:
	var path: String = (CONCEPTS + CONCEPT_FILES[name]) if CONCEPT_FILES.has(name) else (RAW + name)
	var im := Image.load_from_file(ProjectSettings.globalize_path(path))
	im.convert(Image.FORMAT_RGBA8)
	return im


func _save(im: Image, name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	im.save_png(ProjectSettings.globalize_path(OUT + name))
	print("saved ", name, " ", im.get_size())


## A picture followed by its mirror image (and, with `down`, that pair mirrored upside down
## underneath), so it repeats with no visible seam.
func _mirrored(src: Image, down: bool) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var out := Image.create(w * 2, h * (2 if down else 1), false, Image.FORMAT_RGBA8)
	out.blit_rect(src, Rect2i(0, 0, w, h), Vector2i(0, 0))
	var flip: Image = src.duplicate()
	flip.flip_x()
	out.blit_rect(flip, Rect2i(0, 0, w, h), Vector2i(w, 0))
	if down:
		var pair: Image = out.get_region(Rect2i(0, 0, w * 2, h))
		pair.flip_y()
		out.blit_rect(pair, Rect2i(0, 0, w * 2, h), Vector2i(0, h))
	return out


## The cover pieces (PixelLab pictures <name>_raw.png) and the seed for each one's damage marks.
const COVER_SEEDS := {"barrier": 7, "drums": 23, "barrels": 29, "crates": 31, "container": 37, "container_end": 41,
	"slab": 43, "basalt": 47, "ice_pillar": 53, "snow_rocks": 59}
const NO_REBAR := ["ice_pillar", "snow_rocks"]   # (ice and rock: a knocked-out chunk shows no steel rods)
var rebar := true
## Crystal cover is INDESTRUCTIBLE: one picture each, no damage stages.
const CRYSTALS := ["crystal_cluster", "crystal_wall", "crystal_spire", "crystal_small"]


func _process(_delta: float) -> bool:
	_save(_mirrored(_load("stands_raw.png"), false), "stands.png")
	# the deck: two whole steel panels (they tile edge to edge), and the hazard-striped
	# kerb from the top of the picture for the line along the foot of the grandstand
	var deck := _load("floor_raw.png")
	_save(deck.get_region(Rect2i(42, 26, 174, 70)), "floor.png")
	_save(deck.get_region(Rect2i(42, 10, 174, 16)), "kerb.png")
	_pack_new_arenas()
	for name in COVER_SEEDS:
		var raw := _load(name + "_raw.png")
		var clean := raw.get_region(raw.get_used_rect())
		if name == "container":
			clean = _trim_base(clean)
		_save(clean, name + "_0.png")
		var marks := _plan_marks(clean, COVER_SEEDS[name])
		rebar = not (name in NO_REBAR)
		print(name, " ", clean.get_size())
		for s in range(1, STAGES + 1):
			_save(_damaged(clean, marks, s), "%s_%d.png" % [name, s])
	quit()
	return false


# ---------------------------------------------------------------- damage

## Every mark for every stage, planned once (a fixed seed) so each stage keeps the last
## one's damage and adds more. Each mark: {"stage", "type", ...}.
func _plan_marks(im: Image, seed_: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var w := im.get_width()
	var h := im.get_height()
	var marks: Array = []
	for s in range(1, STAGES + 1):
		for i in 2 + s:   # scorch marks (more, and bigger, each stage)
			marks.append({"stage": s, "type": "soot", "at": Vector2(rng.randf_range(0.1, 0.9) * w, rng.randf_range(0.15, 0.95) * h),
				"r": rng.randf_range(3.0, 5.0) + s * 1.5})
		for i in 1 + s:   # cracks, running in from an edge
			var from := Vector2(rng.randf_range(0.1, 0.9) * w, 1.0) if rng.randf() < 0.6 else \
				Vector2(1.0 if rng.randf() < 0.5 else w - 2.0, rng.randf_range(0.2, 0.8) * h)
			marks.append({"stage": s, "type": "crack", "at": from, "len": rng.randi_range(12, 18 + s * 8), "wide": s >= 2, "seed": rng.randi()})
		if s >= 2:   # chunks knocked out of the top edge and corners
			for i in s - 1:
				var corner := rng.randf() < 0.4
				var x := (rng.randf_range(0.0, 0.15) if rng.randf() < 0.5 else rng.randf_range(0.85, 1.0)) * w if corner \
					else rng.randf_range(0.2, 0.8) * w
				marks.append({"stage": s, "type": "chunk", "at": Vector2(x, rng.randf_range(0.0, 0.12) * h),
					"r": rng.randf_range(4.5, 7.0) + (s - 2) * 3.5, "seed": rng.randi()})
	return marks


func _damaged(clean: Image, marks: Array, stage: int) -> Image:
	var im: Image = clean.duplicate()
	var holes: Array = []
	for m in marks:
		if m.stage > stage:
			continue
		match m.type:
			"soot":
				_soot(im, m.at, m.r)
			"crack":
				_crack(im, m.at, m.len, m.seed, m.wide)
			"chunk":
				holes.append(m)
	for m in holes:
		_chunk(im, m.at, m.r, m.seed)
	if not holes.is_empty():
		_reoutline(im)
	return im


## A dark burn mark, soft at the edges, only on the block itself.
func _soot(im: Image, at: Vector2, r: float) -> void:
	for y in range(int(at.y - r), int(at.y + r) + 1):
		for x in range(int(at.x - r), int(at.x + r) + 1):
			if x < 0 or y < 0 or x >= im.get_width() or y >= im.get_height():
				continue
			var c := im.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var d := Vector2(x, y).distance_to(at) / r
			if d > 1.0:
				continue
			# stepped, not smooth (pixel art): three bands of darkness
			var t := 0.75 if d < 0.45 else (0.5 if d < 0.75 else 0.25)
			if d > 0.75 and (x + y) % 2 == 0:
				continue   # a dithered rim
			im.set_pixel(x, y, Color(c.lerp(SOOT, t), c.a))


## A jagged crack: a dark line wandering in from the edge, lit along one side.
func _crack(im: Image, from: Vector2, length: int, seed_: int, wide: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var w := im.get_width()
	var h := im.get_height()
	var p := from
	# head inwards, roughly towards the middle
	var dir := (Vector2(w * 0.5, h * 0.6) - from).normalized()
	for i in length:
		var x := int(p.x)
		var y := int(p.y)
		if x >= 1 and y >= 1 and x < w - 1 and y < h - 1 and im.get_pixel(x, y).a > 0.5:
			im.set_pixel(x, y, Color(CRACK, 1.0))
			if wide and im.get_pixel(x - 1, y).a > 0.5:   # (later cracks gape wider)
				im.set_pixel(x - 1, y, Color(CRACK, 1.0))
			var lit := im.get_pixel(x + 1, y + 1)
			if lit.a > 0.5 and lit.v > 0.15:
				im.set_pixel(x + 1, y + 1, lit.lightened(0.25))
			if rng.randf() < 0.15 and i > 3:   # a little side branch
				var bx := x + (1 if rng.randf() < 0.5 else -1)
				if bx >= 0 and bx < w and im.get_pixel(bx, y + 1 if y + 1 < h else y).a > 0.5:
					im.set_pixel(bx, mini(y + 1, h - 1), Color(CRACK, 1.0))
		dir = dir.rotated(rng.randf_range(-0.7, 0.7)).normalized()
		p += Vector2(signf(dir.x) if absf(dir.x) > 0.35 else 0.0, signf(dir.y) if absf(dir.y) > 0.35 else 1.0)


## A bite knocked out of the block: a ragged hole, with a couple of bent rebar ends sticking
## out of it.
func _chunk(im: Image, at: Vector2, r: float, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var bumps: Array = []
	for k in 8:
		bumps.append(r * rng.randf_range(0.7, 1.25))
	for y in range(int(at.y - r * 1.3), int(at.y + r * 1.3) + 1):
		for x in range(int(at.x - r * 1.3), int(at.x + r * 1.3) + 1):
			if x < 0 or y < 0 or x >= im.get_width() or y >= im.get_height():
				continue
			var off := Vector2(x, y) - at
			var ang := fposmod(off.angle(), TAU)
			var edge: float = bumps[int(ang / TAU * 8.0) % 8]
			if off.length() < edge:
				im.set_pixel(x, y, Color(0, 0, 0, 0))
	for k in (2 if rebar else 0):   # rebar
		var a := rng.randf_range(0.2, PI - 0.2)
		var start := at + Vector2(cos(a), sin(a)) * r * 1.1
		var dir := (start - at).normalized().rotated(rng.randf_range(-0.6, 0.6))
		var sx := clampi(int(start.x), 0, im.get_width() - 1)
		var sy := clampi(int(start.y), 0, im.get_height() - 1)
		if im.get_pixel(sx, sy).a < 0.5:
			continue   # (only out of solid block, never floating in the air)
		for i in int(r * 0.8):
			var q := start - dir * float(i)
			var x := int(q.x)
			var y := int(q.y)
			if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
				im.set_pixel(x, y, REBAR if i % 3 != 2 else REBAR.darkened(0.4))


## Dark edges round the new holes (pixel art keeps its outline).
func _reoutline(im: Image) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var src: Image = im.duplicate()
	for y in h:
		for x in w:
			var c: Color = src.get_pixel(x, y)
			if c.a < 0.5 or c.is_equal_approx(REBAR) or c.is_equal_approx(REBAR.darkened(0.4)):
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = Vector2i(x, y) + d
				if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or src.get_pixel(n.x, n.y).a < 0.5:
					if c.v > 0.12:
						im.set_pixel(x, y, Color(OUTLINE, 1.0))
					break


## Cut off a patch of ground drawn under a prop: the rows at the bottom that reach wider
## than the prop itself does at half height.
func _trim_base(im: Image) -> Image:
	var w := im.get_width()
	var h := im.get_height()
	var span := func(y: int) -> Vector2i:
		var a := -1
		var b := -1
		for x in w:
			if im.get_pixel(x, y).a > 0.5:
				if a < 0:
					a = x
				b = x
		return Vector2i(a, b)
	var mid: Vector2i = span.call(h / 2)
	var bottom := h / 2
	while bottom < h:
		var s: Vector2i = span.call(bottom)
		if s.x < 0 or s.x < mid.x - 2 or s.y > mid.y + 2:
			break   # the first row that reaches out wider: the ground starts here
		bottom += 1
	var out := im.get_region(Rect2i(mid.x, 0, mid.y - mid.x + 1, bottom))
	return out


# ---------------------------------------------------------------- volcanic and crystal arenas

## The backdrops (a picture and its mirror, so they tile along the back), the deck floors (the middle of
## the picture, mirrored both ways so the tiles meet with no seam), and the
## indestructible crystal cover (one picture each). Run with the rest of this script.
func _pack_new_arenas() -> void:
	# the FROST arena's slippery ice patch (scripts/pvp_ice.gd): the picked picture at 2x (EPX keeps its edges), lying on the floor
	var ice := _load("frost_ice_raw.png")
	_save(_epx(_flat_ice(ice.get_region(ice.get_used_rect()))), "frost_ice.png")
	for arena in ["volcanic", "crystal", "frost"]:
		_save(_mirrored(_load(arena + "_back_raw.png"), false), arena + "_back.png")
		var fl := _load(arena + "_floor_raw.png")
		var pair := _mirrored(fl, false)
		# (a 512-wide floor picture, the frost one, only needs 2x to reach the same 2048 x 512: every pixel of it is real detail)
		_save(_upscale4(pair) if fl.get_width() < 400 else _upscale2(pair), arena + "_floor.png")   # the same picture at 4x, drawn with linear filtering (user 2026-12-17: "quite pixelated")
		if arena == "volcanic":
			_save(pair, arena + "_floor_lava.png")       # the original size: the volcanic lava damage reads its cracks from this one (main.pvp_lava_at)
	for name in CRYSTALS:
		var raw := _load(name + "_raw.png")
		_save(raw.get_region(raw.get_used_rect()), name + "_0.png")


## 4x enlargement of a picture (the open arenas' floors): EPX (Scale2x) twice, which keeps every edge, crack and grid line
## exactly where it was, then a light Lanczos smoothing so the steps do not show. Free and repeatable, no generation. The
## result is drawn with linear filtering. Compared on crops with plain nearest (blocky) and plain Lanczos (halos round
## the bright cracks): this was the cleanest.
func _upscale4(src: Image) -> Image:
	var big := _epx(_epx(src))
	var soft: Image = big.duplicate()
	soft.resize(soft.get_width() / 2, soft.get_height() / 2, Image.INTERPOLATE_LANCZOS)
	soft.resize(big.get_width(), big.get_height(), Image.INTERPOLATE_LANCZOS)
	return soft


## The slippery ice patch must lie FLAT (user, 2026-12-19: "they read as raised platforms"): the picked picture (C10) is a
## slab with a dark side wall along its front. This takes the wall and the dark outline away (every dark pixel), leaving only
## the pale top face, lets a little of the floor show through it, and gives it a thin frost line all round instead of an edge.
func _flat_ice(src: Image) -> Image:
	var im: Image = src.duplicate()
	im.convert(Image.FORMAT_RGBA8)
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.a < 0.5 or c.r < 0.53:   # (the wall and outline are the only dark blues in the picture)
				im.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				im.set_pixel(x, y, Color(c.r, c.g, c.b, 0.86))
	im = im.get_region(im.get_used_rect())
	var grown := Image.create(im.get_width() + 2, im.get_height() + 2, false, Image.FORMAT_RGBA8)
	grown.blit_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(1, 1))
	var out: Image = grown.duplicate()
	for y in grown.get_height():
		for x in grown.get_width():
			if grown.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < grown.get_width() and q.y < grown.get_height() and grown.get_pixel(q.x, q.y).a > 0.0:
					out.set_pixel(x, y, Color(0.92, 0.98, 1.0, 0.55))   # the frost line
					break
	return out


## 2x enlargement for a floor picture that is already twice the size of the others (the same steps as _upscale4, once).
func _upscale2(src: Image) -> Image:
	var big := _epx(src)
	var soft: Image = big.duplicate()
	soft.resize(soft.get_width() * 3 / 4, soft.get_height() * 3 / 4, Image.INTERPOLATE_LANCZOS)
	soft.resize(big.get_width(), big.get_height(), Image.INTERPOLATE_LANCZOS)
	return soft


func _epx(src: Image) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var out := Image.create(w * 2, h * 2, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var p := src.get_pixel(x, y)
			var a := src.get_pixel(x, maxi(y - 1, 0))
			var b := src.get_pixel(mini(x + 1, w - 1), y)
			var c := src.get_pixel(maxi(x - 1, 0), y)
			var d := src.get_pixel(x, mini(y + 1, h - 1))
			out.set_pixel(x * 2, y * 2, a if (c == a and c != d and a != b) else p)
			out.set_pixel(x * 2 + 1, y * 2, b if (a == b and a != c and b != d) else p)
			out.set_pixel(x * 2, y * 2 + 1, c if (d == c and d != b and c != a) else p)
			out.set_pixel(x * 2 + 1, y * 2 + 1, d if (b == d and b != a and d != c) else p)
	return out
