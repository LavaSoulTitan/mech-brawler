extends Node2D
## A shot fired by a mech. Re-used from a pool in main.gd. The guns themselves
## are in weapons.gd; this is how each kind of shot flies and what it does.
## Like everything else, a shot only hits things in the lane it is in right now
## (sonic waves are wide and reach the next lanes too).
##
## speed / accel: how fast it flies (accel < 0 slows it down, like fire).
## damage per hit. life: seconds before it fizzles.
## pierce: goes through robots (each one is hit once). boom: explodes.
## lob: thrown in an arc (grenades). home: steers towards robots' lanes.

const Cfg = preload("res://scripts/config.gd")
const FlameArt = preload("res://scripts/flame_art.gd")
const ShotArt = preload("res://scripts/shot_art.gd")
const MAX_LIFT := 1100.0   # a shot aimed up is gone once it is this high
const LEVEL_SHOT_TOP := 200.0   # props catch a level shot (fired from the shoulder) up to this high

## AIM ASSIST (the player is a child, so it is generous). When a mech fires, the shot picks
## the robot nearest to where it is aimed (within ASSIST_CONE degrees, seen from the side:
## along the street and up) and bends towards it as it flies: up or down to the robot's
## height, and a little across to its lane (only within ASSIST_LANE lanes, so the lane rule
## still matters). Stronger on a touch screen, where aiming is hardest.
const ASSIST_CONE := 30.0          # degrees either side of the aim (x1.35 on touch)
const ASSIST_RANGE := 760.0        # how far ahead it looks for a target
const ASSIST_LANE := 1.5           # x LANE_TOLERANCE: how far across it looks (x1.3 on touch)
const ASSIST_TURN := 7.0           # how fast (radians a second) it turns up or down to the target
const ASSIST_SLIDE := 240.0        # how fast (units a second) it slides across to the target's lane

const KINDS := {
	# energy
	"bolt": {"speed": 900.0, "damage": 1, "life": 0.75, "edge": true},
	"spread": {"speed": 780.0, "damage": 1, "life": 1.155, "fade": true},
	"plasma": {"speed": 620.0, "damage": 3, "life": 0.9, "pierce": true, "edge": true},
	"zap": {"speed": 1300.0, "damage": 2, "life": 0.5, "pierce": true, "edge": true},
	"laser": {"speed": 2600.0, "damage": 2, "life": 0.3, "pierce": true, "edge": true},
	"sonic": {"speed": 650.0, "damage": 2, "life": 1.23, "pierce": true, "wide": true, "fade": true},
	# projectiles
	"bullet": {"speed": 1200.0, "damage": 1, "life": 0.5, "edge": true},
	"shell": {"speed": 1000.0, "damage": 1, "life": 0.52, "fade": true, "close": [[150.0, 3], [300.0, 2]]},
	"rocket": {"speed": 260.0, "accel": 1500.0, "damage": 0, "life": 1.3, "boom": true, "edge": true},
	"grenade": {"speed": 520.0, "damage": 0, "life": 2.0, "boom": true, "lob": true},
	"saw": {"speed": 600.0, "damage": 2, "life": 1.2, "pierce": true, "edge": true},
	"rail": {"speed": 2200.0, "damage": 5, "life": 0.5, "pierce": true, "edge": true},
	"homing": {"speed": 420.0, "accel": 700.0, "damage": 2, "life": 1.4, "home": true, "edge": true},
	# particles
	"flame": {"speed": 700.0, "accel": -680.0, "damage": 1, "life": 0.6, "pierce": true, "close": [[130.0, 2]]},
	"frost": {"speed": 680.0, "accel": -640.0, "damage": 1, "life": 0.62, "pierce": true, "chill": true, "close": [[130.0, 2]]},
	"acid": {"speed": 640.0, "accel": -300.0, "damage": 1, "life": 0.9, "fade": true},
	"inferno": {"speed": 850.0, "accel": -700.0, "damage": 2, "life": 0.65, "pierce": true, "close": [[160.0, 3]]},
	# the Inferno Beam: fast lava pulses that join up into one solid beam and set robots on fire
	"lava": {"speed": 2300.0, "damage": 2, "life": 0.435, "pierce": true, "burn": 2.5, "beam": 300.0},
	# the Inferno Rack (Mythical): fast flaming missiles that hit very hard and set robots on fire
	"firemissile": {"speed": 650.0, "accel": 2600.0, "damage": 5, "life": 0.8, "burn": 3.0, "edge": true},
	# melee: the slash wave thrown by the Arc Saber's last hit
	"slash": {"speed": 1050.0, "accel": -1700.0, "damage": 3, "life": 0.34, "pierce": true},
	# the Inferno Blade's finisher: a crescent of flame that sets robots on fire
	"fireslash": {"speed": 950.0, "accel": -1400.0, "damage": 4, "life": 0.4, "pierce": true, "burn": 3.0},
	# Dreadferno: its fire breath (like the Inferno Beam, a little shorter), and its special,
	# the DREAD BEAM: a huge beam of fire that reaches across the screen and the lanes next to it
	"dreadfire": {"speed": 2000.0, "damage": 2, "life": 0.35, "pierce": true, "burn": 3.0, "beam": 280.0},
	"dreadbeam": {"speed": 3000.0, "damage": 3, "life": 0.4, "pierce": true, "burn": 4.0, "beam": 600.0, "wide": true, "screen": true},
	# the PixelLab Dreadferno's DREAD BEAM (the RIFT LANCE look, user pick 2026-12-13): same reach and damage, its own picture
	"riftlance": {"speed": 3000.0, "damage": 3, "life": 0.4, "pierce": true, "burn": 4.0, "beam": 600.0, "wide": true, "screen": true},
	# Dreadblaze (Dreadferno evolved): a longer, hotter breath and a bigger beam
	"blazefire": {"speed": 2200.0, "damage": 3, "life": 0.3, "pierce": true, "burn": 4.5, "beam": 340.0, "ground": true},
	"blazebeam": {"speed": 3200.0, "damage": 4, "life": 0.45, "pierce": true, "burn": 5.0, "beam": 700.0, "wide": true, "ground": true, "screen": true},
	# the Void Warper (Mythical): crackling streams of Riftborn dark energy. "warp" = the chance
	# (each hit) to warp the robot high into the sky (rift_warp.gd)
	"voidstream": {"speed": 1500.0, "damage": 3, "life": 0.667, "pierce": true, "beam": 160.0, "warp": 0.1},
	# the Glacier Fang (Mythical): a crystal frost lance that pierces and FREEZES robots solid
	# (enemy.freeze, seconds). freeze_odds: the chance a hit freezes (1 if missing).
	"frostlance": {"speed": 1700.0, "damage": 5, "life": 0.55, "pierce": true, "chill": true, "freeze": 2.2, "edge": true},
	# the Nuclear Cannon (Mythical, the designer's drawing): a glowing green core that goes off in a
	# nuclear blast on the first thing it hits, or at the end of its flight (main.nuke does the damage)
	"nuke": {"speed": 520.0, "accel": 1400.0, "damage": 0, "life": 0.85, "boom": true, "nuke": true, "edge": true},
	# ... and with no nuke cores left (Weapons.CORE_*): the same core, a much smaller blast
	"nukelite": {"speed": 520.0, "accel": 1400.0, "damage": 0, "life": 0.85, "boom": true, "nuke": true, "weak": true, "edge": true},
	# the friendly Riftborn: Shivertail's freezing breath and claw slash, Voltwing's lightning
	# spit and claw slash. chain: how many more robots nearby the lightning jumps to.
	"frostbreath": {"speed": 1100.0, "accel": -900.0, "damage": 1, "life": 0.45, "pierce": true, "chill": true,
		"freeze": 1.6, "freeze_odds": 0.05},
	"frostslash": {"speed": 1000.0, "accel": -1600.0, "damage": 3, "life": 0.36, "pierce": true, "chill": true, "freeze": 1.6},
	"voltspit": {"speed": 1500.0, "damage": 2, "life": 0.45, "pierce": true, "chain": 1, "edge": true},
	"voltslash": {"speed": 1050.0, "accel": -1600.0, "damage": 3, "life": 0.36, "pierce": true, "chain": 2},
	# the Thunderstrike (Mythical): a furious bolt that hits the first robot in its lane, then JUMPS from robot to robot, across
	# lanes too (thunder: jumps = more robots after the first, fall = damage x per jump, reach = how far a jump can go). The
	# lightning is drawn all the way from the muzzle to what it hits (_thunder_strike). Raised 2026-12-17 after the first
	# playtest (was 6 damage, 4 jumps, fall 0.8, reach 280, speed 2000). Still guesses.
	"thunderbolt": {"speed": 3000.0, "damage": 12, "life": 0.45, "thunder": {"jumps": 5, "fall": 0.85, "reach": 340.0}, "edge": true},
}

## How far lightning jumps from the robot it hit to the next one (voltspit, voltslash).
const CHAIN_REACH := 300.0

