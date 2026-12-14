extends "res://scripts/boss.gd"
## A KAIJU: a giant Riftborn boss (the Rift War), drawn in code, much bigger than the
## robot bosses. It uses boss.gd's brain (attack list, wind-ups, the HUD bar, summons,
## dying) with its own attacks, armour and phases.
##
## GLACIMAW, the first kaiju (Frostbite Harbour), is based on the designer's kaiju
## drawings: a dark body, a row of glowing ice-blue spines down its back, big toothed
## jaws, a clawed arm reaching forward and a long tail that curls up at the tip.
##
## ARMOUR: its hide shrugs off most damage (ARMOUR). Its WEAK SPOT is the glowing core
## in its chest: it only opens after an attack, as it vents heat, and it is open for
## a moment after its breath and its stomp (exposed_timer). Hits then do WEAK_MULT.
## PHASES: below 2/3 health it roars and starts calling in Riftborn (summon); below
## 1/3 it is angry (boss.gd): faster, and its breath sweeps wider.
##
## Attacks (all telegraphed):
##   breath - lines up with your lane, its spines and mouth light up, then a beam of
##            ice shoots along the lane (step out of the lane!)
##   claw   - walks up and swipes its claws across your lane
##   stomp  - rears up and crashes down: a quake hits everyone on the ground (jump!),
##            and icicles fall onto blue rings
##   tail   - swings its tail round: hits everyone near it on the ground, in any lane
##            (jump over it!)
##   summon - calls in Riftborn (the stage's "summon" kind)
##   erupt  - (SCORCHBACK) its back glows and bursts: lava bombs rain down all over the
##            arena onto orange rings (and onto every mech); worn out afterwards
##
## STORMWING, the third kaiju (Stormreach Skyport): the same body with storm wings, lightning
## breath and lightning strikes; it flies up before its eruption (LOOKS "wings").
## TIDEFANG, the fourth kaiju (the Abyssal Trench): a deep-sea hunter with a glowing lure,
## sonic breath and rocks crashing down from the trench walls (LOOKS "lure").
## THE RIFT MOTHER, the final boss (the Hollow Deep): the biggest, with a crown of rift
## crystals, extra eyes and wings; everything the other kaiju threw falls (LOOKS "crown").
## SCORCHBACK, the second kaiju (Ember Isles): the same body as Glacimaw (the designer's
## drawing), bigger, with molten spines that drip lava, fire breath, lava bombs (LOOKS).

const ARMOUR := 0.35            # share of damage that gets through the hide
const WEAK_MULT := 1.5          # damage on the weak spot
const EXPOSED_AFTER := 2.2      # seconds it stays open after breath / stomp
const BREATH_TIME := 1.3
const BREATH_REACH := 780.0
const BREATH_TICK := 0.35
const SCALE := 1.15             # the drawing (story.gd's kaiju picture) blown up to stage size
## How tall each kaiju stands, in game units: main.gd pulls the camera back far enough to fit the head (5% bigger each time, in story order).
const VIEW_HEIGHT := {"glacimaw": 490.0, "scorchback": 515.0, "stormwing": 540.0, "tidefang": 565.0, "riftmother": 595.0, "pyraxis": 595.0}
const ICE := Color("8ff0ff")
const HIDE := Color("17141f")
const INK := Color("05040a")

