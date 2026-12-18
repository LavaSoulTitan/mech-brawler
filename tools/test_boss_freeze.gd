extends SceneTree
## Glacior's Absolute Zero and Shivertail's Glacier Rush used on a boss must not crash (bosses are chilled, not frozen).
##   godot --headless --path . --fixed-fps 60 --quit-after 400 -s tools/test_boss_freeze.gd
var frames := 0
var game
var p
var boss
var mech_ids := ["glacior", "shivertail"]
var idx := 0
var start := 0
var hp0 := 0

func _process(_d: float) -> bool:
	frames += 1
	if frames < 2:
		return false
	var profile = root.get_node("Profile")
	var f := frames - start
	if f == 0 or game == null:
		start = frames
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.owned.append(mech_ids[idx])
		profile.data.selected = mech_ids[idx]
		profile.current_stage = 0
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if f == 30:
		p = game.players[0]
		game._lock_arena(0.0)
		p.invuln_timer = 99.0
		p.facing = 1.0
		p.energy = 100
		p.special_cooldown = 0.0
		boss = game._make_boss("stinger")
		game.world.add_child(boss)
		boss.position = p.position + Vector2(200.0, 0.0)
		boss.set_physics_process(false)
		boss.state = boss.State.MOVE
		hp0 = boss.hp
		p.try_special()
	if f == 60:
		print("%s: boss hp %s -> %s" % [mech_ids[idx], hp0, boss.hp])
		if boss.hp >= hp0:
			print("PROBLEM: boss took no damage")
		game.queue_free()
		game = null
		idx += 1
		if idx >= mech_ids.size():
			print("DONE")
			quit(0)
	return false
