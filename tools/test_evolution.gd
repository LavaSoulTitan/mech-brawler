extends SceneTree
## Checks DREADFERNO'S EVOLUTION QUEST, on a throwaway profile (never the real saves):
##  - the 5 trials are stages QUEST_FIRST on, off the main route (stage 27 leads nowhere new)
##  - a trial is always played as Dreadferno (even with another mech picked), 1 player
##  - the CHECKPOINTS inside a trial are kept in the save (after zones 2, 4 and 7)
##  - beating the GUARDIAN clears the trial (evo_trials goes up, the checkpoint is gone)
##  - the last trial (THE EVOLUTION CHAMBER, guardian PYRAXIS) started from its saved checkpoint
##    plays the evolution show, then DREADBLAZE is owned and picked, and Dreadferno is kept
##  - Dreadblaze plays: bigger art, Blazing Breath, the Blaze Beam ends in a wave of fire
##  - the quest screen and the Hangar open without errors; the save keeps the quest progress
##   godot --headless --path . --fixed-fps 60 --quit-after 12000 -s tools/test_evolution.gd

const Stages = preload("res://scripts/stages.gd")
const TEST_PREFIX := "user://test_evolution_save_"

var frames := 0
var t := 0
var game
var profile
var problems: Array = []
var part := "trial1"
var checkpoints_seen: Array = []
var show = null


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		profile = root.get_node("Profile")
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.stages_cleared = [11]
		profile.data.owned.append("dreadferno")
		profile.data.selected = "rustback"
		profile.data.players = 2      # (a trial is 1-player all the same)
		_check_tables()
		_start(Stages.QUEST_FIRST, false)
		return false
	if game == null:
		return false
	t += 1
	match part:
		"trial1": _trial1()
		"chamber": _chamber()
		"blaze": _blaze()
	return false


func _check_tables() -> void:
	print("quest stages: ", range(Stages.QUEST_TRIALS).map(func(i): return Stages.STAGES[Stages.QUEST_FIRST + i].name))
	if Stages.next_stage(27) != -1:
		problems.append("the last Rift War stage leads on to a quest trial")
	if Stages.next_stage(Stages.QUEST_FIRST) != -1:
		problems.append("a quest trial leads on to the next stage on the route")
	if Stages.total() != Stages.QUEST_FIRST + Stages.QUEST_TRIALS:
		problems.append("the quest trials are not at the end of the stage table")
	for i in Stages.QUEST_TRIALS:
		var idx := Stages.QUEST_FIRST + i
		if not Stages.is_quest(idx) or not Stages.is_long(idx) or Stages.STAGES[idx].get("tip", "") == "":
			problems.append("trial %d is not a long quest stage with a tip" % (i + 1))
	if Stages.STAGES[Stages.QUEST_FIRST + 4].boss != "pyraxis":
		problems.append("the Evolution Chamber's guardian is not PYRAXIS")
	if not profile.quest_open() or profile.quest_next() != 0 or profile.evolved():
		problems.append("the quest should be open, at trial 1, not evolved")
	if profile.buy_mech("dreadblaze"):
		problems.append("Dreadblaze could be bought")
	print("code DREADBLAZE: ", profile.redeem_code("dreadblaze"))
	if profile.owns("dreadblaze"):
		problems.append("the code gave Dreadblaze")


func _start(index: int, from_checkpoint: bool) -> void:
	if game != null:
		game.queue_free()
		game = null
		Engine.time_scale = 1.0
		await process_frame
		await process_frame
	profile.current_stage = index
	profile.checkpoint = profile.quest_checkpoint(index).duplicate() if from_checkpoint else {}
	profile.use_checkpoint = from_checkpoint
	t = 0
	game = load("res://main.tscn").instantiate()
	root.add_child(game)


