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
##
## GROUND CREATURES walk the lanes like robots (enemy.gd's brain) with their own tricks:
##   crawler    - a small, fast pack critter that pounces (a short leap) and bites.
##   shellback  - an armoured beetle: shots off its FRONT bounce off its shell (punch it,
##                or shoot it from behind); lowers its horn, then charges along its lane.
##   riftbrute  - a big hunched brute: slams the ground up close, throws a rock (a
##                brown target ring) at a mech that keeps its distance.
## ROOTED ones grow out of the ground (they never move and can't be knocked over;
## main._spawn_enemy puts them inside the locked screen):
##   tendrilpod - lashes with its tendrils up close, spits acid further away.
##   broodegg   - hatches a crawler every few seconds until it is smashed.
##   rift       - a small portal torn open mid-fight: lets through a few Riftborn, then
##                closes. Destroy it quickly to stop them coming.

const RIFT_KINDS := {
	"skitterwing": {"hp": 3, "speed": 190.0, "damage": 7, "range": 360.0, "windup": 0.55,
		"cooldown": [1.6, 2.6], "size": 0.9, "hurt_time": 0.25, "knock": 120.0, "fly": 230.0,
		"body": Color("3a2450"), "trim": Color("7cff6a"),
		"drops": [["gold", 1.0, 2, 3], ["energy", 0.2, 1, 1], ["titanium", 0.03, 1, 1]]},
	"spitbloat": {"hp": 5, "speed": 120.0, "damage": 9, "range": 340.0, "windup": 0.8,
		"cooldown": [2.4, 3.4], "size": 1.1, "hurt_time": 0.2, "knock": 60.0, "fly": 280.0,
		"body": Color("4f7a35"), "trim": Color("c8ff5a"),
		"drops": [["gold", 1.0, 3, 4], ["repair", 0.25, 1, 1], ["iron", 0.3, 1, 1], ["titanium", 0.04, 1, 1]]},
	# ground creatures ("bar": how high the health bar sits)
	"crawler": {"hp": 2, "speed": 210.0, "damage": 5, "range": 210.0, "windup": 0.35,
		"cooldown": [1.0, 1.8], "size": 0.8, "hurt_time": 0.25, "knock": 160.0, "bar": 60.0,
		"body": Color("4a2a5e"), "trim": Color("7cff6a"),
		"drops": [["gold", 0.8, 1, 2], ["energy", 0.1, 1, 1]]},
	"shellback": {"hp": 8, "speed": 95.0, "damage": 11, "range": 330.0, "windup": 0.8, "stand": 260.0,
		"cooldown": [2.2, 3.2], "size": 1.1, "hurt_time": 0.2, "knock": 50.0, "bar": 105.0,
		"body": Color("2e5a6a"), "trim": Color("5ee8ff"),
		"drops": [["gold", 1.0, 3, 5], ["iron", 0.6, 1, 2], ["titanium", 0.05, 1, 1]]},
	"riftbrute": {"hp": 12, "speed": 85.0, "damage": 14, "range": 120.0, "windup": 0.85, "stand": 95.0,
		"cooldown": [1.8, 2.8], "size": 1.35, "hurt_time": 0.18, "knock": 40.0, "bar": 200.0,
		"body": Color("3b3350"), "trim": Color("5ec8ff"),
		"drops": [["gold", 1.0, 5, 7], ["iron", 0.6, 1, 3], ["repair", 0.3, 1, 1], ["titanium", 0.08, 1, 1]]},
	# rooted (they grow out of the ground and never move)
	"tendrilpod": {"hp": 6, "speed": 0.0, "damage": 8, "range": 150.0, "windup": 0.7, "rooted": true,
		"cooldown": [1.8, 2.6], "size": 1.0, "hurt_time": 0.2, "knock": 0.0, "bar": 135.0,
		"body": Color("5a6e2a"), "trim": Color("d0ff4a"),
		"drops": [["gold", 1.0, 2, 4], ["energy", 0.3, 1, 1], ["iron", 0.3, 1, 1]]},
	"broodegg": {"hp": 5, "speed": 0.0, "damage": 0, "range": 0.0, "windup": 1.0, "rooted": true,
		"cooldown": [9.0, 9.0], "size": 1.0, "hurt_time": 0.2, "knock": 0.0, "bar": 95.0,
		"body": Color("6a4a5a"), "trim": Color("ff8ae0"),
		"drops": [["gold", 1.0, 2, 3], ["repair", 0.2, 1, 1]]},
	"rift": {"hp": 9, "speed": 0.0, "damage": 0, "range": 0.0, "windup": 1.0, "rooted": true,
		"cooldown": [9.0, 9.0], "size": 1.2, "hurt_time": 0.15, "knock": 0.0, "bar": 210.0,
		"body": Color("2a1450"), "trim": Color("b07cff"),
		"drops": [["gold", 1.0, 4, 6], ["energy", 0.5, 1, 1], ["titanium", 0.1, 1, 1]]},
}