## How each kaiju looks and what its attacks are made of (boss id -> look).
## glow: spines, eyes, veins, weak spot and breath; angry: the glow in phase 3;
## beam: the hot middle of the breath; fall: what its stomp brings down (shell.gd kind);
## lava: lava drips off its back. Same body (the designer's drawing), different beast.
const LOOKS := {
	"glacimaw": {"glow": ICE, "angry": Color("c8a0ff"), "beam": Color(0.9, 1.0, 1.0), "hide": HIDE,
		"arm": Color("221e2c"), "plate": Color("2a2636"), "sound": "frost", "fall": "ice", "scale": SCALE, "lava": false,
		# painted by PixelLab: the sheet (art/kaiju_glacimaw.png) replaces the body drawn in code. mouth / vent are
		# sheet pixels from the feet (forward is +x, up is -y), see _draw_sheet.
		"sheet": "kaiju_glacimaw", "mouth": Vector2(73, -127), "vent": Vector2(16, -106)},
	# SCORCHBACK (Ember Isles): bigger and craggier, a back of molten spines, fire breath
	# and lava bombs. Angry, its fire burns white-hot yellow.
	"scorchback": {"glow": Color("ff8a2a"), "angry": Color("fff07a"), "beam": Color(1.0, 0.95, 0.6), "hide": Color("241614"),
		"arm": Color("301e18"), "plate": Color("3e2a22"), "sound": "inferno", "fall": "magma", "scale": 1.28, "lava": true,
		"sheet": "kaiju_scorchback", "mouth": Vector2(77, -136), "vent": Vector2(9, -93)},
	# STORMWING (Stormreach Skyport): huge storm wings on its back and crackling yellow
	# spines. Lightning breath; its stomp and its eruption call down lightning strikes, and
	# for the eruption it flaps up into the air first ("wings"). Angry, it crackles pink.
	"stormwing": {"glow": Color("ffe94a"), "angry": Color("ff7af0"), "beam": Color(1.0, 1.0, 0.85), "hide": Color("1a1e2c"),
		"arm": Color("242a3a"), "plate": Color("2e3446"), "sound": "lightning", "fall": "zap", "scale": 1.2, "lava": false,
		"wings": true,
		"sheet": "kaiju_stormwing", "mouth": Vector2(83, -109), "vent": Vector2(41, -86)},
	# TIDEFANG (the Abyssal Trench): a deep-sea hunter with a glowing lure dangling over its
	# jaws ("lure") and sea-green glowing spines. Sonic breath; its stomp and eruption bring
	# rocks crashing down from the trench walls. Angry, it glows red.
	"tidefang": {"glow": Color("5affd0"), "angry": Color("ff4a6a"), "beam": Color(0.85, 1.0, 0.95), "hide": Color("0e1c26"),
		"arm": Color("16262f"), "plate": Color("1e3038"), "sound": "sonic", "fall": "rock", "scale": 1.3, "lava": false,
		"lure": true,
		"sheet": "kaiju_tidefang", "mouth": Vector2(88, -138), "vent": Vector2(8, -82)},
	# THE RIFT MOTHER (the Hollow Deep, the final boss): the queen of the Riftborn. The biggest
	# of them all, with a crown of rift crystals ("crown"), three more eyes ("eyes"), wings
	# and purple rift breath; what falls is everything the other kaiju threw ("fall" is a list).
	# Angry, she burns white-gold.
	"riftmother": {"glow": Color("c86aff"), "angry": Color("ffe08a"), "beam": Color(1.0, 0.9, 1.0), "hide": Color("1c1024"),
		"arm": Color("28182e"), "plate": Color("34203c"), "sound": "plasma", "fall": ["ice", "magma", "zap", "rock"],
		"scale": 1.42, "lava": false, "wings": true, "crown": true, "eyes": true,
		"sheet": "kaiju_riftmother", "mouth": Vector2(84, -140), "vent": Vector2(21, -72)},
	# PYRAXIS (the Evolution Quest's last guardian): a molten kaiju crowned with rift crystals,
	# dripping lava; fire breath, and lava and rocks rain down. Angry, it burns white.
	"pyraxis": {"glow": Color("ff5a1a"), "angry": Color("fff6c0"), "beam": Color(1.0, 0.95, 0.7), "hide": Color("1c0c0a"),
		"arm": Color("2a140e"), "plate": Color("381c14"), "sound": "inferno", "fall": ["magma", "rock"],
		"scale": 1.36, "lava": true, "crown": true,
		"sheet": "kaiju_pyraxis", "mouth": Vector2(62, -113), "vent": Vector2(12, -81)},
}

var look: Dictionary = LOOKS.glacimaw

var phase := 1
var exposed_timer := 0.0
var armour_carry := 0.0
var breath_tick := 0.0
var lunge := 0.0                # claw / tail swing (0 to 1)
var rear := 0.0                 # rearing up for a stomp (0 to 1)
var hover := 0.0                # a winged kaiju flying up before an eruption (drawing only)
var step_left := 60.0           # distance until its next heavy footfall

# The kaiju, from the story picture (picture units, feet on y 322, facing left).
const BODY := [Vector2(165, 96), Vector2(230, 70), Vector2(270, 54), Vector2(310, 60), Vector2(360, 88), Vector2(430, 120),
	Vector2(520, 150), Vector2(600, 190), Vector2(690, 206), Vector2(736, 196), Vector2(700, 224), Vector2(600, 232), Vector2(560, 242),
	Vector2(572, 272), Vector2(548, 300), Vector2(570, 318), Vector2(610, 322), Vector2(510, 322), Vector2(496, 296),
	Vector2(486, 258), Vector2(445, 236), Vector2(436, 262), Vector2(452, 300), Vector2(476, 322), Vector2(396, 322),
	Vector2(398, 296), Vector2(388, 242), Vector2(350, 190), Vector2(300, 152), Vector2(268, 144), Vector2(198, 132),
	Vector2(184, 122), Vector2(256, 118), Vector2(240, 104), Vector2(172, 101)]
