extends Node2D
## The big pictures for the redrawn mechs' special abilities (2026-12-16). Each one is sized from
## the mech that made it (`tall` = how tall the mech stands, in game units), so a Titan's effect is
## Titan sized. Like special_fx.gd, the damage is done by whoever made the effect (player.gd).
##   ripper   - Rustback GROUND RIPPER: the road tears open down the lane behind a crescent wave
##   crater   - Grunt CRATER SLAM: a cracked crater and a ring of rock spikes
##   storm    - Stormcaller STORM CALL: a storm cloud, forked bolts onto `points`, arcs between them
##   fangs    - Viper TWIN FANG: giant energy jaws snap shut in front
##   burst    - a ring racing out along the ground with shards standing in it (Bulwark, Aegis),
##              or bare (`shards` false: Sparrow-X's sonic pop)
##   phoenix  - Phoenix Prime PHOENIX RISING: wings of flame on the mech and a ring of fire
##   slash    - Specter GHOST PROTOCOL: the blade flash as it reappears
##   decoy    - Specter's hologram (group "decoys": robots walk up to it and swing at it)
##   rifttear - Rift Titan RIFT STORM: a pillar of rift energy and a tear in the sky
##   eruption - Inferno ERUPTION: a pillar of fire from the mane and a wall of flame rolling out
##   scorch   - the road left burning after an Eruption
##   titanfall (+ titanfall_ground under the mech, titanfall_back behind it) - Colossus TITANFALL:
##     a molten crater and a ring of textured road slabs (rock_art.gd), shock burst over the mech
##   frost_ground / abszero / icecrystal - Glacior ABSOLUTE ZERO (ice_art.gd): frost on the road under the
##     mech, the crystal flare and frost walls over it, and a crystal locked round each frozen robot
##   supernova (+ supernova_back behind the creature) / roadfire - Dreadblaze SUPERNOVA and the road burning
##     under its BLAZE LANCE (flame_art.gd)
##   glacier_ridge / rush_bow - Shivertail GLACIER RUSH (ice_art.gd): the ridge of ice spikes bursting up along
##     its dash (two layers, behind and in front of the lane) and the bow wave of frost at its nose
##   thunder_ground / thunder_back / thunder - Voltwing THUNDER DIVE: a web of arcs crawling through the road
##     (under the creature), the pillar's glow behind it, and the bolts, wing shock and chain arcs over it
## `sort_shift` draws the picture as if it stood that much nearer the camera (in front of the
## robots in its lane). `follow`: the picture stays on that mech.

const Cfg = preload("res://scripts/config.gd")
const Sprites = preload("res://scripts/sprites.gd")
const RockArt = preload("res://scripts/rock_art.gd")
const IceArt = preload("res://scripts/ice_art.gd")
const FlameArt = preload("res://scripts/flame_art.gd")

var kind := "ripper"
var life := 0.6
var age := 0.0
var color := Color.WHITE
var reach := 300.0
var depth := 100.0
var dir := 1.0
var tall := 220.0
var shards := true
var follow: Node2D = null
var points: Array = []        # storm: where each bolt lands, from this node (y up is negative)
var from := Vector2.ZERO      # storm: the mech's aerial
var sheet := ""               # decoy: the mech's sprite sheet
var sort_shift := 0.0
var _seed := 0.0


func _ready() -> void:
	_seed = randf() * 100.0
	position.y += sort_shift
	if kind == "decoy":
		add_to_group("decoys")
	if kind == "scorch" or kind == "titanfall_ground" or kind == "frost_ground" or kind == "thunder_ground":
		z_index = -1


func _process(delta: float) -> void:
	age += delta
	if age >= life:
		queue_free()
		return
	if follow != null and is_instance_valid(follow):
		position = follow.position + Vector2(0.0, sort_shift)
	if kind == "icecrystal" and age > 0.1 and life - age > 0.15:
		# the crystal goes the moment the robot inside thaws, is shattered or is destroyed
		if follow == null or not is_instance_valid(follow) or follow.frozen <= 0.0:
			life = age + 0.15
	queue_redraw()


## A steady random number 0..1 for part `i` of this picture (the same every frame).
func _h(i: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + _seed) * 43758.5453, 1.0)


func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - x) * (1.0 - x)


func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	if absf((b - a).cross(c - a)) > 1.0:     # (a flat triangle can't be drawn)
		draw_colored_polygon(PackedVector2Array([a, b, c]), col)


## One tongue of flame standing at `p`: red outside, orange, a yellow heart.
func _flame(p: Vector2, w: float, h: float, lean: float, a: float) -> void:
	if h < 4.0 or a <= 0.02:
		return
	var tip := p + Vector2(lean * h, -h)
	_tri(p + Vector2(-w, 0.0), tip, p + Vector2(w, 0.0), Color(1.0, 0.23, 0.06, a * 0.9))
	_tri(p + Vector2(-w * 0.65, 0.0), p + Vector2(lean * h * 0.7, -h * 0.72), p + Vector2(w * 0.65, 0.0), Color(1.0, 0.55, 0.1, a))
	_tri(p + Vector2(-w * 0.32, 0.0), p + Vector2(lean * h * 0.4, -h * 0.42), p + Vector2(w * 0.32, 0.0), Color(1.0, 0.9, 0.4, a))


## A rock spike punched up out of the road.
func _spike(p: Vector2, w: float, h: float, lean: float, a: float) -> void:
	if h < 3.0:
		return
	var tip := p + Vector2(lean, -h)
	_tri(p + Vector2(-w, 2.0), tip, p + Vector2(w, 2.0), Color(0.43, 0.41, 0.38, a))
	_tri(p + Vector2(-w, 2.0), tip, p + Vector2(-w * 0.2, 2.0), Color(0.66, 0.64, 0.58, a))
	draw_polyline(PackedVector2Array([p + Vector2(-w, 2.0), tip, p + Vector2(w, 2.0)]), Color(0.1, 0.09, 0.1, a), 2.0)


func _ellipse(center: Vector2, rx: float, ry: float, col: Color, width: float) -> void:
	var pts := Cfg.ellipse_points(center, rx, ry, 32)
	pts.append(pts[0])
	draw_polyline(pts, col, width)