const CHARGE_TIME := 0.9        # how long a shellback's charge lasts
const CHARGE_SPEED := 540.0
const HATCH_TIME := 5.0         # a broodegg hatches a crawler this often...
const BROOD_MAX := 2            # ...while fewer than this many of its crawlers are alive
const RIFT_TIME := 3.2          # a rift lets something through this often...
const RIFT_LOAD := 3            # ...this many times, then closes
const RIFT_KINDS_OUT := ["crawler", "skitterwing", "crawler", "shellback", "spitbloat"]
const BUSY := 9                 # nothing hatches or comes through while this many enemies are about

const SWOOP_TIME := 0.95        # seconds a skitterwing's dive takes
const SWOOP_SPEED := 480.0      # how fast it shoots along the street while diving
const SWOOP_LOW := 40.0         # the lowest point of the dive
const SWOOP_REACH := 110.0      # below this height a flyer can be punched (and its dive hits)
const GOO := Color("7cff6a")
const DRAW_SCALE := 1.5

var fly_h := 230.0              # its cruising height (a little different for each one)
var bob := 0.0
var flap := 0.0
var swoop_hit := false          # has this dive (or charge) already hit someone?
var flyer := false
var rooted := false
var throwing := false           # riftbrute: this wind-up ends in a rock throw
var lashing := false            # tendrilpod: this wind-up ends in a lash (not a spit)
var hatch_timer := 0.0          # broodegg / rift: time until the next one comes out
var brood: Array = []           # what this egg or rift let out (still alive)
var load_left := RIFT_LOAD      # rift: how many more it lets through
var closing := -1.0             # rift: shrinking shut (seconds left), -1 = open
var step_left := 0.0             # ground creatures: distance until the next wet footstep


static func is_rift(k: String) -> bool:
	return RIFT_KINDS.has(k)


## Grows out of the ground: never moves (main._spawn_enemy places it in the arena).
static func is_rooted(k: String) -> bool:
	return RIFT_KINDS.has(k) and RIFT_KINDS[k].get("rooted", false)


## The crawler's PixelLab pictures (art/riftborn_crawler/): walk 0-8, pounce 0-8, hurt 0-4.
## Loaded once, BEFORE any drawing (a texture first loaded inside _draw shows as a white box).
static var crawler_art := {}
const CRAWLER_FEET := Vector2(48.0, 75.0)   # the middle of the feet in a 96x96 frame
const CRAWLER_SCALE := 1.35


static func _crawler_frames() -> Dictionary:
	if crawler_art.is_empty():
		for a in ["walk", "pounce", "hurt"]:
			var list := []
			for i in 9:
				var path := "res://art/riftborn_crawler/%s_%d.png" % [a, i]
				if ResourceLoader.exists(path):
					list.append(load(path))
			crawler_art[a] = list
	return crawler_art


func _ready() -> void:
	if kind == "crawler":
		_crawler_frames()
	stats = RIFT_KINDS[kind]
	max_hp = maxi(1, int(round(stats.hp * hp_mult)))
	hp = max_hp
	cooldown = randf_range(1.2, 2.2)
	flyer = stats.has("fly")
	rooted = stats.get("rooted", false)
	fly_h = stats.get("fly", 0.0) * randf_range(0.88, 1.1)
	height = fly_h
	bob = randf() * TAU
	flap = randf() * TAU
	hatch_timer = 1.6 if kind == "rift" else HATCH_TIME * randf_range(0.4, 0.7)
	add_to_group("enemies")
	add_to_group("riftborn")


func _physics_process(delta: float) -> void:
	if warp != null:
		return   # rift_warp.gd moves it
	if not flyer:
		bob += delta * 2.4
		flap += delta * (3.0 if kind == "rift" else 2.0)
		if rooted and _grow(delta):
			return   # a rift that has closed
		var was_x := position.x
		super(delta)   # walks and fights with enemy.gd's brain (_think / _strike below)
		if not rooted and height <= 0.0:
			_footstep(absf(position.x - was_x))
		return
	if _frozen_step(delta):
		return   # a flyer frozen solid hangs in the air in its block of ice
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
	if not flyer:
		_ground_strike()
		return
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


## Flying: nothing on the ground gets in the way. (Ground creatures walk like robots;
## rooted ones never move.)
func _move(step: Vector2) -> void:
	if not flyer:
		if not rooted:
			super(step)
		return
	var target := position + step
	if entered:
		target.x = clampf(target.x, arena_min, arena_max)
	target.y = clampf(target.y, Cfg.LANE_TOP, Cfg.LANE_BOTTOM)
	position = target


# ---------------------------------------------------------------- ground creatures

## enemy.gd calls this while walking. Rooted ones only turn and pick an attack; a
## riftbrute throws a rock at a mech that keeps its distance.
func _think(delta: float) -> void:
	var target = _nearest_player()
	if rooted:
		if target == null:
			return
		var dx: float = target.position.x - position.x
		if absf(dx) > 4.0:
			facing = signf(dx)
		if kind != "tendrilpod" or cooldown > 0.0:
			return
		if absf(dx) < stats.range and Cfg.same_lane(target.position.y, position.y):
			lashing = true
			_set_state(State.WINDUP)
		elif absf(dx) < 1000.0:   # (spits from anywhere on the screen)
			lashing = false
			_set_state(State.WINDUP)
		return
	throwing = false
	if kind == "riftbrute" and target != null and cooldown <= 0.0 and height <= 0.0:
		var dx: float = target.position.x - position.x
		if absf(dx) > 300.0 and absf(dx) < 640.0 and randf() < 0.02:
			facing = signf(dx)
			throwing = true
			_set_state(State.WINDUP)
			return
	super(delta)