const BACK := [Vector2(300, 62), Vector2(340, 80), Vector2(380, 100), Vector2(420, 117), Vector2(460, 131),
	Vector2(500, 145), Vector2(540, 162), Vector2(580, 182), Vector2(620, 198), Vector2(660, 208), Vector2(700, 206)]
const CURL := [Vector2(722, 206), Vector2(748, 186), Vector2(756, 152), Vector2(744, 122), Vector2(720, 112),
	Vector2(704, 124), Vector2(712, 142)]
const FEET := Vector2(500, 322)  # the point of the picture that stands on the ground
const MOUTH := Vector2(176, 112)
const CORE := Vector2(425, 190)   # the weak spot, in its belly


func _ready() -> void:
	super()
	look = LOOKS.get(boss_id, LOOKS.glacimaw)
	stats = {"size": 3.2}   # shots and punches: it is very wide
	# it gets angry (phase 3) at a third of its health (a half on hard mode)
	angry_at = 0.5 if angry_at > 0.5 else 0.34


## Picture point -> stage units (facing left; _draw flips it to face right).
func _p(v: Vector2) -> Vector2:
	return (v - FEET) * look.scale


func _exposed() -> bool:
	return exposed_timer > 0.0


func _physics_process(delta: float) -> void:
	exposed_timer = maxf(exposed_timer - delta, 0.0)
	lunge = move_toward(lunge, 0.0, delta * 2.5)
	if not (state == State.WINDUP and attack == "stomp"):
		rear = move_toward(rear, 0.0, delta * 5.0)
	var fly: bool = look.get("wings", false) and attack == "erupt" and state == State.WINDUP
	hover = move_toward(hover, 150.0 if fly else 0.0, delta * (180.0 if fly else 600.0))
	super(delta)


# ---------------------------------------------------------------- attacks

func _move_for_attack(delta: float, target) -> void:
	if target == null:
		return
	if attack == "punch":
		attack = "claw"   # (boss.gd swaps an early summon for a punch: a kaiju claws)
	var dx: float = target.position.x - position.x
	match attack:
		"breath":
			if absf(dx) > 4.0:
				facing = signf(dx)
			var goal := Vector2(clampf(target.position.x - facing * 420.0, arena_min + 80.0, arena_max - 80.0), target.position.y)
			_walk_to(goal, delta)
			if Cfg.same_lane(target.position.y, position.y) or state_time > 1.6:
				Audio.play("boss_charge", 0.6)
				_set_state(State.WINDUP)
		"claw":
			if absf(dx) > 4.0:
				facing = signf(dx)
			var goal := Vector2(clampf(target.position.x - facing * 230.0, arena_min + 80.0, arena_max - 80.0), target.position.y)
			_walk_to(goal, delta)
			if (absf(dx) < 330.0 and Cfg.same_lane(target.position.y, position.y)) or state_time > 3.0:
				_set_state(State.WINDUP)
		"stomp":
			if absf(dx) > 4.0:
				facing = signf(dx)
			_walk_to(Vector2(target.position.x - facing * 160.0, target.position.y), delta)
			if absf(dx) < 280.0 or state_time > 1.6:
				_set_state(State.WINDUP)
		"tail":
			_set_state(State.WINDUP)
			Audio.play("boss_charge", 0.8)
		"erupt":
			_set_state(State.WINDUP)
			Audio.play("warning", 0.8)
		_:
			super(delta, target)


func _windup(delta: float, target) -> void:
	var wait: float = {"breath": 1.0, "claw": 0.6, "stomp": 0.9, "tail": 0.75, "erupt": 1.2}.get(attack, -1.0)
	if wait < 0.0:
		super(delta, target)
		return
	if angry:
		wait *= 0.8
	if attack == "stomp":
		rear = clampf(state_time / wait, 0.0, 1.0)
	if state_time >= wait:
		breath_tick = 0.0
		_set_state(State.ACT)
		match attack:
			"breath":
				Audio.play(look.sound, 0.6)
				Audio.play("lightning", 0.5, -6.0)
			"claw":
				Audio.play("boss_swing", 0.7)
				lunge = 1.0
			"stomp":
				rear = 0.0
				_quake()
				_icefall(2)
			"tail":
				Audio.play("swing_big", 0.5)
				lunge = 1.0
			"erupt":
				Audio.play("explosion", 0.6)
				var game = _game()
				if game != null:
					game.shake(12.0)
				_icefall(6 if angry else 4)


