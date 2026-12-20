extends SceneTree
## PvP arena: aiming and cover (the parent, 2026-12-19: "obstacles blocking shots unexpectedly"). On a throwaway
## profile, with a pinned cover layout, it checks that
##   1. cover stops a shot only on its real base (not 34 units in front of and behind it),
##   2. a mech standing next to cover can fire along it, and away from it in every direction,
##   3. nobody fires THROUGH cover they are pressed against (long barrels: Glacior, Voltwing, Rift Titan),
##   4. the aim help never turns a shot into cover, and still helps when the line is clear,
##   5. a fan (the Spread Blaster) keeps its spread inside the aim help's reach,
##   6. a fast shot cannot skip the corner of a piece of cover, and
##   7. a mech in front of cover is hit, a mech behind it is not,
## and the parent's picks of 2026-12-19:
##   8. P1 the LIGHT aim help reaches the whole arena (no cliff at 760 units), brings a shot in on a mech that stands
##      still or dawdles, and is dodged by a side-step,
##   9. P2 the 8 direction click is 2 degrees in the arena (6 in a stage),
##  10. P4 a mech's hit area grows with its size in depth,
##  11. P7 piercing guns stop at cover (the three beam specials do not),
##  12. P8 cover does not shield a mech standing on top of it,
## and REAL HEIGHTS (the parent, 2026-12-20, after playing: shots were judged "from the foot of the mech, rather than
## the true height of the cannon"; he chose true X, Y, Z and taller cover):
##  13. a gun fires OVER cover lower than itself, and a shot lower than the cover is still stopped by it,
##  14. tall cover (taller than the guns) stops them, and a Titan's higher gun fires over it,
##  15. guns TILT at the mech they point at: a Titan's shot comes down to a small mech (level, it flies over its head),
##  16. a jump dodges a shot that passes under the feet,
##  17. a shot fired downwards ends on the floor,
##  18. the gun tilts at the HEAD of a mech whose chest is hidden behind cover, and
##  19. every arena's layout has cover taller than the guns, and something low,
## and (the parent, 2026-12-20: shot hits did not show the other mech's hit animation):
##  20. a mech hit by a shot FLINCHES (its hurt pose) without being stunned.
##   godot --headless --path . --fixed-fps 60 --quit-after 400 -s tools/test_pvp_aim.gd

const DT := 1.0 / 60.0
const COVER := [["pvp_barrier", 1280.0, 925.0], ["pvp_crates", 700.0, 700.0], ["pvp_barrier_v", 1900.0, 700.0],
	["pvp_container", 1280.0, 600.0], ["pvp_container_low", 2150.0, 1000.0]]
var frames := 0
var game
var p1
var p2
var problems: Array = []
var lift := 180.0     # how high the test's own shots fly (_shot): under every mech's head, over the low container
var tilt := 0.0       # ...and their tilt (the height gained for each unit across the floor)
var last_shot = null
var before := {}     # each cover's health before the shot under test


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.owned = ["rustback"]
		profile.data.p2_selected = "rustback"
		profile.current_stage = 0
		profile.pvp = true
		var main_script = load("res://scripts/main.gd")
		main_script.pvp_cover_fixed = COVER
		main_script.pvp_arena_fixed = "steel"
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
	elif frames == 170:
		p1 = game.players[0]
		p2 = game.players[1]
		if not game.pvp_fighting:
			problems.append("the round did not start")
		else:
			_base()
			_next_to_cover()
			_through_cover()
			_aim_help()
			_fan()
			_corner()
			_shielded()
			_light_help()
			_click()
			_depth_by_size()
			_piercing()
			_on_top()
			_over_low()
			_tall_and_titan()
			_guns_tilt()
			_jump()
			_floor()
			_head()
			_layouts()
			_flinch()
		print("PROBLEMS: ", problems if not problems.is_empty() else "none")
		quit(1 if not problems.is_empty() else 0)
	return false


func _cover(kind: String):
	for c in get_nodes_in_group("props"):
		if c.kind == kind:
			return c
	return null


func _place(p, pos: Vector2, face := 1.0) -> void:
	p.position = pos
	p.facing = face
	p.height = 0.0
	p.floor_h = 0.0
	p.invuln_timer = 0.0
	p.hurt_timer = 0.0
	for r in get_nodes_in_group("rivals"):
		r._follow()


