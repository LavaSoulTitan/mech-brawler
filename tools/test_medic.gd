extends SceneTree
## Checks the Medic mech and its LIFE DRAIN special on a throwaway profile (never the real saves):
##  - stats (200 health), price (10000 gold, 1000 iron, 20 titanium), Rare, in the shop list, MEDIC code
##  - Player.split_heal: even split, the Medic takes the odd point, a full mech gives its share away
##  - a pulse drains DRAIN_HP from up to 4 robots in range, half from a boss, never below 1 health,
##    ignores robots out of range, and the healing is shared 50/50 with the partner (2 players)
##  - alone, or with a partner out of range, the Medic keeps it all; the last pulse tops the Medic up to 5
##   godot --headless --path . --fixed-fps 60 --quit-after 900 -s tools/test_medic.gd

var frames := 0
var game
var p
var p2
var problems: Array = []
var foes: Array = []


func _process(_delta: float) -> bool:
	frames += 1
	var Mechs = load("res://scripts/mechs.gd")
	var Player = load("res://scripts/player.gd")
	if frames == 2:
		# 1) data checks
		var m: Dictionary = Mechs.MECHS.get("medic", {})
		if m.is_empty():
			problems.append("no medic in Mechs.MECHS")
		else:
			_expect(m.hp == 200, "medic health is %s, not 200" % m.hp)
			_expect(m.cost == [10000, 1000, 20], "medic cost is %s" % [m.cost])
			_expect(m.tier == "Rare" and m.special == "life_drain", "medic tier/special wrong")
		_expect("medic" in Mechs.ORDER, "medic is not in Mechs.ORDER (hangar list)")
		_expect(Mechs.CODES.get("MEDIC", "") == "medic", "MEDIC code missing")
		_expect(Mechs.SPECIALS.has("life_drain"), "life_drain has no description")
		# 2) the split
		_expect(Player.split_heal(10, 100, 100, true) == [5, 5], "10 should split 5/5: %s" % [Player.split_heal(10, 100, 100, true)])
		_expect(Player.split_heal(9, 100, 100, true) == [5, 4], "9 should split 5/4: %s" % [Player.split_heal(9, 100, 100, true)])
		_expect(Player.split_heal(10, 100, 3, true) == [7, 3], "partner nearly full: %s" % [Player.split_heal(10, 100, 3, true)])
		_expect(Player.split_heal(10, 2, 100, true) == [2, 8], "medic nearly full: %s" % [Player.split_heal(10, 2, 100, true)])
		_expect(Player.split_heal(10, 0, 0, true) == [0, 0], "both full should heal nothing")
		_expect(Player.split_heal(10, 100, 100, false) == [10, 0], "no partner: the Medic keeps it all")
		# 3) the price on a throwaway profile
		var profile = root.get_node("Profile")
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.level = 3
		profile.data.gold = 10000
		profile.data.iron = 1000
		profile.data.titanium = 19
		_expect(not profile.buy_mech("medic"), "bought the Medic with 19 titanium")
		profile.data.titanium = 20
		_expect(profile.buy_mech("medic") and "medic" in profile.data.owned, "could not buy the Medic with exact money")
		_expect(profile.data.gold == 0 and profile.data.iron == 0 and profile.data.titanium == 0, "money not taken")
		profile.data.selected = "medic"
		profile.data.players = 2
		profile.data.p2_selected = "medic"
		profile.current_stage = 0
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if game == null or frames < 30:
		return false
	if frames == 31:
		p = game.players[0]
		game._join_p2()   # no controllers when headless
		p2 = game.players[1]
		game._lock_arena(0.0)
		print("medic hp %d/%d, special %s" % [p.hp, p.max_hp, p.special])
		_expect(p.max_hp == 200 and p.special == "life_drain", "player 1 is not a 200 hp Medic")
	if frames == 40:
		# a pulse with a partner in range: 6 robots in range (only 4 nearest are drained), one out of range, one boss
		p.invuln_timer = 99.0
		p2.invuln_timer = 99.0
		p.hp = 100
		p2.hp = 100
		p2.position = p.position + Vector2(150.0, 0.0)
		_spawn(6, 40.0)
		var far = _one(Vector2(900.0, 0.0), 30)      # out of range: untouched
		var total: int = p.life_drain_pulse(false)
		var hurt := 0
		for e in foes:
			if e.hp < 40 and e != far:
				hurt += 1
		print("pulse: drained %d from %d robots, medic %d, partner %d" % [total, hurt, p.hp, p2.hp])
		_expect(hurt == 4, "drained %d robots, not 4" % hurt)
		_expect(total == 12, "drained %d, not 12" % total)
		_expect(far.hp == 30, "drained a robot out of range")
		_expect(p.hp == 106 and p2.hp == 106, "even split failed: %d / %d" % [p.hp, p2.hp])
		_clear()
		# never kills
		var weak = _one(Vector2(60.0, 0.0), 2)
		p.life_drain_pulse(false)
		_expect(weak.hp == 1, "a robot was drained to %d, not left at 1" % weak.hp)
		p.life_drain_pulse(false)
		_expect(weak.hp == 1, "a robot at 1 hp was drained further")
		_clear()
		# a boss gives half
		var boss = _one(Vector2(80.0, 0.0), 100)       # a stand-in: the pulse only asks "is it in group bosses?"
		boss.add_to_group("bosses")
		boss.position = p.position + Vector2(80.0, 0.0)
		boss.hp = 100
		var t2: int = p.life_drain_pulse(false)
		_expect(t2 == Player.DRAIN_HP / 2 and boss.hp == 100 - t2, "boss drained %d (hp %d)" % [t2, boss.hp])
		boss.remove_from_group("bosses")
		boss.queue_free()
		# no partner in range, no robots: the last pulse still gives the Medic 5
		p2.position = p.position + Vector2(800.0, 0.0)
		p.hp = 100
		p.drain_self = 0
		p.life_drain_pulse(true)
		_expect(p.hp == 105, "empty pulse should give the Medic 5 health, hp is %d" % p.hp)
		# robots but no partner: the Medic gets all 12
		p.hp = 100
		p.drain_self = 0
		_spawn(4, 40.0)
		p.life_drain_pulse(false)
		_expect(p.hp == 112 and p2.hp == 106, "no partner in range: medic %d, partner %d" % [p.hp, p2.hp])
		_clear()
		# the whole special through try_special: three pulses over about 3 seconds
		p.hp = 100
		p.energy = 100
		p.special_cooldown = 0.0
		_spawn(2, 60.0)
		p2.position = p.position + Vector2(150.0, 0.0)
		p2.hp = 100
		p.try_special()
		print("special started: ticks left %d" % p.drain_ticks_left)
	if frames == 41:
		pass
	if frames > 40 and frames < 300 and p.drain_ticks_left == 0 and frames > 45:
		print("special finished at frame ", frames, ": medic %d, partner %d" % [p.hp, p2.hp])
		_expect(p.hp > 100 and p2.hp > 100, "the special healed nobody")
		print("PROBLEMS: ", problems if not problems.is_empty() else "none")
		quit(1 if not problems.is_empty() else 0)
	if frames >= 300:
		problems.append("the special never finished (ticks left %d)" % p.drain_ticks_left)
		print("PROBLEMS: ", problems)
		quit(1)
	return false


func _expect(ok: bool, problem: String) -> void:
	if not ok:
		problems.append(problem)


func _one(offset: Vector2, hp: int):
	var e = load("res://scripts/enemy.gd").new()
	e.kind = "grunt"
	game.world.add_child(e)
	e.position = p.position + offset
	e.set_physics_process(false)
	e.hp = hp
	foes.append(e)
	return e


func _spawn(n: int, hp: int) -> void:
	for i in n:
		_one(Vector2(40.0 + 30.0 * i, 0.0), hp)


func _clear() -> void:
	for e in foes:
		if is_instance_valid(e):
			e.remove_from_group("enemies")
			e.queue_free()
	foes.clear()