func _ground_strike() -> void:
	var target = _nearest_player()
	match kind:
		"crawler":   # a pounce onto the mech
			var goal_x: float = target.position.x if target != null else position.x + facing * 150.0
			_set_state(State.LEAP)
			vert_speed = 620.0
			height = 1.0
			leap_speed = clampf((goal_x - position.x) / (2.0 * 620.0 / GRAVITY), -420.0, 420.0)
			Audio.play("squish", 1.6, -6.0)
		"shellback":   # head down, charge along the lane
			_set_state(State.LEAP)
			leap_speed = facing * CHARGE_SPEED * speed_mult
			swoop_hit = false
			Audio.play("dash", 0.7)
		"riftbrute":
			_set_state(State.RECOVER)
			if throwing:
				_throw_rock(target)
			else:
				_slam()
		"tendrilpod":
			_set_state(State.RECOVER)
			if lashing:
				Audio.play("swing_big", 1.3)
				for p in get_tree().get_nodes_in_group("players"):
					var dx: float = (p.position.x - position.x) * facing
					if Cfg.same_lane(p.position.y, position.y) and dx > -30.0 and dx < stats.range + 20.0 and p.height < 100.0:
						p.take_hit(damage(), facing)
			elif target != null:
				var glob = Shell.new()
				glob.kind = "acid"
				glob.position = target.position
				glob.player_damage = damage()
				glob.radius = 55.0
				glob.enemy_damage = 0
				glob.drop_from = 260.0
				glob.fall_time = 1.0
				get_parent().add_child(glob)
				Audio.play("acid", 0.8)


## Both fists down: hits a mech in its lane just in front, and shakes the street.
func _slam() -> void:
	Audio.play("heavy_thump", 0.8)
	Audio.play("stone_hit", 0.7)
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		game.shake(6.0)
	var front := position + Vector2(facing * 70.0, 0.0)
	Cfg.sparks(get_parent(), front, 6.0, 1.0, Color("a89878"), 4)
	Cfg.sparks(get_parent(), front, 6.0, -1.0, Color("a89878"), 4)
	for p in get_tree().get_nodes_in_group("players"):
		var dx: float = (p.position.x - position.x) * facing
		if Cfg.same_lane(p.position.y, position.y) and dx > -30.0 and dx < stats.range + 40.0 and p.height < 90.0:
			p.take_hit(damage(), facing)


## A boulder lobbed onto the mech's spot (a brown target ring warns first).
func _throw_rock(target) -> void:
	Audio.play("swing_big", 0.6)
	if target == null:
		return
	var rock = Shell.new()
	rock.kind = "rock"
	rock.position = target.position
	rock.player_damage = damage()
	rock.enemy_damage = 0
	rock.radius = 70.0
	rock.drop_from = 300.0
	rock.fall_time = 1.1
	get_parent().add_child(rock)


## enemy.gd calls this every frame of a LEAP once it is back on the ground.
func _land_leap() -> void:
	if kind == "shellback":
		_charge()
		return
	# a crawler lands: a bite for a mech right underneath
	_set_state(State.RECOVER)
	state_time = -0.2
	Audio.play("squelch", 1.3)
	Cfg.sparks(get_parent(), position, 4.0, facing, Color("c8b89a"), 2)
	for p in get_tree().get_nodes_in_group("players"):
		if absf(p.position.x - position.x) < 60.0 and Cfg.same_lane(p.position.y, position.y) and p.height < 60.0:
			p.take_hit(damage(), facing)
			break


func _charge() -> void:
	if not swoop_hit:
		for p in get_tree().get_nodes_in_group("players"):
			if absf(p.position.x - position.x) < 70.0 * stats.size and Cfg.same_lane(p.position.y, position.y) \
					and p.height < 70.0:
				p.take_hit(damage(), facing)
				swoop_hit = true
				break
	if Engine.get_physics_frames() % 4 == 0:
		Cfg.sparks(get_parent(), position, 4.0, -facing, Color("a89878"), 1)
	if state_time >= CHARGE_TIME or (entered and (position.x <= arena_min + 1.0 or position.x >= arena_max - 1.0)):
		_set_state(State.RECOVER)
		state_time = -0.5   # dizzy for a moment: the time to hit back
		leap_speed = 0.0


