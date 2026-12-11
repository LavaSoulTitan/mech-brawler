extends Node2D
## The RIFTCLEAVER's finisher: the third swing of the axe tears a mini rift open in
## the street just in front of the mech. For PULL_TIME it drags nearby robots in
## (across the lanes too), then it SNAPS shut with a slam: everything close to it is
## hit hard, knocked down and set alight with purple rift fire. Bosses are too heavy to
## drag, but still take the slam if they are close.
##
## It sits in the y-sorted world at its lane, so robots in front of it draw over it.

const Cfg = preload("res://scripts/config.gd")

const PULL_TIME := 0.45       # seconds of dragging robots in
const PULL_REACH := Vector2(280.0, 120.0)   # how far it reaches (along the street, across the lanes)
const PULL_SPEED := 520.0     # how fast robots slide in
const SLAM_REACH := Vector2(150.0, 70.0)
const VOID_BURN := 2.5        # seconds of purple rift fire after the slam
const FADE := 0.35

const PINK := Color("ff4ae0")
const PURPLE := Color("9a3aff")
const DEEP := Color("1a0630")

var by = null                 # the mech that swung the axe
var damage := 6
var t := 0.0
var slammed := false


func _ready() -> void:
	Audio.play("plasma", 0.6, 2.0)
	Audio.play("summon", 1.4, -4.0)


func _physics_process(delta: float) -> void:
	t += delta
	if not slammed:
		_pull(delta)
		if t >= PULL_TIME:
			_slam()
	elif t >= PULL_TIME + FADE:
		queue_free()
	queue_redraw()


func _pull(delta: float) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.can_be_hit() or e.is_in_group("bosses") or e.get("rooted") == true:
			continue
		var off: Vector2 = position - e.position
		if absf(off.x) > PULL_REACH.x or absf(off.y) > PULL_REACH.y:
			continue
		var step := off.limit_length(PULL_SPEED * delta)
		e.position += step
		if "knock_speed" in e:
			e.knock_speed = 0.0
	if Engine.get_physics_frames() % 3 == 0:
		var ang := randf() * TAU
		Cfg.sparks(get_parent(), position + Vector2(cos(ang) * 160.0, sin(ang) * 40.0), randf_range(20.0, 120.0),
			-signf(cos(ang) + 0.01), PINK if randf() < 0.5 else PURPLE, 1)


func _slam() -> void:
	slammed = true
	var game = get_tree().get_first_node_in_group("game")
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.can_be_hit():
			continue
		var off: Vector2 = e.position - position
		if absf(off.x) > SLAM_REACH.x or absf(off.y) > SLAM_REACH.y:
			continue
		if "last_weapon" in e:
			e.last_weapon = "riftcleaver"
		e.take_hit(damage, signf(off.x + 0.01), true)
		if e.has_method("burn"):
			e.burn(VOID_BURN)
			if "burn_void" in e:
				e.burn_void = true
	for c in get_tree().get_nodes_in_group("breakable"):
		if absf(c.position.x - position.x) < SLAM_REACH.x and absf(c.position.y - position.y) < SLAM_REACH.y:
			c.hit(signf(c.position.x - position.x + 0.01), 3)
	for k in 8:
		Cfg.sparks(get_parent(), position, randf_range(10.0, 140.0), 1.0 if k % 2 == 0 else -1.0,
			[PINK, PURPLE, Color("f6d0ff")][k % 3], 2)
	Audio.play("hammer_slam", 0.8)
	Audio.play("explosion", 1.3, -6.0)
	if game != null:
		game.shake(14.0)
		game.hit_stop(0.06)
		if game.has_method("light"):
			game.light(position, 60.0, 220.0, Color(0.8, 0.3, 1.0, 1.0), 0.35)


func _draw() -> void:
	var ms := Time.get_ticks_msec() * 0.001
	var open: float
	if not slammed:
		open = clampf(t / 0.15, 0.0, 1.0)
	else:
		open = 1.0 - clampf((t - PULL_TIME) / FADE, 0.0, 1.0)
	var lift := 70.0
	var rx := 46.0 * open
	var ry := 90.0 * open
	var c := Vector2(0.0, -lift)
	# glow on the street underneath
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 120.0 * open, 26.0 * open), Color(0.6, 0.2, 1.0, 0.25))
	if rx < 1.0:
		return
	if slammed:
		# the snap: a bright ring bursting outwards
		var f := clampf((t - PULL_TIME) / FADE, 0.0, 1.0)
		draw_arc(c, 40.0 + f * 160.0, 0.0, TAU, 32, Color(1.0, 0.6, 1.0, 1.0 - f), 6.0)
		draw_arc(Vector2.ZERO, 60.0 + f * 120.0, 0.0, TAU, 32, Color(0.6, 0.25, 1.0, 0.8 * (1.0 - f)), 4.0)
	# the tear: a tall dark slit edged with pink, swirling
	draw_colored_polygon(Cfg.ellipse_points(c, rx + 10.0, ry + 10.0), Color(0.6, 0.2, 1.0, 0.35))
	draw_colored_polygon(Cfg.ellipse_points(c, rx, ry), DEEP)
	for i in 3:
		var a := ms * 6.0 + TAU * i / 3.0
		draw_arc(c, rx * 0.6, a, a + 1.8, 8, Color(0.8, 0.4, 1.0, 0.9), 3.0)
	var edge := Cfg.ellipse_points(c, rx, ry)
	edge.append(edge[0])
	draw_polyline(edge, PINK, 4.0)
	# streaks being sucked in
	if not slammed:
		for i in 6:
			var ang := TAU * i / 6.0 + ms * 2.0
			var r0 := 150.0 - fmod(ms * 300.0 + i * 40.0, 120.0)
			var p0 := c + Vector2(cos(ang) * r0, sin(ang) * r0 * 0.6)
			var p1 := c + Vector2(cos(ang) * (r0 - 26.0), sin(ang) * (r0 - 26.0) * 0.6)
			draw_line(p0, p1, Color(1.0, 0.5, 0.95, 0.7), 2.0)
