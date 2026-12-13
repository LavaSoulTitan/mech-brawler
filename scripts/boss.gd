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
##   summon   - calls in two robots (only when hurt; the stage picks which kind)
##   rain     - lobs bombs high into the air; red rings show where they land (walk out!)
##   burrow   - dives into the ground, a mound chases you, then it bursts up under
##              you (keep moving; a shaking mound is about to erupt)

signal died(enemy)

const Cfg = preload("res://scripts/config.gd")
const Sprites = preload("res://scripts/sprites.gd")
const SpecialFx = preload("res://scripts/special_fx.gd")
const Shell = preload("res://scripts/shell.gd")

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
	# ---- beyond the city (stages 7-12)
	"mower": {"name": "LAWN TYRANT", "sheet": "boss_mower", "hp": 160, "speed": 135.0, "damage": 20,
		"attacks": ["charge", "punch", "rain", "charge", "summon", "punch"]},
	"harvester": {"name": "THRESHER", "sheet": "boss_harvester", "hp": 170, "speed": 120.0, "damage": 21,
		"attacks": ["charge", "slam", "rain", "punch", "summon", "charge"]},
	"stinger": {"name": "SAND STINGER", "sheet": "boss_stinger", "hp": 180, "speed": 145.0, "damage": 21,
		"attacks": ["burrow", "missiles", "punch", "burrow", "summon", "rain"]},
	"warden": {"name": "DUNE WARDEN", "sheet": "boss_warden", "hp": 195, "speed": 130.0, "damage": 22,
		"attacks": ["rain", "burrow", "charge", "missiles", "slam", "summon"]},
	"ape": {"name": "IRON APE", "sheet": "boss_ape", "hp": 210, "speed": 150.0, "damage": 22,
		"attacks": ["slam", "charge", "punch", "rain", "slam", "summon"]},
	"idol": {"name": "THE STONE IDOL", "sheet": "boss_idol", "hp": 240, "speed": 135.0, "damage": 23,
		"attacks": ["rain", "burrow", "charge", "missiles", "slam", "summon", "rain", "punch"]},
	# ---- the secret stage: a golden Overlord that knows every attack
	"scrapking": {"name": "THE SCRAP KING", "sheet": "boss_overlord", "tint": Color(1.25, 1.05, 0.55), "hp": 280,
		"speed": 150.0, "damage": 24,
		"attacks": ["charge", "missiles", "rain", "slam", "burrow", "summon", "punch", "missiles", "slam"]},
	# ---- FROSTBITE HARBOUR (the Rift War): rift-frozen robots, iced over ("tint"), and
	# the first kaiju (kaiju.gd). The mini-bosses use these too, with less health.
	"frosthound": {"name": "FROST HOUND", "sheet": "boss_volt", "tint": Color(0.75, 0.95, 1.4), "hp": 200,
		"speed": 150.0, "damage": 22, "attacks": ["charge", "missiles", "punch", "charge", "summon"]},
	"icebreaker": {"name": "ICEBREAKER", "sheet": "boss_crusher", "tint": Color(0.8, 0.95, 1.35), "hp": 260,
		"speed": 115.0, "damage": 23, "attacks": ["slam", "charge", "rain", "punch", "summon", "slam"]},
	"frostwarden": {"name": "FROST WARDEN", "sheet": "boss_warden", "tint": Color(0.75, 0.9, 1.4), "hp": 230,
		"speed": 135.0, "damage": 23, "attacks": ["rain", "charge", "missiles", "punch", "summon"]},
	"glacierape": {"name": "GLACIER APE", "sheet": "boss_ape", "tint": Color(0.8, 0.95, 1.4), "hp": 280,
		"speed": 150.0, "damage": 24, "attacks": ["slam", "charge", "punch", "rain", "summon", "slam"]},
	"glacimaw": {"name": "GLACIMAW", "kaiju": true, "hp": 340, "speed": 95.0, "damage": 25,
		"attacks": ["breath", "claw", "stomp", "tail", "summon", "breath", "claw"]},
	# ---- EMBER ISLES: rift-heated robots glowing like hot metal, and the second kaiju,
	# SCORCHBACK (kaiju.gd LOOKS), with a lava eruption on top of Glacimaw's attacks.
	"cinderhound": {"name": "CINDER HOUND", "sheet": "boss_volt", "tint": Color(1.45, 0.8, 0.55), "hp": 220,
		"speed": 155.0, "damage": 23, "attacks": ["charge", "missiles", "punch", "charge", "summon"]},
	"slagcrusher": {"name": "SLAG CRUSHER", "sheet": "boss_crusher", "tint": Color(1.4, 0.75, 0.5), "hp": 280,
		"speed": 115.0, "damage": 24, "attacks": ["slam", "rain", "charge", "punch", "summon", "slam"]},
	"magmawarden": {"name": "MAGMA WARDEN", "sheet": "boss_warden", "tint": Color(1.45, 0.7, 0.5), "hp": 250,
		"speed": 135.0, "damage": 24, "attacks": ["rain", "burrow", "charge", "missiles", "summon"]},
	"emberape": {"name": "EMBER APE", "sheet": "boss_ape", "tint": Color(1.4, 0.8, 0.55), "hp": 300,
		"speed": 150.0, "damage": 25, "attacks": ["slam", "charge", "rain", "punch", "summon", "burrow"]},
	"scorchback": {"name": "SCORCHBACK", "kaiju": true, "hp": 380, "speed": 90.0, "damage": 26,
		"attacks": ["breath", "erupt", "claw", "stomp", "tail", "summon", "breath", "claw", "erupt"]},
	# ---- STORMREACH SKYPORT: storm-charged robots crackling yellow, and the third kaiju,
	# STORMWING (kaiju.gd LOOKS "stormwing"): storm wings, lightning breath and strikes.
	"galehound": {"name": "GALE HOUND", "sheet": "boss_volt", "tint": Color(1.3, 1.25, 0.7), "hp": 240,
		"speed": 160.0, "damage": 24, "attacks": ["charge", "missiles", "charge", "punch", "summon"]},
	"thundercrusher": {"name": "THUNDER CRUSHER", "sheet": "boss_crusher", "tint": Color(1.25, 1.2, 0.75), "hp": 300,
		"speed": 120.0, "damage": 25, "attacks": ["slam", "rain", "charge", "missiles", "summon", "slam"]},
	"skywarden": {"name": "SKY WARDEN", "sheet": "boss_warden", "tint": Color(1.2, 1.2, 0.8), "hp": 270,
		"speed": 140.0, "damage": 25, "attacks": ["missiles", "rain", "charge", "missiles", "summon"]},
	"stormape": {"name": "STORM APE", "sheet": "boss_ape", "tint": Color(1.25, 1.2, 0.75), "hp": 320,
		"speed": 155.0, "damage": 26, "attacks": ["slam", "charge", "rain", "punch", "summon", "slam"]},
	"stormwing": {"name": "STORMWING", "kaiju": true, "hp": 420, "speed": 100.0, "damage": 27,
		"attacks": ["breath", "erupt", "claw", "tail", "stomp", "summon", "erupt", "breath", "claw"]},
	# ---- THE ABYSSAL TRENCH (Act 3): deep-sea robots glowing sea-green, and the fourth kaiju,
	# TIDEFANG (kaiju.gd LOOKS "tidefang"): a glowing lure, sonic breath, falling rocks.
	"trenchhound": {"name": "TRENCH HOUND", "sheet": "boss_volt", "tint": Color(0.6, 1.2, 1.1), "hp": 260,
		"speed": 160.0, "damage": 25, "attacks": ["charge", "missiles", "burrow", "charge", "summon"]},
	"pressurecrusher": {"name": "PRESSURE CRUSHER", "sheet": "boss_crusher", "tint": Color(0.65, 1.1, 1.15), "hp": 330,
		"speed": 120.0, "damage": 26, "attacks": ["slam", "rain", "charge", "burrow", "summon", "slam"]},
	"abysswarden": {"name": "ABYSS WARDEN", "sheet": "boss_warden", "tint": Color(0.6, 1.15, 1.15), "hp": 300,
		"speed": 140.0, "damage": 26, "attacks": ["rain", "burrow", "missiles", "charge", "summon"]},
	"reefape": {"name": "REEF APE", "sheet": "boss_ape", "tint": Color(0.65, 1.15, 1.1), "hp": 350,
		"speed": 155.0, "damage": 27, "attacks": ["slam", "charge", "burrow", "punch", "summon", "rain"]},
	"tidefang": {"name": "TIDEFANG", "kaiju": true, "hp": 460, "speed": 100.0, "damage": 28,
		"attacks": ["breath", "claw", "erupt", "tail", "stomp", "summon", "breath", "erupt", "claw"]},
	# ---- THE HOLLOW DEEP (the finale): robots taken over by the rift, glowing purple, and
	# the final boss, THE RIFT MOTHER (kaiju.gd LOOKS "riftmother").
	"voidhound": {"name": "VOID HOUND", "sheet": "boss_volt", "tint": Color(1.1, 0.7, 1.3), "hp": 290,
		"speed": 165.0, "damage": 27, "attacks": ["charge", "missiles", "burrow", "rain", "charge", "summon"]},
	"hivecrusher": {"name": "HIVE CRUSHER", "sheet": "boss_crusher", "tint": Color(1.15, 0.75, 1.25), "hp": 360,
		"speed": 125.0, "damage": 28, "attacks": ["slam", "rain", "charge", "burrow", "summon", "slam", "missiles"]},
	"voidwarden": {"name": "VOID WARDEN", "sheet": "boss_warden", "tint": Color(1.1, 0.75, 1.3), "hp": 330,
		"speed": 145.0, "damage": 28, "attacks": ["rain", "burrow", "missiles", "charge", "summon", "slam"]},
	"hollowape": {"name": "HOLLOW APE", "sheet": "boss_ape", "tint": Color(1.15, 0.7, 1.25), "hp": 380,
		"speed": 160.0, "damage": 29, "attacks": ["slam", "charge", "burrow", "punch", "summon", "rain", "charge"]},
	"riftmother": {"name": "THE RIFT MOTHER", "kaiju": true, "hp": 600, "speed": 95.0, "damage": 30,
		"attacks": ["breath", "erupt", "claw", "summon", "tail", "stomp", "erupt", "breath", "summon", "claw"]},
	# ---- DREADFERNO'S EVOLUTION QUEST: PYRAXIS, the guardian of the Riftborn Evolution Chamber
	# (kaiju.gd LOOKS "pyraxis"): a burning kaiju crowned with rift crystals, every fire attack there is.
	"pyraxis": {"name": "PYRAXIS", "kaiju": true, "hp": 520, "speed": 100.0, "damage": 29,
		"attacks": ["breath", "erupt", "claw", "tail", "stomp", "summon", "breath", "erupt", "claw", "stomp"]},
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
var angry_at := 0.5          # gets angry below this share of its health (0.75 on hard mode)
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
var burn_timer := 0.0
var burn_tick := 0.0
var burn_void := false      # the fire is purple rift fire (Void Warper flare)
var walk_phase := 0.0
var moving := false
var charge_dir := 1.0
var charge_hit := false
var slam_target := 0.0
var volleys := 0
var death_booms := 0
var burrowed := false          # underground (burrow attack): can't be hit, only a mound shows
var mound_shake := false

