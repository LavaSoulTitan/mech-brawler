extends Node2D
## A LAVA GEYSER in the VOLCANIC PvP arena (main._build_pvp_geysers). A vent in the deck goes round and round:
## IDLE (a faint hairline glow in the floor), WARNING (the crack widens and glows, embers rise, so you can run), ERUPT (the crack splits open and a column of fire and lava that hurts any
## mech standing in it). It hurts BOTH players the same and only runs while a round is being fought
## (main.pvp_fighting). Shots fly over it. Three of these in the arena, no per-frame cost beyond a redraw
## while it glows. All the numbers are guesses (user can tune them): PVP_GEYSER_* below.

const Cfg = preload("res://scripts/config.gd")

const PVP_GEYSER_IDLE := 3.5     # seconds quiet (a hairline crack)
const PVP_GEYSER_WARN := 1.5     # seconds of warning ring
const PVP_GEYSER_ERUPT := 1.0    # seconds of eruption
const PVP_GEYSER_TICK := 0.25    # a mech standing in the lava is hit this often...
const PVP_GEYSER_DAMAGE := 12    # ...for this much (about 48 over a whole eruption)
const PVP_GEYSER_RADIUS := Vector2(80.0, 46.0)   # the footprint on the floor (x along the deck, y into the screen)
const PVP_GEYSER_REACH := 230.0  # a mech jumping higher than this clears the column
const PVP_GEYSER_KNOCK_UP := 260.0

## The pictures (tools/pack_pvp_geysers.gd, drawn by code): 3 crack shapes x 7 states, and 8 frames of the fire column.
var crack_tex: Texture2D = preload("res://art/pvp_arena/geyser_cracks.png")
var column_tex: Texture2D = preload("res://art/pvp_arena/geyser_column.png")
const CRACK_W := 96
const CRACK_H := 48
const COL_W := 96
const COL_H := 144
const COL_FRAMES := 8
const COL_FPS := 14.0         # the column's frames cycle this fast
const COOL_TIME := 1.2        # after an eruption the crack glows red, then dims (the start of IDLE)
var variant := 0              # which of the 3 crack shapes (main gives each vent its own)
var clock := 0.0     # where it is in its cycle (0 .. cycle length)
var tick := 0.0
var erupting := false   # (the eruption is on this frame)
var was_erupting := false
var hit_log := 0     # how many hits it has dealt (tests)


static func cycle() -> float:
	return PVP_GEYSER_IDLE + PVP_GEYSER_WARN + PVP_GEYSER_ERUPT


func _ready() -> void:
	add_to_group("pvp_geysers")


## "idle", "warn" or "erupt" for a time in the cycle.
static func phase_at(t: float) -> String:
	t = fposmod(t, cycle())
	if t < PVP_GEYSER_IDLE:
		return "idle"
	if t < PVP_GEYSER_IDLE + PVP_GEYSER_WARN:
		return "warn"
	return "erupt"


func phase() -> String:
	return phase_at(clock)


## Is a floor position inside the lava's footprint?
func covers(at: Vector2) -> bool:
	var d := at - position
	return (d.x * d.x) / (PVP_GEYSER_RADIUS.x * PVP_GEYSER_RADIUS.x) + (d.y * d.y) / (PVP_GEYSER_RADIUS.y * PVP_GEYSER_RADIUS.y) <= 1.0


func _process(delta: float) -> void:
	var game = get_tree().get_first_node_in_group("game")
	if game == null or not game.pvp_fighting:
		erupting = false
		if was_erupting:
			was_erupting = false
			queue_redraw()
		return
	clock = fposmod(clock + delta, cycle())
	erupting = phase() == "erupt"
	if erupting and not was_erupting:
		Audio.play("explosion", 0.7, -10.0)
		game.shake(4.0)
		tick = 0.0
	was_erupting = erupting
	if erupting:
		tick -= delta
		if tick <= 0.0:
			tick = PVP_GEYSER_TICK
			_burn(game)
	queue_redraw()


## Hurts every mech in the lava. It counts as a hazard hit (no match stats, no stun, no blink, so it can't lock
## anyone down) and gives a small hop the first time.
func _burn(game) -> void:
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead or p.height > PVP_GEYSER_REACH or not covers(p.position):
			continue
		if p.pvp_hittable():
			p.pvp_hit(PVP_GEYSER_DAMAGE, 1.0 if p.position.x >= position.x else -1.0, false, true, true)
			hit_log += 1
			if p.height <= p.floor_h + 1.0:
				p.launch(PVP_GEYSER_KNOCK_UP)
			Cfg.sparks(get_parent(), p.position, 60.0, 0.0, Color("ff9a2a"), 4)


func _draw() -> void:
	var game = get_tree().get_first_node_in_group("game") if is_inside_tree() else null
	var t := Time.get_ticks_msec() * 0.001
	var live: bool = game != null and game.pvp_fighting
	var ph := phase()
	var c := fposmod(clock, cycle())
	# which crack picture: idle hairline, warning pulses, open (glowing), cooling red then dim
	var state := 0
	if live:
		if ph == "warn":
			state = 1 + int(t * 6.0) % 2
		elif ph == "erupt":
			state = 3 + int(t * 10.0) % 2
		elif c < COOL_TIME * 0.5:
			state = 5
		elif c < COOL_TIME:
			state = 6
	# (the crack pictures carry their own dithered glow on the floor)
	# the crack (flat on the floor): 1 picture pixel = 2 units
	var src := Rect2(state * CRACK_W, (variant % 3) * CRACK_H, CRACK_W, CRACK_H)
	var flick := 0.85 + 0.15 * sin(t * 9.0 + position.x) if state == 0 else 1.0
	draw_texture_rect_region(crack_tex, Rect2(-CRACK_W, -CRACK_H, CRACK_W * 2.0, CRACK_H * 2.0), src, Color(1.0, 1.0, 1.0, flick))
	if not live:
		return
	if ph == "warn":
		# heat: embers drift up off the crack, more as the eruption gets closer
		var k := (c - PVP_GEYSER_IDLE) / PVP_GEYSER_WARN
		for i in 3 + int(7.0 * k):
			var seed := float(i) * 12.9898 + position.x * 0.01
			var life := fposmod(t * 0.9 + fposmod(seed * 43758.5453, 1.0), 1.0)
			var ex := (fposmod(seed * 7.13, 1.0) - 0.5) * PVP_GEYSER_RADIUS.x * 1.5
			draw_rect(Rect2(ex + sin(life * 6.0 + seed) * 6.0, -life * 60.0 - 4.0, 4.0, 4.0), Color(1.0, 0.55 + 0.3 * life, 0.1, 1.0 - life))
	elif ph == "erupt":
		# the column: grows at the start, shrinks at the end, frames cycling fast (nearest: hard pixels)
		var e := (c - PVP_GEYSER_IDLE - PVP_GEYSER_WARN) / PVP_GEYSER_ERUPT
		var grow := clampf(e / 0.2, 0.0, 1.0)
		var shrink := clampf((1.0 - e) / 0.25, 0.0, 1.0)
		var h := sqrt(grow) * shrink
		if h > 0.02:
			var f := int(t * COL_FPS + position.x * 0.1) % COL_FRAMES
			var w := 0.55 + 0.45 * h   # a narrower column while it is small
			var sz := Vector2(COL_W * 2.0 * w, COL_H * 2.0 * h) * 1.35
			# the vent is 14 picture pixels above the bottom of the cell
			draw_texture_rect_region(column_tex, Rect2(-sz.x * 0.5, -sz.y + 38.0 * h, sz.x, sz.y), Rect2(f * COL_W, 0, COL_W, COL_H))
