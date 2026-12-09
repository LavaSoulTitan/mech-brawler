extends Node2D
## A little flying chunk of wreckage. Falls, bounces once or twice, fades, disappears.

const LIFETIME := 1.0

var velocity := Vector2.ZERO
var ground_y := 0.0
var size := Vector2(10.0, 6.0)
var color := Color("a8743a")
var spin := 0.0
var age := 0.0


func _ready() -> void:
	z_index = 50   # always draw on top of the characters
	add_to_group("debris")


func _process(delta: float) -> void:
	age += delta
	velocity.y += 1800.0 * delta
	position += velocity * delta
	rotation += spin * delta
	if position.y > ground_y and velocity.y > 0.0:
		position.y = ground_y
		velocity.y *= -0.35
		velocity.x *= 0.6
		spin *= 0.5
	modulate.a = clampf((LIFETIME - age) / 0.3, 0.0, 1.0)
	if age >= LIFETIME:
		queue_free()


func _draw() -> void:
	draw_rect(Rect2(-size * 0.5, size), color)