## Fight through trial 1 (enemies beaten quickly), noting the saved checkpoints, then the guardian.
func _trial1() -> void:
	if t == 5:
		print("trial 1: mech %s, players %d, coop %s, hard %s" % [game.player.mech_id, game.players.size(), game.coop, game.hard])
		if game.player.mech_id != "dreadferno" or game.coop or game.players.size() != 1:
			problems.append("trial 1 is not Dreadferno alone")
	if _fight_through(Stages.QUEST_FIRST):
		return
	if game.finished and t % 30 == 0 and _panel_has("TRIAL 1 CLEAR!"):
		print("trial 1 cleared: evo_trials %d, checkpoints seen %s, saved checkpoint %s, buttons %s" % [
			profile.data.evo_trials, checkpoints_seen, profile.data.evo_checkpoint, _button_words()])
		if checkpoints_seen != Stages.QUEST_CHECKPOINTS:
			problems.append("the trial's checkpoints were not all saved (%s)" % [checkpoints_seen])
		if int(profile.data.evo_trials) != 1 or not profile.data.evo_checkpoint.is_empty():
			problems.append("clearing trial 1 did not count (or kept its checkpoint)")
		if not ("NEXT TRIAL" in _button_words()):
			problems.append("no NEXT TRIAL button after trial 1")
		# on to the chamber: pretend trials 2-4 are done and a checkpoint before the guardian is saved
		profile.data.evo_trials = 4
		var idx := Stages.QUEST_FIRST + 4
		profile.data.evo_checkpoint = {"stage": idx, "hard": false, "wave": 7, "x": 6660.0, "time": 300.0, "props": 3, "secret": false}
		part = "chamber"
		_start(idx, true)
	elif t > 9000:
		problems.append("trial 1 never finished")
		_finish()


## Returns true while still fighting. Records saved checkpoints.
func _fight_through(index: int) -> bool:
	for p in game.players:
		p.invuln_timer = 1.0
		p.hp = p.max_hp
	var cp: Dictionary = profile.data.evo_checkpoint
	if not cp.is_empty() and not (int(cp.wave) in checkpoints_seen):
		checkpoints_seen.append(int(cp.wave))
	if game.finished:
		return false
	if game.in_wave:
		for e in game.alive.duplicate():
			if not is_instance_valid(e) or t % 15 != 0 or e.state == e.State.DEAD or (e.State.has("INTRO") and e.state == e.State.INTRO):
				continue
			e.take_hit(99999, 1.0, false)
		return true
	var goal: float = game.waves[game.wave_index].x + 30.0 if game.wave_index < game.waves.size() else Stages.boss_x(index) + 40.0
	for p in game.players:
		p.position.x = goal
	return true


func _chamber() -> void:
	if t == 20:
		print("chamber from its checkpoint: zone %d of %d, x %d, mech %s" % [game.wave_index, game.waves.size(), game.player.position.x, game.player.mech_id])
		if game.wave_index != 7:
			problems.append("the chamber did not start from its saved checkpoint")
	if t > 20 and show == null:
		if game.boss_started and is_instance_valid(game.boss) and t == 400:
			print("guardian: %s, hp %d" % [game.boss.display_name, game.boss.max_hp])
			if game.boss.boss_id != "pyraxis":
				problems.append("the chamber's guardian is not Pyraxis")
		if game.boss_started and t < 900:
			for p in game.players:
				p.invuln_timer = 1.0
			return    # let it fight a little (attacks, eruption) before it is beaten
		_fight_through(Stages.QUEST_FIRST + 4)
		for c in game.ui_layer.get_children():
			if c.get_script() != null and c.get_script().resource_path.ends_with("evolution_show.gd"):
				show = c
				print("the evolution show started at frame ", t)
		if t > 6000:
			problems.append("the chamber's guardian never fell / no evolution show")
			_finish()
		return
	if show != null and is_instance_valid(show) and t % 60 == 0:
		show._tap()
	if t % 30 == 0 and _panel_has("EVOLUTION COMPLETE!"):
		print("evolved: owned %s, selected %s, evo_trials %d, buttons %s" % [profile.data.owned, profile.data.selected,
			profile.data.evo_trials, _button_words()])
		if not profile.evolved() or profile.data.selected != "dreadblaze" or not profile.owns("dreadferno"):
			problems.append("Dreadferno did not evolve properly (Dreadblaze owned + picked, Dreadferno kept)")
		if profile.menu_screen != "hangar":
			problems.append("MEET DREADBLAZE does not lead to the Hangar")
		_save_roundtrip()
		part = "blaze"
		_start(Stages.QUEST_FIRST, false)


func _blaze() -> void:
	var p = game.player
	if t == 10:
		print("replay as %s: art %.2f, breath %s, special %s" % [p.mech_id, p.art_scale, p.slots[0], p.special])
		if p.mech_id != "dreadblaze" or p.art_scale != 1.25 or p.slots[0] != "blaze_breath" or p.special != "blaze_beam":
			problems.append("Dreadblaze is not set up right")
		p.energy = 100.0
		p.position.x = 900.0
	if t == 40:
		p.try_special()
		if not p.beaming():
			problems.append("the Blaze Beam did not start")
	if t == 60:
		Input.action_press("fire")
	if t == 100:
		Input.action_release("fire")
	if t == 40 + 60 * 3:
		if p.beaming():
			problems.append("the Blaze Beam never ended")
		_menu_check()