func _act(delta: float, target) -> void:
	match attack:
		"breath":
			breath_tick -= delta
			if breath_tick <= 0.0:
				breath_tick = BREATH_TICK
				var tol := Cfg.LANE_TOLERANCE * (2.2 if angry else 1.3)
				for p in get_tree().get_nodes_in_group("players"):
					var dx: float = (p.position.x - position.x) * facing
					if absf(p.position.y - position.y) <= tol and dx > 40.0 and dx < BREATH_REACH and p.height < 160.0:
						p.take_hit(maxi(1, _dmg() - 6), facing)
				var game = _game()
				if game != null:
					game.shake(3.0)
			if state_time >= BREATH_TIME:
				_tired()
		"claw":
			if state_time >= 0.08 and state_time - delta < 0.08:
				for p in get_tree().get_nodes_in_group("players"):
					var dx: float = (p.position.x - position.x) * facing
					if absf(p.position.y - position.y) <= Cfg.LANE_TOLERANCE * 1.6 and dx > -30.0 and dx < 360.0 and p.height < 180.0:
						p.take_hit(_dmg(), facing)
				var game = _game()
				if game != null:
					game.shake(9.0)
			if state_time >= 0.45:
				exposed_timer = EXPOSED_AFTER * 0.5   # vents heat after the swing
				_set_state(State.RECOVER)
		"stomp", "erupt":
			if state_time >= 0.4:
				_tired()
		"tail":
			if state_time >= 0.12 and state_time - delta < 0.12:
				for p in get_tree().get_nodes_in_group("players"):
					var dx: float = p.position.x - position.x
					if absf(dx) < 460.0 and absf(p.position.y - position.y) < 170.0 and p.height < 60.0:
						p.take_hit(_dmg() - 2, signf(dx + 0.01))
				var game = _game()
				if game != null:
					game.shake(10.0)
			if state_time >= 0.5:
				exposed_timer = EXPOSED_AFTER * 0.5
				_set_state(State.RECOVER)
		_:
			super(delta, target)


## Worn out after a big attack: the chest plates hang open (the weak spot).
func _tired() -> void:
	exposed_timer = EXPOSED_AFTER
	_set_state(State.RECOVER)
	state_time = -1.2   # a longer rest than usual: the time to hit the core


## Icicles (or lava bombs: look.fall) shaken loose by a stomp or an eruption fall onto
## every mech and onto `extra` random spots (twice as many when angry), on rings.
func _icefall(extra: int) -> void:
	var spots: Array = []
	for p in get_tree().get_nodes_in_group("players"):
		if p.can_be_targeted():
			spots.append(p.position + Vector2(randf_range(-40.0, 40.0), 0.0))
	for i in (extra * 2 if angry else extra):
		spots.append(Vector2(randf_range(arena_min, arena_max), randf_range(Cfg.LANE_TOP + 10.0, Cfg.LANE_BOTTOM - 10.0)))
	for s in spots:
		var ice = Shell.new()
		var fall = look.fall
		ice.kind = fall.pick_random() if fall is Array else fall
		ice.position = s
		ice.player_damage = maxi(1, _dmg() - 8)
		ice.enemy_damage = 0
		ice.radius = 60.0
		ice.fall_time = randf_range(1.0, 1.4)
		get_parent().add_child(ice)


# ---------------------------------------------------------------- getting hit

func in_reach(attacker_pos: Vector2, attacker_facing: float, reach: float) -> bool:
	var dx := (position.x - attacker_pos.x) * attacker_facing
	return absf(position.y - attacker_pos.y) <= Cfg.LANE_TOLERANCE * 2.0 and dx > -160.0 and dx < reach + 170.0


## Shots hit it anywhere up to its back.
func hit_top() -> float:
	return height + 300.0


func take_hit(damage: int, dir: float, knockdown: bool) -> void:
	_hurt(damage, dir)   # far too big to be pushed about
	_hit_sound()
	var game = _game()
	if game != null:
		game.impact(position + Vector2(-dir * 120.0, 0.0), 170.0, knockdown or hp <= 0)


## A kaiju is flesh, not metal: a deep squish when hit.
func _hit_sound() -> void:
	Audio.play("squish", 0.55, -2.0)


## Heavy, squishy footfalls that shake the street a little.
func _walk_to(goal: Vector2, delta: float) -> bool:
	var was := position
	var done := super(goal, delta)
	step_left -= position.distance_to(was)
	if step_left <= 0.0:
		step_left = 110.0
		Audio.play("kaiju_step", 0.8)
		var game = _game()
		if game != null:
			game.shake(2.5)
	return done


