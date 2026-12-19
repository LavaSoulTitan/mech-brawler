extends SceneTree
## Checks the PVP ARENA on a throwaway profile (never the real saves): both mechs are in,
## the view is zoomed out at full resolution, a punch and a shot from one mech hurt the
## other but never the mech itself, cover stops shots and gets more wrecked as it is hit,
## a knock-out wins the round, and two rounds win the match. Nothing is earned.
##   godot --headless --path . --fixed-fps 60 --quit-after 1500 -s tools/test_pvp.gd
## Without --headless (and with --rendering-driver opengl3) it also saves screenshots:
## pass a folder after "--", e.g.  -- C:/temp/shots

var frames := 0
var game
var shots := ""
var problems: Array = []
var p1
var p2
var hp_before := 0
var gold_before := 0
var cover


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.owned = ["rustback", "sparrow"]
		profile.data.p2_selected = "sparrow"
		profile.current_stage = 0
		profile.pvp = true
		# a fixed cover layout (a battle normally gets a random one), with crates in the middle
		load("res://scripts/main.gd").pvp_cover_fixed = FIXED_COVER
		_check_layouts()
		gold_before = profile.data.gold
		var args := OS.get_cmdline_user_args()
		shots = args[0] if args.size() > 0 else ""
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
	elif frames == 5:
		if not game.pvp or game.players.size() != 2:
			problems.append("the arena should start with 2 mechs (has %d)" % game.players.size())
			return _finish()
		p1 = game.players[0]
		p2 = game.players[1]
		print("P1 %s  P2 %s   view shrink %d   lanes %d-%d" % [p1.mech_id, p2.mech_id, game.view_shrink,
			load("res://scripts/config.gd").LANE_TOP, load("res://scripts/config.gd").LANE_BOTTOM])
		if game.view_shrink != 1:
			problems.append("the arena view should be full resolution")
		if get_node_count_in_group("rivals") != 2:
			problems.append("each mech needs a stand-in")
		if get_nodes_in_group("props").size() != FIXED_COVER.size():
			problems.append("the cover is not all there")
	elif frames == 30:
		# hits don't count before FIGHT!
		_face_off(300.0)
		hp_before = p2.hp
		p1.try_attack()
	elif frames == 50:
		if p2.hp != hp_before:
			problems.append("a hit counted before FIGHT!")
	elif frames == 160:
		if not game.pvp_fighting:
			problems.append("the round did not start")
		_shot("start")
		_face_off(110.0)
		hp_before = p2.hp
		var p1_hp: int = p1.hp
		p1.try_attack()
		await_hit(p1_hp)
	elif frames == 200:
		print("punch: P2 %d -> %d" % [hp_before, p2.hp])
		if p2.hp >= hp_before:
			problems.append("P1's punch did not hurt P2")
	elif frames == 260:
		# shots: P2 fires at P1 across open ground (on the bunker-free bottom lane)
		p1.position = Vector2(400.0, 1300.0)
		p2.position = Vector2(1000.0, 1300.0)
		p2.facing = -1.0
		p1.invuln_timer = 0.0
		hp_before = p1.hp
		Input.action_press("p2_fire")
	elif frames == 330:
		Input.action_release("p2_fire")
		print("shots: P1 %d -> %d" % [hp_before, p1.hp])
		if p1.hp >= hp_before:
			problems.append("P2's shots did not hurt P1 (did they fire? p2 gun %s)" % p2.current_gun())
	elif frames == 340:
		# cover: shots into the middle crates wear it down through its damage stages
		cover = null
		for c in get_nodes_in_group("props"):
			if c.kind == "pvp_crates" and is_equal_approx(c.position.x, 1280.0):
				cover = c
		p1.position = Vector2(1080.0, cover.position.y)
		p1.facing = 1.0
		p2.position = Vector2(1500.0, cover.position.y)
		hp_before = p2.hp
		for i in 35:
			cover.hit(1.0, 1)
		print("crates after 35 hits: hp %d / %d, stage %d" % [cover.hp, cover.max_hp, cover.cover_stage])
		if cover.broken or cover.cover_stage < 2:
			problems.append("the crates should be badly damaged but standing after 35 hits")
		Input.action_press("fire")
	elif frames == 380:
		Input.action_release("fire")
		print("behind the crates: P2 %d -> %d, crates hp %d" % [hp_before, p2.hp, cover.hp])
		if p2.hp < hp_before:
			problems.append("shots went through the crates")
		if cover.hp >= cover.max_hp - 35:
			problems.append("shots at the crates did not damage them")
		_shot("cover")
	elif frames == 410:
		# own blast: P1's rocket-style explosion next to itself hurts P2 but never P1
		p1.position = Vector2(600.0, 1300.0)
		p2.position = Vector2(680.0, 1300.0)
	elif frames == 420:
		p1.invuln_timer = 0.0
		p2.invuln_timer = 0.0
		var a: int = p1.hp
		var b: int = p2.hp
		game.explode(Vector2(640.0, 1300.0), false, "", p1)
		print("blast: P1 %d -> %d, P2 %d -> %d" % [a, p1.hp, b, p2.hp])
		if p1.hp != a:
			problems.append("a mech's own blast hurt it")
		if p2.hp >= b:
			problems.append("a mech's blast did not hurt the other mech")
	elif frames == 422:
		# FREE AIM: P1 fires diagonally (right and into the screen) at P2, who is in a different lane
		p1.position = Vector2(400.0, 1300.0)
		p2.position = Vector2(620.0, 1080.0)
		p1.invuln_timer = 0.0
		p2.invuln_timer = 0.0
		p1.heat.clear()
		p1.overheated.clear()
		hp_before = p2.hp
		Input.action_press("aim_right")
		Input.action_press("aim_up")
	elif frames == 432:
		_shot("free_aim")
	elif frames == 462:   # (40 frames: since shots start behind the muzzle, PR 160, the first one needs about 26 to get there; 24 was too few)
		Input.action_release("aim_right")
		Input.action_release("aim_up")
		print("free aim, diagonal: P2 %d -> %d" % [hp_before, p2.hp])
		if p2.hp >= hp_before:
			problems.append("a diagonal shot did not reach P2 in another lane")
	elif frames == 470:
		# knock P2 out: P1 wins round 1
		p2.invuln_timer = 0.0
		p2.pvp_hit(99999, 1.0, true, false)
	elif frames == 480:
		print("round 1: wins %s, state %s" % [game.pvp_wins, game.pvp_state])
		if game.pvp_wins != [1, 0]:
			problems.append("P1 should have won round 1")
	elif frames == 800:
		if game.pvp_round != 2 or not game.pvp_fighting or p2.dead or p2.hp != p2.max_hp:
			problems.append("round 2 did not start with both mechs back on full health")
		p2.pvp_hit(99999, 1.0, true, false)
	elif frames == 1050:
		print("match: wins %s, state %s" % [game.pvp_wins, game.pvp_state])
		if game.pvp_state != "done" or game.pvp_wins != [2, 0]:
			problems.append("two rounds should win the match")
		_shot("won")
		if profile.data.gold != gold_before:
			problems.append("PvP should not earn gold")
		return _finish()
	return false


