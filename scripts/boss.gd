extends Node2D
## A stage boss: a huge robot with several attacks it picks between.
## It behaves like an enemy to the rest of the game (group "enemies", take_hit,
## take_shot...), but it is never knocked down and has its own health bar on
## the HUD. Below half health it gets angry: faster, and more attacks.
##
## Attacks (each one is telegraphed so you can dodge it):
##   punch    - walks into your lane and swings (step out of the lane)
##   charge   - lines up with your lane, flashes, then rams across the screen (change lane!)
##   missiles - fires bolts into three lanes (jump over them, or find the gap)
##   slam     - leaps and lands with a quake that hits everyone on the ground (jump!)
##   summon   - calls in two Scrappers (only when hurt)

signal died(enemy)

const Cfg = preload("res://scripts/config.gd")
const Sprites = preload("res://scripts/sprites.gd")
const SpecialFx = preload("res://scripts/special_fx.gd")

const BOSSES := {
	"wrecker": {"name": "WRECKER-01", "sheet": "boss_wrecker", "hp": 60, "speed": 110.0, "damage": 16,
		"attacks": ["punch", "charge", "punch", "missiles"]},
	"volt": {"name": "VOLT HOUND", "sheet": "boss_volt", "hp": 75, "speed": 130.0, "damage": 16,
		"attacks": ["missiles", "charge", "punch", "missiles"]},
	"crusher": {"name": "CRUSHER", "sheet": "boss_crusher", "hp": 90, "speed": 100.0, "damage": 18,
		"attacks": ["slam", "punch", "summon", "punch", "slam"]},
	"wrecker2": {"name": "WRECKER MK2", "sheet": "boss_wrecker2", "hp": 110, "speed": 125.0, "damage": 18,
		"attacks": ["charge", "slam", "missiles", "punch", "summon"]},
	"volt2": {"name": "VOLT KING", "sheet": "boss_volt2", "hp": 125, "speed": 140.0, "damage": 18,
		"attacks": ["missiles", "charge", "slam", "punch", "summon", "missiles"]},
	"overlord": {"name": "THE OVERLORD", "sheet": "boss_overlord", "hp": 150, "speed": 140.0, "damage": 20,
		"attacks": ["charge", "missiles", "slam", "punch", "summon", "charge", "slam"]},
}

enum State { INTRO, CHOOSE, MOVE, WINDUP, ACT, RECOVER, DEAD }

var kind := "boss"
var boss_id := "wrecker"
var def: Dictionary
var stats := {"size": 1.6}      # shots and punches use stats.size for how wide it is
var hp := 1
var max_hp := 1
var hp_mult := 1.0
var dmg_mult := 1.0
var display_name := ""

var state := State.INTRO
var state_time := 0.0
var attack := ""
var attack_i := 0
var summons := 0
var angry := false
var facing := -1.0
var height := 0.0
var vert_speed := 0.0
var flash := 0.0
var chill_timer := 0.0
var walk_phase := 0.0
var moving := false
var charge_dir := 1.0
var charge_hit := false
var slam_target := 0.0
var volleys := 0
var death_booms := 0

var arena_min := 40.0
var arena_max := Cfg.STAGE_WIDTH - 40.0


func _ready() -> void:
	def = BOSSES[boss_id]
	display_name = def.name
	max_hp = int(round(def.hp * hp_mult))
	hp = max_hp
	add_to_group("enemies")
	add_to_group("bosses")


func _speed() -> float:
	var s: float = def.speed * (1.3 if angry else 1.0)
	return s * (0.6 if chill_timer > 0.0 else 1.0)


func _dmg() -> int:
	return int(round(def.damage * dmg_mult))


func _set_state(s: State) -> void:
	state = s
	state_time = 0.0


func _target():
	var best = null
	for p in get_tree().get_nodes_in_group("players"):
		if p.can_be_targeted():
			best = p
	return best


func _game():
	return get_tree().get_first_node_in_group("game")


