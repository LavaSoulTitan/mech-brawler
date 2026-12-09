extends Node2D
## The player's mech: movement, jumping, the punch combo, guns and the special.
## Which mech it is (Rustback, Sparrow-X...) comes from mech_id; its stats are in
## mechs.gd and its sprite sheet in art/ (see sprite_defs.gd).
##
## position.x = how far along the street, position.y = which lane (depth).
## `height` is how far off the ground the mech is while jumping, so the shadow
## stays on the ground and the body rises above it.

signal health_changed(hp: int, max_hp: int)
signal died
signal energy_changed(energy: int, max_energy: int)
signal landed(fall_speed: float)   # a heavy landing (main.gd shakes the screen)
signal weapon_changed              # gun, ammo, heat or pipe changed (for the HUD)

const Cfg = preload("res://scripts/config.gd")
const Sprites = preload("res://scripts/sprites.gd")
const Mechs = preload("res://scripts/mechs.gd")
const Weapons = preload("res://scripts/weapons.gd")
const SpecialFx = preload("res://scripts/special_fx.gd")

const BASE_SPEED_X := 300.0
const BASE_SPEED_Y := 180.0
const GRAVITY := 2600.0
const BASE_JUMP := 820.0

const MAX_ENERGY := 100
const STOMP_SPEED := 300.0    # land on a prop faster than this and it takes damage
const HURT_TIME := 0.3        # how long the mech is stunned after being hit
const INVULN_TIME := 0.9      # how long it blinks and can't be hit again
const COMBO_WINDOW := 0.35    # time after a punch ends to press again and keep the combo going

## The 3-hit combo: two quick jabs, then a big finisher that knocks enemies down.
## time = how long the move lasts, hit_at = when the fist connects.
const COMBO := [
	{"time": 0.24, "hit_at": 0.08, "damage": 1, "reach": 125.0, "knockdown": false},
	{"time": 0.24, "hit_at": 0.08, "damage": 1, "reach": 125.0, "knockdown": false},
	{"time": 0.42, "hit_at": 0.15, "damage": 2, "reach": 145.0, "knockdown": true},
]

const COOL_RATE := 40.0       # heat lost per second (every gun cools, even when put away)
const PIPE_HITS := 20         # a pipe breaks after this many hits
const PIPE_REACH := 55.0      # extra reach with the pipe
# Where a gun is carried, and where its shots come out (forward, up from the feet, for size 1).
#   "hand":     the forearm opens into the gun, so the arm is busy (gun poses "shoot_*").
#   "shoulder": the gun sits on a shoulder mount and the arms stay free for punching.
#               Not used yet: the planned next step (needs shoulder art per mech).
const GUN_MOUNTS := {
	"hand": {"muzzle": Vector2(96.0, 108.0), "arm_pose": true},
	"shoulder": {"muzzle": Vector2(58.0, 150.0), "arm_pose": false},
}

# ---- which mech, and its stats (set from mechs.gd in setup())
var mech_id := "rustback"
var mech_name := "RUSTBACK"
var sheet := "rustback"
var size := 1.0
var speed_x := BASE_SPEED_X
var speed_y := BASE_SPEED_Y
var jump_speed := BASE_JUMP
var max_hp := 100
var power := 1.0
var special := "shockwave"
var can_double_jump := false
var revives_left := 0

var controls = null            # set by main.gd (the touch controls)
var auto_exit := false         # stage clear: walk off screen right, ignoring the controls

# ---- guns: two slots chosen in the Hangar, plus a pickup gun that takes over until empty
var slots: Array = ["blaster", ""]
var active_slot := 0
var pickup_gun := ""           # spread / rocket from the street ("" = none)
var gun_ammo := 0
var heat := {}                 # gun id -> heat 0..100
var overheated := {}           # gun id -> true while cooling down from an overheat
var pipe_hits := 0             # > 0 while holding a pipe
var fire_cooldown := 0.0
var muzzle_flash := 0.0
# Attack mode: firing raises the gun and it stays out (idle, walking, jumping) until you
# punch; punching puts it away until you fire again.
var stance := "gun"            # "gun" or "melee"
var gun_mount := "hand"        # a key of GUN_MOUNTS (later: per mech, from mechs.gd)

