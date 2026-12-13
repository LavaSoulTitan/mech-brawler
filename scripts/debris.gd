extends Node2D
## A little flying chunk of wreckage. Falls, bounces once or twice, fades, disappears.

const LIFETIME := 1.0

var velocity := Vector2.ZERO
var ground_y := 0.0
var size := Vector2(10.0, 6.0)
var color := Color("a8743a")
var spin := 0.0
var age := 0.0
## A piece of a robot's own sprite (it breaks apart into its real parts): the
## sheet texture and the part of it to draw, in sprite pixels (drawn 2x).
var tex: Texture2D = null
var src := Rect2()
var flip := 1.0
var unit := 2.0            # game units per sprite pixel (a sheet can set its own)
var bolt := false          # a little nut or bolt (a hex with a shine)
var life := LIFETIME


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
	modulate.a = clampf((life - age) / 0.3, 0.0, 1.0)
	if age >= life:
		queue_free()


func _draw() -> void:
	if tex != null:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(flip, 1.0))
		draw_texture_rect_region(tex, Rect2(-src.size * unit * 0.5, src.size * unit), src, color)
		return
	if bolt:
		draw_colored_polygon(PackedVector2Array([Vector2(-5, -3), Vector2(0, -6), Vector2(5, -3), Vector2(5, 3), Vector2(0, 6), Vector2(-5, 3)]), color)
		draw_circle(Vector2.ZERO, 2.0, color.darkened(0.6))
		draw_rect(Rect2(-4.0, -4.0, 2.0, 2.0), Color(1, 1, 1, 0.8))
		return
	draw_rect(Rect2(-size * 0.5, size), color)
