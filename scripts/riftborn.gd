extends "res://scripts/enemy.gd"
## The RIFTBORN: living invaders from the Hollow Deep (THE RIFT WAR, world.gd).
## They use the robots' rules (enemy.gd: the lane rule, health bar, getting hit,
## drops, hard mode and co-op tuning) but are creatures, drawn in code, that burst
## into glowing goo and sparkles instead of breaking into parts.
##
## FLYERS hover above their lane; their shadow on the ground shows which lane that is.
##   skitterwing - a bat-winged swarmer: circles, screeches (the warning), then swoops
##                 down along its lane and climbs back up. Punch it while it is low,
##                 or aim up and shoot it.
##   spitbloat   - a floating sac of acid: drifts over the mech and drops acid globs
##                 onto a green target ring. Shoot it down (aim up).
## A shot only hits a flyer if it is at the flyer's height (hit_bottom() to hit_top()),
## so a level shot passes underneath; punches only reach it while it swoops low
## (SWOOP_REACH). Knocked down, a flyer drops to the ground, then flies back up.

const RIFT_KINDS := {
	"skitterwing": {"hp": 3, "speed": 190.0, "damage": 7, "range": 360.0, "windup": 0.55,
		"cooldown": [1.6, 2.6], "size": 0.9, "hurt_time": 0.25, "knock": 120.0, "fly": 230.0,
		"body": Color("3a2450"), "trim": Color("7cff6a"),
		"drops": [["gold", 1.0, 2, 3], ["energy", 0.2, 1, 1], ["titanium", 0.03, 1, 1]]},
	"spitbloat": {"hp": 5, "speed": 120.0, "damage": 9, "range": 340.0, "windup": 0.8,
		"cooldown": [2.4, 3.4], "size": 1.1, "hurt_time": 0.2, "knock": 60.0, "fly": 280.0,
		"body": Color("4f7a35"), "trim": Color("c8ff5a"),
		"drops": [["gold", 1.0, 3, 4], ["repair", 0.25, 1, 1], ["iron", 0.3, 1, 1], ["titanium", 0.04, 1, 1]]},
}

const SWOOP_TIME := 0.95        # seconds a skitterwing's dive takes
const SWOOP_SPEED := 480.0      # how fast it shoots along the street while diving
const SWOOP_LOW := 40.0         # the lowest point of the dive
const SWOOP_REACH := 110.0      # below this height a flyer can be punched (and its dive hits)
const GOO := Color("7cff6a")
const DRAW_SCALE := 1.5

var fly_h := 230.0              # its cruising height (a little different for each one)
var bob := 0.0
var flap := 0.0
var swoop_hit := false          # has this dive already hit someone?


static func is_rift(k: String) -> bool:
	return RIFT_KINDS.has(k)


func _ready() -> void:
	stats = RIFT_KINDS[kind]
	max_hp = maxi(1, int(round(stats.hp * hp_mult)))
	hp = max_hp
	cooldown = randf_range(1.2, 2.2)
	fly_h = stats.fly * randf_range(0.88, 1.1)
	height = fly_h
	bob = randf() * TAU
	add_to_group("enemies")
	add_to_group("riftborn")


func _physics_process(delta: float) -> void:
	state_time += delta
	flash = maxf(flash - delta, 0.0)
	_burn(delta)
	chill_timer = maxf(chill_timer - delta, 0.0)
	var slow := 0.5 if chill_timer > 0.0 else 1.0
	cooldown -= delta * slow
	bob += delta * 2.4
	flap += delta * (16.0 if kind == "skitterwing" else 4.0) * slow
	if knock_speed != 0.0:
		_move(Vector2(knock_speed * delta, 0.0))
		knock_speed = move_toward(knock_speed, 0.0, 1400.0 * delta)
	if not entered and position.x > arena_min and position.x < arena_max:
		entered = true
	moving = false
	match state:
		State.WALK:
			_hover(delta, slow)
		State.WINDUP:
			_rise(delta, 0.5)
			if state_time >= stats.windup * windup_mult:
				_strike()
		State.LEAP:
			_swoop(delta)
		State.RECOVER:
			_rise(delta, 1.0)
			if state_time >= 0.5:
				_set_state(State.WALK)
		State.HURT:
			_rise(delta, 0.3)
			if state_time >= stats.hurt_time:
				_set_state(State.WALK)
		State.DOWN:
			_fall(delta)
			if height <= 0.0 and state_time >= 1.3:
				_set_state(State.WALK)   # flaps back up into the air
				cooldown = maxf(cooldown, 0.8)
		State.DEAD:
			_fall(delta)
			if height <= 0.0 and state_time >= 0.25:
				_explode()