## Broodeggs hatch crawlers and rifts let Riftborn through. Returns true once a rift
## has closed (it is gone).
func _grow(delta: float) -> bool:
	brood = brood.filter(func(b): return is_instance_valid(b) and b.is_inside_tree() and b.state != State.DEAD)
	if closing >= 0.0:
		closing -= delta
		if closing <= 0.0:
			_close()
			return true
		return false
	if kind == "tendrilpod" or state == State.DEAD or state == State.HURT:
		return false
	hatch_timer -= delta
	if hatch_timer > 0.0:
		return false
	var game = get_tree().get_first_node_in_group("game")
	if game == null or get_tree().get_nodes_in_group("enemies").size() >= BUSY:
		hatch_timer = 1.0
		return false
	if kind == "broodegg":
		hatch_timer = HATCH_TIME
		if brood.size() >= BROOD_MAX:
			return false
		var c = game._spawn_enemy("crawler", position + Vector2(facing * 36.0, randf_range(-6.0, 6.0)))
		brood.append(c)
		Audio.play("gloop", 1.2)
		Cfg.sparks(get_parent(), position, 40.0, facing, stats.trim, 4)
	else:
		hatch_timer = RIFT_TIME
		var e = game._spawn_enemy(RIFT_KINDS_OUT[randi() % RIFT_KINDS_OUT.size()], position + Vector2(facing * 20.0, 4.0))
		if e.flyer:
			e.height = 80.0   # it flies out of the rift and climbs
		brood.append(e)
		load_left -= 1
		Audio.play("lightning", 1.4, -6.0)
		Cfg.sparks(get_parent(), position, 90.0, facing, stats.trim, 6)
		if load_left <= 0:
			closing = 1.2
	return false


## The rift shuts by itself (no loot: smash it before it is done for that).
func _close() -> void:
	set_physics_process(false)
	remove_from_group("enemies")
	remove_from_group("riftborn")
	Audio.play("sparkle", 0.7, -4.0)
	Cfg.sparks(get_parent(), position, 90.0, 1.0, stats.trim, 5)
	Cfg.sparks(get_parent(), position, 90.0, -1.0, Color("e8d8ff"), 5)
	died.emit(self)
	queue_free()


# ---------------------------------------------------------------- getting hit

## Fists only reach a flyer while it is low (diving, or knocked down).
func in_reach(attacker_pos: Vector2, attacker_facing: float, reach: float) -> bool:
	return height < SWOOP_REACH and super(attacker_pos, attacker_facing, reach)


## A shot hits only between these heights (player_shot.gd). A flyer's band is roomier
## than its picture (wings, tail), so shots that look like they hit, do.
func hit_top() -> float:
	if not flyer:
		return height + 200.0 * stats.size   # like a robot: a level shot hits even a crawler
	return height + 100.0 * stats.size


func hit_bottom() -> float:
	return height - 80.0 * stats.size


## A frozen flyer hangs in the air in its block of ice (it doesn't drop).
func _freeze_hovers() -> bool:
	return flyer


## Flyers and small critters are bigger to hit than they look (enemy.hit_grace).
func hit_grace() -> float:
	if flyer:
		return FLYER_GRACE
	return super()


## Soft bodies squish when hit (not the ping of metal); big ones lower.
func _hit_sound() -> void:
	Audio.play("squish", clampf(1.5 / stats.size, 0.6, 1.8))


## Wet squelching footsteps while it walks (bigger ones step further and lower).
func _footstep(moved: float) -> void:
	if moved <= 0.0 or moved > 40.0:
		return
	step_left -= moved
	if step_left <= 0.0:
		step_left = 46.0 * stats.size
		Audio.play("squelch", clampf(1.4 / stats.size, 0.6, 1.6))


## A shellback's front is armour: shots from in front bounce off (not punches).
func take_shot(damage: int, dir: float, push: float = 1.0) -> void:
	if kind == "shellback" and dir * facing < 0.0 and can_be_hit():
		flash = 0.03
		Audio.play("ping", 1.7, -2.0)
		Cfg.sparks(get_parent(), position, 50.0 * stats.size, -dir, Color("bff4ff"), 3)
		return
	super(damage, dir, 0.0 if rooted else push)
	if rooted:
		knock_speed = 0.0
		vert_speed = 0.0


## Rooted creatures can't be knocked over or pushed about.
func take_hit(damage: int, dir: float, knockdown: bool) -> void:
	super(damage, dir, knockdown and not rooted)
	_hit_sound()
	if rooted:
		knock_speed = 0.0
		vert_speed = 0.0


## It bursts into glowing goo and sparkles (no robot parts).
func _explode() -> void:
	set_physics_process(false)
	remove_from_group("enemies")
	remove_from_group("riftborn")
	Audio.play("splat", clampf(1.3 / stats.size, 0.6, 1.5))
	Audio.play("gloop", 1.0, -4.0)
	var size: float = stats.size
	KillFx.play(self, last_weapon, size, height + 40.0 * size)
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

## Squash and stretch for the squishy invaders: a wobble like jelly when they are hit,
## and a little bounce in each step. Positive = squashed (wider, shorter).
func _jiggle() -> float:
	if frozen > 0.0:
		return 0.0
	if state == State.HURT:
		return JIGGLE_HIT * exp(-state_time * 7.0) * cos(state_time * 28.0)
	if moving and not rooted and not flyer and state == State.WALK:
		return JIGGLE_STEP * sin(walk_phase * 2.0)
	return 0.0

const JIGGLE_HIT := 0.2
const JIGGLE_STEP := 0.05


