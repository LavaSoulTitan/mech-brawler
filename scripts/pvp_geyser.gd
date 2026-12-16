extends Node2D
## A LAVA GEYSER in the VOLCANIC PvP arena (main._build_pvp_geysers). A vent in the deck goes round and round:
## IDLE (a faint glow), WARNING (a pulsing ring, so you can run), ERUPT (a column of lava that hurts any
## mech standing in it). It hurts BOTH players the same and only runs while a round is being fought
## (main.pvp_fighting). Shots fly over it. Three of these in the arena, no per-frame cost beyond a redraw
## while it glows. All the numbers are guesses (user can tune them): PVP_GEYSER_* below.

const Cfg = preload("res://scripts/config.gd")

const PVP_GEYSER_IDLE := 3.5     # seconds quiet (a faint glow)
const PVP_GEYSER_WARN := 1.5     # seconds of warning ring
const PVP_GEYSER_ERUPT := 1.0    # seconds of eruption
const PVP_GEYSER_TICK := 0.25    # a mech standing in the lava is hit this often...
const PVP_GEYSER_DAMAGE := 12    # ...for this much (about 48 over a whole eruption)
const PVP_GEYSER_RADIUS := Vector2(80.0, 46.0)   # the footprint on the floor (x along the deck, y into the screen)
const PVP_GEYSER_REACH := 230.0  # a mech jumping higher than this clears the column
const PVP_GEYSER_KNOCK_UP := 260.0

var warn_tex: Texture2D = preload("res://art/pvp_arena/geyser_warn.png")
var erupt_tex: Texture2D = preload("res://art/pvp_arena/geyser_erupt.png")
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
	var ph := phase()
	# the vent: always a faint glow on the deck
	var glow := 0.25 + 0.1 * sin(t * 3.0)
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, PVP_GEYSER_RADIUS.x * 1.1, PVP_GEYSER_RADIUS.y * 1.1, 20), Color(1.0, 0.35, 0.05, glow * 0.5))
	if game == null or not game.pvp_fighting:
		return
	if ph == "warn":
		var pulse := 0.6 + 0.4 * sin(t * 14.0)
		_pic(warn_tex, Color(1.0, 1.0, 1.0, pulse))
		draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, PVP_GEYSER_RADIUS.x, PVP_GEYSER_RADIUS.y, 20), Color(1.0, 0.25, 0.0, 0.25 * pulse))
	elif ph == "erupt":
		_pic(erupt_tex, Color.WHITE)


## A picture, 1 pixel = 2 units, its foot on the vent.
func _pic(tex: Texture2D, mod: Color) -> void:
	var sz := tex.get_size() * 2.0
	draw_set_transform(Vector2(-sz.x * 0.5, -sz.y + 14.0), 0.0, Vector2(2.0, 2.0))
	draw_texture(tex, Vector2.ZERO, mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
