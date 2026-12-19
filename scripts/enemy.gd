extends Node2D
## A placeholder enemy robot. One script, three kinds (set `kind` before adding it):
##   grunt   - "Scrapper": walks up and punches
##   shooter - "Gunner":   keeps its distance and fires bolts along its lane
##   heavy   - "Bruiser":  slow and tough, hits hard
##   hopper  - "Hopper":   leaps at the mech (stages 7-12)
##   sniper  - "Sniper":   long range, shows an aiming beam first (stages 7-12)
##   mortar  - "Mortar":   lobs bombs onto a marked spot, from any lane (stages 7-12)
##
## Like the player: position.x = along the street, position.y = lane,
## `height` = off the ground (when knocked into the air).

signal died(enemy)

const Cfg = preload("res://scripts/config.gd")
const Debris = preload("res://scripts/debris.gd")

enum State { WALK, WINDUP, RECOVER, HURT, DOWN, DEAD, LEAP }

const GRAVITY := 2400.0
const SMALL_SIZE := 0.95     # enemies smaller than this are SMALL: easier to hit than they look
const SMALL_GRACE := 1.6     # how much bigger a small one is to hit (lane and width)
const FLYER_GRACE := 1.5     # the same for flyers (riftborn.gd)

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
		"drops": [["gold", 1.0, 2, 4], ["energy", 0.3, 1, 1], ["titanium", 0.02, 1, 1]]},
	"heavy": {"hp": 10, "speed": 85.0, "damage": 15, "range": 110.0, "windup": 0.75,
		"cooldown": [1.4, 2.4], "size": 1.3, "hurt_time": 0.18, "knock": 60.0,
		"body": Color("8a4a8f"), "trim": Color("ff9de2"),
		"drops": [["gold", 1.0, 5, 7], ["iron", 0.6, 1, 2], ["repair", 0.3, 1, 1], ["titanium", 0.05, 1, 1],
			["lootbox", 0.05, 1, 1]]},
	# ---- met beyond the city (stages 7-12)
	# Hopper: crouches (the warning), then leaps at you and lands with a thump. Step
	# out of its lane, or jump, while it is in the air.
	"hopper": {"hp": 4, "speed": 165.0, "damage": 9, "range": 250.0, "windup": 0.5,
		"cooldown": [1.2, 2.0], "size": 0.95, "hurt_time": 0.3, "knock": 170.0,
		"body": Color("d0702a"), "trim": Color("ffd34a"),
		"drops": [["gold", 1.0, 2, 4], ["iron", 0.25, 1, 1], ["energy", 0.15, 1, 1], ["titanium", 0.03, 1, 1]]},
	# Sniper: stays far away; a red aiming beam shows its lane before it fires.
	"sniper": {"hp": 3, "speed": 115.0, "damage": 10, "range": 620.0, "windup": 1.0,
		"cooldown": [2.2, 3.2], "size": 0.95, "hurt_time": 0.32, "knock": 170.0,
		"body": Color("c8a868"), "trim": Color("ff5a4a"),
		"drops": [["gold", 1.0, 3, 4], ["energy", 0.3, 1, 1], ["titanium", 0.03, 1, 1]]},
	# Mortar: lobs bombs from any lane. A red ring shows where each one lands.
	"mortar": {"hp": 6, "speed": 95.0, "damage": 12, "range": 520.0, "windup": 0.7,
		"cooldown": [2.6, 3.6], "size": 1.15, "hurt_time": 0.24, "knock": 110.0,
		"body": Color("5a7a4a"), "trim": Color("ffcf3a"),
		"drops": [["gold", 1.0, 3, 5], ["iron", 0.5, 1, 2], ["repair", 0.2, 1, 1], ["titanium", 0.04, 1, 1],
			["lootbox", 0.03, 1, 1]]},
}
## drops: [item kind, chance 0-1, min amount, max amount]. Generous early on.

## Robots that keep their distance and shoot (they don't crowd round the mech).
const RANGED := ["shooter", "sniper", "mortar"]
const Shell = preload("res://scripts/shell.gd")

var leap_speed := 0.0        # hopper: how fast it flies along the street mid-leap

