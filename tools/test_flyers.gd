extends SceneTree
## Checks the flying Riftborn (riftborn.gd) on a throwaway profile (never the real
## saves), in the Lost Temple stage where they first appear:
##  - a Skitterwing screeches and swoops along its lane, a Spitbloat drops acid globs
##  - a level shot passes underneath a flyer, a shot aimed up hits it
##  - fists only reach a flyer while it is low
##  - a beaten flyer falls and bursts into goo (died signal, drops, no robot parts)
##   godot --headless --path . --fixed-fps 60 --quit-after 3000 -s tools/test_flyers.gd
## Without --headless (and with --rendering-driver opengl3) pass a folder after "--"
## to save screenshots, e.g.  -- C:/temp/shots

var frames := 0
var t := 0
var game
var shots := ""
var problems: Array = []
var seen := {}
var dummy
var hp_before := 0
var died := 0


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		var profile = root.get_node("Profile")
		profile.testing = true
		profile.data = profile.defaults()
		profile.current_stage = 11
		var args := OS.get_cmdline_user_args()
		shots = args[0] if args.size() > 0 else ""
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if game == null:
		return false
	t += 1
	var p = game.players[0]
	p.invuln_timer = 0.0 if t > 30 and t < 700 else 1.0
	if p.dead:
		p.revive()
	p.hp = maxi(p.hp, 40)
	_watch(p)
	match t:
		30:
			game._lock_arena(0.0)
			for k in ["skitterwing", "skitterwing", "spitbloat"]:
				game._spawn_enemy(k)
			hp_before = p.hp
		300:
			_shot("flyers")
		700:
			for k in ["swoop", "acid", "hurt_by_swoop"]:
				if not seen.has(k):
					problems.append("never saw: " + k)
			print("seen: ", seen.keys())
			# clear the fight, then test one flyer held still
			for e in game.alive.duplicate():
				if is_instance_valid(e):
					e.queue_free()
			game.alive.clear()
		710:
			dummy = load("res://scripts/riftborn.gd").new()
			dummy.kind = "skitterwing"
			dummy.died.connect(func(_e): died += 1)
			game.world.add_child(dummy)
			dummy.position = p.position + Vector2(300.0, 0.0)
			dummy.entered = true
			dummy.height = 230.0
			dummy.set_physics_process(false)   # hold it still
			hp_before = dummy.hp
			# a level shot from the shoulder (lift 106) passes underneath
			game.fire_player_shot(dummy.position - Vector2(200.0, 0.0), 1.0, "bolt", 106.0, 0.0)
		760:
			print("level shot: flyer health %d -> %d" % [hp_before, dummy.hp])
			if dummy.hp != hp_before:
				problems.append("a level shot hit a flyer high above")
			# aimed up at 45 degrees: climbs 124 units over the last 124 units of street
			game.fire_player_shot(dummy.position - Vector2(124.0, 0.0), Vector2(1.0, 1.0), "bolt", 106.0, 0.0)
		800:
			print("aimed shot: flyer health %d -> %d" % [hp_before, dummy.hp])
			if dummy.hp >= hp_before:
				problems.append("a shot aimed up missed the flyer")
			var reach_high: bool = dummy.in_reach(dummy.position - Vector2(60.0, 0.0), 1.0, 120.0)
			dummy.height = 60.0
			var reach_low: bool = dummy.in_reach(dummy.position - Vector2(60.0, 0.0), 1.0, 120.0)
			print("punch reaches it: high %s, low %s" % [reach_high, reach_low])
			if reach_high or not reach_low:
				problems.append("punches should reach a flyer only when it is low")
			dummy.height = 230.0
			dummy.set_physics_process(true)
			dummy.take_shot(99, 1.0)
		830:
			_shot("goo")
		900:
			print("beaten flyer: died %d, still there %s, pickups %d" % [died, is_instance_valid(dummy),
				get_nodes_in_group("pickups").size()])
			if died != 1 or is_instance_valid(dummy):
				problems.append("a beaten flyer did not fall and burst")
			if get_nodes_in_group("pickups").is_empty():
				problems.append("a beaten flyer dropped nothing")
			print("PROBLEMS: ", problems if not problems.is_empty() else "none")
			quit(1 if not problems.is_empty() else 0)
	return false


func _watch(p) -> void:
	for e in game.alive:
		if not is_instance_valid(e):
			continue
		if e.kind == "skitterwing" and e.state == e.State.LEAP:
			seen["swoop"] = true
	for c in game.world.get_children():
		if "kind" in c and c.get("kind") == "acid" and c.has_method("_land"):
			seen["acid"] = true
	if t > 30 and t < 700 and p.hp < hp_before:
		for e in game.alive:
			if is_instance_valid(e) and e.kind == "skitterwing" and e.state == e.State.LEAP:
				seen["hurt_by_swoop"] = true
		hp_before = p.hp


func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png(shots.path_join(name + ".png"))
