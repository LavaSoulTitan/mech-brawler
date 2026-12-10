extends SceneTree
## Checks THE ABYSSAL TRENCH (the Rift War, Act 3) on a throwaway profile (never the real saves):
##  - the 3 long stages are laid out (6 fights, a mini-boss halfway, boss at the end),
##    they are on the map, and the "trench" story scene opens once Stormwing is beaten
##  - a sea vent throws a mech up, and an anemone stings a robot touching it
##  - stage 23 (index 16) played through by jumping from fight to fight: every zone,
##    the mini-boss, the boss
##  - TIDEFANG the deep-sea kaiju (stage 25, index 24): uses all its attacks (rocks
##    crash down in its eruption), its armour and weak spot, its phases, and it can be beaten
##   godot --headless --path . --fixed-fps 60 --quit-after 16000 -s tools/test_trench.gd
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
		_start(22)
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
	var world = load("res://scripts/world.gd")
	for i in [22, 23, 24]:
		var st: Dictionary = Stages.STAGES[i]
		var plan: Array = Stages.wave_plan(i, st.waves)
		if Stages.biome(i) != "deep" or Stages.width(i) != 8000.0 or plan.size() != 7 or not plan[3].has("mini"):
			problems.append("%s is not laid out as a long Abyssal Trench stage" % st.name)
		if world.region_of(i) < 0:
			problems.append("%s is not on the map" % st.name)
		var kinds := {}
		for p in Stages.props_for(i):
			kinds[p[0]] = true
		if not (kinds.has("seavent") and kinds.has("anemone") and kinds.has("minisub") and kinds.has("coral")):
			problems.append("%s is missing its sea-floor scenery: %s" % [st.name, kinds.keys()])
	if Stages.number(22) != 22 or Stages.next_stage(21) != 22 or Stages.next_stage(24) != -1:
		problems.append("the Abyssal Trench is not next on the route")
	var d: Dictionary = profile.defaults()
	if world.story_open("trench", d):
		problems.append("the Abyssal Trench story shows too early")
	d.stages_cleared = [21]
	if not world.story_open("trench", d):
		problems.append("the Abyssal Trench story does not open after Stormwing")
	var c: Array = Stages.CHALLENGES
	if c.size() != Stages.total():
		problems.append("not every stage has a challenge")


## A sea vent under the mech, an anemone touching a robot: wait for both to go off.
func _vent_check() -> void:
	var vent = null
	var coil = null
	for p in game.world.get_children():
		if p.get("kind") == "seavent" and p.has_method("bounce_on"):
			vent = p
		if p.get("kind") == "anemone" and coil == null:
			coil = p
	if vent == null or coil == null:
		problems.append("no sea vent or anemone in the stage")
		return
	var mech = game.players[0]
	vent.position = mech.position   # (bring them to the mech: the screen is not locked yet)
	coil.position = mech.position + Vector2(260.0, 0.0)   # (an anemone)
	coil.tick = 0.4
	var e = game._spawn_enemy("grunt", coil.position + Vector2(8.0, 0.0))
	robot_hp = e.hp
	tesla_node = coil
	vent_robot = e
	vent_mech = mech
	vent_node = vent
	vent.clock = 3.5   # just before it blows


var vent_robot
var robot_hp := 0
var tesla_node
var vent_mech
var vent_node
var vent_launched := false


func _start(index: int) -> void:
	profile.data = profile.defaults()
	profile.data.stages_unlocked = 25
	profile.current_stage = index
	t = 0
	game = load("res://main.tscn").instantiate()
	root.add_child(game)


# ---------------------------------------------------------------- stage 23 (index 13), start to end

func _docks() -> void:
	if t == 20:
		var cfg = load("res://scripts/config.gd")
		print("SUNKEN STATION: street %d long, camera to %d, %d fight zones" % [cfg.stage_width, game.camera.limit_right, game.waves.size()])
		if cfg.stage_width != 8000.0 or game.camera.limit_right != 8000:
			problems.append("the long stage is not 8000 long")
		_shot("trench_start")
	if t == 60:
		_vent_check()
	if t > 60 and t < 90 and vent_robot != null and vent_robot.hp >= robot_hp:
		vent_robot.position = tesla_node.position + Vector2(8.0, 0.0)   # (keep it touching the anemone)
	if t > 60 and t < 90 and vent_mech != null and vent_mech.height > 40.0:
		vent_launched = true
	if t == 89 and vent_robot != null:
		_shot("trench_vent")
		print("  sea vent: mech thrown up %s; anemone: robot health %d -> %d" % [vent_launched, robot_hp, vent_robot.hp])
		if not vent_launched or vent_robot.hp >= robot_hp:
			problems.append("the sea vent did not throw the mech up, or the anemone did not sting the robot")
		game.alive.erase(vent_robot)
		vent_robot.queue_free()
		vent_robot = null
	if t < 90 or t > 4000:
		if t == 4001:
			problems.append("stage 23 did not finish in time (zones done %d)" % zones_done)
			_to_kaiju()
		return
	if game.finished:
		print("  zones done %d, mini-boss seen %s, boss %s" % [zones_done, saw_mini, game.boss.boss_id if game.boss else "?"])
		if zones_done < 7 or not saw_mini:
			problems.append("stage 23 skipped a fight (%d zones, mini-boss %s)" % [zones_done, saw_mini])
		_to_kaiju()
		return
	if game.in_wave:
		if game.boss_started:
			if is_instance_valid(game.boss) and game.boss.state != game.boss.State.INTRO and game.boss.state != game.boss.State.DEAD:
				if t % 120 == 0:
					_shot("trench_boss")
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
						_shot("trench_mini")
					e.take_hit(99999, 1.0, false)
			elif e.can_be_hit() and t % 10 == 0:
				e.take_hit(999, 1.0, true)
		return
	# walk on to the next fight (or the boss)
	var goal: float = game.waves[game.wave_index].x + 30.0 if game.wave_index < game.waves.size() else Stages.boss_x(22) + 40.0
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
	_start(24)


# ---------------------------------------------------------------- the kaiju

var kaiju
var hp0 := 0


func _kaiju() -> void:
	match t:
		20:
			game.in_wave = false
			game.wave_index = game.waves.size()
			for p in game.players:
				p.position = Vector2(Stages.boss_x(24) + 40.0, 580.0)
		40:
			kaiju = game.boss
			if kaiju == null or not kaiju.has_method("_exposed"):
				problems.append("The Abyss's boss is not the kaiju")
				_finish()
				return
			print("TIDEFANG arrives: health %d" % kaiju.max_hp)
	if t == 3700:
		if not game.finished:
			problems.append("beating the kaiju did not finish the stage")
		_finish()
		return
	if kaiju == null or not is_instance_valid(kaiju):
		return
	if kaiju.state == kaiju.State.ACT:
		attacks[kaiju.attack] = true
	if t == 1500:
		_shot("tide")
	if t == 3000:
		print("  kaiju used: ", ", ".join(attacks.keys()))
		for a in ["breath", "claw", "stomp", "tail", "erupt"]:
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
	if t == 3012:
		kaiju.exposed_timer = 2.0
	if t == 3020:
		_shot("tide_weak")   # (the chest plates open, the core glows)
	if t == 3300:
		_shot("tide_angry")
		kaiju.exposed_timer = 9.0
		kaiju.take_hit(99999, 1.0, false)


func _finish() -> void:
	print("PROBLEMS: ", problems if not problems.is_empty() else "none")
	quit(1 if not problems.is_empty() else 0)


func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png(shots.path_join(name + ".png"))