var kind := "grunt"
var stats: Dictionary
var hp := 1
var max_hp := 1
var hp_mult := 1.0           # set by main.gd: robots get tougher on later stages
var dmg_mult := 1.0
var speed_mult := 1.0        # hard mode: robots walk faster...
var windup_mult := 1.0       # ...and warn for less time before a hit
var chill_timer := 0.0       # frozen by a frost gun: moves at half speed
var burn_timer := 0.0        # set on fire by the Inferno Beam: loses 1 health every BURN_TICK
var burn_tick := 0.0
var burn_void := false       # the fire is purple rift fire (Void Warper)
var burn_venom := false      # it is Viper's green venom, not fire
var warp = null              # a rift warp (rift_warp.gd) carrying it off: it doesn't think meanwhile
var frozen := 0.0            # frozen solid (Glacier Fang, Blizzard): can't move or fight; the next hit shatters it
var ice_crystal := false     # Absolute Zero draws a crystal round it (special_art "icecrystal") instead of the block
var freeze_cool := 0.0       # just shattered: can't be frozen again for a moment
var last_weapon := ""      # the weapon that hit it last (a Legendary one gets its own finish, kill_fx.gd)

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
var arena_max := Cfg.stage_width - 40.0
var entered := false


func _ready() -> void:
	stats = KINDS[kind]
	max_hp = maxi(1, int(round(stats.hp * hp_mult)))
	hp = max_hp
	cooldown = randf_range(0.8, 1.6)
	add_to_group("enemies")


func _physics_process(delta: float) -> void:
	if warp != null:
		return   # rift_warp.gd moves it
	if _frozen_step(delta):
		return   # a block of ice
	state_time += delta
	flash = maxf(flash - delta, 0.0)
	_burn(delta)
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
			if state_time >= stats.windup * windup_mult:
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
		State.LEAP:
			_move(Vector2(leap_speed * delta, 0.0))
			if state_time > 0.1 and height <= 0.0:
				_land_leap()


## The Hopper comes down: a thump that hits a mech in its lane right underneath.
func _land_leap() -> void:
	_set_state(State.RECOVER)
	state_time = -0.25   # a longer pause after landing: the moment to hit back
	Audio.play("land", 1.2)
	Cfg.sparks(get_parent(), position, 6.0, facing, Color("c8b89a"), 4)
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		game.shake(4.0)
	for p in get_tree().get_nodes_in_group("players"):
		if absf(p.position.x - position.x) < 80.0 and Cfg.same_lane(p.position.y, position.y) and p.height < 60.0:
			p.take_hit(damage(), facing)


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
	# Specter's hologram decoy (special_art.gd "decoy") fools robots like a mech would: they walk up and swing at it
	for h in get_tree().get_nodes_in_group("decoys"):
		var d: float = h.position.distance_squared_to(position)
		if d < best_d:
			best_d = d
			best = h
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
		if not (kind in RANGED):
			for e in get_tree().get_nodes_in_group("enemies"):
				if e != self and not (e.kind in RANGED) and e.get_instance_id() < get_instance_id() \
						and signf(e.position.x - target.position.x) == side \
						and absf(e.position.x - target.position.x) < 200.0:
					side = -side
					break
	var range_: float = stats.range
	var goal := Vector2(target.position.x + side * float(stats.get("stand", range_ * 0.8)), target.position.y)   # ("stand": how far away it likes to be)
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
	var speed: float = stats.speed * speed_mult * (0.5 if chill_timer > 0.0 else 1.0)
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
	if kind == "hopper":
		in_range = absf(dx) <= range_ and absf(dx) > 60.0
	# (a Mortar lobs its bombs over the lanes, so it doesn't need to line up)
	if cooldown <= 0.0 and in_range and (kind == "mortar" or Cfg.same_lane(target.position.y, position.y)) and height <= 0.0:
		_set_state(State.WINDUP)


