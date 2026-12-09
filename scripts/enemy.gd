extends Node2D
## A placeholder enemy robot. One script, three kinds (set `kind` before adding it):
##   grunt   - "Scrapper": walks up and punches
##   shooter - "Gunner":   keeps its distance and fires bolts along its lane
##   heavy   - "Bruiser":  slow and tough, hits hard
##
## Like the player: position.x = along the street, position.y = lane,
## `height` = off the ground (when knocked into the air).

signal died(enemy)

const Cfg = preload("res://scripts/config.gd")
const Debris = preload("res://scripts/debris.gd")

enum State { WALK, WINDUP, RECOVER, HURT, DOWN, DEAD }

const GRAVITY := 2400.0

## Tweak enemies here. hp is in punches (a full 3-hit combo does 4 damage).
## range = how close it needs to be to attack; windup = warning time before the hit.
const KINDS := {
	"grunt": {"hp": 4, "speed": 150.0, "damage": 8, "range": 95.0, "windup": 0.45,
		"cooldown": [0.9, 1.8], "size": 1.0, "hurt_time": 0.32, "knock": 170.0,
		"body": Color("6f8f3a"), "trim": Color("d9e36b"),
		"drops": [["gold", 1.0, 2, 3], ["iron", 0.25, 1, 1], ["repair", 0.1, 1, 1], ["titanium", 0.02, 1, 1]]},
	"shooter": {"hp": 3, "speed": 125.0, "damage": 6, "range": 430.0, "windup": 0.6,
		"cooldown": [1.8, 2.8], "size": 0.95, "hurt_time": 0.32, "knock": 170.0,
		"body": Color("4a6fa8"), "trim": Color("9fd0ff"),
		"drops": [["gold", 1.0, 2, 4], ["energy", 0.3, 1, 1], ["titanium", 0.02, 1, 1], ["spread", 0.25, 1, 1]]},
	"heavy": {"hp": 10, "speed": 85.0, "damage": 15, "range": 110.0, "windup": 0.75,
		"cooldown": [1.4, 2.4], "size": 1.3, "hurt_time": 0.18, "knock": 60.0,
		"body": Color("8a4a8f"), "trim": Color("ff9de2"),
		"drops": [["gold", 1.0, 5, 7], ["iron", 0.6, 1, 2], ["repair", 0.3, 1, 1], ["titanium", 0.05, 1, 1],
			["rocket", 0.4, 1, 1], ["lootbox", 0.05, 1, 1]]},
}
## drops: [item kind, chance 0-1, min amount, max amount]. Generous early on.

var kind := "grunt"
var stats: Dictionary
var hp := 1
var max_hp := 1
var hp_mult := 1.0           # set by main.gd: robots get tougher on later stages
var dmg_mult := 1.0
var chill_timer := 0.0       # frozen by a frost gun: moves at half speed

var state := State.WALK
var state_time := 0.0
var facing := -1.0
var height := 0.0
var vert_speed := 0.0
var knock_speed := 0.0
var cooldown := 1.0
var flash := 0.0
var walk_phase := 0.0
var moving := false
var side := 0.0              # which side of the player this enemy wants to stand on
var side_timer := 0.0
var dodge_dir := 0.0         # up/down while walking round a crate

# Walls of the fight area, set by main.gd. Enemies start outside the screen
# and walk in; once they are inside they stay inside.
var arena_min := 40.0
var arena_max := Cfg.STAGE_WIDTH - 40.0
var entered := false


func _ready() -> void:
	stats = KINDS[kind]
	max_hp = maxi(1, int(round(stats.hp * hp_mult)))
	hp = max_hp
	cooldown = randf_range(0.8, 1.6)
	add_to_group("enemies")