## A jagged bolt, re-rolled a few times a second so it flickers. `k` picks which bolt.
func _bolt(a: Vector2, b: Vector2, col: Color, width: float, jag: float, k: int, forks: int = 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_seed * 1000.0) + k * 977 + int(age * 18.0) * 131
	var n := maxi(3, int(a.distance_to(b) / 34.0))
	var pts := PackedVector2Array([a])
	for i in range(1, n):
		pts.append(a.lerp(b, float(i) / n) + Vector2(rng.randf_range(-jag, jag), rng.randf_range(-jag, jag)))
	pts.append(b)
	draw_polyline(pts, Color(col.r, col.g, col.b, col.a * 0.45), width * 2.6)
	draw_polyline(pts, col, width * 1.3)
	draw_polyline(pts, Color(1.0, 1.0, 1.0, col.a), maxf(width * 0.5, 1.5))
	for f in forks:
		var s := pts[rng.randi_range(1, pts.size() - 2)]
		var e := s + Vector2(rng.randf_range(-70.0, 70.0), rng.randf_range(20.0, 70.0))
		draw_line(s, e, col, maxf(width * 0.6, 1.5))
		draw_line(s, e, Color(1.0, 1.0, 1.0, col.a), 1.5)


func _draw() -> void:
	if age < 0.0:
		return
	draw_set_transform(Vector2(0.0, -sort_shift), 0.0, Vector2.ONE)
	var t := age / life
	var a := 1.0 - t
	match kind:
		"ripper":
			_draw_ripper(t)
		"crater":
			_draw_crater()
		"storm":
			_draw_storm(t)
		"fangs":
			_draw_fangs()
		"burst":
			_draw_burst(t, a)
		"phoenix":
			_draw_phoenix(t)
		"slash":
			_draw_slash(t, a)
		"decoy":
			_draw_decoy()
		"rifttear":
			_draw_rifttear()
		"eruption":
			_draw_eruption(t, a)
		"scorch":
			_draw_scorch()
		"titanfall_ground":
			_draw_titanfall_ground()
		"frost_ground":
			_draw_frost_ground()
		"thunder_ground":
			_draw_thunder_ground()
		"thunder_back":
			_draw_thunder(0)
		"thunder":
			_draw_thunder(1)
		"glacier_ridge":
			_draw_glacier_ridge()
		"rush_bow":
			_draw_rush_bow()
		"supernova_back":
			_draw_supernova(0)
		"supernova":
			_draw_supernova(1)
		"roadfire":
			_draw_roadfire()
		"abszero":
			_draw_abszero()
		"icecrystal":
			_draw_icecrystal()
		"titanfall_back":
			_draw_titanfall(0)
		"titanfall":
			_draw_titanfall(1)


func _draw_ripper(t: float) -> void:
	var go := _ease(t / 0.55)
	var front := reach * go
	var fade := clampf((1.0 - t) / 0.35, 0.0, 1.0)
	# the torn road, glowing hot inside
	if front > 40.0:
		var x0 := 30.0 * dir
		var x1 := front * dir
		draw_colored_polygon(PackedVector2Array([Vector2(x0, -3.0), Vector2(x1, -8.0), Vector2(x1 + dir * 26.0, 0.0), Vector2(x1, 9.0), Vector2(x0, 4.0)]),
			Color(0.05, 0.04, 0.05, 0.9 * fade))
		draw_line(Vector2(x0, 0.0), Vector2(x1, 0.0), Color(1.0, 0.6, 0.15, 0.8 * fade), 4.0)
	# slabs of road thrown up along the tear, bigger the further it runs
	var n := int(reach / 30.0)
	for i in n:
		var sx := 44.0 + i * 30.0
		if sx > front:
			break
		var up := clampf((front - sx) / 50.0, 0.0, 1.0) * fade
		_spike(Vector2(sx * dir, (_h(i) - 0.5) * 8.0), 13.0, (18.0 + i * 3.4 + _h(i + 40) * 16.0) * up, (_h(i + 80) - 0.3) * 14.0 * dir, fade)
	# the crescent pressure wave, as tall as the mech
	var ca := 1.0 if t < 0.55 else clampf((1.0 - t) / 0.45, 0.0, 1.0)
	var cols := [Color(1.0, 0.59, 0.16, 0.85 * ca), Color(1.0, 0.83, 0.35, 0.95 * ca), Color(1.0, 0.98, 0.82, ca)]
	var grow := 0.6 + 0.4 * go
	for k in 3:
		var rx := tall * (0.36 - k * 0.05) * grow
		var ry := tall * (0.56 - k * 0.05) * grow
		var c := Vector2((front - rx * 0.4 + k * 9.0) * dir, -tall * 0.5 * grow)
		var prev_out := Vector2.ZERO
		var prev_in := Vector2.ZERO
		for i in 13:
			var ang := deg_to_rad(-82.0 + i * 164.0 / 12.0)
			var o := c + Vector2(cos(ang) * rx * dir, sin(ang) * ry)
			var thick := cos(ang) * rx * (0.62 - k * 0.1)
			var inn := o - Vector2(thick * dir, 0.0)
			if i > 0:
				draw_colored_polygon(PackedVector2Array([prev_out, o, inn, prev_in]), cols[k])
			prev_out = o
			prev_in = inn
	for i in 5:
		var y := -tall * (0.2 + 0.16 * i)
		draw_line(Vector2((front - 150.0 - _h(i) * 60.0) * dir, y), Vector2((front - 40.0) * dir, y), Color(1.0, 0.92, 0.66, 0.6 * ca), 2.0)


func _draw_crater() -> void:
	var pop := _ease(age / 0.1)
	var sink := clampf((life - age) / 0.35, 0.0, 1.0)
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, reach * 0.52 * pop, depth * 0.5 * pop), Color(0.07, 0.06, 0.07, 0.85 * sink))
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0.0, 2.0), reach * 0.42 * pop, depth * 0.38 * pop), Color(0.14, 0.13, 0.15, 0.85 * sink))
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0.0, 2.0), reach * 0.3 * pop, depth * 0.26 * pop), Color(1.0, 0.6, 0.2, 0.3 * sink * (1.0 - age / life)))
	for i in 14:      # cracks running out from the crater
		var ang := TAU * (i + _h(i) * 0.6) / 14.0
		var r := reach * (0.7 + _h(i + 20) * 0.45) * pop
		var pts := PackedVector2Array([Vector2.ZERO])
		for k in range(1, 4):
			pts.append(Vector2(cos(ang) * r * k / 3.0 + (_h(i * 7 + k) - 0.5) * 16.0, sin(ang) * depth * (r / reach) * k / 3.0 + (_h(i * 5 + k) - 0.5) * 8.0))
		draw_polyline(pts, Color(0.06, 0.05, 0.06, 0.9 * sink), 3.0)
	var ring := _ease(age / 0.3)
	_ellipse(Vector2.ZERO, (reach + 70.0) * ring, (depth + 22.0) * ring, Color(1.0, 0.93, 0.74, (1.0 - ring) * 0.9 + 0.1 * sink), 5.0)
	# the ring of spikes: the far side first, so the near ones overlap them
	for pass_ in 2:
		for i in 22:
			var ang := TAU * i / 22.0
			if (sin(ang) < 0.0) != (pass_ == 0):
				continue
			var p := Vector2(cos(ang) * reach * 0.92, sin(ang) * depth * 0.92)
			var h := (54.0 + _h(i) * 30.0) * (0.75 if sin(ang) < -0.2 else 1.0) * pop * sink
			_spike(p, 14.0, h, cos(ang) * 16.0, 1.0)