## Before every shot under test: no other shots in the air, the other mech on full health, the cover's health noted
## (a gun pressed against cover strikes it the moment it fires).
func _clear_shots() -> void:
	for s in game.shots:
		if s.active:
			s.active = false     # (not _stop(): a Thunderstrike would draw its strike)
			s.visible = false
			s.set_physics_process(false)
	p2.hp = p2.max_hp
	p2.invuln_timer = 0.0
	before.clear()
	for c in get_nodes_in_group("props"):
		before[c] = c.hp


## Step every flying shot to its end. Returns what was hit: "p2", the cover's kind, or "".
## `walk`: the other mech walks this way (units a second) while the shots fly.
func _fly(walk := Vector2.ZERO) -> String:
	var n := 0
	var any := true
	while any and n < 600:
		any = false
		if walk != Vector2.ZERO:
			p2.position += walk * DT
			for r in get_nodes_in_group("rivals"):
				r._follow()
		for s in game.shots:
			if s.active:
				s._physics_process(DT)
				any = true
		n += 1
	var what := ""
	for c in before:
		if c.hp < before[c]:
			what = c.kind
			c.hp = before[c]
	if p2.hp < p2.max_hp:
		what = "p2" if what == "" else what + "+p2"
	return what


## One shot from a floor point, with or without the aim help.
func _shot(pos: Vector2, aim: Vector2, kind: String, help: bool, drift := 0.0, walk := Vector2.ZERO) -> Dictionary:
	_clear_shots()
	game.fire_player_shot(pos, aim, kind, lift, drift, p1, 0.0, tilt)
	var s = null
	for x in game.shots:
		if x.active:
			s = x
	last_shot = s
	if s == null:
		return {"hit": "nothing was fired", "left": Vector2.ZERO}
	if not help:
		s.target = null
		s.aim = aim.normalized()
		s.dir = 1.0 if s.aim.x >= 0.0 else -1.0
	var left: Vector2 = s.aim
	return {"hit": _fly(walk), "left": left}


## The real thing: the mech fires its gun along `aim`.
func _trigger(aim: Vector2) -> String:
	_clear_shots()
	p1.aim_dir = aim
	p1.fire_cooldown = 0.0
	p1.heat.clear()
	p1.overheated.clear()
	p1.attacking = false
	p1.try_fire()
	return _fly()


# 1. the real base
func _base() -> void:
	_place(p2, Vector2(2500.0, 540.0), -1.0)
	for kind in ["pvp_barrier", "pvp_crates", "pvp_barrier_v"]:
		var c = _cover(kind)
		var deep: float = c.stats.half_d
		for dy in [-deep - 10.0, deep + 10.0, -deep + 2.0, 0.0, deep - 2.0]:
			_place(p1, Vector2(c.position.x - c.stats.half_w - 300.0, c.position.y + dy))
			var r := _shot(p1.position + Vector2(60.0, 0.0), Vector2(1, 0), "bolt", false)
			var want: bool = absf(dy) < deep
			if (r.hit == kind) != want:
				problems.append("%s: a level shot %d from its middle line should %s (it hit: '%s')" % [kind, dy, "be stopped" if want else "pass", r.hit])
		for dx in [-c.stats.half_w - 10.0, c.stats.half_w + 10.0, 0.0]:
			var r := _shot(Vector2(c.position.x + dx, c.position.y + 250.0), Vector2(0, 1), "bolt", false)
			var want: bool = absf(dx) < c.stats.half_w
			if (r.hit == kind) != want:
				problems.append("%s: a shot into the screen %d from its middle should %s (it hit: '%s')" % [kind, dx, "be stopped" if want else "pass", r.hit])
	print("1 real base: checked")