func _hurt(damage: int, dir: float) -> void:
	if state == State.DEAD:
		return
	if _exposed():
		damage = int(ceil(damage * WEAK_MULT))
		Cfg.sparks(get_parent(), position, 190.0, dir, look.glow, 3)
	else:
		armour_carry += damage * ARMOUR
		damage = int(armour_carry)
		armour_carry -= damage
		if damage <= 0:
			flash = 0.03
			return
	super(damage, dir)
	var share := float(hp) / float(max_hp)
	if phase == 1 and share < 0.67:
		phase = 2
		Audio.play("boss_angry", 0.7)
		var game = _game()
		if game != null:
			game.show_message(display_name + " ROARS!")
			game.shake(14.0)
	if phase == 2 and angry:
		phase = 3


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var t := Time.get_ticks_msec() * 0.001
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0, 0), 330.0, 34.0, 24), Color(0, 0, 0, 0.4))
	var tint := Color(5.0, 5.0, 5.0) if flash > 0.0 else Color.WHITE
	if chill_timer > 0.0 and flash <= 0.0:
		tint = Color(0.7, 0.9, 1.3)
	if burn_timer > 0.0 and flash <= 0.0:
		tint = Color(1.3, 0.7, 1.6) if burn_void else Color(1.5, 0.85, 0.55)
	if state == State.WINDUP and attack != "breath" and int(state_time * 12.0) % 2 == 1:
		tint = Color(1.6, 0.8, 0.8)
	var shake_x := randf_range(-5.0, 5.0) if state == State.DEAD else 0.0
	var bob := sin(walk_phase * 0.5) * 6.0 if moving else sin(t * 1.6) * 3.0
	var tip := -0.12 * rear   # rears its head up before a stomp
	if state == State.DEAD:
		tip = 0.25 * clampf(state_time, 0.0, 1.0)
	if look.has("sheet"):
		_draw_sheet(t, tint, shake_x, bob, tip)
		return
	# facing left in the picture: flip when facing right
	draw_set_transform(Vector2(shake_x, -height - hover + bob), tip * -facing, Vector2(-facing, 1.0))
	var glow := 0.6 + 0.4 * sin(t * 4.0)
	var spine: Color = look.glow
	if phase >= 3:
		spine = look.angry   # angry: its glow changes colour
	var charge := 0.0
	if attack == "breath" and state == State.WINDUP:
		charge = clampf(state_time / 1.0, 0.0, 1.0)
	elif attack == "breath" and state == State.ACT:
		charge = 1.0
	elif attack == "erupt" and state == State.WINDUP:
		charge = clampf(state_time / 1.2, 0.0, 1.0)   # its back builds up to bursting
	var bright := clampf(glow * (0.6 + 0.2 * phase) + charge, 0.0, 1.6)
	# spines (glowing ice) down the back
	for k in BACK.size():
		var p := _p(BACK[k])
		draw_circle(p + Vector2(0, -18), 26.0, Color(spine, 0.12 * bright))
	for k in BACK.size():
		var h: float = (46.0 - absf(k - 3.0) * 3.5) * look.scale
		var p := _p(BACK[k])
		draw_colored_polygon(PackedVector2Array([p + Vector2(-16, 6), p + Vector2(11, -h), p + Vector2(16, 6)]), spine.darkened(0.3) * tint)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-7, 4), p + Vector2(9, -h * 0.75), p + Vector2(9, 4)]),
			spine.lerp(Color.WHITE, clampf(0.3 * bright, 0.0, 0.8)))
	if look.lava:   # lava oozing off its back in glowing drips
		for k in range(1, BACK.size(), 2):
			var f := fmod(t * 0.8 + k * 0.37, 1.0)
			var p := _p(BACK[k]) + Vector2(4.0, 10.0 + f * 46.0)
			draw_circle(p, 6.0 - f * 3.0, Color(spine, 1.0 - f))
		for v in [[Vector2(300, 100), Vector2(330, 130), Vector2(320, 150)], [Vector2(560, 200), Vector2(600, 215), Vector2(640, 214)]]:
			var crack := PackedVector2Array()
			for q in v:
				crack.append(_p(q))
			draw_polyline(crack, Color(look.angry if phase >= 3 else Color("ffd23a"), 0.7 * bright), 3.0)
	if look.get("wings", false):
		_draw_wing(t, look.hide.darkened(0.3) * tint, spine, bright, 0.0)
	# tail curl: swings up for the tail attack
	var curl := PackedVector2Array()
	var swing := (lunge if attack == "tail" else 0.0) + (0.25 if attack == "tail" and state == State.WINDUP else 0.0)
	for i in CURL.size():
		var p := _p(CURL[i])
		var root := _p(CURL[0])
		curl.append(root + (p - root).rotated(-swing * 0.9) + Vector2(0, sin(t * 2.0 + i) * 3.0))
	draw_polyline(curl, INK, 22.0)
	draw_polyline(curl, look.hide * tint, 15.0)
	# the body
	var body := PackedVector2Array()
	for v in BODY:
		body.append(_p(v))
	draw_colored_polygon(body, look.hide * tint)
	var edge := body.duplicate()
	edge.append(body[0])
	draw_polyline(edge, INK, 4.0)
	# the mouth: opens wide for the breath
	var open := 10.0 * charge
	var m := [_p(Vector2(172, 101)), _p(Vector2(240, 104)), _p(Vector2(256, 118)), _p(Vector2(184, 122))]
	m[0] += Vector2(0, -open)
	m[3] += Vector2(0, open)
	draw_colored_polygon(PackedVector2Array(m), Color("5a0a18") if charge <= 0.0 else Color(look.glow, 0.4 + 0.6 * charge))
	for k in 6:   # teeth
		var x := 182.0 + k * 12.0
		var a := _p(Vector2(x, 102)) + Vector2(0, -open)
		draw_colored_polygon(PackedVector2Array([a, a + Vector2(9, 0), a + Vector2(4.5, 13)]), Color("e8e8f0"))
		var b := _p(Vector2(x + 4, 121)) + Vector2(0, open)
		draw_colored_polygon(PackedVector2Array([b, b + Vector2(9, 0), b + Vector2(4.5, -12)]), Color("e8e8f0"))
	if look.get("lure", false):   # a glowing lure on a stalk, dangling over the jaws
		var root := _p(Vector2(262, 62))
		var bulb := _p(Vector2(150, 40)) + Vector2(sin(t * 1.7) * 10.0, cos(t * 2.3) * 6.0)
		var stalk := PackedVector2Array([root, root.lerp(bulb, 0.5) + Vector2(0, -50.0), bulb])
		draw_polyline(stalk, INK, 7.0)
		draw_polyline(stalk, look.hide.lightened(0.15) * tint, 4.0)
		var pulse := 0.7 + 0.3 * sin(t * 5.0)
		draw_circle(bulb, 26.0 * pulse, Color(spine, 0.18))
		draw_circle(bulb, 11.0, Color(spine, 0.9))
		draw_circle(bulb + Vector2(-3, -3), 4.0, Color.WHITE)
	if look.get("crown", false):   # a crown of rift crystals on her head
		for k in 5:
			var base := _p(Vector2(236 + k * 14, 66 - absf(k - 2.0) * -2.0))
			var h: float = (60.0 - absf(k - 2.0) * 14.0) * look.scale
			var lean := Vector2(14.0 - k * 7.0, 0.0)
			draw_circle(base + Vector2(0, -h * 0.5), 18.0, Color(spine, 0.15 * bright))
			draw_colored_polygon(PackedVector2Array([base + Vector2(-9, 4), base + lean + Vector2(0, -h), base + Vector2(9, 4)]), spine.darkened(0.25))
			draw_colored_polygon(PackedVector2Array([base + Vector2(-2, 2), base + lean + Vector2(0, -h), base + Vector2(7, 2)]),
				spine.lerp(Color.WHITE, clampf(0.4 * bright, 0.0, 0.8)))
	if look.get("eyes", false):   # three more eyes down the side of her head
		for e in [Vector2(232, 82), Vector2(216, 90), Vector2(244, 92)]:
			draw_circle(_p(e), 9.0, Color(spine, 0.2 * bright))
			draw_circle(_p(e), 4.0, Color(spine, clampf(bright, 0.3, 1.0)))
	var eye := _p(Vector2(252, 76))
	draw_circle(eye, 14.0, Color(spine, 0.25 * bright))
	draw_circle(eye, 6.0, Color(spine, clampf(bright, 0.3, 1.0)))
	for v in [[Vector2(330, 120), Vector2(390, 160), Vector2(430, 220)], [Vector2(480, 170), Vector2(530, 210), Vector2(520, 260)],
			[Vector2(600, 210), Vector2(660, 205), Vector2(705, 160)]]:   # glowing veins
		var line := PackedVector2Array()
		for q in v:
			line.append(_p(q))
		draw_polyline(line, Color(spine, 0.5 * bright), 3.0)
	# the weak spot: armour plates over a glowing core, open when it is exposed
	var core := _p(CORE)
	var open_core := _exposed()
	if open_core:
		draw_circle(core, 34.0, Color(look.glow, 0.25 + 0.15 * glow))
		draw_circle(core, 20.0, Color(look.glow, 0.9))
		draw_circle(core, 9.0, Color.WHITE)
	for k in 3:
		var a := -0.9 + k * 0.9
		var off := Vector2(cos(a), sin(a)) * (30.0 if open_core else 8.0)
		var plate := Cfg.ellipse_points(core + off, 20.0, 14.0, 10)
		draw_colored_polygon(plate, look.plate * tint)
		var pe := plate.duplicate()
		pe.append(plate[0])
		draw_polyline(pe, INK, 2.0)
	if look.get("wings", false):
		_draw_wing(t, look.hide.lightened(0.08) * tint, spine, bright, 0.6)
	# the clawed arm, reaching forward (further for a swipe)
	var reach := lunge if attack == "claw" else 0.0
	var hand := _p(Vector2(262, 212)) + Vector2(-90.0 * reach, -30.0 * reach)
	var arm := PackedVector2Array([_p(Vector2(340, 170)), _p(Vector2(300, 196)).lerp(hand, 0.3), hand])
	draw_polyline(arm, INK, 24.0)
	draw_polyline(arm, look.arm * tint, 17.0)
	for k in 3:
		var base := hand + Vector2(0, k * 7)
		draw_colored_polygon(PackedVector2Array([base + Vector2(4, -4), base + Vector2(-40, 9 + k * 10), base + Vector2(2, 9)]),
			Color("c8d0e0").lerp(spine, 0.4 * glow))
	# the ice breath: a beam from the mouth along its lane
	var mouth := _p(MOUTH)
	if attack == "breath" and state == State.WINDUP:
		draw_circle(mouth + Vector2(-10, 0), 10.0 + 22.0 * charge, Color(look.glow, 0.35 * charge))
	if attack == "breath" and state == State.ACT:
		var front := mouth + Vector2(-10, 0)
		var far := Vector2(-BREATH_REACH, -60.0 + height - bob)   # (at a mech's chest height, far along the lane)
		var wob := sin(t * 30.0) * 4.0
		var w0 := 18.0 + wob
		var w1 := 46.0 * (2.0 if angry else 1.0) + wob
		var cone := PackedVector2Array([front + Vector2(0, -w0), far + Vector2(0, -w1), far + Vector2(0, w1 * 0.6), front + Vector2(0, w0)])
		draw_colored_polygon(cone, Color(look.glow, 0.35))
		var core_beam := PackedVector2Array([front + Vector2(0, -w0 * 0.5), far + Vector2(0, -w1 * 0.4), far + Vector2(0, w1 * 0.2), front + Vector2(0, w0 * 0.5)])
		draw_colored_polygon(core_beam, Color(look.beam, 0.85))
		for k in 6:   # sparkling ice in the beam
			var f := fmod(t * 2.5 + k * 0.17, 1.0)
			draw_circle(front.lerp(far, f) + Vector2(0, sin(k * 3.1 + t * 9.0) * w1 * 0.5 * f), 4.0, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if open_core and state != State.DEAD and int(t * 3.0) % 2 == 0:
		var sx := -_p(CORE).x * facing   # (the core, flipped like the drawing)
		draw_string(ThemeDB.fallback_font, Vector2(sx - 70.0, -height + _p(CORE).y - 50.0), "WEAK SPOT!",
			HORIZONTAL_ALIGNMENT_CENTER, 140.0, 22, Color("fff26a"))


## A kaiju painted by PixelLab: one frame of its sheet, tilted in code for the attacks (the sheet has no
## real attack frames), then the breath and the "WEAK SPOT!" label on top. The sheet faces right.
func _draw_sheet(t: float, tint: Color, shake_x: float, bob: float, tip: float) -> void:
	var sheet: String = look.sheet
	var unit: float = Sprites.Defs.SHEETS[sheet].get("unit", 2.0)
	var anim := "idle"
	var frame := int(t * 2.0)
	var lean := 0.0     # forward is positive
	var shift := 0.0
	match state:
		State.WINDUP:
			if attack == "breath":
				anim = "fire"
				lean = -0.05 - 0.06 * clampf(state_time, 0.0, 1.0)
			else:
				anim = "windup"
				frame = 0
				lean = -0.12
				shift = -16.0
				if attack == "stomp":
					lean = -0.2 * rear
		State.ACT:
			match attack:
				"breath":
					anim = "fire"
					lean = 0.05
				"claw", "tail":
					anim = "strike"
					frame = 0 if lunge > 0.5 else 1
					lean = 0.2 * lunge
					shift = 26.0 * lunge
				_:
					anim = "slam"
					frame = 0 if state_time < 0.25 else 1
					lean = 0.12
		_:
			if moving:
				anim = "walk"
				frame = int(walk_phase / TAU * Sprites.Defs.frame_count(sheet, "walk"))
			elif _exposed():
				anim = "vent"
	var vent_at: Vector2 = look.vent * unit
	if state == State.DEAD or (flash > 0.0 and state != State.ACT):
		anim = "hurt"
		frame = 0
		lean = -0.1
		shift = -14.0
	draw_set_transform(Vector2(shake_x + shift * facing, -height - hover + bob), (tip + lean) * facing, Vector2(facing, 1.0))
	Sprites.draw(self, sheet, anim, frame, tint)
	var open_core := _exposed() and state != State.DEAD
	var glow := 0.6 + 0.4 * sin(t * 4.0)
	if open_core:   # heat pours out of the vent
		draw_circle(vent_at, 30.0, Color(look.glow, 0.12 + 0.1 * glow))
		draw_circle(vent_at, 14.0, Color(look.glow, 0.18 + 0.12 * glow))
	var mouth: Vector2 = look.mouth * unit
	var charge := 0.0
	if attack == "breath" and state == State.WINDUP:
		charge = clampf(state_time / 1.0, 0.0, 1.0)
		draw_circle(mouth, 10.0 + 22.0 * charge, Color(look.glow, 0.35 * charge))
	if attack == "breath" and state == State.ACT:
		var front := mouth
		var far := Vector2(BREATH_REACH, -60.0 + height - bob)   # (at a mech's chest height, far along the lane)
		var wob := sin(t * 30.0) * 4.0
		var w0 := 18.0 + wob
		var w1 := 46.0 * (2.0 if angry else 1.0) + wob
		var cone := PackedVector2Array([front + Vector2(0, -w0), far + Vector2(0, -w1), far + Vector2(0, w1 * 0.6), front + Vector2(0, w0)])
		draw_colored_polygon(cone, Color(look.glow, 0.35))
		var core_beam := PackedVector2Array([front + Vector2(0, -w0 * 0.5), far + Vector2(0, -w1 * 0.4), far + Vector2(0, w1 * 0.2), front + Vector2(0, w0 * 0.5)])
		draw_colored_polygon(core_beam, Color(look.beam, 0.85))
		for k in 6:   # sparkling ice in the beam
			var f := fmod(t * 2.5 + k * 0.17, 1.0)
			draw_circle(front.lerp(far, f) + Vector2(0, sin(k * 3.1 + t * 9.0) * w1 * 0.5 * f), 4.0, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if open_core and int(t * 3.0) % 2 == 0:
		draw_string(ThemeDB.fallback_font, Vector2(vent_at.x * facing - 70.0, -height + vent_at.y - 60.0), "WEAK SPOT!",
			HORIZONTAL_ALIGNMENT_CENTER, 140.0, 22, Color("fff26a"))


## A big storm wing on its back (picture units, flapping): bony fingers with skin
## between them and glowing edges. `lag` puts the near wing a little behind the far one.
func _draw_wing(t: float, skin: Color, edge: Color, bright: float, lag: float) -> void:
	var beat := 4.0 if hover > 0.0 else 1.6
	var flap := sin(t * beat + lag) * (0.45 if hover > 0.0 else 0.2)
	var root := _p(Vector2(420, 120))
	var tips: Array = []
	for k in 4:
		var a := -1.35 + k * 0.42 + flap * (1.0 - k * 0.15)
		tips.append(root + Vector2(cos(a), sin(a)) * (230.0 - k * 22.0) * look.scale)
	var skin_pts := PackedVector2Array([root])
	for k in tips.size():
		skin_pts.append(tips[k])
		if k < tips.size() - 1:
			skin_pts.append(root.lerp((tips[k] + tips[k + 1]) * 0.5, 0.68))
	skin_pts.append(root + Vector2(70.0, 40.0) * look.scale)
	draw_colored_polygon(skin_pts, skin)
	for k in tips.size():
		draw_line(root, tips[k], INK, 6.0)
		draw_line(root, tips[k], Color(edge, 0.35 * bright), 2.0)
	var e := skin_pts.duplicate()
	e.append(skin_pts[0])
	draw_polyline(e, Color(edge, 0.25 + 0.25 * bright), 2.0)