func _draw_storm(t: float) -> void:
	var show := clampf(age / 0.12, 0.0, 1.0) * clampf((1.0 - t) / 0.3, 0.0, 1.0)
	var x0 := 0.0
	var x1 := 0.0
	for p in points:
		x0 = minf(x0, p.x)
		x1 = maxf(x1, p.x)
	var cy := from.y - 140.0
	x0 -= 110.0
	x1 += 110.0
	# the cloud: dark puffs, lighter ones underneath
	for i in 16:
		var c := Vector2(lerpf(x0, x1, _h(i)), cy - 26.0 + _h(i + 30) * 44.0)
		var r := 44.0 + _h(i + 60) * 30.0
		draw_colored_polygon(Cfg.ellipse_points(c, r * 1.7, r * 0.62, 14), Color(0.17, 0.19, 0.31, 0.92 * show))
	for i in 9:
		var c := Vector2(lerpf(x0 + 40.0, x1 - 40.0, _h(i + 90)), cy + 16.0 + _h(i + 120) * 22.0)
		var r := 28.0 + _h(i + 150) * 20.0
		draw_colored_polygon(Cfg.ellipse_points(c, r * 1.7, r * 0.55, 14), Color(0.3, 0.34, 0.52, 0.92 * show))
	var hot := Color(0.62, 0.9, 1.0, show)
	_bolt(from, Vector2(clampf(from.x, x0 + 60.0, x1 - 60.0), cy + 10.0), hot, 4.0, 14.0, 99)
	draw_circle(from, 22.0, Color(0.6, 0.9, 1.0, 0.35 * show))
	if t > 0.75:
		return
	var prev = null
	for i in points.size():
		var p: Vector2 = points[i]
		_bolt(Vector2(p.x + (_h(i + 200) - 0.5) * 70.0, cy + 26.0), p, hot, 7.0, 22.0, i, 3)
		draw_circle(p, 46.0, Color(0.55, 0.85, 1.0, 0.28 * show))
		if prev != null:
			_bolt(prev, p, Color(0.5, 0.8, 1.0, show), 3.0, 12.0, i + 50)
		prev = p


func _draw_fangs() -> void:
	var close := _ease(age / 0.11)
	var fade := clampf((life - age) / 0.25, 0.0, 1.0)
	var cx := dir * reach * 0.62
	var w := reach * 0.5
	var h := tall * 1.15
	var gap := (1.0 - close) * h * 0.4
	draw_colored_polygon(Cfg.ellipse_points(Vector2(cx, 6.0), w * 1.1, 16.0), Color(0.3, 0.8, 0.25, 0.5 * fade))
	draw_colored_polygon(Cfg.ellipse_points(Vector2(cx, -h * 0.45), w * 1.05, h * 0.55), Color(0.25, 0.9, 0.3, 0.16 * fade))
	var cols := [Color(0.12, 0.6, 0.2, fade), Color(0.49, 1.0, 0.42, fade), Color(0.92, 1.0, 0.86, fade)]
	for k in 3:
		var g := k * 5.0
		# the gums: an arc above and an arc below
		var top := PackedVector2Array()
		var bot := PackedVector2Array()
		for i in 13:
			var ang := PI * i / 12.0
			top.append(Vector2(cx - cos(ang) * w, -h * 0.74 - gap - sin(ang) * h * 0.26))
			bot.append(Vector2(cx - cos(ang) * w, -h * 0.2 + gap + sin(ang) * h * 0.26))
		draw_polyline(top, cols[k], 16.0 - k * 6.0)
		draw_polyline(bot, cols[k], 16.0 - k * 6.0)
		# two long fangs coming down, two shorter ones coming up
		for f in [[-0.5, 0.56], [0.36, 0.66]]:
			var bx: float = cx + f[0] * w * dir
			var by := -h * 0.95 - gap
			_tri(Vector2(bx - 24.0 + g, by), Vector2(bx + 24.0 - g, by), Vector2(bx - dir * 8.0, by + h * f[1] - g * 2.0), cols[k])
		for f in [[-0.08, 0.42], [0.72, 0.34]]:
			var bx: float = cx + f[0] * w * dir
			var by := 4.0 + gap
			_tri(Vector2(bx - 20.0 + g, by), Vector2(bx + 20.0 - g, by), Vector2(bx - dir * 6.0, by - h * f[1] + g * 2.0), cols[k])
	for i in 12:     # venom flying off the bite
		var p := Vector2(cx + (_h(i) - 0.5) * w * 2.2, -_h(i + 20) * h + age * 90.0)
		draw_circle(p, 3.0 + _h(i + 40) * 4.0, Color(0.66, 1.0, 0.35, fade * close))


func _draw_burst(t: float, a: float) -> void:
	var r := reach * _ease(t * 1.5)
	var ry := r * depth / maxf(reach, 1.0)
	_ellipse(Vector2.ZERO, r, ry, Color(color.r, color.g, color.b, a), 12.0 * a + 3.0)
	_ellipse(Vector2.ZERO, r * 0.93, ry * 0.93, Color(1.0, 1.0, 1.0, a * 0.85), 3.0)
	_ellipse(Vector2.ZERO, r * 0.78, ry * 0.78, Color(color.r, color.g, color.b, a * 0.5), 3.0)
	if not shards:
		return
	var up := sin(PI * minf(t * 1.15, 1.0))
	var light := color.lerp(Color.WHITE, 0.6)
	for pass_ in 2:
		for i in 20:
			var ang := TAU * i / 20.0
			if (sin(ang) < 0.0) != (pass_ == 0):
				continue
			var p := Vector2(cos(ang) * r, sin(ang) * ry)
			var h := (70.0 + _h(i) * 60.0) * up * (tall / 220.0)
			if h < 4.0:
				continue
			var quad := PackedVector2Array([p + Vector2(-11.0, 0.0), p + Vector2(-6.0, -h), p + Vector2(6.0, -h - 10.0), p + Vector2(11.0, 0.0)])
			draw_colored_polygon(quad, Color(color.r, color.g, color.b, 0.45 * a + 0.1))
			quad.append(quad[0])
			draw_polyline(quad, Color(light.r, light.g, light.b, a), 2.0)
	for i in 12:      # little hex plates thrown up
		var ang := TAU * _h(i + 70)
		var c := Vector2(cos(ang) * r * (0.5 + _h(i + 90) * 0.45), -30.0 - _h(i + 110) * tall - t * 120.0)
		var hex := PackedVector2Array()
		for k in 7:
			hex.append(c + Vector2.from_angle(TAU * k / 6.0 + i) * (7.0 + _h(i + 130) * 7.0))
		draw_polyline(hex, Color(light.r, light.g, light.b, a), 2.0)