## What a hit looks and feels like, for each kind of shot:
## [spark colour, impact size (0 none, 1 small, 2 big), screen shake, freeze-frame (s),
##  knock-back (x normal), extra hit sound ("" = none)]
const IMPACT := {
	"bolt": ["8af0ff", 1, 1.0, 0.0, 1.0, ""],
	"spread": ["b8ff7a", 1, 1.2, 0.0, 1.0, ""],
	"plasma": ["d89bff", 2, 5.0, 0.03, 1.8, "sizzle"],
	"zap": ["b8f4ff", 1, 2.0, 0.0, 1.0, "sizzle"],
	"laser": ["ff6a8a", 1, 2.0, 0.0, 0.8, "sizzle"],
	"sonic": ["ffe066", 1, 3.0, 0.0, 2.2, ""],
	"bullet": ["ffd34a", 1, 1.2, 0.0, 0.8, ""],
	"shell": ["ffb347", 1, 2.5, 0.0, 1.8, ""],
	"saw": ["fff2a8", 1, 2.5, 0.0, 1.2, "metal_hit"],
	"rail": ["cfe8ff", 2, 10.0, 0.07, 3.0, "hit_big"],
	"homing": ["ffd34a", 1, 2.5, 0.0, 1.3, ""],
	"flame": ["ff7a2a", 0, 0.6, 0.0, 0.3, ""],
	"frost": ["c8e8ff", 0, 0.6, 0.0, 0.3, ""],
	"acid": ["9dff5a", 1, 1.2, 0.0, 0.6, "sizzle"],
	"inferno": ["ffae3a", 0, 1.2, 0.0, 0.4, ""],
	"lava": ["ff6a1a", 1, 2.2, 0.0, 0.5, "sizzle"],
	"firemissile": ["ff7a1a", 2, 4.0, 0.0, 1.6, "sizzle"],
	"slash": ["ff4a8a", 2, 5.0, 0.03, 1.8, "saber_hit"],
	"fireslash": ["ff8a2a", 2, 6.0, 0.03, 1.8, "sizzle"],
	"dreadfire": ["ff7a2a", 1, 1.6, 0.0, 0.5, ""],
	"dreadbeam": ["fff0a0", 2, 4.0, 0.0, 1.6, "sizzle"],
	"riftlance": ["fff0a0", 2, 4.0, 0.0, 1.6, "sizzle"],
	"blazefire": ["ffa83a", 1, 2.0, 0.0, 0.7, ""],
	"blazebeam": ["ffffff", 2, 5.0, 0.0, 2.0, "sizzle"],
	"voidstream": ["ff4ae0", 1, 2.0, 0.0, 0.6, ""],
	"frostlance": ["dff6ff", 2, 5.0, 0.03, 1.2, "glass"],
	"frostbreath": ["dff6ff", 0, 0.5, 0.0, 0.2, ""],
	"frostslash": ["bfefff", 2, 5.0, 0.03, 1.6, "glass"],
	"voltspit": ["fff08a", 1, 2.0, 0.0, 0.8, "sizzle"],
	"voltslash": ["fff08a", 2, 5.0, 0.03, 1.6, "baton_zap"],
	"thunderbolt": ["ffe45a", 2, 6.0, 0.04, 1.4, "baton_zap"],
}

var active := false
var kind := "bolt"
var k: Dictionary = KINDS.bolt
var dir := 1.0           # 1 = flying right, -1 = left (also the knock-back direction)
var aim := Vector2(1.0, 0.0)   # flight direction: x along the street, y UP (height); length 1
var drift := 0.0         # up/down speed (spread pellets)
var lift := 106.0        # how high above the ground it flies
var lift_speed := 0.0    # for lobbed grenades
var speed := 0.0
var age := 0.0
var hit_ids: Array = []  # things a piercing shot has already hit
var seed_ := 0.0
var by = null            # the mech that fired it (for Inferno's damage boost and recharge)
## A creature's breath (a "beam" kind fired by a creature) is carried along with it, so the fire stays in its jaws
## while it walks or jumps instead of trailing back into its neck (user, 2026-12-13)
var carried := false
var carry_pos := Vector2.ZERO
var carry_h := 0.0
var gun := ""            # the gun it came from (a Legendary gun's kills get its own finish, kill_fx.gd)
var target = null        # the robot the aim assist is bending this shot towards
var assist := 0.0        # aim assist strength (0 = none, 1 = touch screen)
## FREE AIM (PvP arena, Cfg.free_aim): `aim` is then a direction across the FLOOR (x along
## the street, y INTO the screen), not up into the air: the shot keeps its height and flies
## at any angle over the deck. On screen "into the screen" is up, so the picture is the same.
var floor_aim := false
## REAL HEIGHTS (the parent, 2026-12-20, after playing the arena: "the line of shot is being calculated from the foot
## of the mech, rather than the true height of the cannon ... shots seem to get blocked unexpectedly"; he chose true
## X, Y, Z). In free aim a shot has a place on the floor (position) AND a height (lift), and flies one straight line
## from the muzzle: `rise` is the height it gains for each unit it flies across the floor (the gun's tilt,
## player.aim_rise: guns tilt at the chest of whoever they point at; negative = down). Everything is judged in all
## three: a shot hits a mech only between its feet and its head (so a jump dodges, and a mech up on cover is hit up
## there), cover stops it only when the cover is taller than the shot is at that spot (so a gun fires over anything
## lower than itself), and a shot that comes down to the floor ends there. The shadow is the shot's real shadow.
var rise := 0.0
const SHOT_FAT := 6.0      # a bolt's own half height: this close over a head or under the feet still hits
const WIDE_FAT := 50.0     # ...and a "wide" kind's (a slash wave stands tall)
## FREE AIM, cover (the parent, 2026-12-19: "obstacles blocking shots unexpectedly"). Cover stops a shot only on its
## REAL BASE on the floor (half_w x half_d) plus COVER_PAD, the bolt's own half width: not on the lane rule's
## tolerance, which made every piece 68 units deeper than it looks. The whole step of a shot is checked (_enter), so
## a fast shot cannot skip a corner, and whatever it meets first on the step is what it hits (_floor_hits).
const COVER_PAD := 6.0
## A fan (a spread, a shotgun) keeps its spread when the aim help turns it: pellets this far off the middle of the
## fan (radians) are turned with it when they are fired and then fly straight. (They all used to be aimed at the
## target itself, so a fan closed into one line inside the aim help's reach.)
const FAN_KEEP := deg_to_rad(3.0)
var fan := 0.0           # free aim: how far this pellet is turned off the middle of its fan
## FREE AIM, the AIM HELP (the parent's picks, 2026-12-19: "P1, strength light"). The street stages' help is a hard
## lock inside ASSIST_RANGE (760) and nothing beyond it; in the 2560 wide arena that was a cliff a third of the way
## across. In the arena the help reaches the whole floor and is LIGHT: it makes up for a thumb that is a few degrees
## off, it does not home. FLOOR_CONES: how far off the aim may be at each distance ([distance, degrees], straight
## lines in between; wide up close, narrow far away). A shot inside the cone is turned FLOOR_PULL of the way to the
## other mech as it is fired (never all the way: aiming ahead of a moving mech still counts) and then bends towards
## it at no more than FLOOR_TURN radians a second (the stages use ASSIST_TURN, 7), which reaches a mech that stands
## still or dawdles but not one that side-steps. All three are guesses until it is played.
const FLOOR_CONES := [[300.0, 20.0], [1000.0, 8.0], [2400.0, 5.0]]
const FLOOR_PULL := 0.6
const FLOOR_TURN := 0.6
## A mech's shot starts a little BEHIND the muzzle (so a robot right in its face is still hit). Nothing of the
## shot is drawn behind the muzzle tip: its picture is cut off there until it has flown clear (the parent,
## 2026-12-16: shots looked as if they came out of the back of the cannon).
var start_back := 0.0
## TETHER (the laser): while the back of the beam still reaches the gun, the beam moves with the muzzle, so it
## stays centred on it as the mech walks and its body bobs (the parent, 2026-12-16: "not quite centred").
const TETHER_TAIL := {"laser": 900.0}     # kind -> how long its tail is
var tether := false
var tether_at := Vector2.ZERO    # where the muzzle was last frame: x along the street, y height above the ground
var tether_face := 1.0
var travelled := 0.0     # how far it has flown (close-range damage, see KINDS "close")
var game_ref = null      # main.gd (for the edges of the playing area)
const EDGE_MARGIN := 60.0   # an "edge" shot is gone this far past the edge of the screen
const EDGE_LIFE := 8.0      # ...and never lives longer than this, whatever happens
const FADE_PART := 0.3      # a "fade" shot fades out over this much of its life
## THUNDERSTRIKE: where the muzzle tip was when it fired (ground position, and height above the ground). When the
## bolt ends, a lightning strike is drawn from there to where it ended (_thunder_strike), so the blast always reaches
## from the cannon to the robot, however close the robot is.
var origin := Vector2.ZERO
var origin_lift := 0.0
const THUNDER_TAIL := 1700.0    # the flying bolt's tail reaches back to the muzzle, up to this far
const THUNDER_STEP := 0.045     # each jump of the chain shows this long after the one before, so you see it travel


func _ready() -> void:
	_stop()


## direction: 1 or -1, or an aim vector (x along the street, y up) for aimed shots.
func fire(ground_pos: Vector2, direction, shot_kind: String, height_above_ground: float, y_drift: float) -> void:
	kind = shot_kind
	k = KINDS[kind]
	# (the Blaze Lance's strip repeats along the beam; the shots are pooled, so set it back for the others)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED if kind in ["blazebeam", "laser"] else CanvasItem.TEXTURE_REPEAT_PARENT_NODE
	game_ref = get_tree().get_first_node_in_group("game")
	travelled = 0.0
	modulate.a = 1.0
	if k.get("screen", false):
		# the Blaze Lance (and the Dread Beam and Rift Lance) reach right across the playing area (the parent,
		# 2026-12-16): each pulse lives long enough to cross the whole screen, however far the camera has pulled
		# back (kaiju fights are wider; the PvP arena is a whole stage_width wide)
		var game = game_ref
		if game != null and game.get("view_zoom_to") != null:
			k = k.duplicate()
			k.life = maxf(k.life, lance_reach(game) / float(k.speed))
	position = ground_pos
	if direction is Vector2:
		aim = direction.normalized() if direction.length() > 0.01 else Vector2.RIGHT
		dir = 1.0 if aim.x >= 0.0 else -1.0
	else:
		dir = float(direction)
		aim = Vector2(dir, 0.0)
	lift = height_above_ground
	drift = y_drift
	speed = k.speed
	floor_aim = Cfg.free_aim and by != null
	origin = ground_pos + (Vector2(aim.x, -aim.y) if floor_aim else Vector2(aim.x, 0.0)) * start_back
	if not floor_aim or k.get("lob", false):
		rise = 0.0     # (a grenade is thrown in its own arc)
	origin_lift = lift + (rise if floor_aim else aim.y) * start_back
	fan = 0.0
	if floor_aim and drift != 0.0:   # a spread fans out round the aim, not across the lanes
		fan = -atan2(drift, speed)
		aim = aim.rotated(fan)
		drift = 0.0
	age = 0.0
	hit_ids.clear()
	seed_ = randf() * 10.0
	lift_speed = (520.0 + (0.0 if floor_aim else maxf(aim.y, 0.0) * 500.0)) if k.get("lob", false) else 0.0   # aim up = throw higher
	gun = _gun_of(by, kind)
	target = null
	assist = 0.0
	carried = by != null and is_instance_valid(by) and by.get("creature") == true and k.has("beam")
	if carried:
		carry_pos = by.position
		carry_h = by.height
	tether = TETHER_TAIL.has(kind) and by != null and is_instance_valid(by) and by.has_method("muzzle_offset")
	if tether:
		tether_at = _muzzle_now()
		tether_face = by.facing
	if by != null and not k.get("lob", false):   # only a mech's shots (not test shots or grenades)
		assist = assist_strength()
		_pick_target()
	active = true
	visible = true
	set_physics_process(true)
	if floor_aim and is_instance_valid(by):
		_gun_over_cover()


