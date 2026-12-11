extends Node2D
## A weapon's own finishing effect: a robot or Riftborn finished off by a Legendary or
## Mythical weapon goes out in that weapon's style (on top of the usual break-up).
##   melt   (Inferno Cannon, Inferno Beam, Inferno Blade): a roaring column of flame, a
##          scorch mark and smoke; robot parts fly off charred black
##   nova   (Inferno Rack, Mythical): a huge ring of fire and pink sparkles bursting outwards
##   zap    (Storm Coil): lightning strikes down onto it, arcs crackle round the spot
##   rail   (Rail Gun): a blue shock ring and a streak where the slug carried it away
##   chain  (Rocket Pod, Swarm Missiles): a string of explosions
##   launch (Wrecking Ball): it is knocked sky high (enemy.gd) and bursts with a big star
##   crush  (Quake Hammer): flattened into the street, cracks and a dust ring
##   glow   (any other Legendary or Mythical weapon): a burst in the weapon's own colour
## Kid friendly: fire, sparks, stars and smoke, nothing gory. At most MAX_AT_ONCE run at
## once (the tablet), each is one node drawing a few shapes for under a second.

const Cfg = preload("res://scripts/config.gd")
const Weapons = preload("res://scripts/weapons.gd")

const STYLE := {"inferno": "melt", "inferno_beam": "melt", "inferno_blade": "melt",
	"inferno_rack": "nova", "storm": "zap", "railgun": "rail", "rocket_pod": "chain", "swarm": "chain",
	"wrecking_ball": "launch", "quake_hammer": "crush"}
const TIME := {"melt": 1.0, "nova": 0.9, "zap": 0.6, "rail": 0.5, "chain": 0.6, "launch": 0.6, "crush": 0.7, "glow": 0.6}
const MAX_AT_ONCE := 4

var style := "glow"
var color := Color.WHITE
var size := 1.0
var dir := 1.0
var lift := 60.0          # how high the body was when it went
var age := 0.0
var bolts: Array = []     # zap: the lightning paths (redrawn every few frames)
var booms_done := 0


## The kill style of a weapon ("" = an ordinary weapon: no special effect).
static func style_for(weapon: String) -> String:
	if weapon == "":
		return ""
	if STYLE.has(weapon):
		return STYLE[weapon]
	var row: Dictionary = Weapons.MELEE.get(weapon, Weapons.GUNS.get(weapon, {}))
	if row.get("rarity", "") in ["Legendary", "Mythical"]:
		return "glow"
	return ""


## How the robot's parts should fly for this weapon: [tint, speed multiplier].
static func debris_look(weapon: String) -> Array:
	match style_for(weapon):
		"melt", "nova":
			return [Color(0.32, 0.24, 0.22), 1.1]       # charred black
		"zap":
			return [Color(0.75, 0.95, 1.6), 1.2]        # glowing blue-white
		"chain", "launch":
			return [Color.WHITE, 1.5]
		"crush":
			return [Color(0.8, 0.8, 0.8), 0.45]         # flattened: bits barely bounce
		"rail":
			return [Color(0.85, 0.95, 1.2), 1.3]
	return [Color.WHITE, 1.0]


## Play the finish for a robot that `weapon` just finished off. Returns true if it played.
static func play(victim: Node2D, weapon: String, victim_size: float, victim_lift: float) -> bool:
	var s := style_for(weapon)
	if s == "" or victim.get_parent() == null:
		return false
	var tree := victim.get_tree()
	if tree.get_node_count_in_group("killfx") >= MAX_AT_ONCE:
		return false
	var fx = load("res://scripts/kill_fx.gd").new()
	fx.style = s
	var row: Dictionary = Weapons.MELEE.get(weapon, Weapons.GUNS.get(weapon, {}))
	fx.color = Color(row.get("color", "ffffff"))
	fx.size = victim_size
	fx.lift = victim_lift
	fx.dir = -victim.facing if "facing" in victim else 1.0
	fx.position = victim.position
	victim.get_parent().add_child.call_deferred(fx)
	return true