var arena_min := 40.0
var arena_max := Cfg.stage_width - 40.0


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
	_burn(delta)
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
		"rain":
			var edge := arena_max - 90.0 if position.x > (arena_min + arena_max) * 0.5 else arena_min + 90.0
			if _walk_to(Vector2(edge, position.y), delta) or state_time > 1.5:
				facing = signf(target.position.x - position.x)
				_set_state(State.WINDUP)
		_:
			_set_state(State.WINDUP)


func _windup(_delta: float, target) -> void:
	var wait: float = {"punch": 0.55, "charge": 0.8, "missiles": 0.6, "slam": 0.5, "summon": 0.6,
		"rain": 0.7, "burrow": 0.5}[attack]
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
			"rain":
				_fire_rain()
		charge_hit = false
		mound_shake = false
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
		"rain":
			if state_time >= 0.8:
				_set_state(State.RECOVER)
		"burrow":
			_burrow(delta, target)
		_:
			_set_state(State.RECOVER)


## Rain: bombs lobbed high, one onto every mech and more scattered around the arena.
## Each lands on a red target ring, so there is time to walk out of the way.
func _fire_rain() -> void:
	var spots: Array = []
	for p in get_tree().get_nodes_in_group("players"):
		if p.can_be_targeted():
			spots.append(p.position)
	for i in (5 if angry else 3):
		spots.append(Vector2(randf_range(arena_min + 40.0, arena_max - 40.0), randf_range(Cfg.LANE_TOP + 10.0, Cfg.LANE_BOTTOM - 10.0)))
	var i := 0
	for spot in spots:
		var s = Shell.new()
		s.position = spot
		s.fall_time = 1.1 + i * 0.12
		s.player_damage = _dmg() - 6
		s.enemy_damage = 0
		s.radius = 85.0
		get_parent().add_child(s)
		i += 1
	Audio.play("grenade_fire", 0.6)
	var game = _game()
	if game != null:
		game.shake(5.0)