func _physics_process(delta: float) -> void:
	state_time += delta
	flash = maxf(flash - delta, 0.0)
	chill_timer = maxf(chill_timer - delta, 0.0)
	cooldown -= delta * (0.5 if chill_timer > 0.0 else 1.0)

	# Flying through the air after a big hit
	if height > 0.0 or vert_speed > 0.0:
		vert_speed -= GRAVITY * delta
		height += vert_speed * delta
		if height <= 0.0:
			height = 0.0
			vert_speed = 0.0

	# Sliding backwards from a hit
	if knock_speed != 0.0:
		_move(Vector2(knock_speed * delta, 0.0))
		knock_speed = move_toward(knock_speed, 0.0, 1400.0 * delta)

	if not entered and position.x > arena_min and position.x < arena_max:
		entered = true

	moving = false
	match state:
		State.WALK:
			_think(delta)
		State.WINDUP:
			if state_time >= stats.windup:
				_strike()
		State.RECOVER:
			if state_time >= 0.35:
				_set_state(State.WALK)
		State.HURT:
			if state_time >= stats.hurt_time:
				_set_state(State.WALK)
		State.DOWN:
			if height <= 0.0 and state_time >= 1.1:
				_set_state(State.WALK)
				cooldown = maxf(cooldown, 0.6)
		State.DEAD:
			if height <= 0.0 and state_time >= 0.6:
				_explode()


func _process(delta: float) -> void:
	if moving:
		walk_phase += delta * 9.0
	queue_redraw()


func _set_state(s: State) -> void:
	state = s
	state_time = 0.0


func _nearest_player():
	var best = null
	var best_d := INF
	for p in get_tree().get_nodes_in_group("players"):
		if not p.can_be_targeted():
			continue
		var d: float = p.position.distance_squared_to(position)
		if d < best_d:
			best_d = d
			best = p
	return best


## Simple brain: walk to a spot beside the player, in the same lane, then attack.
func _think(delta: float) -> void:
	var target = _nearest_player()
	if target == null:
		return
	var dx: float = target.position.x - position.x
	if absf(dx) > 4.0:
		facing = signf(dx)
	# Pick which side of the player to stand on. Every so often, check whether a
	# buddy already has this side covered and, if so, go round the other side.
	side_timer -= delta
	if side_timer <= 0.0 or side == 0.0:
		side_timer = randf_range(0.8, 1.4)
		side = -signf(dx) if dx != 0.0 else 1.0
		if kind != "shooter":
			for e in get_tree().get_nodes_in_group("enemies"):
				if e != self and e.kind != "shooter" and e.get_instance_id() < get_instance_id() \
						and signf(e.position.x - target.position.x) == side \
						and absf(e.position.x - target.position.x) < 200.0:
					side = -side
					break
	var range_: float = stats.range
	var goal := Vector2(target.position.x + side * range_ * 0.8, target.position.y)
	goal.x = clampf(goal.x, arena_min + 20.0, arena_max - 20.0)

	var to_goal := goal - position
	var vel := Vector2.ZERO
	if absf(to_goal.x) > 12.0:
		vel.x = signf(to_goal.x)
	if absf(to_goal.y) > 6.0:
		vel.y = signf(to_goal.y) * 0.6
	# Don't bunch up on top of other enemies.
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and absf(e.position.x - position.x) < 55.0 and absf(e.position.y - position.y) < 30.0:
			vel.y += 0.6 if position.y >= e.position.y else -0.6
	var speed: float = stats.speed * (0.5 if chill_timer > 0.0 else 1.0)
	vel *= speed * delta
	if vel != Vector2.ZERO:
		moving = true
		var before_x := position.x
		_move(Vector2(vel.x, 0.0))
		if vel.x != 0.0 and position.x == before_x:
			# Bumped into a crate: step up or down the street to get round it.
			if dodge_dir == 0.0:
				dodge_dir = 1.0 if position.y < (Cfg.LANE_TOP + Cfg.LANE_BOTTOM) * 0.5 else -1.0
			vel.y = dodge_dir * speed * delta
		else:
			dodge_dir = 0.0
		var before_y := position.y
		_move(Vector2(0.0, vel.y))
		if dodge_dir != 0.0 and position.y == before_y:
			dodge_dir = -dodge_dir   # hit the edge of the street, try the other way

	var in_range := absf(dx) <= range_ and absf(dx) > 30.0
	if cooldown <= 0.0 and in_range and Cfg.same_lane(target.position.y, position.y) and height <= 0.0:
		_set_state(State.WINDUP)


