extends Node2D
## An item lying on the street. Pops out of whatever dropped it, then waits to be
## walked over. Gets pulled towards a mech that comes close (so it's easy to grab).
## Kinds: gold, iron, titanium, repair (health), energy (refills the special), core (a nuke core).

const Cfg = preload("res://scripts/config.gd")

const LIFETIME := 15.0       # seconds before it disappears (it blinks for the last 3)
const MAGNET_X := 180.0      # how close a mech has to be to pull it in
const MAGNET_Y := 90.0

var kind := "gold"
var height := 0.0
var vert_speed := 0.0
var velocity_x := 0.0
var age := 0.0
var landed := false
var life := LIFETIME

const WEAPONS := ["pipe", "spread", "rocket", "lootbox"]   # these stay around longer
const STREET_WEAPONS := ["pipe", "spread", "rocket"]   # only mechs pick these up


func _ready() -> void:
	add_to_group("pickups")
	if kind in WEAPONS and life == LIFETIME:
		life = 25.0   # weapons stay around longer


## Called right after creating it: fling it out of whatever broke.
func pop(dir_x: float) -> void:
	height = 20.0
	vert_speed = randf_range(360.0, 520.0)
	velocity_x = dir_x


func _physics_process(delta: float) -> void:
	age += delta
	if not landed:
		vert_speed -= 1800.0 * delta
		height += vert_speed * delta
		position.x += velocity_x * delta
		if height <= 0.0:
			height = 0.0
			if vert_speed < -250.0:
				vert_speed = -vert_speed * 0.35   # one little bounce
				velocity_x *= 0.5
			else:
				landed = true
	position.y = clampf(position.y, Cfg.LANE_TOP, Cfg.LANE_BOTTOM)
	position.x = clampf(position.x, 20.0, Cfg.stage_width - 20.0)

	if landed:
		for p in get_tree().get_nodes_in_group("players"):
			if not p.can_be_targeted():
				continue
			if kind in STREET_WEAPONS and not p.takes_weapons():
				continue   # Dreadferno leaves weapons where they lie
			var d: Vector2 = p.position - position
			if absf(d.x) < 34.0 and absf(d.y) < 26.0 and p.height < 60.0:
				_collect(p)
				return
			if absf(d.x) < MAGNET_X and absf(d.y) < MAGNET_Y:
				position += d.normalized() * 340.0 * delta
	if age >= life:
		queue_free()


func _collect(p) -> void:
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		game.collect(kind, p, position)
	queue_free()


func _process(_delta: float) -> void:
	if age > life - 3.0:
		visible = int(age * 10.0) % 2 == 0
	queue_redraw()