## Burrow: sink (0.4 s), chase the mech as a mound underground (up to 1.8 s), shake
## as a warning (0.6 s), then burst up and throw anything on top of it.
func _burrow(delta: float, target) -> void:
	if not burrowed and state_time < 0.4:
		return
	if not burrowed:
		burrowed = true
		Audio.play("quake", 1.4)
		Cfg.sparks(get_parent(), position, 10.0, 1.0, Color("c8a060"), 8)
		Cfg.sparks(get_parent(), position, 10.0, -1.0, Color("c8a060"), 8)
		state_time = 0.0
		return
	if not mound_shake:
		moving = true
		if target != null:
			var goal: Vector2 = target.position
			position.x = move_toward(position.x, clampf(goal.x, arena_min, arena_max), 300.0 * (1.2 if angry else 1.0) * delta)
			position.y = move_toward(position.y, clampf(goal.y, Cfg.LANE_TOP, Cfg.LANE_BOTTOM), 220.0 * delta)
		if Engine.get_physics_frames() % 8 == 0:
			Cfg.sparks(get_parent(), position, 4.0, randf_range(-1.0, 1.0), Color("a8804a"), 2)
		if state_time >= 1.8 or (target != null and position.distance_to(target.position) < 16.0):
			mound_shake = true
			state_time = 0.0
		return
	if state_time < (0.45 if angry else 0.6):
		return
	# erupt!
	burrowed = false
	mound_shake = false
	height = 1.0
	vert_speed = 900.0
	Audio.play("quake")
	var game = _game()
	if game != null:
		game.shake(16.0)
	for p in get_tree().get_nodes_in_group("players"):
		if absf(p.position.x - position.x) < 110.0 and absf(p.position.y - position.y) < 50.0 and p.height < 60.0:
			if p.take_hit(_dmg(), signf(p.position.x - position.x + 0.01)):
				p.launch(700.0)
	for c in get_tree().get_nodes_in_group("breakable"):
		if absf(c.position.x - position.x) < 120.0 and absf(c.position.y - position.y) < 60.0:
			c.hit(signf(c.position.x - position.x + 0.01), 2)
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
	return state != State.DEAD and state != State.INTRO and not burrowed


