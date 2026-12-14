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
	_time += delta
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
	if ambient_on:
		for l in ambient_lights():
			_glow(l[0], l[1], l[2])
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


# ---------------------------------------------------------------- living lights
# (graphics upgrade 2, 2026-12-11) Things that glow by themselves light up the street
# round them: lava and rift vents, tesla coils, crystals and glow mushrooms, burning,
# frozen or rift-burnt robots, the Riftborn's goo and rifts, a kaiju's glowing spines,
# and the friendly Riftborn's flames. Only with SETTINGS > EXTRA EFFECTS, and at most
# MAX_AMBIENT of them (fewer on a tablet), so it stays one cheap batch.

## prop kind -> [colour, radius, height above the ground, pulse speed (0 = steady flicker)]
const PROP_LIGHT := {
	"lavavent": [Color(1.0, 0.45, 0.12, 0.55), 120.0, 10.0, 0.0],
	"riftvent": [Color(0.75, 0.35, 1.0, 0.5), 120.0, 10.0, 2.0],
	"seavent": [Color(0.4, 0.9, 1.0, 0.25), 90.0, 10.0, 1.5],
	"geyser": [Color(0.6, 0.85, 1.0, 0.0), 100.0, 10.0, 0.0],     # only lights when it erupts
	"windvent": [Color(0.8, 0.9, 1.0, 0.0), 100.0, 10.0, 0.0],
	"tesla": [Color(0.5, 0.8, 1.0, 0.45), 110.0, 120.0, 0.0],
	"crystal": [Color(0.8, 0.45, 1.0, 0.4), 90.0, 60.0, 1.2],
	"glowcap": [Color(0.4, 1.0, 0.85, 0.4), 100.0, 50.0, 1.0],
	"anemone": [Color(1.0, 0.5, 0.85, 0.25), 70.0, 35.0, 1.6],
	"pod": [Color(0.6, 1.0, 0.5, 0.25), 60.0, 25.0, 1.3],
	"bbq": [Color(1.0, 0.55, 0.2, 0.35), 70.0, 40.0, 0.0],
	"lantern1": [Color(1.0, 0.7, 0.25, 0.4), 90.0, 70.0, 0.0],
	"lantern2": [Color(0.5, 1.0, 0.55, 0.35), 90.0, 70.0, 1.4],
	"lantern3": [Color(0.45, 0.75, 1.0, 0.4), 90.0, 60.0, 1.1],
	"obsidian1": [Color(1.0, 0.4, 0.15, 0.3), 80.0, 30.0, 1.0],
	"obsidian2": [Color(1.0, 0.35, 0.3, 0.3), 80.0, 30.0, 1.2],
	"obsidian3": [Color(1.0, 0.4, 0.15, 0.3), 80.0, 15.0, 1.0],
	"brazier1": [Color(1.0, 0.55, 0.2, 0.45), 100.0, 40.0, 0.0],
	"brazier2": [Color(1.0, 0.5, 0.15, 0.45), 110.0, 80.0, 0.0],
	"brazier3": [Color(1.0, 0.45, 0.15, 0.45), 100.0, 40.0, 0.0],
	"sporepod1": [Color(0.75, 0.35, 1.0, 0.4), 90.0, 90.0, 1.5],
	"sporepod2": [Color(0.75, 0.35, 1.0, 0.35), 70.0, 35.0, 1.3],
	"sporepod3": [Color(0.75, 0.35, 1.0, 0.4), 90.0, 40.0, 1.6],
}
## Riftborn kind -> [colour, radius, height above its feet] (their glowing goo and eyes)
const RIFT_LIGHT := {
	"rift": [Color(0.7, 0.35, 1.0, 0.7), 200.0, 90.0],
	"spitbloat": [Color(0.55, 1.0, 0.4, 0.4), 80.0, 40.0],
	"tendrilpod": [Color(0.55, 1.0, 0.4, 0.35), 90.0, 40.0],
	"broodegg": [Color(0.6, 1.0, 0.5, 0.35), 80.0, 30.0],
	"riftbrute": [Color(0.35, 0.7, 1.0, 0.3), 90.0, 90.0],
	"skitterwing": [Color(0.7, 0.4, 1.0, 0.25), 60.0, 20.0],
}
const MAX_AMBIENT := 40
const MAX_AMBIENT_MOBILE := 18