var facing := 1.0              # 1 = right, -1 = left
var height := 0.0
var vert_speed := 0.0
var air_jumps := 0
var floor_h := 0.0             # height of the ground under the mech (top of a prop, or 0)
var floor_prop = null          # the prop we're standing on, if any
var walk_phase := 0.0
var stride := 0.0
var moving := false

var hp := 100
var energy := 0
var dead := false
var hurt_timer := 0.0
var invuln_timer := 0.0
var knock_speed := 0.0

# ---- special ability state
var special_cooldown := 0.0
var shield_timer := 0.0        # Iron Wall / Shield Dome: nothing hurts the mech
var cloak_timer := 0.0         # Cloak: robots can't see it, punches do double damage
var dash_timer := 0.0          # Air Dash in progress
var dash_hits: Array = []

var attacking := false
var combo_step := 0            # which punch of the combo is playing: 0, 1 or 2
var attack_timer := 0.0        # counts up while a punch plays
var attack_hit_done := true
var queued_attack := false     # attack pressed during a punch: do the next one straight after
var combo_timer := 0.0         # time left to continue the combo

# Walls of the fight area. main.gd narrows these when the screen locks.
var arena_min := 40.0
var arena_max := Cfg.STAGE_WIDTH - 40.0


## Load a mech's stats and the guns chosen in the Hangar. Call before adding it to the scene.
func setup(id: String, primary: String = "blaster", secondary: String = "") -> void:
	var m: Dictionary = Mechs.MECHS[id]
	mech_id = id
	mech_name = m.name
	sheet = "rustback" if id == "rustback" else "mech_" + id
	size = m.size
	speed_x = BASE_SPEED_X * m.speed
	speed_y = BASE_SPEED_Y * m.speed
	jump_speed = BASE_JUMP * m.jump
	max_hp = m.hp
	hp = max_hp
	power = m.power
	special = m.special
	can_double_jump = m.get("double_jump", false)
	revives_left = 1 if m.get("revive", false) else 0
	slots = [primary if primary != "" else "blaster", secondary]
	active_slot = 0


func _ready() -> void:
	add_to_group("players")


## The gun firing right now: a pickup gun if holding one, otherwise the active slot.
func current_gun() -> String:
	return pickup_gun if pickup_gun != "" else slots[active_slot]


## Where shots come out, from the feet (x forward, y up), for this mech's size and gun mount.
func muzzle_offset() -> Vector2:
	return GUN_MOUNTS[gun_mount].muzzle * size


## Is the gun drawn in this animation? A hand gun only shows in the gun poses;
## a shoulder gun is always there (except when knocked out).
func gun_shown(anim: String) -> bool:
	if GUN_MOUNTS[gun_mount].arm_pose:
		return anim.begins_with("shoot")
	return not dead


func gun_heat(id: String) -> float:
	return heat.get(id, 0.0)


func is_overheated(id: String) -> bool:
	return overheated.get(id, false)


func _physics_process(delta: float) -> void:
	invuln_timer = maxf(invuln_timer - delta, 0.0)
	hurt_timer = maxf(hurt_timer - delta, 0.0)
	combo_timer = maxf(combo_timer - delta, 0.0)
	special_cooldown = maxf(special_cooldown - delta, 0.0)
	shield_timer = maxf(shield_timer - delta, 0.0)
	cloak_timer = maxf(cloak_timer - delta, 0.0)
	_update_gun(delta)

	var dir := Vector2.ZERO
	var fire_held := false
	if auto_exit and not dead:
		# stage clear: the mech marches off the right of the screen by itself
		dir = Vector2(1.0, 0.0)
		attacking = false
	elif not dead:
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if controls != null and controls.move_vector.length() > dir.length():
			dir = controls.move_vector
		if Input.is_action_just_pressed("jump"):
			try_jump()
		if Input.is_action_just_pressed("attack"):
			try_attack()
		if Input.is_action_just_pressed("special"):
			try_special()
		if Input.is_action_just_pressed("swap"):
			try_swap()
		fire_held = Input.is_action_pressed("fire") or (controls != null and controls.fire_held)
		if fire_held:
			try_fire()
	if hurt_timer > 0.0:
		dir = Vector2.ZERO

	moving = dir.length() > 0.05
	# While holding fire the mech keeps facing the same way, so you can back off and shoot.
	if absf(dir.x) > 0.1 and not attacking and not fire_held and dash_timer <= 0.0:
		facing = signf(dir.x)

	# Move one axis at a time so the mech slides along crates instead of sticking.
	var speed_scale := 0.25 if attacking else 1.0
	var step := Vector2(dir.x * speed_x, dir.y * speed_y) * delta * speed_scale
	if dash_timer > 0.0:
		step = Vector2(facing * 1100.0 * delta, 0.0)
		_update_dash(delta)
	_move(Vector2(step.x, 0.0))
	_move(Vector2(0.0, step.y))

	# Being knocked back by a hit
	if knock_speed != 0.0:
		_move(Vector2(knock_speed * delta, 0.0))
		knock_speed = move_toward(knock_speed, 0.0, 1600.0 * delta)

	# Jump physics. floor_h is whatever is under the mech: 0 for the street, or the
	# top of a crate / barrel / car it is standing on (or falling onto).
	floor_h = _floor_under(position, height)
	if height > floor_h or vert_speed > 0.0:
		vert_speed -= GRAVITY * delta
		height += vert_speed * delta
		if height <= floor_h and vert_speed <= 0.0:
			var fall_speed := -vert_speed
			height = floor_h
			vert_speed = 0.0
			if fall_speed > 600.0:
				landed.emit(fall_speed)
				Audio.play("land")
			if floor_h > 0.0:
				_stomp(fall_speed)
			if floor_h <= 0.0:
				_push_out_of_crates()
	if on_ground():
		air_jumps = 1 if can_double_jump else 0
	z_index = 1 if floor_h > 0.0 else 0   # draw on top of the prop we're standing on

	if attacking:
		_update_attack(delta)