func _strike() -> void:
	_set_state(State.RECOVER)
	cooldown = randf_range(stats.cooldown[0], stats.cooldown[1])
	var game = get_tree().get_first_node_in_group("game")
	if kind == "shooter" or kind == "sniper":
		if game != null:
			game.fire_bullet(position + Vector2(facing * 84.0, 0.0), facing, 90.0, damage())
		return
	if kind == "mortar":
		var target = _nearest_player()
		if target != null:
			var shell = Shell.new()
			shell.position = target.position
			shell.player_damage = damage()
			shell.fall_time = 1.25
			get_parent().add_child(shell)
		Audio.play("grenade_fire", 0.8)
		return
	if kind == "hopper":
		var target = _nearest_player()
		var goal_x: float = target.position.x if target != null else position.x + facing * 200.0
		_set_state(State.LEAP)
		vert_speed = 780.0
		height = 1.0
		leap_speed = (goal_x - position.x) / (2.0 * 780.0 / GRAVITY)
		Audio.play("jump", 0.8)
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


## FROZEN SOLID for a while (Glacier Fang, Glacior's Blizzard, Shivertail): it stops
## dead inside a block of ice. The next hit shatters it (see _shatter). Not while it is
## down, or just after the ice was shattered (freeze_cool).
func freeze(seconds: float) -> void:
	if not can_be_hit() or freeze_cool > 0.0 or state == State.DEAD:
		return
	if frozen <= 0.0:
		Audio.play("frost", 0.7, -2.0)
		Cfg.sparks(get_parent(), position, 80.0 * stats.size + height, 1.0, Color("cfe8ff"), 4)
	frozen = maxf(frozen, seconds)
	_set_state(State.HURT)
	knock_speed = 0.0
	chill_timer = maxf(chill_timer, seconds + 1.0)   # still sluggish once it thaws


## Does it stay up in the air while frozen? (Flyers do: riftborn.gd.)
func _freeze_hovers() -> bool:
	return false


## One frame of being frozen. Returns true while it is a block of ice (it does nothing else).
func _frozen_step(delta: float) -> bool:
	freeze_cool = maxf(freeze_cool - delta, 0.0)
	if frozen <= 0.0:
		return false
	frozen -= delta
	flash = maxf(flash - delta, 0.0)
	if not _freeze_hovers() and height > 0.0:
		vert_speed -= GRAVITY * delta     # a frozen robot in the air drops like a stone
		height = maxf(height + vert_speed * delta, 0.0)
		if height <= 0.0:
			vert_speed = 0.0
	if frozen <= 0.0:
		frozen = 0.0
		Cfg.sparks(get_parent(), position, 70.0 * stats.size + height, 1.0, Color("cfe8ff"), 3)
		_set_state(State.WALK)
		cooldown = maxf(cooldown, 0.5)
	return true


## Hit while frozen: the ice SHATTERS and the hit does extra damage.
func _shatter(damage: int) -> int:
	if frozen <= 0.0:
		return damage
	frozen = 0.0
	freeze_cool = Cfg.FREEZE_COOL
	_set_state(State.HURT)
	Audio.play("glass", 1.1, -2.0)
	var cols := [Color("cfe8ff"), Color("9fd0ff"), Color("ffffff")]
	for k in 3:
		Cfg.sparks(get_parent(), position, (40.0 + 40.0 * k) * stats.size + height, 1.0 if k % 2 == 0 else -1.0, cols[k], 3)
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		game.shake(3.0)
		if game.has_method("light"):
			game.light(position, 80.0 * stats.size + height, 110.0 * stats.size, Color(0.6, 0.85, 1.0, 0.8), 0.2)
	return damage + Cfg.FREEZE_SHATTER