# 2. standing next to cover: along it, and away from it
func _next_to_cover() -> void:
	_place(p2, Vector2(2500.0, 540.0), -1.0)
	var count := 0
	for id in ["rustback", "colossus", "glacior"]:
		p1.setup(id, "blaster", "")
		for kind in ["pvp_barrier", "pvp_crates", "pvp_barrier_v"]:
			var c = _cover(kind)
			# as close as a mech can walk: in front (the camera side), behind, and at each end
			var spots := {"in front": Vector2(0.0, c.stats.half_d + 11.0), "behind": Vector2(0.0, -c.stats.half_d - 11.0),
				"left end": Vector2(-c.stats.half_w - 27.0, 0.0), "right end": Vector2(c.stats.half_w + 27.0, 0.0)}
			for spot in spots:
				var off: Vector2 = spots[spot]
				var to_cover := Vector2(-off.x, off.y).normalized()     # in aim space (y into the screen)
				for i in 8:
					var aim := Vector2(cos(i * PI / 4.0), sin(i * PI / 4.0))
					if aim.dot(to_cover) > 0.1:
						continue      # (aimed at the cover: of course it is hit)
					for face in [1.0, -1.0]:
						if absf(aim.x) > 0.2 and signf(aim.x) != face:
							continue
						_place(p1, c.position + off, face)
						count += 1
						var hit := _trigger(aim)
						if hit.begins_with(kind):
							problems.append("%s %s of the %s, facing %s, aiming %d degrees (not at it): its own cover swallowed the shot" % [
								id, spot, kind, "right" if face > 0.0 else "left", i * 45])
	# along a barrier, feet 12 clear of its front face
	p1.setup("rustback", "blaster", "")
	var b = _cover("pvp_barrier")
	_place(p1, Vector2(b.position.x - b.stats.half_w - 150.0, b.position.y + b.stats.half_d + 12.0))
	var along := _trigger(Vector2(1, 0))
	if along != "":
		problems.append("firing along a barrier from 12 units in front of it hit '%s'" % along)
	print("2 next to cover: %d shots fired past or away from it" % count)


# 3. pressed against cover, aiming into it
func _through_cover() -> void:
	# (mechs whose gun is lower than the cover; Voltwing's jaws and Phoenix's barrel reach right past the thin pieces.
	# The Titans' guns are higher than this cover and fire over it: check 14)
	for id in ["rustback", "voltwing", "phoenix", "inferno"]:
		p1.setup(id, "blaster", "")
		for kind in ["pvp_barrier_v", "pvp_crates"]:
			var c = _cover(kind)
			for face in [1.0, -1.0]:
				_place(p1, Vector2(c.position.x - face * (c.stats.half_w + 27.0), c.position.y), face)
				_place(p2, Vector2(c.position.x + face * (c.stats.half_w + 200.0), c.position.y), -face)
				var hit := _trigger(Vector2(face, 0.0))
				if hit != kind:
					problems.append("%s pressed against the %s, firing into it (facing %d): hit '%s', not the cover" % [id, kind, face, hit])
	p1.setup("rustback", "blaster", "")
	p1.aim_dir = Vector2(1, 0)
	print("3 no firing through cover: checked")


# 4. the aim help and cover
func _aim_help() -> void:
	var b = _cover("pvp_barrier")
	_place(p1, Vector2(b.position.x - 350.0, b.position.y))
	# hidden right behind the barrier: aiming 20 degrees past it must stay 20 degrees past it
	_place(p2, Vector2(b.position.x + 250.0, b.position.y), -1.0)
	var a := deg_to_rad(20.0)
	var r := _shot(p1.position, Vector2(cos(a), sin(a)), "bolt", true)
	if r.hit != "" or absf(rad_to_deg(r.left.angle()) - 20.0) > 0.5:
		problems.append("the other mech is hidden behind the barrier: a shot aimed 20 degrees past it left at %.1f degrees and hit '%s'" % [rad_to_deg(r.left.angle()), r.hit])
	# in plain view past the barrier's far corner: the help may turn the shot, and it must arrive
	_place(p2, Vector2(b.position.x + 60.0, b.position.y - 75.0), -1.0)
	for deg in [6.0, 12.0, 20.0]:
		a = deg_to_rad(deg)
		r = _shot(p1.position, Vector2(cos(a), sin(a)), "bolt", true)
		if r.hit != "p2":
			problems.append("the other mech stands in view behind the barrier's corner: a helped shot aimed at %d degrees hit '%s'" % [deg, r.hit])
	# open floor: the help still helps
	_place(p1, Vector2(300.0, 1250.0))
	_place(p2, Vector2(900.0, 1250.0), -1.0)
	a = deg_to_rad(10.0)
	r = _shot(p1.position, Vector2(cos(a), sin(a)), "bolt", true)
	if r.hit != "p2":
		problems.append("open floor, 600 apart, aimed 10 degrees off: the aim help should bring the shot in (hit '%s')" % r.hit)
	print("4 aim help and cover: checked")


