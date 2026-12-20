extends SceneTree
## Checks the two new PvP arenas (VOLCANIC and CRYSTAL) on a throwaway profile:
##   godot --headless --path . --fixed-fps 60 --quit-after 700 -s tools/test_pvp_arenas.gd -- volcanic
##   godot --headless --path . --fixed-fps 60 --quit-after 700 -s tools/test_pvp_arenas.gd -- crystal
## A folder as a second argument (and no --headless, with --rendering-driver opengl3) also saves screenshots.
## Volcanic: 3 geysers, a mech standing in an erupting one is hurt, one out of it is not, the vents are quiet
## between rounds. Crystal: its cover takes no damage and stops a shot. Both: 2 mechs, random layouts are symmetric
## and keep cover off the start spots (and off the geysers), the arena choice resolves.

var frames := 0
var game
var arena := "volcanic"
var shots := ""
var problems: Array = []
var p1
var p2
var hp_before := 0
var crystal


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		var args := OS.get_cmdline_user_args()
		arena = args[0] if args.size() > 0 else "volcanic"
		shots = args[1] if args.size() > 1 else ""
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.owned = ["rustback", "sparrow"]
		profile.data.p2_selected = "sparrow"
		profile.current_stage = 0
		profile.pvp = true
		var Main = load("res://scripts/main.gd")
		Main.pvp_arena_fixed = arena
		Main.pvp_storm_off = true   # (the crystal arena's lightning is checked in tools/test_pvp_modes.gd)
		# a fixed layout: two pieces of this arena's cover, well away from the geysers and the mechs
		Main.pvp_cover_fixed = [["pvp_slab", 560.0, 650.0], ["pvp_basalt", 2000.0, 1200.0]] if arena == "volcanic" \
			else [["pvp_cr_cluster", 1280.0, 1300.0], ["pvp_cr_spire", 900.0, 640.0], ["pvp_cr_wall", 1660.0, 1210.0]]
		if arena == "volcanic":
			Main.pvp_geysers_fixed = Main.PVP_GEYSERS.duplicate()   # (the old fixed vents: the damage checks below know where they are)
			_check_geyser_layouts()
		_check_layouts()
		_check_options(profile)
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
	elif frames == 5:
		if not game.pvp or game.players.size() != 2:
			problems.append("the arena should start with 2 mechs")
			return _finish()
		p1 = game.players[0]
		p2 = game.players[1]
		if arena == "volcanic":
			_find_spots()
		if game.pvp_arena != arena:
			problems.append("wrong arena %s" % game.pvp_arena)
		var geysers := get_nodes_in_group("pvp_geysers").size()
		print("%s: %d geysers, %d props" % [arena, geysers, get_nodes_in_group("props").size()])
		if geysers != (3 if arena == "volcanic" else 0):
			problems.append("wrong number of geysers: %d" % geysers)
	elif frames == 170:
		if not game.pvp_fighting:
			problems.append("the round did not start")
		p1.position = rock_pt if rock_pt != Vector2.ZERO else Vector2(300.0, 1300.0)
		p2.position = Vector2(300.0, 1250.0)
		_shot_now("%s_floor" % arena)
		if arena == "volcanic":
			_geyser_test_start()
		else:
			_crystal_test_start()
	elif frames == 192:
		if arena == "volcanic":
			var gg = _geyser_at(1280.0)
			print("action frame: phase ", gg.phase(), " clock ", gg.clock, " erupting ", gg.erupting)
		if arena == "volcanic":
			p2.position = Vector2(1000.0, 1100.0)   # (out of the way, so the column shows in the picture)
		pass
	elif frames == 195:
		_shot_now("%s_action" % arena)
	elif frames == 215:
		if arena == "volcanic":
			_geyser_test_end()
		else:
			_crystal_test_end()
	elif frames == 260:
		_shot_now("%s_end" % arena)
	elif frames == 370:   # (the round restarted at frame 215: wait out its intro)
		_lava_test_start()
	elif frames == 450:
		_lava_test_end()
		return _finish()
	return false