## Which weapon a shot belongs to: the mech's gun, or its melee weapon for a slash
## thrown by a finisher (the Inferno Blade's flame crescent).
static func _gun_of(shooter, shot_kind: String) -> String:
	if shooter == null or not is_instance_valid(shooter) or not shooter.has_method("current_gun"):
		return ""
	if shot_kind == "fireslash" and shooter.melee == "inferno_blade":
		return "inferno_blade"
	if shot_kind in ["fireslash", "slash"]:
		return shooter.melee
	return shooter.current_gun()


func _stop() -> void:
	if active and k.has("thunder"):
		_thunder_strike()
	active = false
	visible = false
	rise = 0.0     # (pooled: only main.fire_player_shot gives a shot a tilt)
	set_physics_process(false)


## The shooter's muzzle tip right now: x along the street, y height above the ground.
func _muzzle_now() -> Vector2:
	var mz: Vector2 = by.muzzle_offset()
	return Vector2(by.position.x + by.facing * mz.x, mz.y + by.height)


func _physics_process(delta: float) -> void:
	age += delta
	if tether:
		if not is_instance_valid(by) or by.facing != tether_face or travelled - start_back > TETHER_TAIL[kind]:
			tether = false     # the beam has left the gun (or the mech turned round): it flies on by itself
		else:
			var now := _muzzle_now()
			position.x += now.x - tether_at.x
			lift += now.y - tether_at.y
			tether_at = now
	if carried and is_instance_valid(by):
		position += by.position - carry_pos
		lift += by.height - carry_h
		carry_pos = by.position
		carry_h = by.height
	var from := position     # (free aim: the whole step from here is checked, _floor_hits)
	var from_lift := lift
	speed = maxf(speed + k.get("accel", 0.0) * delta, 60.0)
	position.x += aim.x * speed * delta
	travelled += speed * delta
	if k.get("fade", false):
		modulate.a = clampf((1.0 - age / float(k.life)) / FADE_PART, 0.0, 1.0)
	if floor_aim:
		position.y -= aim.y * speed * delta   # (free aim: across the floor...
		if not k.get("lob", false):
			lift += rise * speed * delta      # ...and up or down the gun's tilt)
	elif not k.get("lob", false):
		lift += aim.y * speed * delta      # aimed up (or down)
		if lift < 2.0 or lift > MAX_LIFT:
			if k.get("boom", false) and lift < 2.0:
				_boom()
			else:
				if lift < 2.0:
					Cfg.sparks(get_parent(), position, 2.0, -dir, Color(1.0, 0.9, 0.6), 2)
				_stop()
			return
	if k.get("home", false):
		_steer(delta)
	if target != null:
		_assist(delta)
	position.y += drift * delta
	if k.get("lob", false):
		lift_speed -= 1500.0 * delta
		lift += lift_speed * delta
		if lift <= 4.0:
			_boom()
			return
	if (kind == "rocket" or kind == "homing") and Engine.get_physics_frames() % 3 == 0:
		Cfg.sparks(get_parent(), position, lift, -dir, Color(0.6, 0.6, 0.65), 1)   # smoke trail
	if kind in ["lava", "dreadfire", "dreadbeam", "riftlance", "blazefire", "blazebeam"] and Engine.get_physics_frames() % 3 == 0:
		Cfg.sparks(get_parent(), position, lift, -dir, Color(1.0, randf_range(0.25, 0.6), 0.05), 1)   # molten drips
	if kind == "firemissile" and Engine.get_physics_frames() % 2 == 0:
		Cfg.sparks(get_parent(), position, lift, -dir, Color(1.0, randf_range(0.3, 0.75), 0.05), 1)   # fire trail
	if kind == "voidstream" and Engine.get_physics_frames() % 3 == 0:
		Cfg.sparks(get_parent(), position, lift, -dir, [Color("ff4ae0"), Color("9a3aff"), Color("b0a8b8")].pick_random(), 1)   # crackles
	if kind == "nuke" or (kind == "nukelite" and Engine.get_physics_frames() % 2 == 0):
		Cfg.sparks(get_parent(), position, lift, -dir, [Color("7dff6a"), Color("f4ffb0"), Color("3aa83a")].pick_random(), 1)   # green glow trail
	if kind == "frostlance" and Engine.get_physics_frames() % 2 == 0:
		Cfg.sparks(get_parent(), position, lift, -dir, [Color("dff6ff"), Color("9fd0ff"), Color.WHITE].pick_random(), 1)   # ice glitter
	queue_redraw()

	if position.y < Cfg.LANE_TOP - 10.0 or position.y > Cfg.LANE_BOTTOM + 10.0:
		if k.get("lob", false):
			position.y = clampf(position.y, Cfg.LANE_TOP, Cfg.LANE_BOTTOM)
			drift = 0.0
		elif floor_aim and k.get("boom", false):
			_boom()   # (free aim: a rocket that reaches the back or front of the arena blows up there)
			return
		else:
			_stop()
			return

	if _floor_hits(from, from_lift) if floor_aim else _lane_hits():
		return
	if floor_aim and lift <= 2.0 and not k.get("lob", false):
		# REAL HEIGHTS: a shot fired down at something comes down to the floor behind it, and ends there
		if k.get("boom", false):
			_boom()
		else:
			Cfg.sparks(get_parent(), position, 2.0, -dir, Color(IMPACT.get(kind, IMPACT.bolt)[0]), 2)
			_stop()
		return
	if _spent():
		if k.get("boom", false):
			_boom()
		else:
			_stop()

## THE LANE RULE (street stages, and any shot without a shooter): what the shot is touching right now, in its own
## lane. Returns true when the shot is finished.
func _lane_hits() -> bool:
	var tol := Cfg.LANE_TOLERANCE * (2.1 if k.get("wide", false) else 1.0)
	for e in Cfg.foes(get_tree(), by):
		var grace: float = e.hit_grace()   # small and flying ones are easier to hit than they look
		if e.can_be_hit() and absf(e.position.y - position.y) <= tol * grace \
				and absf(e.position.x - position.x) < 34.0 * e.stats.size * grace and not (e in hit_ids):
			# ("ground": the redrawn Dreadblaze's jaws are above the robots' heads, so its Blazing Breath and Blaze
			# Lance, fired level or downwards, also burn robots standing under the fire; aimed up they fly over)
			var washes: bool = k.get("ground", false) and aim.y <= 0.05
			if not washes and lift > (150.0 * e.stats.size if k.get("lob", false) else _top_of(e)):
				continue   # flies over it (a grenade until it comes down, a shot aimed up)
			if e.has_method("hit_bottom") and lift < e.hit_bottom():
				continue   # passes underneath a flying Riftborn (aim up to hit it)
			_hit_enemy(e)
			if not active:
				return true
	for c in get_tree().get_nodes_in_group("breakable"):
		if by != null and by.floor_h > 0.0 and c.top_at(by.position) > 0.0:
			continue   # (the prop the shooter stands on is not in the way of its own shots)
		# (PvP cover is deep, so it shields the whole lane band a mech can hide in behind it)
		var cover_slack: float = c.stats.half_d if c.stats.has("cover") else 0.0
		if absf(c.position.y - position.y) < Cfg.LANE_TOLERANCE + cover_slack and absf(c.position.x - position.x) < c.stats.half_w + 6.0 and not (c in hit_ids):
			var prop_top: float = c.stats.get("height", 60.0) + 20.0
			if k.get("lob", false) and lift > prop_top:
				continue   # a grenade sails over until it comes down
			if not k.get("lob", false) and lift > maxf(prop_top, LEVEL_SHOT_TOP):
				continue
			if k.get("boom", false):
				_boom()
				return true
			c.hit(dir, 1)
			if k.get("pierce", false):
				hit_ids.append(c)
			else:
				_stop()
				return true
	return false


## FREE AIM (the PvP arena): everything the shot met on this step, nearest first, judged in all three directions
## (REAL HEIGHTS). A mech is hit when the shot is over the box round its feet AND between its feet and its head
## (body_band); cover stops the shot when it is over the cover's real base (COVER_PAD) AND no higher than the cover,
## and only once the shot is past the muzzle tip, so cover behind or beside the mech never swallows a shot fired away
## from it (a gun poking through cover is dealt with in fire()). from, from_lift: where the step began.
## Returns true when the shot is finished.
func _floor_hits(from: Vector2, from_lift: float) -> bool:
	var tol := Cfg.LANE_TOLERANCE * (2.1 if k.get("wide", false) else 1.0)
	var fat := WIDE_FAT if k.get("wide", false) else SHOT_FAT
	var to := position
	var to_lift := lift
	var met: Array = []     # [how far along the step (0 to 1), what, is it cover]
	for e in Cfg.foes(get_tree(), by):
		if not e.can_be_hit() or e in hit_ids:
			continue
		var band := body_band(e)
		var t := _meet(_span(from, to, e.position, _floor_box(e, tol)), from_lift, to_lift, band.x - fat, band.y + fat)
		if t >= 0.0:
			met.append([t, e, false])
	var step := from.distance_to(to)
	var past := travelled - start_back     # how far beyond the muzzle tip the shot is now
	if past > 0.0 and step > 0.001:
		var skip := clampf(1.0 - past / step, 0.0, 1.0)     # the part of this step that is still behind the tip
		var a := from.lerp(to, skip)
		var a_lift := lerpf(from_lift, to_lift, skip)
		for c in get_tree().get_nodes_in_group("breakable"):
			if c in hit_ids or _shooter_on(c):
				continue
			var t := _meet(_span(a, to, c.position, Vector2(c.stats.half_w + COVER_PAD, c.stats.half_d + COVER_PAD)),
				a_lift, to_lift, -INF, c.stats.get("height", 60.0))
			if t >= 0.0:
				met.append([skip + t * (1.0 - skip), c, true])
	if met.is_empty():
		return false
	met.sort_custom(func(x, y): return x[0] < y[0])
	for m in met:
		if not k.get("pierce", false):
			position = from.lerp(to, m[0])     # the spark, or the blast, is where it struck
			if not k.get("lob", false):
				lift = lerpf(from_lift, to_lift, m[0])
		if m[2]:
			_hit_cover(m[1])
		else:
			_hit_enemy(m[1])
		if not active:
			return true
	return false