## The block of ice round a frozen enemy (drawn with no transform). w, h: the block's
## size, lift: how high its bottom is off the ground.
func _draw_ice(w: float, h: float, lift: float) -> void:
	if frozen <= 0.0:
		ice_crystal = false
		return
	if ice_crystal:
		return
	var r := Rect2(-w * 0.5, -lift - h, w, h)
	var fade := clampf(frozen * 3.0, 0.3, 1.0)
	draw_rect(r, Color(0.65, 0.88, 1.0, 0.32 * fade))
	draw_rect(r, Color(0.88, 0.96, 1.0, 0.85 * fade), false, 3.0)
	draw_line(r.position + Vector2(w * 0.18, h * 0.12), r.position + Vector2(w * 0.08, h * 0.5), Color(1, 1, 1, 0.8 * fade), 3.0)
	draw_line(r.position + Vector2(w * 0.32, h * 0.1), r.position + Vector2(w * 0.24, h * 0.3), Color(1, 1, 1, 0.6 * fade), 2.0)
	draw_line(r.end - Vector2(w * 0.2, h * 0.15), r.end - Vector2(w * 0.35, h * 0.4), Color(0.8, 0.92, 1.0, 0.6 * fade), 2.0)
	for k in 4:   # frosty points along the top
		var x := r.position.x + w * (0.15 + 0.23 * k)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 7.0, r.position.y + 1.0), Vector2(x, r.position.y - 10.0 - (k % 2) * 6.0),
			Vector2(x + 7.0, r.position.y + 1.0)]), Color(0.85, 0.95, 1.0, 0.7 * fade))


## Set on fire (Inferno Beam lava): loses 1 health every BURN_TICK seconds and smokes.
func burn(seconds: float) -> void:
	burn_timer = maxf(burn_timer, seconds)


## Viper's venom (TWIN FANG): hurts like fire, but it bubbles green.
func poison(seconds: float) -> void:
	burn(seconds)
	burn_venom = true


func _burn(delta: float) -> void:
	if burn_timer <= 0.0:
		burn_void = false
		burn_venom = false
		return
	burn_timer -= delta
	burn_tick -= delta
	if Engine.get_physics_frames() % 5 == 0:
		var fire := Color(randf_range(0.6, 1.0), 0.25, 1.0) if burn_void else Color(1.0, randf_range(0.3, 0.7), 0.1)
		if burn_venom:
			fire = Color(randf_range(0.3, 0.6), 1.0, 0.25)
		Cfg.sparks(get_parent(), position, randf_range(30.0, 130.0) * stats.size, 0.0, fire, 1)
	if burn_tick <= 0.0 and can_be_hit():
		burn_tick = Cfg.BURN_TICK
		take_shot(1, 0.0, 0.0)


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
	return state != State.DOWN and state != State.DEAD and warp == null


## How much bigger than its picture this enemy is to hit (shots and fists): 1 = as drawn.
## Small ones (and flyers, riftborn.gd) get more, so a child can actually hit them.
func hit_grace() -> float:
	return SMALL_GRACE if stats.size < SMALL_SIZE else 1.0


## Is this enemy in the same lane, and in front of the attacker's fist?
func in_reach(attacker_pos: Vector2, attacker_facing: float, reach: float) -> bool:
	var dx := (position.x - attacker_pos.x) * attacker_facing
	var g := hit_grace()
	return absf(position.y - attacker_pos.y) < Cfg.LANE_TOLERANCE * g \
			and dx > -20.0 - 20.0 * (g - 1.0) and dx < reach + 40.0 * (g - 1.0)


var last_by = null   # the mech that hit it last (Cfg.last_attacker; MOB FRENZY counts who smashed it)

func take_hit(damage: int, dir: float, knockdown: bool) -> void:
	last_by = Cfg.last_attacker
	damage = _shatter(damage)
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
		_finish_motion(dir)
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
	last_by = Cfg.last_attacker
	damage = _shatter(damage)
	hp -= damage
	flash = 0.08
	_hit_sound()
	if hp <= 0:
		_set_state(State.DEAD)
		vert_speed = 520.0 + 60.0 * push
		knock_speed = dir * 380.0 * clampf(push, 1.0, 1.8)
		_finish_motion(dir)
	else:
		knock_speed += dir * (15.0 if kind == "heavy" else 45.0) * push


## A robot pings when a shot hits it (riftborn.gd squishes instead).
func _hit_sound() -> void:
	Audio.play("ping")


## A Legendary weapon's finish starts as the robot goes down (kill_fx.gd): the Wrecking
## Ball knocks it sky high, the Quake Hammer flattens it where it stands, the Rail Gun
## carries it a long way.
func _finish_motion(dir: float) -> void:
	match KillFx.style_for(last_weapon):
		"launch":
			vert_speed = 1350.0
			knock_speed = dir * 760.0
		"crush":
			vert_speed = 0.0
			knock_speed = 0.0
		"rail":
			knock_speed = dir * 1100.0


