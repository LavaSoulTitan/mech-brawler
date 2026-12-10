extends SceneTree
## Checks EMBER ISLES (the Rift War, Act 2) on a throwaway profile (never the real saves):
##  - the 3 long stages are laid out (6 fights, a mini-boss halfway, boss at the end),
##    they are on the map, and the "ember" story scene opens once Glacimaw is beaten
##  - a lava vent throws a mech up (unhurt) and sets a robot on fire
##  - stage 17 (index 16) played through by jumping from fight to fight: every zone,
##    the mini-boss, the boss
##  - SCORCHBACK the fire kaiju (stage 19, index 18): uses all its attacks (with the lava
##    eruption), its armour and weak spot, its phases, and it can be beaten
##   godot --headless --path . --fixed-fps 60 --quit-after 16000 -s tools/test_ember.gd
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
		_start(16)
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
	for i in [16, 17, 18]:
		var st: Dictionary = Stages.STAGES[i]
		var plan: Array = Stages.wave_plan(i, st.waves)
		if Stages.biome(i) != "ember" or Stages.width(i) != 8000.0 or plan.size() != 7 or not plan[3].has("mini"):
			problems.append("%s is not laid out as a long Ember Isles stage" % st.name)
		if world.region_of(i) < 0:
			problems.append("%s is not on the map" % st.name)
		var kinds := {}
		for p in Stages.props_for(i):
			kinds[p[0]] = true
		if not (kinds.has("lavavent") and kinds.has("hut") and kinds.has("basalt")):
			problems.append("%s is missing its island scenery: %s" % [st.name, kinds.keys()])
	if Stages.number(16) != 16 or Stages.next_stage(15) != 16 or Stages.next_stage(18) != 19:
		problems.append("Ember Isles is not next on the route")
	var d: Dictionary = profile.defaults()
	if world.story_open("ember", d):
		problems.append("the Ember Isles story shows too early")
	d.stages_cleared = [15]
	if not world.story_open("ember", d):
		problems.append("the Ember Isles story does not open after Glacimaw")
	var c: Array = Stages.CHALLENGES
	if c.size() != Stages.total():
		problems.append("not every stage has a challenge")


## A lava vent: wait for it to blow, with a mech and a robot standing on it.
func _vent_check() -> void:
	var vent = null
	for p in game.world.get_children():
		if p.get("kind") == "lavavent" and p.has_method("bounce_on"):
			vent = p
			break
	if vent == null:
		problems.append("no lava vent in the stage")
		return
	var mech = game.players[0]
	vent.position = mech.position   # (bring the vent to the mech: the screen is not locked yet)
	var e = game._spawn_enemy("grunt", vent.position + Vector2(10.0, 0.0))
	vent_robot = e
	vent_mech = mech
	vent_node = vent
	vent.clock = 3.5   # just before it blows


var vent_robot
var vent_mech
var vent_node
var vent_launched := false


func _start(index: int) -> void:
	profile.data = profile.defaults()
	profile.data.stages_unlocked = 19
	profile.current_stage = index
	t = 0
	game = load("res://main.tscn").instantiate()
	root.add_child(game)


# ---------------------------------------------------------------- stage 17 (index 13), start to end

func _docks() -> void:
	if t == 20:
		var cfg = load("res://scripts/config.gd")
		print("ASHFALL SHORE: street %d long, camera to %d, %d fight zones" % [cfg.stage_width, game.camera.limit_right, game.waves.size()])
		if cfg.stage_width != 8000.0 or game.camera.limit_right != 8000:
			problems.append("the long stage is not 8000 long")
		_shot("ember_start")
	if t == 60:
		_vent_check()
	if t > 60 and t < 90 and vent_robot != null and vent_robot.burn_timer <= 0.0:
		vent_robot.position = vent_node.position + Vector2(10.0, 0.0)   # (keep it on the vent)
	if t > 60 and t < 90 and vent_mech != null and vent_mech.height > 40.0:
		vent_launched = true
	if t == 89 and vent_robot != null:
		_shot("ember_vent")
		print("  lava vent: mech thrown up %s, robot on fire %s" % [vent_launched, vent_robot.burn_timer > 0.0])
		if not vent_launched or vent_robot.burn_timer <= 0.0:
			problems.append("the lava vent did not throw the mech up and burn the robot")
		game.alive.erase(vent_robot)
		vent_robot.queue_free()
		vent_robot = null
	if t < 90 or t > 4000:
		if t == 4001:
			problems.append("stage 17 did not finish in time (zones done %d)" % zones_done)
			_to_kaiju()
		return
	if game.finished:
		print("  zones done %d, mini-boss seen %s, boss %s" % [zones_done, saw_mini, game.boss.boss_id if game.boss else "?"])
		if zones_done < 7 or not saw_mini:
			problems.append("stage 17 skipped a fight (%d zones, mini-boss %s)" % [zones_done, saw_mini])
		_to_kaiju()
		return
	if game.in_wave:
		if game.boss_started:
			if is_instance_valid(game.boss) and game.boss.state != game.boss.State.INTRO and game.boss.state != game.boss.State.DEAD:
				if t % 120 == 0:
					_shot("ember_boss")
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
						_shot("ember_mini")
					e.take_hit(99999, 1.0, false)
			elif e.can_be_hit() and t % 10 == 0:
				e.take_hit(999, 1.0, true)
		return
	# walk on to the next fight (or the boss)
	var goal: float = game.waves[game.wave_index].x + 30.0 if game.wave_index < game.waves.size() else Stages.boss_x(16) + 40.0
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
	_start(18)


# ---------------------------------------------------------------- the kaiju

var kaiju
var hp0 := 0


func _kaiju() -> void:
	match t:
		20:
			game.in_wave = false
			game.wave_index = game.waves.size()
			for p in game.players:
				p.position = Vector2(Stages.boss_x(18) + 40.0, 580.0)
		40:
			kaiju = game.boss
			if kaiju == null or not kaiju.has_method("_exposed"):
				problems.append("The Caldera's boss is not the kaiju")
				_finish()
				return
			print("SCORCHBACK arrives: health %d" % kaiju.max_hp)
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
		_shot("scorch")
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
		_shot("scorch_weak")   # (the chest plates open, the core glows)
	if t == 3300:
		_shot("scorch_angry")
		kaiju.exposed_timer = 9.0
		kaiju.take_hit(99999, 1.0, false)


func _finish() -> void:
	print("PROBLEMS: ", problems if not problems.is_empty() else "none")
	quit(1 if not problems.is_empty() else 0)


func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png(shots.path_join(name + ".png"))