## FREE AIM: the shot has struck a piece of cover. A rocket blows up, everything else stops there, PIERCING shots
## too (the parent's pick P7, 2026-12-19: lasers, rail guns, plasma, beams and the creatures' breaths used to mark
## cover and fly on, through the indestructible crystal as well). They still pierce mechs and robots. Only the
## three beam SPECIALS that reach right across the arena (KINDS "screen": the Dread Beam, the Blaze Lance, the
## Rift Lance) burn through, like the other specials, which take no notice of cover either.
func _hit_cover(c) -> void:
	if k.get("boom", false):
		_boom()
		return
	c.hit(dir, 1)
	if k.get("pierce", false) and k.get("screen", false):
		hit_ids.append(c)
	else:
		_stop()


## FREE AIM: the box on the floor round a mech's (or a robot's) feet that a shot must be over to hit it. A MECH's box
## grows with its size in depth as well as in width (the parent's pick P4, 2026-12-19: a Titan was as thin as a
## Sparrow-X, 68 units deep whatever its size); robots keep the lane rule's depth.
func _floor_box(e, tol: float) -> Vector2:
	var grace: float = e.hit_grace()   # small and flying ones are easier to hit than they look
	var deep: float = e.stats.size if e.is_in_group("rivals") else 1.0
	return Vector2(34.0 * e.stats.size * grace, tol * deep * grace)


## REAL HEIGHTS: how high above the arena floor this mech's or robot's body is: Vector2(feet, head). A mech that is
## jumping, or standing on cover, is that much higher (so a shot can pass under it, and the cover under it does not
## shield it: the parent's pick P8, 2026-12-19).
static func body_band(e) -> Vector2:
	if e.has_method("hit_bottom") and e.has_method("hit_top"):
		return Vector2(maxf(e.hit_bottom(), 0.0), e.hit_top())     # a flyer says where its own body is
	var m = e.get("mech")
	if m != null and is_instance_valid(m):
		return Vector2(m.height, m.height + m.tall())
	var feet: float = e.height if "height" in e else 0.0
	var top: float = e.hit_top() if e.has_method("hit_top") else 200.0 * e.stats.size
	return Vector2(feet, feet + top)


## REAL HEIGHTS: the height a gun tilts at on this mech or robot: its chest (halfway up), or its head.
static func aim_height(e, head := false) -> float:
	var band := body_band(e)
	return lerpf(band.x, band.y, 0.92 if head else 0.5)


## REAL HEIGHTS: the first piece of cover in the way of the straight line from `a` on the floor, `ha` high, to `b`,
## `hb` high: the line is over the piece's base (plus COVER_PAD) no higher than the piece. null = a clear line.
## Cover the shooter stands on is never in its way. Used to tilt a gun at a head when the chest is hidden, and by
## the aim help, which never bends a shot into cover.
static func cover_on_line(tree: SceneTree, a: Vector2, ha: float, b: Vector2, hb: float, shooter = null):
	var best = null
	var best_t := INF
	var on_top: bool = shooter != null and is_instance_valid(shooter) and shooter.floor_h > 0.0
	for c in tree.get_nodes_in_group("breakable"):
		if on_top and c.top_at(shooter.position) > 0.0:
			continue
		var t := _meet(_span(a, b, c.position, Vector2(c.stats.half_w + COVER_PAD, c.stats.half_d + COVER_PAD)),
			ha, hb, -INF, c.stats.get("height", 60.0))
		if t >= 0.0 and t < best_t:
			best_t = t
			best = c
	return best


## FREE AIM, as a shot is fired: cover that the GUN reaches over (the muzzle tip is over its base, or beyond it:
## a long barrel, or the mech pressed against a piece). A piece LOWER than the muzzle is simply fired over (the shot
## is checked against it like any other from the muzzle tip on). A taller one: if the mech is aiming into it (the
## line from its feet along the aim crosses the base) the shot strikes it at once, so nobody fires through cover
## they hide behind; if not (the piece is beside or behind the mech and it is aiming past it or away), this shot
## ignores it.
const GUN_REACH := 600.0     # how far along the aim "aiming into it" looks
func _gun_over_cover() -> void:
	var feet: Vector2 = by.position
	var along := Vector2(aim.x, -aim.y) * GUN_REACH     # (on the floor, into the screen is up: -y)
	for c in get_tree().get_nodes_in_group("breakable"):
		if _shooter_on(c):
			continue
		var half := Vector2(c.stats.half_w + COVER_PAD, c.stats.half_d + COVER_PAD)
		if _enter(feet, origin, c.position, half) < 0.0:
			continue
		if origin_lift > c.stats.get("height", 60.0):
			continue
		if _enter(feet, feet + along, c.position, half) < 0.0:
			hit_ids.append(c)
			continue
		position = origin
		lift = origin_lift
		travelled = start_back
		_hit_cover(c)
		if not active:
			return


## The prop the shooter stands on is not in the way of its own shots.
func _shooter_on(c) -> bool:
	return by != null and is_instance_valid(by) and by.floor_h > 0.0 and c.top_at(by.position) > 0.0


## REAL HEIGHTS: is cover in the way between this shot (from `a`, `ha` high, flying on up or down its tilt) and `e`?
func _sight_blocked(a: Vector2, ha: float, e) -> bool:
	return cover_on_line(get_tree(), a, ha, e.position, ha + rise * a.distance_to(e.position), by) != null


## Where the step from a to b is over the box `half` round `centre` on the floor: Vector2(first, last), each 0 to 1
## along the step (first 0 = it started inside), or (-1, -1) if it never is.
static func _span(a: Vector2, b: Vector2, centre: Vector2, half: Vector2) -> Vector2:
	var t0 := 0.0
	var t1 := 1.0
	var d := b - a
	for axis in 2:
		var lo: float = centre[axis] - half[axis] - a[axis]
		var hi: float = centre[axis] + half[axis] - a[axis]
		if absf(d[axis]) < 0.0001:
			if lo > 0.0 or hi < 0.0:
				return Vector2(-1.0, -1.0)
		else:
			var ta: float = lo / d[axis]
			var tb: float = hi / d[axis]
			t0 = maxf(t0, minf(ta, tb))
			t1 = minf(t1, maxf(ta, tb))
			if t0 > t1:
				return Vector2(-1.0, -1.0)
	return Vector2(t0, t1)


## REAL HEIGHTS: along a step whose height goes from h0 to h1, the first point of the stretch `span` (where it is
## over something's box, _span) at which the shot is no lower than `lo` and no higher than `hi`: 0 to 1 along the
## step, or -1 (it never is over the box, or it passes right over or under).
static func _meet(span: Vector2, h0: float, h1: float, lo: float, hi: float) -> float:
	if span.x < 0.0:
		return -1.0
	var ha := lerpf(h0, h1, span.x)
	if ha >= lo and ha <= hi:
		return span.x
	var hb := lerpf(h0, h1, span.y)
	if (ha > hi and hb > hi) or (ha < lo and hb < lo):
		return -1.0
	return clampf(((hi if ha > hi else lo) - h0) / (h1 - h0), span.x, span.y)     # it comes down (or climbs) into it


## Where the step from a to b first enters the box `half` round `centre` on the floor: 0 to 1 along the step
## (0 = it started inside), or -1 if it never does.
static func _enter(a: Vector2, b: Vector2, centre: Vector2, half: Vector2) -> float:
	return _span(a, b, centre, half).x


## Has it run out? An "edge" shot only when it leaves the playing area; the others when their life is up.
func _spent() -> bool:
	if not k.get("edge", false) or game_ref == null or not is_instance_valid(game_ref) or not game_ref.has_method("shot_edges"):
		return age >= k.life
	if age >= EDGE_LIFE:
		return true
	var edges: Vector2 = game_ref.shot_edges()
	var slack := 0.0 if k.get("boom", false) else EDGE_MARGIN   # (a rocket blows up where you can still see it)
	return position.x < edges.x - slack or position.x > edges.y + slack


## Mini-missiles turn towards the nearest robot ahead.
func _steer(delta: float) -> void:
	var best = null
	var best_d := 900.0
	for e in Cfg.foes(get_tree(), by):
		var dx: float = (e.position.x - position.x) * dir
		if e.can_be_hit() and dx > 0.0 and dx < best_d:
			best_d = dx
			best = e
	if best != null:
		var want := clampf((best.position.y - position.y) * 5.0, -320.0, 320.0)
		drift = move_toward(drift, want, 1200.0 * delta)
	else:
		drift = move_toward(drift, 0.0, 600.0 * delta)


func _hit_enemy(e) -> void:
	if k.get("boom", false):
		_boom(e)
		return
	var fx: Array = IMPACT.get(kind, IMPACT.bolt)
	var damage: int = k.damage
	for tier in k.get("close", []):
		if travelled <= tier[0]:
			damage = tier[1]
			break
	if by != null and is_instance_valid(by):
		damage = by.shot_damage(kind, damage)
	if "last_weapon" in e:
		e.last_weapon = gun
	e.take_shot(damage, dir, fx[4])
	if k.get("chill", false) and e.has_method("chill"):
		e.chill(2.0)
	if k.has("burn") and e.has_method("burn"):
		e.burn(k.burn)
	if k.has("warp") and randf() < k.warp:
		load("res://scripts/rift_warp.gd").try_warp(e, dir)
	if k.has("freeze") and e.has_method("freeze") and randf() < k.get("freeze_odds", 1.0):
		e.freeze(k.freeze * _freeze_mult())
	if k.has("chain"):
		chain_zap(get_tree(), e, k.chain, maxi(1, k.damage), gun)
	if k.has("thunder"):
		var th: Dictionary = k.thunder
		position.x = e.position.x    # (the lightning lands ON the robot, and the chain leaves from the same spot)
		thunder_chain(get_tree(), e, position.y, damage, th.jumps, th.fall, th.reach, gun, by, lift)
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		game.shot_impact(position, lift, dir, Color(fx[0]), fx[1], fx[2], fx[3], fx[5])
	if k.get("pierce", false):
		hit_ids.append(e)
		if e == target:
			target = null   # a piercing shot flies straight on past it
	else:
		_stop()


