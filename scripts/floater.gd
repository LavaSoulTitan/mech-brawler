extends Node2D
## A little "+5" that floats up and fades out when you grab an item.

const DURATION := 0.9

var text := "+1"
var color := Color.WHITE
var age := 0.0


func _ready() -> void:
	z_index = 60


func _process(delta: float) -> void:
	age += delta
	position.y -= 50.0 * delta
	modulate.a = clampf((DURATION - age) / 0.3, 0.0, 1.0)
	if age >= DURATION:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	draw_string_outline(font, Vector2(-w * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 6, Color(0.0, 0.0, 0.0, 0.85))
	draw_string(font, Vector2(-w * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, color)
