extends Node2D
## Breakable scenery. One script, several kinds (set `kind` before adding it):
##   crate, barrel, sign       - break in 1 or 2 hits
##   vending, car              - take several hits
##   explosive                 - blows up, hurting robots AND your mech nearby
##   wall                      - a cracked wall hiding a secret stash (titanium!)
##   hydrant                   - breaks into a water jet that knocks robots over
##                               and bounces your mech high into the air
## Solid props can be jumped on and stood on (see top_at).
## Like characters: position.x = along the street, position.y = lane.
## Only attacks from the same lane can hit it.

const Cfg = preload("res://scripts/config.gd")
const Debris = preload("res://scripts/debris.gd")

## half_w / half_d = half its width and depth (for bumping into it), height = how tall
## (jump higher than this to pass over it). solid = blocks walking.
## drops: [item kind, chance 0-1, min amount, max amount]
const KINDS := {
	"crate": {"hp": 2, "half_w": 36.0, "half_d": 14.0, "height": 66.0, "solid": true,
		"colors": [Color("a8743a"), Color("7a4f26"), Color("c99a5b")],
		"drops": [["gold", 0.7, 1, 2], ["repair", 0.12, 1, 1], ["energy", 0.12, 1, 1]]},
	"barrel": {"hp": 1, "half_w": 22.0, "half_d": 12.0, "height": 70.0, "solid": true,
		"colors": [Color("3f7a5a"), Color("2c5540"), Color("9aa3ad")],
		"drops": [["gold", 0.6, 1, 2], ["iron", 0.3, 1, 1], ["energy", 0.15, 1, 1]]},
	"sign": {"hp": 1, "half_w": 26.0, "half_d": 8.0, "height": 84.0, "solid": false,
		"colors": [Color("e0a63a"), Color("2b2018"), Color("f2f2f2")],
		"drops": [["gold", 0.6, 1, 1]]},
	"vending": {"hp": 6, "half_w": 40.0, "half_d": 16.0, "height": 130.0, "solid": true,
		"colors": [Color("c43c4c"), Color("e8e8f0"), Color("5be3ff"), Color("454a54")],
		"drops": [["gold", 1.0, 5, 8], ["repair", 1.0, 1, 1], ["energy", 0.6, 1, 1], ["spread", 0.4, 1, 1]]},
	"car": {"hp": 8, "half_w": 105.0, "half_d": 28.0, "height": 78.0, "solid": true,
		"colors": [Color("3d6fb5"), Color("2a2c36"), Color("9fd0ff"), Color("c0c4cc")],
		"drops": [["gold", 1.0, 6, 9], ["iron", 1.0, 2, 3], ["titanium", 0.1, 1, 1], ["pipe", 0.6, 1, 1]]},
	"explosive": {"hp": 1, "half_w": 22.0, "half_d": 12.0, "height": 70.0, "solid": true,
		"colors": [Color("d6362f"), Color("ffcf3a"), Color("2c2f36")],
		"drops": []},
	"hydrant": {"hp": 2, "half_w": 16.0, "half_d": 10.0, "height": 50.0, "solid": true,
		"colors": [Color("d6362f"), Color("ffcf3a"), Color("9fd0ff")],
		"drops": [["gold", 0.5, 1, 1]]},
	"wall": {"hp": 3, "half_w": 70.0, "half_d": 10.0, "height": 150.0, "solid": true,
		"colors": [Color("8a8f99"), Color("6a6e77"), Color("b0b4bc")],
		"drops": [["gold", 1.0, 10, 10], ["iron", 1.0, 2, 2], ["titanium", 1.0, 1, 1]]},
}

## What each kind is made of, for its knock and break sounds.
const MATERIAL := {"crate": "wood", "sign": "wood", "barrel": "metal", "car": "metal", "vending": "metal",
	"hydrant": "metal", "explosive": "metal", "wall": "stone"}

var kind := "crate"
var stats: Dictionary
var hp := 1
var max_hp := 1
var shake := 0.0
var broken := false
var alarm := 0.0           # car alarm time left
var spray := 0.0           # hydrant water jet time left
var spray_tick := 0.0
var water_sound := 0.0     # time until the gushing sound plays again

const SPRAY_TIME := 6.0
const SPRAY_HALF_W := 40.0


func _ready() -> void:
	stats = KINDS[kind]
	max_hp = stats.hp
	hp = max_hp
	if stats.solid:
		add_to_group("solid")
	add_to_group("breakable")


func _process(delta: float) -> void:
	if shake > 0.0:
		shake = maxf(shake - delta, 0.0)
		queue_redraw()
	if alarm > 0.0:
		alarm = maxf(alarm - delta, 0.0)
		queue_redraw()
	if spray > 0.0:
		spray = maxf(spray - delta, 0.0)
		water_sound -= delta
		if water_sound <= 0.0 and spray > 1.0:
			water_sound = 2.0
			Audio.play("water")
		_update_spray(delta)
		queue_redraw()