# 5. a fan keeps its spread
func _fan() -> void:
	_place(p1, Vector2(300.0, 1250.0))
	_place(p2, Vector2(900.0, 1100.0), -1.0)
	var to: Vector2 = p2.position - p1.position
	var straight := rad_to_deg(Vector2(to.x, -to.y).angle())
	var left := []
	var hits := 0
	for d in [-160.0, 0.0, 160.0]:
		var r := _shot(p1.position, Vector2(1, 0), "spread", true, d)
		left.append(rad_to_deg(r.left.angle()) - straight)
		hits += 1 if r.hit == "p2" else 0
	print("5 fan at a mech 600 away, off the aim: pellets leave %.1f / %.1f / %.1f degrees from the line to it, %d hit" % [left[0], left[1], left[2], hits])
	# (the light help turns the fan most of the way at the muzzle, FLOOR_PULL, and bends the middle pellet the rest)
	if absf(left[1]) > 7.0 or left[0] - left[1] < 8.0 or left[1] - left[2] < 8.0:
		problems.append("the fan should be turned towards the target as a whole and keep its spread (pellets left at %s)" % [left])
	if hits != 1:
		problems.append("only the middle pellet of the fan should reach a mech 600 away (%d did)" % hits)


# 6. a fast shot across a corner
func _corner() -> void:
	_place(p2, Vector2(2500.0, 540.0), -1.0)
	var c = _cover("pvp_crates")
	var missed := 0
	var tried := 0
	# 45 degree shots that clip 4 units into the near corner, started at many offsets along their line
	var corner: Vector2 = c.position + Vector2(-c.stats.half_w - 6.0, c.stats.half_d + 6.0)
	for i in 40:
		var start: Vector2 = corner + Vector2(4.0, -4.0).rotated(0.0) + Vector2(-1.0, 1.0) * (200.0 + i * 1.7) + Vector2(4.0, 4.0)
		_place(p1, start + Vector2(-80.0, 0.0))
		tried += 1
		var r := _shot(start, Vector2(1, 1), "firemissile", false)
		if not str(r.hit).begins_with("pvp_crates"):
			missed += 1
	print("6 corner: %d of %d fast shots that clip the corner were stopped" % [tried - missed, tried])
	if missed > 0:
		problems.append("%d of %d fast shots skipped the corner of the crates" % [missed, tried])


# 7. in front of cover = hit, behind = shielded
func _shielded() -> void:
	var b = _cover("pvp_barrier")
	_place(p1, Vector2(b.position.x - 500.0, b.position.y))
	_place(p2, Vector2(b.position.x - b.stats.half_w - 40.0, b.position.y), -1.0)
	var r := _shot(p1.position + Vector2(60.0, 0.0), Vector2(1, 0), "bolt", true)
	if r.hit != "p2":
		problems.append("a mech standing in FRONT of the barrier should be hit (hit '%s')" % r.hit)
	_place(p2, Vector2(b.position.x + b.stats.half_w + 40.0, b.position.y), -1.0)
	r = _shot(p1.position + Vector2(60.0, 0.0), Vector2(1, 0), "bolt", true)
	if r.hit != "pvp_barrier":
		problems.append("a mech standing BEHIND the barrier should be shielded (hit '%s')" % r.hit)
	# a fast shot, both in one step's reach: the nearer thing is what it hits
	r = _shot(p1.position + Vector2(60.0, 0.0), Vector2(1, 0), "firemissile", true)
	if r.hit != "pvp_barrier":
		problems.append("a fast shot at a mech behind the barrier should stop on the barrier (hit '%s')" % r.hit)
	print("7 shielded: checked")