func _process(delta: float) -> void:
	var target := 1.0 if (moving and on_ground()) else 0.0
	stride = move_toward(stride, target, delta * 8.0)
	if stride > 0.01:
		var before := walk_phase
		walk_phase += delta * 11.0
		# a clank on each footstep; big heavy mechs stomp deeper and louder
		if stride > 0.5 and floori(walk_phase / PI) != floori(before / PI):
			Audio.play("step", 1.15 / size, (size - 1.0) * 14.0)
	# Blink while invulnerable, tint red just after a hit, see-through while cloaked.
	if dead:
		modulate = Color(0.7, 0.7, 0.7)
	elif hurt_timer > 0.0:
		modulate = Color(1.0, 0.55, 0.55)
	elif cloak_timer > 0.0:
		modulate = Color(0.7, 0.8, 1.0, 0.3 + 0.1 * sin(Time.get_ticks_msec() * 0.02))
	elif invuln_timer > 0.0 and shield_timer <= 0.0:
		modulate = Color(1.0, 1.0, 1.0, 0.35 if int(invuln_timer * 16.0) % 2 == 0 else 1.0)
	else:
		modulate = Color.WHITE
	queue_redraw()


func try_jump() -> void:
	if dead or hurt_timer > 0.0 or attacking:
		return
	if on_ground():
		vert_speed = jump_speed
		Audio.play("jump")
	elif air_jumps > 0:
		air_jumps -= 1
		Audio.play("jump2")
		vert_speed = jump_speed * 0.85
		Cfg.sparks(get_parent(), position, height, -facing, Color("b8f4ff"), 4)


# ---------------------------------------------------------------- guns

func _update_gun(delta: float) -> void:
	fire_cooldown = maxf(fire_cooldown - delta, 0.0)
	muzzle_flash = maxf(muzzle_flash - delta, 0.0)
	var changed := false
	for id in heat:
		if heat[id] > 0.0:
			heat[id] = maxf(heat[id] - COOL_RATE * delta, 0.0)
			if heat[id] <= 0.0:
				overheated[id] = false
			changed = true
	if changed:
		weapon_changed.emit()