## Bosses are big: hit exactly as drawn (enemy.hit_grace).
func hit_grace() -> float:
	return 1.0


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
	_hit_sound()


## Metal bosses ping when shot (kaiju.gd squishes).
func _hit_sound() -> void:
	Audio.play("ping", 0.8)


func chill(seconds: float) -> void:
	chill_timer = maxf(chill_timer, seconds * 0.5)


## Too big to freeze solid (Glacier Fang, Blizzard): it is chilled, and frostbite does
## Cfg.FREEZE_BOSS_BONUS extra damage, at most once every Cfg.FREEZE_COOL seconds.
var frostbite_at := -100.0

func freeze(seconds: float) -> void:
	chill(seconds * 2.0)
	var now := Time.get_ticks_msec() * 0.001
	if now - frostbite_at < Cfg.FREEZE_COOL or not can_be_hit():
		return
	frostbite_at = now
	Cfg.sparks(get_parent(), position, 140.0, 1.0, Color("cfe8ff"), 4)
	Cfg.sparks(get_parent(), position, 200.0, -1.0, Color("ffffff"), 3)
	Audio.play("glass", 0.8, -4.0)
	take_shot(Cfg.FREEZE_BOSS_BONUS, 0.0, 0.0)


## Set on fire (Inferno Beam lava): loses 1 health every BURN_TICK seconds.
func burn(seconds: float) -> void:
	burn_timer = maxf(burn_timer, seconds)


func _burn(delta: float) -> void:
	if burn_timer <= 0.0:
		burn_void = false
		return
	burn_timer -= delta
	burn_tick -= delta
	if Engine.get_physics_frames() % 4 == 0:
		Cfg.sparks(get_parent(), position + Vector2(randf_range(-50.0, 50.0), 0.0), randf_range(40.0, 220.0), 0.0,
			Color(randf_range(0.6, 1.0), 0.25, 1.0) if burn_void else Color(1.0, randf_range(0.3, 0.7), 0.1), 1)
	if burn_tick <= 0.0 and can_be_hit():
		burn_tick = Cfg.BURN_TICK
		_hurt(1, 0.0)


