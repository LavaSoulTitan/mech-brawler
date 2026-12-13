extends Node2D
## The PVP ARENA's backdrop (main._build_pvp_backdrop): the grandstand along the back and
## the steel deck the mechs fight on, from PixelLab pictures packed by tools/pack_pvp_arena.gd.
## 1 picture pixel = 2 world units, like the mech sprites. It is a handful of pictures
## drawn once (no per-frame drawing), so it costs the tablet next to nothing.

const STANDS_BOTTOM := 420.0   # where the grandstand's armoured wall meets the floor
const LEFT := -1000.0          # drawn wider than the arena, for wide screens and shake
const RIGHT := 3600.0
const TOP := -700.0
const BOTTOM := 2000.0

# Held here so they stay loaded (a picture first loaded inside _draw shows as a white box).
var stands: Texture2D = preload("res://art/pvp_arena/stands.png")
var floor_tex: Texture2D = preload("res://art/pvp_arena/floor.png")
var kerb: Texture2D = preload("res://art/pvp_arena/kerb.png")


func _draw() -> void:
	var sw := stands.get_width() * 2.0
	var sh := stands.get_height() * 2.0
	var stands_top := STANDS_BOTTOM - sh
	# the night sky over the stands: the colour of the picture's top edge
	draw_rect(Rect2(LEFT, TOP, RIGHT - LEFT, stands_top - TOP + 4.0), Color("0b0d1c"))
	# the deck: steel panels, tiled edge to edge, behind a hazard-striped kerb
	var fw := floor_tex.get_width() * 2.0
	var fh := floor_tex.get_height() * 2.0
	var kh := kerb.get_height() * 2.0
	var y := STANDS_BOTTOM + kh - 4.0
	while y < BOTTOM:
		var x := LEFT
		while x < RIGHT:
			_pic(floor_tex, Vector2(x, y))
			x += fw
		y += fh
	# the grandstand
	var x := LEFT
	while x < RIGHT:
		_pic(stands, Vector2(x, stands_top))
		x += sw
	x = LEFT
	while x < RIGHT:
		_pic(kerb, Vector2(x, STANDS_BOTTOM - 4.0))
		x += kerb.get_width() * 2.0
	# the shadow of the wall on the deck, and a strip of light along its foot
	for k in 4:
		draw_rect(Rect2(LEFT, STANDS_BOTTOM + kh - 4.0 + k * 10.0, RIGHT - LEFT, 10.0), Color(0.0, 0.0, 0.05, 0.4 - k * 0.1))
	draw_rect(Rect2(LEFT, STANDS_BOTTOM - 6.0, RIGHT - LEFT, 4.0), Color(1.0, 0.55, 0.2, 0.7))


func _pic(tex: Texture2D, at: Vector2) -> void:
	draw_set_transform(at, 0.0, Vector2(2.0, 2.0))
	draw_texture(tex, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