func try_fire() -> void:
	if dead or hurt_timer > 0.0 or attacking or fire_cooldown > 0.0 or dash_timer > 0.0:
		return
	var id := current_gun()
	if is_overheated(id):
		return
	var game = get_tree().get_first_node_in_group("game")
	if game == null:
		return
	var g: Dictionary = Weapons.GUNS[id]
	# (shots start a little behind the muzzle so a robot right in your face still gets hit)
	var mz := muzzle_offset()
	var muzzle := position + Vector2(facing * (mz.x - 36.0), 0.0)
	var lift := mz.y + height
	var jitter: float = g.get("jitter", 0.0)
	var power_snd: Array = Weapons.SOUND_POWER.get(g.rarity, [0.0, 1.0])
	Audio.play(Weapons.SOUNDS.get(id, "bolt"), power_snd[1], power_snd[0])
	if g.rarity == "Legendary" or g.get("recoil", 0.0) >= 90.0:
		Audio.play("heavy_thump")
	for s in g.shots:
		var drift: float = s[1] + (randf_range(-jitter, jitter) if jitter > 0.0 else 0.0)
		game.fire_player_shot(muzzle, facing, s[0], lift + (randf_range(-6.0, 6.0) if jitter > 0.0 else 0.0), drift)
	if g.has("recoil"):
		knock_speed -= facing * g.recoil
		game.shake(g.recoil / 30.0)
	if pickup_gun != "":
		gun_ammo -= 1
		if gun_ammo <= 0:
			pickup_gun = ""
			game.show_message("OUT OF AMMO")
			Audio.play("empty")
	else:
		heat[id] = gun_heat(id) + g.heat
		if heat[id] >= 100.0:
			heat[id] = 100.0
			overheated[id] = true
			Audio.play("overheat")
	fire_cooldown = g.rate
	stance = "gun"
	muzzle_flash = 0.06
	weapon_changed.emit()


## Switch between the primary and secondary gun (if a secondary is chosen).
func try_swap() -> void:
	if dead or slots[1] == "":
		return
	active_slot = 1 - active_slot
	stance = "gun"            # show the gun you just switched to
	Audio.play("swap")
	var game = get_tree().get_first_node_in_group("game")
	if game != null and pickup_gun == "":
		game.show_message(Weapons.GUNS[slots[active_slot]].name)
	weapon_changed.emit()


## Picked up a weapon: a pipe (melee) or a gun (used until its ammo runs out).
func give_weapon(kind: String) -> void:
	if kind == "pipe":
		pipe_hits = PIPE_HITS
		stance = "melee"      # hold up the new pipe
	else:
		pickup_gun = kind
		gun_ammo = Weapons.GUNS[kind].ammo
		stance = "gun"        # show off the new gun
	weapon_changed.emit()


# ---------------------------------------------------------------- punching

func try_attack() -> void:
	if dead or hurt_timer > 0.0 or dash_timer > 0.0:
		return
	if attacking:
		queued_attack = true
		return
	if combo_timer > 0.0 and combo_step < COMBO.size() - 1:
		_start_attack(combo_step + 1)
	else:
		_start_attack(0)


func _start_attack(step: int) -> void:
	attacking = true
	stance = "melee"
	combo_step = step
	attack_timer = 0.0
	attack_hit_done = false
	queued_attack = false
	Audio.play("swing_big" if step == COMBO.size() - 1 else "swing", 1.0 + step * 0.1)


func _update_attack(delta: float) -> void:
	attack_timer += delta
	var move: Dictionary = COMBO[combo_step]
	if not attack_hit_done and attack_timer >= move.hit_at:
		attack_hit_done = true
		_do_hit(move)
	if attack_timer >= move.time:
		attacking = false
		if queued_attack and combo_step < COMBO.size() - 1:
			_start_attack(combo_step + 1)
		else:
			queued_attack = false
			combo_timer = COMBO_WINDOW if combo_step < COMBO.size() - 1 else 0.0


## How hard a punch hits with this mech (power), a pipe and the cloak bonus.
func punch_damage(base: int) -> int:
	var d := maxi(1, int(round(base * power)))
	if pipe_hits > 0:
		d += 1
	if cloak_timer > 0.0:
		d *= 2
	return d


func _do_hit(move: Dictionary) -> void:
	if height > 90.0 * size:
		return   # too high up to reach anything on the ground
	# Holding a pipe: longer reach and +1 damage, but it wears out.
	var reach: float = move.reach * (0.85 + size * 0.15) + (PIPE_REACH if pipe_hits > 0 else 0.0)
	var damage := punch_damage(move.damage)
	var landed_any := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.can_be_hit() and e.in_reach(position, facing, reach):
			e.take_hit(damage, facing, move.knockdown)
			add_energy(4)
			landed_any = true
	for c in get_tree().get_nodes_in_group("breakable"):
		if c.in_reach(position, facing, reach):
			c.hit(facing, damage)
			landed_any = true
	if landed_any and pipe_hits > 0:
		pipe_hits -= 1
		if pipe_hits == 0:
			var game = get_tree().get_first_node_in_group("game")
			if game != null:
				game.show_message("PIPE BROKE!")
			Audio.play("metal_break")
		weapon_changed.emit()