func _geyser_test_start() -> void:
	var mid = _geyser_at(1280.0)
	# a geyser warns before it erupts
	mid.clock = 1.0
	if mid.phase() != "idle":
		problems.append("a geyser should be idle early in its cycle")
	mid.clock = mid.PVP_GEYSER_IDLE + 0.5
	if mid.phase() != "warn":
		problems.append("a geyser should warn before it erupts")
	_shot_now("volcanic_warning")
	# p2 stands in the middle vent, p1 well away; start the eruption
	mid.clock = mid.PVP_GEYSER_IDLE + mid.PVP_GEYSER_WARN + 0.01
	p2.position = mid.position
	p2.invuln_timer = 0.0
	p1.position = rock_pt
	p1.invuln_timer = 0.0
	hp_before = p2.hp
	game.set_meta("p1_hp", p1.hp)


func _geyser_test_end() -> void:
	var mid = _geyser_at(1280.0)
	print("geyser: mech inside %d -> %d (%d hits), mech outside %d -> %d" % [hp_before, p2.hp, mid.hit_log, game.get_meta("p1_hp"), p1.hp])
	if p2.hp >= hp_before or mid.hit_log == 0:
		problems.append("a mech standing in an erupting geyser was not hurt")
	if p2.hp < hp_before - 4 * mid.PVP_GEYSER_DAMAGE - 12:
		problems.append("a geyser hurt more than one eruption's worth")
	if p1.hp != game.get_meta("p1_hp"):
		problems.append("a mech outside the geysers was hurt")
	if game.pvp_stats[0].hits != 0 or game.pvp_stats[1].hits != 0:
		problems.append("a geyser hit counted as a mech's hit in the match stats")
	# the eruption is over by now: the vent goes quiet again
	if mid.phase() == "erupt" and mid.clock > mid.cycle() - 0.01:
		problems.append("eruption did not end")
	# between rounds the vents are quiet and start fresh
	game.pvp_fighting = false
	game._pvp_new_round()
	if absf(mid.clock - float(mid.get_meta("start_clock"))) > 0.001:
		problems.append("a new round should start the vents from the beginning")
	game.pvp_fighting = true


## LAVA CRACKS (volcanic only): a mech on a lava pixel loses health at about PVP_LAVA_DAMAGE every PVP_LAVA_TICK, one on
## basalt or in the air or on cover loses none, and the other arenas have no lava.
var lava_pt := Vector2.ZERO
var rock_pt := Vector2.ZERO


func _lava_test_start() -> void:
	p1.position = Vector2(300.0, 700.0)
	p1.invuln_timer = 0.0
	p2.invuln_timer = 0.0
	hp_before = p2.hp
	game.set_meta("p1_hp", p1.hp)
	if arena != "volcanic":
		p2.position = Vector2(900.0, 1100.0)
		if game.pvp_lava_burns(p2):
			problems.append("only the volcanic arena has lava")
		return
	if lava_pt == Vector2.ZERO or rock_pt == Vector2.ZERO:
		return
	print("lava test: lava at %s, rock at %s" % [lava_pt, rock_pt])
	p2.position = lava_pt
	p1.position = rock_pt
	# a jumping mech is safe: ask the same question with the mech in the air or on cover
	p1.position = lava_pt + Vector2(0.0, 0.0)
	p1.height = 60.0
	if game.pvp_lava_burns(p1):
		problems.append("a jumping mech was burned by the lava")
	p1.height = 0.0
	p1.floor_h = 40.0
	if game.pvp_lava_burns(p1):
		problems.append("a mech standing on cover was burned by the lava")
	p1.floor_h = 0.0
	p1.position = rock_pt
	game.set_meta("p1_hp", p1.hp)


## Finds a spot on a lava crack and a spot of plain rock (away from the geysers and the cover).
func _find_spots() -> void:
	var y := 760.0
	while y < 1200.0 and (lava_pt == Vector2.ZERO or rock_pt == Vector2.ZERO):
		var x := 300.0
		while x < 700.0:
			var at := Vector2(x, y)
			if lava_pt == Vector2.ZERO and game.pvp_lava_at(at) and game.pvp_lava_at(at + Vector2(20.0, 0.0)):
				lava_pt = at
			if rock_pt == Vector2.ZERO and _all_rock(at):
				rock_pt = at
			x += 10.0
		y += 10.0
	if lava_pt == Vector2.ZERO or rock_pt == Vector2.ZERO:
		problems.append("could not find lava and rock spots to test")
	else:
		print("lava test: lava at %s, rock at %s" % [lava_pt, rock_pt])


