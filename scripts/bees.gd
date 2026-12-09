extends Node2D
## A swarm of angry robo-bees from a broken beehive. They only chase robots
## (never the mechs), stinging the nearest one every so often, then fly home.

const Cfg = preload("res://scripts/config.gd")

const LIFE := 9.0
const SPEED := 230.0
const STING_EVERY := 0.45

var age := 0.0
var sting_timer := 0.3
var lift := 90.0               # how high the swarm flies
var dots: Array = []


func _ready() -> void:
	z_index = 30
	for i in 9:
		dots.append([randf() * TAU, randf_range(10.0, 26.0), randf_range(5.0, 9.0)])


func _process(delta: float) -> void:
	age += delta
	if age >= LIFE:
		queue_free()
		return
	var target = _nearest_robot()
	if target != null:
		var goal: Vector2 = target.position
		position = position.move_toward(goal, SPEED * delta)
		sting_timer -= delta
		if sting_timer <= 0.0 and position.distance_to(goal) < 50.0:
			sting_timer = STING_EVERY
			target.take_shot(1, 1.0 if target.position.x >= position.x else -1.0)
			Audio.play("zap", 1.8, -8.0)
	queue_redraw()


func _nearest_robot():
	var best = null
	var best_d := INF
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.can_be_hit():
			continue
		var d: float = e.position.distance_squared_to(position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _draw() -> void:
	var fade := clampf((LIFE - age) / 1.0, 0.0, 1.0)
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 26.0, 6.0, 12), Color(0.0, 0.0, 0.0, 0.18 * fade))
	var t := age
	for d in dots:
		var a: float = d[0] + t * d[2]
		var p := Vector2(cos(a) * d[1], -lift + sin(a * 1.7) * d[1] * 0.6)
		draw_rect(Rect2(p.x - 3.0, p.y - 2.0, 6.0, 4.0), Color(1.0, 0.82, 0.15, fade))
		draw_rect(Rect2(p.x - 1.0, p.y - 2.0, 2.0, 4.0), Color(0.1, 0.08, 0.05, fade))
		draw_rect(Rect2(p.x - 2.0, p.y - 5.0, 4.0, 2.0), Color(0.85, 0.95, 1.0, 0.7 * fade))
