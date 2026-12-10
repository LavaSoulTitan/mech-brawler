extends SceneTree
## Checks INFERNO (the Mythical mech) and the INFERNO RACK (the Mythical gun) on a
## throwaway profile (never the real saves):
##  - buying it (price, level), codes refuse it, its sheet and double jump,
##  - the FIRE WAVE hits robots all round it (behind, other lanes), 2 uses, then it
##    does NOT come back with time, only with damage dealt by Inferno weapons,
##  - the full set (Inferno Blade + Inferno Beam) doubles the damage,
##  - the Inferno Rack fires flaming missiles, feeds the recharge, and can come out of a loot box.
##   godot --headless --path . --fixed-fps 60 --quit-after 3000 -s tools/test_inferno.gd

var frames := 0
var game
var player
var problems: Array = []
var robots: Array = []
var t0 := 0
var step := 0
var Mechs


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		Mechs = load("res://scripts/mechs.gd")
		profile.testing = true
		profile.data = profile.defaults()
		# the shop: too poor and too low first, then rich enough at level 10
		if profile.buy_block_reason("inferno") == "":
			problems.append("Inferno could be bought by a new player")
		profile.data.level = 10
		profile.data.gold = 30000
		profile.data.iron = 10000
		profile.data.titanium = 999
		if profile.buy_block_reason("inferno") == "":
			problems.append("Inferno could be bought without 1000 titanium")
		profile.data.titanium = 1000
		if not profile.buy_mech("inferno"):
			problems.append("Inferno could not be bought with 30000 gold, 10000 iron, 1000 titanium")
		if profile.data.gold != 0 or profile.data.iron != 0 or profile.data.titanium != 0:
			problems.append("buying Inferno took the wrong price")
		if not profile.redeem_code("INFERNO").begins_with("Mythical"):
			problems.append("the INFERNO code was not refused")
		profile.data.selected = "inferno"
		profile.data.weapons = ["blaster", "inferno_beam", "inferno_rack"]
		profile.data.primary = "inferno_beam"
		profile.data.secondary = "inferno_rack"
		profile.data.melee_owned = ["inferno_blade"]
		profile.data.melee = "inferno_blade"
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames < 30:
		return false
	if frames == 30:
		player = game.player
		if player.mech_id != "inferno" or player.sheet != "mech_inferno":
			problems.append("the stage did not start with Inferno (%s)" % player.mech_id)
		if not player.can_double_jump:
			problems.append("Inferno can't double jump")
		if load("res://scripts/sprites.gd")._texture("mech_inferno") == null:
			problems.append("art/mech_inferno.png did not load")
		if not player.inferno_set():
			problems.append("blade + beam did not count as the full Inferno set")
		if player.inferno_charges != 2 or not player.special_ready():
			problems.append("the fire wave did not start with 2 uses")
		t0 = frames
	for e in get_nodes_in_group("enemies"):
		if not (e in robots):
			e.queue_free()
	for p in get_nodes_in_group("pickups"):
		p.queue_free()
	player.hp = 9999
	player.hurt_timer = 0.0
	player.knock_speed = 0.0
	player.position = Vector2(700.0, 580.0)
	player.facing = 1.0
	player.move_dir = Vector2.ZERO
	player.aim_dir = Vector2(1.0, 0.0)
	player.mouse_aim = Vector2.ZERO
	var f := frames - t0

	match step:
		0:   # fire wave 1: robots in front, behind, and in another lane all get hit for 12 x 2
			if f == 0:
				_clear()
				robots.append(_robot(Vector2(900.0, 580.0)))
				robots.append(_robot(Vector2(480.0, 580.0)))
				robots.append(_robot(Vector2(760.0, 460.0)))
				robots.append(_robot(Vector2(1600.0, 580.0)))   # far away: safe
			if f == 2:
				player.try_special()
				var want: int = Mechs.INFERNO_BURST_DAMAGE * Mechs.INFERNO_SET_MULT
				for k in 3:
					if robots[k].hp != 1000 - want:
						problems.append("fire wave robot %d took %d, not %d" % [k, 1000 - robots[k].hp, want])
				if robots[3].hp != 1000:
					problems.append("the fire wave reached a robot far away")
				if player.inferno_charges != 1:
					problems.append("one fire wave did not use one charge (%d)" % player.inferno_charges)
				player.try_special()   # straight away: blocked by the short gap
				if player.inferno_charges != 1:
					problems.append("the second wave went off with no gap")
			if f == 60:
				player.try_special()
				if player.inferno_charges != 0 or player.special_ready():
					problems.append("two waves did not empty it")
			if f == 400:
				if player.special_ready():
					problems.append("the fire wave came back with time")
				player.add_energy(100)
				if player.special_ready():
					problems.append("energy recharged the fire wave")
				_next()
		1:   # the Inferno Beam's damage fills the recharge (and does double damage)
			if f == 0:
				_clear()
				robots.append(_robot(Vector2(860.0, 580.0)))
				player.select_slot(0)
			player.heat.clear()
			player.overheated.clear()
			player.try_fire()
			if player.inferno_charges == 2:
				print("  beam recharged the fire wave after %d frames (robot took %d)" % [f, 1000 - robots[0].hp])
				_next()
			elif f > 600:
				problems.append("the Inferno Beam never recharged the fire wave (fuel %d)" % player.inferno_fuel)
				_next()
		2:   # the Inferno Rack: flaming missiles, damage 5 (no set bonus: the beam is not equipped), recharge
			if f == 0:
				_clear()
				robots.append(_robot(Vector2(860.0, 580.0)))
				player.slots = ["inferno_rack", "blaster"]
				player.active_slot = 0
				if player.inferno_set():
					problems.append("the full set still counted without the Inferno Beam")
			if f == 20:   # (after the beam's last pulses have landed)
				player.inferno_charges = 0
				player.inferno_fuel = 0
				robots[0].hp = 1000
			if f < 20:
				return false
			player.heat.clear()
			player.overheated.clear()
			player.try_fire()
			if f == 60:
				var dealt: int = 1000 - robots[0].hp
				print("  Inferno Rack: %d damage in 40 frames" % dealt)
				if dealt <= 0 or dealt % 5 != 0:
					problems.append("Inferno Rack missiles did %d damage (expected steps of 5)" % dealt)
				if player.inferno_fuel != dealt and player.inferno_charges == 0:
					problems.append("Inferno Rack damage did not feed the recharge (%d of %d)" % [player.inferno_fuel, dealt])
				_next()
		3:   # punches with the Inferno Blade feed it too; plain fists don't
			if f == 0:
				_clear()
				robots.append(_robot(Vector2(760.0, 580.0)))
				player.inferno_charges = 0
				player.inferno_fuel = 0
			if f == 5:
				player.try_attack()
			if f == 40:
				if player.inferno_fuel <= 0:
					problems.append("an Inferno Blade hit did not feed the recharge")
				player.melee = ""
				player.inferno_fuel = 0
				player.try_attack()
			if f == 80:
				if player.inferno_fuel != 0:
					problems.append("a bare fist fed the recharge")
				_next()
		4:   # loot boxes can give the Inferno Rack (rarely), lucky boxes more often
			var W = load("res://scripts/weapons.gd")
			var n := 0
			var lucky := 0
			for i in 40000:
				if W.roll_loot() == "inferno_rack":
					n += 1
				if W.roll_loot(W.LUCKY) == "inferno_rack":
					lucky += 1
			print("  Inferno Rack from 40000 boxes: %d normal, %d lucky" % [n, lucky])
			if n == 0 or lucky <= n:
				problems.append("loot odds for the Inferno Rack look wrong (%d / %d)" % [n, lucky])
			_finish()
	return false


func _next() -> void:
	step += 1
	t0 = frames + 1


func _finish() -> void:
	if problems.is_empty():
		print("INFERNO TEST PASSED")
	else:
		print("INFERNO TEST FAILED:")
		for p in problems:
			print("  - ", p)
	quit()


func _robot(at: Vector2):
	var e = load("res://scripts/enemy.gd").new()
	e.kind = "heavy"
	e.position = at
	e.entered = true
	game.world.add_child(e)
	e.set_physics_process(false)
	e.hp = 1000
	e.max_hp = 1000
	return e


func _clear() -> void:
	for r in robots:
		if is_instance_valid(r):
			r.queue_free()
	robots.clear()