# ---------------------------------------------------------------- special ability

func special_ready() -> bool:
	return energy >= Mechs.SPECIAL_COST and special_cooldown <= 0.0 and not dead


func try_special() -> void:
	if not special_ready() or hurt_timer > 0.0:
		return
	var game = get_tree().get_first_node_in_group("game")
	if game == null:
		return
	energy -= Mechs.SPECIAL_COST
	energy_changed.emit(energy, MAX_ENERGY)
	special_cooldown = Mechs.SPECIAL_COOLDOWN
	attacking = false
	Audio.play(SPECIAL_SOUND.get(special, "shockwave"))
	var enemies := get_tree().get_nodes_in_group("enemies")
	match special:
		"shockwave":
			_fx("wave", 360.0, Color("ffd35a"))
			for e in enemies:
				if e.can_be_hit() and e.in_reach(position, facing, 360.0):
					e.take_hit(4, facing, true)
			for c in get_tree().get_nodes_in_group("breakable"):
				if c.in_reach(position, facing, 360.0):
					c.hit(facing, 2)
			game.shake(12.0)
		"dash":
			dash_timer = 0.32
			dash_hits.clear()
			invuln_timer = maxf(invuln_timer, 0.5)
			_fx("trail", 360.0, Color("b8f4ff"))
		"slam", "ground_pound":
			var big := special == "ground_pound"
			var rx := 400.0 if big else 240.0
			var ry := 150.0 if big else 90.0
			_fx("ring", rx, Color("ffb347") if big else Color("e0d8c8"))
			for e in enemies:
				if e.can_be_hit() and absf(e.position.x - position.x) < rx and absf(e.position.y - position.y) < ry:
					e.take_hit(6 if big else 3, signf(e.position.x - position.x + 0.01), true)
			for c in get_tree().get_nodes_in_group("breakable"):
				if absf(c.position.x - position.x) < rx and absf(c.position.y - position.y) < ry:
					c.hit(signf(c.position.x - position.x + 0.01), 3 if big else 1)
			game.shake(24.0 if big else 14.0)
			game.hit_stop(0.08)
		"lightning":
			var targets: Array = []
			for e in enemies:
				if e.can_be_hit() and absf(e.position.x - position.x) < 700.0:
					targets.append(e)
			targets.sort_custom(func(a, b): return absf(a.position.x - position.x) < absf(b.position.x - position.x))
			var from := position + Vector2(0.0, -110.0 * size - height)
			for e in targets.slice(0, 4):
				var fx = SpecialFx.new()
				fx.kind = "bolt"
				fx.color = Color("b8f4ff")
				fx.from = from
				fx.to = e.position + Vector2(0.0, -90.0)
				get_parent().add_child(fx)
				e.take_hit(4, signf(e.position.x - position.x + 0.01), true)
			game.shake(10.0)
		"fang":
			_fx("wave", 220.0, Color("7dff6a"))
			for e in enemies:
				if e.can_be_hit() and e.in_reach(position, facing, 220.0):
					e.take_hit(7, facing, true)
			game.shake(14.0)
			game.hit_stop(0.1)
		"iron_wall":
			shield_timer = 5.0
		"shield_dome":
			shield_timer = 6.0
			_fx("ring", 260.0, Color("5be3ff"))
			for e in enemies:
				if e.can_be_hit() and absf(e.position.x - position.x) < 260.0 and absf(e.position.y - position.y) < 110.0:
					e.take_hit(2, signf(e.position.x - position.x + 0.01), true)
		"fire_burst":
			game.explode(position, false)
			game.explode(position + Vector2(facing * 150.0, 0.0), false)
		"cloak":
			cloak_timer = 5.0
	weapon_changed.emit()


## The sound of each special (fire_burst's explosions make their own noise).
const SPECIAL_SOUND := {"shockwave": "shockwave", "dash": "dash", "slam": "quake", "ground_pound": "quake",
	"lightning": "lightning", "fang": "fang", "iron_wall": "shield", "shield_dome": "shield", "cloak": "cloak", "fire_burst": "fang"}