func _draw_phoenix(t: float) -> void:
	var lift := 0.0
	if follow != null and is_instance_valid(follow):
		lift = float(follow.get("height"))
	var open := _ease(age / 0.16)
	var fade := clampf((1.0 - t) / 0.4, 0.0, 1.0)
	var body := Vector2(0.0, -lift - tall * 0.55)
	var flap := sin(age * 9.0) * 0.12
	var cols := [Color(0.8, 0.16, 0.04, 0.9 * fade), Color(1.0, 0.47, 0.08, 0.95 * fade), Color(1.0, 0.84, 0.32, fade)]
	# wings: a fan of long flame feathers each side, widest at the top
	for k in 3:
		for side in [-1.0, 1.0]:
			for i in 8:
				var f := i / 7.0
				var ang := -1.05 + f * 1.25 + flap      # from up-and-out round to just below level
				var len_ := reach * (1.0 - 0.45 * absf(f - 0.3)) * (1.0 - k * 0.2) * open * (0.9 + 0.1 * sin(age * 30.0 + i * 1.7))
				var tip := body + Vector2(side * cos(ang) * len_, sin(ang) * len_ * 0.85)
				var perp := Vector2(-sin(ang), cos(ang) * side) * (26.0 - k * 6.0)
				_tri(body + perp + Vector2(side * 16.0, 0.0), tip, body - perp + Vector2(side * 16.0, 0.0), cols[k])
	# the crest and the tail of fire
	for i in 5:
		_flame(body + Vector2((i - 2) * 12.0, -tall * 0.35), 12.0, (70.0 + (i % 2) * 40.0) * open * fade, 0.0, fade)
	for i in 7:
		var x := (i - 3) * 14.0
		_tri(body + Vector2(x - 10.0, tall * 0.4), body + Vector2(x * 1.6, tall * 0.4 + (60.0 + (i % 3) * 26.0) * open), body + Vector2(x + 10.0, tall * 0.4),
			Color(1.0, 0.5 + 0.1 * (i % 3), 0.1, 0.85 * fade))
	# the ring of fire rolling out along the street
	var r := depth * _ease(t * 1.4)     # (depth: how far the ring of fire reaches)
	var ry := r * 0.34
	_ellipse(Vector2.ZERO, r, ry, Color(1.0, 0.6, 0.15, fade), 6.0)
	for pass_ in 2:
		for i in 30:
			var ang := TAU * i / 30.0
			if (sin(ang) < 0.0) != (pass_ == 0):
				continue
			_flame(Vector2(cos(ang) * r, sin(ang) * ry + 4.0), 16.0, (56.0 + 34.0 * sin(i * 2.3 + age * 36.0)) * fade, cos(ang) * 0.4, fade)


func _draw_slash(t: float, a: float) -> void:
	var sweep := _ease(t / 0.3)
	var c := Vector2(dir * 30.0, -tall * 0.5)
	var r := reach * 0.55
	var cols := [Color(0.47, 0.24, 1.0, a), Color(0.8, 0.6, 1.0, a), Color(1.0, 1.0, 1.0, a)]
	for k in 3:
		var pts := PackedVector2Array()
		var steps := 18
		for i in steps + 1:
			var ang := deg_to_rad(lerpf(-95.0, -95.0 + 190.0 * sweep, float(i) / steps))
			pts.append(c + Vector2(cos(ang) * (r - k * 6.0) * dir, sin(ang) * (r - k * 6.0) * 0.85))
		draw_polyline(pts, cols[k], 26.0 - k * 10.0)
	for side in [-1.0, 1.0]:       # it hits behind as well: a thin ring all round
		_ellipse(Vector2.ZERO, reach * sweep, depth * sweep, Color(0.8, 0.6, 1.0, a * 0.7), 4.0)
	for i in 4:
		var y := -tall * (0.25 + 0.17 * i)
		draw_line(Vector2(-dir * reach * 0.8, y), Vector2(dir * reach * 0.7 * sweep, y), Color(0.86, 0.75, 1.0, a * 0.6), 2.0)


func _draw_decoy() -> void:
	var left := life - age
	var flick := 0.5 + 0.5 * sin(age * 31.0)
	if left < 0.6 and int(left * 14.0) % 2 == 0:
		return          # it stutters as it runs out
	var show := clampf(age / 0.15, 0.0, 1.0)
	_ellipse(Vector2.ZERO, 70.0, 16.0, Color(0.35, 0.9, 1.0, 0.9 * show), 4.0)
	for i in 5:       # the projector's light
		var x := (i - 2) * 28.0
		draw_line(Vector2(x * 0.5, 0.0), Vector2(x, -tall * 1.05), Color(0.35, 0.9, 1.0, 0.16 * show), 3.0)
	if sheet != "":
		draw_set_transform(Vector2(0.0, -sort_shift), 0.0, Vector2(dir, 1.0))
		Sprites.draw(self, sheet, "idle", int(age * 4.0), Color(0.5, 2.4, 3.0, (0.5 + 0.2 * flick) * show))
		draw_set_transform(Vector2(0.0, -sort_shift), 0.0, Vector2.ONE)
	var scan := fposmod(age * 1.4, 1.0) * tall     # a scan line climbing the picture
	draw_line(Vector2(-60.0, -scan), Vector2(60.0, -scan), Color(0.8, 1.0, 1.0, 0.7 * show), 2.0)