func _physics_process(delta: float) -> void:
	state_time += delta
	flash = maxf(flash - delta, 0.0)
	chill_timer = maxf(chill_timer - delta, 0.0)
	moving = false
	var target = _target()
	match state:
		State.INTRO:
			# walk in from the right edge
			facing = -1.0
			moving = true
			position.x -= 160.0 * delta
			if position.x <= arena_max - 120.0:
				_set_state(State.RECOVER)
		State.CHOOSE:
			if target == null:
				return
			attack = def.attacks[attack_i % def.attacks.size()]
			attack_i += 1
			if attack == "summon" and (summons >= 2 or hp > max_hp * 0.6):
				attack = "punch"
			_set_state(State.MOVE)
		State.MOVE:
			_move_for_attack(delta, target)
		State.WINDUP:
			_windup(delta, target)
		State.ACT:
			_act(delta, target)
		State.RECOVER:
			if state_time >= (0.6 if angry else 1.0):
				_set_state(State.CHOOSE)
		State.DEAD:
			_dying(delta)
	# falling back down after a slam leap
	if state != State.ACT or attack != "slam":
		if height > 0.0:
			vert_speed -= 2600.0 * delta
			height = maxf(height + vert_speed * delta, 0.0)


func _process(delta: float) -> void:
	if moving:
		walk_phase += delta * 7.0
	queue_redraw()


func _walk_to(goal: Vector2, delta: float) -> bool:
	var d := goal - position
	var sp := _speed()
	if absf(d.x) > 8.0:
		position.x += signf(d.x) * minf(sp * delta, absf(d.x))
		moving = true
	if absf(d.y) > 4.0:
		position.y += signf(d.y) * minf(sp * 0.7 * delta, absf(d.y))
		moving = true
	position.x = clampf(position.x, arena_min, arena_max)
	position.y = clampf(position.y, Cfg.LANE_TOP, Cfg.LANE_BOTTOM)
	return absf(d.x) <= 8.0 and absf(d.y) <= 4.0


func _move_for_attack(delta: float, target) -> void:
	if target == null:
		return
	var dx: float = target.position.x - position.x
	if absf(dx) > 4.0:
		facing = signf(dx)
	match attack:
		"punch":
			var side := -signf(dx) if dx != 0.0 else 1.0
			var goal := Vector2(target.position.x + side * 130.0, target.position.y)
			goal.x = clampf(goal.x, arena_min + 60.0, arena_max - 60.0)
			_walk_to(goal, delta)
			if (absf(dx) < 190.0 and Cfg.same_lane(target.position.y, position.y)) or state_time > 3.0:
				_set_state(State.WINDUP)
		"charge":
			# line up with the player's lane, then flash before the charge
			_walk_to(Vector2(position.x, target.position.y), delta)
			if Cfg.same_lane(target.position.y, position.y) or state_time > 1.2:
				charge_dir = signf(dx) if dx != 0.0 else -facing
				facing = charge_dir
				Audio.play("boss_charge")
				_set_state(State.WINDUP)
		"missiles":
			# back off to the edge of the screen first
			var edge := arena_max - 100.0 if position.x > (arena_min + arena_max) * 0.5 else arena_min + 100.0
			if _walk_to(Vector2(edge, position.y), delta) or state_time > 1.5:
				facing = signf(target.position.x - position.x)
				volleys = 2 if angry else 1
				_set_state(State.WINDUP)
		_:
			_set_state(State.WINDUP)


func _windup(_delta: float, target) -> void:
	var wait: float = {"punch": 0.55, "charge": 0.8, "missiles": 0.6, "slam": 0.5, "summon": 0.6}[attack]
	if angry:
		wait *= 0.8
	if attack == "charge" and int(state_time * 10.0) % 3 == 0:
		Cfg.sparks(get_parent(), position, 10.0, -charge_dir, Color("c8b89a"), 1)   # dust: about to charge!
	if state_time >= wait:
		match attack:
			"slam":
				slam_target = target.position.x if target != null else position.x
				vert_speed = 1300.0
				height = 1.0
			"summon":
				var game = _game()
				if game != null:
					game.boss_summon()
				summons += 1
			"missiles":
				_fire_missiles(target)
		charge_hit = false
		_set_state(State.ACT)