## The Frozen Set (Glacior + Glacier Fang) freezes for longer.
func _freeze_mult() -> float:
	if by != null and is_instance_valid(by) and by.has_method("glacior_set") and by.glacior_set():
		return 1.5
	return 1.0


## Lightning jumps from the robot it hit to up to `jumps` more robots near it (any lane),
## each taking `damage`. Used by Voltwing's spit and claws.
static func chain_zap(tree: SceneTree, from_e, jumps: int, damage: int, weapon: String = "") -> void:
	var src = from_e
	var done: Array = [from_e]
	var parent = from_e.get_parent()
	for j in jumps:
		var best = null
		var best_d := CHAIN_REACH
		for e in tree.get_nodes_in_group("enemies"):
			if e in done or not e.can_be_hit() or e.is_in_group("rivals"):   # (PvP: never back to the shooter)
				continue
			var d: float = e.position.distance_to(src.position)
			if d < best_d:
				best_d = d
				best = e
		if best == null:
			return
		var fx = load("res://scripts/special_fx.gd").new()
		fx.kind = "bolt"
		fx.color = Color("fff08a")
		fx.from = src.position + Vector2(0.0, -80.0)
		fx.to = best.position + Vector2(0.0, -80.0)
		parent.add_child(fx)
		if "last_weapon" in best:
			best.last_weapon = weapon
		best.take_shot(damage, signf(best.position.x - src.position.x + 0.01), 0.5)
		done.append(best)
		src = best


## THUNDERSTRIKE: the first robot is hit by the shot under the lane rule; after that the bolt jumps to the nearest robot in
## ANY LANE (designer, 2026-12-17: it may cross lanes), within `reach` of the last one, up to `jumps` more,
## never the same robot twice. Each jump hits `fall` (0 to 1) as hard as the one before (never below 1),
## draws a bolt and a hit spark. Returns the robots it hit after the first, in order (the tests read it).
static func thunder_chain(tree: SceneTree, from_e, lane_y: float, damage: int, jumps: int, fall: float,
		reach: float, weapon: String = "", by = null, from_lift: float = -1.0) -> Array:
	var hit: Array = []
	var src_lift := from_lift if from_lift >= 0.0 else _chest_of(from_e)
	var done: Array = [from_e]
	var src = from_e
	var dmg := float(damage)
	var game = tree.get_first_node_in_group("game")
	for j in jumps:
		var best = null
		var best_d := reach
		for e in Cfg.foes(tree, by):
			if e in done or not e.can_be_hit():
				continue
			var d: float = e.position.distance_to(src.position)
			if d < best_d:
				best_d = d
				best = e
		if best == null:
			break
		dmg = maxf(1.0, floorf(dmg * fall + 0.5))
		# a fat forked bolt from robot to robot; each jump shows a moment after the one before, so the lightning is
		# seen leaping down the crowd (the damage is done at once)
		var to_lift := _chest_of(best)
		var fx = load("res://scripts/special_fx.gd").new()
		fx.kind = "thunder"
		fx.color = Color("ffe45a")
		fx.from = src.position + Vector2(0.0, -src_lift)
		fx.to = best.position + Vector2(0.0, -to_lift)
		fx.width = 0.85
		fx.life = 0.42
		fx.age = -THUNDER_STEP * (j + 1)
		src.get_parent().add_child(fx)
		if "last_weapon" in best:
			best.last_weapon = weapon
		var d_dir := signf(best.position.x - src.position.x + 0.01)
		best.take_shot(int(dmg), d_dir, 0.8)
		if game != null:
			game.shot_impact(best.position, to_lift, d_dir, Color("fff08a"), 2 if j < 2 else 1, 2.5, 0.0, "baton_zap" if j < 2 else "")
			game.light(best.position, to_lift, 170.0, Color(1.0, 0.92, 0.45, 0.8), 0.3)
		src_lift = to_lift
		hit.append(best)
		done.append(best)
		src = best
	return hit


## Roughly chest height on a robot (where the chain lightning strikes it): the middle of a flyer's body.
static func _chest_of(e) -> float:
	if e.has_method("hit_bottom") and e.has_method("hit_top"):
		return (maxf(e.hit_bottom(), 0.0) + e.hit_top()) * 0.5
	var size: float = e.stats.get("size", 1.0) if "stats" in e and e.stats is Dictionary else 1.0
	return 80.0 * size


## THUNDERSTRIKE: the bolt has ended (on a robot, a prop, the ground or the edge of the screen). Draw the lightning
## all the way from the muzzle to that spot, and let it crackle there for a moment. Without this a robot standing
## right in front of the cannon was hit before the flying bolt had been drawn even once: the cannon flashed and
## the robot was hurt, but no lightning showed (the parent, 2026-12-17).
func _thunder_strike() -> void:
	var fx = load("res://scripts/special_fx.gd").new()
	fx.kind = "thunder"
	fx.color = Color("ffe45a")
	fx.from = origin + Vector2(0.0, -origin_lift)
	fx.to = position + Vector2(0.0, -lift)
	fx.width = 1.15
	fx.life = 0.32
	get_parent().add_child(fx)
	if game_ref != null and is_instance_valid(game_ref) and game_ref.has_method("light"):
		game_ref.light(position, lift, 190.0, Color(1.0, 0.92, 0.45, 0.85), 0.25)


## How strongly shots home in: most on a touch screen (thumbs on glass), a bit less with
## a controller or keyboard and mouse.
func assist_strength() -> float:
	var pad = get_tree().root.get_node_or_null("Pad")
	if pad != null and pad.using_pad:
		return 0.8
	if OS.has_feature("mobile") or DisplayServer.is_touchscreen_available():
		return 1.0
	return 0.8


## The height a shot should aim for to hit this robot: as close to the shot as it can be
## while still inside the robot's hittable band (a flyer's body, a robot below its head).
func _want_height(e) -> float:
	var lo := 0.0
	if e.has_method("hit_bottom"):
		lo = maxf(e.hit_bottom(), 0.0)
	var hi: float = _top_of(e)
	if hi - lo > 40.0:
		lo += 18.0
		hi -= 18.0
	return clampf(lift, lo, maxf(lo, hi))


## Aim assist: the robot closest to where the shot is aimed (angle first, then distance).
func _pick_target() -> void:
	var touch := assist >= 1.0
	var cone := deg_to_rad(ASSIST_CONE * (1.35 if touch else 1.0))
	var lane_win := Cfg.LANE_TOLERANCE * ASSIST_LANE * (1.3 if touch else 1.0)
	var middle := aim.rotated(-fan)     # (a pellet of a fan: the help looks along the middle of the fan)
	var best = null
	var best_score := INF
	for e in Cfg.foes(get_tree(), by):
		if not e.can_be_hit():
			continue
		if not floor_aim and absf(e.position.y - position.y) > lane_win * e.hit_grace():
			continue
		var v := _to_target(e)
		var dist := v.length()
		if dist > ASSIST_RANGE and not floor_aim:
			continue
		var ang := 0.0 if dist < 1.0 else absf(middle.angle_to(v))
		if ang > (floor_cone(dist) if floor_aim else cone):
			continue
		if floor_aim and _sight_blocked(origin, origin_lift, e):
			continue   # cover is in the way: the shot keeps the player's own aim (it may be aimed round it)
		var score := rad_to_deg(ang) + dist / 40.0
		if score < best_score:
			best_score = score
			best = e
	target = best
	if target != null:
		# start off already pointing at it (the gun was a little off); in the arena only part of the way
		var v := _to_target(target)
		if v.length() > 1.0:
			aim = (middle.rotated(middle.angle_to(v) * FLOOR_PULL) if floor_aim else v.normalized()).rotated(fan)
			dir = 1.0 if aim.x >= 0.0 else -1.0
		if absf(fan) > FAN_KEEP:
			target = null     # the fan was turned as one; its outer pellets fly straight from here


## FREE AIM: how far off the aim (radians) the help still reaches a target this far away (FLOOR_CONES).
static func floor_cone(dist: float) -> float:
	var last: Array = FLOOR_CONES[0]
	for row in FLOOR_CONES:
		if dist <= row[0]:
			var t: float = 0.0 if row[0] <= last[0] else (dist - last[0]) / (row[0] - last[0])
			return deg_to_rad(lerpf(last[1], row[1], clampf(t, 0.0, 1.0)))
		last = row
	return deg_to_rad(last[1])


## From the shot to a target, in the shot's own aim space: along the street and up to the
## height to hit it, or (free aim) along the street and into the screen across the floor.
func _to_target(e) -> Vector2:
	if floor_aim:
		return Vector2(e.position.x - position.x, position.y - e.position.y)
	return Vector2(e.position.x - position.x, _want_height(e) - lift)


## Bend the shot towards its target while it flies (the target may be moving).
func _assist(delta: float) -> void:
	if not is_instance_valid(target) or not target.can_be_hit():
		target = null
		return
	var v := _to_target(target)
	if v.dot(aim) < -10.0:
		target = null   # flown past it
		return
	if floor_aim and _sight_blocked(position, lift, target):
		target = null   # it has stepped behind cover: fly straight on
		return
	if v.length() > 1.0:
		var most := (FLOOR_TURN if floor_aim else ASSIST_TURN) * assist * delta
		var turn := clampf(aim.angle_to(v), -most, most)
		aim = aim.rotated(turn)
		if absf(aim.x) > 0.05:
			dir = signf(aim.x)
	# slide across to its lane (a spread pellet keeps its fan, a homing missile steers itself)
	if drift == 0.0 and not k.get("home", false) and not floor_aim:
		position.y = move_toward(position.y, target.position.y, ASSIST_SLIDE * assist * delta)


## direct: the robot it hit (a nuke does its big damage to that one).
func _boom(direct = null) -> void:
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		if k.get("nuke", false):
			game.nuke(position, direct, gun, by, k.get("weak", false))
		else:
			game.explode(position, false, gun, by)
	_stop()


## The shots with a painted picture (shot_art.gd; the parent picked the concepts on 2026-12-16).
const TEXTURED := ["bolt", "bullet", "shell", "rocket", "homing", "flame", "inferno", "frost", "plasma", "laser", "rail", "acid",
	"spread", "sonic", "saw", "zap", "grenade"]


