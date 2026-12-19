extends SceneTree
## Checks the PvP variety pack (user, 2026-12-19) on a throwaway profile. One scenario per run:
##   godot --headless --path . --fixed-fps 60 --quit-after 900 -s tools/test_pvp_modes.gd -- zones
##   ... -- mob      MOB FRENZY: a mob arrives, a smashed robot counts for the mech that hit it, nothing drops
##   ... -- storm    CRYSTAL lightning: a strike hurts the mech in its ring (not the other), as a hazard
##   ... -- frost    FROST arena: ice patches (a mech on ice slides on after the stick is let go), the blizzard's gust shoves
##   ... -- rules    DAMAGE 50% halves mech-to-mech damage, LOW GRAVITY and TURBO change the mechs, options are kept
## A folder as a second argument (no --headless, --rendering-driver opengl3) also saves screenshots.

var frames := 0
var game
var what := "zones"
var shots := ""
var problems: Array = []
var p1
var p2
var note := {}


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		var args := OS.get_cmdline_user_args()
		what = args[0] if args.size() > 0 else "zones"
		shots = args[1] if args.size() > 1 else ""
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.owned = ["rustback", "sparrow"]
		profile.data.p2_selected = "sparrow"
		profile.current_stage = 0
		profile.pvp = true
		var Main = load("res://scripts/main.gd")
		Main.pvp_arena_fixed = "crystal" if what == "storm" else "frost" if what == "frost" else "steel"
		Main.pvp_cover_fixed = [["pvp_cr_spire", 900.0, 640.0]] if what == "storm" else [["pvp_barrier", 820.0, 690.0], ["pvp_barrier", 1740.0, 1160.0]]
		if what == "frost":
			Main.pvp_cover_fixed = [["pvp_fr_pillar", 760.0, 700.0], ["pvp_fr_rocks", 1800.0, 1150.0]]
			Main.pvp_ice_fixed = [Vector2(1280.0, 925.0), Vector2(700.0, 1150.0), Vector2(1860.0, 700.0)]
		if what == "zones":
			profile.set_pvp_opt("mode", "zones")
		elif what == "mob":
			profile.set_pvp_opt("twist", "mob")
		elif what == "rules":
			profile.set_pvp_opt("dmg", 50)
			profile.set_pvp_opt("twist", "turbo")
			profile.set_pvp_opt("mode", "nonsense")
			var o: Dictionary = profile.pvp_opts()
			if o.mode != "duel" or o.dmg != 50 or o.twist != "turbo":
				problems.append("options not kept or not cleaned: %s" % [o])
			profile.set_pvp_opt("mode", "duel")
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
	elif frames == 5:
		if not game.pvp or game.players.size() != 2:
			problems.append("the arena should start with 2 mechs")
			return _finish()
		p1 = game.players[0]
		p2 = game.players[1]
	elif frames == 170:
		if not game.pvp_fighting:
			problems.append("the round did not start")
			return _finish()
		call("_start_" + what)
	elif frames > 170:
		if call("_step_" + what, frames - 170):
			return _finish()
	return false


# ---------------------------------------------------------------- zone control

func _start_zones() -> void:
	var z = game.pvp_zone
	if z == null or get_nodes_in_group("pvp_zones").size() != 1:
		problems.append("no zone in ZONE CONTROL")
		return
	z.age = z.PVP_ZONE_ARRIVE   # (it has arrived)
	p1.position = z.position
	p2.position = Vector2(2300.0, 1300.0) if z.position.x < 1280.0 else Vector2(260.0, 1300.0)


