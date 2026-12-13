extends Node2D
## The VOID WARPER's rift warp (the designer's idea). Sometimes, when its dark-energy
## stream hits a robot or a Riftborn, a little rift opens under it and swallows it,
## it pops out of a second rift HIGH up in the sky, hangs there for a moment, then
## crashes down wrapped in purple rift fire and takes massive fall damage. The crash
## knocks over and scorches anything close by in its lane.
##
## While it happens this node is a child of the enemy (so it draws over it) and drives
## it: enemy.gd / riftborn.gd skip their own thinking while `warp` is set, and
## can_be_hit() is false, so it can't be warped twice or shot while it is away.
## Bosses, kaiju and rooted Riftborn are far too big (or stuck in the ground) to warp:
## they get a VOID FLARE instead, a burst of rift fire that does extra damage.
##
## A second copy with `crash_only` set is the burst of fire left on the ground.

const Cfg = preload("res://scripts/config.gd")

const SINK := 0.28            # seconds being swallowed by the rift where it stands
const HANG := 0.42            # seconds hanging high in the sky before it falls
const WARP_HEIGHT := 400.0    # how high it pops out (near the top of the screen)
const THROW_DOWN := 250.0     # thrown downwards at the start of the fall
const FALL_GRAVITY := 3600.0  # falls faster than normal: it is pulled down by the rift
const CRASH_DAMAGE := 10      # fall damage: this much...
const CRASH_SHARE := 0.5      # ...plus this share of its full health
const SPLASH_REACH := 140.0   # the crash hits others this close (along the street) in its lane
const SPLASH_DAMAGE := 4
const VOID_BURN := 3.0        # seconds of purple rift fire after the crash
const FLARE_DAMAGE := 8       # bosses: extra damage of a void flare
const COOLDOWN := 2.5         # an enemy can't be warped again this soon after landing
const BURST_TIME := 0.55      # how long the crash's ring of fire lasts

const PINK := Color("ff4ae0")
const PURPLE := Color("9a3aff")
const DEEP := Color("3a1060")
const PALE := Color("f6d0ff")

var e = null              # the enemy being warped
var dir := 1.0            # the way the shot was flying (the crash knocks that way)
var phase := 0            # 0 swallowed, 1 hanging in the sky, 2 falling
var t := 0.0
var fall_speed := 0.0
var crash_only := false   # just the ring of fire on the ground after a crash or flare
var big := 1.0            # size of that ring


## Called by player_shot.gd when a Void Warper shot rolls a warp. Returns true if
## something happened.
static func try_warp(enemy, shot_dir: float) -> bool:
	if enemy == null or not is_instance_valid(enemy) or not enemy.can_be_hit():
		return false
	var now := Engine.get_physics_frames()   # game time (cooldowns count physics frames)
	var cool := int(COOLDOWN * Engine.physics_ticks_per_second)
	if now < int(enemy.get_meta("warp_ready", 0)):
		return false
	var script = load("res://scripts/rift_warp.gd")
	if not ("warp" in enemy) or enemy.get("rooted") == true or enemy.is_in_group("rivals"):   # (a PvP rival: the flare)
		# too big to warp (boss, kaiju) or stuck in the ground: a void flare instead
		enemy.set_meta("warp_ready", now + cool)
		enemy.take_shot(FLARE_DAMAGE, shot_dir, 0.0)
		if enemy.has_method("burn"):
			enemy.burn(VOID_BURN)
		if "burn_void" in enemy:
			enemy.burn_void = true
		var fx = script.new()
		fx.crash_only = true
		fx.big = 1.6 if not ("warp" in enemy) else 1.0
		fx.position = enemy.position
		enemy.get_parent().add_child(fx)
		Audio.play("sizzle", 0.6)
		Audio.play("plasma", 0.55, -2.0)
		var game = enemy.get_tree().get_first_node_in_group("game")
		if game != null:
			game.shake(4.0)
			game.light(enemy.position, 120.0, 220.0, Color(0.8, 0.3, 1.0, 0.9), 0.35)
		return true
	var w = script.new()
	w.e = enemy
	w.dir = shot_dir
	enemy.warp = w
	enemy.add_child(w)
	return true


func _ready() -> void:
	if crash_only:
		z_index = 1
		return
	e.vert_speed = 0.0
	e.knock_speed = 0.0
	e._set_state(e.State.HURT)
	Audio.play("sizzle", 1.6, -2.0)
	Audio.play("plasma", 0.7, -3.0)
	var game = _game()
	if game != null:
		game.light(e.position, 20.0, 120.0, Color(0.7, 0.25, 1.0, 0.8), 0.3)


func _game():
	return get_tree().get_first_node_in_group("game")