func _finish() -> bool:
	print("PROBLEMS: ", problems if not problems.is_empty() else "none")
	quit(1 if not problems.is_empty() else 0)
	return false


## Put the two mechs face to face in the same lane, `gap` apart, in open ground.
func _face_off(gap: float) -> void:
	p1.position = Vector2(400.0, 1300.0)
	p2.position = Vector2(400.0 + gap, 1300.0)
	p1.facing = 1.0
	p2.facing = -1.0
	p1.invuln_timer = 0.0
	p2.invuln_timer = 0.0


func await_hit(p1_hp: int) -> void:
	if p1.hp != p1_hp:
		problems.append("P1's punch hurt P1")


func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png(shots.path_join("pvp_" + name + ".png"))


const FIXED_COVER := [["pvp_crates", 1280.0, 925.0],
	["pvp_barrier", 820.0, 690.0], ["pvp_barrier", 1740.0, 1160.0],
	["pvp_barrier", 1740.0, 690.0], ["pvp_barrier", 820.0, 1160.0],
	["pvp_barrels", 520.0, 640.0], ["pvp_barrels", 2040.0, 1210.0]]


## Random layouts: enough pieces, a mix of kinds, symmetric, none overlapping or near a start spot.
func _check_layouts() -> void:
	var Main = load("res://scripts/main.gd")
	var Prop = load("res://scripts/prop.gd")
	var kinds := {}
	var sizes := {}
	for n in 200:
		var rng := RandomNumberGenerator.new()
		rng.seed = n
		var lay: Array = Main.pvp_cover_layout(rng)
		sizes[lay.size()] = true
		for e in lay:
			kinds[e[0]] = true
			var at := Vector2(e[1], e[2])
			var twin: Vector2 = Main.PVP_MIDDLE * 2.0 - at
			if not lay.any(func(o): return o[0] == e[0] and Vector2(o[1], o[2]).distance_to(twin) < 1.0):
				problems.append("layout %d is not symmetric" % n)
				return
			for s in Main.PVP_SPAWN:
				if at.distance_to(s) < 250.0:
					problems.append("layout %d has cover on a start spot" % n)
					return
			for o in lay:
				if o != e and absf(o[1] - at.x) < Prop.KINDS[o[0]].half_w + Prop.KINDS[e[0]].half_w and absf(o[2] - at.y) < Prop.KINDS[o[0]].half_d + Prop.KINDS[e[0]].half_d:
					problems.append("layout %d has pieces on top of each other" % n)
					return
	print("random layouts: piece counts %s, kinds used %d" % [sizes.keys(), kinds.size()])
	if kinds.size() < 7:
		problems.append("not every kind of cover turns up")
	if Main.pvp_cover_layout(_seeded(5)) != Main.pvp_cover_layout(_seeded(5)):
		problems.append("the same seed gave a different layout")
	if Main.pvp_cover_layout(_seeded(5)) == Main.pvp_cover_layout(_seeded(6)):
		problems.append("two seeds gave the same layout")


func _seeded(n: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = n
	return rng