# 8. P1: the light aim help
func _light_help() -> void:
	var shot_script = load("res://scripts/player_shot.gd")
	var line := ""
	for kind in ["bolt", "rail"]:
		for dist in [300.0, 700.0, 800.0, 1200.0, 2000.0]:
			_place(p1, Vector2(250.0, 1290.0))
			_place(p2, Vector2(250.0 + dist, 1290.0), -1.0)
			var cone: float = shot_script.floor_cone(dist)
			var inside := _shot(p1.position, Vector2.RIGHT.rotated(cone * 0.8), kind, true)
			var outside := _shot(p1.position, Vector2.RIGHT.rotated(cone * 1.6), kind, true)
			if kind == "bolt":
				line += "  %d: %.1f" % [dist, rad_to_deg(cone)]
			if inside.hit != "p2":
				problems.append("%s at a mech standing %d away, aimed %.1f degrees off (inside the help's cone): hit '%s'" % [kind, dist, rad_to_deg(cone * 0.8), inside.hit])
			if outside.hit == "p2":
				problems.append("%s at a mech %d away, aimed %.1f degrees off (well outside the cone) should miss" % [kind, dist, rad_to_deg(cone * 1.6)])
	print("8 light aim help, cone in degrees by distance:", line)
	# light: a side-step dodges, a dawdle does not
	_place(p1, Vector2(250.0, 1290.0))
	_place(p2, Vector2(1250.0, 1290.0), -1.0)
	var dodge := _shot(p1.position, Vector2(1, 0), "bolt", true, 0.0, Vector2(0.0, -300.0))
	_place(p2, Vector2(1250.0, 1290.0), -1.0)
	var dawdle := _shot(p1.position, Vector2(1, 0), "bolt", true, 0.0, Vector2(0.0, -40.0))
	print("  1000 away, walking across the shot at 300: '%s'; at 40: '%s'" % [dodge.hit, dawdle.hit])
	if dodge.hit == "p2":
		problems.append("a mech side-stepping at full speed, 1000 away, should dodge a bolt (the help is LIGHT)")
	if dawdle.hit != "p2":
		problems.append("a mech dawdling at 40 units a second, 1000 away, should still be hit (hit '%s')" % dawdle.hit)


# 9. P2: the click
func _click() -> void:
	var player_script = load("res://scripts/player.gd")
	var cfg = load("res://scripts/config.gd")
	var a4: float = rad_to_deg(player_script.snap_aim(deg_to_rad(4.0)))
	var a1: float = rad_to_deg(player_script.snap_aim(deg_to_rad(1.5)))
	var a47: float = rad_to_deg(player_script.snap_aim(deg_to_rad(46.5)))
	cfg.free_aim = false
	var stage4: float = rad_to_deg(player_script.snap_aim(deg_to_rad(4.0)))
	cfg.free_aim = true
	print("9 click: in the arena 4.0 -> %.1f, 1.5 -> %.1f, 46.5 -> %.1f; in a stage 4.0 -> %.1f" % [a4, a1, a47, stage4])
	if absf(a4 - 4.0) > 0.01 or absf(a1) > 0.01 or absf(a47 - 45.0) > 0.01:
		problems.append("the arena's click should be 2 degrees (4.0 -> %.1f, 1.5 -> %.1f, 46.5 -> %.1f)" % [a4, a1, a47])
	if absf(stage4) > 0.01:
		problems.append("a stage's click should still be 6 degrees (4.0 -> %.1f)" % stage4)


# 10. P4: hit depth by mech size
func _depth_by_size() -> void:
	var stand_in = null
	for r in get_nodes_in_group("rivals"):
		if r.mech == p2:
			stand_in = r
	for row in [["sparrow", 28.0, 33.0], ["rustback", 31.0, 37.0], ["colossus", 41.0, 48.0], ["dreadblaze", 51.0, 58.0]]:
		p2.setup(row[0], "blaster", "")
		stand_in.stats.size = p2.size      # (the stand-in reads its mech's size when the arena is built)
		_place(p2, Vector2(1500.0, 1250.0), -1.0)
		for depth in [row[1], -row[1], row[2], -row[2]]:
			var r := _shot(Vector2(1000.0, 1250.0 + depth), Vector2(1, 0), "bolt", false)
			var want: bool = absf(depth) == row[1]
			if (r.hit == "p2") != want:
				problems.append("%s (size %.2f): a level shot %d from its feet should %s" % [row[0], p2.size, depth, "hit" if want else "miss"])
	p2.setup("rustback", "blaster", "")
	stand_in.stats.size = p2.size
	print("10 hit depth by size: checked")


