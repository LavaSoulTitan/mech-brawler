extends Node2D
## The BLIZZARD of the FROST PvP arena (main._build_pvp_frost). Snow always falls a little. Every PVP_GUST_CALM seconds
## a GUST comes: PVP_GUST_WARN seconds of warning (the snow starts to lean, arrows show which way), then PVP_GUST_TIME
## seconds of wind that shoves both mechs sideways at PVP_GUST_PUSH units a second (PVP_GUST_ICE times that on ice;
## main._update_pvp_frost reads wind()). It only runs while a round is being fought. One node, about 120 little
## rectangles a frame. Numbers are guesses.

const PVP_GUST_CALM := 8.0
const PVP_GUST_WARN := 1.5
const PVP_GUST_TIME := 3.5
const PVP_GUST_PUSH := 120.0
const PVP_GUST_ICE := 2.0
const FLAKES := 110
const AREA := Rect2(-100.0, -100.0, 2760.0, 1640.0)   # what the arena camera can see

var clock := 0.0
var dir := 1.0          # which way the next / current gust blows
var drift := 0.0        # how far the wind has carried the snow (so the flakes never jump)
var lean := 0.0         # 0 calm .. 1 full gust (eased, for the picture)
var gusts := 0          # (tests)


func _ready() -> void:
	add_to_group("pvp_blizzard")
	z_index = 40   # over the fight


func phase() -> String:
	if clock < PVP_GUST_CALM:
		return "calm"
	if clock < PVP_GUST_CALM + PVP_GUST_WARN:
		return "warn"
	return "gust"


## The shove right now, in units a second along the deck (0 unless a gust is blowing).
func wind() -> float:
	return dir * PVP_GUST_PUSH if phase() == "gust" else 0.0


func _process(delta: float) -> void:
	var game = get_tree().get_first_node_in_group("game")
	var live: bool = game != null and game.pvp_fighting
	if live:
		var before := phase()
		clock += delta
		if clock >= PVP_GUST_CALM + PVP_GUST_WARN + PVP_GUST_TIME:
			clock = 0.0
			dir = -1.0 if randf() < 0.5 else 1.0
		var now := phase()
		if now != before:
			if now == "warn":
				game.hud.show_banner("BLIZZARD!  %s" % ("WIND  >>>" if dir > 0.0 else "<<<  WIND"), PVP_GUST_WARN + 0.5)
				Audio.play("warning", 0.7, -6.0)
			elif now == "gust":
				gusts += 1
				Audio.play("frost", 0.5, 0.0)
	else:
		clock = 0.0
	var want := 1.0 if phase() == "gust" and live else (0.35 if phase() == "warn" and live else 0.0)
	lean = move_toward(lean, want, delta * 1.5)
	drift += dir * (60.0 + 1500.0 * lean) * delta
	queue_redraw()


func _draw() -> void:
	var t := Time.get_ticks_msec() * 0.001
	# a white haze while it blows
	if lean > 0.05:
		draw_rect(AREA, Color(0.85, 0.93, 1.0, 0.12 * lean))
	for i in FLAKES:
		var s := float(i)
		var depth := 0.5 + 0.5 * fposmod(s * 0.6180339, 1.0)   # near flakes are bigger and faster
		var x := AREA.position.x + fposmod(fposmod(s * 127.1, 1.0) * AREA.size.x + drift * depth + sin(t * 1.3 + s) * 14.0, AREA.size.x)
		var y := AREA.position.y + fposmod(fposmod(s * 311.7, 1.0) * AREA.size.y + t * (90.0 + 130.0 * depth) * (1.0 + lean), AREA.size.y)
		var px := 4.0 if depth < 0.75 else 6.0
		var a := 0.55 + 0.4 * depth
		if lean > 0.3:
			# streaks leaning with the wind
			var len := (26.0 + 50.0 * depth) * lean
			draw_rect(Rect2(x - (len if dir > 0.0 else 0.0), y, len, px * 0.5), Color(1.0, 1.0, 1.0, a * 0.55))
		draw_rect(Rect2(x, y, px, px), Color(1.0, 1.0, 1.0, a))
	# the warning: arrows marching the way the wind will blow, along the top of the deck
	if phase() == "warn" or (phase() == "gust" and clock - PVP_GUST_CALM - PVP_GUST_WARN < 0.6):
		var blink := int(t * 6.0) % 2 == 0
		for k in 7:
			var ax := 1280.0 + (float(k) - 3.0) * 150.0 + dir * fposmod(t * 300.0, 150.0)
			var col := Color(0.8, 0.95, 1.0, 0.9 if blink else 0.5)
			for j in 5:   # a chunky chevron
				draw_rect(Rect2(ax - dir * j * 8.0, 470.0 - j * 6.0, 10.0, 6.0), col)
				draw_rect(Rect2(ax - dir * j * 8.0, 470.0 + j * 6.0, 10.0, 6.0), col)