## How long a tail (a beam, a trail) may be right now: no longer than `longest`, and never reaching back
## behind the muzzle tip.
func _tail(longest: float) -> float:
	return clampf(travelled - start_back, 0.0, longest)


## Pictures face right: the canvas is flipped for a shot flying left, then turned to the aim.
func _draw_textured(t: float) -> void:
	var rot := -atan2(aim.y + rise, absf(aim.x)) * dir
	if k.get("lob", false):
		rot = age * 7.0   # a grenade tumbles as it flies
	draw_set_transform(Vector2(0.0, -lift), rot, Vector2(dir, 1.0))
	var c := Vector2.ZERO
	var clip := INF if k.get("lob", false) else travelled - start_back   # how far behind its head it may show
	match kind:
		"bolt", "bullet", "shell", "rail", "spread":
			ShotArt.draw(self, kind, c, 1.0, Color.WHITE, clip)
		"sonic":
			ShotArt.draw(self, "sonic", c, 1.0 + age * 0.5, Color.WHITE, clip)   # the wave spreads as it travels
		"saw":
			ShotArt.draw(self, "saw%d" % (int(age * 45.0) % 3), c, 1.0, Color.WHITE, clip)
		"zap":
			ShotArt.draw(self, "zap%d" % (int(age * 30.0 + seed_) % 3), c, 1.0, Color.WHITE, clip)
		"grenade":
			ShotArt.draw(self, "grenade%d" % (int(age * 12.0) % 2), c)
		"rocket", "homing":
			ShotArt.draw(self, "rocket%d" % (int(age * 24.0) % 2), c, 1.0 if kind == "rocket" else 0.65, Color.WHITE, clip)
		"plasma", "acid":
			ShotArt.draw(self, "%s%d" % [kind, int(age * 12.0 + seed_) % 2], c, 1.0, Color.WHITE, clip)
		"laser":
			var back := _tail(900.0)
			var strip: Texture2D = ShotArt.get_art("laser")[0]
			draw_texture_rect_region(strip, Rect2(-back, -ShotArt.LASER_H, back, ShotArt.LASER_H * 2.0),
				Rect2(-age * 400.0, 0.0, back * 0.5, ShotArt.LASER_H))
			ShotArt.draw(self, "laser_tip", c, 0.9 + 0.2 * sin(age * 60.0), Color.WHITE, clip)
		"flame", "inferno", "frost":
			# a puff grows from white-hot at the nozzle to dark smoke (or thin mist) as it slows, and rises a little
			var stage := clampi(int(t * ShotArt.PUFFS), 0, ShotArt.PUFFS - 1)
			var want := (8.0 + 26.0 * t) * (1.6 if kind == "inferno" else 1.0)
			var at := c + Vector2(0.0, -t * 14.0 if kind != "frost" else 0.0)
			var fade := clampf((1.0 - t) / 0.25, 0.0, 1.0)
			ShotArt.draw(self, ("frost%d" if kind == "frost" else "flame%d") % stage, at, want / (2.0 * (5.0 + stage * 3.4)), Color(1.0, 1.0, 1.0, fade), clip)
			if kind == "frost" and int(seed_ * 10.0) % 3 == 0 and t > 0.15:
				ShotArt.draw(self, "shard", at + Vector2(sin(seed_ * 7.0) * 10.0, cos(seed_ * 5.0) * 12.0), 1.0, Color(1.0, 1.0, 1.0, fade))


func _draw() -> void:
	# turn the picture to the way the shot flies (aimed up or down)
	# (free aim: into the screen and up the gun's tilt are both up on the screen; `rise` is 0 anywhere else)
	var rot := 0.0 if k.get("lob", false) else -atan2(aim.y + rise, absf(aim.x)) * dir
	draw_set_transform(Vector2(0.0, -lift), rot, Vector2.ONE)
	var c := Vector2.ZERO
	var t: float = age / float(k.life)
	if kind in TEXTURED:
		_draw_textured(t)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if floor_aim:
			_draw_floor_shadow()
		return
	match kind:
		"lava", "dreadfire", "blazefire":
			_draw_lava(c, t)
		"voidstream":
			_draw_void(c, t)
		"frostlance":
			_draw_frostlance(c, t)
		"thunderbolt":
			_draw_thunderbolt(c, t)
		"nuke", "nukelite":
			_draw_nuke(c, 0.6 if kind == "nukelite" else 1.0)
		"frostbreath":
			# a puff of freezing mist that grows as it slows, with ice crystals in it
			var r: float = 10.0 + t * 26.0
			draw_circle(c, r, Color(0.75, 0.92, 1.0, 0.45 * (1.0 - t * 0.7)))
			draw_circle(c, r * 0.55, Color(0.92, 0.98, 1.0, 0.6 * (1.0 - t)))
			for i in 2:
				var p := c + Vector2(sin(seed_ + i * 2.1) * r * 0.6, cos(seed_ * 1.3 + i) * r * 0.5)
				draw_line(p - Vector2(4.0, 0.0), p + Vector2(4.0, 0.0), Color(1, 1, 1, 1.0 - t), 2.0)
				draw_line(p - Vector2(0.0, 4.0), p + Vector2(0.0, 4.0), Color(1, 1, 1, 1.0 - t), 2.0)
		"voltspit":
			# a crackling ball of lightning with sparks jumping off it
			draw_circle(c, 13.0, Color(1.0, 0.92, 0.4, 0.35))
			draw_circle(c, 7.0, Color("fff08a"))
			draw_circle(c, 3.5, Color.WHITE)
			for i in 3:
				var pts := PackedVector2Array([c])
				var ang := randf() * TAU
				for j in 3:
					pts.append(c + Vector2(cos(ang), sin(ang)) * (8.0 + j * 7.0) + Vector2(randf_range(-4, 4), randf_range(-4, 4)))
				draw_polyline(pts, Color(1.0, 0.95, 0.6, 0.9), 2.0)
			draw_line(c, c - Vector2(dir * 40.0, 0.0), Color(1.0, 0.9, 0.4, 0.35), 6.0)
		"frostslash", "voltslash":
			# a crescent like the Arc Saber's, in ice blue or lightning yellow
			var a := 1.0 - t * 0.7
			var col := Color(0.62, 0.9, 1.0) if kind == "frostslash" else Color(1.0, 0.9, 0.35)
			var pts := PackedVector2Array()
			for i in 9:
				var ang := -1.1 + 2.2 * i / 8.0
				pts.append(c + Vector2(cos(ang) * 50.0 * dir, sin(ang) * 62.0))
			for i in 9:
				var ang := 1.1 - 2.2 * i / 8.0
				pts.append(c + Vector2(cos(ang) * 32.0 * dir - dir * 4.0, sin(ang) * 46.0))
			draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.55 * a))
			var core := PackedVector2Array()
			for i in 9:
				var ang := -1.0 + 2.0 * i / 8.0
				core.append(c + Vector2(cos(ang) * 46.0 * dir, sin(ang) * 56.0) + (Vector2(randf_range(-3, 3), randf_range(-3, 3)) if kind == "voltslash" else Vector2.ZERO))
			draw_polyline(core, Color(1.0, 1.0, 1.0, a), 5.0)
		"firemissile":
			# from the player's design: a missile wrapped in fire, yellow-hot at the nose,
			# red at the edges, with a roaring flame tail behind
			var ms := age * 40.0 + seed_
			var tail := c + Vector2(-dir * 22.0, 0.0)
			for i in 3:
				var fl := tail + Vector2(-dir * (10.0 + i * 12.0), sin(ms + i) * 3.0)
				draw_circle(fl, 11.0 - i * 3.0 + randf() * 2.0, Color(1.0, 0.25 + i * 0.2, 0.05, 0.85 - i * 0.2))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-dir * 20.0, -9.0), c + Vector2(dir * 8.0, -9.0),
				c + Vector2(dir * 22.0, 0.0), c + Vector2(dir * 8.0, 9.0), c + Vector2(-dir * 20.0, 9.0)]), Color("c81e0a"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-dir * 16.0, -6.0), c + Vector2(dir * 6.0, -6.0),
				c + Vector2(dir * 17.0, 0.0), c + Vector2(dir * 6.0, 6.0), c + Vector2(-dir * 16.0, 6.0)]), Color("ff8a1a"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-dir * 6.0, -3.0), c + Vector2(dir * 5.0, -3.0),
				c + Vector2(dir * 12.0, 0.0), c + Vector2(dir * 5.0, 3.0), c + Vector2(-dir * 6.0, 3.0)]), Color("ffe066"))
			for i in 3:   # flames licking off the top
				var fx := c + Vector2(dir * (-12.0 + i * 8.0), -8.0)
				var h := 7.0 + 4.0 * sin(ms * 1.3 + i * 2.0)
				draw_colored_polygon(PackedVector2Array([fx + Vector2(-3.0, 0.0), fx + Vector2(-dir * 3.0, -h), fx + Vector2(3.0, 0.0)]),
					Color(1.0, 0.55, 0.1, 0.9))
		"dreadbeam":
			_draw_dreadbeam(c, t)
		"blazebeam":
			_draw_blazelance(c, t)
		"riftlance":
			_draw_riftlance(c, t)
		"fireslash":
			_draw_fireslash(c, t)
		"slash":
			# a glowing crescent that fades as it slows down
			var a := 1.0 - t * 0.7
			var pts := PackedVector2Array()
			for i in 9:
				var ang := -1.1 + 2.2 * i / 8.0
				pts.append(c + Vector2(cos(ang) * 46.0 * dir, sin(ang) * 58.0))
			for i in 9:
				var ang := 1.1 - 2.2 * i / 8.0
				pts.append(c + Vector2(cos(ang) * 30.0 * dir - dir * 4.0, sin(ang) * 44.0))
			draw_colored_polygon(pts, Color(1.0, 0.29, 0.54, 0.55 * a))
			var core := PackedVector2Array()
			for i in 9:
				var ang := -1.0 + 2.0 * i / 8.0
				core.append(c + Vector2(cos(ang) * 42.0 * dir, sin(ang) * 52.0))
			draw_polyline(core, Color(1.0, 0.9, 0.95, a), 5.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if floor_aim:
		_draw_floor_shadow()
	else:
		draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 10.0, 3.0, 10), Color(0.0, 0.0, 0.0, 0.2))