# 11. P7: piercing guns and cover
func _piercing() -> void:
	var c = _cover("pvp_crates")
	_place(p1, Vector2(c.position.x - 400.0, c.position.y))
	_place(p2, Vector2(c.position.x + 300.0, c.position.y), -1.0)
	for kind in ["plasma", "zap", "laser", "sonic", "saw", "rail", "lava", "voidstream", "frostlance", "voltspit", "dreadfire", "blazefire"]:
		var r := _shot(p1.position + Vector2(60.0, 0.0), Vector2(1, 0), kind, true)
		if r.hit != "pvp_crates":
			problems.append("%s (a piercing shot) should stop at the crates (hit '%s')" % [kind, r.hit])
	for kind in ["dreadbeam", "blazebeam", "riftlance"]:
		var r := _shot(p1.position + Vector2(60.0, 0.0), Vector2(1, 0), kind, true)
		if not str(r.hit).ends_with("p2"):
			problems.append("%s (a beam special) should burn through the crates (hit '%s')" % [kind, r.hit])
	# they still pierce a mech: a rail slug goes on through the mech to the cover behind it
	_place(p2, Vector2(c.position.x - 150.0, c.position.y), -1.0)
	var r := _shot(p1.position + Vector2(60.0, 0.0), Vector2(1, 0), "rail", true)
	if r.hit != "pvp_crates+p2":
		problems.append("a rail slug should go through a mech and stop on the crates behind it (hit '%s')" % r.hit)
	print("11 piercing guns stop at cover: checked")


# 12. P8: a mech on top of cover
func _on_top() -> void:
	var c = _cover("pvp_container_low")
	_place(p1, Vector2(c.position.x - 480.0, c.position.y))
	_place(p2, c.position, -1.0)
	p2.height = c.stats.height
	p2.floor_h = c.stats.height
	for r in get_nodes_in_group("rivals"):
		r._follow()
	# the real gun tilts up at it and the shot clears the container's edge
	var hit := _trigger(Vector2(1, 0))
	if hit != "p2":
		problems.append("a mech standing on the low container should be hit by the gun of a mech on the floor (hit '%s')" % hit)
	# a level shot at the height of its body hits it too
	lift = c.stats.height + 80.0
	var r := _shot(p1.position + Vector2(60.0, 0.0), Vector2(1, 0), "bolt", false)
	if r.hit != "p2":
		problems.append("a mech standing on the low container should be hit by a level shot at its body (hit '%s')" % r.hit)
	# a shot lower than the container's top is stopped by the container, under the mech's feet
	lift = c.stats.height - 40.0
	r = _shot(p1.position + Vector2(60.0, 0.0), Vector2(1, 0), "bolt", false)
	if r.hit != "pvp_container_low":
		problems.append("a shot lower than the container's top should stop on it, not reach the mech on top (hit '%s')" % r.hit)
	lift = 180.0
	print("12 on top of cover: checked")


# 13. over low cover
func _over_low() -> void:
	var c = _cover("pvp_container_low")
	_place(p1, Vector2(c.position.x - c.stats.half_w - 150.0, c.position.y))
	_place(p2, Vector2(c.position.x + c.stats.half_w + 150.0, c.position.y), -1.0)
	p1.setup("rustback", "blaster", "")
	var hit := _trigger(Vector2(1, 0))
	if hit != "p2":
		problems.append("a Rustback (gun about 220 up) should fire over the low container (140) and hit the mech beyond it (hit '%s')" % hit)
	lift = 100.0
	var r := _shot(p1.position + Vector2(60.0, 0.0), Vector2(1, 0), "bolt", false)
	if r.hit != "pvp_container_low":
		problems.append("a level shot 100 up should be stopped by the low container (140) (hit '%s')" % r.hit)
	lift = 180.0
	r = _shot(p1.position + Vector2(60.0, 0.0), Vector2(1, 0), "bolt", false)
	if r.hit != "p2":
		problems.append("a level shot 180 up should pass over the low container (140) and hit the mech (hit '%s')" % r.hit)
	print("13 over low cover: checked")


