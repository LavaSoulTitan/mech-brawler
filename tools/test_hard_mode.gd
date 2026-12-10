extends SceneTree
## Checks hard mode (New Game+) on throwaway save files (never the real saves):
## an old save without the hard mode fields still loads; hard mode only opens once
## every stage is cleared; the remixed fight zones; a hard stage has tougher, faster
## robots and a boss that gets angry sooner; a hard clear records hard progress
## (not normal progress) and gives lucky loot boxes, which open with better odds.
##   godot --headless --path . --fixed-fps 60 --quit-after 3000 -s tools/test_hard_mode.gd

var frames := 0
var problems: Array = []
var profile
var game
var Stages
var Weapons


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		problems.append(what)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		_save_checks()
		_start_stage()
	elif game != null and frames == 60:
		_stage_checks()
	elif game != null and frames == 120:
		game.boss.take_hit(99999, 1.0, false)
	elif game != null and frames > 120 and game.ui_layer.get_children().any(func(c): return c.is_in_group("pad_scope")):
		_clear_checks()
	elif frames == 2900:
		problems.append("the hard stage never showed its clear panel")
		_finish()
	return false


func _save_checks() -> void:
	profile = root.get_node("Profile")
	Stages = load("res://scripts/stages.gd")
	Weapons = load("res://scripts/weapons.gd")
	# point every save path at test files so the real saves are never touched
	profile.save_prefix = "user://test_hard_save_"
	profile.old_save = "user://test_hard_old.json"
	profile.last_slot_file = "user://test_hard_last.txt"
	print("SAVES")
	# an old save from before hard mode existed
	var old := {"gold": 120, "level": 4, "stages_cleared": [0.0, 1.0], "stages_unlocked": 3.0, "loot_boxes": 2.0}
	var f := FileAccess.open(profile.slot_path(1), FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var d: Dictionary = profile.read_slot(1)
	_check(d.gold == 120 and d.level == 4 and d.stages_cleared == [0, 1], "an old save keeps its progress")
	_check(d.hard == false and d.hard_unlocked == 1 and d.hard_cleared == [] and d.lucky_boxes == 0,
		"an old save gets the hard mode fields with their defaults")
	profile.load_slot(1)
	profile.set_hard(true)
	_check(not profile.playing_hard(), "hard mode stays shut until every stage is cleared")
	for i in Stages.count():
		profile.stage_cleared(i)
	_check(profile.hard_open(), "clearing all 12 stages opens hard mode")
	profile.set_hard(true)
	_check(profile.playing_hard(), "hard mode can be picked once it is open")
	_check(profile.read_slot(1).hard == true, "the hard mode choice is saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(profile.slot_path(1)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(profile.last_slot_file))

	print("WAVES")
	var all_more := true
	for i in Stages.count():
		var hw: Array = Stages.hard_waves(i)
		for w in hw.size():
			if hw[w].size() != Stages.STAGES[i].waves[w].size() + Stages.HARD_EXTRA[w]:
				all_more = false
	_check(all_more, "every hard fight zone has its extra robots")
	_check(Stages.hard_waves(3) == Stages.hard_waves(3), "the remix is the same every time")
	_check(Stages.hard_hp(0) > Stages.STAGES[11].hp - 0.5 and Stages.hard_dmg(0) > Stages.STAGES[0].dmg,
		"hard stage 1 robots are about as tough as late normal stages")

	print("LOOT")
	seed(7)
	var legend := [0, 0]
	for n in 4000:
		for j in 2:
			if Weapons.item(Weapons.roll_loot(Weapons.LUCKY if j == 1 else 1.0)).rarity == "Legendary":
				legend[j] += 1
	print("  legendary per 4000 boxes: normal %d, lucky %d" % legend)
	_check(legend[1] > legend[0] * 2, "lucky boxes give far more Legendary items")

	# the stage itself runs on a throwaway profile
	profile.testing = true
	profile.slot = 0
	profile.data = profile.defaults()
	for i in Stages.count():
		profile.data.stages_cleared.append(i)
	profile.data.hard = true
	profile.current_stage = 2


func _start_stage() -> void:
	print("HARD STAGE 3")
	game = load("res://main.tscn").instantiate()
	root.add_child(game)


func _stage_checks() -> void:
	_check(game.hard, "the stage starts on hard")
	_check(game.waves[0].enemies.size() > Stages.STAGES[2].waves[0].size(), "the first fight zone is remixed and bigger")
	game._lock_arena(0.0)
	game._spawn_enemy("grunt")
	var e = game.alive[-1]
	var normal_hp := int(round(4 * Stages.STAGES[2].hp))
	print("  grunt health %d (normal %d)" % [e.max_hp, normal_hp])
	_check(e.max_hp > normal_hp and e.speed_mult > 1.0 and e.windup_mult < 1.0, "robots are tougher and faster")
	for x in game.alive.duplicate():
		x.queue_free()
	game.alive.clear()
	game.in_wave = false
	game.wave_index = game.waves.size()
	game.player.position = Vector2(3420.0, 580.0)
	game.player.invuln_timer = 99.0
	game._start_boss()
	_check(game.boss.angry_at > 0.5 and game.boss.hp_mult > 1.0, "the boss is tougher and gets angry sooner")


func _clear_checks() -> void:
	var d: Dictionary = profile.data
	_check(2 in d.hard_cleared and d.hard_unlocked >= 4, "a hard clear records hard progress")
	_check(d.lucky_boxes == Stages.HARD_CLEAR_BOXES, "a hard clear gives lucky loot boxes")
	var r: Dictionary = profile.open_loot_box()
	_check(r.get("lucky", false) and d.lucky_boxes == Stages.HARD_CLEAR_BOXES - 1, "lucky boxes are opened first")
	_finish()


func _finish() -> void:
	print("")
	if problems.is_empty():
		print("ALL HARD MODE CHECKS PASSED")
	else:
		for p in problems:
			print("PROBLEM: ", p)
	if game != null:
		game.queue_free()
		game = null
	quit()
