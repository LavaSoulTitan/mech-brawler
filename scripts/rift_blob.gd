extends Node2D
## RIFT TITAN's RIFT STORM (player._rift_storm): a blob of purple Riftborn energy.
##   "rise"  - a glob sprayed up out of the mech's shoulders. At the top of its flight it
##             bursts into Mechs.RIFT_SPLIT splodges (new blobs in "seek").
##   "seek"  - a splodge flies out a little, then homes in on its robot and rains down on it
##             (no robot: it falls onto a spot on the street).
##   "stuck" - stuck to the robot (or the street), it swells and flashes faster and faster,
##             then blows up: Mechs.RIFT_DAMAGE to that robot, half to anything right next to it.
## It ignores the lane rule on purpose: like Stormcaller's lightning, it hunts robots down.
## position = the spot on the street under it (x along the street, y = lane); lift = height.

const Cfg = preload("res://scripts/config.gd")
const Mechs = preload("res://scripts/mechs.gd")

const GRAVITY := 1500.0
const SEEK_ACCEL := 1700.0
const SEEK_MAX := 1150.0
const SCATTER_TIME := 0.18      # a splodge flies apart before it starts homing
const CATCH := 26.0             # this close (in the side view) and it sticks
const LIFE := 6.0               # gives up and blows wherever it is

const PURPLE := Color("8a2ee0")
const MAGENTA := Color("ff4ad8")
const CORE := Color("ffe0fa")

var stage := "rise"
var lift := 0.0
var vel := Vector3.ZERO         # x along the street, y across lanes, z = lift speed
var targets: Array = []         # rise: the robots its splodges go for (one each)
var by = null                   # the mech that made it (PvP: it never goes for its own mech)
var target = null               # seek / stuck: the robot it goes for (null = the street)
var spot := Vector2.ZERO        # where it lands when it has no robot
var stick_at := Vector2.ZERO    # stuck: offset on the robot (x, height on it)
var timer := 0.0
var fuse := 1.0
var age := 0.0
var damage := Mechs.RIFT_DAMAGE
var trail: Array = []           # recent side-view points for the streak behind it
var wob := 0.0


func _ready() -> void:
	z_index = 3
	wob = randf() * TAU


func _process(delta: float) -> void:
	age += delta
	match stage:
		"rise":
			_rise(delta)
		"seek":
			_seek(delta)
		"stuck":
			_stuck(delta)
	if stage != "stuck":
		trail.push_front(Vector2(position.x, position.y - lift))
		if trail.size() > 6:
			trail.pop_back()
	if age > LIFE and stage != "stuck":
		_detonate()
		return
	queue_redraw()


func _rise(delta: float) -> void:
	position += Vector2(vel.x, vel.y) * delta
	lift += vel.z * delta
	vel.z -= GRAVITY * delta
	if vel.z <= 120.0:
		_burst()


## The glob bursts in the air into splodges, each with its own robot to chase.
func _burst() -> void:
	var game = get_tree().get_first_node_in_group("game")
	for k in Mechs.RIFT_SPLIT:
		var s = get_script().new()
		s.stage = "seek"
		s.position = position
		s.lift = lift
		var ang := TAU * (k + randf() * 0.5) / Mechs.RIFT_SPLIT
		s.vel = Vector3(cos(ang) * 260.0, sin(ang) * 60.0, randf_range(80.0, 260.0))
		s.damage = damage
		if k < targets.size() and targets[k] != null:
			s.target = targets[k]
		else:
			s.spot = position + Vector2(randf_range(-160.0, 160.0), randf_range(-60.0, 60.0))
			s.spot.y = clampf(s.spot.y, Cfg.LANE_TOP, Cfg.LANE_BOTTOM)
		get_parent().add_child(s)
	Cfg.sparks(get_parent(), position, lift, 1.0, MAGENTA, 3)
	Cfg.sparks(get_parent(), position, lift, -1.0, PURPLE, 3)
	if game != null:
		game.light(position, lift, 120.0, Color(0.85, 0.3, 1.0, 0.8), 0.25)
	Audio.play("sizzle", 1.6, -6.0)
	queue_free()


func _seek(delta: float) -> void:
	if target != null and (not is_instance_valid(target) or not target.can_be_hit()):
		target = _nearest()
		if target == null:
			spot = Vector2(position.x, clampf(position.y, Cfg.LANE_TOP, Cfg.LANE_BOTTOM))
	var goal := Vector3(spot.x, spot.y, 0.0)
	if target != null:
		goal = Vector3(target.position.x, target.position.y, body_lift(target))
	var here := Vector3(position.x, position.y, lift)
	if age > SCATTER_TIME:
		var speed := minf(SEEK_MAX, (age - SCATTER_TIME) * SEEK_ACCEL + 200.0)
		var want := (goal - here).normalized() * speed
		vel = vel.lerp(want, minf(1.0, 7.0 * delta))
	else:
		vel.z -= GRAVITY * 0.3 * delta
	position += Vector2(vel.x, vel.y) * delta
	lift = maxf(0.0, lift + vel.z * delta)
	var gap := Vector2(goal.x - position.x, goal.z - lift).length() + absf(goal.y - position.y) * 0.5
	if gap < CATCH + vel.length() * delta:
		_stick()


