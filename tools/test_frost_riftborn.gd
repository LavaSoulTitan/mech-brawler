extends SceneTree
## Checks the new top-end gear and the two new friendly Riftborn, on a throwaway profile
## (never the real saves):
## - Shivertail is locked until GLACIER RIFT is cleared, Voltwing until EYE OF THE STORM,
## - FREEZE: a frozen robot does nothing; the next hit shatters it for extra damage; it
##   can't be frozen again straight away. A boss gets frostbite instead,
## - the GLACIER FANG freezes what it hits; Glacior + Glacier Fang = the Frozen Set,
## - the RIFTCLEAVER's third swing opens a mini rift that pulls a robot in and slams it,
## - Glacior's BLIZZARD freezes every robot on screen,
## - Shivertail: frost breath, BLIZZARD DASH freezes the robots it races past,
## - Voltwing: holding JUMP glides, LIGHTNING SPIT, the THUNDER DIVE knocks robots down.
##   godot --headless --path . --fixed-fps 60 --quit-after 3000 -s tools/test_frost_riftborn.gd

var frames := 0
var game
var player
var problems: Array = []
var robots: Array = []
var t0 := 0
var step := 0
var note := {}


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		_check_unlocks(profile)
		profile.data.level = 10
		profile.data.owned.append("glacior")
		profile.data.weapons.append("glacier_fang")
		profile.select_mech("glacior")
		profile.equip("primary", "glacier_fang")
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames < 30:
		return false
	if frames == 30:
		player = game.player
		t0 = frames + 1
		return false
	for e in get_nodes_in_group("enemies"):
		if not (e in robots):
			e.queue_free()
	for p in get_nodes_in_group("pickups"):
		p.queue_free()
	if is_instance_valid(player):
		player.hp = player.max_hp
		player.hurt_timer = 0.0
		player.knock_speed = 0.0
		player.mouse_aim = Vector2.ZERO
		player.aim_dir = Vector2(1.0, 0.0)
		player.move_dir = Vector2.ZERO
		if not (step in [4, 6, 7]):
			player.position = Vector2(700.0, 580.0)
			player.facing = 1.0
	var f := frames - t0
	match step:
		0:
			# ---- freeze and shatter on a robot
			if f == 0:
				robots = [_robot(Vector2(1100.0, 580.0), true)]
				var r = robots[0]
				r.freeze(2.0)
				if r.frozen <= 0.0:
					problems.append("freeze() did not freeze a robot")
				note.x = r.position.x
			if f == 30:
				var r = robots[0]
				if absf(r.position.x - note.x) > 1.0:
					problems.append("a frozen robot moved")
				var hp0: int = r.hp
				r.take_shot(1, 1.0, 0.0)
				var lost: int = hp0 - r.hp
				print("shatter: a 1-damage shot did %d" % lost)
				if lost < 1 + 8:
					problems.append("a frozen robot did not shatter for extra damage (%d)" % lost)
				if r.frozen > 0.0:
					problems.append("still frozen after shattering")
				r.freeze(2.0)
				if r.frozen > 0.0:
					problems.append("re-frozen straight after shattering")
			if f == 40:
				# a boss: frostbite, not frozen
				var boss = game._make_boss("wrecker")
				boss.position = Vector2(1100.0, 600.0)
				game.world.add_child(boss)
				boss.set_physics_process(false)
				boss.state = boss.State.CHOOSE
				var hp0: int = boss.hp
				boss.freeze(2.0)
				print("boss frostbite: %d" % (hp0 - boss.hp))
				if boss.hp >= hp0:
					problems.append("freezing a boss did no frostbite")
				boss.queue_free()
				_next()
		1:
			# ---- the Glacier Fang (Glacior with it = the Frozen Set)
			if f == 0:
				_clear()
				robots = [_robot(Vector2(1150.0, 580.0), false)]
				if player.mech_id != "glacior" or player.current_gun() != "glacier_fang":
					problems.append("stage did not start as Glacior with the Glacier Fang (%s, %s)" % [player.mech_id, player.current_gun()])
				if not player.glacior_set():
					problems.append("Glacior + Glacier Fang is not the Frozen Set")
				if player.set_mult() < 2:
					problems.append("the Frozen Set does not double damage")
				player.fire_cooldown = 0.0
			if f < 12:
				player.try_fire()
			if f == 50:
				var r = robots[0]
				print("glacier fang: robot %s frozen %.2f" % [_hp(r), r.frozen if is_instance_valid(r) else -1.0])
				if is_instance_valid(r) and r.hp >= r.max_hp:
					problems.append("the Glacier Fang did not hurt the robot")
				elif is_instance_valid(r) and r.frozen <= 0.0 and r.hp > 0:
					problems.append("the Glacier Fang did not freeze the robot")
				_next()
		2:
			# ---- the Riftcleaver: third swing opens a mini rift
			if f == 0:
				_clear()
				player.setup("rustback", "blaster", "", "riftcleaver")
				robots = [_robot(Vector2(1000.0, 640.0), false)]
				note.y = robots[0].position.y
				player.fire_cooldown = 1.0
			if f in [2, 30, 58]:
				player.try_attack()
			if f == 100:
				var rips := 0
				for n in game.world.get_children():
					if n.get_script() == load("res://scripts/rift_rip.gd"):
						rips += 1
				note.rip = rips
			if f == 75 or f == 80 or f == 85:
				for n in game.world.get_children():
					if n.get_script() == load("res://scripts/rift_rip.gd"):
						note.rip_seen = true
			if f == 150:
				var r = robots[0]
				print("riftcleaver: robot %s, rift seen %s" % [_hp(r), note.get("rip_seen", false)])
				if not note.get("rip_seen", false):
					problems.append("the Riftcleaver finisher opened no rift")
				if is_instance_valid(r) and r.hp >= r.max_hp:
					problems.append("the Riftcleaver did not hurt the robot")
				_next()
		3:
			# ---- Glacior's Blizzard freezes everything on screen
			if f == 0:
				_clear()
				player.setup("glacior", "glacier_fang")
				robots = [_robot(Vector2(1000.0, 520.0), true), _robot(Vector2(400.0, 660.0), true), _robot(Vector2(1300.0, 600.0), true)]
				player.energy = 100
				player.special_cooldown = 0.0
			if f == 2:
				player.try_special()
			if f == 4:
				var n := 0
				for r in robots:
					if is_instance_valid(r) and r.frozen > 0.0:
						n += 1
				print("blizzard froze %d of 3" % n)
				if n < 3:
					problems.append("the Blizzard froze only %d of 3 robots" % n)
				_next()
		4:
			# ---- Shivertail: unlocked mech, frost breath, Blizzard Dash
			if f == 0:
				_clear()
				player.setup("shivertail")
				if player.current_gun() != "frost_breath" or not player.creature:
					problems.append("Shivertail's breath is %s" % player.current_gun())
				robots = [_robot(Vector2(1000.0, 580.0), false)]
				player.heat.clear()
				player.overheated.clear()
				player.fire_cooldown = 0.0
			if f < 50:
				player.try_fire()
			if f == 70:
				var r = robots[0]
				print("frost breath: robot %s" % _hp(r))
				if is_instance_valid(r) and r.hp >= r.max_hp:
					problems.append("the frost breath did not hurt the robot")
				_clear()
				robots = [_robot(Vector2(900.0, 600.0), true)]
				player.energy = 100
				player.special_cooldown = 0.0
				player.try_special()
				if player.ice_dash <= 0.0:
					problems.append("the Blizzard Dash did not start")
			if f > 70 and f < 100 and is_instance_valid(robots[0]) and robots[0].frozen > 0.0:
				note.dash_froze = true
			if f == 100:
				print("blizzard dash froze: %s, x now %.0f" % [note.get("dash_froze", false), player.position.x])
				if not note.get("dash_froze", false):
					problems.append("the Blizzard Dash did not freeze the robot it raced past")
				_next()
		5:
			# ---- Voltwing: lightning spit chains
			if f == 0:
				_clear()
				player.setup("voltwing")
				if player.current_gun() != "volt_breath" or not player.can_glide:
					problems.append("Voltwing is not set up (%s, glide %s)" % [player.current_gun(), player.can_glide])
				robots = [_robot(Vector2(1000.0, 580.0), false), _robot(Vector2(1150.0, 680.0), false)]
				player.heat.clear()
				player.overheated.clear()
				player.fire_cooldown = 0.0
			if f < 30:
				player.try_fire()
			if f == 60:
				print("lightning spit: %s / %s" % [_hp(robots[0]), _hp(robots[1])])
				if is_instance_valid(robots[0]) and robots[0].hp >= robots[0].max_hp:
					problems.append("the lightning spit did not hurt the robot")
				if is_instance_valid(robots[1]) and robots[1].hp >= robots[1].max_hp:
					problems.append("the lightning spit did not chain to the robot in the next lane")
				_next()
		6:
			# ---- Voltwing glides while JUMP is held
			if f == 0:
				_clear()
				player.position = Vector2(700.0, 580.0)
				player.try_jump()
				Input.action_press("jump")
			if f > 30 and f < 80 and player.gliding:
				note.glided = true
			if f == 90:
				Input.action_release("jump")
				print("glided: %s" % note.get("glided", false))
				if not note.get("glided", false):
					problems.append("Voltwing did not glide while JUMP was held")
			if f == 160:
				_next()
		7:
			# ---- the Thunder Dive
			if f == 0:
				_clear()
				player.position = Vector2(700.0, 580.0)
				player.facing = 1.0
				player.height = 0.0
				player.vert_speed = 0.0
				robots = [_robot(Vector2(820.0, 600.0), true)]
				player.energy = 100
				player.special_cooldown = 0.0
				player.try_special()
				if not player.diving:
					problems.append("the Thunder Dive did not launch")
			if f == 200:
				var r = robots[0]
				print("thunder dive: robot %s, diving %s" % [_hp(r), player.diving])
				if player.diving:
					problems.append("still diving after landing")
				if is_instance_valid(r) and r.hp >= r.max_hp:
					problems.append("the Thunder Dive did not hurt the robot")
				_finish()
	return false