## FREE AIM: the shot's shadow on the arena floor, right under it. This is the spot the game judges (mechs and cover
## are hit where the SHADOW meets them, whatever height the bolt is drawn at), so every kind of shot has one (the
## painted kinds had none at all). A plain, solid black shadow (the parent, 2026-12-20, after playing: "opaque,
## uncoloured shadows, not coloured like the shot itself"). Not before the shot has left the muzzle.
func _draw_floor_shadow() -> void:
	if travelled < start_back:
		return
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 24.0, 8.0, 14), Color(0.0, 0.0, 0.0, 1.0))


## How high a shot can be and still hit this robot (its head height, roomy).
## A robot can say otherwise with hit_top() (flying robots later).
func _top_of(e) -> float:
	if e.has_method("hit_top"):
		return e.hit_top()
	return 200.0 * e.stats.size


## One pulse of the Inferno Beam. Each pulse draws the beam back towards the gun, so
## the pulses overlap into one solid, wobbling river of lava: a dark red glow, molten
## orange, a yellow core and a white-hot centre, with lumps of glowing crust in it.
## The Inferno Beam's fire, drawn like the player's design: a wide fan of flame that
## spreads out the further it goes, a yellow core, red streaks and dark smoky
## wisps. The pulses join up into one cone. (It still only hits its own lane.)
func _draw_lava(c: Vector2, t: float) -> void:
	var back := _tail(k.beam)
	var a := 1.0 - t * 0.45
	var head_d := age * speed            # how far the head is from the gun
	var tail_d := maxf(head_d - back, 0.0)
	var end := c - Vector2(dir * back, 0.0)
	var hw_head := minf(8.0 + head_d * 0.11, 80.0)
	var hw_tail := minf(8.0 + tail_d * 0.11, 80.0)
	var wob := sin(seed_ * 3.0 + age * 40.0)
	for layer in 3:
		var f: float = [1.0, 0.7, 0.38][layer]
		var col: Color = [Color(0.78, 0.1, 0.04, 0.42 * a), Color(1.0, 0.45, 0.08, 0.7 * a), Color(1.0, 0.9, 0.35, 0.95 * a)][layer]
		var w0 := hw_tail * f
		var w1 := hw_head * f * (1.0 + wob * 0.08)
		draw_colored_polygon(PackedVector2Array([end + Vector2(0.0, -w0), c + Vector2(0.0, -w1), c + Vector2(dir * w1 * 0.5, 0.0),
			c + Vector2(0.0, w1), end + Vector2(0.0, w0)]), col)
	# red streaks and dark wisps running along the fire
	for i in 5:
		var off := (float(i) / 4.0 - 0.5) * 1.7
		var pts := PackedVector2Array()
		for j in 7:
			var g := float(j) / 6.0
			var x := lerpf(end.x, c.x, g)
			var w := lerpf(hw_tail, hw_head, g)
			pts.append(Vector2(x, off * w + sin(seed_ * (i + 2) + x * 0.06 + age * 35.0) * 4.0))
		var dark := i == 1 or i == 3
		draw_polyline(pts, Color(0.25, 0.08, 0.06, 0.45 * a) if dark else Color(0.85, 0.1, 0.05, 0.8 * a), 2.0 if dark else 3.0)
	# sparks thrown off the edges
	for i in 3:
		var f := fmod(seed_ * (i + 1) * 0.37, 1.0)
		var w := lerpf(hw_tail, hw_head, f)
		var p := end.lerp(c, f) + Vector2(0.0, (1.0 if i % 2 == 0 else -1.0) * (w + 6.0))
		draw_circle(p, 3.0, Color(1.0, 0.75, 0.2, a))


## The Void Warper's stream, from the player's drawing: wavy pink and purple strands of
## dark energy twisting round each other, with grey crackles down the middle, spreading
## wider the further they get from the gun. The waves are worked out from the distance to
## the gun, so the pieces fired one after another join up into one long stream.
func _draw_void(c: Vector2, t: float) -> void:
	var back := _tail(k.beam)
	var a := 1.0 - t * 0.5
	var head_d := age * speed
	var ms := Time.get_ticks_msec() * 0.001
	var n := 9
	var s0 := PackedVector2Array()
	var s1 := PackedVector2Array()
	var s2 := PackedVector2Array()
	var glow := PackedVector2Array()
	for j in n:
		var g := float(j) / float(n - 1)
		var d := head_d - back + g * back          # this point's distance from the gun
		var amp := minf(6.0 + d * 0.045, 34.0)
		var x := c.x - dir * (back - g * back)
		var ph := d * 0.05 - ms * 14.0
		s0.append(Vector2(x, sin(ph) * amp))
		s1.append(Vector2(x, -sin(ph + 0.6) * amp))
		s2.append(Vector2(x, sin(d * 0.21 + ms * 31.0) * amp * 0.3 + randf_range(-3.0, 3.0)))
		glow.append(Vector2(x, 0.0))
	var w_glow := minf(10.0 + head_d * 0.05, 40.0)
	draw_polyline(glow, Color(0.6, 0.15, 0.9, 0.22 * a), w_glow * 2.0)
	draw_polyline(s0, Color(1.0, 0.29, 0.88, 0.45 * a), 7.0)
	draw_polyline(s1, Color(0.6, 0.23, 1.0, 0.45 * a), 7.0)
	draw_polyline(s0, Color(1.0, 0.45, 0.92, a), 3.0)
	draw_polyline(s1, Color(0.7, 0.35, 1.0, a), 3.0)
	draw_polyline(s2, Color(0.72, 0.7, 0.76, 0.85 * a), 2.0)
	draw_circle(c, 5.0, Color(1.0, 0.85, 1.0, a))


## The Thunderstrike bolt: a thick jagged yellow-white lightning bolt (glow, then core), re-rolled 30 times a second, with a
## white-hot head. Its tail never reaches back behind the muzzle tip (_tail).
func _draw_thunderbolt(c: Vector2, t: float) -> void:
	var back := _tail(THUNDER_TAIL)     # all the way back to the muzzle
	var pts := PackedVector2Array()
	var n := clampi(int(back / 36.0), 4, 40)
	var frame := int(age * 30.0)
	for i in n + 1:
		var u := float(i) / n
		var p := c - Vector2(dir * back * u, 0.0)
		if i > 0:
			p.y += sin(seed_ * 13.0 + frame * 2.3 + i * 2.1) * 13.0 * minf(1.0, u * 4.0)
		pts.append(p)
	draw_polyline(pts, Color(1.0, 0.7, 0.15, 0.32), 30.0)
	draw_polyline(pts, Color(1.0, 0.9, 0.35, 0.9), 14.0)
	draw_polyline(pts, Color(1.0, 1.0, 0.9), 5.0)
	# a small fork off the middle
	var mid: Vector2 = pts[n / 2]
	draw_line(mid, mid + Vector2(-dir * 24.0, -sin(seed_ * 7.0 + frame) * 22.0 - 14.0), Color(1.0, 0.95, 0.5, 0.9), 3.0)
	draw_circle(c, 11.0, Color(1.0, 0.95, 0.6, 0.55))
	draw_circle(c, 5.5, Color.WHITE)


## The Glacier Fang's frost lance: a long crystal shard of ice, white at the core and
## pale blue at the edges, trailing a ribbon of frost and glittering flecks.
func _draw_frostlance(c: Vector2, t: float) -> void:
	var a := 1.0 - t * 0.4
	var back := _tail(180.0)
	# frost ribbon behind it
	draw_line(c, c - Vector2(dir * back, 0.0), Color(0.62, 0.86, 1.0, 0.3 * a), 18.0)
	draw_line(c, c - Vector2(dir * back * 0.7, 0.0), Color(0.88, 0.97, 1.0, 0.55 * a), 6.0)
	for i in 4:
		var p := c - Vector2(dir * (back * (0.2 + i * 0.2)), sin(seed_ + i * 1.7 + age * 20.0) * 9.0)
		draw_rect(Rect2(p - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(1, 1, 1, 0.8 * a))
	# the crystal: a long diamond with a facet line
	var shard := PackedVector2Array([c + Vector2(dir * 30.0, 0.0), c + Vector2(dir * 4.0, -9.0),
		c + Vector2(-dir * 34.0, -4.0), c + Vector2(-dir * 40.0, 0.0), c + Vector2(-dir * 34.0, 4.0), c + Vector2(dir * 4.0, 9.0)])
	draw_circle(c, 22.0, Color(0.6, 0.85, 1.0, 0.25 * a))
	draw_colored_polygon(shard, Color("6fb8ff"))
	var inner := PackedVector2Array([c + Vector2(dir * 24.0, 0.0), c + Vector2(dir * 3.0, -5.0),
		c + Vector2(-dir * 30.0, -1.0), c + Vector2(dir * 3.0, 3.0)])
	draw_colored_polygon(inner, Color("dff6ff"))
	draw_line(c + Vector2(dir * 26.0, 0.0), c - Vector2(dir * 30.0, 0.0), Color.WHITE, 2.0)


## The Inferno Blade's flame crescent: a curved wall of fire, yellow in the middle,
## orange then red at the edges, with flame tongues licking up off it.
func _draw_fireslash(c: Vector2, t: float) -> void:
	var a := 1.0 - t * 0.7
	for layer in 3:
		var col: Color = [Color(0.85, 0.12, 0.05, 0.6 * a), Color(1.0, 0.5, 0.1, 0.85 * a), Color(1.0, 0.88, 0.3, a)][layer]
		var outer: float = [56.0, 48.0, 40.0][layer]
		var inner: float = [30.0, 34.0, 36.0][layer]
		var pts := PackedVector2Array()
		for i in 9:
			var ang := -1.1 + 2.2 * i / 8.0
			pts.append(c + Vector2(cos(ang) * outer * 0.8 * dir, sin(ang) * outer))
		for i in 9:
			var ang := 1.1 - 2.2 * i / 8.0
			pts.append(c + Vector2(cos(ang) * inner * 0.7 * dir - dir * 4.0, sin(ang) * inner * 1.1))
		draw_colored_polygon(pts, col)
	# flame tongues rising off the front edge
	for i in 6:
		var ang := -0.9 + 1.8 * i / 5.0
		var p := c + Vector2(cos(ang) * 44.0 * dir, sin(ang) * 54.0)
		var h := 16.0 + 10.0 * sin(age * 30.0 + i * 1.7)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-5.0, 0.0), p + Vector2(dir * 4.0, -h), p + Vector2(5.0, 0.0)]),
			Color(1.0, 0.35 + 0.1 * (i % 2), 0.08, 0.8 * a))


