extends SceneTree
## Checks the VOID WARPER (the Mythical dark-energy gun) and its rift warp, on a
## throwaway profile (never the real saves):
##  - a warp swallows a robot, it pops out high in the sky, crashes down, takes
##    CRASH_DAMAGE + CRASH_SHARE of its health, burns with purple rift fire, and the
##    crash knocks over a robot next to it in its lane (not one in another lane),
##  - it can't be hit or warped again while it is away, nor straight after,
##  - a flyer can be warped too; a rooted Riftborn and a boss get a void flare instead,
##  - firing the gun does 3 a hit and warps robots now and then,
##  - it can come out of a loot box.
##   godot --headless --path . --fixed-fps 60 --quit-after 3000 -s tools/test_void_warper.gd

var frames := 0
var game
var player
var problems: Array = []
var things: Array = []
var t0 := 0
var step := 0
var W   # rift_warp.gd
var warps := 0
var was_warping := false
var top := 0.0
var dealt := 0


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		W = load("res://scripts/rift_warp.gd")
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.weapons = ["blaster", "void_warper"]
		profile.data.primary = "void_warper"
		profile.data.secondary = "blaster"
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
		0:   # a warp, start to finish
			if f == 0:
				_clear()
				things.append(_robot("heavy", Vector2(1000.0, 580.0), 40))
				things.append(_robot("grunt", Vector2(1060.0, 582.0), 30))    # next to it: knocked over
				things.append(_robot("grunt", Vector2(1000.0, 440.0), 30))    # another lane: safe
				top = 0.0
				if not W.try_warp(things[0], 1.0):
					problems.append("try_warp did nothing to a robot")
				if things[0].warp == null or things[0].can_be_hit():
					problems.append("a warping robot could still be hit")
				if W.try_warp(things[0], 1.0):
					problems.append("a robot could be warped twice at once")
			var r = things[0]
			top = maxf(top, r.height)
			if r.warp == null and f > 2 and f < 200:
				var want: int = 40 - (W.CRASH_DAMAGE + int(ceil(40 * W.CRASH_SHARE)))
				print("  warp: up to %d high, crashed after %d frames, health 40 -> %d" % [top, f, r.hp])
				if top < W.WARP_HEIGHT - 10.0:
					problems.append("the robot only went %d high" % top)
				if r.hp != want:
					problems.append("the crash did %d damage, not %d" % [40 - r.hp, 40 - want])
				if not r.burn_void or r.burn_timer <= 0.0:
					problems.append("the crashed robot is not on purple rift fire")
				if r.state != r.State.DOWN:
					problems.append("the crashed robot was not knocked down")
				if things[1].hp != 30 - W.SPLASH_DAMAGE or things[1].state != things[1].State.DOWN:
					problems.append("the crash did not knock over the robot next to it (%d)" % things[1].hp)
				if things[2].hp != 30:
					problems.append("the crash hurt a robot in another lane")
				r.state = r.State.WALK
				if W.try_warp(r, 1.0):
					problems.append("a robot could be warped again straight after landing")
				_next()
			elif f >= 200:
				problems.append("the warped robot never came down")
				_next()
		1:   # a flyer warps too
			if f == 0:
				_clear()
				var fl = load("res://scripts/riftborn.gd").new()
				fl.kind = "skitterwing"
				fl.position = Vector2(1000.0, 580.0)
				fl.entered = true
				game.world.add_child(fl)
				things.append(fl)
			if f == 3:
				if not W.try_warp(things[0], 1.0) or things[0].warp == null:
					problems.append("a flyer could not be warped")
			if f == 150:
				if is_instance_valid(things[0]) and things[0].warp != null:
					problems.append("a warped flyer never came down")
				_next()
		2:   # rooted Riftborn and a boss: a void flare instead of a warp
			if f == 0:
				_clear()
				var pod = load("res://scripts/riftborn.gd").new()
				pod.kind = "tendrilpod"
				pod.position = Vector2(1000.0, 580.0)
				pod.entered = true
				game.world.add_child(pod)
				things.append(pod)
				var b = game._make_boss("glacimaw")
				b.position = Vector2(1100.0, 560.0)
				game.world.add_child(b)
				b.state = b.State.CHOOSE   # (skip its entrance)
				things.append(b)
			if f == 3:
				for k in 2:
					var e = things[k]
					var hp0: int = e.hp
					if not W.try_warp(e, 1.0):
						problems.append("no void flare on %s" % e.name)
					if e.get("warp") != null:
						problems.append("a %s was warped" % ("rooted pod" if k == 0 else "boss"))
					if e.hp >= hp0:
						problems.append("the void flare did no damage to the %s" % ("pod" if k == 0 else "boss"))
					if not e.burn_void:
						problems.append("the void flare did not set the %s on rift fire" % ("pod" if k == 0 else "boss"))
				_next()
		3:   # firing the gun: 3 a hit, and now and then a warp
			if f == 0:
				_clear()
				things.append(_robot("heavy", Vector2(900.0, 580.0), 100000))
				player.slots = ["void_warper", "blaster"]
				player.active_slot = 0
				warps = 0
				dealt = 0
				was_warping = false
			var r = things[0]
			dealt += 100000 - r.hp
			r.hp = 100000
			if r.warp == null:
				r.state = r.State.WALK    # (its brain is off: stand it back up)
				r.height = 0.0
			elif not was_warping:
				warps += 1
			was_warping = r.warp != null
			player.heat.clear()
			player.overheated.clear()
			player.try_fire()
			if f == 30 and warps == 0 and dealt % 3 != 0:
				problems.append("Void Warper hits did %d damage (expected steps of 3)" % dealt)
			if f == 1200:
				print("  Void Warper: %d damage and %d warps in 20 s" % [dealt, warps])
				if warps < 3:
					problems.append("only %d warps in 20 s of firing" % warps)
				_next()
		4:   # loot boxes can give it
			var L = load("res://scripts/weapons.gd")
			var n := 0
			for i in 40000:
				if L.roll_loot() == "void_warper":
					n += 1
			print("  Void Warper from 40000 boxes: %d" % n)
			if n == 0:
				problems.append("the Void Warper never came out of a loot box")
			_finish()
	return false


func _next() -> void:
	step += 1
	t0 = frames + 1


func _finish() -> void:
	if problems.is_empty():
		print("VOID WARPER TEST PASSED")
	else:
		print("VOID WARPER TEST FAILED:")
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