func _draw_rifttear() -> void:
	var open := _ease(age / 0.18) * clampf((life - age) / 0.3, 0.0, 1.0)
	var sky := -tall - 110.0
	# the pillar of rift energy from the shoulders up into the tear
	var pa := clampf(1.0 - age / 0.6, 0.0, 1.0)
	if pa > 0.0:
		var top := Vector2(dir * 30.0, sky)
		var base := Vector2(0.0, -tall * 0.92)
		draw_colored_polygon(PackedVector2Array([base + Vector2(-30.0, 0.0), top + Vector2(-56.0, 0.0), top + Vector2(56.0, 0.0), base + Vector2(30.0, 0.0)]),
			Color(0.6, 0.2, 0.9, 0.55 * pa))
		draw_colored_polygon(PackedVector2Array([base + Vector2(-12.0, 0.0), top + Vector2(-22.0, 0.0), top + Vector2(22.0, 0.0), base + Vector2(12.0, 0.0)]),
			Color(1.0, 0.6, 0.95, 0.85 * pa))
	# the tear: a long jagged slit, black inside with a hot pink edge
	var x0 := -160.0 if dir > 0.0 else -reach
	var x1 := reach if dir > 0.0 else 160.0
	var n := 12
	var top_pts := PackedVector2Array()
	var bot_pts := PackedVector2Array()
	for i in n + 1:
		var f := float(i) / n
		var fat := sin(PI * f) * 44.0 * open
		var x := lerpf(x0, x1, f)
		top_pts.append(Vector2(x, sky - fat * (0.6 + _h(i) * 0.8) + (_h(i + 30) - 0.5) * 16.0))
		bot_pts.append(Vector2(x, sky + fat * (0.6 + _h(i + 60) * 0.8) + (_h(i + 30) - 0.5) * 16.0))
	for i in n:
		draw_colored_polygon(PackedVector2Array([top_pts[i], top_pts[i + 1], bot_pts[i + 1], bot_pts[i]]), Color(0.08, 0.02, 0.14, 0.95))
	var edge := Color(1.0, 0.43, 0.9, minf(open * 1.5, 1.0))
	draw_polyline(top_pts, edge, 4.0)
	draw_polyline(bot_pts, edge, 4.0)
	draw_polyline(top_pts, Color(0.75, 0.2, 1.0, 0.35 * open), 12.0)
	draw_polyline(bot_pts, Color(0.75, 0.2, 1.0, 0.35 * open), 12.0)
	for i in 5:
		var ax := lerpf(x0 + 60.0, x1 - 60.0, _h(i + 100 + int(age * 6.0)))
		_bolt(Vector2(ax, sky), Vector2(ax + (_h(i + 140) - 0.5) * 160.0, sky + 40.0 + _h(i + 170) * 50.0), Color(0.86, 0.43, 1.0, open), 2.0, 10.0, i)


func _draw_eruption(t: float, a: float) -> void:
	var lift := 0.0
	if follow != null and is_instance_valid(follow):
		lift = float(follow.get("height"))
	var r := reach * _ease(t * 1.3)
	var ry := r * depth / maxf(reach, 1.0)
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, r, ry), Color(0.27, 0.08, 0.03, 0.55 * a))
	# the wall of flame: the far half, the pillar on the mech, then the near half
	for pass_ in 2:
		for layer in 2:
			var n := 34
			for i in n:
				var ang := TAU * (i + 0.5 * layer) / n
				if (sin(ang) < 0.0) != (pass_ == 0):
					continue
				var rr := 1.0 - layer * 0.16
				var p := Vector2(cos(ang) * r * rr, sin(ang) * ry * rr + 4.0)
				var side := absf(cos(ang))
				var h := (tall * (0.3 + 0.55 * side) + 30.0 * sin(i * 2.3 + age * 40.0)) * (1.0 - layer * 0.25) * minf(a * 1.6, 1.0)
				_flame(p, 22.0, h, cos(ang) * 0.35, minf(a * 1.5, 1.0))
		if pass_ == 0:
			var pa := clampf(1.0 - t / 0.8, 0.0, 1.0)
			for i in 9:
				var x := (i - 4) * 17.0 - dir * 30.0
				var h := tall * (1.25 - absf(i - 4) * 0.14) * pa * (0.85 + 0.15 * sin(age * 34.0 + i * 1.9))
				_flame(Vector2(x, -lift - tall * 0.62), 18.0, h, -dir * 0.08, pa)


func _draw_scorch() -> void:
	var fade := clampf((life - age) / 0.6, 0.0, 1.0)
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, reach, depth), Color(0.2, 0.06, 0.03, 0.4 * fade))
	_ellipse(Vector2.ZERO, reach, depth, Color(1.0, 0.45, 0.1, 0.5 * fade), 3.0)
	for i in 18:
		var ang := TAU * _h(i)
		var rr := sqrt(_h(i + 30))
		var p := Vector2(cos(ang) * reach * rr, sin(ang) * depth * rr)
		_flame(p, 9.0, (22.0 + 16.0 * sin(age * 13.0 + i * 2.1)) * fade, 0.0, fade)


## A ring round the crater with a broken, jagged edge (so it reads as cracked road, not a smooth oval).
func _jag_ring(f: float, col: Color, k: int) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var ang := TAU * i / 28.0
		var rr := f * (1.0 + (_h(i + k * 31) - 0.5) * 0.18)
		pts.append(Vector2(cos(ang) * reach * rr, 4.0 + sin(ang) * depth * rr))
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, Color(0.05, 0.04, 0.05, col.a), 2.0)


## Titanfall is three pictures so the mech stands IN it: the crater and cracks lie under everything
## ("titanfall_ground", z -1), the far slabs and dust stand behind the mech ("titanfall_back"), and
## the shock burst, near slabs, near dust and flying rocks are in front of it ("titanfall").
func _draw_titanfall_ground() -> void:
	var pop := _ease(age / 0.12)
	var sink := clampf((life - age) / 0.4, 0.0, 1.0)
	var heat := clampf(1.0 - age / life, 0.0, 1.0)
	# the crater: broken rings of road stepping down to a molten middle
	_jag_ring(0.62 * pop, Color(0.1, 0.085, 0.095, sink), 0)
	_jag_ring(0.52 * pop, Color(0.16, 0.14, 0.14, sink), 1)
	_jag_ring(0.42 * pop, Color(0.27, 0.11, 0.04, sink), 2)
	_jag_ring(0.3 * pop, Color(0.75, 0.31, 0.05, sink * (0.4 + 0.6 * heat)), 3)
	_jag_ring(0.16 * pop, Color(1.0, 0.67, 0.2, sink * heat), 4)
	# cracks racing out, glowing inside
	for i in 20:
		var ang := TAU * (i + _h(i) * 0.6) / 20.0
		var r := reach * (0.85 + _h(i + 20) * 0.5) * pop
		var pts := PackedVector2Array([Vector2.ZERO])
		for k in range(1, 5):
			pts.append(Vector2(cos(ang) * r * k / 4.0 + (_h(i * 7 + k) - 0.5) * 18.0, sin(ang) * depth * (r / reach) * k / 4.0 + (_h(i * 5 + k) - 0.5) * 8.0))
		draw_polyline(pts, Color(1.0, 0.6, 0.16, sink * heat), 7.0)
		draw_polyline(pts, Color(0.06, 0.05, 0.06, 0.95 * sink), 3.0)


