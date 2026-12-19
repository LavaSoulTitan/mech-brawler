extends Node2D
## A SLIPPERY ICE patch in the FROST PvP arena (main._build_pvp_frost; the picture is the parent's pick C10, packed by
## tools/pack_pvp_arena.gd). It lies flat on the floor (the packer takes the slab's side wall away, _flat_ice); a mech walking on it slides (Player.on_ice, ICE_GRIP): slow to
## get going, slow to stop, wide turns, and the blizzard pushes it further. Jumping over it is safe. Shots fly over it.

const PVP_ICE_RADIUS := Vector2(150.0, 78.0)   # the slippery footprint (x along the deck, y into the screen)

var tex: Texture2D = preload("res://art/pvp_arena/frost_ice.png")
var flip := false


func _ready() -> void:
	add_to_group("pvp_ice")
	z_index = -2   # on the floor, under the zone ring, the mechs and the cover


func covers(at: Vector2) -> bool:
	var d := at - position
	return (d.x * d.x) / (PVP_ICE_RADIUS.x * PVP_ICE_RADIUS.x) + (d.y * d.y) / (PVP_ICE_RADIUS.y * PVP_ICE_RADIUS.y) <= 1.0


func _process(_delta: float) -> void:
	queue_redraw()   # (the glints move)


func _draw() -> void:
	var size := tex.get_size() * 2.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
	draw_texture_rect(tex, Rect2(-size * 0.5, size), false)
	draw_set_transform(Vector2.ZERO)
	# glints sliding over the ice, so it reads as wet and slippery
	var t := Time.get_ticks_msec() * 0.001
	for i in 5:
		var k := fposmod(t * 0.35 + float(i) * 0.21 + position.x * 0.001, 1.0)
		var gx := lerpf(-PVP_ICE_RADIUS.x * 0.7, PVP_ICE_RADIUS.x * 0.7, fposmod(float(i) * 0.37 + 0.1, 1.0))
		var gy := lerpf(-PVP_ICE_RADIUS.y * 0.55, PVP_ICE_RADIUS.y * 0.4, fposmod(float(i) * 0.61 + 0.3, 1.0))
		var a := sin(k * PI)
		if a > 0.55:
			draw_rect(Rect2(gx - 8.0, gy - 2.0, 16.0, 4.0), Color(1.0, 1.0, 1.0, 0.85))
			draw_rect(Rect2(gx - 2.0, gy - 8.0, 4.0, 16.0), Color(1.0, 1.0, 1.0, 0.85))
		elif a > 0.3:
			draw_rect(Rect2(gx - 2.0, gy - 2.0, 4.0, 4.0), Color(1.0, 1.0, 1.0, 0.7))
