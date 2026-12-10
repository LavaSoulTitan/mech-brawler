extends SceneTree
## Checks the stages on a throwaway profile (never the real saves):
## every stage loads and lays out its scenery; on stages 7-12 the new robots do
## their thing (Hopper leaps, Sniper aims, Mortar lobs bombs), the interactive
## props work (trampoline/mushroom bounce, geyser launch, beehive bees, palm
## coconuts, tumbleweed rolls), and the boss runs through all its attacks
## (including rain and burrow) and can be beaten. Odd stages run in 2-player co-op.
##   godot --headless --path . --fixed-fps 60 --quit-after 40000 -s tools/test_stages.gd
## Optional: -- <first stage number> <last stage number>   e.g. -- 7 12
## Without --headless (and with --rendering-driver opengl3) pass a folder as a third
## argument to save a screenshot of each stage: -- 7 12 C:/temp/shots

const LOAD_ONLY := 6          # stages before this index are only loaded (the city)

var frames := 0
var t := 0                    # frames into the current stage
var index := 0
var last := 11
var game
var shots := ""
var problems: Array = []
var seen := {}
var boss_attacks := {}
var phase := ""


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		var args := OS.get_cmdline_user_args()
		index = int(args[0]) - 1 if args.size() > 0 else 0
		last = int(args[1]) - 1 if args.size() > 1 else 11
		shots = args[2] if args.size() > 2 else ""
		_start_stage()
		return false
	if game == null:
		return false
	t += 1
	_keep_players_safe()
	_watch()
	if index < LOAD_ONLY:
		if t == 30:
			_check_layout()
			_next()
		return false
	match t:
		30:
			_check_layout()
			_shot("a_start")
			game._lock_arena(0.0)
			for k in ["hopper", "sniper", "mortar", "grunt"]:
				game._spawn_enemy(k)
		400:
			_shot("b_robots")
			_test_props()
		700:
			for k in ["hopper", "sniper", "mortar"]:
				if not seen.has(k):
					problems.append("stage %d: the %s never attacked" % [index + 1, k])
			_check_props()
			# clear the robots and go to the boss
			for e in game.alive.duplicate():
				e.queue_free()
			game.alive.clear()
			game.in_wave = false
			game.wave_index = game.waves.size()
			_unlock()
			for p in game.players:
				p.position = Vector2(3420.0, 580.0)
		720:
			if game.boss == null:
				problems.append("stage %d: the boss did not arrive" % (index + 1))
				_next()
		3600:
			_shot("c_boss")
			var want: Array = game.boss.def.attacks
			var missing: Array = []
			for a in want:
				if a != "summon" and not boss_attacks.has(a):
					missing.append(a)
			print("  boss %s used: %s" % [game.boss.display_name, ", ".join(boss_attacks.keys())])
			if not missing.is_empty():
				problems.append("stage %d: boss never used %s" % [index + 1, ", ".join(missing)])
			game.boss.burrowed = false
			game.boss.take_hit(99999, 1.0, false)
		3900:
			if not game.finished:
				problems.append("stage %d: beating the boss did not finish the stage" % (index + 1))
			_next()
	return false


func _start_stage() -> void:
	var profile = root.get_node("Profile")
	profile.testing = true
	profile.data = profile.defaults()
	profile.data.players = 2 if index % 2 == 1 else 1
	profile.current_stage = index
	seen.clear()
	boss_attacks.clear()
	t = 0
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	print("STAGE %d: %s (%s)%s" % [index + 1, game.Stages.STAGES[index].name, game.Stages.biome(index),
		"  2 players" if profile.data.players == 2 else ""])


func _next() -> void:
	game.queue_free()
	game = null
	Engine.time_scale = 1.0
	index += 1
	if index > last:
		print("")
		if problems.is_empty():
			print("ALL STAGE CHECKS PASSED")
		else:
			for p in problems:
				print("PROBLEM: ", p)
		quit()
		return
	await process_frame
	await process_frame
	_start_stage()