## `side` 0 = the far half (behind the mech), 1 = the near half plus the shock burst and the rocks.
func _draw_titanfall(side: int) -> void:
	var sink := clampf((life - age) / 0.4, 0.0, 1.0)
	var ring := _ease(age / 0.35)
	if side == 1:
		# shock rings and the pressure dome, over the mech
		for k in 3:
			var rr := (1.0 + 0.2 + k * 0.12) * ring
			_ellipse(Vector2.ZERO, reach * rr, depth * rr, Color(1.0, 0.78, 0.43, (1.0 - ring) * (1.0 - k * 0.3)), 6.0 - k * 2.0)
		if ring < 1.0:
			draw_arc(Vector2(0.0, -20.0), reach * 1.1 * ring, PI * 1.1, PI * 1.9, 24, Color(1.0, 0.86, 0.63, (1.0 - ring) * 0.6), 5.0)
	var slabs: Array = RockArt.slabs()
	var chunks: Array = RockArt.chunks()
	# dust in stepped puffs, then the slabs: the far side first so the near ones overlap them
	for i in 14:
		var ang := TAU * i / 14.0
		if (sin(ang) < -0.01) != (side == 0):
			continue
		var c := Vector2(cos(ang) * (reach + 80.0) * ring, sin(ang) * (depth + 26.0) * ring - 16.0 - age * 30.0)
		var da := clampf(1.2 - age / life * 1.4, 0.0, 1.0)
		draw_circle(c, 46.0, Color(0.38, 0.34, 0.31, 0.55 * da))
		draw_circle(c + Vector2(-4.0, -6.0), 32.0, Color(0.53, 0.48, 0.42, 0.6 * da))
		draw_circle(c + Vector2(-8.0, -12.0), 16.0, Color(0.69, 0.64, 0.57, 0.65 * da))
	var up := _ease(age / 0.14) * sink
	for pass_ in 1:
		for i in 22:
			var ang := TAU * i / 22.0
			if (sin(ang) < 0.0) != (side == 0):
				continue
			var tex: Texture2D = slabs[i % slabs.size()]
			var w := tex.get_width()
			var h := tex.get_height()
			var show := int(h * up * (0.72 if sin(ang) < -0.2 else 1.0) * (0.8 + 0.2 * _h(i)))
			if show < 3:
				continue
			var foot := Vector2(cos(ang) * reach * 0.94, sin(ang) * depth * 0.94 + 6.0)
			var lean := cos(ang) * 0.36       # the slabs lean out from the middle
			# a sheared picture: its foot stays put, its top leans; only the part that has risen is shown
			draw_set_transform_matrix(Transform2D(Vector2(1.0, 0.0), Vector2(-lean, 1.0), foot + Vector2(0.0, -sort_shift)))
			draw_texture_rect_region(tex, Rect2(-w, -show * 2.0, w * 2.0, show * 2.0), Rect2(0.0, 0.0, w, show))
	draw_set_transform(Vector2(0.0, -sort_shift), 0.0, Vector2.ONE)
	if side == 0:
		return
	# chunks of road thrown through the air
	for i in 26:
		var ang := TAU * _h(i + 300)
		var speed := 260.0 + _h(i + 330) * 380.0
		var vy := 620.0 + _h(i + 360) * 520.0
		var y := vy * age - 1500.0 * age * age
		if y < 0.0:
			continue
		var tex: Texture2D = chunks[i % chunks.size()]
		var at := Vector2(cos(ang) * speed * age, sin(ang) * depth * 0.6 - y)
		var sz := tex.get_width() * 2.0
		draw_texture_rect(tex, Rect2(at - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false)


## One ice crystal picture standing with its foot at `foot`, `grow` 0..1 of its height, leaning by `lean`.
func _shard(i: int, foot: Vector2, grow: float, lean: float, alpha: float, big: float = 1.0) -> void:
	var shards: Array = IceArt.shards()
	var tex: Texture2D = shards[i % shards.size()]
	var w := tex.get_width() * big
	var h := tex.get_height() * 2.0 * big * grow
	if h < 4.0:
		return
	draw_set_transform_matrix(Transform2D(Vector2(1.0, 0.0), Vector2(-lean, 1.0), foot + Vector2(0.0, -sort_shift)))
	draw_texture_rect(tex, Rect2(-w, -h, w * 2.0, h), false, Color(1.0, 1.0, 1.0, alpha))
	draw_set_transform(Vector2(0.0, -sort_shift), 0.0, Vector2.ONE)


## ABSOLUTE ZERO, on the road (under the mech and the robots): frost racing out both ways.
func _draw_frost_ground() -> void:
	var out := _ease(age / 0.45)
	var fade := clampf((life - age) / 0.6, 0.0, 1.0)
	var patches: Array = IceArt.patches()
	for i in 30:
		var fx := (float(i) / 29.0 * 2.0 - 1.0) * reach
		if absf(fx) > reach * out:
			continue
		var tex: Texture2D = patches[i % patches.size()]
		var sz := Vector2(tex.get_width(), tex.get_height()) * 2.0
		var at := Vector2(fx + (_h(i) - 0.5) * 50.0, (_h(i + 40) - 0.5) * 2.0 * depth)
		draw_texture_rect(tex, Rect2(at - sz * 0.5, sz), false, Color(1.0, 1.0, 1.0, fade))


## ABSOLUTE ZERO, over the mech: the crystals on its back flare out, walls of frost roll away to both
## sides, needles of ice stand up along the road and snow fills the air.
func _draw_abszero() -> void:
	var fade := clampf((life - age) / 0.5, 0.0, 1.0)
	var out := _ease(age / 0.45)
	# needles of ice springing up along the near edge of the frost as it passes
	for i in 34:
		var fx := (float(i) / 33.0 * 2.0 - 1.0) * reach
		var t := age - absf(fx) / reach * 0.45
		if t <= 0.0:
			continue
		_shard(i * 5, Vector2(fx + (_h(i) - 0.5) * 30.0, depth * (0.55 + 0.4 * _h(i + 9))), _ease(t / 0.12) * fade, (_h(i + 70) - 0.5) * 0.5, 0.9, 0.45 + 0.3 * _h(i + 3))
	# the flare: a fan of crystals bursting from its back, with a cold glow behind them
	var flare := _ease(age / 0.1) * clampf((0.75 - age) / 0.3, 0.0, 1.0)
	var back := Vector2(-dir * tall * 0.16, -tall * 0.72)
	if flare > 0.0:
		draw_circle(back, tall * 0.42 * flare, Color(0.35, 0.7, 1.0, 0.16 * flare))
		draw_circle(back, tall * 0.28 * flare, Color(0.6, 0.88, 1.0, 0.2 * flare))
		var shards: Array = IceArt.shards()
		for i in 9:
			var ang := (-1.25 + i * 0.3) - dir * 0.35
			var tex: Texture2D = shards[(i * 2 + 1) % shards.size()]
			var w := float(tex.get_width())
			var h := tex.get_height() * 2.0 * flare * (1.25 if i % 2 == 0 else 0.9)
			draw_set_transform(back + Vector2(0.0, -sort_shift), ang, Vector2.ONE)
			draw_texture_rect(tex, Rect2(-w, -h - tall * 0.05, w * 2.0, h), false, Color(1.0, 1.0, 1.0, minf(flare * 1.5, 1.0)))
		draw_set_transform(Vector2(0.0, -sort_shift), 0.0, Vector2.ONE)
	# walls of frost rolling out to both sides
	if out < 1.0:
		for side in [-1.0, 1.0]:
			for k in 4:
				var cx: float = side * reach * clampf(out - k * 0.09, 0.0, 1.0)
				if absf(cx) < 40.0:
					continue
				var a := (1.0 - out) * (0.95 - k * 0.2)
				var mid := 0.0 if side > 0.0 else PI
				draw_arc(Vector2(cx - side * 150.0, -tall * 0.3), 170.0, mid - 1.05, mid + 1.05, 14, Color(0.92, 0.98, 1.0, a), 6.0 - k)
				draw_arc(Vector2(cx - side * 150.0, -tall * 0.3), 158.0, mid - 0.9, mid + 0.9, 12, Color(0.55, 0.82, 1.0, a * 0.5), 9.0)
	# snow: square flecks blown outwards, some with a short streak
	for i in 70:
		var sx := (_h(i + 200) * 2.0 - 1.0) * reach * minf(out + 0.1, 1.0)
		var sy := -_h(i + 300) * tall * 1.5 + age * (30.0 + 60.0 * _h(i + 400))
		var s := 3.0 + float(i % 2) * 2.0
		var drift := signf(sx) * age * 90.0
		draw_rect(Rect2(sx + drift, sy, s, s), Color(0.94, 0.98, 1.0, fade * 0.9))
		if i % 6 == 0:
			draw_line(Vector2(sx + drift, sy + 2.0), Vector2(sx + drift - signf(sx) * 16.0, sy + 5.0), Color(0.85, 0.94, 1.0, fade * 0.5), 2.0)


## The crystal locked round one frozen robot. Two of these per robot: `sort_shift` below zero is the back
## of the cluster (behind the robot), above zero the see-through front. `tall` is the robot's size.
func _draw_icecrystal() -> void:
	var grow := _ease(age / 0.14) * clampf((life - age) / 0.15, 0.0, 1.0)
	if sort_shift < 0.0:
		draw_circle(Vector2(0.0, -70.0 * tall), 62.0 * tall * grow, Color(0.3, 0.65, 1.0, 0.14))
		for k in 3:
			_shard(5 - k, Vector2([-30.0, 4.0, 34.0][k] * tall, 2.0), grow, [0.22, -0.04, -0.24][k], 0.95, tall * [1.2, 1.45, 1.15][k])
	else:
		for k in 4:
			_shard(k + 1, Vector2([-46.0, -16.0, 20.0, 48.0][k] * tall, 8.0), grow, [0.3, 0.08, -0.1, -0.32][k], 0.55, tall * [0.9, 1.25, 1.1, 0.8][k])


## One textured flame standing with its foot at `foot`, `h` game units tall, leaning by `lean`. It flickers
## between two pictures and sways a little.
func _tongue(i: int, foot: Vector2, h: float, lean: float, alpha: float) -> void:
	if h < 6.0 or alpha <= 0.0:
		return
	var list: Array = FlameArt.tongues()
	var tex: Texture2D = list[(i + int(age * 9.0 + _h(i) * 4.0) % 2) % list.size()]
	var w := tex.get_width() * h / (tex.get_height() * 2.0) * 2.0
	w = clampf(w, 14.0, tex.get_width() * 1.6)
	draw_set_transform_matrix(Transform2D(Vector2(1.0, 0.0), Vector2(-lean - 0.08 * sin(age * 11.0 + i), 1.0), foot + Vector2(0.0, -sort_shift)))
	draw_texture_rect(tex, Rect2(-w, -h, w * 2.0, h), false, Color(1.0, 1.0, 1.0, alpha))
	draw_set_transform(Vector2(0.0, -sort_shift), 0.0, Vector2.ONE)


## Dreadblaze's SUPERNOVA (the end of the Blaze Lance): a dome of licking flames bursts out all round.
## `side` 0 = the far half (behind the creature), 1 = the near half and the shock burst (over it).
func _draw_supernova(side: int) -> void:
	var t := age / life
	var a := clampf((1.0 - t) * 2.2, 0.0, 1.0)
	var out := _ease(t * 1.5)
	for layer in 3:
		var n := 30 - layer * 4
		var rr := out * (1.0 - layer * 0.24)
		for i in n:
			var ang := TAU * (i + 0.5 * layer) / n
			if (sin(ang) < 0.0) != (side == 0):
				continue
			var p := Vector2(cos(ang) * reach * rr, sin(ang) * depth * rr + 4.0)
			var h := (tall * (0.22 + 0.3 * absf(cos(ang))) + 24.0 * sin(i * 2.3 + age * 30.0)) * (1.0 - layer * 0.2) * minf(a * 1.5, 1.0)
			_tongue(i + layer * 2, p, h, cos(ang) * 0.4, a)
	if side == 1:
		# the shock burst: see-through rings and a dome arc racing ahead of the flames
		var ring := _ease(t * 2.2)
		for k in 3:
			var r2 := (1.05 + k * 0.12) * ring
			_ellipse(Vector2.ZERO, reach * r2, depth * r2, Color(1.0, 0.8, 0.4, (1.0 - ring) * (1.0 - k * 0.3)), 7.0 - k * 2.0)
		if ring < 1.0:
			draw_arc(Vector2(0.0, -tall * 0.1), reach * ring, PI * 1.08, PI * 1.92, 28, Color(1.0, 0.85, 0.55, (1.0 - ring) * 0.55), 6.0)
		for i in 30:       # embers thrown up
			var ang := TAU * _h(i + 50)
			var d := out * (0.3 + 0.8 * _h(i + 90))
			var p := Vector2(cos(ang) * reach * d, sin(ang) * depth * d - tall * 0.9 * _h(i + 130) * out)
			var s := 4.0 + float(i % 2) * 2.0
			draw_rect(Rect2(p, Vector2(s, s)), [Color(1.0, 0.86, 0.43, a), Color(1.0, 0.55, 0.12, a), Color(0.6, 0.12, 0.05, a)][i % 3])


## The road burning under the Blaze Lance: flames springing up along the lane ahead of the creature
## as the beam passes over it. `reach` is how far, `dir` which way.
func _draw_roadfire() -> void:
	var fade := clampf((life - age) / 0.4, 0.0, 1.0)
	var n := int(reach / 34.0)
	for i in n:
		var fx := 60.0 + (i + _h(i) * 0.6) * 34.0
		var t := age - fx / 3200.0 - _h(i + 40) * 0.12
		if t <= 0.0:
			continue
		var h := (40.0 + 70.0 * _h(i + 80)) * _ease(t / 0.15) * fade * (0.8 + 0.2 * sin(age * 17.0 + i))
		_tongue(i, Vector2(dir * fx, (_h(i + 20) - 0.5) * 2.0 * depth), h, dir * 0.12, fade)


## Shivertail's GLACIER RUSH: a ridge of ice spikes bursts up along the dash, each as the creature passes it.
## Two of these: `sort_shift` below zero is the taller back row (behind the creature and the robots), above zero
## the shorter front row. `reach` is the length of the dash, `dir` its direction.
func _draw_glacier_ridge() -> void:
	var sink := clampf((life - age) / 0.4, 0.0, 1.0)
	var back := sort_shift < 0.0
	var n := 26
	for i in n:
		if (i % 2 == 0) != back:
			continue
		var fx := (i + 0.3 + 0.5 * _h(i)) / n * reach
		var t := age - fx / 1300.0
		if t <= 0.0:
			continue
		var big := (0.75 + 0.5 * _h(i + 30) + (0.35 if i % 6 == 0 else 0.0)) * (1.0 if back else 0.6)
		_shard(i * 3 + (2 if back else 0), Vector2(dir * fx, -8.0 if back else 10.0), _ease(t / 0.1) * sink, (_h(i + 60) - 0.5) * 0.5 - dir * 0.12, 0.95 if back else 0.8, big)


## The bow wave at Shivertail's nose while it rushes: curved walls of frost pushed ahead of it, streaks of cold
## air and snow torn back along its body. Follows the creature.
func _draw_rush_bow() -> void:
	var a := clampf((life - age) / 0.12, 0.0, 1.0)
	var mid := 0.0 if dir > 0.0 else PI
	for k in 3:
		draw_arc(Vector2(dir * (tall * 0.25 + k * 26.0), -tall * 0.3), tall * 0.34, mid - 1.0, mid + 1.0, 14, Color(0.9, 0.97, 1.0, a * (1.0 - k * 0.28)), 6.0 - k * 1.5)
	for i in 12:
		var y := -tall * (0.06 + 0.05 * i)
		var x0 := -dir * (tall * 0.3 + 60.0 * _h(i))
		draw_line(Vector2(x0, y), Vector2(x0 - dir * (120.0 + 160.0 * _h(i + 20)), y), Color(0.82, 0.94, 1.0, 0.6 * a), 3.0)
	for i in 24:
		var p := Vector2(-dir * (tall * 0.2 + fmod(_h(i + 50) * 400.0 + age * 900.0, 420.0)), -tall * 0.7 * _h(i + 80))
		draw_rect(Rect2(p, Vector2(4.0, 4.0)), Color(1.0, 1.0, 1.0, a))


## Voltwing's THUNDER DIVE, on the road (under the creature and the robots): the strike spreads out as a web
## of crawling arcs inside widening rings.
func _draw_thunder_ground() -> void:
	var t := age / life
	var a := clampf((1.0 - t) * 1.8, 0.0, 1.0)
	var out := _ease(t * 2.5)
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, reach * out, depth * out), Color(1.0, 0.95, 0.5, 0.14 * a))
	for k in 3:
		var rr := out * (1.0 - k * 0.2)
		_ellipse(Vector2.ZERO, reach * rr, depth * rr, Color(1.0, 0.94, 0.54, a * (1.0 - k * 0.25)), 5.0 - k * 1.5)
	for i in 14:
		var ang := TAU * (i + _h(i) * 0.5) / 14.0
		var rr := out * (0.8 + 0.35 * _h(i + 20))
		_bolt(Vector2.ZERO, Vector2(cos(ang) * reach * rr, sin(ang) * depth * rr), Color(0.75, 0.94, 1.0, a), 2.5, 9.0, i)
	draw_circle(Vector2.ZERO, 26.0 * a, Color(1.0, 1.0, 0.92, a))