func _update_dash(delta: float) -> void:
	dash_timer -= delta
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.can_be_hit() and not (e in dash_hits) and Cfg.same_lane(e.position.y, position.y) \
				and absf(e.position.x - position.x) < 60.0 * e.stats.size:
			dash_hits.append(e)
			e.take_hit(3, facing, true)
	for c in get_tree().get_nodes_in_group("breakable"):
		if not (c in dash_hits) and c.in_reach(position, facing, 60.0):
			dash_hits.append(c)
			c.hit(facing, 2)


func _fx(kind: String, reach: float, color: Color) -> void:
	var fx = SpecialFx.new()
	fx.kind = kind
	fx.color = color
	fx.reach = reach
	fx.dir = facing
	fx.position = position
	get_parent().add_child(fx)


# ---------------------------------------------------------------- health and energy

## Fling the mech up into the air (used by the hydrant's water jet).
func launch(speed: float) -> void:
	if dead:
		return
	vert_speed = maxf(vert_speed, speed)
	if height <= floor_h:
		height = floor_h + 1.0


func heal(amount: int) -> void:
	if dead:
		return
	hp = mini(hp + amount, max_hp)
	health_changed.emit(hp, max_hp)


## Energy fills the special-ability meter.
func add_energy(amount: int) -> void:
	energy = mini(energy + amount, MAX_ENERGY)
	energy_changed.emit(energy, MAX_ENERGY)


## Can enemies aim at this mech right now? (Not while cloaked.)
func can_be_targeted() -> bool:
	return not dead and cloak_timer <= 0.0


## Called by enemies and bullets. Returns true if the hit counted.
func take_hit(damage: int, dir: float) -> bool:
	if dead or invuln_timer > 0.0 or shield_timer > 0.0 or cloak_timer > 0.0 or dash_timer > 0.0:
		return false
	hp = maxi(hp - damage, 0)
	hurt_timer = HURT_TIME
	invuln_timer = INVULN_TIME
	knock_speed = dir * 260.0
	facing = -dir
	attacking = false
	queued_attack = false
	combo_timer = 0.0
	Cfg.sparks(get_parent(), position, 100.0 + height, dir, Color("ffd35a"), 5)
	Audio.play("player_hurt")
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		game.shake(8.0)
	if hp == 0 and revives_left > 0:
		# Phoenix Prime rises from the flames once per stage
		revives_left -= 1
		hp = int(max_hp * 0.5)
		invuln_timer = 2.5
		Audio.play("revive")
		if game != null:
			game.explode(position, false)
			game.show_message("REBORN FROM THE FLAMES!")
	health_changed.emit(hp, max_hp)
	if hp == 0:
		dead = true
		vert_speed = 420.0
		knock_speed = dir * 380.0
		died.emit()
	return true


# ---------------------------------------------------------------- moving and props

func _move(step: Vector2) -> void:
	var target := position + step
	target.x = clampf(target.x, arena_min, arena_max)
	target.y = clampf(target.y, Cfg.LANE_TOP, Cfg.LANE_BOTTOM)
	# If we somehow ended up inside a crate (landed on it), let us walk back out.
	if auto_exit or not _blocked_at(target) or _blocked_at(position):
		position = target


func _blocked_at(p: Vector2) -> bool:
	for c in get_tree().get_nodes_in_group("solid"):
		if c.blocks(p, height):
			return true
	return false


## The highest prop top under p that is at or below height h (0 = the street).
## Also remembers which prop that is, in floor_prop.
func _floor_under(p: Vector2, h: float) -> float:
	var best := 0.0
	floor_prop = null
	for c in get_tree().get_nodes_in_group("solid"):
		var top: float = c.top_at(p)
		if top > best and top <= h + 1.0:
			best = top
			floor_prop = c
	return best


## Landing hard on a prop stomps it: 1 damage, 2 from a really big fall.
func _stomp(fall_speed: float) -> void:
	if floor_prop == null or fall_speed < STOMP_SPEED:
		return
	floor_prop.hit(facing, 2 if fall_speed > 900.0 else 1)


func on_ground() -> bool:
	return height <= floor_h + 0.5 and vert_speed <= 0.0