func _physics_process(delta: float) -> void:
	t += delta
	if crash_only:
		if t >= BURST_TIME:
			queue_free()
		queue_redraw()
		return
	if not is_instance_valid(e):
		queue_free()
		return
	e.flash = maxf(e.flash - delta, 0.0)
	match phase:
		0:
			# being swallowed: fades into the rift
			e.self_modulate.a = 1.0 - clampf(t / SINK, 0.0, 1.0)
			if Engine.get_physics_frames() % 3 == 0:
				Cfg.sparks(e.get_parent(), e.position, randf_range(10.0, 90.0), randf_range(-1.0, 1.0), PINK, 1)
			if t >= SINK:
				phase = 1
				t = 0.0
				e.height = WARP_HEIGHT
				Audio.play("plasma", 1.3, -3.0)
				var game = _game()
				if game != null:
					game.light(e.position, WARP_HEIGHT, 160.0, Color(0.8, 0.3, 1.0, 0.9), 0.3)
		1:
			# pops out of a rift in the sky, flailing
			e.self_modulate = Color(1.35, 0.75, 1.6, clampf(t / 0.12, 0.0, 1.0))   # glowing with rift fire
			e.height = WARP_HEIGHT + sin(t * 40.0) * 3.0
			if t >= HANG:
				phase = 2
				t = 0.0
				fall_speed = THROW_DOWN
				Audio.play("dash", 0.6, -2.0)
		2:
			# crashing down wrapped in rift fire
			e.self_modulate = Color(1.35, 0.75, 1.6, 1.0)
			fall_speed += FALL_GRAVITY * delta
			e.height = maxf(0.0, e.height - fall_speed * delta)
			if Engine.get_physics_frames() % 2 == 0:
				Cfg.sparks(e.get_parent(), e.position, e.height + randf_range(20.0, 120.0) * e.stats.size, 0.0,
					[PINK, PURPLE, PALE].pick_random(), 1)
			if e.height <= 0.0:
				_crash()
				return
	queue_redraw()


## It hits the ground: massive fall damage, rift fire, and a shockwave in its lane.
func _crash() -> void:
	var enemy = e
	enemy.height = 0.0
	enemy.self_modulate = Color.WHITE
	enemy.warp = null
	enemy.set_meta("warp_ready", Engine.get_physics_frames() + int(COOLDOWN * Engine.physics_ticks_per_second))
	var dmg := CRASH_DAMAGE + int(ceil(enemy.max_hp * CRASH_SHARE))
	enemy.take_hit(dmg, dir, true)
	enemy.burn(VOID_BURN)
	enemy.burn_void = true
	var world: Node = enemy.get_parent()
	for o in get_tree().get_nodes_in_group("enemies"):
		if o == enemy or not o.can_be_hit() or not is_instance_valid(o):
			continue
		if absf(o.position.x - enemy.position.x) < SPLASH_REACH and Cfg.same_lane(o.position.y, enemy.position.y) \
				and o.get("height") != null and o.height < 120.0:
			o.take_hit(SPLASH_DAMAGE, signf(o.position.x - enemy.position.x + 0.01), true)
			if o.has_method("burn"):
				o.burn(VOID_BURN)
			if "burn_void" in o:
				o.burn_void = true
	Audio.play("quake", 1.1)
	Audio.play("hit_big", 0.7)
	Audio.play("sizzle", 0.8)
	var game = _game()
	if game != null:
		game.shake(10.0)
		game.hit_stop(0.05)
		game.light(enemy.position, 40.0, 260.0, Color(0.85, 0.3, 1.0, 1.0), 0.45)
	Cfg.sparks(world, enemy.position, 20.0, 1.0, PINK, 6)
	Cfg.sparks(world, enemy.position, 20.0, -1.0, PURPLE, 6)
	var fx = get_script().new()
	fx.crash_only = true
	fx.position = enemy.position
	world.add_child(fx)
	queue_free()


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if crash_only:
		_draw_burst()
		return
	if not is_instance_valid(e):
		return
	var size: float = e.stats.size
	match phase:
		0:
			_portal(Vector2.ZERO, 70.0 * size * clampf(t / 0.12, 0.2, 1.0), 0.35)
		1:
			var sky := Vector2(0.0, -WARP_HEIGHT - 90.0 * size)
			var open := clampf(1.0 - t / HANG, 0.0, 1.0)
			_portal(sky, 80.0 * size * (0.4 + 0.6 * open), 1.0)
			_flames(Vector2(0.0, -e.height), size, 0.7)
			_target_ring(size)
		2:
			# a streak of rift fire above it, flames all round it, and where it will land
			var top: float = -e.height - 150.0 * size
			var streak := clampf(fall_speed / 2400.0, 0.2, 1.0) * 220.0
			draw_line(Vector2(0.0, top), Vector2(0.0, top - streak), Color(PURPLE.r, PURPLE.g, PURPLE.b, 0.35), 46.0 * size)
			draw_line(Vector2(0.0, top + 30.0), Vector2(0.0, top - streak * 0.8), Color(PINK.r, PINK.g, PINK.b, 0.55), 22.0 * size)
			_flames(Vector2(0.0, -e.height), size, 1.0)
			_target_ring(size)