## The broken hydrant's water jet: knocks robots down and launches mechs upward.
func _update_spray(delta: float) -> void:
	spray_tick -= delta
	if spray_tick > 0.0:
		return
	spray_tick = 0.15
	for p in get_tree().get_nodes_in_group("players"):
		if absf(p.position.x - position.x) < SPRAY_HALF_W and Cfg.same_lane(p.position.y, position.y) and p.height < 40.0:
			p.launch(1150.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if absf(e.position.x - position.x) < SPRAY_HALF_W + 10.0 and Cfg.same_lane(e.position.y, position.y) and e.can_be_hit():
			e.take_hit(1, 1.0 if e.position.x >= position.x else -1.0, true)


## Would a mech standing at p, `h` pixels off the ground, bump into this?
func blocks(p: Vector2, h: float) -> bool:
	return h < stats.height and absf(p.x - position.x) < stats.half_w + 26.0 \
		and absf(p.y - position.y) < stats.half_d + 10.0


## How high is the top of this thing, if p is standing over it? -1 if p isn't over it.
## (Mechs can jump up and stand on solid props.)
func top_at(p: Vector2) -> float:
	if broken or not stats.solid:
		return -1.0
	if absf(p.x - position.x) < stats.half_w + 26.0 and absf(p.y - position.y) < stats.half_d + 10.0:
		return stats.height
	return -1.0


## Is this in the same lane, and in front of the attacker's fist?
func in_reach(attacker_pos: Vector2, facing: float, reach: float) -> bool:
	var half_w: float = stats.half_w
	var dx := (position.x - attacker_pos.x) * facing
	var lane_slack := maxf(0.0, stats.half_d - 14.0)
	return absf(position.y - attacker_pos.y) < Cfg.LANE_TOLERANCE + lane_slack \
		and dx > -half_w * 0.5 - 20.0 and dx < half_w + reach - 25.0


func hit(dir: float, damage: int = 1) -> void:
	if broken:
		return
	hp -= damage
	shake = 0.18
	queue_redraw()
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		game.shake(3.0 if hp > 0 else 6.0)
		Cfg.sparks(get_parent(), position + Vector2(-dir * stats.half_w, 0.0), stats.height * 0.5, -dir, Color("fff2a8"), 3)
	if hp > 0:
		Audio.play(MATERIAL[kind] + "_hit")
	if kind == "car" and hp > 0:
		if alarm <= 0.0:
			Audio.play("alarm")
		alarm = 4.0   # car alarm! lights flash for a few seconds
	if hp <= 0:
		_break_apart(dir)


func _break_apart(dir: float) -> void:
	broken = true
	if kind != "explosive":   # (the explosion makes the noise)
		Audio.play(MATERIAL[kind] + "_break")
	if kind == "vending" or kind == "car":
		Audio.play("glass")
	remove_from_group("solid")
	remove_from_group("breakable")
	var parent := get_parent()
	var half_w: float = stats.half_w
	var height: float = stats.height
	var pieces := 10 + int(half_w / 10.0)
	for i in mini(pieces, Cfg.debris_room(get_tree())):
		var d = Debris.new()
		d.position = position + Vector2(randf_range(-half_w, half_w), randf_range(-height, -10.0))
		d.ground_y = position.y + randf_range(-4.0, 8.0)
		d.velocity = Vector2(dir * randf_range(60.0, 380.0) + randf_range(-120.0, 120.0), randf_range(-620.0, -180.0))
		d.spin = randf_range(-12.0, 12.0)
		d.size = Vector2(randf_range(8.0, 18.0), randf_range(5.0, 10.0))
		d.color = stats.colors.pick_random()
		parent.add_child.call_deferred(d)
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		if kind == "explosive":
			game.explode(position)
		else:
			game.drop_items(position, stats.drops)
		if kind == "wall":
			game.show_message("SECRET STASH!")
	if kind == "hydrant":
		spray = SPRAY_TIME   # the stump stays and gushes water for a while
		queue_redraw()
		return
	queue_free()


# ---------------------------------------------------------------- drawing

func _box(rect: Rect2, fill: Color) -> void:
	Cfg.shaded_box(self, rect, fill)


func _draw() -> void:
	var half_w: float = stats.half_w
	draw_colored_polygon(
		Cfg.ellipse_points(Vector2(0.0, 2.0), half_w + 10.0, 10.0 + stats.half_d * 0.3),
		Color(0.0, 0.0, 0.0, 0.3))
	var sx := sin(shake * 90.0) * 3.0 if shake > 0.0 else 0.0
	draw_set_transform(Vector2(sx, 0.0), 0.0, Vector2.ONE)
	match kind:
		"crate": _draw_crate()
		"barrel": _draw_barrel(Color("3f7a5a"), false)
		"explosive": _draw_barrel(Color("d6362f"), true)
		"sign": _draw_sign()
		"vending": _draw_vending()
		"car": _draw_car()
		"wall": _draw_wall()
		"hydrant": _draw_hydrant()
	if hp < max_hp and not broken:
		_draw_cracks()


func _draw_hydrant() -> void:
	if not broken:
		_box(Rect2(-12.0, -40.0, 24.0, 40.0), Color("d6362f"))
		_box(Rect2(-18.0, -30.0, 36.0, 8.0), Color("b02a24"))      # side nozzles
		draw_colored_polygon(Cfg.ellipse_points(Vector2(0.0, -40.0), 12.0, 10.0, 12), Color("e04a40"))
		_box(Rect2(-4.0, -54.0, 8.0, 6.0), Color("ffcf3a"))
		return
	# broken: a stump and (while it lasts) a big jet of water
	_box(Rect2(-12.0, -14.0, 24.0, 14.0), Color("b02a24"))
	if spray <= 0.0:
		return
	var strength := clampf(spray / 1.0, 0.0, 1.0)     # dies down in the last second
	var top := -260.0 * strength - 20.0
	var t := Time.get_ticks_msec() * 0.001
	draw_rect(Rect2(-14.0, top, 28.0, -14.0 - top), Color(0.55, 0.8, 1.0, 0.55))
	draw_rect(Rect2(-7.0, top, 14.0, -14.0 - top), Color(0.85, 0.95, 1.0, 0.8))
	for i in 10:
		var phase := fmod(t * 1.7 + i * 0.1, 1.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := Vector2(side * (12.0 + phase * 46.0), top + phase * phase * 200.0)
		draw_circle(p, 6.0 - phase * 3.0, Color(0.75, 0.9, 1.0, 0.85 - phase * 0.6))
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 40.0 * strength + 10.0, 9.0, 16), Color(0.5, 0.75, 1.0, 0.35))   # puddle