func _stick() -> void:
	stage = "stuck"
	timer = 0.0
	fuse = randf_range(Mechs.RIFT_STICK.x, Mechs.RIFT_STICK.y)
	trail.clear()
	if target != null:
		stick_at = Vector2(randf_range(-22.0, 22.0), body_lift(target) + randf_range(-30.0, 30.0) - target_height(target))
	else:
		position = spot
		lift = 0.0
	Audio.play("acid", 1.5, -10.0)
	Cfg.sparks(get_parent(), position, lift, 1.0, MAGENTA, 2)


func _stuck(delta: float) -> void:
	timer += delta
	if target != null and is_instance_valid(target):
		position = target.position + Vector2(stick_at.x, 1.0)   # just in front of it (y-sort)
		lift = target_height(target) + stick_at.y
	if timer >= fuse:
		_detonate()


## Boom: the robot it is stuck to takes the full hit, anything right next to it half.
func _detonate() -> void:
	var game = get_tree().get_first_node_in_group("game")
	var stuck_to = target if target != null and is_instance_valid(target) and stage == "stuck" else null
	if stuck_to != null and stuck_to.can_be_hit():
		stuck_to.take_hit(damage, -signf(stick_at.x + 0.01), false)
	for e in Cfg.foes(get_tree(), by):
		if e == stuck_to or not e.can_be_hit():
			continue
		if absf(e.position.x - position.x) < Mechs.RIFT_SPLASH and absf(e.position.y - position.y) < Cfg.LANE_TOLERANCE * 1.5 \
				and absf(target_height(e) + 60.0 - lift) < 160.0:
			e.take_hit(maxi(1, damage / 2), signf(e.position.x - position.x + 0.01), false)
	for c in get_tree().get_nodes_in_group("breakable"):
		if absf(c.position.x - position.x) < Mechs.RIFT_SPLASH and absf(c.position.y - position.y) < Cfg.LANE_TOLERANCE * 1.5 and lift < 120.0:
			c.hit(signf(c.position.x - position.x + 0.01), 1)
	for k in 2:
		Cfg.sparks(get_parent(), position, lift, 1.0 - 2.0 * k, [MAGENTA, PURPLE][k], 4)
	if game != null:
		game.light(position, lift, 150.0, Color(0.9, 0.3, 1.0, 0.9), 0.3)
		game.shake(3.0)
	Audio.play("explosion", 1.7, -10.0)
	queue_free()


func _nearest():
	var best = null
	var best_d := Mechs.RIFT_RANGE
	for e in Cfg.foes(get_tree(), by):
		if e.can_be_hit():
			var d := absf(e.position.x - position.x) + absf(e.position.y - position.y)
			if d < best_d:
				best_d = d
				best = e
	return best


## How high off the street the robot is standing / flying.
static func target_height(e) -> float:
	var h = e.get("height")
	return float(h) if h != null else 0.0


## The middle of a robot's body, as a height above the street: where a splodge sticks.
static func body_lift(e) -> float:
	if e.has_method("hit_bottom"):
		return (e.hit_top() + e.hit_bottom()) * 0.5
	if e.has_method("hit_top"):
		return e.hit_top() * 0.5
	var st = e.get("stats")
	var s: float = st.get("size", 1.0) if st is Dictionary else 1.0
	return target_height(e) + 80.0 * s


func _draw() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var at := Vector2(0.0, -lift)
	if stage == "stuck":
		# a wobbling splodge that swells and flashes faster as it is about to go off
		var f := clampf(timer / fuse, 0.0, 1.0)
		var blink := 0.5 + 0.5 * sin(t * lerpf(10.0, 45.0, f) + wob)
		var r := lerpf(14.0, 22.0, f) + sin(t * 18.0 + wob) * 1.5
		draw_circle(at, r * 1.9, Color(0.75, 0.2, 1.0, 0.18 + 0.2 * blink))
		for k in 5:
			var a := wob + k * TAU / 5.0 + sin(t * 3.0 + k) * 0.2
			draw_circle(at + Vector2(cos(a), sin(a) * 0.8) * r * 0.75, r * 0.5, PURPLE)
			draw_line(at + Vector2(cos(a) * r * 0.6, r * 0.3), at + Vector2(cos(a) * r * 0.6, r * (0.8 + 0.3 * sin(t * 2.0 + k))), PURPLE, 3.0)
		draw_circle(at, r * 0.8, MAGENTA)
		draw_circle(at + Vector2(-r * 0.2, -r * 0.2), r * 0.4, CORE.lerp(Color.WHITE, blink))
		return
	# a glowing glob with a streak behind it
	for k in range(trail.size() - 1, 0, -1):
		var p: Vector2 = trail[k] - Vector2(position.x, position.y)
		var a := 1.0 - float(k) / trail.size()
		draw_circle(p, (12.0 if stage == "rise" else 8.0) * a, Color(PURPLE.r, PURPLE.g, PURPLE.b, 0.5 * a))
	var r2 := 16.0 if stage == "rise" else 11.0
	draw_circle(at, r2 * 1.8, Color(0.75, 0.2, 1.0, 0.22))
	draw_circle(at, r2, PURPLE)
	draw_circle(at, r2 * 0.65, MAGENTA)
	draw_circle(at + Vector2(-r2 * 0.2, -r2 * 0.2), r2 * 0.3, CORE)