func _menu_check() -> void:
	game.queue_free()
	game = null
	var menu = load("res://menu.tscn").instantiate()
	profile.in_session = true
	root.add_child(menu)
	await process_frame
	menu.show_evolution()
	await process_frame
	menu.hangar_pick = "dreadblaze"
	menu.show_hangar()
	await process_frame
	menu.evo_pick = 2
	menu.show_evolution()
	await process_frame
	print("quest screen and hangar drawn")
	await _map_check(menu)
	_finish()


## The Evolution Chamber pin on the world map: open with Dreadferno, locked without it.
func _map_check(menu) -> void:
	profile.data.story_seen = ["intro", "rift_opens", "ember", "storm", "trench", "hollow", "ending"]
	menu.show_stages()
	await process_frame
	var map = menu.map_view
	if not map.pins.has("evo") or not map.playable.has("evo"):
		problems.append("the map has no open Evolution Chamber pin")
	map.select("evo", false)
	var bar_text: String = menu.map_info.title.text + " / " + menu.map_info.play.text
	print("map pin picked: ", bar_text)
	if menu.map_info.play.disabled:
		problems.append("ENTER is disabled on the chamber pin")
	map._tap("evo")   # the second tap on the picked pin enters
	await process_frame
	if not menu.evo_from_map or not _labels(menu).any(func(l): return l.text == "DREADFERNO'S EVOLUTION QUEST"):
		problems.append("the chamber pin did not open the quest screen")
	menu._evolution_back()
	await process_frame
	if menu.map_view == null or str(menu.map_view.selected) != "evo":
		problems.append("BACK did not return to the map on the chamber pin")
	# without Dreadferno the pin is there but locked
	var owned: Array = profile.data.owned.duplicate()
	profile.data.owned.erase("dreadferno")
	profile.data.owned.erase("dreadblaze")
	menu.show_stages()
	await process_frame
	menu.map_view.select("evo", false)
	print("locked pin: ", menu.map_info.line.text, " / ", menu.map_info.play.text)
	if menu.map_view.playable.has("evo") or not menu.map_info.play.disabled:
		problems.append("the chamber pin can be entered without Dreadferno")
	profile.data.owned = owned


## The quest progress survives a save and a load.
func _save_roundtrip() -> void:
	var keep: Dictionary = profile.data.duplicate(true)
	keep.evo_checkpoint = {"stage": 30, "hard": false, "wave": 4, "x": 3760.0, "time": 100.0, "props": 2, "secret": true}
	var f := FileAccess.open(TEST_PREFIX + "1.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(keep))
	f.close()
	var old_prefix: String = profile.save_prefix
	profile.save_prefix = TEST_PREFIX
	profile.testing = false   # (read_slot only reads; the save prefix points at test files)
	var back: Dictionary = profile.read_slot(1)
	profile.testing = true
	profile.save_prefix = old_prefix
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PREFIX + "1.json"))
	print("save round trip: evo_trials %s, checkpoint %s" % [back.evo_trials, back.evo_checkpoint])
	if back.evo_trials != 5 or typeof(back.evo_trials) != TYPE_INT or int(back.evo_checkpoint.get("wave", 0)) != 4 \
			or typeof(back.evo_checkpoint.stage) != TYPE_INT or not ("dreadblaze" in back.owned):
		problems.append("the save did not keep the quest progress")
	var old: Dictionary = profile.defaults()
	old.erase("evo_trials")
	old.erase("evo_checkpoint")
	f = FileAccess.open(TEST_PREFIX + "2.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	profile.save_prefix = TEST_PREFIX
	profile.testing = false
	var older: Dictionary = profile.read_slot(2)
	profile.testing = true
	profile.save_prefix = old_prefix
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PREFIX + "2.json"))
	if older.evo_trials != 0 or not older.evo_checkpoint.is_empty():
		problems.append("a save from before the quest did not load cleanly")


func _panel_has(text: String) -> bool:
	return _labels(game.ui_layer).any(func(l): return l.text.contains(text))


func _labels(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		if c is Label:
			out.append(c)
		out.append_array(_labels(c))
	return out


func _button_words() -> Array:
	return _buttons(game.ui_layer).map(func(b): return b.text)


func _buttons(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		if c is Button:
			out.append(c)
		out.append_array(_buttons(c))
	return out


func _finish() -> void:
	print("PROBLEMS: ", problems if not problems.is_empty() else "none")
	quit(1 if not problems.is_empty() else 0)