func _step_zones(f: int) -> bool:
	var z = game.pvp_zone
	if z == null:
		return true
	if f == 60:
		print("held alone for 1 s: points ", game.pvp_points, " owner ", z.owner_pid)
		if absf(game.pvp_points[0] - 5.0) > 0.6 or game.pvp_points[1] != 0.0:
			problems.append("holding the zone alone for a second should score about 5: %s" % [game.pvp_points])
		_shot("zone_held")
		note.pts = game.pvp_points[0]
		p2.position = z.position + Vector2(30.0, 0.0)
		p1.position = z.position - Vector2(30.0, 0.0)
		p1.invuln_timer = 9.0
		p2.invuln_timer = 9.0
	elif f == 62:
		note.pts = game.pvp_points[0]
	elif f == 120:
		print("both inside for 1 s: points ", game.pvp_points, " owner ", z.owner_pid)
		if game.pvp_points[0] != note.pts or game.pvp_points[1] != 0.0 or z.owner_pid != 2:
			problems.append("a zone with both mechs in it should score for nobody")
		_shot("zone_fought")
		# the zone moves when its time is up
		note.at = z.position
		note.moves = z.moves
		z.age = z.PVP_ZONE_TIME - 0.02
	elif f == 125:
		print("zone moved from ", note.at, " to ", z.position)
		if z.moves != note.moves + 1 or z.position.distance_to(note.at) < 300.0:
			problems.append("the zone did not move away")
		for e in game.pvp_cover:
			if absf(e[1] - z.position.x) < 150.0 and absf(e[2] - z.position.y) < 80.0:
				problems.append("the zone came up on cover")
		# a knock-out: the other side gets points, the mech comes back, the round goes on
		p1.position = Vector2(300.0, 1300.0)
		p2.position = Vector2(2300.0, 1300.0)
		p2.invuln_timer = 0.0
		note.pts = game.pvp_points[0]
		p2.pvp_hit(999, 1.0, false, false)
	elif f == 130:
		print("P2 knocked out: points ", game.pvp_points, " state ", game.pvp_state, " P2 dead ", p2.dead)
		if game.pvp_state != "fight" or game.pvp_wins != [0, 0]:
			problems.append("a knock-out must not end a ZONE CONTROL round")
		if absf(game.pvp_points[0] - note.pts - game.PVP_ZONE_KO_POINTS) > 0.01:
			problems.append("a knock-out should give the other side %d points" % game.PVP_ZONE_KO_POINTS)
	elif f == 130 + 200:
		print("3.3 s later: P2 dead ", p2.dead, " hp ", p2.hp)
		if p2.dead or p2.hp != p2.max_hp:
			problems.append("the knocked-out mech did not come back")
		# nearly there: the last points win the round
		game.pvp_points[1] = game.PVP_ZONE_TARGET - 1.0
		z.age = z.PVP_ZONE_ARRIVE
		p2.position = z.position
	elif f == 130 + 230:
		print("P2 reached the target: wins ", game.pvp_wins, " state ", game.pvp_state)
		if game.pvp_wins != [0, 1] or game.pvp_state != "over":
			problems.append("reaching the target should win the round")
		return true
	return false


# ---------------------------------------------------------------- mob frenzy

func _start_mob() -> void:
	p1.position = Vector2(1100.0, 900.0)
	p2.position = Vector2(1500.0, 900.0)
	if game.pvp_twist != "mob":
		problems.append("the twist is not MOB FRENZY")
	game.pvp_mob_timer = 0.0


func _step_mob(f: int) -> bool:
	if f == 3:
		var robots: Array = game.pvp_robots()
		print("mob: ", robots.size(), " robots ", robots.map(func(e): return e.kind))
		if robots.size() != game.PVP_MOB_SIZE:
			problems.append("a mob should be %d robots, got %d" % [game.PVP_MOB_SIZE, robots.size()])
			return true
		# player 1 smashes one, player 2 smashes two
		var Cfg = load("res://scripts/config.gd")
		Cfg.foes(self, p1)
		robots[0].take_hit(99, 1.0, false)
		Cfg.foes(self, p2)
		robots[1].take_shot(99, 1.0)
		robots[2].take_hit(99, 1.0, true)
	elif f == 200:
		_shot("mob")
		print("kills ", game.pvp_stats.map(func(s): return s.kills), " robots left ", game.pvp_robots().size(), " pickups ", get_nodes_in_group("pickups").size(),
			" hp ", p1.hp, " / ", p2.hp)
		if game.pvp_stats[0].kills != 1 or game.pvp_stats[1].kills != 2:
			problems.append("smashed robots were not counted for the right mech: %s" % [game.pvp_stats])
		if get_nodes_in_group("pickups").size() > 0:
			problems.append("robots must drop nothing in the arena")
		if game.pvp_robots().size() != game.PVP_MOB_SIZE - 3:
			problems.append("expected %d robots left" % (game.PVP_MOB_SIZE - 3))
		p1.invuln_timer = 0.0
		p1.hurt_timer = 0.0
		p1.pvp_hit(999, 1.0, false, false)   # the round ends: the robots go
	elif f == 210:
		print("round over: wins ", game.pvp_wins, " robots ", game.pvp_robots().size())
		if game.pvp_wins[1] != 1 and game.pvp_wins[0] != 1:
			problems.append("the round did not end")
		if game.pvp_robots().size() != 0:
			problems.append("the robots should leave when the round ends")
		return true
	return false


