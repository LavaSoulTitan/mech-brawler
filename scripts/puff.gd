extends Node2D
## A puff of smoke (or a flash of fire) that drifts up, swells and fades.
## Used for gun barrels, rocket back-blast and heavy melee hits. Counts as debris,
## so the Cfg.MAX_DEBRIS cap keeps the tablet smooth.

var lift := 100.0            # how high above the ground it starts
var velocity := Vector2.ZERO # x along the street, y = rising speed (up is negative)
var color := Color(0.75, 0.75, 0.78, 0.6)
var radius := 10.0
var life := 0.5
var age := 0.0


func _ready() -> void:
	z_index = 44
	add_to_group("debris")


func _process(delta: float) -> void:
	age += delta
	if age >= life:
		queue_free()
		return
	position.x += velocity.x * delta
	lift -= velocity.y * delta
	velocity *= 1.0 - 3.0 * delta
	queue_redraw()


func _draw() -> void:
	var t := age / life
	var r := radius * (1.0 + t * 1.4)
	draw_circle(Vector2(0.0, -lift), r, Color(color.r, color.g, color.b, color.a * (1.0 - t)))


## Throw `count` puffs from ground_pos at `lift`, drifting along `dir`.
static func burst(parent: Node, ground_pos: Vector2, lift_: float, dir: Vector2, color_: Color, count: int,
		size_: float = 10.0, life_: float = 0.5) -> void:
	var Cfg = load("res://scripts/config.gd")
	for i in mini(count, Cfg.debris_room(parent.get_tree())):
		var p = load("res://scripts/puff.gd").new()
		p.position = ground_pos + Vector2(randf_range(-6.0, 6.0), randf_range(-3.0, 3.0))
		p.lift = lift_ + randf_range(-6.0, 6.0)
		p.velocity = Vector2(dir.x * randf_range(40.0, 160.0), -randf_range(20.0, 90.0) - dir.y * 60.0)
		p.color = color_
		p.radius = size_ * randf_range(0.7, 1.3)
		p.life = life_ * randf_range(0.7, 1.2)
		parent.add_child.call_deferred(p)