func _draw() -> void:
	var size: float = stats.size
	var shadow_scale := clampf(1.0 - height / 500.0, 0.4, 1.0) * size
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 40.0 * shadow_scale, 10.0 * shadow_scale),
		Color(0.0, 0.0, 0.0, 0.35))
	var tint := Color(5.0, 5.0, 5.0) if flash > 0.0 else Color.WHITE
	if flash <= 0.0 and chill_timer > 0.0:
		tint = Color(0.6, 0.85, 1.4)
	if flash <= 0.0 and burn_timer > 0.0:
		tint = Color(1.3, 0.7, 1.6) if burn_void else Color(1.5, 0.85, 0.55)
	if flash <= 0.0 and frozen > 0.0:
		tint = Color(0.8, 1.0, 1.7)   # frozen solid
	if state == State.WINDUP and int(state_time * 12.0) % 2 == 1 and frozen <= 0.0:
		tint = Color(1.5, 1.5, 1.2)
	var tip := 0.0
	if state == State.DOWN or state == State.DEAD:
		tip = -facing * PI * 0.5 * clampf(state_time / 0.3, 0.0, 1.0) * (1.0 if height <= 0.0 else 0.4)
	var art := size * DRAW_SCALE   # drawn bigger than its numbers: the world is shown at half resolution
	if rooted:
		tip = 0.0
		if state == State.DEAD:
			art *= maxf(0.2, 1.0 - state_time)   # shrivels away
		if closing >= 0.0:
			art *= maxf(0.05, closing / 1.2)    # a rift shrinking shut
	var lift := 30.0 * size if flyer else 0.0
	var k := _jiggle()
	draw_set_transform(Vector2(0.0, -height - lift), tip, Vector2(facing * art * (1.0 + k), art * (1.0 - k)))
	match kind:
		"skitterwing": _draw_skitterwing(tint)
		"spitbloat": _draw_spitbloat(tint)
		"crawler": _draw_crawler(tint)
		"shellback": _draw_shellback(tint)
		"riftbrute": _draw_riftbrute(tint)
		"tendrilpod": _draw_tendrilpod(tint)
		"broodegg": _draw_broodegg(tint)
		"rift": _draw_rift(tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var bar := float(stats.get("bar", 90.0 * size))
	_draw_ice(maxf(bar * 0.9, 70.0), bar - 6.0, height - (20.0 * size if flyer else 0.0))
	if state != State.DEAD:
		var w := 56.0 * size
		var top := -height - float(stats.get("bar", 90.0 * size))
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


const INK := Color(0.05, 0.03, 0.08)   # the dark outline round every creature


## Outline a polygon (closes the loop).
func _edge(pts: PackedVector2Array, col: Color, w: float) -> void:
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, col, w)


## How far through its wind-up it is (0 to 1).
func _windup_t() -> float:
	if state != State.WINDUP:
		return 0.0
	return clampf(state_time / (stats.windup * windup_mult), 0.0, 1.0)


## A low, six-legged pack critter: purple back with glowing spots, a snapping head.
func _draw_crawler(tint: Color) -> void:
	var art_set := _crawler_frames()
	if art_set.get("walk", []).size() >= 9 and art_set.get("pounce", []).size() >= 9:
		_draw_crawler_art(art_set, tint)
		return
	var body: Color = stats.body * tint
	var dark: Color = stats.body.darkened(0.45) * tint
	var glow: Color = stats.trim
	var crouch := 6.0 * _windup_t()
	var tuck := state == State.LEAP
	for pass_ in 2:   # far legs first (darker), then near legs
		for k in 3:
			var hx := -12.0 + k * 12.0 + pass_ * 3.0
			var swing := sin(walk_phase + k * 2.1 + pass_ * PI) * 7.0
			var hip := Vector2(hx, -16.0 + crouch)
			var foot := Vector2(hx + 8.0 + swing, -6.0 if tuck else 0.0)
			var knee := Vector2(hx + 4.0 + swing * 0.5, -28.0 + crouch * 0.5)
			var pts := PackedVector2Array([hip, knee, foot])
			draw_polyline(pts, INK, 6.0)
			draw_polyline(pts, dark if pass_ == 0 else body.darkened(0.2), 3.5)
	var c := Vector2(0.0, -19.0 + crouch)
	draw_colored_polygon(Cfg.ellipse_points(c, 27.0, 14.0, 16), INK)
	draw_colored_polygon(Cfg.ellipse_points(c, 24.5, 11.5, 16), body)
	draw_colored_polygon(Cfg.ellipse_points(c + Vector2(-3.0, -5.0), 16.0, 5.0, 12), body.lightened(0.2))
	for k in 3:   # glowing spots along the back
		var gp := c + Vector2(-13.0 + k * 11.0, -7.0 + absf(k - 1.0) * 2.0)
		draw_circle(gp, 5.0, Color(glow, 0.25))
		draw_circle(gp, 2.5, glow)
	# tail stub
	draw_colored_polygon(PackedVector2Array([c + Vector2(-22, -4), c + Vector2(-36, -8), c + Vector2(-22, 5)]), dark)
	# head with snapping mandibles
	var h := c + Vector2(24.0, 3.0)
	var snap := 0.3 + 0.3 * sin(flap * 6.0) if state == State.WINDUP or state == State.LEAP else 0.1
	for s in [-1.0, 1.0]:
		var m := PackedVector2Array([h + Vector2(6, s * 2.0), h + Vector2(20, s * (5.0 + snap * 10.0)), h + Vector2(14, s * 1.0)])
		draw_colored_polygon(m, Color("e8e0c8") * tint)
	draw_circle(h, 11.0, INK)
	draw_circle(h, 9.0, body.lightened(0.1))
	draw_circle(h + Vector2(4.0, -4.0), 3.0, glow)
	draw_circle(h + Vector2(-1.0, -5.0), 2.0, glow)