# ---------------------------------------------------------------- lightning

func _start_storm() -> void:
	game.pvp_storm_timer = 999.0   # (only the strike this test calls down)
	p1.position = Vector2(1200.0, 1000.0)
	p2.position = Vector2(1700.0, 1000.0)
	note.hp = [p1.hp, p2.hp]
	note.bolt = game.pvp_strike_at(p1.position)


func _step_storm(f: int) -> bool:
	if f == 40:
		_shot("storm_warning")
		if p1.hp != note.hp[0]:
			problems.append("the warning must not hurt")
	elif f == 86:
		_shot("storm_bolt")
	elif f == 100:
		print("strike: P1 ", note.hp[0], " -> ", p1.hp, "   P2 ", note.hp[1], " -> ", p2.hp, "   stats ", game.pvp_stats)
		if p1.hp != note.hp[0] - note.bolt.PVP_BOLT_DAMAGE:
			problems.append("the mech in the ring should lose %d" % note.bolt.PVP_BOLT_DAMAGE)
		if p2.hp != note.hp[1]:
			problems.append("the mech outside the ring was hurt")
		if game.pvp_stats[1].hits != 0 or game.pvp_stats[1].dmg != 0:
			problems.append("lightning must not count as the other mech's hit")
		game.pvp_storm_timer = 0.0   # and the storm makes its own
	elif f == 104:
		_shot("storm_scorch")
		var n := get_nodes_in_group("pvp_strikes").size()
		print("strikes on the floor: ", n)
		if n < 2:
			problems.append("the storm did not make a strike of its own")
		return true
	return false


# ---------------------------------------------------------------- frost arena

func _start_frost() -> void:
	var ice := get_nodes_in_group("pvp_ice").size()
	print("frost: ", ice, " ice patches, blizzard ", get_nodes_in_group("pvp_blizzard").size(), ", arena ", game.pvp_arena)
	if ice != 3 or game.pvp_blizzard == null:
		problems.append("the frost arena needs its ice patches and its blizzard")
		return
	# random layouts: fair (mirrored through the middle) and clear of the cover and the start spots
	for n in 100:
		var spots: Array = game.pvp_ice_layout()
		if spots.size() < 3:
			problems.append("layout %d has only %d ice patches" % [n, spots.size()])
			break
		for a in spots.slice(1):
			if not spots.any(func(b): return b.distance_to(game.PVP_MIDDLE * 2.0 - a) < 1.0):
				problems.append("layout %d is not mirrored" % n)
		for a in spots:
			for sp in game.PVP_SPAWN:
				if a.distance_to(sp) < game.PVP_ICE_SPAWN_CLEAR:
					problems.append("ice on a start spot")
	game.pvp_blizzard.clock = 0.0
	# both mechs walk right for half a second, one on the middle ice patch, one on bare floor
	p1.position = Vector2(1200.0, 925.0)
	p2.position = Vector2(1200.0, 1280.0)
	p2.speed_x = p1.speed_x
	Input.action_press("move_right")
	Input.action_press("p2_move_right")


