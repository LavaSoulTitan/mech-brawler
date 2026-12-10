extends SceneTree
## Checks the halfway CHECKPOINT of a long stage, on a throwaway profile (never the real saves):
##  - no checkpoint before the mini-boss; beating the mini-boss sets one
##  - a knock-out after it offers TRY FROM CHECKPOINT (and RESTART STAGE)
##  - starting from the checkpoint puts the mech just past the mini-boss, with the next
##    fight zone up next and the run clock kept
##  - a normal start forgets the checkpoint
##   godot --headless --path . --fixed-fps 60 --quit-after 3000 -s tools/test_checkpoint.gd

const STAGE := 13   # Frostbite Docks, the first long stage

var frames := 0
var t := 0
var game
var profile
var problems: Array = []
var part := "run"
var cp_time := 0.0


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		profile = root.get_node("Profile")
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.stages_unlocked = 16
		_start(false)
		return false
	if game == null:
		return false
	t += 1
	match part:
		"run": _run()
		"ko": _ko()
		"resume": _resume()
		"fresh": _fresh()
	return false


func _start(from_checkpoint: bool) -> void:
	if game != null:
		game.queue_free()
		game = null
		Engine.time_scale = 1.0
		await process_frame
		await process_frame
	profile.current_stage = STAGE
	profile.use_checkpoint = from_checkpoint
	t = 0
	game = load("res://main.tscn").instantiate()
	root.add_child(game)


## Jump from fight to fight until the mini-boss is beaten.
func _run() -> void:
	for p in game.players:
		p.invuln_timer = 1.0
	if t == 30 and not profile.checkpoint.is_empty():
		problems.append("there is a checkpoint before the mini-boss")
	if t > 2500:
		problems.append("never got past the mini-boss")
		_finish()
		return
	if game.in_wave:
		for e in game.alive.duplicate():
			if not is_instance_valid(e) or t % 20 != 0 or e.state == e.State.DEAD or (e.State.has("INTRO") and e.state == e.State.INTRO):
				continue
			e.take_hit(99999, 1.0, false)
		return
	if game.wave_index > 3:   # the mini-boss (zone 4) is behind us
		var cp: Dictionary = profile.checkpoint
		print("checkpoint after the mini-boss: ", cp)
		if cp.is_empty() or cp.stage != STAGE or cp.wave != 4:
			problems.append("beating the mini-boss did not set the checkpoint")
		cp_time = game.run_time
		part = "ko"
		t = 0
		return
	for p in game.players:
		p.position.x = game.waves[game.wave_index].x + 30.0


## Get knocked out, then look at the buttons offered.
func _ko() -> void:
	if t == 10:
		var p = game.player
		p.invuln_timer = 0.0
		p.hp = 1
		p.take_hit(999, 1.0)
	if t == 200:
		var words := []
		for b in _buttons(game):
			words.append(b.text)
		print("knocked out: ", words)
		if not ("TRY FROM CHECKPOINT" in words and "RESTART STAGE" in words):
			problems.append("the knock-out screen does not offer TRY FROM CHECKPOINT")
		part = "resume"
		_start(true)


func _resume() -> void:
	if t == 20:
		var x: float = game.player.position.x
		print("from the checkpoint: mech at x %d, next zone %d at x %d, clock %.1f s (was %.1f)" % [
			x, game.wave_index, game.waves[game.wave_index].x, game.run_time, cp_time])
		if game.wave_index != 4 or x < Stages_mini_x() or x >= game.waves[4].x or game.run_time < cp_time:
			problems.append("did not start from the checkpoint")
		part = "fresh"
		_start(false)


func _fresh() -> void:
	if t == 20:
		print("a normal start: mech at x %d, zone %d, checkpoint %s" % [game.player.position.x, game.wave_index, profile.checkpoint])
		if game.wave_index != 0 or game.player.position.x > 1000.0 or not profile.checkpoint.is_empty():
			problems.append("a normal start did not begin at the start (or kept the checkpoint)")
		_finish()


func Stages_mini_x() -> float:
	return load("res://scripts/stages.gd").MINI_X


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