## The PixelLab crawler: a many-legged, plum-plated rift scuttler with cyan glowing joints.
func _draw_crawler_art(art_set: Dictionary, tint: Color) -> void:
	var tex: Texture2D
	if state == State.HURT or state == State.DOWN or state == State.DEAD:
		var hurt: Array = art_set["hurt"]
		tex = hurt[mini(hurt.size() - 1, int(state_time * 12.0))]
	elif state == State.WINDUP:
		tex = art_set["pounce"][mini(2, int(_windup_t() * 3.0))]   # coiling down to pounce
	elif state == State.LEAP:
		var air := 2.0 * 620.0 / GRAVITY
		tex = art_set["pounce"][3 + mini(5, int(clampf(state_time / air, 0.0, 0.99) * 6.0))]
	elif state == State.WALK:
		tex = art_set["walk"][1 + int(walk_phase / TAU * 8.0) % 8]
	else:
		tex = art_set["walk"][0]
	var glow_col := Color(1.0, 1.0, 1.0) * tint
	draw_texture_rect(tex, Rect2(-CRAWLER_FEET * CRAWLER_SCALE, Vector2(96.0, 96.0) * CRAWLER_SCALE), false, glow_col)


## An armoured beetle: a tall domed shell with glowing seams, a horn on its head.
func _draw_shellback(tint: Color) -> void:
	var body: Color = stats.body * tint
	var dark: Color = stats.body.darkened(0.5) * tint
	var glow: Color = stats.trim
	var charging := state == State.LEAP
	var duck := 8.0 * _windup_t() + (6.0 if charging else 0.0)   # head lowered to charge
	var legs_fast := 3.0 if charging else 1.0
	for pass_ in 2:
		for k in 3:
			var hx := -26.0 + k * 22.0 + pass_ * 6.0
			var swing := sin(walk_phase * legs_fast + k * 2.0 + pass_ * PI) * (9.0 if moving or charging else 0.0)
			var pts := PackedVector2Array([Vector2(hx, -14.0), Vector2(hx + 6.0 + swing * 0.5, -10.0), Vector2(hx + 4.0 + swing, 0.0)])
			draw_polyline(pts, INK, 8.0)
			draw_polyline(pts, dark if pass_ == 0 else body.darkened(0.3), 5.0)
	# belly
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0, -14), 42.0, 9.0, 16), dark)
	# the shell: a dome
	var dome := PackedVector2Array()
	for i in 15:
		var a := PI + PI * i / 14.0
		dome.append(Vector2(cos(a) * 46.0, -16.0 + sin(a) * 40.0))
	draw_colored_polygon(dome, body)
	_edge(dome, INK, 3.0)
	draw_colored_polygon(Cfg.ellipse_points(Vector2(-12, -40), 16.0, 7.0, 12), body.lightened(0.25))
	for x in [-18.0, 4.0, 24.0]:   # glowing seams between the plates
		var top_y := -16.0 - sqrt(maxf(0.0, 1.0 - pow(x / 46.0, 2.0))) * 40.0
		draw_line(Vector2(x, top_y + 3.0), Vector2(x * 1.15, -18.0), Color(glow, 0.8), 2.5)
	draw_line(Vector2(-44, -18), Vector2(44, -18), INK, 3.0)
	# the head and its horn
	var h := Vector2(48.0, -18.0 + duck * 0.6)
	draw_colored_polygon(Cfg.ellipse_points(h, 14.0, 11.0, 12), INK)
	draw_colored_polygon(Cfg.ellipse_points(h, 12.0, 9.0, 12), body.darkened(0.15))
	var horn := PackedVector2Array([h + Vector2(4, -8), h + Vector2(30, -26 + duck * 2.0), h + Vector2(12, 2)])
	draw_colored_polygon(horn, Color("d8e8f0") * tint)
	_edge(horn, INK, 2.0)
	draw_circle(h + Vector2(6.0, -2.0), 3.0, glow)