func _act(delta: float, target) -> void:
	match attack:
		"punch":
			if state_time >= 0.05 and state_time - delta < 0.05:
				Audio.play("boss_swing")
				for p in get_tree().get_nodes_in_group("players"):
					var dx: float = (p.position.x - position.x) * facing
					if Cfg.same_lane(p.position.y, position.y) and dx > -20.0 and dx < 230.0 and p.height < 140.0:
						p.take_hit(_dmg(), facing)
				var game = _game()
				if game != null:
					game.shake(8.0)
			if state_time >= 0.35:
				_set_state(State.RECOVER)
		"charge":
			moving = true
			position.x += charge_dir * 880.0 * delta
			if not charge_hit:
				for p in get_tree().get_nodes_in_group("players"):
					if Cfg.same_lane(p.position.y, position.y) and absf(p.position.x - position.x) < 90.0 and p.height < 150.0:
						if p.take_hit(_dmg() + 4, charge_dir):
							charge_hit = true
			for c in get_tree().get_nodes_in_group("breakable"):
				if c.in_reach(position, charge_dir, 80.0):
					c.hit(charge_dir, 3)
			if position.x <= arena_min + 40.0 or position.x >= arena_max - 40.0 or state_time > 2.5:
				position.x = clampf(position.x, arena_min + 40.0, arena_max - 40.0)
				var game = _game()
				if game != null:
					game.shake(14.0)
				_set_state(State.RECOVER)
		"missiles":
			if state_time >= 0.7 and volleys > 0:
				_fire_missiles(target)
				state_time = 0.0
			elif state_time >= 0.5 and volleys <= 0:
				_set_state(State.RECOVER)
		"slam":
			# leap towards the player, then crash down
			vert_speed -= 2600.0 * delta
			height += vert_speed * delta
			position.x = move_toward(position.x, clampf(slam_target, arena_min + 60.0, arena_max - 60.0), 500.0 * delta)
			if height <= 0.0 and vert_speed < 0.0:
				height = 0.0
				vert_speed = 0.0
				_quake()
				_set_state(State.RECOVER)
		_:
			_set_state(State.RECOVER)


func _fire_missiles(target) -> void:
	volleys -= 1
	var game = _game()
	if game == null:
		return
	var ty: float = target.position.y if target != null else position.y
	for off in [-75.0, 0.0, 75.0]:
		var y := clampf(ty + off, Cfg.LANE_TOP + 4.0, Cfg.LANE_BOTTOM - 4.0)
		game.fire_bullet(Vector2(position.x + facing * 120.0, y), facing, 70.0, _dmg() - 6)
	game.shake(5.0)
	Audio.play("enemy_shot", 0.7)


## Landing from the slam: hurts every mech on the ground nearby, in any lane.
func _quake() -> void:
	var fx = SpecialFx.new()
	fx.kind = "ring"
	fx.reach = 330.0
	fx.color = Color("c8b89a")
	fx.position = position
	get_parent().add_child(fx)
	Audio.play("quake")
	var game = _game()
	if game != null:
		game.shake(20.0)
		game.hit_stop(0.06)
	for p in get_tree().get_nodes_in_group("players"):
		if absf(p.position.x - position.x) < 330.0 and absf(p.position.y - position.y) < 150.0 and p.height < 30.0:
			p.take_hit(_dmg(), signf(p.position.x - position.x + 0.01))
	for c in get_tree().get_nodes_in_group("breakable"):
		if absf(c.position.x - position.x) < 200.0 and absf(c.position.y - position.y) < 100.0:
			c.hit(signf(c.position.x - position.x + 0.01), 2)


# ---------------------------------------------------------------- getting hit

func can_be_hit() -> bool:
	return state != State.DEAD and state != State.INTRO


