extends SceneTree
## Checks FROSTBITE HARBOUR (the Rift War, Act 2) on a throwaway profile (never the
## real saves):
##  - the long stages: twice the street, 6 fight zones, a mini-boss halfway, the boss
##    at the far end; unlocking skips the secret stage and old saves catch up
##  - stage 14 (index 13) played through by jumping from fight to fight: every zone,
##    the mini-boss (beating it lets the stage go on), the boss
##  - GLACIMAW the kaiju (stage 16, index 15): uses all its attacks, its armour and
##    weak spot, its phases, and it can be beaten
##   godot --headless --path . --fixed-fps 60 --quit-after 15000 -s tools/test_frostbite.gd
## Without --headless (and with --rendering-driver opengl3) pass a folder after "--"
## to save screenshots, e.g.  -- C:/temp/shots

const Stages = preload("res://scripts/stages.gd")

var frames := 0
var t := 0
var game
var shots := ""
var problems: Array = []
var part := ""
var zones_done := 0
var saw_mini := false
var attacks := {}
var profile


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		profile = root.get_node("Profile")
		profile.testing = true
		var args := OS.get_cmdline_user_args()
		shots = args[0] if args.size() > 0 else ""
		_check_tables()
		_start(13)
		part = "docks"
		return false
	if game == null:
		return false
	t += 1
	for p in game.players:
		p.invuln_timer = 1.0
		if p.dead:
			p.revive()
		p.hp = maxi(p.hp, 50)
	if part == "docks":
		_docks()
	elif part == "kaiju":
		_kaiju()
	return false


func _check_tables() -> void:
	var cfg = load("res://scripts/config.gd")
	for i in [13, 14, 15]:
		var st: Dictionary = Stages.STAGES[i]
		var plan: Array = Stages.wave_plan(i, st.waves)
		if Stages.width(i) != 8000.0 or plan.size() != 7 or not plan[3].has("mini") or Stages.boss_x(i) != 7380.0:
			problems.append("%s is not laid out as a long stage" % st.name)
		for z in plan:
			if z.x >= Stages.boss_x(i):
				problems.append("%s has a fight past the boss" % st.name)
		if Stages.props_for(i).is_empty():
			problems.append("%s has no scenery" % st.name)
	if Stages.number(13) != 13 or Stages.number(11) != 12 or Stages.label(12) != "SECRET STAGE":
		problems.append("stage numbers are wrong: %d %d %s" % [Stages.number(13), Stages.number(11), Stages.label(12)])
	if profile.unlock_after(11, 12) != 14 or profile.unlock_after(12, 5) != 5 or profile.unlock_after(13, 14) != 15 \
			or profile.unlock_after(15, 16) != 17 or profile.unlock_after(18, 19) != 20 or profile.unlock_after(21, 22) != 23 or profile.unlock_after(24, 25) != 26 or profile.unlock_after(27, 28) != 28:
		problems.append("unlocking after a stage is wrong")
	# a save from before the Rift War (stage 12 cleared, 13 stages open) catches up
	var old: Dictionary = profile.defaults()
	old.stages_cleared = range(12)
	old.stages_unlocked = 13
	# (read from a throwaway test file: testing is switched off just for this one read)
	var keep: String = profile.save_prefix
	profile.save_prefix = "user://test_frost_save_"
	var path: String = profile.slot_path(1)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	profile.testing = false
	var read: Dictionary = profile.read_slot(1)
	profile.testing = true
	profile.save_prefix = keep
	DirAccess.remove_absolute(path)
	print("old save: stages open %d -> %d" % [old.stages_unlocked, read.stages_unlocked])
	if read.stages_unlocked != 14:
		problems.append("an old save with stage 12 beaten did not open Frostbite Harbour")
	cfg.stage_width = 4000.0


func _start(index: int) -> void:
	profile.data = profile.defaults()
	profile.data.stages_unlocked = 16
	profile.current_stage = index
	t = 0
	game = load("res://main.tscn").instantiate()
	root.add_child(game)


# ---------------------------------------------------------------- stage 14 (index 13), start to end

