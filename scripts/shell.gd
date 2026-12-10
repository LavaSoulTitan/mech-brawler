extends Node2D
## Something falling out of the sky onto a spot on the ground:
##   shell    - a Mortar robot's (or a boss's) lobbed bomb: a red target ring shows
##              where it will land, so you have time to walk out of it
##   coconut  - knocked out of a palm tree: bonks robots underneath (never mechs)
##   acid     - a Spitbloat's glob of acid (riftborn.gd): a green ring, a green splash,
##              hurts mechs (and robots) in the ring but breaks nothing
##   rock     - a boulder thrown by a Riftbrute (riftborn.gd): a brown ring, a crash of stone
##   ice      - an icicle shaken loose by a kaiju's stomp (kaiju.gd): a blue ring
##   magma    - a glowing lava bomb thrown up by a fire kaiju's stomp: an orange ring
##   zap      - a lightning strike called down by a storm kaiju: a yellow ring, a ball of
##              charge sinking out of the clouds, then the bolt
## position = the spot on the ground it lands on (x along the street, y = lane).

const Cfg = preload("res://scripts/config.gd")
const Explosion = preload("res://scripts/explosion.gd")

var kind := "shell"
var fall_time := 1.1          # seconds until it lands
var player_damage := 12       # 0 = harmless to mechs
var enemy_damage := 2
var radius := 80.0            # how far along the street it reaches
var age := 0.0
var drop_from := 520.0        # height it falls from (it lands at fall_time)

const DEPTH := 40.0           # how far across lanes it reaches (a little, like an explosion)


func _ready() -> void:
	z_index = 2


func _process(delta: float) -> void:
	age += delta
	if age >= fall_time:
		_land()
		queue_free()
		return
	queue_redraw()


func _land() -> void:
	var game = get_tree().get_first_node_in_group("game")
	if kind == "shell":
		var fx = Explosion.new()
		fx.radius = radius
		fx.position = position
		get_parent().add_child(fx)
		Audio.play("explosion", 1.3, -4.0)
		if game != null:
			game.shake(7.0)
	elif kind == "acid":
		Audio.play("sizzle", 0.9)
		Cfg.sparks(get_parent(), position, 8.0, 1.0, Color("9dff5a"), 4)
		Cfg.sparks(get_parent(), position, 8.0, -1.0, Color("c8ff5a"), 4)
	elif kind == "ice":
		Audio.play("glass", 1.2)
		Cfg.sparks(get_parent(), position, 10.0, 1.0, Color("dff8ff"), 5)
		Cfg.sparks(get_parent(), position, 10.0, -1.0, Color("8ff0ff"), 5)
	elif kind == "magma":
		Audio.play("explosion", 1.5, -8.0)
		Cfg.sparks(get_parent(), position, 10.0, 1.0, Color("ffd23a"), 5)
		Cfg.sparks(get_parent(), position, 10.0, -1.0, Color("ff6a1a"), 5)
		if game != null:
			game.shake(4.0)
	elif kind == "zap":
		Audio.play("lightning", 1.2, -4.0)
		Cfg.sparks(get_parent(), position, 10.0, 1.0, Color("fff6a0"), 5)
		Cfg.sparks(get_parent(), position, 10.0, -1.0, Color("8fd8ff"), 5)
		if game != null:
			game.shake(4.0)
			game.light(position, 40.0, 160.0, Color("fff6a0"), 0.25)
	elif kind == "rock":
		Audio.play("stone_break", 0.8)
		Cfg.sparks(get_parent(), position, 10.0, 1.0, Color("8a7a68"), 5)
		Cfg.sparks(get_parent(), position, 10.0, -1.0, Color("5a5048"), 5)
		if game != null:
			game.shake(5.0)
	else:
		Audio.play("wood_hit", 1.4)
		Cfg.sparks(get_parent(), position, 10.0, 1.0, Color("8a5a2a"), 4)
	if player_damage > 0:
		for p in get_tree().get_nodes_in_group("players"):
			if _inside(p.position) and p.height < 70.0:
				p.take_hit(player_damage, _away(p.position))
	for e in get_tree().get_nodes_in_group("enemies"):
		if enemy_damage > 0 and _inside(e.position) and e.can_be_hit():
			e.take_hit(enemy_damage, _away(e.position), true)
	if kind == "shell":
		for c in get_tree().get_nodes_in_group("breakable"):
			if _inside(c.position):
				c.hit.call_deferred(_away(c.position), 1)


func _inside(p: Vector2) -> bool:
	return absf(p.x - position.x) < radius and absf(p.y - position.y) < DEPTH


func _away(p: Vector2) -> float:
	return 1.0 if p.x >= position.x else -1.0