func _step_frost(f: int) -> bool:
	if f == 30:
		print("on ice: P1 ", p1.on_ice, "  P2 ", p2.on_ice, "   x ", p1.position.x, " / ", p2.position.x)
		if not p1.on_ice or p2.on_ice:
			problems.append("P1 should be on ice and P2 not")
		if p1.position.x >= p2.position.x:
			problems.append("a mech on ice should be slower to get going")
		_shot("frost_ice")
		Input.action_release("move_right")
		Input.action_release("p2_move_right")
		note.x = [p1.position.x, p2.position.x]
	elif f == 60:
		print("0.5 s after letting go: P1 slid ", p1.position.x - note.x[0], ", P2 moved ", p2.position.x - note.x[1])
		if p1.position.x - note.x[0] < 20.0:
			problems.append("the mech on ice should slide on")
		if absf(p2.position.x - note.x[1]) > 6.0:
			problems.append("the mech on bare floor should stop")
		# the gust
		p1.position = Vector2(1280.0, 925.0)
		p2.position = Vector2(1280.0, 1280.0)
		game.pvp_blizzard.dir = -1.0
		game.pvp_blizzard.clock = game.pvp_blizzard.PVP_GUST_CALM - 0.02
	elif f == 100:
		_shot("frost_warning")
		if game.pvp_blizzard.phase() != "warn" or p2.position.x != 1280.0:
			problems.append("the warning should come first and push nobody")
		game.pvp_blizzard.clock = game.pvp_blizzard.PVP_GUST_CALM + game.pvp_blizzard.PVP_GUST_WARN
		p1.position = Vector2(1280.0, 925.0)
	elif f == 160:
		_shot("frost_gust")
		print("1 s of gust: P1 (on ice) ", p1.position.x - 1280.0, ", P2 ", p2.position.x - 1280.0)
		if absf(p2.position.x - 1280.0 + game.pvp_blizzard.PVP_GUST_PUSH) > 12.0:
			problems.append("a second of gust should push a mech about %d" % game.pvp_blizzard.PVP_GUST_PUSH)
		if p1.position.x >= p2.position.x - 30.0:
			problems.append("the gust should push harder on ice")
		return true
	return false


# ---------------------------------------------------------------- damage %, low gravity, turbo

func _start_rules() -> void:
	p1.position = Vector2(600.0, 900.0)
	p2.position = Vector2(1900.0, 900.0)
	var base: Vector2 = p1.get_meta("pvp_speed")
	print("turbo: speed ", base.x, " -> ", p1.speed_x, "   damage rule ", game.pvp_dmg)
	if absf(p1.speed_x - base.x * game.PVP_TURBO_SPEED) > 0.01 or p1.gravity_scale != 1.0:
		problems.append("TURBO should speed the mechs up and leave gravity alone")
	note.hp = p2.hp
	for r in get_nodes_in_group("rivals"):
		if r.mech == p2:
			r.take_shot(10, 1.0)    # 10 x SHOT_MULT 2 = 20, at 50% = 10
			note.want = 10 * r.SHOT_MULT / 2


func _step_rules(f: int) -> bool:
	if f == 2:
		print("a 10-point shot at 50%% damage: P2 %d -> %d" % [note.hp, p2.hp])
		if note.hp - p2.hp != note.want:
			problems.append("50%% damage: expected %d, got %d" % [note.want, note.hp - p2.hp])
		if game.pvp_stats[0].dmg != note.want:
			problems.append("the stats should count the damage really done")
		# a hazard is not scaled
		note.hp = p1.hp
		p1.pvp_hit(12, 1.0, false, true, true)
		if note.hp - p1.hp != 12:
			problems.append("hazard damage must not be scaled")
		# low gravity: the same jump goes higher
		game.pvp_twist = "lowgrav"
		game._pvp_apply_twist()
		if p1.gravity_scale != game.PVP_LOWGRAV or absf(p1.speed_x - p1.get_meta("pvp_speed").x) > 0.01:
			problems.append("LOW GRAVITY should change gravity and put the speed back")
		p1.height = 1.0
		p1.vert_speed = p1.jump_speed
		p2.height = 1.0
		p2.vert_speed = p2.jump_speed
		p2.gravity_scale = 1.0
		note.top = [0.0, 0.0]
	elif f > 2 and f < 150:
		note.top[0] = maxf(note.top[0], p1.height)
		note.top[1] = maxf(note.top[1], p2.height)
	elif f == 150:
		print("jump tops: low gravity %d, normal %d" % [note.top[0], note.top[1]])
		if note.top[0] < note.top[1] * 1.5:
			problems.append("the low-gravity jump should be much higher")
		return true
	return false


# ----------------------------------------------------------------

func _shot(name: String) -> void:
	if shots == "":
		return
	DirAccess.make_dir_recursive_absolute(shots)
	root.get_texture().get_image().save_png("%s/%s.png" % [shots, name])


func _finish() -> bool:
	print("PROBLEMS: ", problems if not problems.is_empty() else "none")
	quit(1 if not problems.is_empty() else 0)
	return true
