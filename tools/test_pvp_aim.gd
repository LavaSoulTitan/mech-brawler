extends SceneTree
## PvP arena: aiming and cover (the parent, 2026-12-19: "obstacles blocking shots unexpectedly"). On a throwaway
## profile, with a pinned cover layout, it checks that
##   1. cover stops a shot only on its real base (not 34 units in front of and behind it),
##   2. a mech standing next to cover can fire along it, and away from it in every direction,
##   3. nobody fires THROUGH cover they are pressed against (long barrels: Glacior, Voltwing, Rift Titan),
##   4. the aim help never turns a shot into cover, and still helps when the line is clear,
##   5. a fan (the Spread Blaster) keeps its spread inside the aim help's reach,
##   6. a fast shot cannot skip the corner of a piece of cover, and
##   7. a mech in front of cover is hit, a mech behind it is not.
##   godot --headless --path . --fixed-fps 60 --quit-after 400 -s tools/test_pvp_aim.gd

const DT := 1.0 / 60.0
const COVER := [["pvp_barrier", 1280.0, 925.0], ["pvp_crates", 700.0, 700.0], ["pvp_barrier_v", 1900.0, 700.0]]
var frames := 0
var game
var p1
var p2
var problems: Array = []
var lift := 218.0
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
func _fly() -> String:
	var n := 0
	var any := true
	while any and n < 600:
		any = false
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
func _shot(pos: Vector2, aim: Vector2, kind: String, help: bool, drift := 0.0) -> Dictionary:
	_clear_shots()
	game.fire_player_shot(pos, aim, kind, lift, drift, p1, 0.0)
	var s = null
	for x in game.shots:
		if x.active:
			s = x
	if s == null:
		return {"hit": "nothing was fired", "left": Vector2.ZERO}
	if not help:
		s.target = null
		s.aim = aim.normalized()
		s.dir = 1.0 if s.aim.x >= 0.0 else -1.0
	var left: Vector2 = s.aim
	return {"hit": _fly(), "left": left}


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
	# (not Voltwing: its lightning spit is a piercing shot, and those go through cover)
	for id in ["rustback", "leviathan", "rifttitan", "glacior"]:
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
	a = deg_to_rad(15.0)
	r = _shot(p1.position, Vector2(cos(a), sin(a)), "bolt", true)
	if r.hit != "p2":
		problems.append("open floor, 600 apart, aimed 15 degrees off: the aim help should bring the shot in (hit '%s')" % r.hit)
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
	if absf(left[1]) > 0.5 or absf(left[0]) < 8.0 or absf(left[2]) < 8.0 or signf(left[0]) == signf(left[2]):
		problems.append("the fan should be turned to the target as a whole and keep its spread (pellets left at %s)" % [left])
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