# 14. tall cover, and a Titan's gun
func _tall_and_titan() -> void:
	var shot_script = load("res://scripts/player_shot.gd")
	var highest := 0.0
	var by := ""
	for id in ["rustback", "sparrow", "grunt", "stormcaller", "viper", "ironclad", "medic", "phoenix", "specter", "inferno",
			"dreadferno", "dreadblaze", "shivertail", "voltwing"]:
		p1.setup(id, "blaster", "")
		var h: float = p1.muzzle_level().y
		if h > highest:
			highest = h
			by = id
	for kind in ["pvp_barrier", "pvp_barrier_v", "pvp_container", "pvp_container_v", "pvp_crates", "pvp_slab", "pvp_fr_pillar",
			"pvp_cr_wall", "pvp_cr_spire"]:
		var top: float = load("res://scripts/prop.gd").KINDS[kind].height
		if top < highest + shot_script.SHOT_FAT:
			problems.append("%s is tall cover, but at %d it is lower than %s's gun (%d)" % [kind, top, by, highest])
	var c = _cover("pvp_barrier")
	_place(p1, Vector2(c.position.x - 400.0, c.position.y))
	_place(p2, Vector2(c.position.x + 400.0, c.position.y), -1.0)
	for id in ["rustback", "dreadblaze", "voltwing"]:
		p1.setup(id, "blaster", "")
		var hit := _trigger(Vector2(1, 0))
		if hit != "pvp_barrier":
			problems.append("%s's shot at a mech behind the tall barrier should stop on the barrier (hit '%s')" % [id, hit])
	p1.setup("colossus", "blaster", "")
	var over := _trigger(Vector2(1, 0))
	if over != "p2":
		problems.append("Colossus's gun (391 up) is higher than the barrier (270): it should fire over it and hit the mech beyond (hit '%s')" % over)
	p1.setup("rustback", "blaster", "")
	print("14 tall cover: no gun but a Titan's is higher than it (the highest, %s's, is %d up); Colossus fires over" % [by, highest])


# 15. guns tilt at their target
func _guns_tilt() -> void:
	p1.setup("colossus", "blaster", "")
	var gun: float = p1.muzzle_level().y
	var line := ""
	for dist in [250.0, 600.0, 1500.0]:
		_place(p1, Vector2(300.0, 1290.0))
		_place(p2, Vector2(300.0 + dist, 1290.0), -1.0)
		var hit := _trigger(Vector2(1, 0))
		line += "  %d: tilt %.2f" % [dist, p1.aim_rise]
		if hit != "p2":
			problems.append("Colossus firing at a Rustback %d away on open floor should hit it: the gun tilts down (hit '%s', tilt %.2f)" % [dist, hit, p1.aim_rise])
		if p1.aim_rise >= 0.0:
			problems.append("Colossus's gun should tilt DOWN at a Rustback %d away (tilt %.2f)" % [dist, p1.aim_rise])
	# held level at its own height, the same shot flies over the Rustback's head
	_place(p2, Vector2(900.0, 1290.0), -1.0)
	lift = gun
	var r := _shot(p1.position + Vector2(60.0, 0.0), Vector2(1, 0), "bolt", false)
	lift = 180.0
	if r.hit == "p2":
		problems.append("a level shot %d up should fly over a Rustback's head (225)" % gun)
	# nobody near the aim: the gun is level
	p1.aim_dir = Vector2(-1, 0)
	if p1.arena_rise() != 0.0:
		problems.append("with nobody near the aim the gun should be level (tilt %.2f)" % p1.arena_rise())
	p1.setup("rustback", "blaster", "")
	p1.aim_dir = Vector2(1, 0)
	print("15 guns tilt (Colossus, gun %d up, at a Rustback):%s" % [gun, line])


# 16. a jump dodges
func _jump() -> void:
	_place(p1, Vector2(300.0, 1290.0))
	_place(p2, Vector2(900.0, 1290.0), -1.0)
	lift = 100.0
	var r := _shot(p1.position + Vector2(60.0, 0.0), Vector2(1, 0), "bolt", false)
	if r.hit != "p2":
		problems.append("a level shot 100 up should hit a mech standing on the floor (hit '%s')" % r.hit)
	p2.height = 130.0
	for s in get_nodes_in_group("rivals"):
		s._follow()
	r = _shot(p1.position + Vector2(60.0, 0.0), Vector2(1, 0), "bolt", false)
	if r.hit == "p2":
		problems.append("a level shot 100 up should pass under a mech that has jumped 130 up")
	p2.height = 0.0
	lift = 180.0
	print("16 a jump dodges: checked")