## Dreadferno's DREAD BEAM: a thick, straight beam of fire, a dark red glow round an
## orange river, a yellow core and a white-hot centre, with flame licks off its edges.
## The pulses overlap into one beam that keeps roaring while the special lasts.
func _draw_dreadbeam(c: Vector2, t: float) -> void:
	var back := _tail(k.beam)
	var end := c - Vector2(dir * back, 0.0)
	var a := 1.0 - t * 0.3
	var wob := sin(seed_ * 3.0 + age * 50.0)
	for layer in 4:
		var hw: float = [34.0, 25.0, 15.0, 6.0][layer] * (1.0 + wob * 0.06) * (1.35 if kind == "blazebeam" else 1.0)
		var col: Color = [Color(0.7, 0.06, 0.04, 0.45 * a), Color(1.0, 0.4, 0.08, 0.8 * a),
			Color(1.0, 0.85, 0.3, 0.95 * a), Color(1.0, 1.0, 0.9, a)][layer]
		draw_rect(Rect2(Vector2(minf(end.x, c.x), c.y - hw), Vector2(absf(c.x - end.x), hw * 2.0)), col)
		draw_circle(c, hw, col)
	for i in 4:
		var f := fmod(seed_ * (i + 1) * 0.29 + age * 3.0, 1.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		var p := end.lerp(c, f) + Vector2(0.0, side * 30.0)
		var h := 10.0 + 8.0 * sin(age * 40.0 + i)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-8.0, 0.0), p + Vector2(-dir * 10.0, side * h), p + Vector2(8.0, 0.0)]),
			Color(1.0, 0.45, 0.1, 0.8 * a))


## How far the Blaze Lance reaches from the jaws: the full width of the screen in game units.
static func lance_reach(game) -> float:
	if game.get("pvp") == true:
		return Cfg.stage_width + 80.0
	return game.get_viewport_rect().size.x / maxf(game.view_zoom_to, 0.1) + 80.0


## Dreadblaze's BLAZE LANCE (2026-12-16, concept 17): a beam as thick as its head, drawn from the textured strip
## in flame_art.gd (the parent asked for PixelLab-like texture, not flat bands). The strip is laid along the
## street in step with the road and scrolled away from the jaws, so the overlapping pulses make one beam.
## A spiral of hotter fire winds round it, embers shed off it and rift lightning crackles above.
func _draw_blazelance(c: Vector2, t: float) -> void:
	var back := _tail(k.beam)
	var x0 := minf(c.x - dir * back, c.x)
	var len := back
	if len < 4.0:
		return
	var tex: Texture2D = FlameArt.beam()
	var now := Time.get_ticks_msec() * 0.001
	var a := 1.0 - t * 0.2
	var u := (position.x + x0) * 0.5 - dir * now * 420.0
	draw_rect(Rect2(x0, c.y - 78.0, len, 156.0), Color(1.0, 0.3, 0.05, 0.12 * a))
	draw_texture_rect_region(tex, Rect2(x0, c.y - FlameArt.BEAM_H, len, FlameArt.BEAM_H * 2.0), Rect2(u, 0.0, len * 0.5, FlameArt.BEAM_H), Color(1.0, 1.0, 1.0, a))
	# the spiral: square sparks winding round the beam, bright in front and dark red behind
	var wx0 := position.x + x0
	var first := int(ceil(wx0 / 28.0))
	for i in int(len / 28.0):
		var wx := (first + i) * 28.0
		var ph := wx * 0.02 - dir * now * 9.0
		var p := Vector2(wx - position.x, c.y + sin(ph) * 46.0)
		if cos(ph) > 0.0:
			draw_rect(Rect2(p - Vector2(6.0, 6.0), Vector2(12.0, 12.0)), Color(1.0, 0.98, 0.82, a))
			draw_rect(Rect2(p + Vector2(-dir * 18.0 - 4.0, -2.0), Vector2(8.0, 4.0)), Color(1.0, 0.78, 0.3, a))
		else:
			draw_rect(Rect2(p - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color(0.84, 0.24, 0.06, a))
	for i in 3:        # embers shed off the beam
		var f := fmod(seed_ * (i + 1) * 0.37 + age * 2.0, 1.0)
		var side := 1.0 if (i + int(seed_ * 10.0)) % 2 == 0 else -1.0
		var e := Vector2(x0 + len * f, c.y + side * (70.0 + 40.0 * fmod(seed_ * (i + 3), 1.0)))
		draw_rect(Rect2(e, Vector2(4.0, 4.0)), [Color("ffdc6e"), Color("ff8c1e"), Color("961e0c")][i])
	# purple rift lightning crackling above the beam (Dreadblaze is Dreadferno evolved)
	var flick := int(age * 30.0 + seed_ * 10.0)
	if flick % 3 != 0 and len > 80.0:
		var pts := PackedVector2Array()
		var steps := maxi(int(len / 40.0), 2)
		for i in steps + 1:
			pts.append(Vector2(x0 + len * i / steps, c.y - 92.0 - absf(sin(float(flick * 13 + i * 7) * 1.7 + seed_)) * 26.0))
		draw_polyline(pts, Color(0.6, 0.15, 1.0, 0.4 * a), 7.0)
		draw_polyline(pts, Color(0.85, 0.5, 1.0, 0.95 * a), 3.0)


## The Nuclear Cannon's shot: a glowing green core in a red rim (like the core on the
## designer's drawing), pulsing, with a green glow streaming out behind it.
func _draw_nuke(c: Vector2, s: float = 1.0) -> void:
	var pulse := (1.0 + 0.15 * sin(age * 40.0)) * s
	draw_line(c, c - Vector2(dir * 70.0 * s, 0.0), Color(0.45, 1.0, 0.35, 0.3), 26.0 * s)
	draw_line(c, c - Vector2(dir * 40.0 * s, 0.0), Color(0.8, 1.0, 0.6, 0.5), 12.0 * s)
	draw_circle(c, 24.0 * pulse, Color(0.45, 1.0, 0.35, 0.3))
	draw_circle(c, 16.0 * pulse, Color("d6362f"))
	draw_circle(c, 13.0 * pulse, Color("5aff4a"))
	draw_circle(c + Vector2(dir * 2.0, -2.0), 7.0 * pulse, Color("f4ffb0"))
	draw_circle(c + Vector2(dir * 3.0, -3.0), 3.0 * s, Color.WHITE)


## The PixelLab Dreadferno's DREAD BEAM, the RIFT LANCE (the user picked concept A, 2026-12-13,
## tools/pixellab/dreadferno/beamA.png): a white-hot core in a thick orange and red flame sheath with ragged flame
## edges, and purple rift lightning crackling along both sides. Like the Dread Beam, each pulse draws the beam back
## to the mouth and the pulses overlap into one solid beam (the energy ball at the mouth is player._draw_rift_ball).
func _draw_riftlance(c: Vector2, t: float) -> void:
	var back := _tail(k.beam)
	var end := c - Vector2(dir * back, 0.0)
	var x0 := minf(end.x, c.x)
	var len := absf(c.x - end.x)
	var a := 1.0 - t * 0.25
	var wob := sin(seed_ * 3.0 + age * 55.0)
	for layer in 5:     # glow, red sheath, orange, yellow, white core
		var hw: float = [44.0, 30.0, 21.0, 12.0, 5.0][layer] * (1.0 + wob * 0.05)
		var col: Color = [Color(0.75, 0.05, 0.08, 0.3 * a), Color(0.9, 0.12, 0.06, 0.85 * a), Color(1.0, 0.45, 0.08, 0.95 * a),
			Color(1.0, 0.85, 0.3, a), Color(1.0, 1.0, 0.95, a)][layer]
		draw_rect(Rect2(Vector2(x0, c.y - hw), Vector2(len, hw * 2.0)), col)
	# ragged flame licks off the red sheath, top and bottom
	var n := int(len / 26.0)
	for i in n:
		var px := x0 + (i + 0.5) * len / maxf(n, 1)
		for side in [-1.0, 1.0]:
			var h := 8.0 + 9.0 * absf(sin(seed_ * 7.0 + px * 0.05 + age * 60.0 * side))
			var b := Vector2(px, c.y + side * 28.0)
			draw_colored_polygon(PackedVector2Array([b + Vector2(-9.0, 0.0), b + Vector2(-dir * 8.0, side * h), b + Vector2(9.0, 0.0)]),
				Color(1.0, 0.3 + 0.25 * absf(wob), 0.06, 0.85 * a))
	# purple rift lightning: a jagged bolt along each side that re-forms every few frames
	var flick := int(age * 30.0 + seed_ * 10.0)
	for side in [-1.0, 1.0]:
		if (flick + int(side)) % 3 == 0:
			continue
		var pts := PackedVector2Array()
		var steps := maxi(int(len / 34.0), 2)
		for i in steps + 1:
			var px := x0 + len * i / steps
			var j := sin(float(flick * 13 + i * 7) * 1.7 + seed_) * 22.0
			pts.append(Vector2(px, c.y + side * (40.0 + j)))
		draw_polyline(pts, Color(0.6, 0.15, 1.0, 0.45 * a), 9.0)
		draw_polyline(pts, Color(0.8, 0.4, 1.0, 0.95 * a), 4.0)
		draw_polyline(pts, Color(1.0, 0.85, 1.0, a), 1.5)
		var fork: Vector2 = pts[pts.size() / 2]     # a little branch off the middle
		draw_line(fork, fork + Vector2(dir * 14.0, side * 18.0), Color(0.75, 0.3, 1.0, 0.8 * a), 3.0)
	# the newest pulse still reaches the jaws: the energy ball blazing at the mouth, over the beam
	if back < k.beam:
		var m := c - Vector2(dir * back, 0.0)
		var r := 22.0 + 3.0 * sin(age * 70.0 + seed_)
		draw_circle(m, r * 1.6, Color(1.0, 0.35, 0.08, 0.3))
		draw_circle(m, r * 1.2, Color(1.0, 0.6, 0.15, 0.75))
		draw_circle(m, r, Color(1.0, 0.88, 0.4))
		draw_circle(m, r * 0.6, Color(1.0, 1.0, 0.95))