func _explode() -> void:
	set_physics_process(false)
	remove_from_group("enemies")
	Audio.play("robot_die", 0.8 if kind == "heavy" else 1.0)
	var size: float = stats.size
	var look: Array = KillFx.debris_look(last_weapon)
	KillFx.play(self, last_weapon, size, 60.0 * size)
	var colors := [stats.body, stats.body.darkened(0.4), Color("454a54"), stats.trim]
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		game.drop_items(position, stats.drops)
		if game.has_method("light"):
			game.light(position, 60.0 * size, 130.0 * size, Color(1.0, 0.7, 0.35, 0.9), 0.3)
	Cfg.sparks(get_parent(), position, 60.0 * size, 1.0, Color("ffd34a"), 5)
	Cfg.sparks(get_parent(), position, 60.0 * size, -1.0, Color("ffb347"), 5)
	# It falls apart into its real parts: the sprite is cut into a 3 x 3 grid of
	# chunks that fly off spinning, plus a shower of nuts, bolts and scrap.
	var sheet: String = SHEET_FOR_KIND[kind]
	var d_: Dictionary = Sprites.Defs.SHEETS[sheet]
	var tex: Texture2D = load("res://art/" + sheet + ".png")
	var fat := Sprites.Defs.frame_pos(sheet, Sprites.Defs.frame_index(sheet, "hurt", 0))
	var fx0: int = fat.x
	var cw: float = d_.w / 3.0
	var ch: float = d_.h / 3.0
	var room := Cfg.debris_room(get_tree())
	for gy in 3:
		for gx in 3:
			if room <= 0:
				break
			room -= 1
			var d = Debris.new()
			var src := Rect2(fx0 + gx * cw, fat.y + gy * ch, cw, ch)
			# where this chunk sits on the robot (feet at 0, 0; 1 sprite pixel = 2 units)
			var unit: float = d_.get("unit", 2.0)
			var local := Vector2((gx * cw + cw * 0.5 - d_.ox) * unit * facing, (gy * ch + ch * 0.5 - d_.h) * unit)
			d.position = position + local
			d.ground_y = position.y + randf_range(-4.0, 8.0)
			d.velocity = Vector2(local.x * 3.0 + randf_range(-220.0, 220.0), randf_range(-760.0, -320.0))
			d.spin = randf_range(-9.0, 9.0)
			d.tex = tex
			d.src = src
			d.flip = facing
			d.unit = unit
			d.color = look[0]
			d.velocity *= look[1]
			d.life = 1.4
			get_parent().add_child.call_deferred(d)
	for i in mini(10, room):
		var d = Debris.new()
		d.position = position + Vector2(randf_range(-30.0, 30.0) * size, randf_range(-110.0, -10.0) * size)
		d.ground_y = position.y + randf_range(-4.0, 8.0)
		d.velocity = Vector2(randf_range(-320.0, 320.0), randf_range(-760.0, -220.0))
		d.spin = randf_range(-14.0, 14.0)
		d.size = Vector2(randf_range(8.0, 16.0), randf_range(6.0, 10.0))
		d.bolt = i % 2 == 0
		d.color = Color("b8bec8") if d.bolt else colors.pick_random()
		get_parent().add_child.call_deferred(d)
	died.emit(self)
	queue_free()


# ---------------------------------------------------------------- drawing
# ---------------------------------------------------------------- drawing

const Sprites = preload("res://scripts/sprites.gd")
const KillFx = preload("res://scripts/kill_fx.gd")
const SHEET_FOR_KIND := {"grunt": "scrapper", "shooter": "gunner", "heavy": "bruiser",
	"hopper": "hopper", "sniper": "sniper", "mortar": "mortar"}