func _strike() -> void:
	_set_state(State.RECOVER)
	cooldown = randf_range(stats.cooldown[0], stats.cooldown[1])
	if kind == "shooter":
		var game = get_tree().get_first_node_in_group("game")
		if game != null:
			game.fire_bullet(position + Vector2(facing * 84.0, 0.0), facing, 90.0, damage())
		return
	var range_: float = stats.range
	Audio.play("enemy_swing", 0.8 if kind == "heavy" else 1.0)
	for p in get_tree().get_nodes_in_group("players"):
		var dx: float = (p.position.x - position.x) * facing
		if Cfg.same_lane(p.position.y, position.y) and dx > -10.0 and dx < range_ + 30.0 and p.height < 90.0:
			# (90 = it can still reach a mech standing on a crate or car, but not a high jump)
			p.take_hit(damage(), facing)


func damage() -> int:
	return int(round(stats.damage * dmg_mult))


## Hit by a frost gun: slows down for a while.
func chill(seconds: float) -> void:
	chill_timer = maxf(chill_timer, seconds)


func _move(step: Vector2) -> void:
	var target := position + step
	if entered:
		target.x = clampf(target.x, arena_min, arena_max)
	target.y = clampf(target.y, Cfg.LANE_TOP, Cfg.LANE_BOTTOM)
	# Crates don't block enemies still walking on from off-screen.
	if not entered or not _blocked_at(target) or _blocked_at(position):
		position = target


func _blocked_at(p: Vector2) -> bool:
	for c in get_tree().get_nodes_in_group("solid"):
		if c.blocks(p, height):
			return true
	return false


# ---------------------------------------------------------------- getting hit

func can_be_hit() -> bool:
	return state != State.DOWN and state != State.DEAD


## Is this enemy in the same lane, and in front of the attacker's fist?
func in_reach(attacker_pos: Vector2, attacker_facing: float, reach: float) -> bool:
	var dx := (position.x - attacker_pos.x) * attacker_facing
	return Cfg.same_lane(position.y, attacker_pos.y) and dx > -20.0 and dx < reach


func take_hit(damage: int, dir: float, knockdown: bool) -> void:
	hp -= damage
	flash = 0.12
	facing = -dir
	var size: float = stats.size
	Cfg.sparks(get_parent(), position, 100.0 * size + height, dir, Color("fff2a8"), 6)
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		game.impact(position + Vector2(-dir * 20.0, 0.0), 95.0 * size + height, knockdown or hp <= 0)
	if hp <= 0:
		_set_state(State.DEAD)
		vert_speed = 560.0
		knock_speed = dir * 420.0
	elif knockdown:
		_set_state(State.DOWN)
		vert_speed = 480.0
		knock_speed = dir * 360.0
	else:
		_set_state(State.HURT)
		knock_speed = dir * float(stats.knock)


## Hit by a mech's shot: chips away health and nudges it back, but (unlike a
## punch) doesn't stun it, so fists still matter. push: how hard this kind of shot
## shoves (1 = normal; a rail slug shoves much harder). The sparks, shake and impact
## flash come from the shot itself (player_shot.gd IMPACT, main.shot_impact).
func take_shot(damage: int, dir: float, push: float = 1.0) -> void:
	hp -= damage
	flash = 0.08
	Audio.play("ping")
	if hp <= 0:
		_set_state(State.DEAD)
		vert_speed = 520.0 + 60.0 * push
		knock_speed = dir * 380.0 * clampf(push, 1.0, 1.8)
	else:
		knock_speed += dir * (15.0 if kind == "heavy" else 45.0) * push


