extends SceneTree
## Checks star ratings, stage challenges, star rewards and the secret stage, on a
## throwaway profile (never the real saves).
##   godot --headless --path . --fixed-fps 60 --quit-after 6000 -s tools/test_stars.gd
## Stage 1 is played with its challenge (break 12 things) done and no knock-outs: 3 stars.
## Stage 4 is played with a knock-out and the secret stash found: stars 1 and 3.
## Then the secret stage loads with its boss and can be cleared.

var frames := 0
var t := 0
var problems: Array = []
var profile
var game
var Stages
var plan := [0, 3, 12]
var step := 0


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		problems.append(what)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		_profile_checks()
		_start()
		return false
	if game == null:
		return false
	t += 1
	for p in game.players:
		p.invuln_timer = 1.0
	if t == 40:
		_play_it()
	elif t == 100:
		game.boss.take_hit(99999, 1.0, false)
	elif t > 100 and game.ui_layer.get_children().any(func(c): return c.is_in_group("pad_scope")):
		_after_clear()
	elif t == 1800:
		problems.append("stage %d never showed its clear panel" % (plan[step] + 1))
		_next()
	return false


func _profile_checks() -> void:
	profile = root.get_node("Profile")
	Stages = load("res://scripts/stages.gd")
	profile.testing = true
	profile.data = profile.defaults()
	print("STARS AND REWARDS")
	_check(Stages.count() == 12 and Stages.QUEST_FIRST == 28 and Stages.total() == 28 + Stages.QUEST_TRIALS,
		"12 Act 1 stages, the secret one, 9 in Act 2, 6 in Act 3, then the Evolution Quest's trials")
	_check(Stages.CHALLENGES.size() == Stages.total(), "every stage has a challenge")
	for i in Stages.total():
		if Stages.challenge_text(i) == "":
			problems.append("stage %d: no challenge text" % (i + 1))
	var d: Dictionary = profile.defaults()
	_check(d.stars == [] and d.star_rewards == [] and not d.secret_open, "new star fields have defaults")
	_check(profile.add_stars(2, false, 1) == 1 and profile.add_stars(2, false, 4) == 1 and profile.add_stars(2, false, 5) == 0,
		"stars add up and are kept")
	_check(profile.stars_of(2, false) == 5 and profile.stars_of(2, true) == 0, "normal and hard stars are separate")
	# enough stars for the first five rewards (25 stars)
	for i in 8:
		profile.add_stars(i, false, 7)
	profile.add_stars(8, false, 1)
	profile.data.owned.append("specter")   # already owned: gold instead
	var gold_before: int = profile.data.gold
	var given: Array = profile.claim_star_rewards()
	print("  %d stars, rewards: %s" % [profile.total_stars(), given])
	_check(given.size() == 5, "5 star rewards given at 25 stars")
	_check(profile.data.secret_open, "25 stars open the secret stage")
	_check(profile.data.gold == gold_before + 300 + Stages.MECH_OWNED_GOLD, "an owned reward mech turns into gold")
	_check(profile.data.lucky_boxes == 2 and profile.data.loot_boxes == 2, "lucky loot box reward")
	_check(profile.claim_star_rewards().is_empty(), "rewards are only given once")
	_check(profile.next_star_reward()[0] == 30, "the next reward is at 30 stars")
	# the stage runs start from a fresh profile
	profile.data = profile.defaults()


func _start() -> void:
	var index: int = plan[step]
	profile.current_stage = index
	t = 0
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	print("STAGE %d: %s  (challenge: %s)" % [index + 1, Stages.STAGES[index].name, Stages.challenge_text(index)])


func _play_it() -> void:
	var index: int = plan[step]
	_check(game.stage_index == index, "stage %d loads" % (index + 1))
	if index == 0:
		var n := 0
		for prop in game.get_tree().get_nodes_in_group("breakable"):
			if n < 12 and not prop.stats.get("explode", false):
				prop._break_apart(1.0)
				n += 1
		_check(game.challenge_done() and game.challenge_shown, "breaking 12 things meets stage 1's challenge")
	elif index == 3:
		_check(not game.challenge_done(), "the secret stash is not found yet")
		for prop in game.get_tree().get_nodes_in_group("breakable"):
			if prop.stats.get("secret", false):
				prop._break_apart(1.0)
		_check(game.challenge_done(), "breaking the secret wall finds the stash")
		game.knocked_out = true
	elif index == Stages.SECRET:
		_check(Stages.STAGES[index].boss == "scrapking", "the secret stage has THE SCRAP KING")
	game._lock_arena(0.0)
	for e in game.alive.duplicate():
		e.queue_free()
	game.alive.clear()
	game.in_wave = false
	game.wave_index = game.waves.size()
	game.player.position = Vector2(3420.0, 580.0)
	game._start_boss()
	if index == Stages.SECRET:
		_check(game.boss.display_name == "THE SCRAP KING", "the Scrap King arrives")


func _after_clear() -> void:
	var index: int = plan[step]
	var s: int = profile.stars_of(index, false)
	print("  stars: %d" % s)
	if index == 0:
		_check(s == 7, "stage 1: all 3 stars")
	elif index == 3:
		_check(s == 5, "stage 4: clear + challenge, no star for the knock-out")
	else:
		_check(s & 1 == 1, "the secret stage can be cleared")
	_next()


func _next() -> void:
	game.queue_free()
	game = null
	Engine.time_scale = 1.0
	step += 1
	if step >= plan.size():
		print("")
		if problems.is_empty():
			print("ALL STAR CHECKS PASSED")
		else:
			for p in problems:
				print("PROBLEM: ", p)
		quit()
		return
	await process_frame
	await process_frame
	_start()