func _draw() -> void:
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 14.0, 4.0, 12), Color(0.0, 0.0, 0.0, 0.3))
	var bob := sin(age * 5.0) * 3.0 if landed else 0.0
	var c := Vector2(0.0, -18.0 - height + bob)
	var outline := Color(0.0, 0.0, 0.0, 0.7)
	match kind:
		"gold":
			# a spinning coin: squash it sideways
			var spin := absf(cos(age * 6.0)) * 0.8 + 0.2
			draw_set_transform(c, 0.0, Vector2(spin, 1.0))
			draw_circle(Vector2.ZERO, 11.0, Color("b8860b"))
			draw_circle(Vector2.ZERO, 8.0, Color("ffd34a"))
			draw_rect(Rect2(-2.0, -5.0, 4.0, 10.0), Color("b8860b"))
		"iron":
			# a chunky hex nut
			var pts := Cfg.ellipse_points(c, 11.0, 11.0, 6)
			draw_colored_polygon(pts, Color("9aa3ad"))
			draw_polyline(pts + PackedVector2Array([pts[0]]), outline, 2.0)
			draw_circle(c, 4.0, Color("454a54"))
		"titanium":
			# a glowing crystal: rare and special
			draw_circle(c, 18.0, Color(0.36, 0.89, 1.0, 0.25 + 0.15 * sin(age * 8.0)))
			var pts := PackedVector2Array([c + Vector2(0, -14), c + Vector2(9, -2), c + Vector2(0, 14), c + Vector2(-9, -2)])
			draw_colored_polygon(pts, Color("5be3ff"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -14), c + Vector2(9, -2), c + Vector2(0, 0)]), Color("d8f8ff"))
			draw_polyline(pts + PackedVector2Array([pts[0]]), outline, 2.0)
		"core":
			# a nuke core: a green glowing ball in a red rim
			draw_circle(c, 18.0, Color(0.45, 1.0, 0.35, 0.22 + 0.15 * sin(age * 8.0)))
			draw_circle(c, 11.0, outline)
			draw_circle(c, 9.5, Color("d6362f"))
			draw_circle(c, 7.0, Color("5aff4a"))
			draw_circle(c + Vector2(-2.0, -2.0), 3.0, Color("f4ffb0"))
		"repair":
			# a green toolbox with a wrench on it
			var r := Rect2(c + Vector2(-14.0, -9.0), Vector2(28.0, 20.0))
			draw_rect(r, Color("3fae5a"))
			draw_rect(Rect2(c + Vector2(-6.0, -14.0), Vector2(12.0, 5.0)), Color("2c2f36"))
			draw_line(c + Vector2(-8.0, 6.0), c + Vector2(8.0, -4.0), Color.WHITE, 4.0)
			draw_circle(c + Vector2(8.0, -4.0), 4.0, Color.WHITE)
			draw_rect(r, outline, false, 2.0)
		"pipe":
			# a steel pipe with a bend at the end
			draw_circle(c, 20.0, Color(1.0, 1.0, 1.0, 0.15 + 0.1 * sin(age * 6.0)))
			draw_rect(Rect2(c + Vector2(-22.0, -3.0), Vector2(40.0, 7.0)), Color("9aa3ad"))
			draw_rect(Rect2(c + Vector2(14.0, -12.0), Vector2(7.0, 12.0)), Color("9aa3ad"))
			draw_rect(Rect2(c + Vector2(-22.0, -3.0), Vector2(40.0, 2.0)), Color("d0d6de"))
			draw_rect(Rect2(c + Vector2(-22.0, -3.0), Vector2(40.0, 7.0)), outline, false, 2.0)
		"spread":
			# a stubby green gun with three barrels
			draw_circle(c, 22.0, Color(0.6, 1.0, 0.35, 0.18 + 0.1 * sin(age * 6.0)))
			draw_rect(Rect2(c + Vector2(-16.0, -6.0), Vector2(22.0, 12.0)), Color("4f8a2a"))
			for k in 3:
				draw_rect(Rect2(c + Vector2(6.0, -7.0 + k * 5.0), Vector2(12.0, 3.0)), Color("2c2f36"))
			draw_rect(Rect2(c + Vector2(-12.0, 4.0), Vector2(7.0, 9.0)), Color("2c2f36"))
			draw_rect(Rect2(c + Vector2(-16.0, -6.0), Vector2(22.0, 12.0)), outline, false, 2.0)
		"rocket":
			# a chunky rocket launcher tube
			draw_circle(c, 24.0, Color(1.0, 0.5, 0.3, 0.18 + 0.1 * sin(age * 6.0)))
			draw_rect(Rect2(c + Vector2(-22.0, -8.0), Vector2(40.0, 15.0)), Color("6b7a3a"))
			draw_rect(Rect2(c + Vector2(14.0, -6.0), Vector2(8.0, 11.0)), Color("d6362f"))
			draw_rect(Rect2(c + Vector2(-8.0, 7.0), Vector2(6.0, 8.0)), Color("2c2f36"))
			draw_rect(Rect2(c + Vector2(-22.0, -8.0), Vector2(40.0, 4.0)), Color("8a9a50"))
			draw_rect(Rect2(c + Vector2(-22.0, -8.0), Vector2(40.0, 15.0)), outline, false, 2.0)
		"energy":
			# a blue battery cell with a lightning bolt
			var r := Rect2(c + Vector2(-9.0, -14.0), Vector2(18.0, 28.0))
			draw_rect(r, Color("2f7de0"))
			draw_rect(Rect2(c + Vector2(-4.0, -18.0), Vector2(8.0, 4.0)), Color("c0c4cc"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(2, -10), c + Vector2(-5, 2), c + Vector2(0, 2), c + Vector2(-2, 10), c + Vector2(5, -2), c + Vector2(0, -2)]), Color("ffef8a"))
			draw_rect(r, outline, false, 2.0)