func _check_unlocks(profile) -> void:
	for pair in [["shivertail", 15], ["voltwing", 21]]:
		var id: String = pair[0]
		if profile.buy_block_reason(id) == "":
			problems.append("%s can be recruited before its rift" % id)
		profile.redeem_code(id)
		if profile.owns(id):
			problems.append("the %s code worked before its rift" % id.to_upper())
		profile.stage_cleared(pair[1])
		if profile.buy_block_reason(id) != "":
			problems.append("%s still blocked: %s" % [id, profile.buy_block_reason(id)])
		if not profile.buy_mech(id):
			problems.append("could not recruit %s" % id)
	if profile.buy_block_reason("glacior") == "":
		problems.append("Glacior is free on a new save")


func _robot(at: Vector2, still: bool):
	var e = load("res://scripts/enemy.gd").new()
	e.kind = "heavy"
	e.position = at
	e.entered = true
	game.world.add_child(e)
	if not still:
		e.set_physics_process(false)
	else:
		e.speed_mult = 0.0
	e.max_hp = 200
	e.hp = 200
	return e


func _clear() -> void:
	for r in robots:
		if is_instance_valid(r):
			r.queue_free()
	robots = []


func _next() -> void:
	step += 1
	t0 = frames + 1


func _hp(r) -> String:
	return "gone" if not is_instance_valid(r) else "%d/%d" % [r.hp, r.max_hp]


func _finish() -> void:
	if problems.is_empty():
		print("FROST RIFTBORN TEST PASSED")
	else:
		for p in problems:
			print("PROBLEM: ", p)
		print("FROST RIFTBORN TEST FAILED")
	quit()