## A rift: an oval of nothing with a crackling pink and purple rim.
func _portal(c: Vector2, r: float, squash: float) -> void:
	var ms := Time.get_ticks_msec() * 0.001
	draw_colored_polygon(Cfg.ellipse_points(c, r * 1.15, r * squash * 1.15), Color(PURPLE.r, PURPLE.g, PURPLE.b, 0.45))
	draw_colored_polygon(Cfg.ellipse_points(c, r, r * squash), DEEP)
	draw_colored_polygon(Cfg.ellipse_points(c, r * 0.7, r * squash * 0.7), Color(0.03, 0.0, 0.06))
	for i in 10:
		var a := TAU * i / 10.0 + ms * 3.0
		var p := c + Vector2(cos(a) * r, sin(a) * r * squash)
		var q := c + Vector2(cos(a + 0.4) * r * 1.2, sin(a + 0.4) * r * squash * 1.2)
		draw_line(p, q, PINK if i % 2 == 0 else PALE, 3.0)


## Purple rift fire wrapped round the enemy (feet at `feet`).
func _flames(feet: Vector2, size: float, strength: float) -> void:
	var ms := Time.get_ticks_msec() * 0.001
	var h := 140.0 * size
	draw_circle(Vector2(feet.x, feet.y - 70.0 * size), 62.0 * size, Color(PURPLE.r, PURPLE.g, PURPLE.b, 0.22 * strength))
	for i in 13:
		var x := (float(i) / 12.0 - 0.5) * 90.0 * size
		var y := feet.y - (0.15 + 0.7 * fmod(i * 0.37, 1.0)) * h
		var tall := (26.0 + 14.0 * sin(ms * 17.0 + i * 1.7)) * size * strength
		var w := 13.0 * size
		var base := Vector2(feet.x + x, y)
		var col: Color = [PINK, PURPLE, PALE][i % 3]
		col.a = 0.85
		draw_colored_polygon(PackedVector2Array([base + Vector2(-w, 0.0), base + Vector2(sin(ms * 11.0 + i) * 5.0, -tall),
			base + Vector2(w, 0.0), base + Vector2(0.0, w * 0.8)]), col)
	draw_circle(Vector2(feet.x, feet.y - h * 0.5), 26.0 * size, Color(PINK.r, PINK.g, PINK.b, 0.25 * strength))


## A purple ring on the ground marking where it will crash.
func _target_ring(size: float) -> void:
	var a := 0.45 + 0.35 * float(int(Time.get_ticks_msec() * 0.012) % 2)
	draw_arc(Vector2.ZERO, 46.0 * size, 0.0, TAU, 20, Color(PINK.r, PINK.g, PINK.b, a), 3.0)
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 46.0 * size, 12.0 * size), Color(PURPLE.r, PURPLE.g, PURPLE.b, 0.25))


## The crash: a ring of rift fire bursting out along the ground, with flames shooting up.
func _draw_burst() -> void:
	var k := clampf(t / BURST_TIME, 0.0, 1.0)
	var a := 1.0 - k
	var r := (40.0 + 150.0 * k) * big
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, r, r * 0.28), Color(DEEP.r, DEEP.g, DEEP.b, 0.5 * a))
	for ring in 2:
		var rr := r * (1.0 - ring * 0.25)
		var pts := Cfg.ellipse_points(Vector2.ZERO, rr, rr * 0.28)
		pts.append(pts[0])
		draw_polyline(pts, Color(PINK.r, PINK.g, PINK.b, a) if ring == 0 else Color(PALE.r, PALE.g, PALE.b, a), 5.0 - ring * 2.0)
	for i in 12:
		var ang := TAU * i / 12.0
		var base := Vector2(cos(ang) * r, sin(ang) * r * 0.28)
		var tall := (60.0 + 40.0 * sin(i * 2.3)) * big * (1.0 - k * 0.7)
		var col: Color = PINK if i % 2 == 0 else PURPLE
		col.a = a
		draw_colored_polygon(PackedVector2Array([base + Vector2(-9.0, 0.0) * big, base + Vector2(0.0, -tall),
			base + Vector2(9.0, 0.0) * big]), col)
	# a column of rift fire where it landed
	var col_h := 220.0 * big * (1.0 - k)
	draw_rect(Rect2(-22.0 * big, -col_h, 44.0 * big, col_h), Color(PURPLE.r, PURPLE.g, PURPLE.b, 0.35 * a))
	draw_rect(Rect2(-9.0 * big, -col_h, 18.0 * big, col_h), Color(PALE.r, PALE.g, PALE.b, 0.6 * a))