func _all_rock(at: Vector2) -> bool:
	for dx in [-40.0, -20.0, 0.0, 20.0, 40.0]:
		for dy in [-30.0, 0.0, 30.0]:
			if game.pvp_lava_at(at + Vector2(dx, dy)):
				return false
	return true


func _lava_test_end() -> void:
	if arena != "volcanic":
		if p2.hp != hp_before:
			problems.append("the other arena hurt a mech with lava")
		return
	var lost: int = hp_before - p2.hp
	print("lava: on the crack %d -> %d (lost %d in 80 frames), on rock P1 %d -> %d" % [hp_before, p2.hp, lost, game.get_meta("p1_hp"), p1.hp])
	# 80 frames = 1.33 s: ticks at 0, 0.3, 0.6, 0.9, 1.2 s = 5 ticks (the geysers are elsewhere)
	if lost < game.PVP_LAVA_DAMAGE * 3 or lost > game.PVP_LAVA_DAMAGE * 6:
		problems.append("lava damage rate is off: lost %d" % lost)
	if p1.hp != game.get_meta("p1_hp"):
		problems.append("a mech on plain rock was hurt")
	if game.pvp_stats[0].hits != 0 or game.pvp_stats[1].hits != 0:
		problems.append("lava hits were counted as mech hits")


func _crystal_test_start() -> void:
	for c in get_nodes_in_group("props"):
		if c.kind == "pvp_cr_cluster":
			crystal = c
	if crystal == null:
		problems.append("no crystal cluster in the arena")
		return
	for k in 40:
		crystal.hit(1.0, 3)
	print("crystal after 40 hits: hp %d / %d, broken %s, stage %d" % [crystal.hp, crystal.max_hp, crystal.broken, crystal.cover_stage])
	if crystal.hp != crystal.max_hp or crystal.broken or crystal.cover_stage != 0:
		problems.append("crystal cover took damage")
	game.explode(crystal.position, false, "", p1)
	if crystal.hp != crystal.max_hp or crystal.broken:
		problems.append("a blast hurt the crystal")
	# a shot from one side of the TALL crystal wall must not reach a mech on the other (real heights, 2026-12-20:
	# the cluster is low cover now, a gun fires over it; tools/test_pvp_aim.gd checks that)
	var wall = null
	for c in get_nodes_in_group("props"):
		if c.kind == "pvp_cr_wall":
			wall = c
	if wall == null:
		problems.append("no crystal wall in the arena")
		return
	p1.position = Vector2(wall.position.x - 260.0, wall.position.y)
	p2.position = Vector2(wall.position.x + 260.0, wall.position.y)
	p1.facing = 1.0
	p1.invuln_timer = 0.0
	p2.invuln_timer = 0.0
	hp_before = p2.hp
	Input.action_press("fire")


func _crystal_test_end() -> void:
	Input.action_release("fire")
	print("behind the crystal: P2 %d -> %d, crystal hp %d" % [hp_before, p2.hp, crystal.hp])
	if p2.hp < hp_before:
		problems.append("shots went through the crystal")
	if crystal.hp != crystal.max_hp:
		problems.append("shots damaged the crystal")



func _geyser_at(x: float):
	for g in get_nodes_in_group("pvp_geysers"):
		if is_equal_approx(g.position.x, x):
			return g
	problems.append("no geyser at x %.0f" % x)
	return get_nodes_in_group("pvp_geysers")[0]


func _finish() -> bool:
	print("PROBLEMS: ", problems if not problems.is_empty() else "none")
	quit(1 if not problems.is_empty() else 0)
	return false