func _explode() -> void:
	set_physics_process(false)
	remove_from_group("enemies")
	Audio.play("robot_die", 0.8 if kind == "heavy" else 1.0)
	var size: float = stats.size
	var colors := [stats.body, stats.body.darkened(0.4), Color("454a54"), stats.trim]
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		game.drop_items(position, stats.drops)
	for i in mini(14, Cfg.debris_room(get_tree())):
		var d = Debris.new()
		d.position = position + Vector2(randf_range(-30.0, 30.0) * size, randf_range(-110.0, -10.0) * size)
		d.ground_y = position.y + randf_range(-4.0, 8.0)
		d.velocity = Vector2(randf_range(-300.0, 300.0), randf_range(-700.0, -200.0))
		d.spin = randf_range(-12.0, 12.0)
		d.size = Vector2(randf_range(8.0, 18.0), randf_range(6.0, 12.0))
		d.color = colors.pick_random()
		get_parent().add_child.call_deferred(d)
	died.emit(self)
	queue_free()


# ---------------------------------------------------------------- drawing
# ---------------------------------------------------------------- drawing

const Sprites = preload("res://scripts/sprites.gd")
const SHEET_FOR_KIND := {"grunt": "scrapper", "shooter": "gunner", "heavy": "bruiser"}


func _draw() -> void:
	var size: float = stats.size
	var shadow_scale := clampf(1.0 - height / 450.0, 0.45, 1.0) * size
	draw_colored_polygon(
		Cfg.ellipse_points(Vector2.ZERO, 44.0 * shadow_scale, 11.0 * shadow_scale),
		Color(0.0, 0.0, 0.0, 0.35))

	# Knocked down: tip over backwards (away from the way it is facing).
	var tip := 0.0
	var lying := 0.0
	if state == State.DOWN or state == State.DEAD:
		var fall := clampf(state_time / 0.25, 0.0, 1.0)
		if state == State.DOWN and state_time > 0.85:
			fall = clampf((1.1 - state_time) / 0.25, 0.0, 1.0)   # getting back up
		tip = -facing * PI * 0.5 * fall
		lying = 36.0 * size * fall
	draw_set_transform(Vector2(0.0, -height - lying), tip, Vector2(facing, 1.0))

	var anim := "idle"
	var frame := int(Time.get_ticks_msec() * 0.003)
	match state:
		State.HURT, State.DOWN, State.DEAD:
			anim = "hurt"
			frame = 0
		State.WINDUP:
			anim = "windup"
			frame = int(state_time / 0.3)
		State.RECOVER:
			if kind == "shooter":
				anim = "fire"
				frame = 0 if state_time < 0.09 else 1
			else:
				anim = "strike"
				frame = 0 if state_time < 0.15 else 1
		_:
			if moving:
				anim = "walk"
				frame = int(walk_phase / TAU * 4.0)
	# White flash when hit; the eye blinks while winding up (the warning!)
	var tint := Color(5.0, 5.0, 5.0) if flash > 0.0 else Color.WHITE
	if flash <= 0.0 and chill_timer > 0.0:
		tint = Color(0.6, 0.85, 1.4)
	if state == State.WINDUP and int(state_time * 12.0) % 2 == 1:
		tint = Color(1.4, 0.8, 0.8)
	Sprites.draw(self, SHEET_FOR_KIND[kind], anim, frame, tint)
	# health bar above the head (not flipped)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if state != State.DEAD:
		var w := 64.0 * size
		var top := -160.0 * size - height - 12.0
		draw_rect(Rect2(-w * 0.5 - 2.0, top - 2.0, w + 4.0, 10.0), Color(0.0, 0.0, 0.0, 0.7))
		var frac := clampf(float(hp) / float(max_hp), 0.0, 1.0)
		var col := Color("5ee35e") if frac > 0.5 else (Color("ffcf3a") if frac > 0.25 else Color("ff4a3a"))
		draw_rect(Rect2(-w * 0.5, top, w * frac, 6.0), col)