func _push_out_of_crates() -> void:
	var tries := 0
	while _blocked_at(position) and tries < 60:
		position.y = minf(position.y + 6.0, Cfg.LANE_BOTTOM)
		tries += 1


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	# Shadow on whatever is underneath (the street, or the top of a prop): shrinks as the mech rises
	var air_h := height - floor_h
	var shadow_scale := clampf(1.0 - air_h / 450.0, 0.45, 1.0) * size
	draw_colored_polygon(
		Cfg.ellipse_points(Vector2(0.0, -floor_h), 48.0 * shadow_scale, 12.0 * shadow_scale),
		Color(0.0, 0.0, 0.0, 0.35))

	# The sprite faces right; flip the drawing when facing left.
	# When knocked out, the mech tips over backwards.
	var tip := -facing * PI * 0.5 if dead else 0.0
	var lying := 40.0 if dead else 0.0
	draw_set_transform(Vector2(0.0, -height - lying), tip, Vector2(facing, 1.0))

	var anim := "idle"
	var frame := int(Time.get_ticks_msec() * 0.004)           # idle: slow breathing
	if dead or hurt_timer > 0.0:
		anim = "hurt"
		frame = 0
	elif dash_timer > 0.0:
		anim = "jab"
		frame = 1
	elif attacking:
		anim = ["jab", "jab2", "upper"][combo_step]
		var move: Dictionary = COMBO[combo_step]
		frame = mini(int(attack_timer / move.time * 3.0), 2)
	elif not on_ground():
		anim = "jump"
		frame = 0 if vert_speed > 0.0 else 1
	elif stride > 0.3:
		anim = "walk"
		frame = int(walk_phase / TAU * 6.0)
	# Gun out (and carried in the hand): the same move with the arm blaster raised.
	if stance == "gun" and GUN_MOUNTS[gun_mount].arm_pose and anim in ["idle", "walk", "jump"]:
		anim = "shoot_" + anim
	Sprites.draw(self, sheet, anim, frame)
	_draw_held_weapon(anim, frame)

	# Shield bubble for Iron Wall / Shield Dome
	if shield_timer > 0.0:
		draw_set_transform(Vector2(0.0, -height), 0.0, Vector2.ONE)
		var col := Color("ffd35a") if special == "iron_wall" else Color("5be3ff")
		var blink := shield_timer > 1.0 or int(shield_timer * 10.0) % 2 == 0
		if blink:
			var r := 110.0 * size
			draw_circle(Vector2(0.0, -r * 0.8), r, Color(col.r, col.g, col.b, 0.18))
			draw_arc(Vector2(0.0, -r * 0.8), r, 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.8), 4.0)