## Fly towards its cruising height (with a gentle bob).
func _rise(delta: float, rate: float) -> void:
	var goal := fly_h + sin(bob) * 14.0
	height = move_toward(height, goal, 260.0 * rate * delta)
	vert_speed = 0.0


func _fall(delta: float) -> void:
	vert_speed -= GRAVITY * delta
	height = maxf(0.0, height + vert_speed * delta)
	if height <= 0.0:
		vert_speed = 0.0


## Follow the nearest mech: a skitterwing circles at a distance in its lane, a
## spitbloat drifts right over it.
func _hover(delta: float, slow: float) -> void:
	_rise(delta, 1.0)
	var target = _nearest_player()
	if target == null:
		return
	var dx: float = target.position.x - position.x
	if absf(dx) > 4.0:
		facing = signf(dx)
	side_timer -= delta
	if side_timer <= 0.0 or side == 0.0:
		side_timer = randf_range(1.0, 2.0)
		side = -signf(dx) if dx != 0.0 else 1.0
	var off: float = stats.range * 0.7 if kind == "skitterwing" else 30.0
	var goal := Vector2(target.position.x + side * off, target.position.y)
	goal.x = clampf(goal.x, arena_min + 20.0, arena_max - 20.0)
	var to_goal := goal - position
	var vel := Vector2(clampf(to_goal.x / 40.0, -1.0, 1.0), clampf(to_goal.y / 30.0, -0.7, 0.7))
	# keep out of each other's way
	for e in get_tree().get_nodes_in_group("riftborn"):
		if e != self and absf(e.position.x - position.x) < 60.0 and absf(e.position.y - position.y) < 30.0:
			vel.x += 0.5 if position.x >= e.position.x else -0.5
	vel *= stats.speed * speed_mult * slow * delta
	if vel.length() > 0.1:
		moving = true
		_move(vel)
	if cooldown > 0.0 or not entered:
		return
	if kind == "skitterwing":
		if absf(dx) > 110.0 and absf(dx) < stats.range + 60.0 and Cfg.same_lane(target.position.y, position.y):
			_set_state(State.WINDUP)
			Audio.play("fang", 1.6, -4.0)   # a screech: the warning
	elif absf(dx) < stats.range:
		_set_state(State.WINDUP)


func _strike() -> void:
	cooldown = randf_range(stats.cooldown[0], stats.cooldown[1])
	if kind == "skitterwing":
		var target = _nearest_player()
		if target != null and absf(target.position.x - position.x) > 4.0:
			facing = signf(target.position.x - position.x)
		_set_state(State.LEAP)
		swoop_hit = false
		return
	# spitbloat: an acid glob falls onto the mech's spot (a green ring warns first)
	_set_state(State.RECOVER)
	var target = _nearest_player()
	if target == null:
		return
	var glob = Shell.new()
	glob.kind = "acid"
	glob.position = target.position
	glob.player_damage = damage()
	glob.radius = 60.0
	glob.enemy_damage = 0   # the invaders' acid only hurts mechs
	glob.drop_from = height + 40.0
	glob.fall_time = 0.9
	get_parent().add_child(glob)
	Audio.play("acid", 0.7)


## The skitterwing's dive: down to SWOOP_LOW and back up, shooting along its lane.
func _swoop(_delta: float) -> void:
	var t := clampf(state_time / SWOOP_TIME, 0.0, 1.0)
	height = lerpf(fly_h, SWOOP_LOW, sin(t * PI))
	_move(Vector2(facing * SWOOP_SPEED * speed_mult * get_physics_process_delta_time(), 0.0))
	moving = true
	if not swoop_hit and height < SWOOP_REACH:
		for p in get_tree().get_nodes_in_group("players"):
			if absf(p.position.x - position.x) < 60.0 and Cfg.same_lane(p.position.y, position.y) \
					and absf(p.height - height) < 110.0:
				p.take_hit(damage(), facing)
				swoop_hit = true
				break
	if t >= 1.0:
		_set_state(State.RECOVER)


## Flying: nothing on the ground gets in the way.
func _move(step: Vector2) -> void:
	var target := position + step
	if entered:
		target.x = clampf(target.x, arena_min, arena_max)
	target.y = clampf(target.y, Cfg.LANE_TOP, Cfg.LANE_BOTTOM)
	position = target


