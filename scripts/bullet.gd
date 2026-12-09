extends Node2D
## An energy bolt fired by a Gunner. It flies straight along its lane and only
## hits a mech in the same lane (or one that is low enough: jump over it!).
## Bolts are re-used from a pool in main.gd instead of being created each shot.

const Cfg = preload("res://scripts/config.gd")

const SPEED := 520.0
const LIFETIME := 2.2

var active := false
var dir := 1.0
var lift := 80.0        # how high above the ground the bolt flies
var damage := 6
var age := 0.0


func _ready() -> void:
	_stop()


func fire(ground_pos: Vector2, direction: float, height_above_ground: float, dmg: int) -> void:
	position = ground_pos
	dir = direction
	lift = height_above_ground
	damage = dmg
	age = 0.0
	active = true
	visible = true
	set_physics_process(true)


func _stop() -> void:
	active = false
	visible = false
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	age += delta
	position.x += dir * SPEED * delta
	queue_redraw()
	for p in get_tree().get_nodes_in_group("players"):
		if not p.can_be_targeted():
			continue
		# Jumping high enough takes the mech over the bolt.
		if Cfg.same_lane(p.position.y, position.y) and absf(p.position.x - position.x) < 30.0 and p.height < lift - 5.0:
			if p.take_hit(damage, dir):
				_stop()
				return
	if age >= LIFETIME:
		_stop()


func _draw() -> void:
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 12.0, 4.0, 12), Color(0.0, 0.0, 0.0, 0.25))
	var c := Vector2(0.0, -lift)
	draw_colored_polygon(Cfg.ellipse_points(c - Vector2(dir * 14.0, 0.0), 22.0, 5.0, 12), Color(1.0, 0.45, 0.3, 0.35))
	draw_colored_polygon(Cfg.ellipse_points(c, 13.0, 7.0, 12), Color(1.0, 0.35, 0.25))
	draw_colored_polygon(Cfg.ellipse_points(c, 7.0, 4.0, 12), Color(1.0, 0.9, 0.7))