func _hurt(damage: int, dir: float) -> void:
	if state == State.DEAD:
		return
	hp -= damage
	flash = 0.08
	Cfg.sparks(get_parent(), position, 160.0 + height, dir, Color("fff2a8"), 3)
	if not angry and hp <= max_hp * angry_at:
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
	if burrowed:
		# just a mound of earth moving under the ground (shaking = about to burst up)
		var jig := randf_range(-4.0, 4.0) if mound_shake else 0.0
		var dirt := Color("8a6a3a")
		draw_colored_polygon(Cfg.ellipse_points(Vector2(jig, 0.0), 80.0, 20.0, 20), Color(0.0, 0.0, 0.0, 0.3))
		draw_colored_polygon(Cfg.ellipse_points(Vector2(jig, -10.0), 64.0, 22.0, 20), dirt)
		draw_colored_polygon(Cfg.ellipse_points(Vector2(jig - 12.0, -18.0), 30.0, 10.0, 14), dirt.lightened(0.2))
		for i in 5:
			draw_rect(Rect2(jig - 40.0 + i * 18.0, -14.0 - (i % 2) * 8.0, 6.0, 5.0), dirt.darkened(0.3))
		if mound_shake:
			var ring := Cfg.ellipse_points(Vector2.ZERO, 110.0, 30.0, 24)
			ring.append(ring[0])
			draw_polyline(ring, Color(1.0, 0.3, 0.2, 0.5 + 0.4 * float(int(state_time * 12.0) % 2)), 3.0)
		return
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
				"slam", "burrow":
					anim = "slam"
					frame = 0
				"missiles", "rain":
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
				"slam", "burrow":
					anim = "slam"
					frame = 1
				"missiles", "rain":
					anim = "fire"
					frame = 1 if state_time < 0.15 else 0
				_:
					anim = "strike"
					frame = 0 if state_time < 0.15 else 1
		_:
			if moving:
				anim = "walk"
				frame = int(walk_phase / TAU * Sprites.Defs.frame_count(def.sheet, "walk"))
	var tint := Color(5.0, 5.0, 5.0) if flash > 0.0 else Color.WHITE
	if chill_timer > 0.0 and flash <= 0.0:
		tint = Color(0.6, 0.85, 1.4)
	if burn_timer > 0.0 and flash <= 0.0:
		tint = Color(1.3, 0.7, 1.6) if burn_void else Color(1.5, 0.85, 0.55)   # glowing hot
	if state == State.WINDUP and int(state_time * 12.0) % 2 == 1:
		tint = Color(1.6, 0.7, 0.7)
	elif angry and flash <= 0.0 and int(Time.get_ticks_msec() * 0.004) % 4 == 0:
		tint = Color(1.25, 0.9, 0.9)
	if def.has("tint") and flash <= 0.0:
		tint *= def.tint
	if Sprites.Defs.SHEETS[def.sheet].get("pixellab", false):
		var pose := _pose(anim, frame)
		draw_set_transform(Vector2(shake_x + pose.x * facing, -height), tip + pose.y * facing, Vector2(facing, pose.z))
	Sprites.draw(self, def.sheet, anim, frame, tint)


## A PixelLab boss only has a few real attack frames, so the attack poses are tilted in code around the feet:
## returns (x shift, lean in radians (forward is positive), height stretch).
func _pose(anim: String, frame: int) -> Vector3:
	var t := Time.get_ticks_msec() * 0.001
	match anim:
		"windup":
			if state == State.WINDUP and attack in ["slam", "burrow"]:
				return Vector3(-6.0, -0.14, 1.07)        # rears up
			return Vector3(-12.0, -0.12, 1.02)           # pulls the fist back
		"strike":
			return Vector3(18.0, 0.16, 1.0) if frame == 0 else Vector3(8.0, 0.08, 1.0)
		"hurt":
			return Vector3(-12.0, -0.18, 0.98)
		"fire":
			return Vector3(-6.0 if frame == 1 else 0.0, -0.06, 1.0)
		"charge":
			return Vector3(14.0, 0.22 + 0.03 * sin(t * 30.0), 0.97)
		"slam":
			if state == State.WINDUP:
				return Vector3(-6.0, -0.14, 1.07)
			return Vector3(14.0, 0.26, 0.86)             # crashes down
	return Vector3(0.0, 0.0, 1.0)
