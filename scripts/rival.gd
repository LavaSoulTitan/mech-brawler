extends "res://scripts/enemy.gd"
## PVP ARENA (main._start_pvp): an invisible stand-in that lets one mech's attacks reach
## the other. Every punch, shot, special and blast in the game goes for the nodes in group
## "enemies", so each mech gets one of these: it follows its mech around, sits in
## "enemies" (and "rivals"), and passes every hit on to its mech as mech damage
## (Player.pvp_hit). A mech's own attacks leave its own stand-in out (Cfg.foes).
## It never fights, never dies and draws nothing.

## Robot damage (a punch does 1-3 to a robot with 4-10 health) turned into mech damage
## (a mech has 80-320 health). A shot counts for less than a punch: guns fire fast and
## don't need you to get close. Not playtested: these are guesses.
const MELEE_MULT := 4
const SHOT_MULT := 2
const FREEZE_MAX := 0.8   # a freezing hit stuns a mech for at most this long (it can't move)

var mech = null   # the Player this stands in for
var game = null   # main.gd (its pvp_fighting says when hits count)


func _ready() -> void:
	kind = "rival"
	stats = {"size": mech.size, "hp": 1, "knock": 0.0, "hurt_time": 0.3, "windup": 1.0, "damage": 0, "range": 0.0, "speed": 0.0}
	max_hp = 1
	hp = 1
	entered = true
	visible = false
	add_to_group("enemies")
	add_to_group("rivals")
	game = get_tree().get_first_node_in_group("game")
	_follow()


func _follow() -> void:
	position = mech.position
	height = mech.height
	facing = mech.facing


func _physics_process(delta: float) -> void:
	if not is_instance_valid(mech):
		queue_free()
		return
	_follow()
	if frozen > 0.0:   # (anything that froze it: a stun on the mech instead)
		mech.hurt_timer = maxf(mech.hurt_timer, minf(frozen, FREEZE_MAX))
		frozen = 0.0
	if mech.dead:
		burn_timer = 0.0
	_burn(delta)   # fire keeps burning the mech for a while (take_shot below)


func _process(_delta: float) -> void:
	pass


func _draw() -> void:
	pass


func can_be_hit() -> bool:
	return is_instance_valid(mech) and mech.pvp_hittable() and game != null and game.pvp_fighting


## Mechs are not small robots: no extra-easy hit box (Sparrow-X would get one otherwise).
func hit_grace() -> float:
	return 1.0


func take_hit(damage: int, dir: float, knockdown: bool) -> void:
	if can_be_hit():
		mech.pvp_hit(damage * MELEE_MULT, dir, knockdown, false)


func take_shot(damage: int, dir: float, _push: float = 1.0) -> void:
	if can_be_hit():
		Audio.play("ping", 0.8)
		mech.pvp_hit(damage * SHOT_MULT, dir, false, true)


func freeze(seconds: float) -> void:
	if can_be_hit():
		Audio.play("frost", 0.7, -2.0)
		mech.hurt_timer = maxf(mech.hurt_timer, minf(seconds, FREEZE_MAX))


func chill(_seconds: float) -> void:
	pass