## How strongly the living lights shine in each region: stronger in the dark, smoky
## or underwater ones, where a glow matters most.
const REGION_BOOST := {"ember": 1.35, "hollow": 1.4, "deep": 1.35, "sky": 1.1}

var ambient_on := true
var region_boost := 1.0
var _ambient_left := 0
var _time := 0.0


var _lights: Array = []


func _ambient(at: Vector2, radius: float, color: Color) -> void:
	if _ambient_left <= 0:
		return
	_ambient_left -= 1
	color.a *= region_boost
	_lights.append([at, radius, color])


## The living lights to draw this frame: [position, radius, colour] each.
func ambient_lights() -> Array:
	_lights = []
	_ambient_left = MAX_AMBIENT_MOBILE if OS.has_feature("mobile") else MAX_AMBIENT
	var view := get_viewport_rect()
	var cam := get_viewport().get_camera_2d()
	var left := -INF
	var right := INF
	if cam != null:
		var half := view.size.x * 0.5 / cam.zoom.x
		left = cam.get_screen_center_position().x - half - 200.0
		right = cam.get_screen_center_position().x + half + 200.0
	# burning / frozen robots, Riftborn goo, kaiju spines
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.position.x < left or e.position.x > right:
			continue
		var lift: float = e.height
		if e.burn_timer > 0.0:
			var fl := 0.8 + 0.2 * sin(_time * 23.0 + e.position.x)
			var col := Color(0.8, 0.3, 1.0, 0.5 * fl) if e.burn_void else Color(1.0, 0.5, 0.15, 0.5 * fl)
			_ambient(e.position - Vector2(0.0, lift + 50.0), 110.0, col)
		elif e.get("frozen") != null and e.frozen > 0.0:
			_ambient(e.position - Vector2(0.0, lift + 40.0), 80.0, Color(0.55, 0.85, 1.0, 0.3))
		if e.is_in_group("bosses"):
			var look = e.get("look")
			if look is Dictionary and look.has("glow"):
				var g: Color = look.glow
				g.a = 0.35 + 0.1 * sin(_time * 2.0)
				_ambient(e.position - Vector2(0.0, lift + 150.0), 260.0, g)
			continue
		var rl = RIFT_LIGHT.get(e.kind, null)
		if rl != null:
			var c: Color = rl[0]
			c.a *= 0.8 + 0.2 * sin(_time * 3.0 + e.position.x * 0.01)
			_ambient(e.position - Vector2(0.0, lift + rl[2]), rl[1], c)
	# scenery that glows
	for p in get_tree().get_nodes_in_group("props"):
		if not is_instance_valid(p) or p.broken or p.position.x < left or p.position.x > right:
			continue
		var pl = PROP_LIGHT.get(p.kind, null)
		if pl == null:
			continue
		var c: Color = pl[0]
		var r: float = pl[1]
		if p.has_method("geyser_erupting") and p.geyser_erupting():
			c.a = maxf(c.a, 0.45) * 1.6     # a burst of light while it erupts
			r *= 1.6
		if c.a <= 0.0:
			continue
		if pl[3] > 0.0:
			c.a *= 0.75 + 0.25 * sin(_time * pl[3] * TAU * 0.5 + p.position.x * 0.01)
		else:
			c.a *= 0.85 + 0.15 * sin(_time * 19.0 + p.position.x)   # a flicker
		_ambient(p.position - Vector2(0.0, pl[2]), r, c)
	# the friendly Riftborn's flames light the street round them
	for pl in get_tree().get_nodes_in_group("players"):
		if is_instance_valid(pl) and pl.creature and not pl.dead:
			var col := Color(1.0, 0.5, 0.15, 0.3)
			match pl.claw_kind:
				"freeze": col = Color(0.55, 0.85, 1.0, 0.28)
				"shock": col = Color(1.0, 0.95, 0.45, 0.28)
			col.a *= 0.85 + 0.15 * sin(_time * 17.0)
			_ambient(pl.position - Vector2(0.0, pl.height + 110.0 * pl.size), 170.0 * pl.size, col)
	return _lights