func _shot_now(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png(shots.path_join("arena_" + name + ".png"))


## Random layouts: enough pieces, symmetric, none overlapping, off the start spots, off the geysers; a tall and a low piece.
func _check_layouts() -> void:
	var Main = load("res://scripts/main.gd")
	var Prop = load("res://scripts/prop.gd")
	var kinds := {}
	var min_obst := 99999.0
	for n in 300:
		var rng := RandomNumberGenerator.new()
		rng.seed = n
		if arena == "volcanic":   # a random vent layout first, as in a real battle: the cover keeps clear of it
			var rg := RandomNumberGenerator.new()
			rg.seed = n + 5000
			Main.pvp_geyser_spots = Main.pvp_geyser_layout(rg, Main.pvp_lava_image())
		var lay: Array = Main.pvp_cover_layout(rng, arena)
		if lay.size() < 4:
			problems.append("layout %d is too small (%d)" % [n, lay.size()])
			return
		for e in lay:
			kinds[e[0]] = true
			if not Main.PVP_ARENA_KINDS[arena].has(e[0]):
				problems.append("layout %d has cover from another arena (%s)" % [n, e[0]])
				return
			var at := Vector2(e[1], e[2])
			var twin: Vector2 = Main.PVP_MIDDLE * 2.0 - at
			if not lay.any(func(o): return o[0] == e[0] and Vector2(o[1], o[2]).distance_to(twin) < 1.0):
				problems.append("layout %d is not symmetric" % n)
				return
			for s in Main.PVP_SPAWN:
				if at.distance_to(s) < 250.0:
					problems.append("layout %d has cover on a start spot" % n)
					return
			if arena == "volcanic" and not Main._geyser_clear(arena, e[0], at):
				problems.append("layout %d has cover on a geyser" % n)
				return
			if arena == "volcanic":
				if not _rock_all_round(Main.pvp_lava_image(), at, Prop.KINDS[e[0]]):
					problems.append("layout %d: %s is not wholly on rock" % [n, e[0]])
					return
				for g in Main.pvp_geyser_spots:
					min_obst = minf(min_obst, at.distance_to(g))
				for o in lay:
					if o != e:
						min_obst = minf(min_obst, at.distance_to(Vector2(o[1], o[2])))
			for o in lay:
				if o != e and absf(o[1] - at.x) < Prop.KINDS[o[0]].half_w + Prop.KINDS[e[0]].half_w and absf(o[2] - at.y) < Prop.KINDS[o[0]].half_d + Prop.KINDS[e[0]].half_d:
					problems.append("layout %d has pieces on top of each other" % n)
					return
	Main.pvp_geyser_spots = []
	print("%s layouts: kinds used %s" % [arena, kinds.keys()])
	if arena == "volcanic":
		print("volcanic obstacles: closest two (cover or vent) %.0f units apart" % min_obst)
		if min_obst < 140.0:
			problems.append("obstacles too close together (%.0f)" % min_obst)
	if arena == "crystal":
		for k in kinds:
			if not Prop.KINDS[k].get("indestructible", false):
				problems.append("%s is not indestructible" % k)


## The ARENA option: saved, cycles, RANDOM resolves to a real arena.
func _check_options(profile) -> void:
	if profile.pvp_opts().arena != "steel":
		problems.append("the default arena should be the steel deck")
	profile.set_pvp_opt("arena", "bogus")
	if profile.pvp_opts().arena != "steel":
		problems.append("an unknown arena should fall back to steel")
	profile.set_pvp_opt("arena", "random")
	var seen := {}
	for i in 120:
		seen[profile.pvp_arena_pick()] = true
	if seen.size() != 4 or seen.has("random"):
		problems.append("RANDOM should pick steel, volcanic, crystal and frost (got %s)" % [seen.keys()])
	profile.set_pvp_opt("arena", "volcanic")
	if profile.pvp_arena_pick() != "volcanic":
		problems.append("a chosen arena should stay chosen")
	profile.set_pvp_opt("arena", "steel")


## RANDOM VENTS (volcanic): over 300 layouts every vent's whole fissure is on grey rock (also checked with a wider margin than
## the layout uses), clear of the cover, the start spots and the edges, the vents are spread apart, the pair is point-symmetric,
## and the layouts differ from seed to seed.
func _check_geyser_layouts() -> void:
	var Main = load("res://scripts/main.gd")
	var Prop = load("res://scripts/prop.gd")
	var img: Image = Main.pvp_lava_image()
	var seen := {}
	var tries := 0
	var worst_apart := 99999.0
	var lo_x := 99999.0
	var hi_x := 0.0
	var lo_c := 99999.0
	var hi_c := 0.0
	for n in 300:
		var rng := RandomNumberGenerator.new()
		rng.seed = 900 + n
		var cover: Array = [["pvp_slab", 560.0, 650.0], ["pvp_basalt", 2000.0, 1200.0]] if n % 2 == 0 else []
		var lay: Array = Main.pvp_geyser_layout(rng, img, cover)
		tries += Main.pvp_geyser_tries
		if lay.size() != Main.PVP_GEYSER_COUNT:
			problems.append("geyser layout %d has %d vents" % [n, lay.size()])
			return
		seen[str(lay)] = true
		lo_x = minf(lo_x, lay[1].x)
		hi_x = maxf(hi_x, lay[1].x)
		lo_c = minf(lo_c, lay[0].x)
		hi_c = maxf(hi_c, lay[0].x)
		for i in lay.size():
			var at: Vector2 = lay[i]
			if not Main.geyser_on_rock(img, at):
				problems.append("geyser layout %d: vent %d is not wholly on rock" % [n, i])
				return
			# a finer look (24 angles x 3 rings): no glowing lava anywhere in the footprint
			for a in 24:
				for r in [1.0, 0.75, 0.4]:
					var q: Vector2 = at + Vector2(cos(a * TAU / 24.0) * (Main.PVP_GEYSER_FOOT.x), sin(a * TAU / 24.0) * (Main.PVP_GEYSER_FOOT.y)) * r
					var px: Vector2i = load("res://scripts/pvp_arena_art.gd").floor_pixel(q, img.get_width(), img.get_height())
					if load("res://scripts/pvp_arena_art.gd").is_lava_pixel(img.get_pixelv(px)):
						problems.append("geyser layout %d: lava near vent %d" % [n, i])
						return
			if at.x < Main.PVP_GEYSER_X.x or at.x > Main.PVP_GEYSER_X.y or at.y < Main.PVP_GEYSER_Y.x or at.y > Main.PVP_GEYSER_Y.y:
				problems.append("geyser layout %d: vent %d near the edge" % [n, i])
				return
			for s in Main.PVP_SPAWN:
				if at.distance_to(s) < Main.PVP_GEYSER_SPAWN_CLEAR:
					problems.append("geyser layout %d: vent on a start spot" % n)
					return
			for j in range(i + 1, lay.size()):
				worst_apart = minf(worst_apart, at.distance_to(lay[j]))
				if at.distance_to(lay[j]) < Main.PVP_GEYSER_APART - 1.0:
					problems.append("geyser layout %d: vents too close" % n)
					return
			for e in cover:
				var me: Dictionary = Prop.KINDS[e[0]]
				if absf(e[1] - at.x) < me.half_w + Main.PVP_GEYSER_CLEAR.x and absf(e[2] - at.y) < me.half_d + Main.PVP_GEYSER_CLEAR.y:
					problems.append("geyser layout %d: vent in the cover" % n)
					return
		if lay[1].distance_to(Main.PVP_MIDDLE * 2.0 - lay[2]) > 1.0:
			problems.append("geyser layout %d: the pair is not symmetric" % n)
			return
	print("geyser layouts: 300 ok, %d different, %.1f candidates per layout, closest vents %.0f apart, pair x %.0f..%.0f, lone x %.0f..%.0f" % [seen.size(), tries / 300.0, worst_apart, lo_x, hi_x, lo_c, hi_c])
	if seen.size() < 290:
		problems.append("geyser layouts barely differ (%d of 300)" % seen.size())


## A fine look (every 3 units, the piece's width and depth + 24): no glowing lava or red gap edge anywhere under a cover piece.
func _rock_all_round(img: Image, at: Vector2, kind: Dictionary) -> bool:
	var Art = load("res://scripts/pvp_arena_art.gd")
	var y: float = -(kind.half_d + 24.0)
	while y <= kind.half_d + 24.0:
		var x: float = -(kind.half_w + 24.0)
		while x <= kind.half_w + 24.0:
			var px: Vector2i = Art.floor_pixel(at + Vector2(x, y), img.get_width(), img.get_height())
			if not Art.is_rock_pixel(img.get_pixelv(px)):
				return false
			x += 3.0
		y += 3.0
	return true
