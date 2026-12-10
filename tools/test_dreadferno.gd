extends SceneTree
## Checks DREADFERNO, the Riftborn kaiju ally, on a throwaway profile (never the real saves):
## - it stays locked (no RECRUIT, no code) until the rift under the Lost Temple is found,
##   then joins for free,
## - its long flaming claws reach a robot a mech's fists can't, and set it on fire,
## - its fire breath (FIRE) burns a robot down the lane,
## - the DREAD BEAM special charges, roars across the screen and the next lane, then ends,
## - player 2 can be Dreadferno too, and the Hangar / Team Hangar show it.
##   godot --headless --path . --fixed-fps 60 --quit-after 2400 -s tools/test_dreadferno.gd
## Without --headless (and with --rendering-driver opengl3) it also saves screenshots:
## pass a folder after "--", e.g.  -- C:/temp/shots

var frames := 0
var game
var player
var shots := ""
var problems: Array = []
var robots: Array = []
var t0 := 0
var step := 0


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		var args := OS.get_cmdline_user_args()
		shots = args[0] if args.size() > 0 else ""
		profile.testing = true
		profile.data = profile.defaults()
		# ---- locked until the rift is found
		if profile.rift_found():
			problems.append("a new save has already found the rift")
		if profile.buy_block_reason("dreadferno") == "":
			problems.append("Dreadferno can be recruited before the rift is found")
		if profile.buy_mech("dreadferno"):
			problems.append("buy_mech recruited Dreadferno before the rift")
		var msg: String = profile.redeem_code("dreadferno")
		print("code before the rift: ", msg)
		if profile.owns("dreadferno"):
			problems.append("the DREADFERNO code worked before the rift")
		# ---- the Lost Temple is cleared: the rift is found
		profile.stage_cleared(11)
		if not profile.rift_found():
			problems.append("clearing the Lost Temple did not find the rift")
		if profile.buy_block_reason("dreadferno") != "":
			problems.append("still blocked after the rift: " + profile.buy_block_reason("dreadferno"))
		var gold: int = profile.data.gold
		if not profile.buy_mech("dreadferno"):
			problems.append("could not recruit Dreadferno after the rift")
		if profile.data.gold != gold:
			problems.append("recruiting Dreadferno cost gold")
		print("code after joining: ", profile.redeem_code("DREADFERNO"))
		profile.select_mech("dreadferno")
		profile.data.p2_selected = "dreadferno"
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames < 30:
		return false
	if frames == 30:
		player = game.player
		if player.mech_id != "dreadferno" or not player.creature:
			problems.append("the stage did not start with Dreadferno (%s)" % player.mech_id)
		if player.current_gun() != "dread_breath":
			problems.append("Dreadferno's gun is %s, not its fire breath" % player.current_gun())
		t0 = frames + 1
		return false
	for e in get_nodes_in_group("enemies"):
		if not (e in robots):
			e.queue_free()    # the stage's own robots would get in the way
	for p in get_nodes_in_group("pickups"):
		p.queue_free()
	if is_instance_valid(player):
		player.hp = player.max_hp
		player.hurt_timer = 0.0
		player.knock_speed = 0.0
		player.mouse_aim = Vector2.ZERO
		if not player.beaming():
			player.position = Vector2(700.0, 580.0)
			player.facing = 1.0
		player.aim_dir = Vector2(1.0, 0.0)
		player.move_dir = Vector2.ZERO
	var f := frames - t0
	match step:
		0:
			# ---- the claws: a robot 230 away (a mech's fists reach about 145)
			if f == 0:
				_clear()
				robots = [_robot(Vector2(930.0, 580.0))]
			player.fire_cooldown = 1.0
			if f in [2, 30, 58]:
				player.try_attack()
			if f == 40:
				_shot("dread_claws")
			if f == 90:
				var r = robots[0]
				if is_instance_valid(r) and r.hp >= r.max_hp:
					problems.append("the claws did not reach a robot 230 away")
				elif is_instance_valid(r) and r.burn_timer <= 0.0:
					problems.append("the claws did not set the robot on fire")
				print("claws: robot hp %s" % _hp(r))
				_next()
		1:
			# ---- the fire breath: a robot 480 away, in the same lane
			if f == 0:
				_clear()
				robots = [_robot(Vector2(1180.0, 580.0))]
				player.heat.clear()
				player.overheated.clear()
				player.fire_cooldown = 0.0
			if f < 60:
				player.try_fire()
			if f == 20:
				_shot("dread_breath")
				if not player.breath_show > 0.0:
					problems.append("the jaws did not open for the breath")
			if f == 90:
				var r = robots[0]
				if is_instance_valid(r) and r.hp >= r.max_hp:
					problems.append("the fire breath did not reach a robot 480 away")
				print("breath: robot hp %s, heat %d" % [_hp(r), player.gun_heat("dread_breath")])
				_next()
		2:
			# ---- the DREAD BEAM: a robot 1000 away in the next lane
			if f == 0:
				_clear()
				robots = [_robot(Vector2(1700.0, 580.0 + 50.0)), _robot(Vector2(1300.0, 580.0 + 200.0))]
				player.energy = 100
				player.special_cooldown = 0.0
				player.try_special()
				if not player.beaming():
					problems.append("the special did not start the Dread Beam")
			if f == 50:
				_shot("dread_beam")
				if player.beam_timer <= 0.0:
					problems.append("the beam was not roaring 0.8 s after the special")
			if f == 160:
				if player.beaming():
					problems.append("the beam did not stop")
				var near = robots[0]
				if is_instance_valid(near) and near.hp >= near.max_hp:
					problems.append("the beam did not reach the robot 1000 away in the next lane")
				var far = robots[1]
				if is_instance_valid(far) and far.hp < far.max_hp:
					problems.append("the beam hit a robot four lanes away")
				print("beam: next-lane robot hp %s, far-lane robot hp %s" % [_hp(near), _hp(far)])
				_next()
		3:
			# ---- player 2 joins as Dreadferno too
			if f == 0:
				_clear()
				game._join_p2()
			if f == 20:
				if game.players.size() < 2 or not game.players[1].creature:
					problems.append("player 2 did not join as Dreadferno")
				_next()
		4:
			# ---- the Hangar and the Team Hangar
			if f == 0:
				game.queue_free()
				profile.in_session = true
				profile.data.daily_last = profile.today()   # no daily-reward pop-up over the screenshots
				var menu = load("res://menu.tscn").instantiate()
				root.add_child(menu)
				set_meta("menu", menu)
			if f == 10:
				var menu = get_meta("menu")
				menu.hangar_pick = "dreadferno"
				menu.show_hangar()
			if f == 20:
				_shot("hangar")
				profile.data.players = 2
				get_meta("menu").show_team_hangar()
			if f == 30:
				_shot("team_hangar")
				print("PROBLEMS: ", problems if not problems.is_empty() else "none")
				quit()
	return false


func _next() -> void:
	step += 1
	t0 = frames + 1


func _clear() -> void:
	for r in robots:
		if is_instance_valid(r):
			r.queue_free()
	robots.clear()


func _robot(at: Vector2):
	var e = load("res://scripts/enemy.gd").new()
	e.kind = "heavy"
	e.position = at
	e.entered = true
	game.world.add_child(e)
	e.set_physics_process(false)    # stand still so the test is the same every time
	return e


func _hp(r) -> String:
	return "gone" if not is_instance_valid(r) else "%d/%d" % [r.hp, r.max_hp]


func _shot(n: String) -> void:
	if shots == "":
		return
	await process_frame
	root.get_texture().get_image().save_png(shots + "/" + n + ".png")