func in_reach(attacker_pos: Vector2, attacker_facing: float, reach: float) -> bool:
	var dx := (position.x - attacker_pos.x) * attacker_facing
	return absf(position.y - attacker_pos.y) <= Cfg.LANE_TOLERANCE * 1.4 and dx > -30.0 and dx < reach + 40.0


func take_hit(damage: int, dir: float, knockdown: bool) -> void:
	_hurt(damage, dir)
	var game = _game()
	if game != null:
		game.impact(position + Vector2(-dir * 40.0, 0.0), 150.0 + height, knockdown or hp <= 0)
	if knockdown and state != State.DEAD and attack != "charge":
		position.x = clampf(position.x + dir * 30.0, arena_min, arena_max)


func take_shot(damage: int, dir: float, _push: float = 1.0) -> void:
	_hurt(damage, dir)   # bosses don't get shoved; the shot draws its own sparks (main.shot_impact)
	Audio.play("ping", 0.8)


func chill(seconds: float) -> void:
	chill_timer = maxf(chill_timer, seconds * 0.5)


func _hurt(damage: int, dir: float) -> void:
	if state == State.DEAD:
		return
	hp -= damage
	flash = 0.08
	Cfg.sparks(get_parent(), position, 160.0 + height, dir, Color("fff2a8"), 3)
	if not angry and hp <= max_hp / 2:
		angry = true
		Audio.play("boss_angry")
		var game = _game()
		if game != null:
			game.show_message(display_name + " IS ANGRY!")
	if hp <= 0:
		hp = 0
		_set_state(State.DEAD)
		remove_from_group("enemies")
		height = 0.0


func _dying(_delta: float) -> void:
	var game = _game()
	# a string of explosions, then it falls apart
	if death_booms < 6 and state_time >= death_booms * 0.25:
		death_booms += 1
		if game != null:
			var fx_pos := position + Vector2(randf_range(-80.0, 80.0), randf_range(-6.0, 6.0))
			game.explode_fx(fx_pos)
	if state_time >= 1.8:
		set_physics_process(false)
		died.emit(self)
		queue_free()


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var shadow_scale := clampf(1.0 - height / 600.0, 0.4, 1.0)
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 90.0 * shadow_scale, 22.0 * shadow_scale), Color(0.0, 0.0, 0.0, 0.4))
	var shake_x := randf_range(-4.0, 4.0) if state == State.DEAD else 0.0
	var tip := -facing * 0.3 * clampf(state_time, 0.0, 1.0) if state == State.DEAD else 0.0
	draw_set_transform(Vector2(shake_x, -height), tip, Vector2(facing, 1.0))
	var anim := "idle"
	var frame := int(Time.get_ticks_msec() * 0.003)
	match state:
		State.DEAD:
			anim = "hurt"
			frame = 0
		State.WINDUP:
			match attack:
				"charge":
					anim = "charge"
					frame = 0
				"slam":
					anim = "slam"
					frame = 0
				"missiles":
					anim = "fire"
					frame = 0
				_:
					anim = "windup"
					frame = 0
		State.ACT:
			match attack:
				"charge":
					anim = "charge"
					frame = int(walk_phase * 2.0)
				"slam":
					anim = "slam"
					frame = 1
				"missiles":
					anim = "fire"
					frame = 1 if state_time < 0.15 else 0
				_:
					anim = "strike"
					frame = 0 if state_time < 0.15 else 1
		_:
			if moving:
				anim = "walk"
				frame = int(walk_phase / TAU * 4.0)
	var tint := Color(5.0, 5.0, 5.0) if flash > 0.0 else Color.WHITE
	if chill_timer > 0.0 and flash <= 0.0:
		tint = Color(0.6, 0.85, 1.4)
	if state == State.WINDUP and int(state_time * 12.0) % 2 == 1:
		tint = Color(1.6, 0.7, 0.7)
	elif angry and flash <= 0.0 and int(Time.get_ticks_msec() * 0.004) % 4 == 0:
		tint = Color(1.25, 0.9, 0.9)
	Sprites.draw(self, def.sheet, anim, frame, tint)
