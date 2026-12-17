extends SceneTree
## Checks the THUNDERSTRIKE (Mythical chain-lightning cannon), on a throwaway profile (never the real saves):
##  - the gun exists, is Mythical, is in the loot pool, can be bought, has its picture and mount, ARSENAL gives it
##    and it equips,
##  - a real shot hits the first robot in its lane hard, then JUMPS across the other robots in that lane
##    (3 or more jumps), each one weaker, and never into another lane or past the jump reach,
##  - the chain stops after `jumps` robots, and never hits the same robot twice.
##   godot --headless --path . --fixed-fps 60 --quit-after 900 -s tools/test_thunderstrike.gd

const Shot = preload("res://scripts/player_shot.gd")

var frames := 0
var game
var player
var problems: Array = []
var things: Array = []
var t0 := 0
var step := 0


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		# 1) the gun as data
		var W = load("res://scripts/weapons.gd")
		var g: Dictionary = W.GUNS.get("thunderstrike", {})
		if g.is_empty() or g.rarity != "Mythical":
			problems.append("no Mythical gun 'thunderstrike'")
		if not ("thunderstrike" in W.LOOT) or not ("thunderstrike" in W.mythicals()):
			problems.append("not in the loot box pool / Mythical list")
		if W.buy_cost("thunderstrike").is_empty():
			problems.append("it can't be bought in the Armoury")
		var P = load("res://scripts/player.gd")
		if not P.GUN_ART.has("thunderstrike") or not P.GUN_ART.thunderstrike.has("pivot") or not P.GUN_ART.thunderstrike.has("muzzle"):
			problems.append("no picture / mount / muzzle for it")
		if not W.FEEL.has("thunderstrike") or not W.SOUNDS.has("thunderstrike"):
			problems.append("no feel or sound for it")
		if profile.owns_weapon("thunderstrike") if profile.has_method("owns_weapon") else false:
			problems.append("owned before ARSENAL")
		profile.redeem_code("ARSENAL")
		if not ("thunderstrike" in profile.data.weapons):
			problems.append("ARSENAL did not give it")
		profile.equip("primary", "thunderstrike")
		if profile.data.primary != "thunderstrike":
			problems.append("could not equip it")
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames < 30:
		return false
	if frames == 30:
		player = game.player
		t0 = frames
		if player.current_gun() != "thunderstrike":
			problems.append("the mech is not holding it (%s)" % player.current_gun())
	for e in get_nodes_in_group("enemies"):
		if not (e in things):
			e.queue_free()
	player.hp = 9999
	player.position = Vector2(500.0, 580.0)
	var f := frames - t0

	match step:
		0:   # a real shot down a lane with 7 robots, one in another lane, one far away
			if f == 0:
				_clear()
				for i in 7:
					things.append(_robot("grunt", Vector2(900.0 + i * 150.0, 580.0 + (i % 2) * 4.0), 100))   # 0..6 in the lane
				things.append(_robot("grunt", Vector2(1050.0, 440.0), 100))    # 7: another lane, right next to the chain
				things.append(_robot("grunt", Vector2(900.0 + 7 * 150.0 + 400.0, 580.0), 100))   # 8: same lane, too far for a jump
				game.fire_player_shot(Vector2(500.0, 580.0), 1.0, "thunderbolt", 106.0, 0.0, null)
			elif f == 40:
				var lost: Array = []
				for r in things:
					lost.append(100 - r.hp)
				print("  damage per robot (lane order, then other lane, then far): ", lost)
				if lost[0] < 5:
					problems.append("the first robot took only %d" % lost[0])
				var jumped := 0
				for i in range(1, 7):
					if lost[i] > 0:
						jumped += 1
				if jumped < 3:
					problems.append("it jumped to only %d robots (want 3 or more)" % jumped)
				if jumped != 4:
					problems.append("expected exactly 4 jumps (jumps setting), got %d" % jumped)
				for i in range(1, 5):
					if lost[i] >= lost[i - 1] and lost[i] > 0 and lost[i - 1] > 0:
						problems.append("jump %d did not hit weaker than the one before (%d vs %d)" % [i, lost[i], lost[i - 1]])
				if lost[1] <= 0 or lost[1] >= lost[0]:
					problems.append("the first jump should be weaker than the first hit")
				if lost[5] != 0 or lost[6] != 0:
					problems.append("it chained past 5 robots")
				if lost[7] != 0:
					problems.append("it jumped into another lane")
				if lost[8] != 0:
					problems.append("it hit a robot out of reach")
				step = 1
				t0 = frames
		1:   # the chain function on its own: damage numbers, reach and no repeats
			if f == 0:
				_clear()
				things.append(_robot("heavy", Vector2(900.0, 580.0), 100))
				things.append(_robot("grunt", Vector2(1040.0, 582.0), 100))
				things.append(_robot("grunt", Vector2(1180.0, 578.0), 100))
				things.append(_robot("grunt", Vector2(1320.0, 580.0), 100))
				things.append(_robot("grunt", Vector2(1100.0, 470.0), 100))   # other lane
				var hit: Array = Shot.thunder_chain(self, things[0], 580.0, 10, 4, 0.5, 280.0)
				if hit.size() != 3:
					problems.append("chain hit %d robots, want 3" % hit.size())
				var want := [0, 5, 3, 2, 0]   # 10 * 0.5 = 5, then 2.5 -> 3, then 1.5 -> 2
				for i in things.size():
					if 100 - things[i].hp != want[i]:
						problems.append("robot %d took %d, want %d" % [i, 100 - things[i].hp, want[i]])
			elif f == 5:
				step = 2
		_:
			if problems.is_empty():
				print("THUNDERSTRIKE TEST OK")
			else:
				print("THUNDERSTRIKE TEST PROBLEMS:")
				for p in problems:
					print("  - ", p)
			quit()
	return false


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
