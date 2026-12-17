extends SceneTree
## Checks 2-player co-op on a throwaway profile (never the real saves): player 2
## joins, has its own controls, the two mechs stay on one screen, a knocked-out mech
## comes back, and the stage is only lost when both are down.
##   godot --headless --path . --fixed-fps 60 --quit-after 1500 -s tools/test_coop.gd
## Without --headless (and with --rendering-driver opengl3) it also saves
## screenshots: pass a folder after "--", e.g.  -- C:/temp/shots

var frames := 0
var game
var shots := ""
var problems: Array = []
var p1
var p2
var swap_seen: Array = []


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.owned = ["rustback", "sparrow"]
		profile.data.players = 2
		profile.data.p2_selected = "sparrow"
		profile.current_stage = 0
		var args := OS.get_cmdline_user_args()
		shots = args[0] if args.size() > 0 else ""
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
	elif frames == 5:
		if not game.coop:
			problems.append("co-op is not on")
		game._join_p2()   # no controllers when headless, so join by hand
		p1 = game.players[0]
		p2 = game.players[1]
		print("players: ", game.players.size(), "  P2 mech: ", p2.mech_id)
		if p2.mech_id != "sparrow":
			problems.append("P2 should be Sparrow-X, is " + p2.mech_id)
		# 2 players: twice the robots, twice the health, 50% more damage
		var n: int = game.waves[0].enemies.size()
		game._start_wave()
		print("first fight zone: %d robots alone, %d with 2 players" % [n, game.to_spawn.size()])
		if game.to_spawn.size() != n * 2:
			problems.append("2 players should get twice the robots")
	elif frames == 40:
		var e = game.alive[0]
		var alone: int = maxi(1, int(round(e.stats.hp * game.stage_def.hp)))
		print("robot health: %d (alone it would be %d)" % [e.max_hp, alone])
		if e.max_hp < int(alone * 1.9) or absf(e.dmg_mult - game.stage_def.dmg * 1.5) > 0.01:
			problems.append("robots are not tougher (health x2, damage x1.5) with 2 players")
	elif frames == 42:
		# player 2's SWAP: primary -> secondary -> street gun -> primary, and LB picks primary
		var other: String = load("res://scripts/weapons.gd").collection_order()[1]
		p2.slots = ["blaster", other]
		p2.active_slot = 0
		p2.give_weapon("spread")
		swap_seen = [p2.current_gun()]
		Input.action_press("p2_swap")
	elif frames in [43, 46, 49]:
		Input.action_release("p2_swap")
	elif frames in [45, 48]:
		swap_seen.append(p2.current_gun())
		Input.action_press("p2_swap")
	elif frames == 51:
		swap_seen.append(p2.current_gun())
		Input.action_press("p2_gun_1")
	elif frames == 52:
		Input.action_release("p2_gun_1")
	elif frames == 54:
		swap_seen.append(p2.current_gun())
		print("P2 guns while swapping: ", swap_seen, "   P1 still: ", p1.current_gun())
		var other: String = p2.slots[1]
		if swap_seen != ["spread", "blaster", other, "spread", "blaster"]:
			problems.append("player 2's SWAP did not step primary -> secondary -> street gun")
		if p1.current_gun() != "blaster":
			problems.append("player 2's SWAP changed player 1's gun")
		# controllers stay with their player when one switches off and on again
		game._assign_controllers([0, 1])
		game._assign_controllers([0])          # player 2's pad sleeps
		game._assign_controllers([0, 1])       # and wakes up
		print("controllers after a sleep: ", game.pad_of)
		if game.pad_of != [0, 1]:
			problems.append("controllers swapped players after one went to sleep")
		game._assign_controllers([1])          # player 1's pad sleeps: player 2 keeps theirs
		if game.pad_of[1] != 1:
			problems.append("player 2 lost their controller when player 1's slept")
		game._assign_controllers([])
		# the controller switched on first is player 1's, whatever its number
		var pad_node: Node = root.get_node("Pad")
		var saved: Array = pad_node.order
		pad_node.order = [5, 3]
		game._assign_controllers([3, 5])
		if game.pad_of != [5, 3]:
			problems.append("the first controller switched on was not player 1's: %s" % [game.pad_of])
		game._assign_controllers([])
		game._assign_controllers([5])          # only the first is on: player 2 borrows it
		game._assign_controllers([5, 3])       # the second comes on: the first goes to player 1
		print("controllers after the second came on: ", game.pad_of)
		if game.pad_of != [5, 3]:
			problems.append("the first controller did not move to player 1 when a second came on")
		game._assign_controllers([3])          # player 1's pad sleeps
		game._assign_controllers([5, 3])       # and wakes up: no swap
		if game.pad_of != [5, 3]:
			problems.append("controllers swapped when player 1's pad woke up")
		game._assign_controllers([])
		pad_node.order = saved
	elif frames == 60:
		_shot("1_both")
		Input.action_press("p2_move_right")
	elif frames == 120:
		Input.action_release("p2_move_right")
		print("after P2 walks right: P1 x=%d  P2 x=%d" % [p1.position.x, p2.position.x])
		if p2.position.x <= 200.0:
			problems.append("P2 did not move with its own controls")
		if absf(p1.position.x - 200.0) > 1.0:
			problems.append("P1 moved when P2's controls were used")
		# walk P2 far ahead: the leash must keep it on P1's screen
		Input.action_press("p2_move_right")
	elif frames == 360:
		Input.action_release("p2_move_right")
		pass
	elif frames == 362:
		var gap: float = p2.position.x - p1.position.x
		var leash: float = game.get_viewport_rect().size.x - game.LEASH_MARGIN
		print("gap between the mechs: %d (leash %d)  P1 x=%d  P2 x=%d  camera centre=%d" % [gap, leash, p1.position.x, p2.position.x, game.camera.get_screen_center_position().x])
		if gap > leash + 1.0 or p2.arena_max > p1.position.x + leash + 1.0:
			problems.append("the mechs got %d apart, more than the leash" % gap)
		_shot("2_apart")
		p2.invuln_timer = 0.0
		p2.take_hit(9999, 1.0)
	elif frames == 380:
		print("P2 down: dead=%s respawn_in=%.1f lost=%s" % [p2.dead, p2.respawn_in, game.lost])
		if not p2.dead or game.lost:
			problems.append("P2 should be down and the stage not lost")
		_shot("3_p2_down")
	elif frames == 380 + 320:
		print("after 5.3 s: P2 dead=%s hp=%d" % [p2.dead, p2.hp])
		if p2.dead:
			problems.append("P2 did not come back")
		p1.invuln_timer = 0.0
		p1.take_hit(9999, 1.0)
	elif frames == 720:
		if game.lost:
			problems.append("lost with P2 still standing")
		p2.invuln_timer = 0.0
		p2.shield_timer = 0.0
		p2.take_hit(9999, 1.0)
	elif frames == 740:
		print("both down: lost=%s" % game.lost)
		if not game.lost:
			problems.append("both mechs down but the stage is not lost")
	elif frames == 760:
		game.queue_free()
	elif frames == 770:
		var any := false
		for e in InputMap.action_get_events("jump"):
			if e is InputEventJoypadButton and e.device == -1:
				any = true
		if not any:
			problems.append("controllers were not handed back to 'any controller' after the stage")
		print("PROBLEMS: ", problems if not problems.is_empty() else "none")
		quit(1 if not problems.is_empty() else 0)
	return false


func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png(shots.path_join("coop_" + name + ".png"))