func _docks() -> void:
	if t == 20:
		var cfg = load("res://scripts/config.gd")
		print("FROSTBITE DOCKS: street %d long, camera to %d, %d fight zones" % [cfg.stage_width, game.camera.limit_right, game.waves.size()])
		if cfg.stage_width != 8000.0 or game.camera.limit_right != 8000:
			problems.append("the long stage is not 8000 long")
		_shot("frost_start")
	if t < 30 or t > 4000:
		if t == 4001:
			problems.append("stage 14 did not finish in time (zones done %d)" % zones_done)
			_to_kaiju()
		return
	if game.finished:
		print("  zones done %d, mini-boss seen %s, boss %s" % [zones_done, saw_mini, game.boss.boss_id if game.boss else "?"])
		if zones_done < 7 or not saw_mini:
			problems.append("stage 14 skipped a fight (%d zones, mini-boss %s)" % [zones_done, saw_mini])
		_to_kaiju()
		return
	if game.in_wave:
		if game.boss_started:
			if is_instance_valid(game.boss) and game.boss.state != game.boss.State.INTRO and game.boss.state != game.boss.State.DEAD:
				if t % 120 == 0:
					_shot("frost_boss")
					game.boss.take_hit(99999, 1.0, false)
			return
		var w: Dictionary = game.waves[game.wave_index]
		for e in game.alive.duplicate():
			if not is_instance_valid(e):
				continue
			if w.has("mini"):
				saw_mini = saw_mini or e.display_name.begins_with("MINI-BOSS")
				if e.state != e.State.INTRO and e.state != e.State.DEAD and t % 60 == 0:
					if game.wave_index == 3 and zones_done == 3:
						_shot("frost_mini")
					e.take_hit(99999, 1.0, false)
			elif e.can_be_hit() and t % 10 == 0:
				e.take_hit(999, 1.0, true)
		return
	# walk on to the next fight (or the boss)
	var goal: float = game.waves[game.wave_index].x + 30.0 if game.wave_index < game.waves.size() else Stages.boss_x(13) + 40.0
	if game.wave_index > zones_done:
		zones_done = game.wave_index
	for p in game.players:
		p.position.x = goal
	if game.wave_index >= game.waves.size():
		zones_done = maxi(zones_done, 7)


func _to_kaiju() -> void:
	game.queue_free()
	game = null
	Engine.time_scale = 1.0
	await process_frame
	await process_frame
	part = "kaiju"
	_start(15)


# ---------------------------------------------------------------- the kaiju

var kaiju
var hp0 := 0


func _kaiju() -> void:
	match t:
		20:
			game.in_wave = false
			game.wave_index = game.waves.size()
			for p in game.players:
				p.position = Vector2(Stages.boss_x(15) + 40.0, 580.0)
		40:
			kaiju = game.boss
			if kaiju == null or not kaiju.has_method("_exposed"):
				problems.append("Glacier Rift's boss is not the kaiju")
				_finish()
				return
			print("GLACIMAW arrives: health %d" % kaiju.max_hp)
	if t == 3100:
		if not game.finished:
			problems.append("beating the kaiju did not finish the stage")
		_finish()
		return
	if kaiju == null or not is_instance_valid(kaiju):
		return
	if kaiju.state == kaiju.State.ACT:
		attacks[kaiju.attack] = true
	if t == 900:
		_shot("kaiju")
	if t == 2400:
		print("  kaiju used: ", ", ".join(attacks.keys()))
		for a in ["breath", "claw", "stomp", "tail"]:
			if not attacks.has(a):
				problems.append("the kaiju never used " + a)
		# armour: a hit on its hide does about a third; on the open weak spot, more
		kaiju.exposed_timer = 0.0
		kaiju.attack = "claw"
		kaiju.armour_carry = 0.0
		hp0 = kaiju.hp
		kaiju.take_shot(10, 1.0)
		var armoured: int = hp0 - kaiju.hp
		kaiju.exposed_timer = 2.0
		hp0 = kaiju.hp
		kaiju.take_shot(10, 1.0)
		var weak: int = hp0 - kaiju.hp
		print("  10 damage on the armour: %d, on the weak spot: %d" % [armoured, weak])
		if armoured >= 5 or weak <= 10:
			problems.append("the kaiju's armour / weak spot is not working (%d, %d)" % [armoured, weak])
		# phases: knock it below 2/3 then 1/3
		kaiju.hp = int(kaiju.max_hp * 0.68)
		kaiju.take_shot(20, 1.0)
		var p2: int = kaiju.phase
		kaiju.hp = int(kaiju.max_hp * 0.35)
		kaiju.take_shot(20, 1.0)
		print("  phases: %d then %d (angry %s)" % [p2, kaiju.phase, kaiju.angry])
		if p2 != 2 or kaiju.phase != 3 or not kaiju.angry:
			problems.append("the kaiju's phases did not change")
	if t == 2412:
		kaiju.exposed_timer = 2.0
	if t == 2420:
		_shot("kaiju_weak")   # (the chest plates open, the core glows)
	if t == 2700:
		_shot("kaiju_angry")
		kaiju.exposed_timer = 9.0
		kaiju.take_hit(99999, 1.0, false)


func _finish() -> void:
	print("PROBLEMS: ", problems if not problems.is_empty() else "none")
	quit(1 if not problems.is_empty() else 0)


func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png(shots.path_join(name + ".png"))