## Guns are drawn on top of the sprite's arm, so any mech can hold any gun.
func _draw_held_weapon(anim: String, frame: int) -> void:
	var outline := Color(0.08, 0.06, 0.12)
	if gun_shown(anim):
		var id := current_gun()
		var g: Dictionary = Weapons.GUNS[id]
		var col := Color(g.color)
		var mz := muzzle_offset()
		var m := Vector2(mz.x, -mz.y)
		var flash_at := m + Vector2(6.0, 0.0)
		var look: String = g.look
		if not GUN_MOUNTS[gun_mount].arm_pose:
			# shoulder mount: a bracket from the shoulder up to the gun
			var base := Vector2(22.0, -124.0) * size
			draw_rect(Rect2(base.x - 2.0, m.y + 4.0, 20.0, base.y - m.y - 4.0), outline)
			draw_rect(Rect2(base.x, m.y + 6.0, 16.0, base.y - m.y - 8.0), Color("4a505c"))
			if look == "built_in":
				look = "rifle"       # the arm blaster has no separate picture on the arm
		match look:
			"spread":
				draw_rect(Rect2(m + Vector2(-48.0, -14.0), Vector2(40.0, 26.0)), outline)
				draw_rect(Rect2(m + Vector2(-46.0, -12.0), Vector2(36.0, 22.0)), col)
				draw_rect(Rect2(m + Vector2(-46.0, -12.0), Vector2(36.0, 4.0)), col.lightened(0.3))
				for k in 3:
					draw_rect(Rect2(m + Vector2(-10.0, -13.0 + k * 9.0), Vector2(16.0, 6.0)), outline)
			"rocket":
				draw_rect(Rect2(m + Vector2(-90.0, -46.0), Vector2(96.0, 30.0)), outline)
				draw_rect(Rect2(m + Vector2(-88.0, -44.0), Vector2(92.0, 26.0)), col)
				draw_rect(Rect2(m + Vector2(-88.0, -44.0), Vector2(92.0, 6.0)), col.lightened(0.2))
				draw_rect(Rect2(m + Vector2(-2.0, -44.0), Vector2(8.0, 26.0)), Color("2c2f36"))
				flash_at = m + Vector2(6.0, -30.0)
			"rifle":
				draw_rect(Rect2(m + Vector2(-40.0, -10.0), Vector2(72.0, 18.0)), outline)
				draw_rect(Rect2(m + Vector2(-38.0, -8.0), Vector2(68.0, 14.0)), col)
				draw_rect(Rect2(m + Vector2(-38.0, -8.0), Vector2(68.0, 4.0)), col.lightened(0.35))
				draw_rect(Rect2(m + Vector2(-20.0, -16.0), Vector2(20.0, 8.0)), outline)
				flash_at = m + Vector2(34.0, -1.0)
			"twin":
				for k in 2:
					draw_rect(Rect2(m + Vector2(-30.0, -14.0 + k * 14.0), Vector2(52.0, 10.0)), outline)
					draw_rect(Rect2(m + Vector2(-28.0, -12.0 + k * 14.0), Vector2(48.0, 6.0)), col)
				flash_at = m + Vector2(24.0, 0.0)
			"tube":
				draw_rect(Rect2(m + Vector2(-36.0, -14.0), Vector2(60.0, 26.0)), outline)
				draw_rect(Rect2(m + Vector2(-34.0, -12.0), Vector2(56.0, 22.0)), col)
				draw_rect(Rect2(m + Vector2(-34.0, -12.0), Vector2(56.0, 5.0)), col.lightened(0.3))
				draw_rect(Rect2(m + Vector2(16.0, -14.0), Vector2(8.0, 26.0)), Color("2c2f36"))
				flash_at = m + Vector2(28.0, 0.0)
			"tank":
				draw_rect(Rect2(m + Vector2(-58.0, -38.0), Vector2(26.0, 34.0)), outline)
				draw_rect(Rect2(m + Vector2(-56.0, -36.0), Vector2(22.0, 30.0)), col)
				draw_rect(Rect2(m + Vector2(-56.0, -36.0), Vector2(22.0, 6.0)), col.lightened(0.3))
				draw_rect(Rect2(m + Vector2(-34.0, -8.0), Vector2(56.0, 14.0)), outline)
				draw_rect(Rect2(m + Vector2(-32.0, -6.0), Vector2(52.0, 10.0)), Color("6e7682"))
				flash_at = m + Vector2(24.0, -1.0)
			"dish":
				draw_rect(Rect2(m + Vector2(-30.0, -8.0), Vector2(40.0, 14.0)), outline)
				draw_rect(Rect2(m + Vector2(-28.0, -6.0), Vector2(36.0, 10.0)), Color("6e7682"))
				draw_colored_polygon(PackedVector2Array([m + Vector2(8, -6), m + Vector2(26, -22), m + Vector2(30, -22),
					m + Vector2(30, 22), m + Vector2(26, 22), m + Vector2(8, 6)]), col)
				flash_at = m + Vector2(34.0, 0.0)
		if muzzle_flash > 0.0:
			var f := flash_at
			draw_colored_polygon(PackedVector2Array([f + Vector2(0, -14), f + Vector2(34, 0), f + Vector2(0, 14)]), Color(1.0, 0.85, 0.3))
			draw_circle(f, 11.0, Color(1.0, 0.97, 0.8))
	if pipe_hits > 0 and not anim.begins_with("shoot"):
		# where the near fist is in this frame (sprite pixels x2), then the pipe sticks out of it
		var fist := Vector2(68.0, -104.0)
		var tip_dir := Vector2(1.0, -0.15)
		match anim:
			"jab":
				fist = Vector2(70.0 + [5, 22, 10][frame % 3] * 2.0, -104.0)
			"upper":
				var r: int = [3, 26, 14][frame % 3]
				fist = Vector2(66.0 + r * 2.0, -114.0 - r * 1.4)
				tip_dir = Vector2(0.7, -0.7)
			"jab2":
				fist = Vector2(56.0, -110.0)
				tip_dir = Vector2(0.6, -0.8)
			"hurt":
				fist = Vector2(36.0, -130.0)
				tip_dir = Vector2(0.3, -0.95)
		fist *= size
		var a := fist - tip_dir * 10.0
		var b := fist + tip_dir * 64.0
		draw_line(a, b, outline, 14.0)
		draw_line(a, b, Color("9aa3ad"), 10.0)
		draw_line(a + Vector2(0.0, -3.0), b + Vector2(0.0, -3.0), Color("d0d6de"), 3.0)