func _draw() -> void:
	var size: float = stats.size
	var shadow_scale := clampf(1.0 - height / 450.0, 0.45, 1.0) * size
	draw_colored_polygon(
		Cfg.ellipse_points(Vector2.ZERO, 44.0 * shadow_scale, 11.0 * shadow_scale),
		Color(0.0, 0.0, 0.0, 0.35))
	# Sniper taking aim: a red beam along its lane (the warning: change lane or jump!)
	if kind == "sniper" and state == State.WINDUP:
		var a := 0.35 + 0.4 * float(int(state_time * 14.0) % 2)
		draw_line(Vector2(facing * 84.0, -90.0), Vector2(facing * 760.0, -90.0), Color(1.0, 0.2, 0.15, a), 2.0)
		draw_circle(Vector2(facing * 84.0, -90.0), 4.0, Color(1.0, 0.3, 0.2, a + 0.2))

	# Knocked down: tip over backwards (away from the way it is facing).
	var tip := 0.0
	var lying := 0.0
	if state == State.DOWN or state == State.DEAD:
		var fall := clampf(state_time / 0.25, 0.0, 1.0)
		if state == State.DOWN and state_time > 0.85:
			fall = clampf((1.1 - state_time) / 0.25, 0.0, 1.0)   # getting back up
		tip = -facing * PI * 0.5 * fall
		lying = 36.0 * size * fall
	# (a sheet whose pictures face LEFT, the hopper's, is mirrored: "faces_left" in sprite_defs.gd)
	var mirror := -1.0 if Sprites.Defs.SHEETS[SHEET_FOR_KIND[kind]].get("faces_left", false) else 1.0
	draw_set_transform(Vector2(0.0, -height - lying), tip, Vector2(facing * mirror, 1.0))

	var anim := "idle"
	var frame := int(Time.get_ticks_msec() * 0.003)
	match state:
		State.HURT, State.DOWN, State.DEAD:
			anim = "hurt"
			# knocked back, then rocking (lying down: the first frame)
			frame = mini(int(state_time / 0.12), 1) if state == State.HURT else 0
		State.WINDUP:
			anim = "windup"
			frame = int(state_time / 0.3)
		State.RECOVER:
			if kind in RANGED:
				anim = "fire"
				frame = 0 if state_time < 0.06 else (1 if state_time < 0.16 else 2)
			else:
				anim = "strike"
				frame = 0 if state_time < 0.15 else 1
		State.LEAP:
			anim = "strike"
			frame = 0
		_:
			if moving:
				anim = "walk"
				frame = int(walk_phase / TAU * Sprites.Defs.frame_count(SHEET_FOR_KIND[kind], "walk"))
	# White flash when hit; the eye blinks while winding up (the warning!)
	var tint := Color(5.0, 5.0, 5.0) if flash > 0.0 else Color.WHITE
	if flash <= 0.0 and chill_timer > 0.0:
		tint = Color(0.6, 0.85, 1.4)
	if flash <= 0.0 and burn_timer > 0.0:
		tint = Color(1.3, 0.7, 1.6) if burn_void else Color(1.5, 0.85, 0.55)   # glowing hot (purple: rift fire)
		if burn_venom:
			tint = Color(0.8, 1.5, 0.7)     # sickly green: Viper's venom
	if flash <= 0.0 and frozen > 0.0:
		tint = Color(0.8, 1.0, 1.7)   # frozen solid
	if state == State.WINDUP and int(state_time * 12.0) % 2 == 1 and frozen <= 0.0:
		tint = Color(1.4, 0.8, 0.8)
	Sprites.draw(self, SHEET_FOR_KIND[kind], anim, frame, tint)
	# health bar above the head (not flipped)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_ice(110.0 * size, 160.0 * size, height)
	if state != State.DEAD:
		var w := 64.0 * size
		var top := -160.0 * size - height - 12.0
		draw_rect(Rect2(-w * 0.5 - 2.0, top - 2.0, w + 4.0, 10.0), Color(0.0, 0.0, 0.0, 0.7))
		var frac := clampf(float(hp) / float(max_hp), 0.0, 1.0)
		var col := Color("5ee35e") if frac > 0.5 else (Color("ffcf3a") if frac > 0.25 else Color("ff4a3a"))
		draw_rect(Rect2(-w * 0.5, top, w * frac, 6.0), col)