## A big hunched brute with glowing blue spines down its back and huge fists.
func _draw_riftbrute(tint: Color) -> void:
	var body: Color = stats.body * tint
	var dark: Color = stats.body.darkened(0.45) * tint
	var glow: Color = stats.trim
	var w := _windup_t()
	var stride := sin(walk_phase * 0.8) * (8.0 if moving else 0.0)
	var slam_down := state == State.RECOVER and state_time < 0.25 and not throwing
	# fists: hanging, raised for a slam, or one holding a rock overhead
	var near_fist := Vector2(36.0, -10.0 + stride * 0.3)
	var far_fist := Vector2(20.0, -14.0 - stride * 0.3)
	if state == State.WINDUP and not throwing:
		near_fist = near_fist.lerp(Vector2(30.0, -118.0), w)
		far_fist = far_fist.lerp(Vector2(14.0, -122.0), w)
	elif state == State.WINDUP and throwing:
		near_fist = near_fist.lerp(Vector2(-14.0, -120.0), w)
	elif slam_down:
		near_fist = Vector2(52.0, -6.0)
		far_fist = Vector2(40.0, -6.0)
	# far arm and leg
	_limb(Vector2(10.0, -78.0), far_fist, 15.0, dark)
	_limb(Vector2(4.0, -38.0), Vector2(10.0 - stride, 0.0), 15.0, dark)
	draw_circle(far_fist, 13.0, INK)
	draw_circle(far_fist, 11.0, dark)
	# near leg
	_limb(Vector2(-16.0, -38.0), Vector2(-16.0 + stride, 0.0), 17.0, body.darkened(0.15))
	# the hunched body
	var c := Vector2(-4.0, -62.0)
	draw_colored_polygon(Cfg.ellipse_points(c, 37.0, 32.0, 18), INK)
	draw_colored_polygon(Cfg.ellipse_points(c, 34.0, 29.0, 18), body)
	draw_colored_polygon(Cfg.ellipse_points(c + Vector2(4, 12), 20.0, 13.0, 12), body.lightened(0.12))   # chest
	for k in 5:   # glowing spines along the back
		var a := PI * 1.05 + k * 0.33
		var base := c + Vector2(cos(a) * 33.0, sin(a) * 28.0)
		var out := Vector2(cos(a), sin(a))
		var spike := PackedVector2Array([base - out.orthogonal() * 6.0, base + out * (16.0 + (k % 2) * 6.0), base + out.orthogonal() * 6.0])
		draw_colored_polygon(spike, Color(glow, 0.35))
		draw_colored_polygon(PackedVector2Array([spike[0].lerp(spike[1], 0.2), spike[1], spike[2].lerp(spike[1], 0.2)]), glow)
	# the head: low and forward, a toothy jaw
	var h := Vector2(32.0, -70.0)
	draw_circle(h, 15.0, INK)
	draw_circle(h, 13.0, body.darkened(0.1))
	var jaw := PackedVector2Array([h + Vector2(2, 4), h + Vector2(20, 2 + w * 6.0), h + Vector2(16, 14), h + Vector2(0, 12)])
	draw_colored_polygon(jaw, dark)
	for k in 3:
		var tx := h.x + 6.0 + k * 5.0
		draw_colored_polygon(PackedVector2Array([Vector2(tx, h.y + 4.0), Vector2(tx + 3.0, h.y + 4.0), Vector2(tx + 1.5, h.y + 9.0)]), Color("f0f0e0"))
	draw_circle(h + Vector2(6.0, -5.0), 3.5, glow)
	# near arm, on top
	_limb(Vector2(14.0, -80.0), near_fist, 17.0, body)
	draw_circle(near_fist, 15.0, INK)
	draw_circle(near_fist, 13.0, body.lightened(0.1))
	if state == State.WINDUP and throwing:
		draw_circle(near_fist + Vector2(0, -16), 16.0, Color("2a241e"))
		draw_circle(near_fist + Vector2(0, -16), 14.0, Color("6a5e52"))
		draw_circle(near_fist + Vector2(-4, -20), 4.0, Color("9a8c7a"))


## A thick limb (outline, then colour) from a to b.
func _limb(a: Vector2, b: Vector2, w: float, col: Color) -> void:
	draw_line(a, b, INK, w + 4.0)
	draw_line(a, b, col, w)
	draw_circle(a, w * 0.5 + 2.0, INK)
	draw_circle(a, w * 0.5, col)


## A fleshy pod on a stalk, rooted in a mound, with three whipping tendrils.
func _draw_tendrilpod(tint: Color) -> void:
	var body: Color = stats.body * tint
	var dark: Color = stats.body.darkened(0.5) * tint
	var glow: Color = stats.trim
	var w := _windup_t()
	# the mound and roots
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0, -3), 36.0, 10.0, 16), INK)
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0, -3), 33.0, 8.0, 16), Color("3a2a1e") * tint)
	for k in 4:
		var rx := -26.0 + k * 17.0
		draw_line(Vector2(rx * 0.3, -6.0), Vector2(rx, 2.0), dark, 4.0)
	# stalk
	var sway := sin(bob) * 3.0
	draw_line(Vector2(0, -6), Vector2(sway, -40), INK, 16.0)
	draw_line(Vector2(0, -6), Vector2(sway, -40), body.darkened(0.25), 11.0)
	var c := Vector2(sway, -60.0)
	# tendrils: pulled back while winding up a lash, whipped forward just after
	var whip := state == State.RECOVER and state_time < 0.3 and lashing
	for k in 3:
		var root := c + Vector2(-6.0 + k * 6.0, 8.0 - k * 6.0)
		var pts := PackedVector2Array()
		for s in 7:
			var t := s / 6.0
			var p: Vector2
			if whip:
				p = root + Vector2(t * 100.0, sin(t * 5.0 + k) * 6.0 + t * 30.0 - k * 6.0)
			elif state == State.WINDUP and lashing:
				p = root + Vector2(-t * 40.0 * w - t * 10.0, -t * 30.0 + sin(flap * 3.0 + t * 4.0 + k) * 5.0)
			else:
				p = root + Vector2(t * 24.0 + sin(flap * 2.0 + t * 4.0 + k * 2.0) * 8.0, t * 30.0 - 6.0 + k * 4.0)
			pts.append(p)
		draw_polyline(pts, INK, 7.0)
		draw_polyline(pts, body.lightened(0.1), 4.0)
		draw_circle(pts[pts.size() - 1], 4.0, glow)
	# the pod
	draw_colored_polygon(Cfg.ellipse_points(c, 25.0, 29.0, 16), INK)
	draw_colored_polygon(Cfg.ellipse_points(c, 22.0, 26.0, 16), body)
	draw_colored_polygon(Cfg.ellipse_points(c + Vector2(-7, -9), 8.0, 11.0, 10), body.lightened(0.25))
	for k in 4:   # petals on top
		var a := -PI * 0.5 + (k - 1.5) * 0.45
		var b := c + Vector2(cos(a), sin(a)) * 22.0
		draw_colored_polygon(PackedVector2Array([b + Vector2(-6, 2), c + Vector2(cos(a), sin(a)) * 40.0, b + Vector2(6, 2)]), dark)
	# its mouth (opens to spit) and glowing veins
	var open := 3.0 + (10.0 * w if not lashing else 0.0)
	draw_colored_polygon(Cfg.ellipse_points(c + Vector2(16, 2), 7.0, open, 10), Color(0.12, 0.02, 0.04))
	draw_circle(c + Vector2(16, 2), open * 0.4, Color(glow, 0.8))
	for k in 3:
		draw_line(c + Vector2(-10, 12), c + Vector2(-14 + k * 9.0, -18.0), Color(glow, 0.5), 2.0)