func _draw_cracks() -> void:
	var half_w: float = stats.half_w
	var height: float = stats.height
	var crack := Color(0.1, 0.05, 0.0, 0.85)
	var damage := 1.0 - float(hp) / float(max_hp)
	draw_polyline(PackedVector2Array([
		Vector2(-half_w * 0.2, -height), Vector2(half_w * 0.05, -height * 0.7),
		Vector2(-half_w * 0.25, -height * 0.45), Vector2(half_w * 0.1, -height * 0.2)]), crack, 3.0)
	if damage > 0.5:
		draw_polyline(PackedVector2Array([
			Vector2(half_w * 0.5, -height * 0.9), Vector2(half_w * 0.3, -height * 0.6),
			Vector2(half_w * 0.6, -height * 0.35)]), crack, 3.0)


func _draw_crate() -> void:
	var w := 36.0
	var h := 66.0
	var wood := Color("b3803f")
	var wood_dark := Color("7a4f26")
	var outline := Color(0.0, 0.0, 0.0, 0.6)
	var face := Rect2(-w, -h, w * 2.0, h)
	draw_rect(face, wood)
	var top := PackedVector2Array([Vector2(-w, -h), Vector2(w, -h), Vector2(w - 8.0, -h - 14.0), Vector2(-w + 8.0, -h - 14.0)])
	draw_colored_polygon(top, wood.lightened(0.2))
	draw_line(Vector2(-w, -h * 0.66), Vector2(w, -h * 0.66), wood_dark, 2.0)
	draw_line(Vector2(-w, -h * 0.33), Vector2(w, -h * 0.33), wood_dark, 2.0)
	draw_line(Vector2(-w + 4.0, -6.0), Vector2(w - 4.0, -h + 6.0), wood_dark, 5.0)
	draw_rect(face, outline, false, 2.0)
	draw_polyline(PackedVector2Array([top[0], top[3], top[2], top[1]]), outline, 2.0)


