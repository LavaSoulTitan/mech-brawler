extends SceneTree
## Medic's LIFE DRAIN in the PvP arena: a pulse takes health from the other mech (never heals it) and gives it to the Medic.
##   godot --headless --path . --fixed-fps 60 --quit-after 600 -s tools/test_medic_pvp.gd
var frames := 0
var game
var problems: Array = []

func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.owned = ["medic", "rustback"]
		profile.data.selected = "medic"
		profile.data.p2_selected = "rustback"
		profile.current_stage = 0
		profile.pvp = true
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
	elif frames == 40:
		game.pvp_fighting = true
		game.players[0].position = Vector2(400.0, 1300.0)
		game.players[1].position = Vector2(500.0, 1300.0)
	elif frames == 45:
		var m = game.players[0]
		var o = game.players[1]
		game.pvp_fighting = true
		m.position = Vector2(400.0, 1300.0)
		o.position = Vector2(500.0, 1300.0)
		m.invuln_timer = 0.0
		o.invuln_timer = 0.0
		m.hp = 100
		var oh: int = o.hp
		var taken: int = m.life_drain_pulse(false)
		print("taken %d, medic %d, other %d -> %d" % [taken, m.hp, oh, o.hp])
		_expect(taken > 0 and o.hp < oh, "the other mech lost nothing")
		_expect(m.hp == 100 + (oh - o.hp), "medic should gain exactly what the other lost (%d)" % m.hp)
		o.position = Vector2(1500.0, 1300.0)
		o.invuln_timer = 0.0
	elif frames == 48:
		var m = game.players[0]
		var o = game.players[1]
		var oh: int = o.hp
		m.life_drain_pulse(false)
		_expect(o.hp == oh, "drained a mech out of range")
		pass
	elif frames == 50:
		print("PROBLEMS: ", problems if not problems.is_empty() else "none")
		quit(1 if not problems.is_empty() else 0)
	return false

func _expect(ok: bool, problem: String) -> void:
	if not ok:
		problems.append(problem)