## THUNDER DIVE, standing up. `side` 0 = the pillar's wide glow (behind the creature); 1 = the see-through core,
## the bolts running down it, the shock arcs off both wings, sparks, and the arcs that jump to each robot
## it struck (`points`: where they are from the landing spot).
func _draw_thunder(side: int) -> void:
	var t := age / life
	var a := clampf((1.0 - t) * 1.6, 0.0, 1.0)
	var top := -900.0
	var wide := tall * 0.34
	if side == 0:
		draw_colored_polygon(PackedVector2Array([Vector2(-wide * 1.3, top), Vector2(wide * 1.3, top), Vector2(wide, 0.0), Vector2(-wide, 0.0)]), Color(1.0, 0.94, 0.55, 0.4 * a))
		draw_colored_polygon(PackedVector2Array([Vector2(-wide * 0.6, top), Vector2(wide * 0.6, top), Vector2(wide * 0.4, 0.0), Vector2(-wide * 0.4, 0.0)]), Color(1.0, 1.0, 0.86, 0.6 * a))
		return
	draw_colored_polygon(PackedVector2Array([Vector2(-wide * 0.5, top), Vector2(wide * 0.5, top), Vector2(wide * 0.34, 0.0), Vector2(-wide * 0.34, 0.0)]), Color(1.0, 1.0, 0.9, 0.22 * a))
	for k in 5:
		_bolt(Vector2((_h(k) - 0.5) * wide * 2.0, top), Vector2((_h(k + 9) - 0.5) * wide * 1.6, 0.0), Color(1.0, 0.94, 0.54, a), 3.5, 26.0, k + 40, 2)
	# the shock off both wings: see-through arcs racing outwards
	var out := _ease(t * 2.0)
	for sgn in [-1.0, 1.0]:
		var mid := 0.0 if sgn > 0.0 else PI
		for k in 3:
			draw_arc(Vector2(sgn * (tall * 0.2 + (60.0 + k * 34.0) * out), -tall * 0.45), tall * 0.3, mid - 1.0, mid + 1.0, 14, Color(1.0, 0.98, 0.78, a * (0.9 - k * 0.25)), 5.0 - k)
	# lightning jumping to every robot it struck
	for i in points.size():
		var q: Vector2 = points[i]
		_bolt(Vector2(signf(q.x) * tall * 0.2, -tall * 0.35), q + Vector2(0.0, -90.0), Color(1.0, 0.94, 0.54, a), 3.5, 16.0, i + 70, 1)
		draw_circle(q + Vector2(0.0, -90.0), 20.0 * a, Color(1.0, 0.98, 0.7, 0.45 * a))
	for i in 30:
		var p := Vector2((_h(i + 100) - 0.5) * reach * 2.2, -_h(i + 140) * tall * 1.1 - age * 60.0)
		draw_rect(Rect2(p, Vector2(4.0, 4.0)), Color(1.0, 0.98, 0.75, a))
