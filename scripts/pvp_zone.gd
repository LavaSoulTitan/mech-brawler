extends Node2D
## ZONE CONTROL's glowing zone (PvP mode "zones", user 2026-12-19; main.gd "PvP variety"). A ring of light on the arena
## floor. A mech standing in it ALONE scores for its player (main.pvp_zone_score); with both mechs inside it is fought
## over and nobody scores. It stays PVP_ZONE_TIME seconds, then fades and comes up somewhere else (main.pvp_zone_spot),
## "to keep the game moving". It only runs while a round is being fought. Numbers are guesses: PVP_ZONE_* below.

const PVP_ZONE_TIME := 12.0       # seconds a zone stays where it is
const PVP_ZONE_ARRIVE := 1.5      # seconds a new zone takes to come up (it does not score yet)
const PVP_ZONE_RADIUS := Vector2(165.0, 80.0)   # the footprint on the floor (x along the deck, y into the screen)
const PVP_ZONE_NEUTRAL := Color("e8f4ff")
const PVP_ZONE_FOUGHT := Color("ff5a4a")

## The picture (tools/pack_pvp_fx.gd, drawn by code in whites so it can be tinted): FRAMES cells side by side.
var ring_tex: Texture2D = preload("res://art/pvp_arena/zone_ring.png")
const CELL := Vector2(176.0, 88.0)
const FRAMES := 8
const FPS := 8.0

var age := 0.0          # since it came up here
var owner_pid := -1     # who is scoring right now (-1 nobody, 2 fought over)
var colors: Array = [Color("ffd34a"), Color("5be3ff")]   # main.PLAYER_COLORS
var moves := 0          # how many times it has moved (tests)


func _ready() -> void:
	add_to_group("pvp_zones")
	z_index = -1   # flat on the floor: under the mechs and the cover


func covers(at: Vector2) -> bool:
	var d := at - position
	return (d.x * d.x) / (PVP_ZONE_RADIUS.x * PVP_ZONE_RADIUS.x) + (d.y * d.y) / (PVP_ZONE_RADIUS.y * PVP_ZONE_RADIUS.y) <= 1.0


func live() -> bool:
	return age >= PVP_ZONE_ARRIVE and age < PVP_ZONE_TIME


## Put it somewhere new: it comes up again from nothing.
func move_to(at: Vector2) -> void:
	position = at
	age = 0.0
	owner_pid = -1
	moves += 1
	Audio.play("summon", 1.3, -8.0)


func _physics_process(delta: float) -> void:
	var game = get_tree().get_first_node_in_group("game")
	if game == null or not game.pvp_fighting:
		owner_pid = -1
		queue_redraw()
		return
	age += delta
	if age >= PVP_ZONE_TIME:
		move_to(game.pvp_zone_spot(position))
	owner_pid = -1
	if live():
		var inside: Array = []
		for p in get_tree().get_nodes_in_group("players"):
			if not p.dead and covers(p.position):
				inside.append(p.pid)
		if inside.size() == 1:
			owner_pid = inside[0]
			game.pvp_zone_score(owner_pid, delta)
		elif inside.size() > 1:
			owner_pid = 2
	queue_redraw()


func _draw() -> void:
	var t := Time.get_ticks_msec() * 0.001
	# fades in as it arrives, blinks for its last 2 seconds, so both players can see the move coming
	var a := clampf(age / PVP_ZONE_ARRIVE, 0.0, 1.0)
	var left := PVP_ZONE_TIME - age
	if left < 2.0 and int(t * 8.0) % 2 == 0:
		a *= 0.45
	var tint: Color = PVP_ZONE_NEUTRAL
	if owner_pid == 2:
		tint = PVP_ZONE_FOUGHT if int(t * 6.0) % 2 == 0 else PVP_ZONE_NEUTRAL
	elif owner_pid >= 0:
		tint = colors[owner_pid]
	var grow := 0.6 + 0.4 * a   # (it opens out as it arrives)
	var f := int(t * FPS) % FRAMES
	var size := CELL * 2.0 * grow
	draw_texture_rect_region(ring_tex, Rect2(-size * 0.5, size), Rect2(f * CELL.x, 0.0, CELL.x, CELL.y), Color(tint.r, tint.g, tint.b, a))
	# a soft pillar of light standing on the rim: a few thin bars that climb and fade (shows the zone behind cover too)
	if a >= 1.0:
		for i in 10:
			var ang := float(i) / 10.0 * TAU + t * 0.6
			var at := Vector2(cos(ang) * PVP_ZONE_RADIUS.x, sin(ang) * PVP_ZONE_RADIUS.y)
			var life := fposmod(t * 0.7 + float(i) * 0.37, 1.0)
			var h := 30.0 + 70.0 * life
			draw_rect(Rect2(at.x - 2.0, at.y - h, 4.0, 14.0), Color(tint.r, tint.g, tint.b, 0.7 * (1.0 - life)))
	# the time left here: a row of pips under the ring's front edge
	if live():
		var pips := 8
		var on := ceili(left / (PVP_ZONE_TIME - PVP_ZONE_ARRIVE) * pips)
		for i in pips:
			var px := (float(i) - (pips - 1) * 0.5) * 14.0
			draw_rect(Rect2(px - 5.0, PVP_ZONE_RADIUS.y + 14.0, 10.0, 6.0), Color("0c1020"))
			if i < on:
				draw_rect(Rect2(px - 3.0, PVP_ZONE_RADIUS.y + 15.0, 6.0, 4.0), tint)
