extends Node2D
## The light layer: soft glows added on top of the stage with an additive blend, so
## colours get brighter where things shine (muzzle flashes, hits, explosions, shots
## in flight, pickups, robot eyes). main.gd makes one of these inside the stage view.
##
## Every glow is the same small round picture drawn at a different size and colour,
## so the whole layer is one cheap batch for the tablet. Static lights (neon signs,
## street lamps) are painted into the baked backdrop instead (stage_layer.gd).
##
## flash(): a one-off light that fades (muzzle flash, impact, explosion).
## Lights that follow things are collected fresh every frame in _draw.

const Sprites = preload("res://scripts/sprites.gd")

const MAX_FLASHES := 24

## How strongly things glow. At night (stages with "night" in their theme) the
## world is darker, so lights are turned up.
var strength := 1.0
var night := false
var game: Node = null

var flashes: Array = []      # [ground pos, lift, radius, colour, life, age]

static var _tex: Texture2D


static func texture() -> Texture2D:
	if _tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_tex = t
	return _tex


func _ready() -> void:
	z_index = 60
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	texture()


## A light that pops up and fades: at a spot on the ground, `lift` above it.
func flash(ground_pos: Vector2, lift: float, radius: float, color: Color, life: float = 0.15) -> void:
	if flashes.size() >= MAX_FLASHES:
		flashes.pop_front()
	flashes.append([ground_pos, lift, radius, color, life, 0.0])


func _process(delta: float) -> void:
	for i in range(flashes.size() - 1, -1, -1):
		flashes[i][5] += delta
		if flashes[i][5] >= flashes[i][4]:
			flashes.remove_at(i)
	queue_redraw()


func _glow(at: Vector2, radius: float, color: Color) -> void:
	color.a *= strength
	draw_texture_rect(_tex, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)


func _draw() -> void:
	for f in flashes:
		var t: float = f[5] / f[4]
		var c: Color = f[3]
		c.a *= 1.0 - t * t
		_glow(f[0] - Vector2(0.0, f[1]), f[2] * (1.0 + t * 0.3), c)
	if game == null:
		return
	# shots in flight
	for s in game.shots:
		if s.active:
			var col := Color(s.IMPACT.get(s.kind, ["ffffff"])[0])
			col.a = 0.5
			_glow(s.position - Vector2(0.0, s.lift), 44.0, col)
	for b in game.bullets:
		if b.active:
			_glow(b.position - Vector2(0.0, b.lift), 40.0, Color(1.0, 0.35, 0.25, 0.55))
	# pickups twinkle
	for p in get_tree().get_nodes_in_group("pickups"):
		var col: Color = PICKUP_GLOW.get(p.kind, Color(1, 1, 1, 0))
		if col.a > 0.0:
			col.a *= 0.75 + 0.25 * sin(p.age * 6.0)
			_glow(p.position - Vector2(0.0, 18.0 + p.height), 34.0, col)
	# robot eyes: a small glow, much stronger at night
	var eye_a := 0.7 if night else 0.3
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_in_group("bosses"):
			continue
		_eye(e, Sprites.eye_point(e.SHEET_FOR_KIND.get(e.kind, "")), eye_a, 1.0)
	for b in get_tree().get_nodes_in_group("bosses"):
		_eye(b, Sprites.eye_point(b.def.get("sheet", "")), eye_a, 1.6)


func _eye(e: Node2D, p, a: float, scale_: float) -> void:
	if p == null or not is_instance_valid(e):
		return
	var at: Vector2 = e.position + Vector2(p.x * e.facing, p.y - e.height)
	_glow(at, 20.0 * scale_, Color(1.0, 0.25, 0.2, a))


const PICKUP_GLOW := {
	"gold": Color(1.0, 0.8, 0.3, 0.35), "titanium": Color(0.36, 0.89, 1.0, 0.6),
	"energy": Color(0.4, 0.7, 1.0, 0.5), "repair": Color(0.4, 1.0, 0.4, 0.35),
	"lootbox": Color(1.0, 0.7, 0.2, 0.5), "spread": Color(0.7, 1.0, 0.4, 0.4), "rocket": Color(1.0, 0.7, 0.3, 0.4),
}
