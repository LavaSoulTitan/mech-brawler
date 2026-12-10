extends SceneTree
## Checks the ground and rooted Riftborn (riftborn.gd) on a throwaway profile (never
## the real saves):
##  - a Crawler pounces, a Shellback charges, a Riftbrute slams and throws rocks,
##    a Tendrilpod lashes or spits acid
##  - a Broodegg hatches crawlers, a Rift lets Riftborn through and then closes
##  - a Shellback's shell turns shots from the front, not from behind
##  - rooted ones can't be knocked down or pushed
##  - every kind bursts into goo when beaten
##   godot --headless --path . --fixed-fps 60 --quit-after 3000 -s tools/test_organic.gd
## Without --headless (and with --rendering-driver opengl3) pass a folder after "--"
## to save screenshots, e.g.  -- C:/temp/shots

var frames := 0
var t := 0
var game
var shots := ""
var problems: Array = []
var seen := {}
var hp_before := 0
var egg
var rift
var rift_closed := false
var died := 0
var dummies: Array = []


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
	p.invuln_timer = 0.0 if t > 30 and t < 1600 else 1.0
	if p.dead:
		p.revive()
	p.hp = maxi(p.hp, 40)
	_watch(p)
	match t:
		30:
			game._lock_arena(0.0)
			for k in ["crawler", "crawler", "shellback", "riftbrute", "tendrilpod"]:
				game._spawn_enemy(k)
			hp_before = p.hp
		200:
			# walk away, so the brute has a reason to throw and the pod to spit
			Input.action_press("move_left")
		260:
			Input.action_release("move_left")
		400:
			_shot("organic")
		900:
			for k in ["pounce", "charge", "slam_or_rock", "rock", "pod_attack", "hurt"]:
				if not seen.has(k):
					problems.append("never saw: " + k)
			print("seen so far: ", seen.keys())
			_clear()
		910:
			egg = game._spawn_enemy("broodegg")
			rift = game._spawn_enemy("rift")
			rift.died.connect(func(_e): rift_closed = rift.hp > 0)
			print("egg at %s, rift at %s (arena %d-%d)" % [egg.position, rift.position, game.arena_left, game.arena_right])
			if egg.position.x < game.arena_left or egg.position.x > game.arena_right:
				problems.append("a rooted Riftborn was placed outside the locked screen")
			p.invuln_timer = 99.0
		1200:
			_shot("rift")
		1600:
			var hatched := 0
			for e in game.alive:
				if is_instance_valid(e) and e.kind == "crawler":
					hatched += 1
			print("crawlers out: %d, rift closed by itself: %s" % [hatched, rift_closed])
			if not seen.has("hatch"):
				problems.append("the broodegg never hatched a crawler")
			if not rift_closed or is_instance_valid(rift):
				problems.append("the rift did not let its Riftborn through and close")
			if not seen.has("rift_out"):
				problems.append("nothing came out of the rift")
			_clear()
		1610:
			_held_checks(p)
		1670:
			print("beaten: %d of %d burst, pickups %d" % [died, dummies.size(), get_nodes_in_group("pickups").size()])
			if died != dummies.size():
				problems.append("not every beaten Riftborn burst (%d of %d)" % [died, dummies.size()])
			print("PROBLEMS: ", problems if not problems.is_empty() else "none")
			quit(1 if not problems.is_empty() else 0)
	return false


func _clear() -> void:
	for e in game.alive.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	game.alive.clear()
	for n in game.world.get_children():
		if "kind" in n and n.has_method("_land"):
			n.queue_free()


func _held_checks(p) -> void:
	var Rb = load("res://scripts/riftborn.gd")
	# the shellback's armour: faces left (towards the mech), shots from its left bounce off
	var sb = _dummy(Rb, "shellback", p.position + Vector2(300.0, 0.0))
	sb.facing = -1.0
	var hp0: int = sb.hp
	sb.take_shot(2, 1.0)
	print("shot at the shellback's front: %d -> %d" % [hp0, sb.hp])
	if sb.hp != hp0:
		problems.append("a shot at the shellback's front got through")
	sb.take_shot(2, -1.0)
	print("shot at its back: %d -> %d" % [hp0, sb.hp])
	if sb.hp >= hp0:
		problems.append("a shot at the shellback's back did nothing")
	sb.take_hit(1, 1.0, false)
	if sb.hp >= hp0 - 2:
		problems.append("a punch at the shellback did nothing")
	# rooted: not knocked over, not pushed
	var pod = _dummy(Rb, "tendrilpod", p.position + Vector2(200.0, 40.0))
	var where: Vector2 = pod.position
	pod.take_hit(1, 1.0, true)
	if pod.state == pod.State.DOWN or pod.knock_speed != 0.0:
		problems.append("a rooted tendrilpod was knocked down or pushed")
	for k in ["crawler", "shellback", "riftbrute", "tendrilpod", "broodegg", "rift"]:
		var d = _dummy(Rb, k, p.position + Vector2(-260.0 + dummies.size() * 60.0, -30.0))
		d.take_shot(99, -1.0 if k == "shellback" else 1.0)
	sb.take_shot(99, -1.0)
	pod.take_shot(99, 1.0)
	for x in 3:
		await process_frame
	if pod.position != where:
		problems.append("a rooted tendrilpod moved when hit")


func _dummy(Rb, k: String, at: Vector2):
	var d = Rb.new()
	d.kind = k
	d.died.connect(func(_e): died += 1)
	game.world.add_child(d)
	d.position = at
	d.entered = true
	dummies.append(d)
	return d


func _watch(p) -> void:
	for e in game.alive:
		if not is_instance_valid(e):
			continue
		match e.kind:
			"crawler":
				if e.state == e.State.LEAP:
					seen["pounce"] = true
			"shellback":
				if e.state == e.State.LEAP:
					seen["charge"] = true
			"riftbrute":
				if e.state == e.State.WINDUP:
					seen["slam_or_rock"] = true
			"tendrilpod":
				if e.state == e.State.WINDUP:
					seen["pod_attack"] = true
			"broodegg":
				if not e.brood.is_empty():
					seen["hatch"] = true
			"rift":
				if not e.brood.is_empty():
					seen["rift_out"] = true
	for c in game.world.get_children():
		if "kind" in c and c.get("kind") == "rock" and c.has_method("_land"):
			seen["rock"] = true
	if t > 30 and t < 900 and p.hp < hp_before:
		seen["hurt"] = true
		hp_before = p.hp


func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png(shots.path_join(name + ".png"))