func _ready() -> void:
	add_to_group("killfx")
	z_index = 35
	var game = get_tree().get_first_node_in_group("game")
	var Puff = load("res://scripts/puff.gd")
	var parent := get_parent()
	match style:
		"melt":
			Audio.play("inferno", 0.8)
			Audio.play("sizzle", 0.7)
			Cfg.sparks(parent, position, lift, 1.0, Color("ffb347"), 6)
			Cfg.sparks(parent, position, lift, -1.0, Color("ff5a1a"), 6)
			Puff.burst(parent, position, 80.0 * size, Vector2(0.0, 1.0), Color(0.25, 0.22, 0.22, 0.6), 5, 18.0 * size, 1.2)
			_light(game, 220.0, Color(1.0, 0.5, 0.15, 0.9), 0.7)
		"nova":
			Audio.play("explosion", 0.8)
			Audio.play("inferno", 0.6)
			Audio.play("sparkle", 0.8)
			Cfg.sparks(parent, position, lift, 1.0, Color("ff5cf0"), 8)
			Cfg.sparks(parent, position, lift, -1.0, Color("ffd34a"), 8)
			_light(game, 320.0, Color(1.0, 0.45, 0.85, 1.0), 0.8)
			if game != null:
				game.shake(12.0)
		"zap":
			Audio.play("lightning", 1.0)
			Audio.play("baton_zap", 0.7)
			Cfg.sparks(parent, position, lift, 1.0, Color("b8f4ff"), 8)
			_light(game, 240.0, Color(0.6, 0.9, 1.0, 1.0), 0.4)
			if game != null:
				game.shake(6.0)
		"rail":
			Audio.play("boom_tail", 1.2)
			Cfg.sparks(parent, position, lift, dir, Color("cfe8ff"), 8)
			_light(game, 200.0, Color(0.6, 0.8, 1.0, 0.9), 0.3)
		"chain":
			_boom()
		"launch":
			Audio.play("hit_big", 0.8)
			Audio.play("sparkle", 1.3)
			Cfg.sparks(parent, position, lift, 1.0, Color("ffe066"), 8)
			_light(game, 200.0, Color(1.0, 0.9, 0.5, 0.9), 0.3)
		"crush":
			Audio.play("hammer_slam", 0.8)
			Audio.play("quake", 1.3)
			Puff.burst(parent, position, 6.0, Vector2(1.0, 0.1), Color(0.75, 0.7, 0.6, 0.6), 3, 16.0 * size, 0.8)
			Puff.burst(parent, position, 6.0, Vector2(-1.0, 0.1), Color(0.75, 0.7, 0.6, 0.6), 3, 16.0 * size, 0.8)
			_light(game, 180.0, Color(1.0, 0.85, 0.4, 0.8), 0.3)
			if game != null:
				game.shake(10.0)
		_:
			Audio.play("sparkle", 0.9)
			Cfg.sparks(parent, position, lift, 1.0, color.lightened(0.3), 6)
			Cfg.sparks(parent, position, lift, -1.0, color, 6)
			_light(game, 200.0, Color(color.r, color.g, color.b, 0.9), 0.4)


func _light(game, radius: float, col: Color, life: float) -> void:
	if game != null and game.has_method("light"):
		game.light(position, lift, radius * size, col, life)


## Rocket finish: one more small fireball every 0.12 s, stepping along the street.
func _boom() -> void:
	booms_done += 1
	var e = load("res://scripts/explosion.gd").new()
	e.radius = 70.0 * size
	e.position = position + Vector2(dir * (booms_done - 1) * 40.0 + randf_range(-15.0, 15.0), randf_range(-8.0, 8.0))
	get_parent().add_child(e)
	Audio.play("explosion", 1.0 + booms_done * 0.15)
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		game.shake(5.0)
		_light(game, 160.0, Color(1.0, 0.6, 0.25, 0.9), 0.3)


func _process(delta: float) -> void:
	age += delta
	var t: float = TIME[style]
	if age >= t:
		queue_free()
		return
	if style == "chain" and booms_done < 3 and age >= booms_done * 0.12:
		_boom()
	if style == "zap" and (bolts.is_empty() or Engine.get_process_frames() % 3 == 0):
		_make_bolts()
	queue_redraw()


func _make_bolts() -> void:
	bolts.clear()
	for k in 3:
		var pts := PackedVector2Array()
		var x := randf_range(-30.0, 30.0) * size
		var top := -lift - 420.0
		var bottom := -lift * 0.5
		for i in 9:
			var f := i / 8.0
			pts.append(Vector2(x + randf_range(-22.0, 22.0) * (1.0 - f * 0.6) + (k - 1) * 18.0 * (1.0 - f), lerpf(top, bottom, f)))
		bolts.append(pts)