# ---------------------------------------------------------------- getting hit

## Fists only reach a flyer while it is low (diving, or knocked down).
func in_reach(attacker_pos: Vector2, attacker_facing: float, reach: float) -> bool:
	return height < SWOOP_REACH and super(attacker_pos, attacker_facing, reach)


## A shot hits only between these heights (player_shot.gd).
func hit_top() -> float:
	return height + 70.0 * stats.size


func hit_bottom() -> float:
	return height - 50.0 * stats.size


## It bursts into glowing goo and sparkles (no robot parts).
func _explode() -> void:
	set_physics_process(false)
	remove_from_group("enemies")
	remove_from_group("riftborn")
	Audio.play("sizzle", 1.3)
	Audio.play("sparkle", 1.1, -6.0)
	var size: float = stats.size
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		game.drop_items(position, stats.drops)
		if game.has_method("light"):
			game.light(position, 40.0 * size, 120.0 * size, Color(0.5, 1.0, 0.4, 0.8), 0.35)
	Cfg.sparks(get_parent(), position, 40.0 * size, 1.0, GOO, 5)
	Cfg.sparks(get_parent(), position, 40.0 * size, -1.0, Color("fff8b0"), 5)
	var room := Cfg.debris_room(get_tree())
	for i in mini(10, room):
		var d = Debris.new()
		d.position = position + Vector2(randf_range(-26.0, 26.0) * size, randf_range(-50.0, -10.0) * size)
		d.ground_y = position.y + randf_range(-4.0, 8.0)
		d.velocity = Vector2(randf_range(-300.0, 300.0), randf_range(-700.0, -250.0))
		d.spin = randf_range(-6.0, 6.0)
		var s := randf_range(7.0, 14.0)
		d.size = Vector2(s, s * 0.8)
		d.color = [GOO, stats.trim, stats.body.lightened(0.2), Color("e8fff0")].pick_random()
		get_parent().add_child.call_deferred(d)
	died.emit(self)
	queue_free()


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var size: float = stats.size
	var shadow_scale := clampf(1.0 - height / 500.0, 0.4, 1.0) * size
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 40.0 * shadow_scale, 10.0 * shadow_scale),
		Color(0.0, 0.0, 0.0, 0.35))
	var tint := Color(5.0, 5.0, 5.0) if flash > 0.0 else Color.WHITE
	if flash <= 0.0 and chill_timer > 0.0:
		tint = Color(0.6, 0.85, 1.4)
	if flash <= 0.0 and burn_timer > 0.0:
		tint = Color(1.5, 0.85, 0.55)
	if state == State.WINDUP and int(state_time * 12.0) % 2 == 1:
		tint = Color(1.5, 1.5, 1.2)
	var tip := 0.0
	if state == State.DOWN or state == State.DEAD:
		tip = -facing * PI * 0.5 * clampf(state_time / 0.3, 0.0, 1.0) * (1.0 if height <= 0.0 else 0.4)
	var art := size * DRAW_SCALE   # drawn bigger than its numbers: the world is shown at half resolution
	draw_set_transform(Vector2(0.0, -height - 30.0 * size), tip, Vector2(facing * art, art))
	if kind == "skitterwing":
		_draw_skitterwing(tint)
	else:
		_draw_spitbloat(tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if state != State.DEAD:
		var w := 56.0 * size
		var top := -height - 90.0 * size
		draw_rect(Rect2(-w * 0.5 - 2.0, top - 2.0, w + 4.0, 10.0), Color(0.0, 0.0, 0.0, 0.7))
		var frac := clampf(float(hp) / float(max_hp), 0.0, 1.0)
		var col := Color("5ee35e") if frac > 0.5 else (Color("ffcf3a") if frac > 0.25 else Color("ff4a3a"))
		draw_rect(Rect2(-w * 0.5, top, w * frac, 6.0), col)


## A bat-winged swarmer facing right: dark body, glowing green eyes, fangs, spiked tail.
func _draw_skitterwing(tint: Color) -> void:
	var body: Color = stats.body * tint
	var dark: Color = stats.body.darkened(0.45) * tint
	var glow: Color = stats.trim
	var beat := sin(flap)
	if state == State.LEAP:
		beat = -0.6   # wings swept back in the dive
	# far wing (behind the body)
	_wing(Vector2(-4, -6), beat * 0.8, dark, 0.8)
	# tail with a barb
	var tail := PackedVector2Array([Vector2(-18, 2), Vector2(-34, 6 + sin(flap * 0.5) * 4.0), Vector2(-48, 2)])
	draw_polyline(tail, Color(0.05, 0.03, 0.08), 6.0)
	draw_polyline(tail, body, 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-46, -4), Vector2(-58, 2), Vector2(-46, 8)]), glow * tint)
	# body and head
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0, 0), 24.0, 15.0, 14), Color(0.05, 0.03, 0.08))
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0, 0), 21.0, 12.0, 14), body)
	draw_colored_polygon(Cfg.ellipse_points(Vector2(-4, -4), 12.0, 5.0, 10), body.lightened(0.15))
	draw_circle(Vector2(22, -4), 13.0, Color(0.05, 0.03, 0.08))
	draw_circle(Vector2(22, -4), 11.0, body)
	draw_colored_polygon(PackedVector2Array([Vector2(18, -12), Vector2(14, -24), Vector2(24, -14)]), dark)   # ears
	draw_circle(Vector2(27, -7), 7.0, Color(glow, 0.25))
	draw_circle(Vector2(27, -7), 3.0, glow)
	draw_circle(Vector2(20, -8), 2.5, glow)
	for k in 2:   # fangs
		var x := 26.0 + k * 5.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, 2), Vector2(x + 3, 2), Vector2(x + 1.5, 9)]), Color("f0f0f8"))
	# near wing (in front)
	_wing(Vector2(2, -4), beat, body, 1.0)


