extends SceneTree
## Checks the aim assist and the bigger hit boxes of small and flying enemies
## (player_shot.gd ASSIST_*, enemy.hit_grace) on a throwaway profile (never the real saves):
##  - a mech's level shot bends up and hits a flyer ahead; a plain shot still passes under
##  - a mech's shot slides across to a crawler a little outside its lane; a plain one misses
##    (a crawler's own hit box is already 1.6x wider across the lanes than a robot's)
##  - a crawler two lanes away is NOT hit (the lane rule still matters)
##  - a robot behind the mech is never picked
##  - fists reach a crawler a little outside the lane, but not a robot of normal size
##   godot --headless --path . --fixed-fps 60 --quit-after 1500 -s tools/test_aim_assist.gd

var frames := 0
var t := 0
var game
var p
var problems: Array = []
var dummy
var hp_before := 0


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		var profile = root.get_node("Profile")
		profile.testing = true
		profile.data = profile.defaults()
		profile.current_stage = 11
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if game == null:
		return false
	t += 1
	p = game.players[0]
	p.invuln_timer = 1.0
	p.hp = maxi(p.hp, 40)
	match t:
		30:
			game._lock_arena(0.0)
		60:
			_place("skitterwing", Vector2(300.0, 0.0), 230.0)
			game.fire_player_shot(p.position + Vector2(40.0, 0.0), 1.0, "bolt", 106.0, 0.0)   # plain
		100:
			_check(false, "a plain level shot hit a flyer high above")
			game.fire_player_shot(p.position + Vector2(40.0, 0.0), 1.0, "bolt", 106.0, 0.0, p)
		140:
			_check(true, "aim assist: a level shot from the mech missed a flyer ahead")
			_place("crawler", Vector2(260.0, 70.0), 0.0)   # outside even its bigger hit box
			game.fire_player_shot(p.position + Vector2(40.0, 0.0), 1.0, "bolt", 106.0, 0.0)
		180:
			_check(false, "a plain shot hit a crawler two thirds of a lane away")
			game.fire_player_shot(p.position + Vector2(40.0, 0.0), 1.0, "bolt", 106.0, 0.0, p)
		220:
			_check(true, "aim assist: missed a crawler a little outside the lane")
			_place("crawler", Vector2(260.0, 150.0), 0.0)   # far across the street
			game.fire_player_shot(p.position + Vector2(40.0, 0.0), 1.0, "bolt", 106.0, 0.0, p)
		260:
			_check(false, "a shot hit a crawler far outside its lane (lane rule broken)")
			_place("crawler", Vector2(-260.0, 0.0), 0.0)   # behind the mech
			game.fire_player_shot(p.position + Vector2(40.0, 0.0), 1.0, "bolt", 106.0, 0.0, p)
		300:
			_check(false, "a shot turned round to hit a crawler behind the mech")
			_place("crawler", Vector2(60.0, 46.0), 0.0)
			var crawler_reach: bool = dummy.in_reach(p.position, 1.0, 90.0)
			_place("grunt", Vector2(60.0, 46.0), 0.0)
			var grunt_reach: bool = dummy.in_reach(p.position, 1.0, 90.0)
			print("fists, 46 across: crawler %s, grunt %s" % [crawler_reach, grunt_reach])
			if not crawler_reach:
				problems.append("fists missed a crawler just outside the lane")
			if grunt_reach:
				problems.append("fists reached a normal robot outside the lane")
			_clear()
			print("PROBLEMS: ", problems if not problems.is_empty() else "none")
			quit(1 if not problems.is_empty() else 0)
	return false


## Put one enemy, held still, at an offset from the mech (x along, y across the lanes).
func _place(kind: String, offset: Vector2, height: float) -> void:
	_clear()
	var riftborn := kind in ["skitterwing", "spitbloat", "crawler"]
	dummy = load("res://scripts/riftborn.gd" if riftborn else "res://scripts/enemy.gd").new()
	dummy.kind = kind
	game.world.add_child(dummy)
	dummy.position = p.position + offset
	if riftborn:
		dummy.entered = true
		dummy.height = height
	dummy.set_physics_process(false)
	dummy.hp = 50
	hp_before = dummy.hp


func _check(should_hit: bool, problem: String) -> void:
	var hit: bool = dummy.hp < hp_before
	print("%s %s: %s" % [dummy.kind, "hit" if hit else "missed", "ok" if hit == should_hit else "WRONG"])
	if hit != should_hit:
		problems.append(problem)
	hp_before = dummy.hp


func _clear() -> void:
	for e in get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.remove_from_group("enemies")
			e.queue_free()
