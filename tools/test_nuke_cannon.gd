extends SceneTree
## Checks the NUCLEAR CANNON (the designer's Mythical gun), on a throwaway profile
## (never the real saves):
##  - one shot finishes the first boss (WRECKER-01) from full health, and would on hard
##    mode and in 2-player co-op too,
##  - the blast knocks down robots near it (other lanes close by too) but not far away,
##    and never hurts the mech,
##  - it fires only once every 1.5 seconds and never overheats,
##  - each shot uses a nuke core; with none left it fires a weaker blast; the gun brings
##    Weapons.CORE_START cores and the Armoury sells packs,
##  - it is a Mythical: in loot boxes, on the Mythical meter and for sale in the Armoury.
##   godot --headless --path . --fixed-fps 60 --quit-after 2400 -s tools/test_nuke_cannon.gd

var frames := 0
var game
var player
var problems: Array = []
var things: Array = []
var t0 := 0
var step := 0
var blasts: Array = []
var player_hp := 0
var base := 0


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.weapons = ["blaster", "nuke_cannon"]
		profile.data.primary = "nuke_cannon"
		profile.data.secondary = "blaster"
		profile.data.cores = 50
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames < 30:
		return false
	if frames == 30:
		player = game.player
		t0 = frames
	for e in get_nodes_in_group("enemies"):
		if not (e in things):
			e.queue_free()
	for p in get_nodes_in_group("pickups"):
		p.queue_free()
	player.hurt_timer = 0.0
	player.knock_speed = 0.0
	player.position = Vector2(700.0, 580.0)
	player.facing = 1.0
	player.move_dir = Vector2.ZERO
	player.aim_dir = Vector2(1.0, 0.0)
	player.mouse_aim = Vector2.ZERO
	for n in game.world.get_children():
		if n.get_script() == game.NukeBlast and not (n in blasts):
			blasts.append(n)
	var f := frames - t0

	match step:
		0:   # one shot finishes the first boss
			if f == 0:
				_clear()
				player.fire_cooldown = 0.0
				player.hp = player.max_hp
				player_hp = player.hp
				var b = game._make_boss("wrecker")
				b.position = Vector2(1000.0, 580.0)
				game.world.add_child(b)
				b.state = b.State.CHOOSE   # (skip its entrance)
				b.set_physics_process(false)   # (stand still for the test)
				things.append(b)
				player.slots = ["nuke_cannon", "blaster"]
				player.active_slot = 0
			if f == 2:
				print("  first boss health: %d" % things[0].max_hp)
				player.try_fire()
			if f > 2 and f < 120 and things[0].hp <= 0:
				print("  boss down %d frames after the shot" % (f - 2))
				var Stages = load("res://scripts/stages.gd")
				var worst := int(ceil(things[0].max_hp * Stages.HARD_BOSS_HP))
				var coop := int(ceil(things[0].max_hp * game.COOP_HEALTH))
				print("  first boss on hard: %d, in co-op: %d, blast: %d" % [worst, coop, game.NUKE_DIRECT])
				if worst > game.NUKE_DIRECT or coop > game.NUKE_DIRECT:
					problems.append("one shot would not finish the first boss on hard mode or in co-op")
				_next()
			elif f >= 120:
				problems.append("one shot did not finish the first boss (health %d of %d)" % [things[0].hp, things[0].max_hp])
				_next()
		1:   # the blast: knocks down robots nearby, not far ones, never the mech
			if f == 0:
				_clear()
				player.fire_cooldown = 0.0
				things.append(_robot("heavy", Vector2(950.0, 580.0), 500))   # the one it hits
				things.append(_robot("grunt", Vector2(1100.0, 660.0), 100))  # near, another lane
				things.append(_robot("grunt", Vector2(1700.0, 580.0), 100))  # far away
				player.hp = player.max_hp
				player_hp = player.hp
			if f == 2:
				player.try_fire()
			if f == 90:
				var hit_hp: int = things[0].hp
				print("  direct hit: 500 -> %d, near robot: 100 -> %d, far robot: 100 -> %d" % [hit_hp, things[1].hp, things[2].hp])
				if hit_hp != 500 - game.NUKE_DIRECT:
					problems.append("the robot it hit took %d, not %d" % [500 - hit_hp, game.NUKE_DIRECT])
				if things[1].hp != 100 - game.NUKE_SPLASH or things[1].state != things[1].State.DOWN:
					problems.append("the blast did not knock down the robot next to it")
				if things[2].hp != 100:
					problems.append("the blast hurt a robot far away")
				if player.hp != player_hp:
					problems.append("the blast hurt the mech")
				_next()
		2:   # once every 1.5 s, never overheats
			if f == 0:
				_clear()
				player.fire_cooldown = 0.0
				base = blasts.size()
				player.heat.clear()
				player.overheated.clear()
			player.try_fire()
			if player.is_overheated("nuke_cannon"):
				problems.append("the Nuclear Cannon overheated")
				_next()
			elif f == 360:
				print("  blasts in 6 s of holding FIRE: %d" % (blasts.size() - base))
				if blasts.size() - base < 4 or blasts.size() - base > 5:
					problems.append("%d shots in 6 s (expected 4 or 5 at one every 1.5 s)" % (blasts.size() - base))
				_next()
		3:   # nuke cores: one a shot; with none left a weaker blast
			if f == 0:
				_clear()
				player.fire_cooldown = 0.0
				profile.data.cores = 1
				things.append(_robot("heavy", Vector2(950.0, 580.0), 500))
				player.try_fire()
				if profile.data.cores != 0:
					problems.append("a shot did not use a nuke core (%d left)" % profile.data.cores)
			if f == 100:
				var full: int = 500 - things[0].hp
				things[0].hp = 500
				things[0].state = things[0].State.WALK   # (its brain is off: stand it back up)
				player.fire_cooldown = 0.0
				player.try_fire()
				if profile.data.cores != 0:
					problems.append("the cores went below zero")
				things[0].set_meta("full", full)
			if f == 200:
				var weak: int = 500 - things[0].hp
				print("  with a core: %d damage, with none: %d" % [things[0].get_meta("full"), weak])
				if things[0].get_meta("full") != game.NUKE_DIRECT:
					problems.append("a shot with a core did %d, not %d" % [things[0].get_meta("full"), game.NUKE_DIRECT])
				if weak != game.NUKE_WEAK_DIRECT:
					problems.append("a shot with no cores did %d, not %d" % [weak, game.NUKE_WEAK_DIRECT])
				_next()
		4:   # getting the gun brings cores; the Armoury sells them
			var L = load("res://scripts/weapons.gd")
			profile.data = profile.defaults()
			if profile.has_core_gun() or profile.buy_cores():
				problems.append("cores can be bought without the gun")
			profile.data.gold = 20000 + L.CORE_PRICE
			profile.data.iron = 400
			profile.data.titanium = 40
			if not profile.buy_gun("nuke_cannon") or profile.data.cores != L.CORE_START:
				problems.append("buying the cannon gave %d cores, not %d" % [profile.data.cores, L.CORE_START])
			if not profile.buy_cores() or profile.data.cores != L.CORE_START + L.CORE_PACK or profile.data.gold != 0:
				problems.append("buying a pack of cores went wrong (%d cores, %d gold)" % [profile.data.cores, profile.data.gold])
			if profile.buy_cores():
				problems.append("cores could be bought with no gold")
			print("  cores after buying the gun and a pack: %d" % profile.data.cores)
			_next()
		5:   # a Mythical like the others
			var L = load("res://scripts/weapons.gd")
			if not ("nuke_cannon" in L.mythicals()):
				problems.append("the Nuclear Cannon is not on the Mythical meter")
			if L.buy_cost("nuke_cannon") != [20000, 400, 40]:
				problems.append("the Nuclear Cannon's Armoury price is %s" % str(L.buy_cost("nuke_cannon")))
			var n := 0
			for i in 40000:
				if L.roll_loot() == "nuke_cannon":
					n += 1
			print("  Nuclear Cannon from 40000 boxes: %d" % n)
			if n == 0:
				problems.append("the Nuclear Cannon never came out of a loot box")
			_finish()
	return false


func _next() -> void:
	step += 1
	t0 = frames + 1


func _finish() -> void:
	if problems.is_empty():
		print("NUCLEAR CANNON TEST PASSED")
	else:
		print("NUCLEAR CANNON TEST FAILED:")
		for p in problems:
			print("  - ", p)
	quit()


func _robot(kind: String, at: Vector2, health: int):
	var e = load("res://scripts/enemy.gd").new()
	e.kind = kind
	e.position = at
	e.entered = true
	game.world.add_child(e)
	e.set_physics_process(false)
	e.hp = health
	e.max_hp = health
	return e


func _clear() -> void:
	for r in things:
		if is_instance_valid(r):
			r.queue_free()
	things.clear()
