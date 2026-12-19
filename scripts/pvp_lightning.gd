extends Node2D
## A LIGHTNING STRIKE in the CRYSTAL PvP arena (user, 2026-12-19; main._update_pvp_storm makes one every few seconds).
## The same idea as the volcanic geysers: first a WARNING (static crackles in a ring on the floor for PVP_BOLT_WARN
## seconds, so you can run), then the BOLT comes down from the sky and hurts any mech still in the ring, once.
## It hurts BOTH players the same (a hazard hit: no match stats, no stun) and breaks MOB FRENZY robots standing in it.
## A scorch mark stays for a moment. Shots fly over the ring. All numbers are guesses: PVP_BOLT_* below.

const Cfg = preload("res://scripts/config.gd")
const SpecialFx = preload("res://scripts/special_fx.gd")

const PVP_BOLT_WARN := 1.4       # seconds of warning
const PVP_BOLT_DAMAGE := 22      # to a mech in the ring when the bolt lands
const PVP_BOLT_RADIUS := Vector2(74.0, 40.0)   # the ring on the floor (x along the deck, y into the screen)
const PVP_BOLT_REACH := 260.0    # a mech jumping higher than this is still hit: lightning comes from above (kept for tuning)
const PVP_BOLT_SCORCH := 2.2     # seconds the scorch mark stays
const PVP_BOLT_ROBOT := 6        # damage to a robot in the ring

## The floor pictures (tools/pack_pvp_fx.gd): 0-3 warning, 4 flash, 5 hot scorch, 6 cold scorch.
var mark_tex: Texture2D = preload("res://art/pvp_arena/strike_mark.png")
const CELL := Vector2(96.0, 48.0)

var age := 0.0
var struck := false
var hit_log := 0   # mechs it hit (tests)


func _ready() -> void:
	add_to_group("pvp_strikes")
	z_index = -1   # the mark lies on the floor, under the mechs (the bolt is its own picture, in front)
	Audio.play("frost", 1.6, -12.0)


func covers(at: Vector2) -> bool:
	var d := at - position
	return (d.x * d.x) / (PVP_BOLT_RADIUS.x * PVP_BOLT_RADIUS.x) + (d.y * d.y) / (PVP_BOLT_RADIUS.y * PVP_BOLT_RADIUS.y) <= 1.0


func _physics_process(delta: float) -> void:
	var game = get_tree().get_first_node_in_group("game")
	if not struck and (game == null or not game.pvp_fighting):
		queue_free()   # the round ended during the warning: no bolt
		return
	age += delta
	if not struck and age >= PVP_BOLT_WARN:
		struck = true
		_strike(game)
	if age >= PVP_BOLT_WARN + PVP_BOLT_SCORCH:
		queue_free()
		return
	queue_redraw()


func _strike(game) -> void:
	# the bolt: the Thunderstrike's lightning picture, in the crystal arena's colours, from above the screen
	var fx = SpecialFx.new()
	fx.kind = "thunder"
	fx.color = Color("7ff4ff")
	fx.glow = Color("8a4dff")
	fx.width = 1.8
	fx.life = 0.4
	fx.from = position + Vector2(randf_range(-160.0, 160.0), -position.y - 120.0)
	fx.to = position
	get_parent().add_child(fx)
	Audio.play("explosion", 1.5, -6.0)
	Audio.play("zap", 0.7, -2.0)
	game.shake(7.0)
	game.light(position, 40.0, 260.0, Color("9fe8ff"), 0.25)
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead or not covers(p.position) or not p.pvp_hittable():
			continue
		p.pvp_hit(PVP_BOLT_DAMAGE, 1.0 if p.position.x >= position.x else -1.0, false, true, true)
		p.hurt_timer = maxf(p.hurt_timer, 0.25)   # a jolt
		hit_log += 1
		Cfg.sparks(get_parent(), p.position, 80.0, 0.0, Color("9fe8ff"), 6)
	Cfg.last_attacker = null   # (nobody's kill)
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_in_group("rivals") and covers(e.position) and e.can_be_hit():
			e.take_hit(PVP_BOLT_ROBOT, 1.0 if e.position.x >= position.x else -1.0, true)


func _draw() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var frame := 0
	var a := 1.0
	if not struck:
		var k := age / PVP_BOLT_WARN
		frame = clampi(int(k * 4.0), 0, 3)
		a = 0.75 + 0.25 * sin(t * (14.0 + 20.0 * k))
	else:
		var s := age - PVP_BOLT_WARN
		if s < 0.12:
			frame = 4
		elif s < 0.8:
			frame = 5
		else:
			frame = 6
			a = clampf((PVP_BOLT_SCORCH - s) / 0.8, 0.0, 1.0)
	var size := CELL * 2.0 * (1.35 if frame == 4 else 1.0)
	# (the warning flips left-right a few times a second so the crackles jump about)
	var flip := -1.0 if (not struck and int(t * 9.0) % 2 == 0) else 1.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(flip, 1.0))
	draw_texture_rect_region(mark_tex, Rect2(-size * 0.5, size), Rect2(frame * CELL.x, 0.0, CELL.x, CELL.y), Color(1.0, 1.0, 1.0, a))
	draw_set_transform(Vector2.ZERO)