func _draw() -> void:
	var t := age / float(TIME[style])
	var a := 1.0 - t
	var s := size
	match style:
		"melt":
			# a scorch mark, then a column of flame that rises and thins out
			draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 54.0 * s, 13.0 * s), Color(0.08, 0.05, 0.04, 0.55 * a))
			var ms := Time.get_ticks_msec() * 0.001
			for k in 7:
				var x := (k - 3) * 12.0 * s
				var h := (90.0 + 60.0 * sin(ms * 14.0 + k * 1.7)) * s * (1.0 - t * 0.6) * (1.0 - absf(k - 3) * 0.18)
				var w := 12.0 * s
				var base := Vector2(x, 0.0)
				var col := Color(1.0, 0.3 + 0.08 * k, 0.08, 0.85 * a) if k % 2 == 0 else Color(1.0, 0.75, 0.2, 0.9 * a)
				draw_colored_polygon(PackedVector2Array([base + Vector2(-w, 0.0), base + Vector2(sin(ms * 9.0 + k) * 6.0, -h),
					base + Vector2(w, 0.0)]), col)
			draw_colored_polygon(Cfg.ellipse_points(Vector2(0.0, -30.0 * s), 26.0 * s * a, 20.0 * s * a), Color(1.0, 0.95, 0.6, 0.6 * a))
		"nova":
			var r := (40.0 + 260.0 * pow(t, 0.6)) * s
			for k in 3:
				var rr := r * (1.0 - k * 0.12)
				var col: Color = [Color("ff5cf0"), Color("ff8a1a"), Color("ffe066")][k]
				draw_arc(Vector2(0.0, -10.0), rr, 0.0, TAU, 40, Color(col.r, col.g, col.b, a), (10.0 - k * 3.0) * s)
			# flame tongues shooting outwards round the ring (flattened: it runs along the street)
			for k in 12:
				var ang := k * TAU / 12.0
				var p := Vector2(cos(ang) * r, sin(ang) * r * 0.45 - 10.0)
				var out := Vector2(cos(ang), sin(ang) * 0.45) * 34.0 * s * a
				draw_colored_polygon(PackedVector2Array([p + Vector2(-out.y, out.x) * 0.3, p + out + Vector2(0.0, -14.0 * s),
					p - Vector2(-out.y, out.x) * 0.3]), Color(1.0, 0.55, 0.2, 0.9 * a))
			draw_circle(Vector2(0.0, -lift), 60.0 * s * (1.0 - t), Color(1.0, 0.85, 1.0, 0.7 * a))
			for k in 8:   # sparkles flung out
				var ang := k * TAU / 8.0 + 0.3
				var p := Vector2(cos(ang) * r * 0.8, -lift + sin(ang) * r * 0.5)
				var z := 7.0 * a + 2.0
				draw_line(p - Vector2(z, 0.0), p + Vector2(z, 0.0), Color(1.0, 0.9, 1.0, a), 3.0)
				draw_line(p - Vector2(0.0, z), p + Vector2(0.0, z), Color(1.0, 0.9, 1.0, a), 3.0)
		"zap":
			for pts in bolts:
				draw_polyline(pts, Color(0.55, 0.85, 1.0, 0.7 * a), 9.0)
				draw_polyline(pts, Color(1.0, 1.0, 1.0, a), 3.0)
			draw_circle(Vector2(0.0, -lift * 0.5), 46.0 * s * (0.6 + 0.4 * a), Color(0.7, 0.95, 1.0, 0.45 * a))
			for k in 5:   # little arcs crackling round the spot
				var ang := randf() * TAU
				var p0 := Vector2(cos(ang) * 30.0, -lift * 0.5 + sin(ang) * 30.0) * Vector2(s, 1.0)
				var p1 := p0 + Vector2(randf_range(-26.0, 26.0), randf_range(-26.0, 26.0))
				draw_line(p0, p1, Color(0.85, 0.97, 1.0, a), 2.0)
		"rail":
			var r := (30.0 + 160.0 * t) * s
			draw_arc(Vector2(0.0, -lift), r, 0.0, TAU, 32, Color(0.75, 0.9, 1.0, a), 6.0 * a + 1.0)
			draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, r * 1.3, r * 0.3), Color(0.6, 0.8, 1.0, 0.2 * a))
			var y := -lift
			draw_line(Vector2(-dir * 40.0, y), Vector2(dir * (120.0 + 500.0 * t), y), Color(0.6, 0.85, 1.0, 0.6 * a), 14.0 * a + 2.0)
			draw_line(Vector2(-dir * 40.0, y), Vector2(dir * (120.0 + 500.0 * t), y), Color(1.0, 1.0, 1.0, a), 4.0)
		"launch":
			# a big comic star burst where it went
			var r := (50.0 + 60.0 * t) * s
			var pts := PackedVector2Array()
			for k in 16:
				var rr := r if k % 2 == 0 else r * 0.45
				var ang := k * TAU / 16.0 + t
				pts.append(Vector2(cos(ang) * rr, -lift + sin(ang) * rr))
			draw_colored_polygon(pts, Color(1.0, 0.9, 0.3, 0.85 * a))
			draw_circle(Vector2(0.0, -lift), r * 0.35, Color(1.0, 1.0, 0.9, a))
		"crush":
			var r := (40.0 + 140.0 * pow(t, 0.5)) * s
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(0.95, 0.85, 0.6, 0.8 * a), 6.0)
			draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 50.0 * s, 12.0 * s), Color(0.1, 0.08, 0.06, 0.6 * a))
			for k in 8:   # cracks spreading out across the street
				var ang := k * TAU / 8.0 + 0.2
				var d := Vector2(cos(ang), sin(ang) * 0.3)
				var p0 := d * 30.0 * s
				var p1 := d * (40.0 + 90.0 * minf(t * 3.0, 1.0)) * s + Vector2(0.0, sin(k * 2.3) * 6.0)
				draw_line(p0, p1, Color(0.12, 0.1, 0.08, a), 4.0)
				draw_line(p0 + Vector2(0.0, -2.0), p1 + Vector2(0.0, -2.0), Color(1.0, 0.8, 0.4, 0.6 * a), 1.5)
		_:
			var r := (30.0 + 120.0 * t) * s
			draw_arc(Vector2(0.0, -lift), r, 0.0, TAU, 32, Color(color.r, color.g, color.b, a), 8.0 * a + 1.0)
			draw_circle(Vector2(0.0, -lift), 40.0 * s * a, Color(color.r, color.g, color.b, 0.5 * a))