func _keep_players_safe() -> void:
	if game.players.size() == 1 and game.coop and t == 5:
		game._join_p2()   # no controllers when headless: join player 2 by hand
	for p in game.players:
		p.invuln_timer = 1.0
		if p.dead:
			p.revive()


func _watch() -> void:
	for e in game.alive:
		if not is_instance_valid(e):
			continue
		if e.kind == "boss":
			if e.state == e.State.ACT:
				boss_attacks[e.attack] = true
			if e.burrowed:
				seen["burrowed"] = true
			continue
		if e.kind == "hopper" and e.state == e.State.LEAP:
			seen["hopper"] = true
		if e.kind == "sniper" and e.state == e.State.WINDUP:
			seen["sniper"] = true
	for n in game.world.get_children():
		var s = n.get_script()
		if s == null:
			continue
		var path: String = s.resource_path
		if path.ends_with("shell.gd"):
			seen["mortar" if n.kind == "shell" else "coconut"] = true
		elif path.ends_with("bees.gd"):
			seen["bees"] = true
	for p in game.players:
		if p.vert_speed > 1200.0:
			seen["launched"] = true


func _props(kind: String) -> Array:
	var out: Array = []
	for n in game.world.get_children():
		if n.get("kind") == kind and n.has_method("bounce_on"):
			out.append(n)
	return out


func _check_layout() -> void:
	var counts := {}
	for n in game.world.get_children():
		if n.has_method("bounce_on"):
			counts[n.kind] = counts.get(n.kind, 0) + 1
	var total := 0
	for k in counts:
		total += counts[k]
	print("  %d props: %s" % [total, counts])
	if total < 15:
		problems.append("stage %d: only %d props" % [index + 1, total])
	for sp in game.Stages.STAGES[index].get("specials", []):
		if not counts.has(sp[0]):
			problems.append("stage %d: special %s missing" % [index + 1, sp[0]])


## Put the mech on the stage's bouncy / blasting things and break the rest.
func _test_props() -> void:
	_unlock()
	# (every mech goes to the same spot, so the co-op leash doesn't pull them apart)
	for kind in ["trampoline", "mushroom"]:
		for prop in _props(kind):
			for p in game.players:
				p.position = prop.position
				p.height = 200.0
				p.vert_speed = -50.0
			seen["expect_launch"] = true
			break
	for prop in _props("geyser"):
		prop.clock = prop.GEYSER_ERUPT - 0.02
		seen["expect_launch"] = true
		for p in game.players:
			p.position = prop.position
			p.height = 0.0
			p.vert_speed = 0.0
		break
	for kind in ["beehive", "palm"]:
		for prop in _props(kind):
			# bring a robot along so the bees / coconut have a target
			for e in game.alive:
				if e.kind != "boss":
					e.position = prop.position + Vector2(60.0, 0.0)
					break
			prop.hit(1.0, 1)
			seen["expect_" + kind] = true
			break
	for prop in _props("tumbleweed"):
		seen["tumble_start"] = prop.position.x
		seen["tumble"] = prop
		break


func _check_props() -> void:
	if seen.has("expect_launch") and not seen.has("launched"):
		problems.append("stage %d: nothing launched the mech (trampoline / mushroom / geyser)" % (index + 1))
	if seen.has("expect_beehive") and not seen.has("bees"):
		problems.append("stage %d: the beehive let out no bees" % (index + 1))
	if seen.has("expect_palm") and not seen.has("coconut"):
		problems.append("stage %d: the palm dropped no coconut" % (index + 1))
	if seen.has("tumble") and is_instance_valid(seen.tumble) and absf(seen.tumble.position.x - seen.tumble_start) < 20.0:
		problems.append("stage %d: the tumbleweed did not roll" % (index + 1))


func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	var img := root.get_texture().get_image()
	img.save_png("%s/stage%02d_%s.png" % [shots, index + 1, name])


## Undo a screen lock so the test can move the mechs anywhere.
func _unlock() -> void:
	game.lock_min = 40.0
	game.lock_max = game.Cfg.stage_width - 40.0
	game.camera.limit_left = 0
	game.camera.limit_right = int(game.Cfg.stage_width)
