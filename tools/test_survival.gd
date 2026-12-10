extends SceneTree
## Checks the SURVIVAL ARENA on a throwaway profile (never the real saves):
## the arena locks one screen, waves keep coming and get tougher, wave 5 brings a
## boss, beating it carries on to wave 6, and when every mech is down the run ends
## with the score in the high score table. Then the same in 2-player co-op
## (more robots, and a downed partner comes back for the next wave).
##   godot --headless --path . --fixed-fps 60 --quit-after 9000 -s tools/test_survival.gd

var frames := 0
var t := 0
var problems: Array = []
var profile
var game
var run := 0            # 0 = 1 player, 1 = 2 players
var counts := {}        # robots spawned in wave 1, per run


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		problems.append(what)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		profile = root.get_node("Profile")
		profile.testing = true
		profile.data = profile.defaults()
		var Main = load("res://scripts/main.gd")
		var w1: Array = Main.survival_wave(1)
		var w9: Array = Main.survival_wave(9)
		_check(w1.size() < w9.size(), "later waves have more robots (%d -> %d)" % [w1.size(), w9.size()])
		_check(w1.all(func(k): return k == "grunt"), "wave 1 is only grunts")
		_start()
		return false
	if game == null:
		return false
	t += 1
	if run == 1 and t == 5 and game.players.size() == 1:
		game._join_p2()   # no controllers when headless: join player 2 by hand
	if t < 1300:
		for p in game.players:
			p.invuln_timer = 1.0
	match t:
		10:
			_check(game.survival and game.lock_max - game.lock_min < 1500.0, "the arena locks one screen")
		400:
			_check(game.sv_wave == 1 and game.in_wave, "wave 1 starts by itself")
			counts[run] = game.alive.size() + game.to_spawn.size()
			print("  wave 1: %d robots" % counts[run])
			if run == 1:
				_check(counts[1] > counts[0], "2 players get more robots")
				game.players[1].invuln_timer = 0.0
				game.players[1].take_hit(9999, 1.0)
				_check(game.players[1].dead, "player 2 can be knocked out")
			_kill_all()
		500:
			_check(not game.in_wave, "the wave ends when its robots are beaten")
			_check(game.sv_score > 0, "beating robots scores points (%d)" % game.sv_score)
			if run == 1:
				_check(not game.players[1].dead, "the downed partner is back for the next wave")
		700:
			_check(game.sv_wave == 2 and game.in_wave, "wave 2 follows")
			var hp2: float = game.robot_hp
			_check(hp2 > 1.0, "robots are tougher in wave 2")
			# skip ahead to the boss wave
			_kill_all()
			game.sv_wave = 4
			game.in_wave = false
			game.sv_break = 0.0
		720:
			_check(game.sv_wave == 5 and game.boss != null, "wave 5 brings a boss (%s)" % (game.boss.display_name if game.boss else "none"))
		760:
			game.boss.take_hit(99999, 1.0, false)
		1000:
			_check(game.sv_bosses == 1 and not game.finished, "beating the boss carries on")
			_kill_all()
		1300:
			_check(game.sv_wave == 6, "wave 6 after the boss")
			for p in game.players:
				p.invuln_timer = 0.0
				p.take_hit(99999, 1.0)
		1650:
			var table: Array = profile.survival_scores(2 if run == 1 else 1)
			_check(table.size() == 1 and int(table[0].score) == game.sv_score and int(table[0].wave) == 6,
				"the run's score goes in the %s table" % ("2 player" if run == 1 else "1 player"))
			_check(game.ui_layer.get_children().any(func(c): return c.is_in_group("pad_scope")), "the SURVIVAL OVER panel shows")
			_next()
	return false


func _kill_all() -> void:
	game.to_spawn.clear()
	for e in game.alive.duplicate():
		if is_instance_valid(e) and e.kind != "boss":
			e.take_hit(99999, 1.0, true)


func _start() -> void:
	profile.data.players = 2 if run == 1 else 1
	profile.survival = true
	profile.current_stage = 0
	t = 0
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	print("SURVIVAL, %d PLAYER%s" % [run + 1, "S" if run == 1 else ""])


func _next() -> void:
	game.queue_free()
	game = null
	Engine.time_scale = 1.0
	get_root().get_tree().paused = false
	run += 1
	if run > 1:
		print("")
		if problems.is_empty():
			print("ALL SURVIVAL CHECKS PASSED")
		else:
			for p in problems:
				print("PROBLEM: ", p)
		quit()
		return
	await process_frame
	await process_frame
	_start()