func _wing(root: Vector2, beat: float, col: Color, scale_: float) -> void:
	var up := -beat * 44.0 * scale_
	var pts := PackedVector2Array([root, root + Vector2(-20, up * 0.5 - 10), root + Vector2(-62, up - 6) * scale_,
		root + Vector2(-46, up * 0.6 + 8) * scale_, root + Vector2(-36, up * 0.5 + 2) * scale_,
		root + Vector2(-24, up * 0.3 + 12) * scale_, root + Vector2(-10, 10)])
	draw_colored_polygon(pts, col)
	var edge := pts.duplicate()
	edge.append(pts[0])
	draw_polyline(edge, Color(0.05, 0.03, 0.08), 2.0)
	draw_line(root, root + Vector2(-62, up - 6) * scale_, col.lightened(0.25), 2.0)   # wing bone


## A floating sac of acid: see-through green with veins and bubbles, a fleshy cap
## with three eyes on top, tendrils dangling underneath. It swells before it spits.
func _draw_spitbloat(tint: Color) -> void:
	var swell := 1.0
	if state == State.WINDUP:
		swell = 1.0 + 0.18 * clampf(state_time / (stats.windup * windup_mult), 0.0, 1.0)
	var r := 32.0 * swell
	var body: Color = stats.body * tint
	var glow: Color = stats.trim
	for k in 4:   # tendrils
		var x := -18.0 + k * 12.0
		var pts := PackedVector2Array()
		for s in 5:
			pts.append(Vector2(x + sin(flap + k + s * 0.8) * 5.0, r * 0.7 + s * 9.0))
		draw_polyline(pts, Color(0.05, 0.05, 0.04), 5.0)
		draw_polyline(pts, body.darkened(0.2), 3.0)
	draw_circle(Vector2.ZERO, r + 3.0, Color(0.05, 0.05, 0.04))
	draw_circle(Vector2.ZERO, r, Color(body, 0.95))
	draw_circle(Vector2(0, 4), r * 0.75, Color(glow, 0.35) * tint)
	for k in 5:   # bubbles rising inside
		var t := fmod(flap * 0.3 + k * 0.37, 1.0)
		draw_circle(Vector2(sin(k * 2.3) * r * 0.45, r * 0.5 - t * r), 3.0 + k % 2, Color(glow, 0.8 - t * 0.6))
	for k in 3:   # veins
		var a := -0.6 + k * 0.6
		draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * r * 0.95, Color(0.15, 0.3, 0.1, 0.6), 2.0)
	draw_circle(Vector2(-10, -12), r * 0.22, Color(1, 1, 1, 0.35))   # shine
	# the cap with three eyes, and the mouth underneath
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0, -r * 0.85), r * 0.7, r * 0.32, 14), body.darkened(0.35))
	for k in 3:
		draw_circle(Vector2(-10 + k * 10, -r * 0.85), 3.5, glow * tint)
	draw_colored_polygon(Cfg.ellipse_points(Vector2(4, r * 0.85), 8.0 * swell, 5.0 * swell, 10), Color(0.15, 0.05, 0.05))