## A clutch of leathery eggs that throbs faster as the next crawler gets ready.
func _draw_broodegg(tint: Color) -> void:
	var body: Color = stats.body * tint
	var glow: Color = stats.trim
	var ready := 1.0 - clampf(hatch_timer / HATCH_TIME, 0.0, 1.0)
	var throb := 1.0 + (0.03 + 0.05 * ready) * sin(bob * (2.0 + ready * 6.0))
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0, -2), 34.0, 8.0, 16), Color(glow, 0.25))   # slime
	for e in [[Vector2(-18, -18), 13.0, 16.0], [Vector2(18, -16), 12.0, 14.0]]:
		draw_colored_polygon(Cfg.ellipse_points(e[0], e[1] + 2.0, e[2] + 2.0, 14), INK)
		draw_colored_polygon(Cfg.ellipse_points(e[0], e[1], e[2], 14), body.darkened(0.2))
	var c := Vector2(0.0, -30.0)
	draw_colored_polygon(Cfg.ellipse_points(c, 24.0 * throb, 31.0 * throb, 18), INK)
	draw_colored_polygon(Cfg.ellipse_points(c, 21.5 * throb, 28.5 * throb, 18), body)
	draw_colored_polygon(Cfg.ellipse_points(c, 14.0 * throb, 20.0 * throb, 14), Color(glow, 0.15 + 0.35 * ready))   # glow inside
	draw_colored_polygon(Cfg.ellipse_points(c + Vector2(-8, -12), 6.0, 9.0, 10), body.lightened(0.3))
	for k in 4:   # veins
		var a := 0.6 + k * 0.7
		var tip := c + Vector2(cos(a) * 20.0, sin(a) * 26.0 - 30.0) * throb
		draw_line(c + Vector2(0, 12), tip, Color(glow, 0.3 + 0.5 * ready), 2.0)
	if ready > 0.7:   # cracking open
		draw_polyline(PackedVector2Array([c + Vector2(-4, -26), c + Vector2(2, -18), c + Vector2(-3, -10), c + Vector2(4, -4)]), Color("fff0ff"), 2.0)


## A small rift: a jagged, swirling tear in the air, purple light round a black core.
func _draw_rift(_tint: Color) -> void:
	var glow: Color = stats.trim
	var c := Vector2(0.0, -62.0)
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0, -2), 40.0, 9.0, 16), Color(glow, 0.3))   # light on the ground
	draw_colored_polygon(Cfg.ellipse_points(c, 46.0, 68.0, 20), Color(glow, 0.18))
	var tear := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		var r := 1.0 + 0.12 * sin(i * 3.0 + flap * 5.0)
		tear.append(c + Vector2(cos(a) * 34.0 * r, sin(a) * 58.0 * r))
	draw_colored_polygon(tear, Color("1a0838"))
	_edge(tear, glow, 3.0)
	for arm in 2:   # two swirling arms
		var pts := PackedVector2Array()
		for t in 30:
			var f := t / 30.0
			var a := flap * 2.5 + f * 7.0 + arm * PI
			pts.append(c + Vector2(cos(a) * 30.0 * (1.0 - f), sin(a) * 52.0 * (1.0 - f)))
		draw_polyline(pts, glow if arm == 0 else Color("6ad8ff"), 3.0)
	draw_colored_polygon(Cfg.ellipse_points(c, 9.0, 16.0, 12), Color(0.0, 0.0, 0.02))
	if flash > 0.0:
		draw_colored_polygon(tear, Color(1, 1, 1, 0.6))
	for k in 4:   # sparks circling it
		var a := flap * 1.7 + k * TAU / 4.0
		draw_circle(c + Vector2(cos(a) * 40.0, sin(a) * 64.0), 2.5, Color("f0e0ff"))