func _draw_barrel(body: Color, explosive: bool) -> void:
	var w := 22.0
	var h := 70.0
	_box(Rect2(-w, -h, w * 2.0, h), body)
	draw_rect(Rect2(-w + 6.0, -h + 4.0, 8.0, h - 8.0), body.lightened(0.25))   # shine
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0.0, -h), w, 7.0, 16), body.lightened(0.15))
	for y in [-h * 0.25, -h * 0.75]:
		draw_rect(Rect2(-w, y - 3.0, w * 2.0, 6.0), Color("2c2f36"))
	if explosive:
		# a yellow warning diamond with a black flame mark
		var c := Vector2(0.0, -h * 0.5)
		var pts := PackedVector2Array([c + Vector2(0, -14), c + Vector2(14, 0), c + Vector2(0, 14), c + Vector2(-14, 0)])
		draw_colored_polygon(pts, Color("ffcf3a"))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(5, 5), c + Vector2(-5, 5)]), Color("2c2f36"))
		# blinking light so kids learn it's special
		if int(Time.get_ticks_msec() * 0.003) % 2 == 0:
			draw_circle(Vector2(0.0, -h - 6.0), 4.0, Color("ffef8a"))
		queue_redraw()


func _draw_sign() -> void:
	# a fold-out street sign on a pole
	_box(Rect2(-3.0, -84.0, 6.0, 84.0), Color("2b2018"))
	_box(Rect2(-26.0, -84.0, 52.0, 40.0), Color("e0a63a"))
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -52), Vector2(10, -52), Vector2(10, -58), Vector2(18, -64), Vector2(10, -70), Vector2(10, -76), Vector2(-14, -76)]), Color("2b2018"))
	_box(Rect2(-18.0, -6.0, 36.0, 6.0), Color("454a54"))


func _draw_vending() -> void:
	var w := 40.0
	var h := 130.0
	_box(Rect2(-w, -h, w * 2.0, h), Color("c43c4c"))
	_box(Rect2(-w + 8.0, -h + 10.0, 48.0, 80.0), Color("1e2238"))   # glass front
	for r in 4:
		for c in 3:
			var col: Color = [Color("ffcf3a"), Color("5ee35e"), Color("5be3ff")][(r + c) % 3]
			draw_rect(Rect2(-w + 13.0 + c * 15.0, -h + 16.0 + r * 19.0, 10.0, 12.0), col)
	_box(Rect2(14.0, -h + 20.0, 18.0, 30.0), Color("e8e8f0"))    # buttons panel
	_box(Rect2(-w + 8.0, -28.0, 48.0, 16.0), Color("2c2f36"))    # tray
	draw_rect(Rect2(-w, -h, w * 2.0, 10.0), Color("e8e8f0"))


func _draw_car() -> void:
	var w := 105.0
	var body := Color("3d6fb5")
	var dark := Color("2a2c36")
	# body, cabin, windows
	_box(Rect2(-w, -56.0, w * 2.0, 38.0), body)
	_box(Rect2(-w * 0.55, -84.0, w * 1.05, 30.0), body.darkened(0.1))
	draw_rect(Rect2(-w * 0.5, -80.0, w * 0.45, 22.0), Color("9fd0ff"))
	draw_rect(Rect2(w * 0.0, -80.0, w * 0.45, 22.0), Color("9fd0ff"))
	draw_rect(Rect2(w - 12.0, -48.0, 12.0, 10.0), Color("ffef8a"))   # headlight
	draw_rect(Rect2(-w, -48.0, 10.0, 10.0), Color("ff4a3a"))         # tail light
	if alarm > 0.0 and int(alarm * 8.0) % 2 == 0:
		# car alarm: lights flash on and off
		draw_circle(Vector2(w - 6.0, -43.0), 16.0, Color(1.0, 0.75, 0.2, 0.6))
		draw_circle(Vector2(-w + 5.0, -43.0), 16.0, Color(1.0, 0.75, 0.2, 0.6))
	# wheels
	for x in [-w * 0.6, w * 0.6]:
		draw_circle(Vector2(x, -16.0), 18.0, dark)
		draw_circle(Vector2(x, -16.0), 8.0, Color("c0c4cc"))


func _draw_wall() -> void:
	var w := 70.0
	var h := 150.0
	_box(Rect2(-w, -h, w * 2.0, h), Color("8a8f99"))
	# bricks
	var brick := Color(0.0, 0.0, 0.0, 0.25)
	for r in 7:
		var y := -h + 10.0 + r * 20.0
		draw_line(Vector2(-w, y), Vector2(w, y), brick, 2.0)
		var off := 0.0 if r % 2 == 0 else 20.0
		var bx := -w + off
		while bx < w:
			draw_line(Vector2(bx, y), Vector2(bx, y + 20.0), brick, 2.0)
			bx += 40.0
	# a big crack and a sneaky glint of treasure behind it
	draw_polyline(PackedVector2Array([Vector2(-10, -h), Vector2(6, -110), Vector2(-14, -80), Vector2(10, -50), Vector2(-4, 0)]), Color(0.1, 0.1, 0.12), 4.0)
	if int(Time.get_ticks_msec() * 0.002) % 3 == 0:
		draw_circle(Vector2(2.0, -92.0), 3.0, Color("5be3ff"))
	queue_redraw()
