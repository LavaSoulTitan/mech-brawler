extends SceneTree
## Checks the gun feel pass and the melee weapons on a throwaway profile (never the
## real saves): every gun fires (kick, flash, casings, smoke, impacts) and every melee
## weapon swings its 3-hit combo and its finisher into robots, without script errors.
##   godot --headless --path . --fixed-fps 60 --quit-after 4000 -s tools/test_weapons.gd
## Without --headless (and with --rendering-driver opengl3) it also saves screenshots:
## pass a folder after "--", e.g.  -- C:/temp/shots

var frames := 0
var game
var player
var shots := ""
var problems: Array = []
var guns: Array = []
var melees: Array = []
var step := 0
var t0 := 0
var robots: Array = []
var worst_debris := 0


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		var W = load("res://scripts/weapons.gd")
		guns = W.collection_order() + ["spread", "rocket"]
		melees = W.MELEE_LOOT.duplicate()
		profile.data.melee_owned = melees.duplicate()
		profile.data.melee = melees[0]
		var args := OS.get_cmdline_user_args()
		shots = args[0] if args.size() > 0 else ""
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames == 30:
		player = game.player
		if player.melee != melees[0]:
			problems.append("the equipped melee weapon did not reach the mech (%s)" % player.melee)
		player.hp = 9999
		player.max_hp = 9999
		t0 = frames
	if frames < 30:
		return false
	worst_debris = maxi(worst_debris, get_node_count_in_group("debris"))
	if is_instance_valid(player):
		for p in get_nodes_in_group("pickups"):
			p.queue_free()   # the street pipe would take over from the melee weapon
		for e in get_nodes_in_group("enemies"):
			if not (e in robots):
				e.queue_free()   # robots from the stage's own fight zones would get in the way
		# keep the mech planted, facing right, whatever the real mouse / keyboard do
		player.hp = 9999
		player.hurt_timer = 0.0
		player.knock_speed = 0.0
		player.position = Vector2(700.0, 580.0)
		player.facing = 1.0
		player.move_dir = Vector2.ZERO
		player.aim_dir = Vector2(1.0, 0.0)
		player.mouse_aim = Vector2.ZERO

	# ---- part 1: every gun, 40 frames of fire each, with two robots to hit
	if step < guns.size():
		var f := frames - t0
		if f == 0:
			_clear_robots()
			player.pickup_gun = ""
			player.slots = [guns[step], ""]
			player.active_slot = 0
			player.heat.clear()
			player.overheated.clear()
			player.fire_cooldown = 0.0
			set_meta("kicked", false)
			set_meta("flashed", false)
			if guns[step] in ["spread", "rocket"]:
				player.give_weapon(guns[step])
			player.position = Vector2(700.0, 580.0)
			player.facing = 1.0
			robots = [_robot(Vector2(900.0, 580.0)), _robot(Vector2(1000.0, 580.0))]
		if f > 0 and f < 40:
			player.try_fire()
			if player.gun_kick > 0.0:
				set_meta("kicked", true)
			if player.muzzle_flash > 0.0:
				set_meta("flashed", true)
			if f == 2:
				_shot("gun_" + guns[step])
		if f == 40:
			if not get_meta("kicked"):
				problems.append("%s: no barrel kick" % guns[step])
			if not get_meta("flashed"):
				problems.append("%s: no muzzle flash" % guns[step])
			var hurt := 0
			for r in robots:
				if not is_instance_valid(r) or r.hp < r.max_hp:
					hurt += 1
			if hurt == 0:
				problems.append("%s: hit nothing" % guns[step])
			step += 1
			t0 = frames + 1
		return false

	# ---- part 2: every melee weapon, a full 3-hit combo into three robots
	# (one in front, one a lane away, one behind)
	var m := step - guns.size()
	if m < melees.size():
		var f := frames - t0
		if f == 0:
			_clear_robots()
			player.melee = melees[m]
			player.pipe_hits = 0
			player.pickup_gun = ""
			player.slots = ["blaster", ""]
			player.attacking = false
			player.combo_timer = 0.0
			player.position = Vector2(700.0, 580.0)
			player.facing = 1.0
			player.move_dir = Vector2.ZERO
			robots = [_robot(Vector2(760.0, 580.0)), _robot(Vector2(760.0, 580.0 + 55.0)), _robot(Vector2(640.0, 580.0))]
		player.fire_cooldown = 1.0   # no gunfire in the melee part (a real mouse over the window can aim)
		if f in [2, 30, 58]:
			player.try_attack()
		if f == 66:
			_shot("melee_" + melees[m])
		if f == 110:
			var front = robots[0]
			if is_instance_valid(front) and front.hp >= front.max_hp:
				problems.append("%s: did not hurt the robot in front" % melees[m])
			var side = robots[1]
			var side_hit: bool = not is_instance_valid(side) or side.hp < side.max_hp
			var wide: bool = load("res://scripts/weapons.gd").MELEE[melees[m]].get("wide", false)
			var quake: bool = melees[m] in ["quake_hammer", "shock_baton"]   # the quake and the chain zap reach further
			if side_hit != (wide or quake):
				problems.append("%s: next-lane robot hit = %s (expected %s)" % [melees[m], side_hit, wide or quake])
			print("%-14s front hp %s  side hp %s  behind hp %s" % [melees[m], _hp(robots[0]), _hp(robots[1]), _hp(robots[2])])
			step += 1
			t0 = frames + 1
		return false

	# ---- part 3: the Armoury's MELEE tab and equipping from it
	var f3 := frames - t0
	if f3 == 0:
		_clear_robots()
		game.queue_free()
		profile.data.melee = ""
		var menu = load("res://menu.tscn").instantiate()
		profile.in_session = true
		root.add_child(menu)
		set_meta("menu", menu)
	elif f3 == 10:
		var menu = get_meta("menu")
		menu.armoury_tab = "melee"
		menu.show_armoury()
	elif f3 == 20:
		var menu = get_meta("menu")
		_shot("armoury_melee")
		var eq := _buttons(menu).filter(func(b): return b.text == "EQUIP")
		if eq.is_empty():
			problems.append("no EQUIP button on the MELEE tab")
		else:
			eq[0].pressed.emit()
	elif f3 == 30:
		if profile.data.melee == "":
			problems.append("EQUIP on the MELEE tab did not equip")
		print("equipped from the Armoury: ", profile.data.melee)
		print("most debris at once: ", worst_debris, " (cap ", load("res://scripts/config.gd").MAX_DEBRIS, ")")
		print("PROBLEMS: ", problems if not problems.is_empty() else "none")
		quit()
	return false


func _robot(at: Vector2):
	var e = load("res://scripts/enemy.gd").new()
	e.kind = "heavy"
	e.position = at
	e.entered = true
	game.world.add_child(e)
	e.set_physics_process(false)    # stand still so the test is the same every time
	return e


func _clear_robots() -> void:
	for r in robots:
		if is_instance_valid(r):
			r.queue_free()
	robots.clear()
	for e in get_nodes_in_group("enemies"):
		e.queue_free()


func _hp(r) -> String:
	return "gone" if not is_instance_valid(r) else "%d/%d" % [r.hp, r.max_hp]


func _buttons(node: Node) -> Array:
	var out := []
	for c in node.get_children():
		if c is Button and c.is_visible_in_tree() and not c.is_queued_for_deletion():
			out.append(c)
		out.append_array(_buttons(c))
	return out


func _shot(n: String) -> void:
	if shots == "":
		return
	await process_frame
	root.get_texture().get_image().save_png(shots + "/" + n + ".png")
