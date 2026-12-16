extends SceneTree
## Checks how far every kind of shot reaches and the close-range damage (player_shot.gd KINDS
## "edge" / "fade" / "close", main.shot_edges), on a throwaway profile (never the real saves):
##  - in a stage an "edge" shot flies to the edge of the screen; a rocket blows up there
##  - the others fizzle at the reach agreed with the parent on 2026-12-16
##  - the shotgun, flamethrower, frost sprayer and inferno cannon do more damage up close
##  - in the PvP arena an "edge" shot crosses the whole deck
##   godot --headless --path . --fixed-fps 60 --quit-after 2400 -s tools/test_weapon_range.gd
##   godot --headless --path . --fixed-fps 60 --quit-after 2400 -s tools/test_weapon_range.gd -- pvp

const LIFT := 420.0   # above the props, so nothing is in the way

## The reach each kind should have (game units from the muzzle), give or take TOLERANCE.
const REACH := {
	"spread": 900.0, "sonic": 800.0, "shell": 520.0, "acid": 450.0, "flame": 300.0, "frost": 300.0,
	"inferno": 400.0, "frostbreath": 400.0, "lava": 1000.0, "voidstream": 1000.0, "dreadfire": 700.0,
}
const TOLERANCE := 40.0   # (the test sees a shot one frame before it stops, so fast ones read a little short)
## [kind, distance to the robot, damage it should take]
const CLOSE := [
	["shell", 100.0, 3], ["shell", 250.0, 2], ["shell", 450.0, 1],
	["flame", 90.0, 2], ["flame", 250.0, 1],
	["frost", 90.0, 2], ["frost", 250.0, 1],
	["inferno", 120.0, 3], ["inferno", 330.0, 2],
	["bolt", 90.0, 1], ["bolt", 600.0, 1],
]

var frames := 0
var t := 0
var game
var p
var pvp := false
var problems: Array = []
var Shot
var kinds: Array = []
var at := 0            # which kind is being measured
var shot = null
var start_x := 0.0
var last_x := 0.0
var step := 0          # which CLOSE row
var dummy
var wait := 0


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		pvp = "pvp" in OS.get_cmdline_user_args()
		var profile = root.get_node("Profile")
		profile.testing = true
		profile.data = profile.defaults()
		profile.current_stage = 0
		profile.pvp = pvp
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		Shot = load("res://scripts/player_shot.gd")
		for kind in Shot.KINDS:
			if not Shot.KINDS[kind].get("lob", false):
				kinds.append(kind)
		return false
	if game == null:
		return false
	t += 1
	p = game.players[0]
	p.invuln_timer = 1.0
	if t < 40:
		return false
	if t == 40:
		_clear()
		for c in get_nodes_in_group("breakable"):
			c.remove_from_group("breakable")   # nothing in the way
		if pvp:
			p.position = Vector2(200.0, 900.0)
	if at < kinds.size():
		_measure()
	elif step < CLOSE.size():
		_close()
	else:
		print("PROBLEMS: ", problems if not problems.is_empty() else "none")
		quit(1 if not problems.is_empty() else 0)
	return false


## Fire one shot of each kind in turn and see where it stops.
func _measure() -> void:
	if shot == null:
		_clear()
		start_x = p.position.x + 40.0
		game.fire_player_shot(Vector2(start_x, p.position.y), 1.0, kinds[at], LIFT, 0.0)
		for s in game.shots:
			if s.active and s.kind == kinds[at]:
				shot = s
		last_x = start_x
		return
	if shot.active:
		last_x = shot.position.x
		return
	var kind: String = kinds[at]
	var k: Dictionary = Shot.KINDS[kind]
	var flew := last_x - start_x
	var edge: float = game.shot_edges().y
	var note := ""
	if k.get("edge", false) or k.get("screen", false):
		note = "edge at %d" % (edge - start_x)
		if last_x < edge - 80.0:
			problems.append("%s stopped at %d, short of the edge (%d)" % [kind, flew, edge - start_x])
	elif REACH.has(kind):
		note = "wanted %d" % REACH[kind]
		if absf(flew - REACH[kind]) > TOLERANCE:
			problems.append("%s reached %d, not %d" % [kind, flew, REACH[kind]])
	print("%-12s flew %5d  %s" % [kind, flew, note])
	shot = null
	at += 1


## A robot at a set distance: how much damage does one shot do?
func _close() -> void:
	var row: Array = CLOSE[step]
	if wait == 0:
		_clear()
		dummy = load("res://scripts/enemy.gd").new()
		dummy.kind = "grunt"
		game.world.add_child(dummy)
		dummy.position = p.position + Vector2(40.0 + row[1], 0.0)
		dummy.set_physics_process(false)
		dummy.hp = 50
		game.fire_player_shot(p.position + Vector2(40.0, 0.0), 1.0, row[0], 80.0, 0.0)
	wait += 1
	if wait < 70:
		return
	var took: int = 50 - dummy.hp
	print("%-8s at %4d: damage %d (wanted %d)" % [row[0], row[1], took, row[2]])
	if took != row[2]:
		problems.append("%s at %d did %d damage, not %d" % [row[0], row[1], took, row[2]])
	wait = 0
	step += 1


func _clear() -> void:
	for e in get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.remove_from_group("enemies")
			e.queue_free()