# 17. down to the floor
func _floor() -> void:
	_place(p1, Vector2(300.0, 1290.0))
	_place(p2, Vector2(2400.0, 560.0), -1.0)
	lift = 200.0
	tilt = -0.5
	var r := _shot(Vector2(400.0, 1290.0), Vector2(1, 0), "bolt", false)
	tilt = 0.0
	lift = 180.0
	var flew: float = last_shot.position.x - 400.0
	if r.hit != "" or flew < 380.0 or flew > 440.0:
		problems.append("a shot fired from 200 up, falling 1 in 2, should end on the floor about 400 on (it flew %d and hit '%s')" % [flew, r.hit])
	print("17 down to the floor: a shot from 200 up falling 1 in 2 ended %d on" % flew)


# 18. the head of a mech whose chest is hidden
func _head() -> void:
	var stand_in = null
	for r in get_nodes_in_group("rivals"):
		if r.mech == p2:
			stand_in = r
	var c = _cover("pvp_crates")
	_place(p1, Vector2(c.position.x - 500.0, c.position.y))
	p2.setup("colossus", "blaster", "")
	stand_in.stats.size = p2.size
	_place(p2, Vector2(c.position.x + c.stats.half_w + 70.0, c.position.y), -1.0)
	var hit := _trigger(Vector2(1, 0))
	if hit != "p2":
		problems.append("a Colossus (340 tall) behind the crate stack (266) shows its head: the gun should tilt at it and hit (hit '%s', tilt %.2f)" % [hit, p1.aim_rise])
	if p1.aim_rise <= 0.0:
		problems.append("the gun should tilt UP at the head of a Colossus behind the crates (tilt %.2f)" % p1.aim_rise)
	p2.setup("rustback", "blaster", "")
	stand_in.stats.size = p2.size
	_place(p2, Vector2(c.position.x + c.stats.half_w + 70.0, c.position.y), -1.0)
	hit = _trigger(Vector2(1, 0))
	if hit != "pvp_crates":
		problems.append("a Rustback (225 tall) behind the crate stack (266) is hidden: the shot should stop on the crates (hit '%s')" % hit)
	print("18 the head over the top of cover: checked")


# 19. layouts
func _layouts() -> void:
	var main_script = load("res://scripts/main.gd")
	var kinds: Dictionary = load("res://scripts/prop.gd").KINDS
	for arena in ["steel", "crystal", "frost"]:     # (volcanic needs the arena's own lava picture: tools/test_pvp_arenas.gd)
		for seed_ in 12:
			var rng := RandomNumberGenerator.new()
			rng.seed = 100 + seed_
			var tall := 0
			var low := 0
			for e in main_script.pvp_cover_layout(rng, arena):
				if kinds[e[0]].height >= 266.0:
					tall += 1
				else:
					low += 1
			if tall < 2 or low < 1:
				problems.append("%s layout %d: %d tall pieces and %d low ones (wanted cover to hide behind and something to fire over)" % [arena, seed_, tall, low])
	print("19 layouts: checked")


# 20. a shot makes the other mech flinch: the hurt pose and tint, no stun, and not again straight away
func _flinch() -> void:
	_place(p1, Vector2(900.0, 1250.0))
	_place(p2, Vector2(1300.0, 1250.0), -1.0)
	p2.flinch = 0.0
	p2.flinch_wait = 0.0
	p2.hurt_timer = 0.0
	var r := _shot(p1.position + Vector2(60.0, 0.0), Vector2(1, 0), "bolt", false)
	var pose: Array = p2.sprite_pose()
	print("20 flinch: hit '%s', flinch %.2f, pose %s, stunned %s" % [r.hit, p2.flinch, pose[0], p2.hurt_timer > 0.0])
	if r.hit != "p2":
		problems.append("the flinch check's shot should hit the mech (hit '%s')" % r.hit)
	if p2.flinch <= 0.0 or pose[0] != "hurt":
		problems.append("a mech hit by a shot should show its hurt pose (flinch %.2f, pose %s)" % [p2.flinch, pose[0]])
	if p2.hurt_timer > 0.0:
		problems.append("a shot must not stun the mech it hits")
	# a second hit straight away does not start the flinch again (no freezing in the pose under fast fire)
	p2.flinch = 0.05
	r = _shot(p1.position + Vector2(60.0, 0.0), Vector2(1, 0), "bolt", false)
	if r.hit != "p2" or p2.flinch > 0.05:
		problems.append("a second hit straight away should not restart the flinch (hit '%s', flinch %.2f)" % [r.hit, p2.flinch])