func _draw() -> void:
	var t := clampf(age / fall_time, 0.0, 1.0)
	# the target on the ground: grows and blinks faster as it gets close
	if kind != "coconut":
		var blink := int(age * (6.0 + t * 14.0)) % 2 == 0
		var rc: Color = {"shell": Color(1.0, 0.3, 0.2), "acid": Color(0.55, 1.0, 0.3), "ice": Color(0.55, 0.9, 1.0),
			"magma": Color(1.0, 0.55, 0.1), "zap": Color(1.0, 0.95, 0.3)}.get(kind, Color(0.85, 0.6, 0.3))
		var ring := Cfg.ellipse_points(Vector2.ZERO, radius, radius * 0.26, 24)
		draw_colored_polygon(ring, Color(rc, 0.16 + t * 0.2))
		ring.append(ring[0])
		draw_polyline(ring, Color(rc, 0.9 if blink else 0.45), 3.0)
		draw_line(Vector2(-14.0, 0.0), Vector2(14.0, 0.0), Color(rc, 0.8), 2.0)
	else:
		draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 12.0 + t * 10.0, 4.0 + t * 3.0, 12), Color(0.0, 0.0, 0.0, 0.3))
	# the thing itself, falling
	var h := drop_from * (1.0 - t * t)
	var p := Vector2(0.0, -h)
	if kind == "shell":
		draw_circle(p, 11.0, Color("2c2f36"))
		draw_circle(p + Vector2(-3.0, -3.0), 4.0, Color("6e7682"))
		draw_rect(Rect2(p.x - 6.0, p.y - 20.0, 12.0, 8.0), Color("d6362f"))
		if int(age * 12.0) % 2 == 0:
			draw_circle(p + Vector2(0.0, 12.0), 4.0, Color("ffcf3a"))
	elif kind == "acid":
		draw_circle(p, 12.0, Color("2a4a1a"))
		draw_circle(p, 9.0, Color("9dff5a"))
		draw_circle(p + Vector2(-3.0, -3.0), 3.0, Color("f0ffd0"))
		draw_line(p + Vector2(0, -10), p + Vector2(0, -26), Color(0.6, 1.0, 0.35, 0.5), 4.0)
	elif kind == "ice":   # an icicle, point down
		draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -34), p + Vector2(9, -34), p + Vector2(0, 8)]), Color("bfe8f8"))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-2, -32), p + Vector2(5, -32), p + Vector2(0, 2)]), Color(1, 1, 1, 0.8))
		draw_polyline(PackedVector2Array([p + Vector2(-9, -34), p + Vector2(0, 8), p + Vector2(9, -34)]), Color("3a6a88"), 2.0)
	elif kind == "zap":   # a crackling ball of charge sinking down, then the bolt hits
		draw_circle(p, 13.0, Color(1.0, 0.95, 0.4, 0.35))
		draw_circle(p, 7.0, Color("fffbe0"))
		for i in 3:
			var a := randf() * TAU
			draw_line(p, p + Vector2(cos(a), sin(a)) * randf_range(10.0, 20.0), Color("fff6a0"), 2.0)
		if t > 0.85:
			var pts := PackedVector2Array([Vector2(0.0, -drop_from)])
			for k in range(1, 7):
				pts.append(Vector2(randf_range(-16.0, 16.0), -drop_from * (1.0 - k / 7.0)))
			pts.append(Vector2.ZERO)
			draw_polyline(pts, Color(1.0, 0.95, 0.5, 0.5), 9.0)
			draw_polyline(pts, Color.WHITE, 3.0)
	elif kind == "magma":   # a lava bomb with a smoky tail
		draw_line(p + Vector2(0, -8), p + Vector2(0, -34), Color(0.3, 0.25, 0.25, 0.5), 8.0)
		draw_circle(p, 14.0, Color("3a2a2a"))
		draw_circle(p, 10.0, Color("ff6a1a"))
		draw_circle(p + Vector2(-3.0, -3.0), 4.0, Color("ffe07a"))
	elif kind == "rock":
		var spin := age * 7.0
		var pts := PackedVector2Array()
		for i in 7:
			var a := spin + TAU * i / 7.0
			pts.append(p + Vector2(cos(a), sin(a)) * (17.0 + (i % 3) * 3.0))
		draw_colored_polygon(pts, Color("6a5e52"))
		pts.append(pts[0])
		draw_polyline(pts, Color("2a241e"), 2.5)
		draw_circle(p + Vector2(-5.0, -5.0), 5.0, Color("9a8c7a"))
		draw_circle(p + Vector2(5.0, 4.0), 2.5, Color(0.4, 0.8, 1.0, 0.8))   # a glowing rift crystal in it
	else:
		draw_circle(p, 10.0, Color("5a3a1a"))
		draw_circle(p + Vector2(-3.0, -3.0), 4.0, Color("8a5a2a"))
