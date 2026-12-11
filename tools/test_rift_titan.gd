extends SceneTree
## Checks RIFT TITAN (the second Mythical mech) on a throwaway profile (never the real saves):
##  - buying it (price, level), the code is refused, its sheet, double jump, faster than the Titans,
##  - the RIFT STORM: globs fly up, burst into splodges that home in on robots all round
##    (other lanes, behind), stick, and blow up a second or two later; a robot far away is safe,
##  - with no robots about, the splodges land on the street and still go off (none left over).
##   godot --headless --path . --fixed-fps 60 --quit-after 2400 -s tools/test_rift_titan.gd

var frames := 0
var game
var player
var problems: Array = []
var robots: Array = []
var t0 := 0
var step := 0
var Mechs
var saw_stuck := false
var most_blobs := 0


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		Mechs = load("res://scripts/mechs.gd")
		profile.testing = true
		profile.data = profile.defaults()
		if profile.buy_block_reason("rifttitan") == "":
			problems.append("Rift Titan could be bought by a new player")
		profile.data.level = 10
		profile.data.gold = 30000
		profile.data.iron = 10000
		profile.data.titanium = 999
		if profile.buy_block_reason("rifttitan") == "":
			problems.append("Rift Titan could be bought without 1000 titanium")
		profile.data.titanium = 1000
		if not profile.buy_mech("rifttitan"):
			problems.append("Rift Titan could not be bought with 30000 gold, 10000 iron, 1000 titanium")
		if profile.data.gold != 0 or profile.data.iron != 0 or profile.data.titanium != 0:
			problems.append("buying Rift Titan took the wrong price")
		for c in ["RIFTTITAN", "rift titan"]:
			if not profile.redeem_code(c).begins_with("Mythical"):
				problems.append("the code %s was not refused" % c)
		var m: Dictionary = Mechs.MECHS.rifttitan
		for titan in ["colossus", "leviathan"]:
			if m.speed <= Mechs.MECHS[titan].speed or m.size < Mechs.MECHS[titan].size:
				problems.append("Rift Titan is not taller and faster than %s" % titan)
		if not ("rifttitan" in Mechs.ORDER):
			problems.append("Rift Titan is not in the Hangar list")
		profile.data.selected = "rifttitan"
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames < 30:
		return false
	if frames == 30:
		player = game.player
		if player.mech_id != "rifttitan" or player.sheet != "mech_rifttitan":
			problems.append("the stage did not start with Rift Titan (%s)" % player.mech_id)
		if not player.can_double_jump:
			problems.append("Rift Titan can't double jump")
		if load("res://scripts/sprites.gd")._texture("mech_rifttitan") == null:
			problems.append("art/mech_rifttitan.png did not load")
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
	var f := frames - t0
	var blobs := _blobs()
	most_blobs = maxi(most_blobs, blobs.size())
	for b in blobs:
		if b.stage == "stuck" and b.target != null:
			saw_stuck = true

	match step:
		0:   # robots in front, behind and in other lanes all get splattered; the far one is safe
			if f == 0:
				_clear()
				robots.append(_robot(Vector2(950.0, 580.0)))
				robots.append(_robot(Vector2(420.0, 580.0)))
				robots.append(_robot(Vector2(800.0, 480.0)))
				robots.append(_robot(Vector2(1100.0, 670.0)))
				robots.append(_robot(Vector2(2400.0, 580.0)))   # far away: safe
			if f == 2:
				player.energy = 100
				player.special_cooldown = 0.0
				if not player.special_ready():
					problems.append("the Rift Storm was not ready with full energy")
				player.try_special()
				if player.energy != 50:
					problems.append("the Rift Storm did not use 50 energy (%d left)" % player.energy)
				if _blobs().size() != Mechs.RIFT_GLOBS:
					problems.append("the Rift Storm sprayed %d globs, not %d" % [_blobs().size(), Mechs.RIFT_GLOBS])
				for b in _blobs():
					if b.lift < 100.0:
						problems.append("a glob did not start up at the shoulders")
						break
			if f == 60:
				if most_blobs < Mechs.RIFT_GLOBS * Mechs.RIFT_SPLIT:
					problems.append("the globs did not burst into splodges (most %d)" % most_blobs)
			if f == 300:
				if not saw_stuck:
					problems.append("no splodge stuck to a robot")
				var total := 0
				for k in 4:
					var took: int = 1000 - robots[k].hp
					total += took
					if took < Mechs.RIFT_DAMAGE:
						problems.append("robot %d took only %d from the Rift Storm" % [k, took])
				print("  Rift Storm: %d damage over 4 robots (most splodges at once %d)" % [total, most_blobs])
				if robots[4].hp != 1000:
					problems.append("the Rift Storm reached a robot far away")
				if not _blobs().is_empty():
					problems.append("%d splodges were still about after 5 s" % _blobs().size())
				_next()
		1:   # nobody about: the splodges land on the street and still go off
			if f == 0:
				_clear()
				saw_stuck = false
			if f == 2:
				player.energy = 100
				player.special_cooldown = 0.0
				player.try_special()
			if f == 360:
				if not _blobs().is_empty():
					problems.append("with no robots, %d splodges never went off" % _blobs().size())
				_finish()
	return false


func _blobs() -> Array:
	var out := []
	for n in game.world.get_children():
		if n.get_script() != null and n.get_script().resource_path.ends_with("rift_blob.gd"):
			out.append(n)
	return out


func _next() -> void:
	step += 1
	t0 = frames + 1


func _finish() -> void:
	if problems.is_empty():
		print("RIFT TITAN TEST PASSED")
	else:
		print("RIFT TITAN TEST FAILED:")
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
