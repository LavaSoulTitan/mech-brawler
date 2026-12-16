extends Node2D
## The player's mech: movement, jumping, the punch combo, guns and the special.
## Which mech it is (Rustback, Sparrow-X...) comes from mech_id; its stats are in
## mechs.gd and its sprite sheet in art/ (see sprite_defs.gd).
##
## position.x = how far along the street, position.y = which lane (depth).
## `height` is how far off the ground the mech is while jumping, so the shadow
## stays on the ground and the body rises above it.

signal health_changed(hp: int, max_hp: int)
signal died
signal energy_changed(energy: int, max_energy: int)
signal landed(fall_speed: float)   # a heavy landing (main.gd shakes the screen)
signal weapon_changed              # gun, ammo, heat or melee weapon changed (for the HUD)

const Cfg = preload("res://scripts/config.gd")
const Sprites = preload("res://scripts/sprites.gd")
const Mechs = preload("res://scripts/mechs.gd")
const Weapons = preload("res://scripts/weapons.gd")
const SpecialFx = preload("res://scripts/special_fx.gd")
const SpecialArt = preload("res://scripts/special_art.gd")
const ShieldArt = preload("res://scripts/shield_art.gd")
const RockArt = preload("res://scripts/rock_art.gd")
const IceArt = preload("res://scripts/ice_art.gd")
const FlameArt = preload("res://scripts/flame_art.gd")
const Floater = preload("res://scripts/floater.gd")

const BASE_SPEED_X := 300.0
const BASE_SPEED_Y := 180.0
const GRAVITY := 2600.0
const BASE_JUMP := 820.0

const MAX_ENERGY := 100
const STOMP_SPEED := 300.0    # land on a prop faster than this and it takes damage
const HURT_TIME := 0.3        # how long the mech is stunned after being hit
const INVULN_TIME := 0.9      # how long it blinks and can't be hit again
const COMBO_WINDOW := 0.35    # time after a punch ends to press again and keep the combo going

## The 3-hit combo: two quick jabs, then a big finisher that knocks enemies down.
## time = how long the move lasts, hit_at = when the fist connects.
const COMBO := [
	{"time": 0.24, "hit_at": 0.08, "damage": 1, "reach": 125.0, "knockdown": false},
	{"time": 0.24, "hit_at": 0.08, "damage": 1, "reach": 125.0, "knockdown": false},
	{"time": 0.42, "hit_at": 0.15, "damage": 2, "reach": 145.0, "knockdown": true},
]

## Dreadferno (a creature): its fire breath "gun", where its mouth is (from the feet, x
## forward, y up; its sprite is not scaled, so neither is this), how long its claw hits
## burn, and how long the Dread Beam charges and roars.
const CREATURE_BREATH := "dread_breath"
const MOUTH := Vector2(150.0, 194.0)
const CLAW_BURN := 2.0
const BEAM_CHARGE := 0.5
const BEAM_TIME := 1.6
const BEAM_RATE := 0.05
const BLAZE_BEAM_LONGER := 1.5   # Dreadblaze (Dreadferno evolved): its beam roars this much longer
## Shivertail's frost claws freeze a robot this often (chance per hit), and chill it anyway.
const CLAW_FREEZE_ODDS := 0.25
const CLAW_FREEZE := 1.5

## Heat lost per second (every gun cools, even when put away), and how much faster an
## overheated gun cools (100 heat in about 1.5 s; it used to take 2.5 s). Weapons.GUNS heat
## values were tuned with these so a gun fires about 2.5x as long before overheating.
const AIM_SNAP := 6.0   # degrees: aim this close to one of the 8 directions clicks onto it
const BREATH_LOW := 60.0     # degrees below level: the lowest a PixelLab creature (Dreadferno) aims its breath
const COOL_RATE := 55.0
const OVERHEAT_COOL := 1.2
const STREET_AMMO := {"spread": 30, "rocket": 6}   # a street gun's ammo (no street guns are placed now)
# Where a gun is carried (sizes for a size-1 mech; x forward, y up from the feet).
#   "shoulder": the gun sits on a mount on top of the shoulder, turns to the aim direction, and
#               the arms stay free for punching. pivot = where it turns (moved back over the
#               shoulder on 2026-12-10, it used to perch in front of the head). The gun sits
#               across the pivot: LOOK_BARREL = pivot to muzzle for each gun picture.
#   "hand":     the older look: the forearm opens into the gun (gun poses "shoot_*"), always
#               level. muzzle = where shots come out.
const GUN_MOUNTS := {
	"shoulder": {"pivot": Vector2(-8.0, 124.0), "barrel": 40.0, "arm_pose": false},
	"hand": {"muzzle": Vector2(96.0, 108.0), "arm_pose": true},
}
## How far the muzzle is in front of the shoulder pivot for each gun picture (before
## scaling), so the middle of every gun sits over the shoulder.
const LOOK_BARREL := {"rifle": 40.0, "spread": 40.0, "rocket": 56.0, "tank": 44.0, "tube": 36.0,
	"twin": 34.0, "dish": 32.0, "fusion": 62.0, "rack": 56.0, "void": 52.0, "fang": 50.0, "nuke": 54.0}
## Guns drawn from a PixelLab picture (tools/pixellab/guns, packed into art/ by tools/pack_pixellab.gd)
## instead of shapes in code. pivot = the picture pixel the gun turns around (the grey mount block under the
## gun, pinned by the designer 2026-12-16; it can sit below the barrel line), muzzle = where shots come out,
## shift = how far the pivot sits from the mech's mount point (game units; 0 now: the mount points are pinned
## on each mech, sprite_defs gun_pivot + mount_off). core = the picture pixel a glow effect is drawn on, if not the pivot.
const GUN_ART := {
	"blaster": {"tex": "res://art/gun_blaster.png", "pivot": Vector2(15, 24), "muzzle": Vector2(59.0, 12.5),
		"shift": Vector2(0.0, 0.0)},
	# the designer's Void Warper, redrawn with PixelLab (design 3: a void core in a ring of spikes, a long violet barrel);
	# the pivot is the core, so _draw_void_art_fx swirls over it
	"void_warper": {"tex": "res://art/gun_void_warper.png", "pivot": Vector2(17, 26), "muzzle": Vector2(79.0, 15.0),
		"shift": Vector2(0.0, 0.0), "core": Vector2(18.0, 15.0)},
	# the designer's Nuclear Cannon, redrawn with PixelLab (concept B4: a siege mortar with a round radiation
	# window and a red-rimmed green muzzle); the pivot is the window, so _draw_nuke_art_fx glows over it
	"nuke_cannon": {"tex": "res://art/gun_nuke_cannon.png", "pivot": Vector2(27, 34), "muzzle": Vector2(84.0, 23.0),
		"shift": Vector2(0.0, 0.0), "core": Vector2(28.0, 23.0)},
	# Spread Blaster, Rocket Launcher and Glacier Fang redrawn with PixelLab (pictures in tools/pixellab/guns, concepts in docs/concepts/remaining_weapons)
	"spread": {"tex": "res://art/gun_spread.png", "pivot": Vector2(14.5, 23), "muzzle": Vector2(65.5, 13.5),
		"shift": Vector2(0.0, 0.0)},
	"rocket": {"tex": "res://art/gun_rocket.png", "pivot": Vector2(18.5, 15.5), "muzzle": Vector2(48.5, 6.0),
		"shift": Vector2(0.0, 0.0)},
	# the Inferno Rack: black launcher, rear ammo drum, forked two-prong muzzle round a flame missile (the designer picked "A" of round 6)
	"inferno_rack": {"tex": "res://art/gun_inferno_rack.png", "pivot": Vector2(41.5, 31), "muzzle": Vector2(82.5, 16.0),
		"shift": Vector2(0.0, 0.0)},
	"rapid": {"tex": "res://art/gun_rapid.png", "pivot": Vector2(31, 24), "muzzle": Vector2(62.5, 7.0),
		"shift": Vector2(0.0, 0.0)},
	# Storm Coil, Rail Gun and Inferno Cannon redrawn with PixelLab (designer picked Storm 3, Rail 2, Cannon 2 of round 7)
	"storm": {"tex": "res://art/gun_storm.png", "pivot": Vector2(34, 23.5), "muzzle": Vector2(63.5, 12.0),
		"shift": Vector2(0.0, 0.0)},
	"railgun": {"tex": "res://art/gun_railgun.png", "pivot": Vector2(29, 22), "muzzle": Vector2(77.5, 8.0),
		"shift": Vector2(0.0, 0.0)},
	"inferno": {"tex": "res://art/gun_inferno.png", "pivot": Vector2(23, 18.5), "muzzle": Vector2(64.5, 11.0),
		"shift": Vector2(0.0, 0.0)},
	# Rocket Pod and Swarm Missiles redrawn with PixelLab (designer picked Pod 2 and Swarm 3 of round 8; Swarm 3 was drawn facing left and is flipped)
	"rocket_pod": {"tex": "res://art/gun_rocket_pod.png", "pivot": Vector2(21.5, 22), "muzzle": Vector2(42.5, 10.0),
		"shift": Vector2(0.0, 0.0)},
	"swarm": {"tex": "res://art/gun_swarm.png", "pivot": Vector2(50.5, 21.5), "muzzle": Vector2(81.5, 10.0),
		"shift": Vector2(0.0, 0.0)},
	# Plasma Lance, Laser Rifle and Inferno Beam redrawn with PixelLab (designer: "go with your suggestions" = Plasma 3, Laser 3, Beam 1 of round 9)
	"plasma": {"tex": "res://art/gun_plasma.png", "pivot": Vector2(24, 20.5), "muzzle": Vector2(75.5, 7.0),
		"shift": Vector2(0.0, 0.0)},
	"laser": {"tex": "res://art/gun_laser.png", "pivot": Vector2(15, 18), "muzzle": Vector2(56.5, 10.0),
		"shift": Vector2(0.0, 0.0)},
	"inferno_beam": {"tex": "res://art/gun_inferno_beam.png", "pivot": Vector2(29.5, 29.5), "muzzle": Vector2(72.5, 15.0),
		"shift": Vector2(0.0, 0.0)},
	"shotgun": {"tex": "res://art/gun_shotgun.png", "pivot": Vector2(8.5, 18), "muzzle": Vector2(46.5, 11.0),
		"shift": Vector2(0.0, 0.0)},
	# Twin Blaster (Twin 1, drawn facing left so flipped) and Machine Gun (concept 3) redrawn with PixelLab (round 10)
	"twin": {"tex": "res://art/gun_twin.png", "pivot": Vector2(15.5, 20.5), "muzzle": Vector2(55.5, 11.0),
		"shift": Vector2(0.0, 0.0)},
	"machine_gun": {"tex": "res://art/gun_machine_gun.png", "pivot": Vector2(30.5, 24), "muzzle": Vector2(74.5, 11.0),
		"shift": Vector2(0.0, 0.0)},
	# Flamethrower (Flame 1), Grenade Launcher (Grenade 2), Scatter Cannon (Scatter 1) redrawn with PixelLab (round 12)
	"flamethrower": {"tex": "res://art/gun_flamethrower.png", "pivot": Vector2(29.5, 26.5), "muzzle": Vector2(62.5, 13.0),
		"shift": Vector2(0.0, 0.0)},
	"grenade": {"tex": "res://art/gun_grenade.png", "pivot": Vector2(41.5, 22.5), "muzzle": Vector2(72.5, 10.0),
		"shift": Vector2(0.0, 0.0)},
	"scatter": {"tex": "res://art/gun_scatter.png", "pivot": Vector2(28.5, 34.5), "muzzle": Vector2(79.5, 15.0),
		"shift": Vector2(0.0, 0.0)},
	# Frost Sprayer (Frost 2), Acid Spitter (Acid 1), Saw Launcher (Saw 1), Sonic Boomer (Sonic 1 flipped) redrawn with PixelLab (round 13)
	"frost": {"tex": "res://art/gun_frost.png", "pivot": Vector2(40.5, 20), "muzzle": Vector2(80.5, 10.0),
		"shift": Vector2(0.0, 0.0)},
	"acid": {"tex": "res://art/gun_acid.png", "pivot": Vector2(22, 28), "muzzle": Vector2(59.5, 18.0),
		"shift": Vector2(0.0, 0.0)},
	"saw": {"tex": "res://art/gun_saw.png", "pivot": Vector2(25, 13), "muzzle": Vector2(60.5, 7.0),
		"shift": Vector2(0.0, 0.0)},
	"sonic": {"tex": "res://art/gun_sonic.png", "pivot": Vector2(26.5, 29), "muzzle": Vector2(68.5, 14.0),
		"shift": Vector2(0.0, 0.0)},
	"glacier_fang": {"tex": "res://art/gun_glacier_fang.png", "pivot": Vector2(12.5, 23.5), "muzzle": Vector2(81.5, 14.5),
		"shift": Vector2(0.0, 0.0)},
}
static var _gun_tex := {}
## Melee weapons that fit a socket on the end of the forearm (the new PixelLab mechs): the picture's
## socket pixel goes on the fist, turned the way the forearm points, in every frame. The fist's place
## per frame comes from art/<sheet>_sockets.json (tools/pack_pixellab.gd); sheets without one use the
## older swing drawing.
const MELEE_ART := {
	"shock_baton": {"tex": "res://art/melee_shock_baton.png", "socket": Vector2(2.0, 16.0), "tip": 61.0},
	# "combo" = the arm moves used for the 3 hits, "angles" = the weapon's own angle (radians, + = down and
	# forward) in the 3 frames of each hit: a hammer is swung up and smashed down, never prodded forward
	"quake_hammer": {"tex": "res://art/melee_quake_hammer.png", "socket": Vector2(0.0, 18.0), "tip": 87.0, "pivot": Vector2(17.5, 18.0), "split": 13.0,
		"combo": ["wsmash", "wsmash", "wsmash"],
		"angles": [[-1.4, 0.4, 1.0], [-0.9, 0.35, 0.95], [-1.57, 0.3, 1.15]]},
	# teeth: [first x, last x, y] of the saw chain drawn (and spun in code) under the blade's bottom edge
	"buzz_cleaver": {"tex": "res://art/melee_buzz_cleaver.png", "socket": Vector2(1.0, 16.0), "tip": 61.0, "teeth": [24, 58, 19]},
	# the Riftcleaver: an olive cuff with orange bands, a short haft and a crescent blade of purple rift crystal (PixelLab concept A)
	"riftcleaver": {"tex": "res://art/melee_riftcleaver.png", "socket": Vector2(0.0, 21.5), "tip": 80.0},
	# "ball": the spiked ball is its own picture on a chain from "anchor": it hangs and sways, and flies out when you swing
	"wrecking_ball": {"tex": "res://art/melee_wrecking_ball.png", "socket": Vector2(0.0, 18.5), "tip": 66.0,
		"ball": "res://art/melee_wrecking_ball_ball.png", "ball_c": Vector2(17.0, 19.0), "anchor": Vector2(40.0, 18.0)},
	"pile_lance": {"tex": "res://art/melee_pile_lance.png", "socket": Vector2(2.0, 15.5), "tip": 88.0},
	"arc_saber": {"tex": "res://art/melee_arc_saber.png", "socket": Vector2(0.0, 17.5), "tip": 94.0},
	# the Torque Wrench: a socket cap with an orange ring, a green painted shaft and a grey steel open jaw
	"torque_wrench": {"tex": "res://art/melee_torque_wrench.png", "socket": Vector2(1.0, 15.0), "tip": 62.0},
	# the Inferno Blade (PixelLab, the designer's wavy flame-blade, longer than the other socket weapons)
	"inferno_blade": {"tex": "res://art/melee_inferno_blade.png", "socket": Vector2(0.0, 17.0), "tip": 94.0},
}
static var _melee_tex := {}
static var _sockets := {}
## The biggest guns sit this much higher on the shoulder.
const LOOK_LIFT := {"fusion": 14.0, "rack": 22.0, "rocket": 6.0, "void": 12.0, "fang": 14.0, "nuke": 14.0}
## Guns are drawn bigger the rarer they are (x the mech's size). Mythical ones are huge.
const GUN_SCALE := {"Starter": 1.12, "Common": 1.18, "Rare": 1.28, "Legendary": 1.38, "Mythical": 1.55}

# ---- which mech, and its stats (set from mechs.gd in setup())
var mech_id := "rustback"
var mech_name := "RUSTBACK"
var sheet := "rustback"
var size := 1.0
var speed_x := BASE_SPEED_X
var speed_y := BASE_SPEED_Y
var jump_speed := BASE_JUMP
var max_hp := 100
var power := 1.0
var special := "shockwave"
var can_double_jump := false
var revives_left := 0

var controls = null            # set by main.gd (the touch controls; player 1 only)
var auto_exit := false         # stage clear: walk off screen right, ignoring the controls

# ---- co-op (set by main.gd)
var pid := 0                   # 0 = player 1, 1 = player 2
var act := ""                  # input action prefix: "" for player 1, "p2_" for player 2
var tag := ""                  # "P1" / "P2" shown above the head in co-op ("" = none)
var tag_color := Color.WHITE
var respawn_in := 0.0          # co-op: seconds until a knocked-out mech comes back

# ---- guns: two slots chosen in the Hangar, plus a pickup gun that takes over until empty
var slots: Array = ["blaster", ""]
var active_slot := 0
var pickup_gun := ""           # spread / rocket from the street ("" = none)
var pickup_away := false       # the street gun is put away (SWAP / LB / RB): your own gun fires
var gun_ammo := 0
var heat := {}                 # gun id -> heat 0..100
var overheated := {}           # gun id -> true while cooling down from an overheat
var melee := ""                # equipped melee weapon (a key of Weapons.MELEE), "" = fists
var fire_cooldown := 0.0
var muzzle_flash := 0.0        # counts down while the muzzle flash shows
var flash_len := 0.06          # how long this flash lasts (Weapons.FEEL time)
var flash_feel: Dictionary = {}   # the FEEL row of the gun that fired last
var gun_kick := 0.0            # how far the barrel is slammed back right now (pixels)
var recoil := 0.0              # the whole body rocks back a little when a gun fires (pixels)
var squash := 0.0             # + squashed flat on landing, - stretched tall on take-off
var twin_side := 0             # twin guns flash from alternate barrels
var multi_hit_at := -1.0       # Buzz Cleaver: when the second bite of a swing lands
var melee_target = null        # melee aim assist: the robot this swing is going for
var melee_tilt := 0.0          # how far a melee weapon tilts towards it (radians, + = down)
# Attack mode: firing raises the gun and it stays out (idle, walking, jumping) until you
# punch; punching puts it away until you fire again.
var stance := "gun"            # "gun" or "melee"
var gun_mount := "shoulder"    # a key of GUN_MOUNTS (later maybe per mech, from mechs.gd)
# Aiming (twin-stick): the gun points along aim_dir (x along the street, y UP; length 1),
# separately from where the mech walks. When nothing aims, it points straight ahead.
var aim_dir := Vector2(1.0, 0.0)
var aiming := false             # true while the right stick / aim stick / arrows / right mouse aim
var mouse_aim := Vector2.ZERO   # set by main.gd while the right mouse button is held (screen direction)
var move_dir := Vector2.ZERO    # last movement input: punches and specials go this way

var facing := 1.0              # 1 = right, -1 = left
var height := 0.0
var vert_speed := 0.0
var air_jumps := 0
var floor_h := 0.0             # height of the ground under the mech (top of a prop, or 0)
var floor_prop = null          # the prop we're standing on, if any
var walk_phase := 0.0
var stride := 0.0
var moving := false

var hp := 100
var energy := 0
var dead := false
var hurt_timer := 0.0
var invuln_timer := 0.0
var knock_speed := 0.0

# ---- special ability state
var special_cooldown := 0.0
var shield_timer := 0.0        # Iron Wall / Shield Dome: nothing hurts the mech
var cloak_timer := 0.0         # Cloak: robots can't see it, punches do double damage
# Medic's LIFE DRAIN (special "life_drain"): DRAIN_TICKS pulses a second apart steal health from the nearest robots
var drain_ticks_left := 0
var drain_next := 0.0          # seconds until the next pulse
var drain_timer := 0.0         # how long the beams stay drawn
var drain_self := 0            # health the Medic has taken for itself in this use
var drain_targets: Array = []  # the robots the last pulse drained (beams are drawn to them)
var dash_timer := 0.0          # Air Dash in progress
# The redrawn specials (2026-12-16, special_art.gd / shield_art.gd):
var dash_ghosts: Array = []    # Afterburner Dash: where the ghost copies stand [x, y, height]
var ghost_fade := 0.0          # the ghosts linger this long after the dash
var shield_pop := 0.0          # Bulwark / Aegis: the shell snapping on
var shield_flash := 0.0        # the shell flares when it stops a hit
var decoy: Node2D = null       # Ghost Protocol: Specter's hologram
var scorch_timer := 0.0        # Eruption: the road is still burning
var scorch_tick := 0.0
var scorch_pos := Vector2.ZERO
const SHIELD_POP := 0.25
## How tall each redrawn mech stands, in game units (the effects are sized from it). Others: TALL x size.
const TALL := 225.0
const TALL_OF := {"leviathan": 320.0, "rifttitan": 370.0, "inferno": 245.0, "colossus": 340.0, "glacior": 330.0}
var inferno_charges := 0       # Inferno's FIRE WAVE uses left (Mechs.INFERNO_CHARGES when full)
var inferno_fuel := 0          # damage dealt with Inferno weapons towards the recharge
var inferno_glow := 0.0        # timer for the full-set flame embers and light
var dash_hits: Array = []

var attacking := false
var combo_step := 0            # which punch of the combo is playing: 0, 1 or 2
var attack_timer := 0.0        # counts up while a punch plays
var attack_hit_done := true
var queued_attack := false     # attack pressed during a punch: do the next one straight after
var combo_timer := 0.0         # time left to continue the combo

# ---- Riftborn kaiju (Dreadferno, mechs.gd "creature"): claws, fire breath, the Dread Beam
var creature := false
var claw_reach := 1.0          # claws reach this many times as far as a mech's fists
var art_scale := 1.0           # how much bigger its sheet is painted than Dreadferno's (Dreadblaze: Mechs "art")
var beam_charge := 0.0         # the spine lighting up, tail to head, before the beam
var beam_timer := 0.0          # the Dread Beam roaring
var beam_tick := 0.0
var breath_show := 0.0         # jaws open (fire breath) for this long
var claw_kind := "burn"        # what a Riftborn's claws do: burn (Dreadferno), freeze (Shivertail), shock (Voltwing)
var can_glide := false         # Voltwing: hold JUMP while falling to float down
var gliding := false
var ice_dash := 0.0            # Shivertail's Blizzard Dash (seconds left)
var diving := false            # Voltwing's Thunder Dive: up in the air, waiting to crash down
var frost_glow := 0.0          # timer for the Frozen Set's frost sparkles

# Walls of the fight area. main.gd narrows these when the screen locks.
var arena_min := 40.0
var arena_max := Cfg.stage_width - 40.0


## Load a mech's stats and the guns chosen in the Hangar. Call before adding it to the scene.
func setup(id: String, primary: String = "blaster", secondary: String = "", melee_id: String = "") -> void:
	for gid in GUN_ART:     # load gun pictures now: one loaded mid-draw shows white for a frame
		if not _gun_tex.has(gid):
			_gun_tex[gid] = load(GUN_ART[gid].tex)
	for mid in MELEE_ART:
		if not _melee_tex.has(mid):
			_melee_tex[mid] = load(MELEE_ART[mid].tex)
			if MELEE_ART[mid].has("ball"):
				_melee_tex[mid + "_ball"] = load(MELEE_ART[mid].ball)
	melee = melee_id if Weapons.MELEE.has(melee_id) else ""
	var m: Dictionary = Mechs.MECHS[id]
	mech_id = id
	mech_name = m.name
	sheet = "rustback" if id == "rustback" else "mech_" + id
	size = m.size
	speed_x = BASE_SPEED_X * m.speed
	speed_y = BASE_SPEED_Y * m.speed
	jump_speed = BASE_JUMP * m.jump
	max_hp = m.hp
	hp = max_hp
	power = m.power
	special = m.special
	can_double_jump = m.get("double_jump", false)
	revives_left = 1 if m.get("revive", false) else 0
	inferno_charges = Mechs.INFERNO_CHARGES if special == "inferno_burst" else 0
	if special == "ground_pound":
		RockArt.warm()     # Titanfall's slab pictures, painted now so the first use does not stutter
	if special == "blizzard" or special == "blizzard_dash":
		IceArt.warm()
	if special == "blaze_beam":
		FlameArt.warm()
	if special in ["iron_wall", "shield_dome"]:
		ShieldArt.shell(sheet, _shield_color())     # made now, so the first use does not stutter
	inferno_fuel = 0
	slots = [primary if primary != "" else "blaster", secondary]
	active_slot = 0
	creature = m.get("creature", false)
	claw_reach = m.get("reach", 1.0)
	art_scale = m.get("art", 1.0)
	claw_kind = m.get("claw", "burn")
	can_glide = m.get("glide", false)
	if creature:
		# a Riftborn: no guns or melee weapons, it has its claws and its own breath
		slots = [m.get("breath", CREATURE_BREATH), ""]
		melee = ""


func _ready() -> void:
	add_to_group("players")


## The gun firing right now: a pickup gun if holding one, otherwise the active slot.
func current_gun() -> String:
	return pickup_gun if holding_pickup() else slots[active_slot]


## Is a street gun (spread / rockets) in the mech's hands right now?
func holding_pickup() -> bool:
	return pickup_gun != "" and not pickup_away


## Where shots come out, from the feet (x forward, y up), for this mech's size and gun mount.
## A shoulder gun's muzzle moves as the gun turns to aim.
func muzzle_offset() -> Vector2:
	if creature:
		if Sprites.Defs.SHEETS.get(sheet, {}).has("mouth"):
			return mouth_offset()     # a PixelLab creature: right between its open jaws
		return mouth_offset() + aim_local() * 10.0     # the kaiju breathes fire from its jaws
	var m: Dictionary = GUN_MOUNTS[gun_mount]
	if m.has("pivot"):
		var id := current_gun()
		var al := aim_local()
		var flip := 1.0 if al.x >= -0.01 else -1.0     # same turn-round rule as the drawing
		var bv := gun_barrel_vec(id)
		return gun_pivot(id) + (al * bv.x + Vector2(-al.y, al.x) * flip * -bv.y) * gun_scale(id)
	return m.muzzle * size


## Dreadferno's breath pose: the one whose head angle (Defs.BREATH_PITCH) is nearest
## the aim, so its head turns to where the fire goes.
func breath_pose() -> String:
	var al := aim_local()
	var deg := rad_to_deg(atan2(al.y, maxf(al.x, 0.0)))
	var best := "breath"
	for pose in Sprites.Defs.BREATH_PITCH:
		if absf(Sprites.Defs.BREATH_PITCH[pose] - deg) < absf(Sprites.Defs.BREATH_PITCH[best] - deg):
			best = pose
	return best


## Where Dreadferno's open jaws are in a breath pose (from the feet, x forward, y up).
## Matches the head painted by make_sprites._paint_dread (sprite pixels x 2).
func mouth_offset(pose: String = "") -> Vector2:
	if Sprites.Defs.SHEETS.get(sheet, {}).has("mouth"):     # a PixelLab creature: where the jaws are in the frame on screen
		return _pixellab_mouth(pose) * art_scale
	if pose == "":
		pose = breath_pose() if beam_timer <= 0.0 and beam_charge <= 0.0 else "breath"
	var p := deg_to_rad(Sprites.Defs.BREATH_PITCH[pose])
	var hd := Vector2(48.5 - maxf(p, 0.0) * 5.0, -99.5 - p * 6.0)
	var r := Vector2(26.0, 3.0).rotated(-p)
	return Vector2(hd.x + r.x, -(hd.y + r.y)) * 2.0 * art_scale


## The picture a gun is drawn with on the shoulder (the arm blaster borrows the rifle's).
func gun_look(id: String) -> String:
	var look: String = Weapons.GUNS[id].look
	return "rifle" if look == "built_in" else look


## How big a gun is drawn: rarer guns are bigger (GUN_SCALE), and so are bigger mechs.
func gun_scale(id: String) -> float:
	return GUN_SCALE.get(Weapons.GUNS[id].rarity, 1.2) * size


## Where the gun turns (x forward, y up from the feet). The biggest guns ride higher, so
## they sit up on the shoulder rather than over the face.
func gun_pivot(id: String) -> Vector2:
	var base: Vector2 = GUN_MOUNTS[gun_mount].pivot
	if gun_mount == "shoulder" and Sprites.Defs.SHEETS.has(sheet) and Sprites.Defs.SHEETS[sheet].has("gun_pivot"):
		base = Sprites.Defs.SHEETS[sheet].gun_pivot     # a sheet drawn with its own shoulder height (PixelLab mechs)
		var mount = _mount_point()
		if mount != null:     # the cannon base is measured on the mount in every frame (sockets.json "mount")
			base = mount + Sprites.Defs.SHEETS[sheet].get("mount_off", Vector2.ZERO)
		else:
			base += _hull_shift() + Sprites.Defs.SHEETS[sheet].get("mount_off", Vector2.ZERO)     # riding on the hull as it bobs frame by frame (mount_off: this mech's own head height)
		var ts := _torso_shift()     # striking on the move: the top is lined up on the walking legs
		base += Vector2(ts.x, -ts.y) * 2.0
	if GUN_ART.has(id):
		return (base + GUN_ART[id].shift) * _attach_k()
	return (base + Vector2(0.0, LOOK_LIFT.get(gun_look(id), 0.0))) * _attach_k()


## True while the mech strikes on the move and its sheet can put a strike on walking legs (sprite_defs "waist",
## art/<sheet>_sockets.json "waist"): the top of the strike frame is drawn over the legs of the walk.
func _walk_strike() -> bool:
	if creature or dead or hurt_timer > 0.0 or dash_timer > 0.0 or not attacking or stride <= 0.3 or not on_ground():
		return false
	return Sprites.Defs.SHEETS.get(sheet, {}).has("waist") and _socket_table().has("waist")


func _walk_frame() -> int:
	return floori(walk_phase / TAU * Sprites.Defs.frame_count(sheet, "walk"))


## The walk the legs of a strike on the move come from (sprite_defs "legs": a walk with the hanging arm painted out).
func _legs_anim() -> String:
	return Sprites.Defs.SHEETS[sheet].get("legs", "walk")


## Sprite pixels (x right, y down) the strike's top moves so its body sits where the walk frame's body is:
## the hull (sockets JSON "hull", found by matching the hull top) of the walk frame the legs come from minus
## the strike frame's, so the top bobs with the stride and its waist lands on the hips. Zero when not
## striking on the move.
func _torso_shift() -> Vector2:
	if not _walk_strike():
		return Vector2.ZERO
	var hull: Dictionary = _socket_table().get("hull", {})
	var pose := sprite_pose()
	var top: Array = hull.get(pose[0], [])
	var walk: Array = hull.get("walk", [])     # the legs frames are the walk frames with the top painted out
	if top.is_empty() or walk.is_empty():
		return Vector2.ZERO
	var w: Array = walk[posmod(_walk_frame(), walk.size())]
	var s: Array = top[posmod(int(pose[1]), top.size())]
	return Vector2(roundf((float(w[0]) - float(s[0])) * 0.5), roundf(-(float(w[1]) - float(s[1])) * 0.5))


## The row of the strike frame where its top ends: sprite_defs "waist" (the belt in idle frame 0), moved
## with the strike frame's own hull.
func _torso_cut() -> int:
	var cut: int = Sprites.Defs.SHEETS[sheet].waist
	var hull: Dictionary = _socket_table().get("hull", {})
	var pose := sprite_pose()
	var top: Array = hull.get(pose[0], [])
	if top.is_empty():
		return cut
	return cut + roundi(-float(top[posmod(int(pose[1]), top.size())][1]) * 0.5)


## How far the hull top has moved in the frame being drawn (art/<sheet>_sockets.json "hull", made by
## tools/pack_pixellab.gd), in game units, x forward, y up. Zero for sheets without it.
func _hull_shift() -> Vector2:
	var hull: Dictionary = _socket_table().get("hull", {})
	if hull.is_empty():
		return Vector2.ZERO
	var pose := sprite_pose()
	var list: Array = hull.get(pose[0], [])
	if list.is_empty():
		return Vector2.ZERO
	var h: Array = list[posmod(int(pose[1]), list.size())]
	return Vector2(h[0], h[1])


## Pivot to muzzle for this gun, before gun_scale.
func gun_barrel(id: String) -> float:
	if GUN_ART.has(id):     # picture pixels are 2 game units at the mech's size
		var a: Dictionary = GUN_ART[id]
		return (a.muzzle.x - a.pivot.x) * 2.0 / GUN_SCALE.get(Weapons.GUNS[id].rarity, 1.2)
	return LOOK_BARREL.get(gun_look(id), GUN_MOUNTS[gun_mount].get("barrel", 30.0))


## Pivot to muzzle in the gun's own space (x along the barrel, y DOWN like the picture), before gun_scale. A picture
## gun turns about its mount block, so the barrel can sit a little above the pivot (y < 0).
func gun_barrel_vec(id: String) -> Vector2:
	if GUN_ART.has(id):
		var a: Dictionary = GUN_ART[id]
		return (a.muzzle - a.pivot) * 2.0 / GUN_SCALE.get(Weapons.GUNS[id].rarity, 1.2)
	return Vector2(gun_barrel(id), 0.0)


## The aim as seen by the mech: x = forward (negative = behind it), y = up.
func aim_local() -> Vector2:
	return Vector2(aim_dir.x * facing, aim_dir.y)


## Quick-select a gun slot (0 = primary, 1 = secondary), if there is one.
func select_slot(i: int) -> void:
	if dead or slots[i] == "" or (active_slot == i and not holding_pickup()):
		return
	active_slot = i
	pickup_away = pickup_gun != ""   # LB / RB also put a street gun away (SWAP brings it back)
	stance = "gun"
	Audio.play("swap")
	_say_gun()
	weapon_changed.emit()


## Show which gun is out now (with "P2:" in co-op, so each player knows it was theirs).
func _say_gun() -> void:
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		game.show_message((tag + ": " if tag != "" else "") + Weapons.GUNS[current_gun()].name)


## Is the gun drawn in this animation? A hand gun only shows in the gun poses;
## a shoulder gun is always there (except when knocked out).
func gun_shown(anim: String) -> bool:
	if GUN_MOUNTS[gun_mount].arm_pose:
		return anim.begins_with("shoot")
	return not dead


func gun_heat(id: String) -> float:
	return heat.get(id, 0.0)


func is_overheated(id: String) -> bool:
	return overheated.get(id, false)


func _physics_process(delta: float) -> void:
	invuln_timer = maxf(invuln_timer - delta, 0.0)
	hurt_timer = maxf(hurt_timer - delta, 0.0)
	combo_timer = maxf(combo_timer - delta, 0.0)
	special_cooldown = maxf(special_cooldown - delta, 0.0)
	shield_timer = maxf(shield_timer - delta, 0.0)
	shield_pop = maxf(shield_pop - delta, 0.0)
	shield_flash = maxf(shield_flash - delta, 0.0)
	ghost_fade = maxf(ghost_fade - delta, 0.0)
	var cloaked := cloak_timer > 0.0
	cloak_timer = maxf(cloak_timer - delta, 0.0)
	if cloaked and cloak_timer <= 0.0 and special == "cloak" and not dead:
		_ghost_flash()
	_update_scorch(delta)
	_update_life_drain(delta)
	_update_gun(delta)
	breath_show = maxf(breath_show - delta, 0.0)
	if beaming():
		_update_beam(delta)

	var dir := Vector2.ZERO
	var fire_held := false
	if auto_exit and not dead:
		# stage clear: the mech marches off the right of the screen by itself
		dir = Vector2(1.0, 0.0)
		attacking = false
	elif not dead:
		dir = Input.get_vector(act + "move_left", act + "move_right", act + "move_up", act + "move_down")
		if controls != null and controls.move_vector.length() > dir.length():
			dir = controls.move_vector
		if Input.is_action_just_pressed(act + "jump"):
			try_jump()
		if Input.is_action_just_pressed(act + "attack"):
			try_attack()
		if Input.is_action_just_pressed(act + "special"):
			try_special()
		if Input.is_action_just_pressed(act + "swap"):
			try_swap()
		if Input.is_action_just_pressed(act + "gun_1"):
			select_slot(0)
		if Input.is_action_just_pressed(act + "gun_2"):
			select_slot(1)
		# Aiming: right stick or arrow keys, the touch aim stick, or the right mouse button.
		# Aiming also fires. FIRE on its own shoots straight ahead.
		var aim_in := Input.get_vector(act + "aim_left", act + "aim_right", act + "aim_up", act + "aim_down")
		var touch_aim: bool = controls != null and controls.fire_held
		if touch_aim and controls.aim_vector.length() > 0.3:
			aim_in = controls.aim_vector
		if mouse_aim != Vector2.ZERO:
			aim_in = mouse_aim
		aiming = aim_in.length() > 0.3
		if aiming:
			# Full 360 degree aim from an analogue stick, the touch aim stick or the mouse
			# (screen down -> aim up is +y). Within AIM_SNAP of one of the 8 arcade directions
			# it clicks onto it, so dead ahead and straight up are easy to hold.
			var ang := atan2(-aim_in.y, aim_in.x)
			var snap := snappedf(ang, PI / 4.0)
			if absf(angle_difference(ang, snap)) < deg_to_rad(AIM_SNAP):
				ang = snap
			aim_dir = Vector2(cos(ang), sin(ang))
			if absf(aim_dir.x) < 0.01:
				aim_dir.x = 0.0
			if absf(aim_dir.x) > 0.2 and not attacking and dash_timer <= 0.0:
				facing = signf(aim_dir.x)
			if creature and Sprites.Defs.SHEETS.get(sheet, {}).has("mouth"):
				# a PixelLab creature breathes no lower than BREATH_LOW below level (user, 2026-12-13: no head
				# picture for straight down); straight down breathes down-forward the way it faces
				var low := -sin(deg_to_rad(BREATH_LOW))
				if aim_dir.y < low:
					var side := signf(aim_dir.x) if absf(aim_dir.x) > 0.01 else facing
					aim_dir = Vector2(side * cos(deg_to_rad(BREATH_LOW)), low)
		else:
			aim_dir = Vector2(facing, 0.0)
		fire_held = aiming or touch_aim or Input.is_action_pressed(act + "fire")
		if fire_held:
			try_fire()
	if hurt_timer > 0.0 or beaming():
		dir = Vector2.ZERO      # (the kaiju plants its feet for the Dread Beam)
	move_dir = dir

	moving = dir.length() > 0.05
	# While shooting the mech keeps facing the same way (or the aim), so you can back off and shoot.
	if absf(dir.x) > 0.1 and not attacking and not fire_held and dash_timer <= 0.0:
		facing = signf(dir.x)

	# Move one axis at a time so the mech slides along crates instead of sticking.
	# striking on the move: a mech whose sheet draws the strike over walking legs (sprite_defs "waist", _walk_strike)
	# walks at its normal speed, so the feet do not skate (user, 2026-12-13); a mech drawn whole creeps; a creature plants its feet
	var walks_striking: bool = Sprites.Defs.SHEETS.get(sheet, {}).has("waist")
	var speed_scale := (0.0 if creature else (1.0 if walks_striking else 0.25)) if attacking else 1.0
	var step := Vector2(dir.x * speed_x, dir.y * speed_y) * delta * speed_scale
	if dash_timer > 0.0:
		step = Vector2(facing * (Mechs.ICE_DASH_SPEED if ice_dash > 0.0 else 1100.0) * delta, 0.0)
		_update_dash(delta)
	_move(Vector2(step.x, 0.0))
	_move(Vector2(0.0, step.y))

	# Being knocked back by a hit
	if knock_speed != 0.0:
		_move(Vector2(knock_speed * delta, 0.0))
		knock_speed = move_toward(knock_speed, 0.0, 1600.0 * delta)

	# Jump physics. floor_h is whatever is under the mech: 0 for the street, or the
	# top of a crate / barrel / car it is standing on (or falling onto).
	floor_h = _floor_under(position, height)
	gliding = false
	if height > floor_h or vert_speed > 0.0:
		vert_speed -= GRAVITY * delta
		if diving and vert_speed < 0.0:
			vert_speed -= GRAVITY * 1.5 * delta     # the Thunder Dive comes down HARD
		elif can_glide and vert_speed < -Mechs.GLIDE_FALL and not dead and _jump_held():
			vert_speed = -Mechs.GLIDE_FALL        # Voltwing spreads its wings and glides
			gliding = true
		height += vert_speed * delta
		if height <= floor_h and vert_speed <= 0.0:
			var fall_speed := -vert_speed
			height = floor_h
			vert_speed = 0.0
			if diving:
				_thunder_strike()
			if fall_speed > 250.0:
				squash = clampf(fall_speed / 2600.0, 0.1, 0.3)
				_land_dust(fall_speed)
			if fall_speed > 600.0:
				landed.emit(fall_speed)
				Audio.play("kaiju_step" if creature else "land", 0.9 if creature else 1.0)
			if floor_h > 0.0:
				_stomp(fall_speed)
			if floor_h <= 0.0:
				_push_out_of_crates()
	if on_ground():
		air_jumps = 1 if can_double_jump else 0
	z_index = 1 if floor_h > 0.0 else 0   # draw on top of the prop we're standing on

	if attacking:
		_update_attack(delta)


func _process(delta: float) -> void:
	var target := 1.0 if (moving and on_ground()) else 0.0
	stride = move_toward(stride, target, delta * 8.0)
	if stride > 0.01:
		var before := walk_phase
		# backing off while striking or shooting (still facing ahead): the walk plays backwards, so the feet step back
		walk_phase += delta * 11.0 * (-1.0 if move_dir.x * facing < -0.1 else 1.0)
		# a clank on each footstep; big heavy mechs stomp deeper and louder
		if stride > 0.5 and floori(walk_phase / PI) != floori(before / PI):
			if creature:   # a Riftborn: soft, heavy, squishy footfalls
				Audio.play("kaiju_step", 1.3 / size, -6.0)
			else:
				Audio.play("step", 1.15 / size, (size - 1.0) * 14.0)
	shot_flash = maxf(shot_flash - delta, 0.0)
	# Blink while invulnerable, tint red just after a hit, see-through while cloaked.
	if dead:
		modulate = Color(0.7, 0.7, 0.7)
	elif hurt_timer > 0.0:
		modulate = Color(1.0, 0.55, 0.55)
	elif cloak_timer > 0.0:
		modulate = Color(0.7, 0.8, 1.0, 0.3 + 0.1 * sin(Time.get_ticks_msec() * 0.02))
	elif shot_flash > 0.0:   # (PvP) a shot hit it
		modulate = Color(1.7, 1.7, 1.7)
	elif invuln_timer > 0.0 and shield_timer <= 0.0:
		modulate = Color(1.0, 1.0, 1.0, 0.35 if int(invuln_timer * 16.0) % 2 == 0 else 1.0)
	else:
		modulate = Color.WHITE
	# Inferno with its full set glistens with flame: embers fly off and it lights the street
	if inferno_set() and not dead:
		inferno_glow -= delta
		if inferno_glow <= 0.0:
			inferno_glow = 0.12
			var game = get_tree().get_first_node_in_group("game")
			if game != null:
				game.light(position, 120.0 * size + height, 150.0 * size, Color(1.0, 0.45, 0.1, 0.8), 0.2)
			Cfg.sparks(get_parent(), position + Vector2(randf_range(-40.0, 30.0) * size, 0.0),
				height + randf_range(110.0, 180.0) * size, -facing, Color(1.0, randf_range(0.3, 0.8), 0.05), 1)
	# Glacior's Frozen Set: snowflakes swirl off it and it lights the street icy blue
	elif glacior_set() and not dead:
		frost_glow -= delta
		if frost_glow <= 0.0:
			frost_glow = 0.12
			var game = get_tree().get_first_node_in_group("game")
			if game != null and game.has_method("light"):
				game.light(position, 120.0 * size + height, 150.0 * size, Color(0.55, 0.85, 1.0, 0.8), 0.2)
			Cfg.sparks(get_parent(), position + Vector2(randf_range(-50.0, 40.0) * size, 0.0),
				height + randf_range(60.0, 190.0) * size, -facing, [Color.WHITE, Color("bfefff")].pick_random(), 1)
	# a Mythical gun on the shoulder glows pink on the street around the mech
	elif not dead and not creature and Weapons.GUNS[current_gun()].rarity == "Mythical":
		inferno_glow -= delta
		if inferno_glow <= 0.0:
			inferno_glow = 0.15
			var game = get_tree().get_first_node_in_group("game")
			if game != null and game.has_method("light"):
				game.light(position, 140.0 * size + height, 110.0 * size, Color(1.0, 0.4, 0.9, 0.55), 0.22)
	queue_redraw()


func try_jump() -> void:
	if dead or hurt_timer > 0.0 or attacking or beaming():
		return
	if on_ground():
		vert_speed = jump_speed
		Audio.play("squish" if creature else "jump", 0.7 if creature else 1.0)
		squash = -0.16
		_land_dust(300.0)
	elif air_jumps > 0:
		air_jumps -= 1
		Audio.play("jump2")
		vert_speed = jump_speed * 0.85
		Cfg.sparks(get_parent(), position, height, -facing, Color("b8f4ff"), 4)


# ---------------------------------------------------------------- guns

func _update_gun(delta: float) -> void:
	fire_cooldown = maxf(fire_cooldown - delta, 0.0)
	muzzle_flash = maxf(muzzle_flash - delta, 0.0)
	# the barrel springs back into place after the kick (fast at first, then settles)
	gun_kick = move_toward(gun_kick * pow(0.0005, delta), 0.0, 20.0 * delta)
	recoil = move_toward(recoil * pow(0.001, delta), 0.0, 10.0 * delta)
	squash = move_toward(squash * pow(0.0004, delta), 0.0, 0.4 * delta)
	var changed := false
	for id in heat:
		if heat[id] > 0.0:
			heat[id] = maxf(heat[id] - COOL_RATE * (OVERHEAT_COOL if is_overheated(id) else 1.0) * delta, 0.0)
			if heat[id] <= 0.0:
				overheated[id] = false
			changed = true
	if changed:
		weapon_changed.emit()


func try_fire() -> void:
	if dead or hurt_timer > 0.0 or attacking or fire_cooldown > 0.0 or dash_timer > 0.0 or beaming():
		return
	var id := current_gun()
	if is_overheated(id):
		return
	var game = get_tree().get_first_node_in_group("game")
	if game == null:
		return
	var g: Dictionary = Weapons.GUNS[id]
	# (shots start a little behind the muzzle so a robot right in your face still gets hit)
	var mz := muzzle_offset()
	var back := aim_dir * 36.0
	if creature and Sprites.Defs.SHEETS.get(sheet, {}).has("mouth"):
		back = Vector2.ZERO     # the fire starts in the jaws (it would show from the neck)
	var muzzle := position + Vector2(facing * mz.x - back.x, 0.0)
	var lift := mz.y + height - back.y
	if Cfg.free_aim:   # (PvP: the shot flies across the floor at the gun's height, from just behind the muzzle)
		muzzle.y += back.y
		lift += back.y
	var shot_dir: Vector2 = aim_dir if GUN_MOUNTS[gun_mount].has("pivot") else Vector2(facing, 0.0)
	var jitter: float = g.get("jitter", 0.0)
	var power_snd: Array = Weapons.SOUND_POWER.get(g.rarity, [0.0, 1.0])
	Audio.play(Weapons.SOUNDS.get(id, "bolt"), power_snd[1], power_snd[0])
	if g.rarity in ["Legendary", "Mythical"] or g.get("recoil", 0.0) >= 90.0:
		Audio.play("heavy_thump")
	# a super weapon spends a nuke core per shot; with none left it fires a weaker blast
	var weak := Weapons.uses_cores(id) and not Profile.use_core()
	if Weapons.uses_cores(id):
		weapon_changed.emit()
	for s in g.shots:
		var drift: float = s[1] + (randf_range(-jitter, jitter) if jitter > 0.0 else 0.0)
		var kind: String = "nukelite" if weak and s[0] == "nuke" else s[0]
		game.fire_player_shot(muzzle, shot_dir, kind, lift + (randf_range(-6.0, 6.0) if jitter > 0.0 else 0.0), drift, self)
	if g.has("recoil"):
		knock_speed -= shot_dir.x * g.recoil
	_fire_feel(id, game, muzzle, lift + back.y, shot_dir)
	if holding_pickup():
		gun_ammo -= 1
		if gun_ammo <= 0:
			pickup_gun = ""
			pickup_away = false
			game.show_message("OUT OF AMMO")
			Audio.play("empty")
	else:
		heat[id] = gun_heat(id) + g.heat
		if heat[id] >= 100.0:
			heat[id] = 100.0
			overheated[id] = true
			Audio.play("overheat")
	fire_cooldown = g.rate
	stance = "gun"
	if creature:
		breath_show = 0.15
	weapon_changed.emit()


## Everything that makes a gun feel heavy when it fires (Weapons.FEEL): the barrel
## slams back, the screen shakes, the muzzle flashes in the gun's own style, empty
## shells fly out, smoke puffs from the barrel, and the biggest guns freeze the action
## for a blink. muzzle: ground spot of the shot, lift: its height.
func _fire_feel(id: String, game, muzzle: Vector2, lift: float, shot_dir: Vector2) -> void:
	var f: Dictionary = Weapons.feel(id)
	flash_feel = f
	flash_len = f.get("time", 0.06)
	muzzle_flash = flash_len
	gun_kick = f.get("kick", 5.0) * size
	twin_side = 1 - twin_side
	game.shake(f.get("shake", 0.5) + Weapons.GUNS[id].get("recoil", 0.0) / 40.0)
	if f.get("stop", 0.0) > 0.0:
		game.hit_stop(f.stop)
	if f.has("extra"):
		Audio.play(f.extra)
	var tip := muzzle + Vector2(shot_dir.x * 36.0, 0.0)
	var tip_lift := lift
	var parent := get_parent()
	if game.has_method("light"):
		var lc := Color(f.get("col", "ffd34a"))
		lc.a = 0.75
		game.light(tip, tip_lift + shot_dir.y * 30.0, 70.0 * f.get("size", 1.0) * size, lc, flash_len + 0.05)
	recoil = minf(recoil + f.get("kick", 5.0) * 0.5, 8.0)
	# empty shells pop out of the side of the gun and tumble to the street
	for i in mini(f.get("casing", 0), Cfg.debris_room(get_tree())):
		var d = Cfg.Debris.new()
		d.position = position + Vector2(facing * 20.0 * size, -lift + 10.0)
		d.ground_y = position.y + randf_range(2.0, 8.0)
		d.velocity = Vector2(-facing * randf_range(120.0, 240.0), randf_range(-520.0, -380.0))
		d.spin = randf_range(-20.0, 20.0)
		d.size = Vector2(7.0, 4.0) * (1.4 if id == "railgun" else 1.0)
		d.color = Color(f.get("shell", "d9b23a"))
		parent.add_child.call_deferred(d)
	if f.get("smoke", 0) > 0:
		var Puff = load("res://scripts/puff.gd")
		Puff.burst(parent, tip, tip_lift, shot_dir, Color(0.78, 0.78, 0.8, 0.55), f.smoke, 9.0 * size, 0.55)
		if f.flash == "backblast":
			# rockets blow fire and smoke out of the back of the tube
			var rear := position + Vector2(-facing * 40.0 * size, 0.0)
			Puff.burst(parent, rear, lift + 20.0, Vector2(-shot_dir.x, 0.2), Color(1.0, 0.6, 0.25, 0.7), 2, 12.0 * size, 0.25)
			Puff.burst(parent, rear, lift + 20.0, Vector2(-shot_dir.x, 0.2), Color(0.6, 0.6, 0.62, 0.5), f.smoke, 14.0 * size, 0.7)


## SWAP: step to the next gun: primary, secondary (if chosen), then a street gun (if
## carrying one), and round again. A street gun used to block this until its ammo ran out,
## and then the gun changed by itself, which felt like SWAP was broken.
func try_swap() -> void:
	if dead:
		return
	var order: Array = [0]
	if slots[1] != "":
		order.append(1)
	if pickup_gun != "":
		order.append(2)
	if order.size() < 2:
		return
	var now := 2 if holding_pickup() else active_slot
	var next: int = order[(order.find(now) + 1) % order.size()]
	if next == 2:
		pickup_away = false
	else:
		active_slot = next
		pickup_away = pickup_gun != ""
	stance = "gun"            # show the gun you just switched to
	Audio.play("swap")
	_say_gun()
	weapon_changed.emit()


## Picked up a weapon: a gun (used until its ammo runs out).
## Nothing in the stages places or drops these any more (2026-12-10: the Spread Blaster
## and Rockets are loot-box guns now); kept so the street-gun code still works if a
## weapon pickup ever comes back. A Riftborn kaiju never picks weapons up.
func give_weapon(kind: String) -> void:
	if not takes_weapons():
		return
	pickup_gun = kind
	pickup_away = false
	gun_ammo = STREET_AMMO.get(kind, 20)
	stance = "gun"        # show off the new gun
	weapon_changed.emit()



## Can this one pick up weapons lying in the street? Not a creature like Dreadferno:
## it fights with its claws and fire breath only.
func takes_weapons() -> bool:
	return not creature

# ---------------------------------------------------------------- punching

## Punches and specials go the way the mech is walking (not where the gun aims).
func _face_travel() -> void:
	if absf(move_dir.x) > 0.1:
		facing = signf(move_dir.x)


func try_attack() -> void:
	if dead or hurt_timer > 0.0 or dash_timer > 0.0 or beaming():
		return
	_face_travel()
	if attacking:
		queued_attack = true
		return
	if combo_timer > 0.0 and combo_step < COMBO.size() - 1:
		_start_attack(combo_step + 1)
	else:
		_start_attack(0)


func _start_attack(step: int) -> void:
	attacking = true
	stance = "melee"
	combo_step = step
	attack_timer = 0.0
	attack_hit_done = false
	queued_attack = false
	var w := melee_weapon()
	if w.is_empty():
		Audio.play("swing_big" if step == COMBO.size() - 1 else "swing", 1.0 + step * 0.1)
	else:
		Audio.play(w.swing, (1.0 + step * 0.08) * (0.92 if step == COMBO.size() - 1 else 1.0))
	multi_hit_at = -1.0
	_pick_melee_target()


# ---------------------------------------------------------------- melee aim assist
## When a swing starts, the nearest robot in front (in reach, a lane or so either side)
## becomes its target: the mech steps across into its lane while the swing winds up, and
## a melee weapon tilts in towards it (up at a flyer, down at a crawler). Like the shot
## aim assist (player_shot.gd), stronger on a touch screen.
const MELEE_ASSIST_LANE := 1.6     # x LANE_TOLERANCE: how far across it looks for a target
const MELEE_ASSIST_REACH := 1.35   # x the swing's reach: how far ahead it looks
const MELEE_SLIDE := 600.0         # how fast (units a second) the mech steps across to its lane
const MELEE_TILT_MAX := 0.75       # the most a weapon tilts (radians) up or down


func _pick_melee_target() -> void:
	melee_target = null
	var move := combo_move(combo_step)
	var w := melee_weapon()
	var reach: float = move.reach * (claw_reach if creature else 1.0) + w.get("reach", 0.0) * size
	var best_score := INF
	for e in Cfg.foes(get_tree(), self):
		if not e.can_be_hit():
			continue
		var grace: float = e.hit_grace() if e.has_method("hit_grace") else 1.0
		var lane := absf(e.position.y - position.y)
		if lane > Cfg.LANE_TOLERANCE * MELEE_ASSIST_LANE * grace:
			continue
		# in front and in reach, as if it were in our lane (flyers too high stay out of reach)
		if not e.in_reach(Vector2(position.x, e.position.y), facing, reach * MELEE_ASSIST_REACH):
			continue
		var score := absf(e.position.x - position.x) + lane * 2.0
		if score < best_score:
			best_score = score
			melee_target = e


## Step across into the target's lane while the swing winds up, and work out the tilt.
func _melee_assist(delta: float) -> void:
	if melee_target == null or not is_instance_valid(melee_target) or not melee_target.can_be_hit():
		melee_target = null
		melee_tilt = move_toward(melee_tilt, 0.0, 4.0 * delta)
		return
	var strength := _assist_strength()
	if not attack_hit_done:
		var y := move_toward(position.y, melee_target.position.y, MELEE_SLIDE * strength * delta)
		if not _blocked_at(Vector2(position.x, y)):
			position.y = clampf(y, Cfg.LANE_TOP, Cfg.LANE_BOTTOM)
	# where the target's body is, in the mech's own drawing space (x forward, y down)
	var e = melee_target
	var eh: float = e.height if "height" in e else 0.0
	var mid := eh + 60.0
	if e.has_method("hit_top"):
		var lo: float = maxf(e.hit_bottom(), 0.0) if e.has_method("hit_bottom") else 0.0
		mid = (lo + e.hit_top()) * 0.5
	var v := Vector2((e.position.x - position.x) * facing, (e.position.y - position.y) - mid + height)
	var from := Vector2(30.0, -128.0) * size     # the weapon's swing pivot (_draw_melee_weapon)
	var want := 0.0
	if v.x - from.x > 10.0:
		want = clampf(atan2(v.y - from.y, v.x - from.x), -MELEE_TILT_MAX, MELEE_TILT_MAX) * strength
	melee_tilt = move_toward(melee_tilt, want, 14.0 * delta)


## How strong aim assist is: most on a touch screen, a bit less with a controller or keyboard.
func _assist_strength() -> float:
	var pad = get_tree().root.get_node_or_null("Pad")
	if pad != null and pad.using_pad:
		return 0.8
	if OS.has_feature("mobile") or DisplayServer.is_touchscreen_available():
		return 1.0
	return 0.8


## The melee weapon in use: the equipped one. Empty = bare fists.
func melee_weapon() -> Dictionary:
	if melee == "":
		return {}
	return Weapons.MELEE[melee]


## A combo move, timed for the melee weapon (heavy weapons swing slower).
func combo_move(step: int) -> Dictionary:
	var move: Dictionary = COMBO[step].duplicate()
	var swing: float = Sprites.Defs.SHEETS.get(sheet, {}).get("swing", 1.0)     # a heavy creature swings a little slower, so the arm can be seen
	move.time *= swing
	move.hit_at *= swing
	var w := melee_weapon()
	if not w.is_empty():
		var sp: float = w.get("speed", 1.0)
		move.time /= sp
		move.hit_at /= sp
		if w.get("knock_all", false):
			move.knockdown = true
	return move


func _update_attack(delta: float) -> void:
	attack_timer += delta
	_melee_assist(delta)
	var move := combo_move(combo_step)
	if not attack_hit_done and attack_timer >= move.hit_at:
		attack_hit_done = true
		_do_hit(move)
		if melee_weapon().get("multi", false):
			multi_hit_at = move.hit_at + 0.08
	if multi_hit_at > 0.0 and attack_timer >= multi_hit_at:
		multi_hit_at = -1.0
		_do_hit(move, true)   # the Buzz Cleaver bites a second time
	if attack_timer >= move.time:
		attacking = false
		if queued_attack and combo_step < COMBO.size() - 1:
			_start_attack(combo_step + 1)
		else:
			queued_attack = false
			combo_timer = COMBO_WINDOW if combo_step < COMBO.size() - 1 else 0.0


## How hard a punch hits with this mech (power), and the cloak bonus.
func punch_damage(base: int) -> int:
	var d := maxi(1, int(round(base * power)))
	d += int(melee_weapon().get("damage", 0))
	if cloak_timer > 0.0:
		d *= 2
	return d * set_mult()


# ---------------------------------------------------------------- the Inferno mech

## Inferno with the Inferno Blade AND the Inferno Beam: it blazes with flame and
## every hit, shot and fire wave does Mechs.INFERNO_SET_MULT times the damage.
func inferno_set() -> bool:
	return mech_id == "inferno" and melee == "inferno_blade" and "inferno_beam" in slots


func set_mult() -> int:
	if glacior_set():
		return Mechs.GLACIOR_SET_MULT
	return Mechs.INFERNO_SET_MULT if inferno_set() else 1


## Glacior with the Glacier Fang (primary or secondary): the FROZEN SET. A frosty aura,
## Mechs.GLACIOR_SET_MULT times the damage, freezes last longer and it takes a bit less damage.
func glacior_set() -> bool:
	return mech_id == "glacior" and "glacier_fang" in slots


## A shot of ours hit something for `base` damage: the full-set boost, and the
## Inferno weapons' damage feeds the fire wave's recharge.
func shot_damage(shot_kind: String, base: int) -> int:
	var d := base * set_mult()
	if shot_kind in Mechs.INFERNO_SHOTS:
		add_inferno_fuel(d)
	return d


## Damage dealt with Inferno weapons refills the FIRE WAVE (not time). Once the
## meter is full, both uses come back at once.
func add_inferno_fuel(amount: int) -> void:
	if special != "inferno_burst" or inferno_charges >= Mechs.INFERNO_CHARGES or dead:
		return
	inferno_fuel += amount
	if inferno_fuel >= Mechs.INFERNO_FUEL:
		inferno_fuel = 0
		inferno_charges = Mechs.INFERNO_CHARGES
		var game = get_tree().get_first_node_in_group("game")
		if game != null:
			game.show_message(("%s: " % tag if tag != "" else "") + "ERUPTION RECHARGED!")
		Audio.play("energy_up")
	weapon_changed.emit()


func _do_hit(move: Dictionary, second_bite: bool = false) -> void:
	if height > 90.0 * size:
		return   # too high up to reach anything on the ground
	# A melee weapon from the Armoury adds its own reach and damage (Weapons.MELEE).
	var w := melee_weapon()
	var reach: float = move.reach * (0.85 + size * 0.15) + w.get("reach", 0.0) * size
	if creature:
		reach = move.reach * claw_reach     # Dreadferno's long arms: about twice a mech's reach
	var damage := punch_damage(move.damage)
	if second_bite:
		damage = maxi(1, damage / 2)
	var wide: bool = w.get("wide", false)
	var push: float = w.get("push", 1.0)
	var finisher: bool = combo_step == COMBO.size() - 1 and not second_bite
	var landed_any := false
	var hit_list: Array = []
	for e in Cfg.foes(get_tree(), self):
		if e.can_be_hit() and _melee_reaches(e, reach, wide):
			if "last_weapon" in e:
				e.last_weapon = melee if not w.is_empty() else ""
			e.take_hit(damage, facing, move.knockdown)
			if w.has("burn") and e.has_method("burn"):
				e.burn(w.burn)   # the Inferno Blade sets robots on fire
			if creature:
				_claw_effect(e)     # Dreadferno's claws burn, Shivertail's freeze, Voltwing's shock
			if melee == "inferno_blade":
				add_inferno_fuel(damage)
			if push != 1.0 and not e.is_in_group("bosses") and "knock_speed" in e:
				e.knock_speed *= push
			add_energy(4)
			landed_any = true
			hit_list.append(e)
	for c in get_tree().get_nodes_in_group("breakable"):
		if c.in_reach(position, facing, reach) or (wide and _wide_reaches(c.position, reach)):
			c.hit(facing, damage)
			landed_any = true
	if not w.is_empty():
		_melee_feel(w, reach, landed_any, hit_list, finisher)
	if creature:
		_claw_feel(reach, landed_any, hit_list, finisher)


## The lane rule for melee: same lane and in front, or (wide weapons, like the
## Wrecking Ball) the lanes next to you too.
func _melee_reaches(e, reach: float, wide: bool) -> bool:
	return e.in_reach(position, facing, reach) or (wide and _wide_reaches(e.position, reach))


func _wide_reaches(p: Vector2, reach: float) -> bool:
	var dx := (p.x - position.x) * facing
	return dx > -20.0 and dx < reach and absf(p.y - position.y) < Cfg.LANE_TOLERANCE * 2.2


## A melee weapon's finisher hit this robot (for its Legendary finish, kill_fx.gd).
func _mark(e) -> void:
	if "last_weapon" in e:
		e.last_weapon = melee


## The extra weight of a melee weapon hit, and the 3rd hit's finishing move.
func _melee_feel(w: Dictionary, reach: float, landed: bool, hit_list: Array, finisher: bool) -> void:
	var game = get_tree().get_first_node_in_group("game")
	if game == null:
		return
	var col := Color(w.color)
	var parent := get_parent()
	var Puff = load("res://scripts/puff.gd")
	if landed:
		game.shake(w.get("shake", 1.0) * (1.5 if finisher else 1.0))
		if w.get("stop", 0.0) > 0.0:
			game.hit_stop(w.stop)
		Audio.play(w.hit)
		for e in hit_list:
			Cfg.sparks(parent, e.position, 95.0 * size, facing, col.lightened(0.3), 4)
			if w.get("type", "") == "heavy" and w.get("shake", 0.0) >= 6.0:
				Puff.burst(parent, e.position, 10.0, Vector2(facing, 0.0), Color(0.7, 0.66, 0.6, 0.5), 2, 12.0, 0.5)
	if not finisher:
		return
	match w.get("finish", ""):
		"slash":
			# the Arc Saber throws a glowing crescent along the lane
			game.fire_player_shot(position + Vector2(facing * 50.0 * size, 0.0), Vector2(facing, 0.0), "slash", 100.0 * size, 0.0, self)
		"fire_slash":
			# the Inferno Blade throws a crescent of flame that sets robots on fire
			game.fire_player_shot(position + Vector2(facing * 50.0 * size, 0.0), Vector2(facing, 0.0), "fireslash", 100.0 * size, 0.0, self)
			if game.has_method("light"):
				game.light(position + Vector2(facing * 60.0 * size, 0.0), 100.0 * size, 140.0, Color(1.0, 0.5, 0.15, 0.9), 0.3)
		"piston":
			# the Pile Lance fires its spike: BANG at the tip, hits a bit further than the lance
			var tip := position + Vector2(facing * reach, 0.0)
			game.shot_impact(tip, 100.0 * size, facing, col, 2, 12.0, 0.06, "piston_bang")
			Puff.burst(parent, tip, 100.0 * size, Vector2(facing, 0.0), Color(0.8, 0.8, 0.82, 0.55), 4, 12.0, 0.5)
			for e in Cfg.foes(get_tree(), self):
				if e.can_be_hit() and not (e in hit_list) and e.in_reach(position, facing, reach + 90.0):
					_mark(e); e.take_hit(punch_damage(2), facing, true)
		"quake":
			# the Quake Hammer smashes the ground: everyone near falls over
			_fx("ring", 300.0, col)
			Audio.play("quake")
			game.shake(18.0)
			game.hit_stop(0.08)
			Puff.burst(parent, position + Vector2(facing * 60.0, 0.0), 6.0, Vector2(facing, 0.0), Color(0.72, 0.66, 0.56, 0.6), 6, 16.0, 0.7)
			for e in Cfg.foes(get_tree(), self):
				if e.can_be_hit() and not (e in hit_list) and absf(e.position.x - position.x) < 300.0 \
						and absf(e.position.y - position.y) < 110.0:
					_mark(e); e.take_hit(punch_damage(2), signf(e.position.x - position.x + 0.01), true)
			for c in get_tree().get_nodes_in_group("breakable"):
				if absf(c.position.x - position.x) < 300.0 and absf(c.position.y - position.y) < 110.0:
					c.hit(signf(c.position.x - position.x + 0.01), 2)
		"chain":
			# the Shock Baton's zap jumps to up to two more robots close to the one it hit
			if hit_list.is_empty():
				return
			var src = hit_list[0]
			var jumped := 0
			for e in Cfg.foes(get_tree(), self):
				if jumped >= 2:
					break
				if e.can_be_hit() and not (e in hit_list) and e.position.distance_to(src.position) < 340.0:
					var fx = SpecialFx.new()
					fx.kind = "bolt"
					fx.color = col.lightened(0.4)
					fx.from = src.position + Vector2(0.0, -90.0)
					fx.to = e.position + Vector2(0.0, -90.0)
					parent.add_child(fx)
					_mark(e); e.take_hit(punch_damage(1), signf(e.position.x - src.position.x + 0.01), false)
					jumped += 1
			if jumped > 0:
				Audio.play("lightning", 1.2, -4.0)
		"spin":
			# the Wrecking Ball swings right round: it also flattens robots BEHIND you
			_fx("ring", reach, col.lightened(0.3))
			for e in Cfg.foes(get_tree(), self):
				var dx: float = (e.position.x - position.x) * facing
				if e.can_be_hit() and not (e in hit_list) and dx < 0.0 and dx > -reach \
						and absf(e.position.y - position.y) < Cfg.LANE_TOLERANCE * 2.2:
					_mark(e); e.take_hit(punch_damage(3), -facing, true)
		"rift_pull":
			# the Riftcleaver tears open a mini rift in front: it drags robots in, then slams
			var rip = load("res://scripts/rift_rip.gd").new()
			rip.position = position + Vector2(facing * (reach + 60.0 * size), 0.0)
			rip.by = self
			rip.damage = punch_damage(4)
			parent.add_child(rip)


# ---------------------------------------------------------------- special ability

func special_ready() -> bool:
	if special == "inferno_burst":
		return inferno_charges > 0 and special_cooldown <= 0.0 and not dead
	return energy >= Mechs.SPECIAL_COST and special_cooldown <= 0.0 and not dead


## How full the special ring is, 0 to 1 (energy, or Inferno's recharge meter).
func special_meter() -> float:
	if special == "inferno_burst":
		if inferno_charges > 0:
			return 1.0 - special_cooldown / Mechs.INFERNO_GAP
		return clampf(float(inferno_fuel) / float(Mechs.INFERNO_FUEL), 0.0, 1.0)
	var frac := clampf(float(energy) / float(Mechs.SPECIAL_COST), 0.0, 1.0)
	if special_cooldown > 0.0:
		frac = minf(frac, 1.0 - special_cooldown / Mechs.SPECIAL_COOLDOWN)
	return frac


func try_special() -> void:
	if not special_ready() or hurt_timer > 0.0 or beaming() or diving or dash_timer > 0.0:
		return
	var game = get_tree().get_first_node_in_group("game")
	if game == null:
		return
	_face_travel()
	if special == "inferno_burst":
		inferno_charges -= 1          # no energy: it has its own uses (see add_inferno_fuel)
		special_cooldown = Mechs.INFERNO_GAP
	else:
		energy -= Mechs.SPECIAL_COST
		energy_changed.emit(energy, MAX_ENERGY)
		special_cooldown = Mechs.SPECIAL_COOLDOWN
	attacking = false
	Audio.play(SPECIAL_SOUND.get(special, "shockwave"))
	var enemies := Cfg.foes(get_tree(), self)
	match special:
		"shockwave":
			# GROUND RIPPER (Rustback): the road tears open down the lane behind a crescent wave
			_art("ripper", {"reach": Mechs.RIPPER_REACH, "life": 0.7, "sort_shift": 20.0})
			for e in enemies:
				if e.can_be_hit() and e.in_reach(position, facing, Mechs.RIPPER_REACH):
					e.take_hit(4, facing, true)
			for c in get_tree().get_nodes_in_group("breakable"):
				if c.in_reach(position, facing, Mechs.RIPPER_REACH):
					c.hit(facing, 2)
			for k in 4:
				Cfg.sparks(get_parent(), position + Vector2(facing * (80.0 + k * 100.0), 0.0), 20.0, facing, Color("8a8680"), 3)
			game.light(position + Vector2(facing * 200.0, 0.0), 80.0, 320.0, Color(1.0, 0.75, 0.3, 1.0), 0.35)
			game.shake(14.0)
			game.hit_stop(0.05)
		"dash":
			# AFTERBURNER DASH (Sparrow-X): ghost copies and booster flames (_draw), a sonic boom at the end (_dash_pop)
			dash_timer = 0.32
			dash_hits.clear()
			dash_ghosts.clear()
			invuln_timer = maxf(invuln_timer, 0.5)
			game.light(position, 70.0, 200.0, Color(0.4, 0.8, 1.0, 1.0), 0.3)
		"slam", "ground_pound":
			var big := special == "ground_pound"
			var rx := 400.0 if big else 240.0
			var ry := 150.0 if big else 90.0
			if big:
				# TITANFALL (Colossus): a molten crater, a ring of road slabs taller than the robots, rocks in the air
				# three layers: crater under the mech, far slabs behind it, burst and near slabs in front
				var tf := {"reach": rx * 0.9, "depth": ry * 0.9, "life": 1.3}
				_art("titanfall_ground", tf)
				_art("titanfall_back", tf.merged({"sort_shift": -2.0}))
				_art("titanfall", tf.merged({"sort_shift": 2.0}))
				_land_dust(1200.0)
				game.light(position, 40.0, rx * 0.8, Color(1.0, 0.6, 0.2, 0.7), 0.35)
			else:
				# CRATER SLAM (Grunt): a cracked crater and a ring of rock spikes
				_art("crater", {"reach": rx, "depth": ry, "life": 0.9})
				for k in 6:
					var ang := TAU * k / 6.0
					Cfg.sparks(get_parent(), position + Vector2(cos(ang) * rx * 0.7, sin(ang) * ry * 0.7), 20.0, signf(cos(ang) + 0.01), Color("8a8680"), 3)
				_land_dust(900.0)
			for e in enemies:
				if e.can_be_hit() and absf(e.position.x - position.x) < rx and absf(e.position.y - position.y) < ry:
					e.take_hit(Mechs.TITANFALL_DAMAGE if big else 3, signf(e.position.x - position.x + 0.01), true)
					if big and e.get("vert_speed") != null and not e.is_in_group("bosses"):
						e.vert_speed = Mechs.TITANFALL_TOSS      # thrown into the air
			for c in get_tree().get_nodes_in_group("breakable"):
				if absf(c.position.x - position.x) < rx and absf(c.position.y - position.y) < ry:
					c.hit(signf(c.position.x - position.x + 0.01), 3 if big else 1)
			game.shake(24.0 if big else 16.0)
			game.hit_stop(0.08)
		"lightning":
			# STORM CALL (Stormcaller): a storm cloud over the fight, a forked bolt onto each robot
			var targets: Array = []
			for e in enemies:
				if e.can_be_hit() and absf(e.position.x - position.x) < 700.0:
					targets.append(e)
			targets.sort_custom(func(a, b): return absf(a.position.x - position.x) < absf(b.position.x - position.x))
			var strikes: Array = []
			for e in targets.slice(0, Mechs.STORM_TARGETS):
				var eh = e.get("height")
				strikes.append(e.position - position + Vector2(0.0, -70.0 - (float(eh) if eh != null else 0.0)))
				e.take_hit(4, signf(e.position.x - position.x + 0.01), true)
				game.light(e.position, 70.0, 90.0, Color(0.6, 0.9, 1.0, 0.6), 0.2)
			strikes.sort_custom(func(a, b): return a.x < b.x)
			_art("storm", {"points": strikes, "from": Vector2(0.0, -tall() - height), "life": 0.7, "sort_shift": 200.0})
			game.shake(12.0)
		"fang":
			# TWIN FANG (Viper): giant energy jaws snap shut in front; the venom keeps hurting
			_art("fangs", {"reach": 220.0, "life": 0.5, "sort_shift": 30.0})
			for e in enemies:
				if e.can_be_hit() and e.in_reach(position, facing, 220.0):
					e.take_hit(7, facing, true)
					if e.has_method("poison"):
						e.poison(Mechs.FANG_VENOM)
					elif e.has_method("burn"):
						e.burn(Mechs.FANG_VENOM)
			game.light(position + Vector2(facing * 140.0, 0.0), 100.0, 160.0, Color(0.4, 1.0, 0.35, 0.6), 0.2)
			game.shake(14.0)
			game.hit_stop(0.1)
		"iron_wall":
			# BULWARK (Ironclad): golden armour locks on round the body with a clang that throws robots back
			shield_timer = 5.0
			_shield_burst(game, enemies, Mechs.BULWARK_REACH, Mechs.BULWARK_DAMAGE)
		"shield_dome":
			# AEGIS (Leviathan): a shield that hugs the hull; the burst as it deploys does the damage
			shield_timer = 6.0
			_shield_burst(game, enemies, Mechs.AEGIS_REACH, Mechs.AEGIS_DAMAGE)
		"fire_burst":
			# PHOENIX RISING (Phoenix Prime): it leaps up on wings of flame and a ring of fire rolls out
			var reach := Mechs.PHOENIX_REACH
			launch(520.0)
			invuln_timer = maxf(invuln_timer, 0.7)
			_art("phoenix", {"follow": self, "reach": tall() * 1.35, "depth": reach.x, "life": 0.9})
			for e in enemies:
				var off: Vector2 = e.position - position
				if e.can_be_hit() and (off.x * off.x) / (reach.x * reach.x) + (off.y * off.y) / (reach.y * reach.y) <= 1.0:
					e.take_hit(Mechs.PHOENIX_DAMAGE, signf(off.x + 0.01), true)
					if e.has_method("burn"):
						e.burn(Mechs.PHOENIX_BURN)
			for c in get_tree().get_nodes_in_group("breakable"):
				if absf(c.position.x - position.x) < reach.x and absf(c.position.y - position.y) < reach.y:
					c.hit(signf(c.position.x - position.x + 0.01), 3)
			game.light(position, 120.0, reach.x * 0.7, Color(1.0, 0.55, 0.15, 0.7), 0.3)
			game.shake(20.0)
			game.hit_stop(0.08)
		"cloak":
			# GHOST PROTOCOL (Specter): it vanishes and leaves a hologram the robots go for; _ghost_flash when it ends
			cloak_timer = 5.0
			if decoy != null and is_instance_valid(decoy):
				decoy.queue_free()
			decoy = _art("decoy", {"sheet": sheet, "life": 5.0})
			game.light(position, 100.0, 220.0, Color(0.35, 0.9, 1.0, 1.0), 0.3)
		"life_drain":
			drain_ticks_left = DRAIN_TICKS
			drain_next = 0.0              # the first pulse is at once
			drain_timer = DRAIN_TICKS * DRAIN_GAP
			drain_self = 0
			_fx("ring", 200.0, Color("ff4d5a"))
		"dread_beam", "blaze_beam":
			# Dreadferno roars, its spine lights up from the tail to the head, then the beam
			# (Dreadblaze's BLAZE BEAM roars for longer and ends in a wave of fire)
			beam_charge = BEAM_CHARGE
			beam_timer = 0.0
			invuln_timer = maxf(invuln_timer, BEAM_CHARGE + beam_length() + 0.3)
			game.shake(6.0)
		"inferno_burst":
			_fire_wave(game, enemies)
		"rift_storm":
			_rift_storm(game)
		"blizzard":
			_blizzard(game, enemies)
		"blizzard_dash":
			# Shivertail races forward in a trail of ice (see _update_dash)
			dash_timer = Mechs.ICE_DASH_TIME
			ice_dash = Mechs.ICE_DASH_TIME
			dash_hits.clear()
			invuln_timer = maxf(invuln_timer, Mechs.ICE_DASH_TIME + 0.2)
			# GLACIER RUSH: frost on the road under everything, a ridge of ice spikes bursting up along the dash
			# (back row behind the creature, front row before it) and a bow wave of frost at its nose
			var run := Mechs.ICE_DASH_SPEED * Mechs.ICE_DASH_TIME
			var stay := Mechs.ICE_DASH_FREEZE + 0.4
			dash_ghosts.clear()
			_art("frost_ground", {"reach": run * 0.5 + 40.0, "depth": 18.0, "life": stay, "position": position + Vector2(facing * run * 0.5, 0.0)})
			_art("glacier_ridge", {"reach": run, "life": stay, "sort_shift": -2.0})
			_art("glacier_ridge", {"reach": run, "life": stay, "sort_shift": 2.0})
			_art("rush_bow", {"follow": self, "life": Mechs.ICE_DASH_TIME + 0.1, "sort_shift": 2.0})
			game.shake(6.0)
		"thunder_dive":
			# Voltwing springs sky high; it crashes down in _thunder_strike when it lands
			diving = true
			vert_speed = Mechs.DIVE_LAUNCH
			_land_dust(600.0)
			Cfg.sparks(get_parent(), position, height + 40.0, -facing, Color("fff08a"), 6)
			game.shake(5.0)
	weapon_changed.emit()


## Glacior's ABSOLUTE ZERO (id still "blizzard"): the crystals on its back flare, frost races over the road
## and a crystal of ice bursts up round every robot on screen and locks it solid (flyers too, in a block).
## Bosses can't be frozen: they are chilled and take frostbite instead. Layers: frost on the road under
## the mech, the flare and frost walls over it (the parent's rule, 2026-12-16).
func _blizzard(game, enemies: Array) -> void:
	var dmg := Mechs.BLIZZARD_DAMAGE * set_mult()
	var hold := Mechs.BLIZZARD_FREEZE * (1.5 if glacior_set() else 1.0)
	var lanes := (Cfg.LANE_BOTTOM - Cfg.LANE_TOP) * 0.5
	var mid := Vector2(position.x, (Cfg.LANE_TOP + Cfg.LANE_BOTTOM) * 0.5)
	_art("frost_ground", {"reach": Mechs.BLIZZARD_RANGE, "depth": lanes, "life": hold, "position": mid})
	_art("abszero", {"reach": Mechs.BLIZZARD_RANGE, "depth": Cfg.LANE_BOTTOM - position.y, "life": 1.4, "sort_shift": 2.0})
	for e in enemies:
		if e.can_be_hit() and absf(e.position.x - position.x) < Mechs.BLIZZARD_RANGE:
			if "last_weapon" in e:
				e.last_weapon = ""
			e.take_shot(dmg, signf(e.position.x - position.x + 0.01), 0.0)
			if e.has_method("freeze"):
				e.freeze(hold)
				if e.frozen > 0.0 and not e._freeze_hovers():
					# a crystal instead of the plain block: its back stands behind the robot, its front over it
					e.ice_crystal = true
					for shift in [-2.0, 2.0]:
						_art("icecrystal", {"follow": e, "position": e.position, "tall": e.stats.size, "life": hold + 0.2, "sort_shift": shift})
	if game.has_method("light"):
		game.light(position, 100.0, Mechs.BLIZZARD_RANGE, Color(0.6, 0.85, 1.0, 0.9), 0.6)
	Audio.play("frost", 0.6, 4.0)
	Audio.play("glass", 0.8)
	game.shake(16.0)
	game.hit_stop(0.08)
	var label := tag + ": " if tag != "" else ""
	game.show_message(label + "ABSOLUTE ZERO!")


## Voltwing lands from its THUNDER DIVE: lightning strikes where it hits the ground,
## knocking down every robot round it, then jumps on to more robots.
func _thunder_strike() -> void:
	diving = false
	var game = get_tree().get_first_node_in_group("game")
	if game == null or dead:
		return
	var reach := Mechs.DIVE_REACH
	var hit: Array = []
	for e in Cfg.foes(get_tree(), self):
		var off: Vector2 = e.position - position
		if e.can_be_hit() and (off.x * off.x) / (reach.x * reach.x) + (off.y * off.y) / (reach.y * reach.y) <= 1.0:
			if "last_weapon" in e:
				e.last_weapon = ""
			e.take_hit(Mechs.DIVE_DAMAGE * set_mult(), signf(off.x + 0.01), true)
			hit.append(e)
	for c in get_tree().get_nodes_in_group("breakable"):
		if absf(c.position.x - position.x) < reach.x and absf(c.position.y - position.y) < reach.y:
			c.hit(signf(c.position.x - position.x + 0.01), 3)
	if not hit.is_empty():
		var PlayerShot = load("res://scripts/player_shot.gd")
		PlayerShot.chain_zap(get_tree(), hit[0], Mechs.DIVE_CHAIN, 4 * set_mult())
	# THUNDER DIVE redrawn: a web of arcs crawling through the road under the creature, the pillar of lightning
	# it came down in (glow behind it, bolts and wing shock over it) and an arc to every robot it struck
	var struck: Array = []
	for e in hit:
		if is_instance_valid(e):
			struck.append(e.position - position)
	_art("thunder_ground", {"reach": reach.x, "depth": reach.y, "life": 0.9})
	_art("thunder_back", {"reach": reach.x, "life": 0.5, "sort_shift": -2.0})
	_art("thunder", {"reach": reach.x, "life": 0.5, "sort_shift": 2.0, "points": struck})
	if game.has_method("light"):
		game.light(position, 60.0, reach.x * 0.9, Color(1.0, 0.95, 0.5, 0.7), 0.3)
	Audio.play("lightning")
	Audio.play("quake", 1.2, -2.0)
	game.shake(22.0)
	game.hit_stop(0.08)
	invuln_timer = maxf(invuln_timer, 0.4)


## Inferno's ERUPTION and Dreadblaze's SUPERNOVA (the end of its Blaze Lance): fire bursts out in every direction (every lane
## near the mech, and up at flyers too) and sets everything it touches alight.
func _fire_wave(game, enemies: Array) -> void:
	var reach := Mechs.INFERNO_BURST_REACH
	var dmg := Mechs.INFERNO_BURST_DAMAGE * set_mult()
	if special == "blaze_beam":
		# SUPERNOVA (Dreadblaze): textured flames in two layers, the far half behind the creature, the near half
		# and the see-through shock burst over it; the burning road ("scorch") lies under it
		var nova := {"reach": reach.x, "depth": reach.y, "life": 0.9}
		_art("supernova_back", nova.merged({"sort_shift": -2.0}))
		_art("supernova", nova.merged({"sort_shift": 2.0}))
		game.shake(18.0)
	else:
		# ERUPTION: a pillar of fire from the mane, a wall of flame as tall as Inferno, and the road keeps burning
		_art("eruption", {"follow": self, "reach": reach.x, "depth": reach.y, "life": 0.75})
	scorch_pos = position
	scorch_timer = Mechs.SCORCH_TIME
	scorch_tick = Mechs.SCORCH_TICK
	var burnt := _art("scorch", {"reach": reach.x * 0.85, "depth": reach.y * 0.85, "life": Mechs.SCORCH_TIME})
	burnt.position = position
	for e in enemies:
		var off: Vector2 = e.position - position
		if e.can_be_hit() and (off.x * off.x) / (reach.x * reach.x) + (off.y * off.y) / (reach.y * reach.y) <= 1.0:
			e.take_hit(dmg, signf(off.x + 0.01), true)
			if e.has_method("burn"):
				e.burn(Mechs.INFERNO_BURST_BURN)
	for c in get_tree().get_nodes_in_group("breakable"):
		if absf(c.position.x - position.x) < reach.x and absf(c.position.y - position.y) < reach.y:
			c.hit(signf(c.position.x - position.x + 0.01), 4)
	game.light(position, 60.0, reach.x * 0.8, Color(1.0, 0.5, 0.15, 0.7), 0.35)
	for i in 10:
		var ang := TAU * i / 10.0
		Cfg.sparks(get_parent(), position + Vector2(cos(ang) * 60.0, sin(ang) * 20.0), randf_range(20.0, 120.0),
			signf(cos(ang) + 0.01), Color(1.0, randf_range(0.3, 0.85), 0.05), 2)
	Audio.play("inferno")
	game.shake(26.0)
	game.hit_stop(0.1)


## Rift Titan's RIFT STORM: globs of purple rift energy spray up out of its shoulders,
## burst in the air and rain down on the robots as sticky splodges that blow up a moment
## later (rift_blob.gd). The splodges are shared out over the robots in range, nearest first.
func _rift_storm(game) -> void:
	var RiftBlob = load("res://scripts/rift_blob.gd")
	var foes: Array = []
	for e in Cfg.foes(get_tree(), self):
		if e.can_be_hit() and absf(e.position.x - position.x) < Mechs.RIFT_RANGE:
			foes.append(e)
	foes.sort_custom(func(a, b): return absf(a.position.x - position.x) < absf(b.position.x - position.x))
	for g in Mechs.RIFT_GLOBS:
		var blob = RiftBlob.new()
		blob.by = self
		blob.position = position + Vector2(facing * randf_range(-10.0, 20.0) * size, 0.0)
		blob.lift = height + 140.0 * size
		var fan := (g - (Mechs.RIFT_GLOBS - 1) * 0.5) / Mechs.RIFT_GLOBS   # -0.4 .. 0.4
		blob.vel = Vector3(facing * (90.0 + fan * 380.0), randf_range(-40.0, 40.0), randf_range(780.0, 900.0))
		for k in Mechs.RIFT_SPLIT:
			var idx: int = g + k * Mechs.RIFT_GLOBS     # deal the splodges out like cards
			blob.targets.append(foes[idx % foes.size()] if not foes.is_empty() else null)
		get_parent().add_child(blob)
	_art("rifttear", {"reach": Mechs.RIFT_RANGE * 0.75, "life": 1.6})     # the sky rips open over the fight
	game.light(position, 140.0 * size + height, 260.0, Color(0.85, 0.3, 1.0, 0.9), 0.4)
	for k in 6:
		Cfg.sparks(get_parent(), position, height + 140.0 * size, facing * (1.0 if k % 2 == 0 else -1.0),
			Color("ff4ad8") if k % 2 == 0 else Color("8a2ee0"), 2)
	game.shake(8.0)

## The sound of each special (fire_burst's explosions make their own noise).
const SPECIAL_SOUND := {"shockwave": "shockwave", "dash": "dash", "slam": "quake", "ground_pound": "quake",
	"lightning": "lightning", "fang": "fang", "iron_wall": "shield", "shield_dome": "shield", "cloak": "cloak", "fire_burst": "fang", "life_drain": "heal", "inferno_burst": "explosion", "rift_storm": "plasma",
	"dread_beam": "boss_angry", "blaze_beam": "boss_angry", "blizzard": "shockwave", "blizzard_dash": "dash", "thunder_dive": "jump2"}


# ---------------------------------------------------------------- Riftborn kaiju (Dreadferno)

## Is the Dread Beam charging or roaring? (The kaiju stands still and can't be hurt.)
func beaming() -> bool:
	return beam_charge > 0.0 or beam_timer > 0.0


## The DREAD BEAM: after the charge, a giant beam of fire pours from the jaws for
## BEAM_TIME, straight along the lane (and the lanes either side: "dreadbeam" is wide),
## burning everything it touches.
func _update_beam(delta: float) -> void:
	var game = get_tree().get_first_node_in_group("game")
	if dead or game == null:
		beam_charge = 0.0
		beam_timer = 0.0
		return
	if beam_charge > 0.0:
		beam_charge -= delta
		if beam_charge <= 0.0:
			beam_timer = beam_length()
			beam_tick = 0.0
			if special == "blaze_beam":
				# BLAZE LANCE: the road under the beam catches fire for as long as it roars
				_art("roadfire", {"reach": load("res://scripts/player_shot.gd").lance_reach(game), "depth": 14.0, "life": beam_length() + 0.4, "sort_shift": 2.0})
			Audio.play("inferno", 0.7, 4.0)
			Audio.play("heavy_thump")
			game.shake(14.0)
		return
	beam_timer -= delta
	beam_tick -= delta
	breath_show = 0.1
	var blaze := special == "blaze_beam"
	if beam_tick <= 0.0:
		beam_tick = BEAM_RATE
		var mo := mouth_offset("breath")
		var pixellab: bool = Sprites.Defs.SHEETS.get(sheet, {}).has("mouth")
		# a PixelLab creature's beam starts right between its jaws (mouth_offset is picked there, user 2026-12-13);
		# the painted ones start a little back in the head
		var pull := Vector2.ZERO if pixellab else Vector2(30.0, 8.0)
		var mouth := position + Vector2(facing * (mo.x - pull.x), 0.0)
		var look := "blazebeam" if blaze else ("riftlance" if pixellab else "dreadbeam")
		game.fire_player_shot(mouth, Vector2(facing, 0.0), look, mo.y + height - pull.y, 0.0)
		game.shake(3.0)
		if game.has_method("light"):
			game.light(mouth + Vector2(facing * 120.0, 0.0), mo.y + height, 240.0 if blaze else 200.0, Color(1.0, 0.55, 0.15, 0.8), 0.12)
		if Engine.get_physics_frames() % 12 == 0:
			Audio.play("inferno", 0.75, 0.0)
	if beam_timer <= 0.0:
		beam_timer = 0.0
		if blaze:   # the Blaze Beam ends in a ring of fire bursting out all round
			_fire_wave(game, Cfg.foes(get_tree(), self))


## How long the beam roars: Dreadblaze's Blaze Beam lasts half as long again.
func beam_length() -> float:
	return BEAM_TIME * (BLAZE_BEAM_LONGER if special == "blaze_beam" else 1.0)


## What a Riftborn's claw does to the robot it hits, besides the damage.
func _claw_effect(e) -> void:
	match claw_kind:
		"freeze":
			if e.has_method("chill"):
				e.chill(2.0)
			if e.has_method("freeze") and randf() < CLAW_FREEZE_ODDS:
				e.freeze(CLAW_FREEZE)
		"shock":
			if e.has_method("chill"):
				e.chill(0.6)      # a jolt: it twitches and slows for a moment
		_:
			if e.has_method("burn"):
				e.burn(CLAW_BURN)


## The weight of a claw hit: sparks in the claws' colour, a flash of light, and the
## finisher (the third swipe) throws a crescent down the lane: flame (Dreadferno),
## ice (Shivertail) or lightning (Voltwing).
func _claw_feel(reach: float, landed: bool, hit_list: Array, finisher: bool) -> void:
	var game = get_tree().get_first_node_in_group("game")
	if game == null:
		return
	var look: Array = {"freeze": [Color(0.75, 0.92, 1.0), "glass", "frostslash"],
		"shock": [Color(1.0, 0.94, 0.45), "baton_zap", "voltslash"]}.get(claw_kind, [Color(1.0, 0.55, 0.15), "sizzle", "fireslash"])
	var col: Color = look[0]
	if game.has_method("light"):
		game.light(position + Vector2(facing * reach * 0.8, 0.0), 120.0, 120.0, Color(col.r, col.g, col.b, 0.7), 0.15)
	if landed:
		game.shake(4.0 if finisher else 2.0)
		Audio.play(look[1], 1.0, -4.0)
		for e in hit_list:
			Cfg.sparks(get_parent(), e.position, 100.0, facing, col, 5)
	if finisher:
		game.fire_player_shot(position + Vector2(facing * reach * 0.6, 0.0), Vector2(facing, 0.0), look[2], 110.0, 0.0)
		if landed:
			game.hit_stop(0.05)


func _update_dash(delta: float) -> void:
	dash_timer -= delta
	if ice_dash > 0.0:
		_update_ice_dash(delta)
		return
	if special == "dash":
		if dash_ghosts.is_empty() or absf(dash_ghosts[-1][0] - position.x) > 70.0:
			dash_ghosts.append([position.x, position.y, height])
			if dash_ghosts.size() > 4:
				dash_ghosts.pop_front()
		if dash_timer <= 0.0:
			_dash_pop()
	for e in Cfg.foes(get_tree(), self):
		if e.can_be_hit() and not (e in dash_hits) and Cfg.same_lane(e.position.y, position.y) \
				and absf(e.position.x - position.x) < 60.0 * e.stats.size:
			dash_hits.append(e)
			e.take_hit(3, facing, true)
	for c in get_tree().get_nodes_in_group("breakable"):
		if not (c in dash_hits) and c.in_reach(position, facing, 60.0):
			dash_hits.append(c)
			c.hit(facing, 2)


## Shivertail's GLACIER RUSH (id still "blizzard_dash"): every robot it races past (its lane and the next ones)
## is frozen solid and hurt, and it leaves a trail of ice behind.
func _update_ice_dash(delta: float) -> void:
	ice_dash = maxf(ice_dash - delta, 0.0)
	if dash_ghosts.is_empty() or absf(dash_ghosts[-1][0] - position.x) > 110.0:
		dash_ghosts.append([position.x, position.y, height])     # frosty after-images along the rush
		if dash_ghosts.size() > 4:
			dash_ghosts.pop_front()
	if dash_timer <= 0.0:
		ice_dash = 0.0
		ghost_fade = 0.25
	if Engine.get_physics_frames() % 2 == 0:
		Cfg.sparks(get_parent(), position + Vector2(-facing * 30.0, 0.0), randf_range(10.0, 90.0), -facing,
			[Color.WHITE, Color("bfefff"), Color("6fb8ff")].pick_random(), 2)
	for e in Cfg.foes(get_tree(), self):
		if e.can_be_hit() and not (e in dash_hits) and absf(e.position.y - position.y) < Cfg.LANE_TOLERANCE * 2.2 \
				and absf(e.position.x - position.x) < 80.0 * e.stats.size:
			dash_hits.append(e)
			if "last_weapon" in e:
				e.last_weapon = ""
			e.take_shot(Mechs.ICE_DASH_DAMAGE * set_mult(), facing, 0.0)
			if e.has_method("freeze"):
				e.freeze(Mechs.ICE_DASH_FREEZE)
				if e.frozen > 0.0 and not e._freeze_hovers():
					# locked in a crystal, like Absolute Zero: its back behind the robot, its front over it
					e.ice_crystal = true
					for shift in [-2.0, 2.0]:
						_art("icecrystal", {"follow": e, "position": e.position, "tall": e.stats.size, "life": Mechs.ICE_DASH_FREEZE + 0.2, "sort_shift": shift})
	for c in get_tree().get_nodes_in_group("breakable"):
		if not (c in dash_hits) and c.in_reach(position, facing, 70.0):
			dash_hits.append(c)
			c.hit(facing, 2)


func _jump_held() -> bool:
	if Input.is_action_pressed(act + "jump"):
		return true
	return controls != null and controls.has_method("is_held") and controls.is_held("jump")


func _fx(kind: String, reach: float, color: Color) -> void:
	var fx = SpecialFx.new()
	fx.kind = kind
	fx.color = color
	fx.reach = reach
	fx.dir = facing
	fx.position = position
	get_parent().add_child(fx)


## How tall this mech stands (game units): the redrawn specials are sized from it.
func tall() -> float:
	return TALL_OF.get(mech_id, TALL * size)


## One of the redrawn specials' pictures (special_art.gd), at the mech's feet. opts: any of its settings.
func _art(kind: String, opts: Dictionary = {}) -> Node2D:
	var fx = SpecialArt.new()
	fx.kind = kind
	fx.dir = facing
	fx.tall = tall()
	fx.position = position
	for k in opts:
		fx.set(k, opts[k])
	get_parent().add_child(fx)
	return fx


func _shield_color() -> Color:
	return Color("ffc43c") if special == "iron_wall" else Color("3cc8ff")


## Bulwark / Aegis going up: the shell snaps on and a ring of shards bursts out, hurting robots and throwing them back.
func _shield_burst(game, enemies: Array, reach: Vector2, dmg: int) -> void:
	shield_pop = SHIELD_POP
	_art("burst", {"color": _shield_color(), "reach": reach.x, "depth": reach.y, "life": 0.55})
	for e in enemies:
		var off: Vector2 = e.position - position
		if e.can_be_hit() and (off.x * off.x) / (reach.x * reach.x) + (off.y * off.y) / (reach.y * reach.y) <= 1.0:
			e.take_hit(dmg, signf(off.x + 0.01), true)
	for c in get_tree().get_nodes_in_group("breakable"):
		if absf(c.position.x - position.x) < reach.x and absf(c.position.y - position.y) < reach.y:
			c.hit(signf(c.position.x - position.x + 0.01), 1)
	var col := _shield_color()
	game.light(position, tall() * 0.5, reach.x * 0.7, Color(col.r, col.g, col.b, 0.6), 0.25)
	game.shake(8.0 + dmg * 2.0)
	game.hit_stop(0.06)


## Afterburner Dash ends in a sonic boom that knocks down the robots round it.
func _dash_pop() -> void:
	ghost_fade = 0.25
	var game = get_tree().get_first_node_in_group("game")
	_art("burst", {"color": Color("b8f4ff"), "reach": Mechs.DASH_POP_REACH, "depth": Mechs.DASH_POP_REACH * 0.4, "life": 0.35, "shards": false})
	for e in Cfg.foes(get_tree(), self):
		if e.can_be_hit() and absf(e.position.x - position.x) < Mechs.DASH_POP_REACH \
				and absf(e.position.y - position.y) < Mechs.DASH_POP_REACH * 0.4:
			e.take_hit(Mechs.DASH_POP_DAMAGE, signf(e.position.x - position.x + 0.01), true)
	Audio.play("shockwave", 1.5, -4.0)
	if game != null:
		game.shake(8.0)
		game.light(position, 70.0, 260.0, Color(0.6, 0.9, 1.0, 1.0), 0.25)


## Ghost Protocol ends: Specter reappears with a blade flash that hits every robot round it.
func _ghost_flash() -> void:
	if decoy != null and is_instance_valid(decoy):
		decoy.queue_free()
	decoy = null
	var game = get_tree().get_first_node_in_group("game")
	if game == null:
		return
	var reach := Mechs.GHOST_FLASH_REACH
	_art("slash", {"reach": reach.x, "depth": reach.y, "life": 0.35, "sort_shift": 20.0})
	for e in Cfg.foes(get_tree(), self):
		var off: Vector2 = e.position - position
		if e.can_be_hit() and (off.x * off.x) / (reach.x * reach.x) + (off.y * off.y) / (reach.y * reach.y) <= 1.0:
			e.take_hit(Mechs.GHOST_FLASH_DAMAGE, signf(off.x + 0.01), true)
	Audio.play("fang", 1.3)
	game.light(position, 100.0, 170.0, Color(0.75, 0.5, 1.0, 0.6), 0.2)
	game.shake(10.0)


## Eruption's burning road: robots standing in it keep catching fire.
func _update_scorch(delta: float) -> void:
	if scorch_timer <= 0.0:
		return
	scorch_timer -= delta
	scorch_tick -= delta
	if scorch_tick > 0.0:
		return
	scorch_tick = Mechs.SCORCH_TICK
	var reach := Mechs.INFERNO_BURST_REACH * 0.85
	for e in Cfg.foes(get_tree(), self):
		var off: Vector2 = e.position - scorch_pos
		if e.can_be_hit() and e.has_method("burn") and (off.x * off.x) / (reach.x * reach.x) + (off.y * off.y) / (reach.y * reach.y) <= 1.0:
			e.burn(Mechs.SCORCH_TICK + 0.6)


# ---------------------------------------------------------------- health and energy

## Fling the mech up into the air (used by the hydrant's water jet).
func launch(speed: float) -> void:
	if dead:
		return
	vert_speed = maxf(vert_speed, speed)
	if height <= floor_h:
		height = floor_h + 1.0


func heal(amount: int) -> void:
	if dead:
		return
	hp = mini(hp + amount, max_hp)
	health_changed.emit(hp, max_hp)


## LIFE DRAIN (Medic): 3 pulses a second apart. Each pulse takes DRAIN_HP from up to DRAIN_COUNT of the nearest robots
## (a boss gives half, and a robot is never drained below 1 health) and turns every point into healing, shared
## evenly with the nearest other living mech within SHARE_RANGE. The Medic gets at least DRAIN_SELF_MIN back per use.
const DRAIN_TICKS := 3
const DRAIN_GAP := 1.0
const DRAIN_HP := 3
const DRAIN_COUNT := 4
const DRAIN_RANGE_X := 300.0
const DRAIN_RANGE_Y := 110.0
const DRAIN_SELF_MIN := 5
const SHARE_RANGE := 400.0


func _update_life_drain(delta: float) -> void:
	drain_timer = maxf(drain_timer - delta, 0.0)
	if drain_ticks_left <= 0:
		return
	if dead:
		drain_ticks_left = 0
		drain_targets.clear()
		return
	drain_next -= delta
	if drain_next <= 0.0:
		drain_next += DRAIN_GAP
		drain_ticks_left -= 1
		life_drain_pulse(drain_ticks_left == 0)


## One pulse. Returns the health that was drained from robots (the last pulse also tops the Medic up to the minimum).
func life_drain_pulse(last: bool) -> int:
	var found: Array = []
	for e in Cfg.foes(get_tree(), self):
		if e.is_in_group("rivals") or not e.can_be_hit():
			continue
		var dx := absf(e.position.x - position.x)
		var dy := absf(e.position.y - position.y)
		if dx <= DRAIN_RANGE_X and dy <= DRAIN_RANGE_Y:
			found.append([dx + dy * 2.0, e])
	found.sort_custom(func(a, b): return a[0] < b[0])
	var total := 0
	drain_targets.clear()
	for i in mini(found.size(), DRAIN_COUNT):
		var e = found[i][1]
		var take: int = DRAIN_HP / 2 if e.is_in_group("bosses") else DRAIN_HP
		take = mini(take, e.hp - 1)
		if take <= 0:
			continue
		e.hp -= take
		e.flash = 0.1
		total += take
		drain_targets.append(e)
	var partner = _drain_partner()
	var gain := split_heal(total, max_hp - hp, (partner.max_hp - partner.hp) if partner != null else 0, partner != null)
	var mine: int = gain[0]
	if last and drain_self + mine < DRAIN_SELF_MIN:
		mine += mini(DRAIN_SELF_MIN - drain_self - mine, max_hp - hp - mine)
	if mine > 0:
		heal(mine)
		drain_self += mine
		_drain_floater(self, mine)
	if partner != null and gain[1] > 0:
		partner.heal(gain[1])
		_drain_floater(partner, gain[1])
	return total


## How drained health is shared: [for the Medic, for the partner]. An even split (the Medic takes the odd point);
## a mech that is full gives its share to the other one; with no partner the Medic gets it all.
static func split_heal(pool: int, self_room: int, partner_room: int, has_partner: bool) -> Array:
	self_room = maxi(self_room, 0)
	partner_room = maxi(partner_room, 0)
	if not has_partner:
		return [mini(pool, self_room), 0]
	var s := mini(pool - pool / 2, self_room)
	var p := mini(pool / 2, partner_room)
	var left := pool - s - p
	var s_extra := mini(left, self_room - s)
	s += s_extra
	left -= s_extra
	p += mini(left, partner_room - p)
	return [s, p]


## The nearest other living mech within SHARE_RANGE (co-op), or null.
func _drain_partner():
	var best = null
	var best_d := SHARE_RANGE
	for p in get_tree().get_nodes_in_group("players"):
		if p == self or p.dead:
			continue
		var d := Vector2(p.position.x - position.x, (p.position.y - position.y) * 2.0).length()
		if d <= best_d:
			best_d = d
			best = p
	return best


func _drain_floater(who: Node2D, amount: int) -> void:
	var f = Floater.new()
	f.text = "+%d" % amount
	f.color = Color("6dff8a")
	f.position = who.position + Vector2(0.0, -who.height - 170.0 * who.size)
	get_parent().add_child(f)


## Energy fills the special-ability meter.
func add_energy(amount: int) -> void:
	energy = mini(energy + amount, MAX_ENERGY)
	energy_changed.emit(energy, MAX_ENERGY)


## Can enemies aim at this mech right now? (Not while cloaked.)
func can_be_targeted() -> bool:
	return not dead and cloak_timer <= 0.0


## Called by enemies and bullets. Returns true if the hit counted.
func take_hit(damage: int, dir: float) -> bool:
	if shield_timer > 0.0 and not dead and shield_flash <= 0.0:
		# the shell flares and throws sparks where the hit landed
		shield_flash = 0.15
		Cfg.sparks(get_parent(), position + Vector2(-dir * 50.0 * size, 0.0), height + tall() * 0.5, -dir, _shield_color().lerp(Color.WHITE, 0.5), 4)
	if dead or invuln_timer > 0.0 or shield_timer > 0.0 or cloak_timer > 0.0 or dash_timer > 0.0 or diving:
		return false
	if glacior_set():
		damage = maxi(1, int(round(damage * 0.75)))   # the Frozen Set's ice armour
	hp = maxi(hp - damage, 0)
	hurt_timer = HURT_TIME
	invuln_timer = INVULN_TIME
	knock_speed = dir * 260.0
	facing = -dir
	attacking = false
	queued_attack = false
	combo_timer = 0.0
	Cfg.sparks(get_parent(), position, 100.0 + height, dir, Color("ffd35a"), 5)
	Audio.play("creature_hurt" if creature else "player_hurt")
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		game.shake(8.0)
	if hp == 0 and revives_left > 0:
		# Phoenix Prime rises from the flames once per stage
		revives_left -= 1
		hp = int(max_hp * 0.5)
		invuln_timer = 2.5
		Audio.play("revive")
		if game != null:
			game.explode(position, false, "", self)
			game.show_message("REBORN FROM THE FLAMES!")
	health_changed.emit(hp, max_hp)
	if hp == 0:
		dead = true
		vert_speed = 420.0
		knock_speed = dir * 380.0
		died.emit()
	return true


## PVP ARENA (main._start_pvp): can the other mech hurt this one right now? Not while
## knocked out, blinking, shielded, cloaked, dashing or diving (the same as for robots).
func pvp_hittable() -> bool:
	return not dead and invuln_timer <= 0.0 and shield_timer <= 0.0 and cloak_timer <= 0.0 \
		and dash_timer <= 0.0 and not diving


## PVP ARENA: hit by the other mech (its stand-in, rival.gd, passes the hit on, already
## turned into mech damage). A punch, kick or special stuns and knocks back like a robot's
## hit but blinks for only PVP_INVULN, so a combo still lands; `knockdown` throws the mech
## up. A shot (`shot`) only chips health and nudges it, so guns can't stun-lock.
const PVP_INVULN := 0.2
var shot_flash := 0.0   # a quick white flash when a shot hits (PvP)

func pvp_hit(damage: int, dir: float, knockdown: bool, shot: bool) -> void:
	if not pvp_hittable() or damage <= 0:
		return
	if glacior_set():
		damage = maxi(1, int(round(damage * 0.75)))   # the Frozen Set's ice armour
	hp = maxi(hp - damage, 0)
	var game = get_tree().get_first_node_in_group("game")
	if shot:
		knock_speed += dir * 50.0
		shot_flash = 0.07
		Cfg.sparks(get_parent(), position, 90.0 * size + height, dir, Color("ffd35a"), 2)
	else:
		hurt_timer = HURT_TIME
		invuln_timer = PVP_INVULN
		knock_speed = dir * (380.0 if knockdown else 240.0)
		facing = -dir
		attacking = false
		queued_attack = false
		combo_timer = 0.0
		if knockdown:
			launch(460.0)
		Cfg.sparks(get_parent(), position, 100.0 * size + height, dir, Color("ffd35a"), 5)
		Audio.play("creature_hurt" if creature else "player_hurt")
		if game != null:
			game.shake(6.0 if knockdown else 3.0)
	if hp == 0 and revives_left > 0:
		revives_left -= 1   # Phoenix Prime still rises once (once per round in the arena)
		hp = int(max_hp * 0.5)
		invuln_timer = 2.5
		Audio.play("revive")
		if game != null:
			game.explode_fx(position)
			game.show_message("REBORN FROM THE FLAMES!")
	health_changed.emit(hp, max_hp)
	if hp == 0:
		dead = true
		vert_speed = 520.0
		knock_speed = dir * 420.0
		died.emit()


## Co-op: back in the fight after being knocked out, dropping in from the sky at `at`
## with full health and a few seconds of blinking safety.
func respawn(at: Vector2) -> void:
	dead = false
	respawn_in = 0.0
	hp = max_hp
	position = at
	height = 500.0
	vert_speed = 0.0
	knock_speed = 0.0
	hurt_timer = 0.0
	invuln_timer = 3.0
	attacking = false
	queued_attack = false
	diving = false
	ice_dash = 0.0
	facing = 1.0
	health_changed.emit(hp, max_hp)
	Audio.play("revive")


# ---------------------------------------------------------------- moving and props

func _move(step: Vector2) -> void:
	var target := position + step
	target.x = clampf(target.x, arena_min, arena_max)
	target.y = clampf(target.y, Cfg.LANE_TOP, Cfg.LANE_BOTTOM)
	# If we somehow ended up inside a crate (landed on it), let us walk back out.
	if auto_exit or not _blocked_at(target) or _blocked_at(position):
		position = target


func _blocked_at(p: Vector2) -> bool:
	for c in get_tree().get_nodes_in_group("solid"):
		if c.blocks(p, height):
			return true
	return false


## The highest prop top under p that is at or below height h (0 = the street).
## Also remembers which prop that is, in floor_prop.
func _floor_under(p: Vector2, h: float) -> float:
	var best := 0.0
	floor_prop = null
	for c in get_tree().get_nodes_in_group("solid"):
		var top: float = c.top_at(p)
		if top > best and top <= h + 1.0:
			best = top
			floor_prop = c
	return best


## Landing hard on a prop stomps it: 1 damage, 2 from a really big fall.
func _stomp(fall_speed: float) -> void:
	if floor_prop != null and floor_prop.has_method("bounce_on") and floor_prop.bounce_on(self):
		return   # trampolines and giant mushrooms throw the mech back up instead
	if floor_prop == null or fall_speed < STOMP_SPEED:
		return
	floor_prop.hit(facing, 2 if fall_speed > 900.0 else 1)


## The sprite's flip and squash: wider and shorter just after landing, taller and
## thinner as it takes off (the feet stay planted).
## Inferno with its full set "glistens with flame": big living flames roar up off its
## mane over the painted ones, and the body has a hot glow (drawn in the body's frame).
func _draw_blaze() -> void:
	var ms := Time.get_ticks_msec() * 0.001
	var s := 2.0 * size    # sprite pixels (as painted for Inferno) to game units
	draw_circle(Vector2(0.0, -64.0) * s, 36.0 * s, Color(1.0, 0.35, 0.05, 0.12 + 0.05 * sin(ms * 7.0)))
	for k in 11:
		var a := lerpf(0.35, 3.55, k / 10.0)
		var base := Vector2(cos(a) * 29.0, -64.0 - sin(a) * 21.0) * s
		var h := (22.0 + 10.0 * sin(ms * 11.0 + k * 1.9)) * s
		var w := 6.0 * s
		var tip := base + Vector2(-0.55 * h + sin(ms * 9.0 + k) * 4.0 * s, -h)
		draw_colored_polygon(PackedVector2Array([base + Vector2(-w, 0.0), tip, base + Vector2(w, 0.0)]),
			Color(1.0, 0.3, 0.05, 0.75))
		draw_colored_polygon(PackedVector2Array([base + Vector2(-w * 0.5, 0.0), base.lerp(tip, 0.6), base + Vector2(w * 0.5, 0.0)]),
			Color(1.0, 0.85, 0.3, 0.85))
	# sparkling glints on the body
	for k in 3:
		var g := Vector2(sin(ms * 1.3 + k * 2.4) * 22.0, -64.0 + cos(ms * 1.7 + k * 1.1) * 12.0) * s
		var tw := (0.5 + 0.5 * sin(ms * 13.0 + k * 3.0)) * 5.0 * s
		draw_line(g - Vector2(tw, 0.0), g + Vector2(tw, 0.0), Color(1.0, 0.9, 0.5, 0.9), 2.0)
		draw_line(g - Vector2(0.0, tw), g + Vector2(0.0, tw), Color(1.0, 0.9, 0.5, 0.9), 2.0)


func _body_scale() -> Vector2:
	return Vector2(facing * (1.0 + squash * 0.7), 1.0 - squash)


## Dust kicked up at the feet (landing, jumping). Harder landings throw more.
func _land_dust(fall_speed: float) -> void:
	var Puff = load("res://scripts/puff.gd")
	var n := clampi(int(fall_speed / 300.0), 1, 4)
	var col := Color(0.78, 0.74, 0.68, 0.55)
	for side in [-1.0, 1.0]:
		Puff.burst(get_parent(), position + Vector2(side * 26.0 * size, 2.0), floor_h + 6.0, Vector2(side, -0.6), col, n, 11.0 * size, 0.45)


func on_ground() -> bool:
	return height <= floor_h + 0.5 and vert_speed <= 0.0


func _push_out_of_crates() -> void:
	var tries := 0
	while _blocked_at(position) and tries < 60:
		position.y = minf(position.y + 6.0, Cfg.LANE_BOTTOM)
		tries += 1


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	# Shadow on whatever is underneath (the street, or the top of a prop): shrinks as the mech rises
	var air_h := height - floor_h
	var shadow_scale := clampf(1.0 - air_h / 450.0, 0.45, 1.0) * size
	var long := 1.7 if creature else 1.0     # the kaiju's tail makes a long shadow
	draw_colored_polygon(
		Cfg.ellipse_points(Vector2(-facing * (long - 1.0) * 40.0, -floor_h), 48.0 * shadow_scale * long, 12.0 * shadow_scale),
		Color(0.0, 0.0, 0.0, 0.35))

	# Afterburner Dash: blue ghost copies left behind along the dash
	if not dash_ghosts.is_empty() and (dash_timer > 0.0 or ghost_fade > 0.0):
		var fade := 1.0 if dash_timer > 0.0 else ghost_fade / 0.25
		for k in dash_ghosts.size():
			var g: Array = dash_ghosts[k]
			draw_set_transform(Vector2(g[0] - position.x, g[1] - position.y - g[2]), 0.0, Vector2(facing, 1.0))
			if special == "blizzard_dash":     # Glacier Rush: icy copies of the running creature
				var gp := sprite_pose()
				Sprites.draw(self, sheet, gp[0], int(gp[1]), Color(1.3, 2.0, 2.6, (0.12 + 0.1 * k) * fade))
			else:
				Sprites.draw(self, sheet, "jab", 1, Color(0.6, 1.8, 2.4, (0.16 + 0.12 * k) * fade))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# The sprite faces right; flip the drawing when facing left.
	# When knocked out, the mech tips over backwards.
	var tip := -facing * PI * 0.5 if dead else 0.0
	var lying := 40.0 if dead else 0.0
	draw_set_transform(Vector2(-facing * recoil, -height - lying), tip, _body_scale())

	var pose := sprite_pose()
	var anim: String = pose[0]
	var frame: int = pose[1]
	if creature:
		Sprites.draw(self, sheet, anim, frame)
		if art_scale != 1.0:   # (the live flames follow Dreadferno's skeleton, painted bigger)
			draw_set_transform(Vector2(-facing * recoil, -height - lying), tip, _body_scale() * art_scale)
		match claw_kind:
			"freeze", "shock":
				_draw_creature_aura(anim)
			_:
				_draw_creature_fire(anim)
		if attacking and Sprites.Defs.SHEETS.get(sheet, {}).has("mouth"):
			_draw_claw_slash(anim)
	else:
		# a shoulder gun sits on the far shoulder, behind the head (it peeks out above and
		# in front); the older hand gun is drawn over the arm
		var gun_behind: bool = Sprites.Defs.SHEETS.get(sheet, {}).get("gun_behind", false)     # sprite_defs "gun_behind": drawn first, so the head covers its rear (Glacior)
		if gun_behind:
			_draw_gun(anim)
		if _socket_behind(anim, frame):
			_draw_socket_weapon(anim, frame, true)     # the right arm is on the far side, behind the body
		if _walk_strike():
			# striking on the move: the strike on top, the legs keep walking
			# the legs frames hold only hips and legs, so they are drawn whole and the top covers their hips
			var cut := _torso_cut()
			var bottom := int(Sprites.Defs.SHEETS[sheet].h)
			var ts := _torso_shift()
			Sprites.draw_rows(self, sheet, _legs_anim(), _walk_frame(), 0, bottom, Vector2.ZERO)
			Sprites.draw_rows(self, sheet, anim, frame, 0, cut, ts)
			# an arm swung down past the waist, over the legs (art/<sheet>_arms.png, made by tools/pack_pixellab.gd)
			Sprites.draw_rows(self, sheet, anim, frame, 0, bottom, ts, Color.WHITE, "_arms")
		else:
			Sprites.draw(self, sheet, anim, frame)
		if inferno_set() and not dead:
			_draw_blaze()
		elif glacior_set() and not dead:
			_draw_frost_set()
		if not gun_behind:
			_draw_gun(anim)
		_draw_hand_weapon(anim, frame)
	_draw_overlays()


## Which sprite animation and frame to show now: [anim, frame].
func sprite_pose() -> Array:
	var anim := "idle"
	var frame := int(Time.get_ticks_msec() * 0.004)           # idle: slow breathing
	if dead or hurt_timer > 0.0:
		anim = "hurt"
		# the hit jolts the mech, it rocks back, then settles (knocked out: the jolt)
		frame = 0 if dead else mini(int((1.0 - hurt_timer / HURT_TIME) * 3.0), 2)
	elif dash_timer > 0.0:
		anim = "jab"
		frame = 1
	elif attacking:
		anim = ["jab", "jab2", "upper"][combo_step]
		if socket_weapon():
			# a weapon on the arm socket: every hit with the right arm (facing left: the "_l" moves)
			var moves: Array = MELEE_ART[melee].get("combo", ["wthrust", "wswing", "wsmash"])
			anim = moves[combo_step] + ("_l" if facing < 0.0 else "")
		var move := combo_move(combo_step)
		var nf := Sprites.Defs.frame_count(sheet, anim)     # 3 for most sheets, more for a smoother PixelLab creature
		var strike: int = Sprites.Defs.SHEETS[sheet].get("strike", {}).get(anim, -1)
		if strike > 0:     # the wind-up frames play until the hit lands, the strike frames after it
			if attack_timer < move.hit_at:
				frame = mini(int(attack_timer / move.hit_at * strike), strike - 1)
			else:
				frame = mini(strike + int((attack_timer - move.hit_at) / maxf(move.time - move.hit_at, 0.01) * (nf - strike)), nf - 1)
		else:
			frame = mini(int(attack_timer / move.time * nf), nf - 1)
	elif not on_ground():
		anim = "jump"
		frame = 0 if vert_speed > 0.0 else 1
	elif stride > 0.3:
		anim = "walk"
		frame = floori(walk_phase / TAU * Sprites.Defs.frame_count(sheet, "walk"))
	# Gun out (and carried in the hand): the same move with the arm blaster raised.
	if stance == "gun" and GUN_MOUNTS[gun_mount].arm_pose and anim in ["idle", "walk", "jump"]:
		anim = "shoot_" + anim
	if creature:
		# Dreadferno: jaws open while breathing fire or roaring out the Dread Beam
		if not dead and hurt_timer <= 0.0 and (breath_show > 0.0 or beam_charge > 0.0) and not attacking:
			# the head turns to where the fire goes (the Dread Beam always roars straight ahead)
			var pose := "breath" if beam_charge > 0.0 or beam_timer > 0.0 else breath_pose()
			if anim == "walk" and not beaming():
				# breathing on the move: the head turns to the fire, the legs keep walking
				anim = pose + "_walk"
			else:
				anim = pose
				frame = int(Time.get_ticks_msec() * 0.02)
	return [anim, frame]


## The shield bubble and the co-op tag, drawn over the sprite.
func _draw_overlays() -> void:
	# Bulwark / Aegis: a shell of hard light that follows the mech's own outline (shield_art.gd). It snaps on a
	# little too big, pulses, flares when it stops a hit and blinks in its last second.
	if shield_timer > 0.0:
		var col := _shield_color()
		var blink := shield_timer > 1.0 or int(shield_timer * 10.0) % 2 == 0
		var made: Array = ShieldArt.shell(sheet, col)
		if blink and not made.is_empty():
			var d: Dictionary = Sprites.Defs.SHEETS[sheet]
			var tex: Texture2D = made[0]
			var m: float = made[1]
			var pop := 1.0 + 0.35 * shield_pop / SHIELD_POP
			var mid := Vector2(0.0, -d.h * 0.8)
			var glow := 0.78 + 0.14 * sin(Time.get_ticks_msec() * 0.008)
			if shield_flash > 0.0 or shield_pop > 0.0:
				glow = 1.0
			draw_set_transform(Vector2(0.0, -height) + mid - mid * pop, 0.0, Vector2(facing * pop, pop))
			var dst := Rect2((-d.ox - m) * 2.0, (-d.h - m) * 2.0 + 2.0, tex.get_width() * 2.0, tex.get_height() * 2.0)
			var bright := 1.6 if shield_flash > 0.0 else 1.0
			draw_texture_rect(tex, dst, false, Color(bright, bright, bright, glow))
		elif blink:
			draw_set_transform(Vector2(0.0, -height), 0.0, Vector2.ONE)
			var r := 110.0 * size
			draw_circle(Vector2(0.0, -r * 0.8), r, Color(col.r, col.g, col.b, 0.18))
			draw_arc(Vector2(0.0, -r * 0.8), r, 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.8), 4.0)

	# Afterburner Dash: booster flames out of the back and a sonic cone at the nose
	if dash_timer > 0.0 and special == "dash" and ice_dash <= 0.0:
		draw_set_transform(Vector2(0.0, -height), 0.0, Vector2(facing, 1.0))
		var th := tall()
		var flick := 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.06)
		for y in [-th * 0.3, -th * 0.62]:
			draw_colored_polygon(PackedVector2Array([Vector2(-40.0, y - 16.0), Vector2(-40.0 - 170.0 * flick, y), Vector2(-40.0, y + 16.0)]), Color(0.35, 0.78, 1.0, 0.9))
			draw_colored_polygon(PackedVector2Array([Vector2(-40.0, y - 7.0), Vector2(-40.0 - 100.0 * flick, y), Vector2(-40.0, y + 7.0)]), Color.WHITE)
		for k in 3:
			draw_arc(Vector2(40.0 + k * 26.0, -th * 0.5), th * 0.5, deg_to_rad(-58.0), deg_to_rad(58.0), 12, Color(0.86, 0.98, 1.0, 0.9 - k * 0.28), 6.0 - k * 2.0)
		for k in 8:
			var y := -th * (0.1 + 0.11 * k)
			draw_line(Vector2(-60.0, y), Vector2(-200.0 - (k * 53 % 90), y), Color(0.72, 0.96, 1.0, 0.6), 3.0 if k % 2 == 0 else 2.0)

	# Medic's Life Drain: red streams curl out of each drained robot into the Medic, a green cross of light blooms
	# over it, and a green stream carries the partner's share across
	if drain_timer > 0.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var fade := minf(drain_timer, 0.5) * 2.0
		var now := Time.get_ticks_msec() * 0.001
		var chest := Vector2(0.0, -height - 90.0 * size)
		for k in 2:
			var rr := (130.0 + k * 55.0) * (0.9 + 0.1 * sin(now * 5.0 + k))
			var ring := Cfg.ellipse_points(Vector2(0.0, 0.0), rr, rr * 0.28, 28)
			ring.append(ring[0])
			draw_polyline(ring, Color(0.35, 1.0, 0.55, (0.8 - k * 0.4) * fade), 4.0)
		for t in drain_targets:
			if is_instance_valid(t) and t.hp > 0:
				var th = t.get("height")
				var from: Vector2 = t.position - position + Vector2(0.0, -(float(th) if th != null else 0.0) - 60.0)
				var pts := _stream(from, chest, 90.0, now * 9.0 + from.x)
				draw_polyline(pts, Color(0.63, 0.08, 0.16, 0.8 * fade), 14.0)
				draw_polyline(pts, Color(1.0, 0.27, 0.35, fade), 6.0)
				for k in 4:       # drops of stolen health running along the stream
					var at := pts[int(fposmod(now * 1.6 + k * 0.25, 1.0) * (pts.size() - 1))]
					draw_circle(at, 6.0, Color(1.0, 0.82, 0.82, fade))
		var mate = _drain_partner()
		if mate != null:
			var to: Vector2 = mate.position - position + Vector2(0.0, -mate.height - 90.0 * mate.size)
			var pts := _stream(chest, to, 120.0, now * 7.0)
			draw_polyline(pts, Color(0.08, 0.43, 0.17, 0.7 * fade), 14.0)
			draw_polyline(pts, Color(0.35, 1.0, 0.55, fade), 6.0)
			for k in 3:
				var at := pts[int(fposmod(now * 1.4 + k * 0.33, 1.0) * (pts.size() - 1))]
				_draw_cross(at, 9.0, Color(0.8, 1.0, 0.85, fade))
		var over := Vector2(0.0, -height - tall() - 60.0 - 8.0 * sin(now * 4.0))
		draw_circle(over, 62.0, Color(0.2, 0.9, 0.4, 0.22 * fade))
		_draw_cross(over, 40.0, Color(0.24, 0.9, 0.43, fade))
		_draw_cross(over, 30.0, Color(0.86, 1.0, 0.9, fade))
		for k in 3:       # little plus signs floating up
			var f := fposmod(now * 0.7 + k * 0.33, 1.0)
			_draw_cross(Vector2((k - 1) * 46.0, -height - tall() * (0.5 + 0.6 * f)), 8.0, Color(0.6, 1.0, 0.68, fade * (1.0 - f)))

	# Co-op: "P1" / "P2" over the head (and the countdown while knocked out)
	if tag != "":
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var font := ThemeDB.fallback_font
		var text := "%s  %d" % [tag, ceili(respawn_in)] if dead and respawn_in > 0.0 else tag
		var top := Vector2(0.0, -height - (60.0 if dead else 180.0 * size))
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var at := top + Vector2(-w * 0.5, -14.0)
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, Color(0.05, 0.05, 0.1))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, tag_color)
		draw_colored_polygon(PackedVector2Array([top + Vector2(-8.0, -6.0), top + Vector2(8.0, -6.0), top + Vector2(0.0, 4.0)]), tag_color)


## A stream of energy from a to b that arcs up by `arc` and wriggles (Life Drain).
func _stream(a: Vector2, b: Vector2, arc: float, phase: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 17:
		var f := i / 16.0
		pts.append(a.lerp(b, f) + Vector2(0.0, -sin(PI * f) * arc + sin(f * 12.0 + phase) * 8.0 * sin(PI * f)))
	return pts


## A plus sign (the Medic's cross), `r` from the middle to the end of an arm.
func _draw_cross(at: Vector2, r: float, col: Color) -> void:
	draw_rect(Rect2(at + Vector2(-r * 0.32, -r), Vector2(r * 0.64, r * 2.0)), col)
	draw_rect(Rect2(at + Vector2(-r, -r * 0.32), Vector2(r * 2.0, r * 0.64)), col)


## Guns are drawn over the sprite (any mech can hold any gun): on the shoulder mount,
## behind the head, turned to the aim; or the older hand gun over the arm.
func _draw_gun(anim: String) -> void:
	var outline := Color(0.08, 0.06, 0.12)
	if gun_shown(anim):
		var id := current_gun()
		var g: Dictionary = Weapons.GUNS[id]
		var col := Color(g.color)
		var mz := muzzle_offset()
		var m := Vector2(mz.x - gun_kick, -mz.y)
		var flash_at := m + Vector2(6.0, 0.0)
		var look: String = g.look
		var mount: Dictionary = GUN_MOUNTS[gun_mount]
		var turned := false
		if mount.has("pivot"):
			# shoulder mount: a short post on the shoulder, then the gun turned to the aim
			var pv := gun_pivot(id) * Vector2(1.0, -1.0)
			var shoulder_top := -112.0 * size   # the post goes down into the shoulder
			if Sprites.Defs.SHEETS.has(sheet) and Sprites.Defs.SHEETS[sheet].has("gun_pivot"):
				shoulder_top = pv.y + 16.0 * size     # the gun sits right on the hull: a stub of a post
			if not GUN_ART.has(id):     # a picture gun has its own mount block
				draw_rect(Rect2(pv.x - 9.0, pv.y, 18.0, shoulder_top - pv.y), outline)
				draw_rect(Rect2(pv.x - 7.0, pv.y, 14.0, shoulder_top - pv.y - 2.0), Color("4a505c"))
				draw_circle(pv, 10.0, outline)
				draw_circle(pv, 8.0, Color("6e7682"))
			var al := aim_local()
			var flip := 1.0 if al.x >= -0.01 else -1.0      # aiming behind: turn the gun round, not upside down
			var body := Transform2D(0.0, _body_scale(), 0.0, Vector2(-facing * recoil, -height))
			# bigger for rarer guns and bigger mechs (gun_scale): drawn in the gun's own space
			var gs := gun_scale(id)
			draw_set_transform_matrix(body * Transform2D(-atan2(al.y, absf(al.x)) * flip, Vector2(flip * gs, gs), 0.0, pv))
			turned = true
			look = gun_look(id)
			m = gun_barrel_vec(id) + Vector2(-gun_kick / gs, 0.0)   # the kick slides the gun back along its barrel
			flash_at = m + Vector2(6.0, 0.0)
			if g.rarity == "Mythical":
				_draw_mythic_aura(m)
			if GUN_ART.has(id):
				_draw_gun_art(id, gs)
				if id == "void_warper":
					_draw_void_art_fx(id, gs)
				if id == "nuke_cannon":
					_draw_nuke_art_fx(id, gs)
				look = "art"
		match look:
			"spread":
				draw_rect(Rect2(m + Vector2(-48.0, -14.0), Vector2(40.0, 26.0)), outline)
				draw_rect(Rect2(m + Vector2(-46.0, -12.0), Vector2(36.0, 22.0)), col)
				draw_rect(Rect2(m + Vector2(-46.0, -12.0), Vector2(36.0, 4.0)), col.lightened(0.3))
				for k in 3:
					draw_rect(Rect2(m + Vector2(-10.0, -13.0 + k * 9.0), Vector2(16.0, 6.0)), outline)
			"rocket":
				draw_rect(Rect2(m + Vector2(-90.0, -46.0), Vector2(96.0, 30.0)), outline)
				draw_rect(Rect2(m + Vector2(-88.0, -44.0), Vector2(92.0, 26.0)), col)
				draw_rect(Rect2(m + Vector2(-88.0, -44.0), Vector2(92.0, 6.0)), col.lightened(0.2))
				draw_rect(Rect2(m + Vector2(-2.0, -44.0), Vector2(8.0, 26.0)), Color("2c2f36"))
				flash_at = m + Vector2(6.0, -30.0)
			"rifle":
				draw_rect(Rect2(m + Vector2(-40.0, -10.0), Vector2(72.0, 18.0)), outline)
				draw_rect(Rect2(m + Vector2(-38.0, -8.0), Vector2(68.0, 14.0)), col)
				draw_rect(Rect2(m + Vector2(-38.0, -8.0), Vector2(68.0, 4.0)), col.lightened(0.35))
				draw_rect(Rect2(m + Vector2(-20.0, -16.0), Vector2(20.0, 8.0)), outline)
				flash_at = m + Vector2(34.0, -1.0)
			"twin":
				for k in 2:
					draw_rect(Rect2(m + Vector2(-30.0, -14.0 + k * 14.0), Vector2(52.0, 10.0)), outline)
					draw_rect(Rect2(m + Vector2(-28.0, -12.0 + k * 14.0), Vector2(48.0, 6.0)), col)
				flash_at = m + Vector2(24.0, 0.0)
			"tube":
				draw_rect(Rect2(m + Vector2(-36.0, -14.0), Vector2(60.0, 26.0)), outline)
				draw_rect(Rect2(m + Vector2(-34.0, -12.0), Vector2(56.0, 22.0)), col)
				draw_rect(Rect2(m + Vector2(-34.0, -12.0), Vector2(56.0, 5.0)), col.lightened(0.3))
				draw_rect(Rect2(m + Vector2(16.0, -14.0), Vector2(8.0, 26.0)), Color("2c2f36"))
				flash_at = m + Vector2(28.0, 0.0)
			"tank":
				draw_rect(Rect2(m + Vector2(-58.0, -38.0), Vector2(26.0, 34.0)), outline)
				draw_rect(Rect2(m + Vector2(-56.0, -36.0), Vector2(22.0, 30.0)), col)
				draw_rect(Rect2(m + Vector2(-56.0, -36.0), Vector2(22.0, 6.0)), col.lightened(0.3))
				draw_rect(Rect2(m + Vector2(-34.0, -8.0), Vector2(56.0, 14.0)), outline)
				draw_rect(Rect2(m + Vector2(-32.0, -6.0), Vector2(52.0, 10.0)), Color("6e7682"))
				flash_at = m + Vector2(24.0, -1.0)
			"fusion":
				_draw_fusion_gun(m, col, outline)
				flash_at = m + Vector2(38.0, 0.0)
			"rack":
				_draw_rack_gun(m, outline)
				flash_at = m + Vector2(40.0, 0.0)
			"void":
				_draw_void_gun(m, outline)
				flash_at = m + Vector2(16.0, 0.0)
			"fang":
				_draw_fang_gun(m, outline)
				flash_at = m + Vector2(14.0, 0.0)
			"nuke":
				_draw_nuke_gun(m, outline)
				flash_at = m + Vector2(2.0, 0.0)
			"dish":
				draw_rect(Rect2(m + Vector2(-30.0, -8.0), Vector2(40.0, 14.0)), outline)
				draw_rect(Rect2(m + Vector2(-28.0, -6.0), Vector2(36.0, 10.0)), Color("6e7682"))
				draw_colored_polygon(PackedVector2Array([m + Vector2(8, -6), m + Vector2(26, -22), m + Vector2(30, -22),
					m + Vector2(30, 22), m + Vector2(26, 22), m + Vector2(8, 6)]), col)
				flash_at = m + Vector2(34.0, 0.0)
		if look == "twin":
			flash_at += Vector2(0.0, -7.0 if twin_side == 0 else 7.0)   # alternate barrels
		if muzzle_flash > 0.0:
			_draw_flash(flash_at, m)
		if turned:
			draw_set_transform(Vector2(-facing * recoil, -height), 0.0, _body_scale())



## A PixelLab gun picture in the turned gun's own space (the pivot at the origin, x along the barrel).
func _draw_gun_art(id: String, gs: float) -> void:
	var a: Dictionary = GUN_ART[id]
	if not _gun_tex.has(id):
		_gun_tex[id] = load(a.tex)
	var tex: Texture2D = _gun_tex[id]
	if tex == null:
		return
	var u: float = 2.0 / GUN_SCALE.get(Weapons.GUNS[id].rarity, 1.2)    # one picture pixel, before gs
	var at: Vector2 = -a.pivot * u + Vector2(-gun_kick / gs, 0.0)       # the kick slides it back
	draw_texture_rect(tex, Rect2(at, tex.get_size() * u), false)

## The Nuclear Cannon picture comes alive: the radiation window and the muzzle pulse with a green glow
## (brighter while firing).
func _draw_nuke_art_fx(id: String, gs: float) -> void:
	var u: float = 2.0 / GUN_SCALE.get(Weapons.GUNS[id].rarity, 1.2)
	var a: Dictionary = GUN_ART[id]
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
	var hot := clampf(muzzle_flash * 6.0, 0.0, 1.0)
	var kick := Vector2(-gun_kick / gs, 0.0)
	var win: Vector2 = (a.get("core", a.pivot) - a.pivot) * u + kick     # the radiation window
	draw_circle(win, 11.0 * u, Color(0.45, 1.0, 0.3, 0.10 + 0.10 * pulse + 0.3 * hot))
	var mz: Vector2 = (a.muzzle - a.pivot) * u + kick
	draw_circle(mz, 7.0 * u, Color(0.6, 1.0, 0.4, 0.10 + 0.08 * pulse + 0.4 * hot))


## The Void Warper picture comes alive: the void core swirls and pulses (brighter while firing) and
## wisps of pink and purple energy stream back along the barrel, like the old drawn version.
func _draw_void_art_fx(id: String, gs: float) -> void:
	var u: float = 2.0 / GUN_SCALE.get(Weapons.GUNS[id].rarity, 1.2)
	var ms := Time.get_ticks_msec() * 0.001
	var hot := clampf(muzzle_flash * 12.0, 0.0, 1.0)
	var a0: Dictionary = GUN_ART[id]
	var c: Vector2 = (a0.get("core", a0.pivot) - a0.pivot) * u + Vector2(-gun_kick / gs, 0.0)     # the core, sliding back with the kick
	var r := (4.0 + 0.6 * sin(ms * 9.0) + hot * 1.5) * u
	draw_circle(c, r + 1.5 * u, Color(0.7, 0.2, 1.0, 0.25 + hot * 0.3))
	draw_circle(c, r * 0.55, Color(0.08, 0.0, 0.14, 0.85))
	for i in 3:     # it swirls
		var a := ms * 5.0 + TAU * i / 3.0
		draw_arc(c, r * 0.8, a, a + 1.6, 6, Color(1.0, 0.45, 0.95, 0.9), 1.2 * u)
	var barrel: float = (GUN_ART[id].muzzle.x - GUN_ART[id].get("core", GUN_ART[id].pivot).x) * u
	for side in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for j in 8:
			var x := barrel - j * barrel / 7.0
			pts.append(c + Vector2(x, side * (7.5 + j * 0.4) * u + sin(ms * 10.0 + j * 0.9 + side) * 1.5 * u))
		draw_polyline(pts, Color(1.0, 0.3, 0.85, 0.45 + hot * 0.45), 1.2 * u)
		for p in pts.size():
			pts[p] += Vector2(0.0, side * 1.6 * u)
		draw_polyline(pts, Color(0.6, 0.25, 1.0, 0.35 + hot * 0.45), 1.0 * u)


## A melee weapon in the mech's fist, drawn over the sprite.
func _draw_hand_weapon(anim: String, frame: int) -> void:
	var outline := Color(0.08, 0.06, 0.12)
	if not melee_weapon().is_empty() and not dead and not anim.begins_with("shoot"):
		_draw_melee_weapon(anim, frame)


## The muzzle flash, in the gun's own style (Weapons.FEEL "flash"). Drawn in the gun's
## space: +x points out of the barrel. f = the muzzle, m = the gun's front end.
func _draw_flash(f: Vector2, m: Vector2) -> void:
	var fe: Dictionary = flash_feel
	var t := 1.0 - muzzle_flash / maxf(flash_len, 0.001)    # 0 just fired -> 1 gone
	var a := 1.0 - t
	var s: float = fe.get("size", 1.0) * size
	var col := Color(fe.get("col", "ffd34a"))
	var hot := Color(1.0, 0.97, 0.85, a)
	var c2 := Color(col.r, col.g, col.b, a)
	match fe.get("flash", "star"):
		"ring":
			draw_circle(f, 16.0 * s * (1.0 - t * 0.4), Color(col.r, col.g, col.b, a * 0.6))
			draw_circle(f, 8.0 * s, hot)
			draw_arc(f, (12.0 + 26.0 * t) * s, 0.0, TAU, 16, c2, 3.0 * a + 1.0)
		"star":
			var rot := randf() * 0.6 - 0.3
			var pts := PackedVector2Array()
			for i in 8:
				var ang := rot + TAU * i / 8.0
				var rr: float = (30.0 if i == 0 else (16.0 if i % 2 == 0 else 6.0)) * s
				pts.append(f + Vector2(cos(ang), sin(ang)) * rr)
			draw_colored_polygon(pts, c2)
			draw_circle(f, 6.0 * s, hot)
		"cone":
			# a big shotgun blast: a wide cone, two side jets and a white-hot core
			var L := 70.0 * s * (0.7 + t * 0.5)
			draw_colored_polygon(PackedVector2Array([f + Vector2(0, -12) * s, f + Vector2(L, -26.0 * s), f + Vector2(L * 1.15, 0),
				f + Vector2(L, 26.0 * s), f + Vector2(0, 12) * s]), Color(col.r, col.g, col.b, a * 0.85))
			for side in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([f, f + Vector2(18.0, side * 30.0) * s, f + Vector2(8.0, side * 6.0) * s]), c2)
			draw_colored_polygon(PackedVector2Array([f + Vector2(0, -7) * s, f + Vector2(L * 0.6, 0), f + Vector2(0, 7) * s]), hot)
		"flame", "frost":
			var frost: bool = fe.flash == "frost"
			for i in 3:
				var p := f + Vector2((6.0 + i * 10.0) * s, randf_range(-4.0, 4.0) * s)
				var r := (7.0 + i * 3.0 + randf() * 3.0) * s
				draw_circle(p, r, Color(col.r, col.g, col.b, a * (0.8 - i * 0.2)))
			draw_circle(f + Vector2(4.0, 0.0) * s, 5.0 * s, Color(1.0, 1.0, 1.0, a) if frost else hot)
		"beam":
			draw_line(f, f + Vector2(110.0 * s, 0.0), Color(col.r, col.g, col.b, a * 0.5), 12.0 * s)
			draw_line(f, f + Vector2(110.0 * s, 0.0), hot, 3.0)
			draw_circle(f, 11.0 * s, Color(col.r, col.g, col.b, a * 0.7))
			draw_circle(f, 5.0 * s, hot)
		"fusion":
			# molten lava bursting out of the nozzle: a glowing blob, a white-hot core and spitting drops
			draw_circle(f, 20.0 * s * (1.0 - t * 0.3), Color(0.85, 0.15, 0.0, a * 0.5))
			draw_circle(f, 13.0 * s, Color(col.r, col.g, col.b, a))
			draw_circle(f, 7.0 * s, hot)
			for i in 4:
				var ang := randf_range(-1.2, 1.2)
				draw_circle(f + Vector2(cos(ang), sin(ang)) * randf_range(16.0, 30.0) * s, randf_range(2.0, 4.0) * s, Color(1.0, 0.7, 0.2, a))
		"nuke":
			# a blinding green-white burst between the two prongs, a shock ring and green sparks
			draw_circle(f, 30.0 * s * (1.0 - t * 0.3), Color(col.r, col.g, col.b, a * 0.4))
			draw_arc(f, (14.0 + 40.0 * t) * s, 0.0, TAU, 20, Color(0.85, 1.0, 0.7, a), 4.0 * a + 1.0)
			draw_circle(f, 14.0 * s * (1.0 - t * 0.5), Color(0.9, 1.0, 0.75, a))
			draw_circle(f, 7.0 * s, hot)
			for i in 6:
				var ang := randf_range(-1.4, 1.4)
				draw_line(f + Vector2(cos(ang), sin(ang)) * 12.0 * s, f + Vector2(cos(ang), sin(ang)) * randf_range(30.0, 50.0) * s,
					Color(0.6, 1.0, 0.4, a), 2.5)
		"void":
			# the void orb swells, a dark ring snaps open and pink crackles fly off it
			draw_circle(f, 22.0 * s * (1.0 - t * 0.3), Color(0.6, 0.15, 0.9, a * 0.45))
			draw_arc(f, (10.0 + 24.0 * t) * s, 0.0, TAU, 16, Color(col.r, col.g, col.b, a), 3.0)
			draw_circle(f, 8.0 * s, Color(0.06, 0.0, 0.1, a))
			for i in 4:
				var ang := randf_range(-1.3, 1.3)
				var p0 := f + Vector2(cos(ang), sin(ang)) * 10.0 * s
				var p1 := f + Vector2(cos(ang), sin(ang)) * randf_range(22.0, 34.0) * s + Vector2(randf_range(-5, 5), randf_range(-5, 5))
				draw_line(p0, p1, Color(1.0, 0.5, 0.95, a) if i % 2 == 0 else Color(0.75, 0.72, 0.8, a), 2.0)
		"arc":
			# lightning crackles out of the coil
			for k in 3:
				var pts := PackedVector2Array([f])
				var ang := (k - 1) * 0.7
				for i in 4:
					pts.append(f + Vector2(cos(ang), sin(ang)) * (i + 1) * 12.0 * s + Vector2(randf_range(-6, 6), randf_range(-6, 6)))
				draw_polyline(pts, Color(col.r, col.g, col.b, a * 0.6), 5.0)
				draw_polyline(pts, Color(1, 1, 1, a), 2.0)
			draw_circle(f, 9.0 * s, hot)
		"backblast":
			draw_circle(f, 14.0 * s * (1.0 - t * 0.5), c2)
			draw_circle(f, 7.0 * s, hot)
			# fire blasting out of the back of the tube
			var back := Vector2(m.x - 96.0 * size, f.y)
			var L := 60.0 * s * (0.6 + t)
			draw_colored_polygon(PackedVector2Array([back + Vector2(0, -12) * s, back + Vector2(-L, -22.0 * s), back + Vector2(-L * 1.2, 0),
				back + Vector2(-L, 22.0 * s), back + Vector2(0, 12) * s]), Color(col.r, col.g * 0.8, col.b * 0.5, a * 0.8))
			draw_colored_polygon(PackedVector2Array([back + Vector2(0, -6) * s, back + Vector2(-L * 0.6, 0), back + Vector2(0, 6) * s]), hot)
		"rail":
			# a blinding streak, a double shock ring and flares out of the sides
			draw_line(f, f + Vector2(200.0 * s, 0.0), Color(col.r, col.g, col.b, a * 0.45), 22.0 * s * a + 2.0)
			draw_line(f, f + Vector2(200.0 * s, 0.0), hot, 5.0)
			draw_arc(f, (14.0 + 40.0 * t) * s, 0.0, TAU, 20, c2, 4.0 * a + 1.0)
			draw_arc(f + Vector2(30.0, 0.0) * s, (8.0 + 26.0 * t) * s, 0.0, TAU, 16, c2, 3.0 * a + 1.0)
			draw_line(f + Vector2(0.0, -34.0) * s, f + Vector2(0.0, 34.0) * s, Color(1, 1, 1, a * 0.8), 4.0)
			draw_circle(f, 12.0 * s, hot)
		"wave":
			for i in 3:
				var rr := (14.0 + i * 12.0 + t * 30.0) * s
				draw_arc(f + Vector2(i * 6.0, 0.0), rr, -0.9, 0.9, 10, Color(col.r, col.g, col.b, a * (1.0 - i * 0.25)), 4.0)
			draw_circle(f, 7.0 * s, hot)
		"fan":
			for k in 3:
				var ang := (k - 1) * 0.45
				var d := Vector2(cos(ang), sin(ang))
				var n := Vector2(-d.y, d.x)
				draw_colored_polygon(PackedVector2Array([f + n * 6.0 * s, f + d * 34.0 * s, f - n * 6.0 * s]), c2)
			draw_circle(f, 8.0 * s, hot)
		"splat":
			for i in 4:
				draw_circle(f + Vector2(randf_range(2, 22), randf_range(-10, 10)) * s, randf_range(4.0, 8.0) * s, c2)
			draw_circle(f, 6.0 * s, Color(0.85, 1.0, 0.7, a))
		"spark":
			for i in 7:
				var ang := randf_range(-1.0, 1.0)
				var d := Vector2(cos(ang), sin(ang))
				draw_line(f + d * 6.0 * s, f + d * randf_range(20.0, 40.0) * s, c2, 3.0)
			draw_circle(f, 7.0 * s, hot)
		"puff":
			draw_circle(f + Vector2(10.0 * t, 0.0) * s, (10.0 + 18.0 * t) * s, Color(0.85, 0.82, 0.78, a * 0.7))
			draw_circle(f, 8.0 * s * a, Color(1.0, 0.7, 0.3, a))


## A melee weapon from the Armoury, held in the near hand. While a combo move plays it
## swings through an arc (with a trail), otherwise it rests the way the pipe does.
## True when the mech has an arm-socket melee weapon (MELEE_ART) and a sheet that knows its sockets.
func socket_weapon() -> bool:
	return MELEE_ART.has(melee) and _melee_tex.has(melee) and not _socket_table().is_empty()


## art/<sheet>_sockets.json (tools/pack_pixellab.gd), {} when the sheet has none.
func _socket_table() -> Dictionary:
	if not _sockets.has(sheet):
		var path := "res://art/" + sheet + "_sockets.json"
		_sockets[sheet] = load(path).data if ResourceLoader.exists(path) else {}
	return _sockets[sheet]


## The right arm's sockets for this move: facing left the picture is flipped, so they are the far arm's
## ("@l"). [] when the sheet has none for it.
func _socket_list(anim: String) -> Array:
	var table := _socket_table()
	if facing < 0.0 and table.has(anim + "@l"):
		return table[anim + "@l"]
	return table.get(anim, [])


func _socket_behind(anim: String, frame: int) -> bool:
	if not socket_weapon() or dead or anim.begins_with("shoot"):
		return false
	var list := _socket_list(anim)
	return not list.is_empty() and _sock_behind(list[posmod(frame, list.size())])


## An arm-socket melee picture on the right fist of this frame (MELEE_ART), drawn in the pass it belongs
## to (behind: before the body). false = not one, draw the old way.
func _draw_socket_weapon(anim: String, frame: int, behind: bool) -> bool:
	if not socket_weapon():
		return false
	var list := _socket_list(anim)
	if list.is_empty():
		return false
	var s: Array = list[posmod(frame, list.size())]
	if _sock_behind(s) != behind:
		return true     # drawn in the other pass
	if attacking and not behind:
		_draw_socket_trail(list)
	var tex: Texture2D = _melee_tex[melee]
	var at := (Vector2(s[0], s[1]) + _torso_shift() * 2.0) * _attach_k()
	var u := 2.0 * size     # one picture pixel
	var base := Transform2D(0.0, _body_scale(), 0.0, Vector2(-facing * recoil, -height))
	var forearm := float(s[2])
	var angle := forearm
	if attacking and MELEE_ART[melee].has("angles") and anim.begins_with("w"):
		var turn: Array = MELEE_ART[melee].angles[combo_step]
		angle = turn[posmod(frame, turn.size())]     # swung by its own angle, not pointed along the forearm
	var art: Dictionary = MELEE_ART[melee]
	if art.has("pivot"):
		# a swivel joint: the cuff stays on the forearm, the rest swings round the pivot (the ball)
		var cut: float = art.split
		var piv: Vector2 = art.pivot
		var h := tex.get_height()
		draw_set_transform_matrix(base * Transform2D(forearm, Vector2(u, u), 0.0, at))
		draw_texture_rect_region(tex, Rect2(-art.socket, Vector2(cut, h)), Rect2(0, 0, cut, h))
		var swing := Transform2D(forearm, Vector2(u, u), 0.0, at) * Transform2D(angle - forearm, Vector2.ONE, 0.0, piv - art.socket)
		draw_set_transform_matrix(base * swing)
		draw_texture_rect_region(tex, Rect2(Vector2(cut, 0) - piv, Vector2(tex.get_width() - cut, h)), Rect2(cut, 0, tex.get_width() - cut, h))
	else:
		draw_set_transform_matrix(base * Transform2D(angle, Vector2(u, u), 0.0, at))
		draw_texture(tex, -art.socket)
	var teeth: Array = art.get("teeth", [])
	if not teeth.is_empty():
		_draw_saw_teeth(teeth, art.socket)
	draw_set_transform_matrix(base)
	if MELEE_ART[melee].has("ball") and not behind:
		_draw_chain_ball(Vector2(s[0], s[1]) + _torso_shift() * 2.0, float(s[2]), u)
	return true


## The Buzz Cleaver's chain of saw teeth, in picture pixels (the weapon's transform is already set): a row of
## little dark teeth that crawls along the bottom edge, fast while swinging.
func _draw_saw_teeth(teeth: Array, socket: Vector2) -> void:
	var pitch := 4.0
	var run := fmod(Time.get_ticks_msec() * (0.03 if attacking else 0.004), pitch)
	var x: float = teeth[0] + run
	while x < float(teeth[1]):
		var p := Vector2(floorf(x), teeth[2]) - socket
		draw_rect(Rect2(p, Vector2(2.0, 1.0)), Color("23252b"))
		draw_rect(Rect2(p + Vector2(0.0, 1.0), Vector2(1.0, 1.0)), Color("23252b"))
		x += pitch


## The Wrecking Ball: a chain from the end of the cuff, with the spiked ball on it. Hanging, it swings a little
## as the mech walks; in a swing it is thrown out along the arm and spins, so it flies at the robots.
func _draw_chain_ball(sock: Vector2, ang: float, u: float) -> void:
	var a: Dictionary = MELEE_ART[melee]
	var rot := Transform2D(ang, Vector2.ONE, 0.0, Vector2.ZERO)
	# the weapon is placed at sock * _attach_k() and drawn at u per picture pixel: the anchor sits there, not at sock * size
	var start: Vector2 = sock * _attach_k() + rot * ((a.anchor - a.socket) * u)
	var ball: Vector2
	var spin := 0.0
	var link_r := 2.6 * u * size
	if attacking:
		var move := combo_move(combo_step)
		var q := clampf(attack_timer / move.time, 0.0, 1.0)
		var out := lerpf(14.0, 40.0, sin(q * PI)) * u * size
		ball = start + Vector2.from_angle(ang) * out
		spin = Time.get_ticks_msec() * 0.012
	else:
		var sway := sin(walk_phase * 0.5 + Time.get_ticks_msec() * 0.003) * 0.35
		ball = start + Vector2(sin(sway), cos(sway)) * 20.0 * u * size
	var edge := Color(0.08, 0.06, 0.12)
	for i in 6:
		var p := start.lerp(ball, (i + 0.5) / 6.0)
		draw_circle(p, link_r + u * 0.5, edge)
		draw_circle(p, link_r, Color("8a909a"))
	var bt: Texture2D = _melee_tex[melee + "_ball"]
	var base := Transform2D(0.0, _body_scale(), 0.0, Vector2(-facing * recoil, -height))
	draw_set_transform_matrix(base * Transform2D(spin, Vector2(u, u), 0.0, ball))
	draw_texture(bt, -a.ball_c)
	draw_set_transform_matrix(base)


## The swing trail of an arm-socket weapon: a fading ribbon swept by the weapon's outer half,
## from where this punch started to where the fist is now (between the frames' sockets).
func _draw_socket_trail(list: Array) -> void:
	var move := combo_move(combo_step)
	var q := clampf(attack_timer / maxf(move.hit_at * 1.5, 0.01), 0.0, 1.0)
	var fade := (1.0 - clampf((attack_timer - move.hit_at) / maxf(move.time - move.hit_at, 0.01), 0.0, 1.0)) * minf(q * 3.0, 1.0)
	if fade < 0.02 or list.size() < 2:
		return
	var a: Dictionary = MELEE_ART[melee]
	var reach: float = (a.tip - a.socket.x) * 2.0 * size
	var t := clampf(attack_timer / move.time * list.size(), 0.0, list.size() - 1.0)
	var col := Color(melee_weapon().color).lightened(0.4)
	var steps := 10
	var prev := []
	for i in steps + 1:
		var f := t * i / steps
		var k := mini(int(f), list.size() - 2)
		var s0: Array = list[k]
		var s1: Array = list[k + 1]
		var w := f - k
		var at := Vector2(lerpf(s0[0], s1[0], w), lerpf(s0[1], s1[1], w)) * _attach_k()
		var d := Vector2.from_angle(lerp_angle(float(s0[2]), float(s1[2]), w))
		var inner := at + d * reach * 0.45
		var outer := at + d * reach * 1.05
		# a glowing streak behind the tip, so a straight jab shows a trail too (it widens towards the tip)
		var n := Vector2(-d.y, d.x) * 7.0 * size * float(i) / steps
		if i > 0:
			var alpha := fade * float(i) / steps
			# draw_primitive, not draw_colored_polygon: a straight jab makes flat quads that can't be triangulated
			var c1 := Color(col.r, col.g, col.b, alpha * 0.45)
			var c2 := Color(col.r, col.g, col.b, alpha * 0.8)
			draw_primitive(PackedVector2Array([prev[0], prev[1], outer, inner]), PackedColorArray([c1, c1, c1, c1]), PackedVector2Array())
			draw_primitive(PackedVector2Array([prev[1] + prev[2], outer + n, outer - n, prev[1] - prev[2]]), PackedColorArray([c2, c2, c2, c2]), PackedVector2Array())
		prev = [inner, outer, n]


func _draw_melee_weapon(anim: String, _frame: int) -> void:
	if _draw_socket_weapon(anim, _frame, false):
		return
	var w := melee_weapon()
	var col := Color(w.color)
	var look: String = w.look
	var outline := Color(0.08, 0.06, 0.12)
	var grip := Vector2(68.0, -104.0) * size
	var d := Vector2(1.0, -0.3).normalized()
	var swing_from := 0.0
	var swing_now := 0.0
	var trail_a := 0.0
	var thrust := 0.0
	var pivot := Vector2(30.0, -128.0) * size
	var arm := 50.0 * size
	if attacking:
		var move := combo_move(combo_step)
		# start angle -> end angle of the swing (0 = straight ahead, negative = up)
		var arcs := {"jab": [0.55, -0.2], "jab2": [-1.7, 0.55], "upper": [1.2, -1.45]}
		if look == "lance":
			arcs = {"jab": [0.05, -0.05], "jab2": [0.15, 0.05], "upper": [0.1, -0.35]}
		var ab: Array = arcs.get(anim, [0.5, -0.2])
		var q := clampf(attack_timer / maxf(move.hit_at * 1.5, 0.01), 0.0, 1.0)
		var e := 1.0 - pow(1.0 - q, 3.0)
		# aim assist: the whole swing tilts in towards the robot it is going for
		swing_from = ab[0] + melee_tilt
		swing_now = lerpf(ab[0], ab[1], e) + melee_tilt
		d = Vector2(cos(swing_now), sin(swing_now))
		if look == "lance":
			thrust = sin(clampf(attack_timer / move.time, 0.0, 1.0) * PI) * 55.0 * size
		grip = pivot + d * (arm + thrust)
		trail_a = (1.0 - clampf((attack_timer - move.hit_at) / maxf(move.time - move.hit_at, 0.01), 0.0, 1.0)) * minf(q * 3.0, 1.0)
	else:
		match anim:
			"hurt":
				grip = Vector2(36.0, -130.0) * size
				d = Vector2(0.3, -0.95)
			"jump":
				grip = Vector2(60.0, -118.0) * size
				d = Vector2(0.75, -0.65)
		if look == "hammer":
			d = Vector2(0.25, -0.97)       # resting on the shoulder, head up
		elif look == "ball" and anim != "hurt":
			d = Vector2(0.9, 0.0)
	var L: float = {"baton": 70.0, "wrench": 70.0, "saber": 100.0, "cleaver": 82.0, "lance": 150.0,
		"ball": 85.0, "hammer": 84.0, "flame_blade": 108.0, "rift_axe": 112.0}.get(look, 70.0) * size
	var n := Vector2(-d.y, d.x)

	# the swing trail: a fading fan from where the swing started to where the weapon is now
	if trail_a > 0.02 and look != "lance":
		var glow: bool = w.get("glow", false)
		var tc := col.lightened(0.4) if glow else Color(1.0, 1.0, 1.0)
		var r0 := arm + L * 0.35
		var r1 := arm + L * 1.05
		var steps := 8
		for i in steps:
			var a0 := lerpf(swing_from, swing_now, float(i) / steps)
			var a1 := lerpf(swing_from, swing_now, float(i + 1) / steps)
			var alpha := trail_a * (0.55 if glow else 0.3) * float(i + 1) / steps
			draw_colored_polygon(PackedVector2Array([pivot + Vector2(cos(a0), sin(a0)) * r0, pivot + Vector2(cos(a0), sin(a0)) * r1,
				pivot + Vector2(cos(a1), sin(a1)) * r1, pivot + Vector2(cos(a1), sin(a1)) * r0]), Color(tc.r, tc.g, tc.b, alpha))
	elif trail_a > 0.02:
		for i in 3:   # the lance's thrust: speed lines along the shaft
			var off := n * (i - 1) * 12.0 * size
			draw_line(grip - d * 30.0 + off, grip - d * (90.0 + i * 20.0) + off, Color(1, 1, 1, trail_a * 0.5), 3.0)

	var tip := grip + d * L
	match look:
		"baton":
			draw_line(grip - d * 10.0, tip, outline, 14.0)
			draw_line(grip - d * 8.0, grip + d * 16.0, Color("2c2f36"), 10.0)
			draw_line(grip + d * 16.0, tip, Color("3a4a6a"), 9.0)
			draw_line(grip + d * 20.0, tip - d * 4.0, col, 3.0)
			draw_circle(tip, 9.0 * size, Color(col.r, col.g, col.b, 0.5))
			draw_circle(tip, 4.0 * size, Color.WHITE)
			if attacking or int(Time.get_ticks_msec() * 0.011) % 3 == 0:
				for i in 2:
					var sp := tip + Vector2(randf_range(-12, 12), randf_range(-12, 12)) * size
					draw_line(tip, sp, Color(0.8, 0.95, 1.0), 2.0)
		"wrench":
			draw_line(grip - d * 12.0, tip, outline, 16.0)
			draw_line(grip - d * 10.0, tip - d * 4.0, Color("8a909a"), 11.0)
			draw_line(grip - d * 10.0, tip - d * 4.0 - n * 3.0, Color("c0c4cc"), 3.0)
			var head := tip + d * 6.0
			draw_circle(head, 19.0 * size, outline)
			draw_circle(head, 16.0 * size, Color("9aa3ad"))
			draw_circle(head - n * 4.0, 6.0 * size, Color("c8ccd4"))
			# the open jaw
			draw_colored_polygon(PackedVector2Array([head + d * 4.0 - n * 6.0 * size, head + d * 22.0 * size - n * 8.0 * size,
				head + d * 22.0 * size + n * 8.0 * size, head + d * 4.0 + n * 6.0 * size]), Color(0.05, 0.05, 0.08, 0.95))
		"saber":
			var b0 := grip + d * 12.0
			draw_line(grip - d * 16.0, b0, outline, 14.0)
			draw_line(grip - d * 14.0, b0, Color("4a505c"), 9.0)
			draw_line(b0 - n * 12.0 * size, b0 + n * 12.0 * size, outline, 6.0)
			var flick := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.05)
			draw_line(b0, tip, Color(col.r, col.g, col.b, 0.35 * flick), 22.0 * size)
			draw_line(b0, tip, Color(col.r, col.g, col.b, 0.9), 11.0 * size)
			draw_line(b0, tip, Color(1.0, 0.92, 0.96), 4.0 * size)
		"flame_blade":
			_draw_flame_blade(grip, d, n, L, outline)
		"rift_axe":
			_draw_rift_axe(grip, d, n, L, outline)
		"cleaver":
			draw_line(grip - d * 14.0, grip + d * 14.0, outline, 14.0)
			draw_line(grip - d * 12.0, grip + d * 12.0, Color("2c2f36"), 10.0)
			var b0 := grip + d * 10.0
			var blade := PackedVector2Array([b0 - n * 6.0 * size, tip - n * 6.0 * size, tip + n * 18.0 * size, b0 + n * 22.0 * size])
			draw_colored_polygon(blade, outline)
			draw_colored_polygon(PackedVector2Array([b0 - n * 3.0 * size + d * 2.0, tip - n * 3.0 * size - d * 2.0,
				tip + n * 15.0 * size - d * 2.0, b0 + n * 19.0 * size + d * 2.0]), Color("9aa3ad"))
			draw_line(b0 - n * 2.0 * size, tip - n * 2.0 * size, col, 5.0 * size)   # orange spine
			# the chain of teeth runs round the edge (fast while swinging)
			var run := fmod(Time.get_ticks_msec() * (0.4 if attacking else 0.05), 12.0)
			var k := 0.0
			while k < L - 14.0:
				var p := b0 + d * (k + run) + n * 20.0 * size
				draw_colored_polygon(PackedVector2Array([p, p + d * 6.0 + n * 7.0 * size, p + d * 10.0]), Color("454a54"))
				k += 12.0
		"lance":
			var spike := 28.0 * size
			if attacking and combo_step == COMBO.size() - 1 and attack_hit_done:
				spike += 36.0 * size     # the piston has fired the spike out
			draw_line(grip - d * 40.0, tip, outline, 12.0)
			draw_line(grip - d * 38.0, tip, Color("6e7682"), 7.0)
			draw_line(grip + d * 18.0, grip + d * 56.0, outline, 22.0)
			draw_line(grip + d * 20.0, grip + d * 54.0, col.darkened(0.2), 17.0)
			draw_line(grip + d * 20.0 - n * 5.0, grip + d * 54.0 - n * 5.0, col.lightened(0.3), 4.0)
			draw_line(tip - d * 6.0, tip + d * (spike - 10.0), Color("c0c4cc"), 6.0)
			draw_colored_polygon(PackedVector2Array([tip + d * (spike - 14.0) - n * 11.0 * size, tip + d * (spike + 18.0 * size),
				tip + d * (spike - 14.0) + n * 11.0 * size]), Color("d8dde6"))
			draw_polyline(PackedVector2Array([tip + d * (spike - 14.0) - n * 11.0 * size, tip + d * (spike + 18.0 * size),
				tip + d * (spike - 14.0) + n * 11.0 * size, tip + d * (spike - 14.0) - n * 11.0 * size]), outline, 2.0)
		"ball":
			draw_line(grip - d * 8.0, grip + d * 18.0, outline, 14.0)
			draw_line(grip - d * 6.0, grip + d * 16.0, Color("2c2f36"), 10.0)
			var hand := grip + d * 18.0
			var ball := tip
			if not attacking:
				# hanging from the chain, swinging a little as the mech walks
				var sway := sin(walk_phase * 0.5 + Time.get_ticks_msec() * 0.003) * 0.35
				ball = hand + Vector2(sin(sway), cos(sway)) * 62.0 * size
			for i in 6:
				var p := hand.lerp(ball, (i + 0.5) / 6.0)
				draw_circle(p, 5.0 * size, outline)
				draw_circle(p, 3.5 * size, Color("8a909a"))
			var r := 24.0 * size
			for i in 8:
				var ang := TAU * i / 8.0 + Time.get_ticks_msec() * (0.01 if attacking else 0.0)
				var dd := Vector2(cos(ang), sin(ang))
				var nn := Vector2(-dd.y, dd.x)
				draw_colored_polygon(PackedVector2Array([ball + dd * r * 0.8 + nn * 6.0 * size, ball + dd * (r + 11.0 * size),
					ball + dd * r * 0.8 - nn * 6.0 * size]), Color("c0c4cc"))
			draw_circle(ball, r + 2.0, outline)
			draw_circle(ball, r, col)
			draw_circle(ball + Vector2(-7.0, -8.0) * size, r * 0.35, col.lightened(0.35))
		"hammer":
			draw_line(grip - d * 16.0, tip, outline, 13.0)
			draw_line(grip - d * 14.0, tip, Color("5a3a24"), 8.0)
			var hw := 30.0 * size      # half the head's length (across the handle)
			var hd := 17.0 * size      # half its depth (along the handle)
			var c := tip + d * hd * 0.6
			var head := PackedVector2Array([c - n * hw - d * hd, c + n * hw - d * hd, c + n * hw + d * hd, c - n * hw + d * hd])
			draw_colored_polygon(head, outline)
			var inner := PackedVector2Array([c - n * (hw - 3.0) - d * (hd - 3.0), c + n * (hw - 3.0) - d * (hd - 3.0),
				c + n * (hw - 3.0) + d * (hd - 3.0), c - n * (hw - 3.0) + d * (hd - 3.0)])
			draw_colored_polygon(inner, Color("6e7682"))
			var glow := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.008)
			draw_line(c - n * (hw - 8.0), c + n * (hw - 8.0), Color(col.r, col.g, col.b, glow), 5.0 * size)
			draw_circle(c, 6.0 * size, Color(col.r, col.g, col.b, glow))


## The Inferno Beam, drawn from the player's own design: a chunky black gun body
## that narrows to the nozzle, a raised red reactor box on top with glowing orange
## coils (pulsing, hotter while firing), and a grey barrel sticking out of the back.
## The Inferno Rack, drawn from the player's own design: a black launcher with a box
## of fire on top between two posts, and open jaws at the front holding a flaming
## missile ready to go. (No hand grip: guns sit on the shoulder mount.)
func _draw_rack_gun(m: Vector2, outline: Color) -> void:
	var ms := Time.get_ticks_msec() * 0.001
	var hot := clampf(muzzle_flash * 12.0, 0.0, 1.0)
	var black := Color("1c1a20")
	var edge := Color("3a3640")
	# the main body: rounded at the back, then the two jaws reaching forward
	var body := PackedVector2Array([m + Vector2(-96.0, -8.0), m + Vector2(-86.0, -18.0), m + Vector2(-40.0, -18.0),
		m + Vector2(-30.0, -10.0), m + Vector2(-30.0, 12.0), m + Vector2(-40.0, 16.0), m + Vector2(-90.0, 16.0), m + Vector2(-98.0, 6.0)])
	var top_jaw := PackedVector2Array([m + Vector2(-34.0, -16.0), m + Vector2(2.0, -15.0), m + Vector2(4.0, -11.0), m + Vector2(-32.0, -8.0)])
	var low_jaw := PackedVector2Array([m + Vector2(-34.0, 7.0), m + Vector2(4.0, 9.0), m + Vector2(2.0, 14.0), m + Vector2(-36.0, 15.0)])
	for poly in [body, top_jaw, low_jaw]:
		var rim := Geometry2D.offset_polygon(poly, 2.5)
		if not rim.is_empty():
			draw_colored_polygon(rim[0], outline)
	# the flaming missile sitting in the jaws (it flickers, and flares when fired)
	var tip := m + Vector2(-2.0 + hot * 6.0, 0.0)
	draw_colored_polygon(PackedVector2Array([m + Vector2(-34.0, -7.0), tip + Vector2(-12.0, -7.0), tip, tip + Vector2(-12.0, 7.0),
		m + Vector2(-34.0, 7.0)]), Color("c81e0a"))
	draw_colored_polygon(PackedVector2Array([m + Vector2(-30.0, -4.0), tip + Vector2(-13.0, -4.0), tip + Vector2(-4.0, 0.0),
		tip + Vector2(-13.0, 4.0), m + Vector2(-30.0, 4.0)]), Color("ff8a1a"))
	draw_colored_polygon(PackedVector2Array([m + Vector2(-22.0, -2.0), tip + Vector2(-14.0, -2.0), tip + Vector2(-8.0, 0.0),
		tip + Vector2(-14.0, 2.0), m + Vector2(-22.0, 2.0)]), Color("ffe066").lerp(Color.WHITE, hot))
	draw_colored_polygon(body, black)
	draw_colored_polygon(top_jaw, black)
	draw_colored_polygon(low_jaw, black)
	draw_line(m + Vector2(-86.0, -16.0), m + Vector2(-42.0, -16.0), edge, 2.0)
	draw_line(m + Vector2(-32.0, -14.0), m + Vector2(0.0, -13.0), edge, 2.0)
	# the box of fire on top, between two black posts
	draw_rect(Rect2(m + Vector2(-80.0, -32.0), Vector2(40.0, 16.0)), outline)
	draw_rect(Rect2(m + Vector2(-78.0, -30.0), Vector2(36.0, 13.0)), Color("8a1a12"))
	draw_rect(Rect2(m + Vector2(-78.0, -24.0), Vector2(36.0, 6.0)), Color("ff6a1a").lerp(Color("ffd34a"), 0.5 + 0.5 * sin(ms * 9.0)))
	for px in [-84.0, -42.0]:
		draw_rect(Rect2(m + Vector2(px, -36.0), Vector2(6.0, 22.0)), outline)
		draw_rect(Rect2(m + Vector2(px + 1.0, -35.0), Vector2(4.0, 20.0)), black)
	for k in 5:   # flames leaping out of the top of the box
		var fx := -77.0 + k * 7.0
		var h := 10.0 + 7.0 * (0.5 + 0.5 * sin(ms * 18.0 + k * 1.9)) + hot * 8.0
		draw_colored_polygon(PackedVector2Array([m + Vector2(fx, -30.0), m + Vector2(fx + 3.0, -30.0 - h), m + Vector2(fx + 6.0, -30.0)]),
			Color(1.0, 0.3, 0.08, 0.95) if k % 2 == 0 else Color(1.0, 0.8, 0.25, 0.95))


## A Mythical gun is something special: a pulsing pink and fire-coloured aura round it,
## sparkles circling it and embers rising off it (drawn in the gun's space, under the gun;
## _process also makes it light up the street).
func _draw_mythic_aura(m: Vector2) -> void:
	var ms := Time.get_ticks_msec() * 0.001
	var pulse := 0.5 + 0.5 * sin(ms * 5.0)
	var c := m + Vector2(-46.0, -6.0)          # about the middle of the gun
	var pink := Color("ff5cf0")
	var fire := Color("ff8a1a")
	for k in 4:   # soft glow, largest and faintest first
		var r := 60.0 - k * 12.0 + pulse * 5.0
		var col := pink.lerp(fire, k / 3.0)
		draw_colored_polygon(Cfg.ellipse_points(c, r, r * 0.55), Color(col.r, col.g, col.b, 0.05 + k * 0.025))
	for k in 6:   # sparkles circling the gun
		var a := ms * 2.4 + k * TAU / 6.0
		var p := c + Vector2(cos(a) * 62.0, sin(a) * 28.0)
		var s := 3.0 + 2.0 * sin(ms * 9.0 + k)
		var sc := Color(1.0, 0.85, 1.0, 0.9) if k % 2 == 0 else Color(1.0, 0.8, 0.3, 0.9)
		draw_line(p - Vector2(s * 1.6, 0.0), p + Vector2(s * 1.6, 0.0), sc, 2.0)
		draw_line(p - Vector2(0.0, s * 1.6), p + Vector2(0.0, s * 1.6), sc, 2.0)
	for k in 5:   # embers drifting up off it
		var t := fmod(ms * 0.9 + k * 0.21, 1.0)
		var p := c + Vector2(-50.0 + k * 22.0 + sin(ms * 3.0 + k) * 6.0, -10.0 - t * 50.0)
		draw_circle(p, 3.0 * (1.0 - t) + 1.0, Color(1.0, 0.6 + 0.3 * (1.0 - t), 0.2, 1.0 - t))


## The Void Warper, drawn from the player's own design: a long magenta barrel scribbled
## with purple dark energy, a flared mouth holding a swirling orb of nothing, and wisps
## of pink and purple energy streaming back along the gun. (No hand grip: guns sit on
## the shoulder mount.)
func _draw_void_gun(m: Vector2, outline: Color) -> void:
	var ms := Time.get_ticks_msec() * 0.001
	var hot := clampf(muzzle_flash * 12.0, 0.0, 1.0)
	var pink := Color("ff3ec8")
	var purple := Color("8a2ae0")
	# a faint grey haze round the whole gun (the pencil outline on the drawing)
	draw_colored_polygon(Cfg.ellipse_points(m + Vector2(-48.0, 4.0), 66.0, 30.0), Color(0.75, 0.72, 0.8, 0.16))
	var barrel := PackedVector2Array([m + Vector2(-100.0, -15.0), m + Vector2(-14.0, -10.0), m + Vector2(-4.0, -13.0),
		m + Vector2(-4.0, 13.0), m + Vector2(-14.0, 9.0), m + Vector2(-100.0, 12.0)])
	var rim := Geometry2D.offset_polygon(barrel, 2.5)
	if not rim.is_empty():
		draw_colored_polygon(rim[0], outline)
	draw_colored_polygon(barrel, pink)
	draw_line(m + Vector2(-98.0, -12.0), m + Vector2(-16.0, -8.0), Color(1.0, 0.6, 0.9), 2.0)
	# purple scribbles of dark energy across the barrel (they shimmer)
	for i in 7:
		var x0 := -94.0 + i * 12.0
		var wob := sin(ms * 6.0 + i * 1.9) * 3.0
		draw_line(m + Vector2(x0, 7.0), m + Vector2(x0 + 10.0, -9.0 + wob), purple, 2.5)
		draw_line(m + Vector2(x0 + 10.0, -9.0 + wob), m + Vector2(x0 + 14.0, 6.0), Color(purple.r, purple.g, purple.b, 0.6), 2.0)
	# the flared mouth and the void orb inside it
	draw_circle(m + Vector2(2.0, 0.0), 16.0, outline)
	draw_circle(m + Vector2(2.0, 0.0), 14.0, Color("ff7ad8"))
	var orb := 10.0 + 1.5 * sin(ms * 9.0) + hot * 4.0
	draw_circle(m + Vector2(4.0, 0.0), orb + 3.0, Color(0.6, 0.15, 0.9, 0.8))
	draw_circle(m + Vector2(4.0, 0.0), orb, Color(0.06, 0.0, 0.1))
	for i in 3:   # it swirls
		var a := ms * 5.0 + TAU * i / 3.0
		draw_arc(m + Vector2(4.0, 0.0), orb * 0.6, a, a + 1.6, 6, Color(0.7, 0.3, 1.0, 0.9), 2.0)
	# wisps of energy streaming back over and under the gun
	for side in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for j in 8:
			var x := -6.0 - j * 14.0
			pts.append(m + Vector2(x, side * (20.0 + j * 1.5) + sin(ms * 10.0 + j * 0.9 + side) * 4.0))
		draw_polyline(pts, Color(1.0, 0.3, 0.85, 0.6 + hot * 0.4), 2.5)
		for p in pts.size():
			pts[p] += Vector2(0.0, side * 4.0)
		draw_polyline(pts, Color(0.6, 0.25, 1.0, 0.5 + hot * 0.4), 2.0)


## The Glacier Fang: a dark steel cradle holding a long, glowing ice crystal that juts
## out past the muzzle like a fang, with smaller frost crystals growing along the top
## and cold mist curling off it.
func _draw_fang_gun(m: Vector2, outline: Color) -> void:
	var ms := Time.get_ticks_msec() * 0.001
	var hot := clampf(muzzle_flash * 10.0, 0.0, 1.0)
	var steel := Color("2a3a5a")
	var ice := Color("9fe4ff")
	# cold glow round the whole gun
	draw_colored_polygon(Cfg.ellipse_points(m + Vector2(-40.0, 0.0), 70.0, 28.0), Color(0.6, 0.85, 1.0, 0.12 + hot * 0.15))
	# the steel cradle (no hand grip: guns sit on the shoulder mount)
	var cradle := PackedVector2Array([m + Vector2(-96.0, -13.0), m + Vector2(-30.0, -13.0), m + Vector2(-22.0, -6.0),
		m + Vector2(-22.0, 9.0), m + Vector2(-30.0, 14.0), m + Vector2(-96.0, 12.0)])
	for poly in [cradle]:
		var rim := Geometry2D.offset_polygon(poly, 2.5)
		if not rim.is_empty():
			draw_colored_polygon(rim[0], outline)
	draw_colored_polygon(cradle, steel)
	draw_line(m + Vector2(-94.0, -10.0), m + Vector2(-32.0, -10.0), Color("4e6a94"), 2.0)
	for k in 3:   # glowing frost vents in the cradle
		draw_rect(Rect2(m + Vector2(-86.0 + k * 18.0, 0.0), Vector2(10.0, 5.0)), Color(0.7, 0.92, 1.0, 0.6 + hot * 0.4))
	# the great ice fang, from inside the cradle out past the muzzle
	var fang := PackedVector2Array([m + Vector2(-60.0, -8.0), m + Vector2(-10.0, -10.0), m + Vector2(14.0, 0.0),
		m + Vector2(-10.0, 9.0), m + Vector2(-60.0, 7.0)])
	var frim := Geometry2D.offset_polygon(fang, 2.0)
	if not frim.is_empty():
		draw_colored_polygon(frim[0], Color("2a6aa8"))
	draw_colored_polygon(fang, ice)
	draw_colored_polygon(PackedVector2Array([m + Vector2(-56.0, -4.0), m + Vector2(-8.0, -6.0), m + Vector2(10.0, 0.0),
		m + Vector2(-8.0, 0.0)]), Color("dff6ff"))
	draw_line(m + Vector2(-50.0, 0.0), m + Vector2(8.0, 0.0), Color(1, 1, 1, 0.7 + hot * 0.3), 2.0)
	# small crystals growing on top of the cradle
	for k in 4:
		var bx := -90.0 + k * 16.0
		var h := 16.0 + (k % 2) * 8.0
		draw_colored_polygon(PackedVector2Array([m + Vector2(bx - 5.0, -12.0), m + Vector2(bx + 1.0, -12.0 - h),
			m + Vector2(bx + 6.0, -12.0)]), Color("bfefff") if k % 2 == 0 else ice)
	# cold mist curling off the fang
	for i in 3:
		var p := m + Vector2(-20.0 - i * 18.0, -14.0 - fmod(ms * 30.0 + i * 13.0, 26.0))
		draw_circle(p, 4.0 + i, Color(0.85, 0.95, 1.0, 0.25))


## The Nuclear Cannon (the designer's drawing): a long dark brown body with a coppery sheen,
## a green oval window at the back, a red-rimmed core glowing green and yellow near the
## front, and a forked muzzle (two prongs with a notch between). No hand grip: it sits on
## the shoulder mount like every gun.
func _draw_nuke_gun(m: Vector2, outline: Color) -> void:
	var ms := Time.get_ticks_msec() * 0.001
	var hot := clampf(muzzle_flash * 6.0, 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(ms * 5.0)
	var brown := Color("2e1c1e")
	# a faint green glow round the whole gun
	draw_colored_polygon(Cfg.ellipse_points(m + Vector2(-48.0, 0.0), 72.0, 30.0), Color(0.45, 1.0, 0.35, 0.08 + 0.06 * pulse + hot * 0.2))
	# the body: square at the back, rising a little to the front, which forks into two prongs
	var body := PackedVector2Array([m + Vector2(-106.0, -14.0), m + Vector2(-40.0, -18.0), m + Vector2(8.0, -16.0),
		m + Vector2(9.0, -11.0), m + Vector2(-10.0, -6.0), m + Vector2(-15.0, 0.0), m + Vector2(-10.0, 6.0),
		m + Vector2(5.0, 14.0), m + Vector2(3.0, 19.0), m + Vector2(-40.0, 17.0), m + Vector2(-106.0, 14.0)])
	var rim := Geometry2D.offset_polygon(body, 2.5)
	if not rim.is_empty():
		draw_colored_polygon(rim[0], outline)
	draw_colored_polygon(body, brown)
	# the coppery sheen of the scribbled pen strokes
	draw_line(m + Vector2(-102.0, -11.0), m + Vector2(-40.0, -15.0), Color("5a3a30"), 2.0)
	draw_line(m + Vector2(-40.0, -15.0), m + Vector2(4.0, -13.0), Color("5a3a30"), 2.0)
	for i in 6:
		var x0 := -100.0 + i * 16.0
		draw_line(m + Vector2(x0, 11.0), m + Vector2(x0 + 12.0, -8.0), Color(0.42, 0.26, 0.22, 0.6), 1.5)
	# the green oval window at the back, with the glow sloshing inside
	var win := m + Vector2(-70.0, -1.0)
	draw_colored_polygon(Cfg.ellipse_points(win, 22.0, 10.0), Color("dff0d8"))
	draw_colored_polygon(Cfg.ellipse_points(win, 19.0, 8.0), Color("1f6a3a"))
	draw_colored_polygon(Cfg.ellipse_points(win + Vector2(sin(ms * 2.0) * 4.0, 1.0), 12.0, 4.5),
		Color(0.35, 0.85, 0.4, 0.6 + 0.3 * pulse + hot * 0.3))
	# the core near the front: a red rim round a black heart with a green and yellow glow
	var core := m + Vector2(-30.0, -2.0)
	draw_circle(core, 13.0, outline)
	draw_circle(core, 11.5, Color("d6362f"))
	draw_circle(core, 8.5, Color("120c10"))
	var g := 0.6 + 0.4 * pulse
	draw_colored_polygon(PackedVector2Array([core + Vector2(-2.0, -8.0), core + Vector2(6.0, -4.0), core + Vector2(1.0, 1.0),
		core + Vector2(5.0, 7.0), core + Vector2(-4.0, 3.0), core + Vector2(-1.0, -2.0)]),
		Color(0.45, 0.85, 0.2).lerp(Color("f4ffb0"), hot) * Color(1, 1, 1, g + hot))
	draw_circle(core + Vector2(-1.0, -5.0), 2.0, Color(1.0, 0.95, 0.4, g))
	draw_circle(core, 18.0, Color(0.5, 1.0, 0.35, 0.12 * pulse + 0.4 * hot))
	# the notch between the prongs glows as it charges back up
	draw_circle(m + Vector2(-8.0, 0.0), 4.0 + hot * 4.0, Color(0.6, 1.0, 0.4, 0.35 + 0.5 * hot))


func _draw_fusion_gun(m: Vector2, col: Color, outline: Color) -> void:
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
	var hot := clampf(muzzle_flash * 12.0, 0.0, 1.0)
	var black := Color("1c1a20")
	# grey barrel out of the back
	draw_rect(Rect2(m + Vector2(-112.0, -7.0), Vector2(46.0, 13.0)), outline)
	draw_rect(Rect2(m + Vector2(-110.0, -5.0), Vector2(44.0, 9.0)), Color("9aa0aa"))
	draw_rect(Rect2(m + Vector2(-110.0, -5.0), Vector2(44.0, 3.0)), Color("c8ccd4"))
	draw_rect(Rect2(m + Vector2(-114.0, -9.0), Vector2(6.0, 17.0)), Color("6e7682"))
	# the black body: a big block at the back narrowing to the nozzle
	var body := PackedVector2Array([m + Vector2(-72.0, -14.0), m + Vector2(-20.0, -14.0), m + Vector2(2.0, -7.0),
		m + Vector2(2.0, 7.0), m + Vector2(-20.0, 15.0), m + Vector2(-76.0, 15.0)])
	var rim := Geometry2D.offset_polygon(body, 2.5)
	if not rim.is_empty():
		draw_colored_polygon(rim[0], outline)
	draw_colored_polygon(body, black)
	draw_line(m + Vector2(-70.0, -12.0), m + Vector2(-20.0, -12.0), Color("3a3640"), 2.0)
	# the nozzle mouth glows when it fires
	draw_rect(Rect2(m + Vector2(-2.0, -6.0), Vector2(5.0, 12.0)), Color(0.4, 0.06, 0.0).lerp(Color("ffd34a"), maxf(hot, pulse * 0.25)))
	# the reactor box on top: red housing, two arched coils of fire inside
	draw_rect(Rect2(m + Vector2(-62.0, -36.0), Vector2(46.0, 24.0)), outline)
	draw_rect(Rect2(m + Vector2(-60.0, -34.0), Vector2(42.0, 21.0)), Color("8a1a12"))
	draw_rect(Rect2(m + Vector2(-60.0, -34.0), Vector2(42.0, 3.0)), Color("c0402a"))
	var glow := col.lerp(Color("ffd34a"), maxf(pulse * 0.6, hot))
	for k in 2:
		var cx := -50.0 + k * 20.0
		draw_arc(m + Vector2(cx, -14.0), 8.0, PI, TAU, 8, Color(1.0, 0.85, 0.3, 0.9), 4.0)
		draw_arc(m + Vector2(cx, -14.0), 8.0, PI, TAU, 8, glow, 2.0)
	# little flames flicker off the top of the reactor
	for k in 4:
		var fx := -56.0 + k * 11.0
		var h := 6.0 + 5.0 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02 + k * 1.7)) + hot * 6.0
		draw_colored_polygon(PackedVector2Array([m + Vector2(fx, -36.0), m + Vector2(fx + 3.0, -36.0 - h), m + Vector2(fx + 6.0, -36.0)]),
			Color(1.0, 0.45, 0.1, 0.9) if k % 2 == 0 else Color(1.0, 0.8, 0.25, 0.9))


## The Riftcleaver: a long dark haft wrapped in glowing purple bands, and a huge
## crescent axe head of rift crystal (pink edge, purple body, dark facets) with a
## spike on the back. It hums with rift light and sheds sparkles.
func _draw_rift_axe(grip: Vector2, d: Vector2, n: Vector2, L: float, outline: Color) -> void:
	var s := size
	var ms := Time.get_ticks_msec() * 0.001
	var pulse := 0.5 + 0.5 * sin(ms * 7.0)
	var purple := Color("8a3ae0")
	var pink := Color("ff7ad8")
	# haft
	draw_line(grip - d * 24.0 * s, grip + d * L, outline, 13.0 * s)
	draw_line(grip - d * 22.0 * s, grip + d * (L - 2.0), Color("241a30"), 8.0 * s)
	for k in 4:   # glowing bands
		var p := grip + d * (L * (0.2 + k * 0.18))
		draw_line(p - n * 6.0 * s, p + n * 6.0 * s, Color(0.75, 0.4, 1.0, 0.6 + 0.4 * pulse), 3.0 * s)
	draw_circle(grip - d * 24.0 * s, 7.0 * s, purple)
	# the axe head sits near the top, the blade on the -n side (the side it swings into)
	var hd := grip + d * (L - 14.0 * s)
	var blade := PackedVector2Array([hd - n * 6.0 * s - d * 18.0 * s, hd - n * 34.0 * s - d * 30.0 * s,
		hd - n * 44.0 * s, hd - n * 34.0 * s + d * 30.0 * s, hd - n * 6.0 * s + d * 18.0 * s])
	var rim := Geometry2D.offset_polygon(blade, 3.0 * s)
	if not rim.is_empty():
		draw_colored_polygon(rim[0], outline)
	draw_circle(hd - n * 26.0 * s, 46.0 * s, Color(0.7, 0.3, 1.0, 0.12 + 0.08 * pulse))
	draw_colored_polygon(blade, purple)
	# dark facets and the pink cutting edge
	draw_colored_polygon(PackedVector2Array([hd - n * 8.0 * s - d * 10.0 * s, hd - n * 26.0 * s - d * 18.0 * s,
		hd - n * 22.0 * s]), Color("4a1a7a"))
	draw_colored_polygon(PackedVector2Array([hd - n * 8.0 * s + d * 10.0 * s, hd - n * 26.0 * s + d * 18.0 * s,
		hd - n * 22.0 * s]), Color("5a2a8a"))
	var edge := PackedVector2Array([hd - n * 34.0 * s - d * 30.0 * s, hd - n * 44.0 * s, hd - n * 34.0 * s + d * 30.0 * s])
	draw_polyline(edge, pink, 4.0 * s)
	draw_polyline(edge, Color(1.0, 0.9, 1.0, 0.6 + 0.4 * pulse), 1.5 * s)
	# back spike
	var spike := PackedVector2Array([hd + n * 5.0 * s - d * 8.0 * s, hd + n * 24.0 * s, hd + n * 5.0 * s + d * 8.0 * s])
	draw_colored_polygon(spike, purple.darkened(0.2))
	draw_circle(hd, 6.0 * s, pink)
	# rift sparkles drifting off the edge
	for i in 3:
		var f := fmod(ms * 1.3 + i * 0.33, 1.0)
		var p := hd - n * (40.0 + f * 20.0) * s + d * (i - 1) * 18.0 * s
		draw_circle(p, (3.0 - f * 2.0) * s, Color(1.0, 0.6, 1.0, 1.0 - f))


## The Inferno Blade, drawn from the player's own design: a black grip and a wide
## black cross-guard, a wavy golden blade with a grey edge, and red and orange
## flames licking up all round it (they always rise, whichever way the blade points).
func _draw_flame_blade(grip: Vector2, d: Vector2, n: Vector2, L: float, outline: Color) -> void:
	var s := size
	var ms := Time.get_ticks_msec() * 0.001
	# grip and pommel
	draw_line(grip - d * 22.0 * s, grip + d * 8.0 * s, outline, 14.0 * s)
	draw_line(grip - d * 20.0 * s, grip + d * 6.0 * s, Color("1c1a20"), 9.0 * s)
	draw_line(grip - d * 18.0 * s - n * 2.0 * s, grip + d * 4.0 * s - n * 2.0 * s, Color("3a3640"), 2.0)
	var g0 := grip + d * 10.0 * s
	# cross-guard: wide and black, a little wider on one side like the drawing
	draw_line(g0 - n * 22.0 * s, g0 + n * 26.0 * s, outline, 13.0 * s)
	draw_line(g0 - n * 20.0 * s, g0 + n * 24.0 * s, Color("1c1a20"), 8.0 * s)
	# the blade: wavy edges, widest a third of the way up, a slanted tip
	var b0 := g0 + d * 6.0 * s
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var steps := 10
	for i in steps + 1:
		var f := float(i) / steps
		var w := (7.0 + 5.0 * sin(f * PI * 0.9) - 4.0 * f) * s
		var wave := sin(f * 7.0) * 2.0 * s
		var p := b0 + d * (L - 6.0 * s) * f
		left.append(p - n * (w + wave))
		right.append(p + n * (w - wave))
	var tip := b0 + d * L - n * 4.0 * s
	# flames first, so the blade sits in the middle of the fire
	var up := Vector2(0.0, -1.0)
	for i in 9:
		var f := (i + 0.5) / 9.0
		for side in [-1.0, 1.0]:
			var base: Vector2 = (left if side < 0.0 else right)[int(f * steps)]
			var flick := sin(ms * 13.0 + i * 1.9 + side) * 0.5 + 0.5
			var h := (16.0 + 14.0 * flick) * s
			var out: Vector2 = n * side * 6.0 * s
			var col := Color(0.88, 0.16, 0.08, 0.85) if (i + int(side)) % 2 == 0 else Color(1.0, 0.55, 0.12, 0.9)
			draw_colored_polygon(PackedVector2Array([base - d * 6.0 * s, base + out + up * h + d * 3.0 * s, base + d * 6.0 * s]), col)
	var flame_tip := sin(ms * 11.0) * 4.0 * s
	draw_colored_polygon(PackedVector2Array([tip - n * 6.0 * s, tip + d * (20.0 * s + flame_tip) + up * 10.0 * s, tip + n * 6.0 * s]), Color(1.0, 0.3, 0.08, 0.85))
	var blade := PackedVector2Array(left)
	blade.append(tip)
	var r2 := right.duplicate()
	r2.reverse()
	blade.append_array(r2)
	var edge := Geometry2D.offset_polygon(blade, 2.0 * s)
	if not edge.is_empty():
		draw_colored_polygon(edge[0], Color("5e5a62"))       # the grey edge
	draw_colored_polygon(blade, Color("ffcf2a"))
	# a hot pale streak down the middle
	draw_line(b0 + d * 4.0 * s, b0 + d * (L * 0.85), Color(1.0, 0.96, 0.7, 0.9), 3.0 * s)
	# glowing heat around it all
	draw_circle(b0 + d * L * 0.5, 30.0 * s, Color(1.0, 0.45, 0.1, 0.12 + 0.05 * sin(ms * 9.0)))


## Shivertail's and Voltwing's living glow, drawn over the sprite (body space, facing
## right): Shivertail's crystal spines glitter and its jaws pour freezing mist;
## Voltwing's wings crackle with lightning (more while gliding or diving) and its
## jaws spark. (Points follow tools/make_sprites.gd _paint_ally, x2.)
func _draw_creature_aura(anim: String) -> void:
	if dead:
		return
	var t := Time.get_ticks_msec() * 0.001
	var frost := claw_kind == "freeze"
	var bob := 2.0 if anim == "hurt" else 0.0
	if frost:
		for k in 5:   # glints on the crystal spines down its back
			var f := (k + 0.5) / 5.0
			var p := Vector2(lerpf(-56.0, 40.0, f), lerpf(-120.0, -176.0, f) + bob)
			var a := 0.5 + 0.5 * sin(t * 7.0 + k * 1.7)
			draw_line(p + Vector2(-5.0, 0.0), p + Vector2(5.0, 0.0), Color(1, 1, 1, a), 2.0)
			draw_line(p + Vector2(0.0, -5.0), p + Vector2(0.0, 5.0), Color(1, 1, 1, a), 2.0)
		if ice_dash > 0.0:
			draw_colored_polygon(Cfg.ellipse_points(Vector2(-60.0, -80.0), 90.0, 40.0), Color(0.75, 0.92, 1.0, 0.25))
	else:
		var n := 6 if gliding or diving else 3
		for k in n:   # lightning running along the wing edges
			var a0 := Vector2(-20.0 + randf_range(-60.0, 20.0), -170.0 + randf_range(-40.0, 30.0) + bob)
			var pts := PackedVector2Array([a0])
			for j in 3:
				pts.append(pts[pts.size() - 1] + Vector2(randf_range(-22.0, 22.0), randf_range(-18.0, 18.0)))
			draw_polyline(pts, Color(1.0, 0.95, 0.5, 0.8) if k % 2 == 0 else Color(0.75, 0.95, 1.0, 0.8), 2.0)
		if diving:
			draw_circle(Vector2(0.0, -100.0), 90.0, Color(1.0, 0.95, 0.5, 0.15 + 0.1 * sin(t * 30.0)))
	if anim.begins_with("breath"):
		var mo := mouth_offset(breath_pose())
		var m := Vector2(mo.x - 6.0, -mo.y + 6.0)
		if frost:
			draw_circle(m, 12.0 + 3.0 * sin(t * 20.0), Color(0.8, 0.95, 1.0, 0.45))
			draw_circle(m, 6.0, Color(1.0, 1.0, 1.0, 0.9))
		else:
			draw_circle(m, 12.0 + 4.0 * sin(t * 40.0), Color(1.0, 0.95, 0.45, 0.45))
			draw_circle(m, 5.0, Color.WHITE)


## The Frozen Set (Glacior + Glacier Fang): a shell of frost round the mech, crystals
## glittering on its shoulders and cold mist rolling off its feet.
func _draw_frost_set() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var s := size
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0.0, -95.0 * s), 70.0 * s, 105.0 * s), Color(0.65, 0.88, 1.0, 0.1 + 0.04 * sin(t * 3.0)))
	for k in 6:
		var ang := t * 1.6 + TAU * k / 6.0
		var p := Vector2(cos(ang) * 62.0 * s, -95.0 * s + sin(ang) * 95.0 * s)
		var a := 0.5 + 0.5 * sin(t * 5.0 + k)
		draw_line(p + Vector2(-5.0, 0.0), p + Vector2(5.0, 0.0), Color(1, 1, 1, a), 2.0)
		draw_line(p + Vector2(0.0, -5.0), p + Vector2(0.0, 5.0), Color(1, 1, 1, a), 2.0)
	for i in 3:
		var f := fmod(t * 0.6 + i * 0.33, 1.0)
		draw_circle(Vector2((-30.0 + i * 30.0) * s, -8.0 - f * 10.0), (14.0 + f * 12.0) * s, Color(0.85, 0.95, 1.0, 0.25 * (1.0 - f)))


## A point along the top of Dreadblaze's tail (f 0 = the hip, 1 = the tip), in Dreadferno's
## units (make_sprites.BLAZE_TAIL, x2): the evolved form's tail sweeps long and low.
func _blaze_tail(f: float) -> Vector2:
	var p := [Vector2(-26, -66), Vector2(-60, -46), Vector2(-94, -30), Vector2(-116, -26)]
	var q: Vector2 = p[0] * pow(1 - f, 3) + p[1] * 3 * pow(1 - f, 2) * f + p[2] * 3 * (1 - f) * f * f + p[3] * pow(f, 3)
	return q * 2.0


## Dreadferno's living fire, drawn over its sprite (in the body's space, facing right):
## flames flicker along its spine, and for the Dread Beam the spine lights up white-hot
## from the tail to the head, then blazes while the beam roars. The jaws glow when it
## breathes fire. (Points follow the sprite: tools/make_sprites.gd _paint_dread, x2.)
func _draw_creature_fire(anim: String) -> void:
	if dead:
		return
	if Sprites.Defs.SHEETS.get(sheet, {}).has("mouth"):     # PixelLab art: the fire is in the picture, only the jaws glow
		if beam_charge > 0.0 or beam_timer > 0.0:
			_draw_rift_ball()
		else:
			_draw_jaw_glow(anim)
		return
	var t := Time.get_ticks_msec() * 0.001
	var bob := 2.0 if anim == "hurt" else 0.0
	var s0 := Vector2(-60.0, -128.0 + bob)
	var s1 := Vector2(-16.0, -200.0 + bob)
	var s2 := Vector2(60.0, -184.0 + bob)
	var lit := 0.0                       # how far along the spine (0 tail .. 1 head) it glows
	if beam_charge > 0.0:
		lit = 1.0 - beam_charge / BEAM_CHARGE
	elif beam_timer > 0.0:
		lit = 1.0
	for k in 7:
		var f := (k + 0.5) / 7.0
		var base := s0 * (1.0 - f) * (1.0 - f) + s1 * 2.0 * (1.0 - f) * f + s2 * f * f
		var hot := lit > 0.0 and f <= lit
		var h := (18.0 + 10.0 * sin(t * 13.0 + k * 1.9)) * (1.8 if hot else 1.0)
		var w := 9.0 if hot else 6.0
		var tip := base + Vector2(-0.55 * h, -h)
		var col := Color(1.0, 0.95, 0.7, 0.9) if hot else Color(1.0, 0.5 + 0.2 * sin(t * 9.0 + k), 0.12, 0.55)
		draw_colored_polygon(PackedVector2Array([base + Vector2(-w, 4.0), tip, base + Vector2(w, 4.0)]), col)
		if hot:
			draw_circle(base, 10.0, Color(1.0, 0.75, 0.3, 0.35))
	if mech_id == "dreadblaze":
		# Dreadblaze: the river of fire runs on down its long tail (make_sprites._paint_dread, blaze)
		for k in 8:
			var f := (k + 0.5) / 8.0
			var base := _blaze_tail(f) + Vector2(0.0, bob)
			var hot := lit > 0.0 and f >= 1.0 - lit      # (the charge runs from the tail tip)
			var h := (16.0 - f * 6.0 + 9.0 * sin(t * 12.0 + k * 2.1)) * (1.8 if hot else 1.0)
			var w := 8.0 if hot else 5.5
			var tip := base + Vector2(-0.8 * h, -h)
			var col := Color(1.0, 0.95, 0.7, 0.9) if hot else Color(1.0, 0.55 + 0.25 * sin(t * 8.0 + k), 0.1, 0.5)
			draw_colored_polygon(PackedVector2Array([base + Vector2(-w, 4.0), tip, base + Vector2(w, 4.0)]), col)
	if anim.begins_with("breath") or beam_timer > 0.0:
		var mo := mouth_offset("breath" if beam_timer > 0.0 or beam_charge > 0.0 else breath_pose()) / art_scale
		var m := Vector2(mo.x - 6.0, -mo.y + 6.0)
		if anim.begins_with("breath") and beam_timer <= 0.0 and beam_charge <= 0.0:
			# a flame tongue fixed in the open jaws, pointing along the aim, so the fire's root stays in the mouth
			# however the breath pulses (fired a moment apart) land
			var al := aim_local()
			var d := Vector2(al.x, -al.y).normalized() if al.length() > 0.1 else Vector2.RIGHT
			var n := Vector2(-d.y, d.x)
			var fl := 1.0 + 0.15 * sin(t * 45.0)
			for layer in 3:
				var w: float = [16.0, 11.0, 5.0][layer]
				var l: float = [70.0, 55.0, 38.0][layer] * fl
				var col: Color = [Color(1.0, 0.35, 0.08, 0.75), Color(1.0, 0.65, 0.15, 0.9), Color(1.0, 0.97, 0.75)][layer]
				draw_colored_polygon(PackedVector2Array([m - d * 4.0 + n * w * 0.6, m + d * l * 0.45 + n * w, m + d * l, m + d * l * 0.45 - n * w, m - d * 4.0 - n * w * 0.6]), col)
		draw_circle(m, 12.0 + 3.0 * sin(t * 30.0), Color(1.0, 0.55, 0.15, 0.5))
		draw_circle(m, 6.0, Color(1.0, 0.95, 0.7, 0.9))


## How much to scale a position measured on the sheet (gun pivot, melee sockets). A sheet blown up when it was
## packed ("prescaled" in sprite_defs) already has the mech's size in its pixels, so only the sprites that are
## drawn at `size` (guns, weapon pictures) are scaled by it, not the places they attach to.
func _attach_k() -> float:
	return size / float(Sprites.Defs.SHEETS.get(sheet, {}).get("prescaled", 1.0))
## The jaws glow while a PixelLab creature breathes fire or roars its beam (its flames are painted in the sprite).
func _draw_jaw_glow(anim: String) -> void:
	if anim.begins_with("breath") or beam_timer > 0.0 or beam_charge > 0.0:
		var t := Time.get_ticks_msec() * 0.001
		var mo := mouth_offset("breath") / art_scale
		var m := Vector2(mo.x, -mo.y)     # (mouth_offset is between the jaws)
		draw_circle(m, 12.0 + 3.0 * sin(t * 30.0), Color(1.0, 0.55, 0.15, 0.5))
		draw_circle(m, 6.0, Color(1.0, 0.95, 0.7, 0.9))

## A big fiery slash that follows a PixelLab creature's claws as they strike (the picture alone was too hard to
## read): a thick crescent per move (straight lunge, downward swipe, rising uppercut), drawn in three layers (red glow,
## orange flame, white-hot core) with embers flying off its leading edge, growing fast and then fading.
func _draw_claw_slash(anim: String) -> void:
	if dead or not anim in ["jab", "jab2", "upper"]:
		return
	var move := combo_move(combo_step)
	if attack_timer < move.hit_at:     # still winding up: no slash yet
		return
	var q := clampf((attack_timer - move.hit_at) / maxf(move.time - move.hit_at, 0.01), 0.0, 1.0)
	# each arc runs through where the claws are in the strike pose (game units from the feet)
	var centre := Vector2(0.0, -160.0)
	var radius := 190.0
	var a0 := -40.0
	var a1 := 30.0
	match anim:
		"jab2":
			centre = Vector2(-40.0, -140.0)
			radius = 175.0
			a0 = -50.0
			a1 = 45.0
		"upper":
			centre = Vector2(-20.0, -150.0)
			radius = 165.0
			a0 = 35.0
			a1 = -65.0
	var head := lerpf(a0, a1, minf(q / 0.25, 1.0))
	var tail := lerpf(a0, a1, clampf((q - 0.35) / 0.65, 0.0, 0.95))
	var fade := clampf(1.6 - q * 1.5, 0.0, 1.0)
	var t := Time.get_ticks_msec() * 0.001
	var layers := [[70.0, Color(0.9, 0.12, 0.05, 0.45)], [46.0, Color(1.0, 0.5, 0.1, 0.85)], [20.0, Color(1.0, 0.97, 0.75, 1.0)]]
	for layer in layers:
		var width: float = layer[0]
		var col: Color = layer[1]
		col.a *= fade
		var pts := PackedVector2Array()
		var steps := 14
		for i in steps + 1:
			var a := deg_to_rad(lerpf(tail, head, float(i) / steps))
			pts.append(centre + Vector2(cos(a), sin(a)) * (radius + width * 0.25))
		for i in range(steps, -1, -1):
			var f := float(i) / steps
			var a := deg_to_rad(lerpf(tail, head, f))
			var w := width * pow(sin(f * PI * 0.5 + 0.0001), 0.7) + 1.0     # thickest at the leading edge
			pts.append(centre + Vector2(cos(a), sin(a)) * (radius + width * 0.25 - w))
		if absf(head - tail) > 2.0:
			draw_colored_polygon(pts, col)
	# embers flung off the claws
	var ha := deg_to_rad(head)
	var edge := centre + Vector2(cos(ha), sin(ha)) * radius
	for k in 6:
		var s := float(k) / 6.0
		var off := Vector2(cos(ha + 1.4) * (20.0 + 40.0 * s), sin(ha + 1.4) * (20.0 + 40.0 * s)) * signf(a1 - a0)
		var jitter := Vector2(sin(t * 23.0 + k * 3.1), cos(t * 19.0 + k * 2.3)) * 10.0
		draw_circle(edge - off + jitter, 6.0 - k * 0.7, Color(1.0, 0.8 - s * 0.4, 0.3, fade))


## A PixelLab creature's open jaws (art/<sheet>_mouth.json, made by tools/pack_pixellab.gd): in the breath frame on
## screen, so the fire stays in the mouth as the head bobs on the move and turns to the aim. Away from a breath frame
## (the beam's charge, a claw strike) it is the standing pose's.
var _mouths := {}

func _pixellab_mouth(pose: String) -> Vector2:
	if not _mouths.has(sheet):
		var path := "res://art/" + sheet + "_mouth.json"
		_mouths[sheet] = load(path).data if ResourceLoader.exists(path) else {}
	var table: Dictionary = _mouths[sheet]
	if pose == "":
		pose = breath_pose() if beam_timer <= 0.0 and beam_charge <= 0.0 else "breath"
	var now := sprite_pose()
	var anim: String = now[0]
	var list: Array = table.get(anim if anim.begins_with(pose) else pose, [])
	if list.is_empty():
		return Sprites.Defs.SHEETS[sheet].mouth
	var m: Array = list[posmod(int(now[1]), list.size())]
	return Vector2(m[0], m[1])


## The Rift Lance's energy ball in the PixelLab Dreadferno's jaws: through the charge it swells from a spark to a
## blazing ball while purple rift sparks spiral in, then it bursts open (a flash ring) and stays at the mouth,
## pulsing, as the beam (player_shot._draw_riftlance) roars out of it.
func _draw_rift_ball() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var mo := mouth_offset("breath") / art_scale
	var m := Vector2(mo.x, -mo.y)     # (between the jaws, where the beam starts)
	var r := 0.0
	if beam_charge > 0.0:
		var q := clampf(1.0 - beam_charge / BEAM_CHARGE, 0.0, 1.0)
		r = 4.0 + 18.0 * q * q + 2.0 * sin(t * 40.0)
		for i in 7:     # rift sparks drawn in along a spiral
			var f := fmod(t * 2.2 + i / 7.0, 1.0)
			var ang := TAU * i / 7.0 + f * 4.0
			var p := m + Vector2(cos(ang), sin(ang)) * (r + 70.0 * (1.0 - f))
			draw_circle(p, 5.0 + 3.0 * f, Color(0.7, 0.25, 1.0, 0.95))
			draw_circle(p, 2.5 + 1.5 * f, Color(1.0, 0.85, 1.0))
			draw_line(p, p.lerp(m, 0.3), Color(0.85, 0.5, 1.0, 0.8), 3.0)
	else:
		var age := beam_length() - beam_timer
		r = 22.0 + 3.0 * sin(t * 35.0)
		if age < 0.25:     # the ball bursts open into the beam
			var k := age / 0.25
			draw_arc(m, 30.0 + 90.0 * k, 0.0, TAU, 32, Color(1.0, 0.85, 0.5, 1.0 - k), 8.0 * (1.0 - k) + 1.0)
			draw_arc(m, 20.0 + 60.0 * k, 0.0, TAU, 32, Color(0.8, 0.35, 1.0, 1.0 - k), 4.0)
	draw_circle(m, r * 1.7, Color(1.0, 0.35, 0.08, 0.25))
	draw_circle(m, r * 1.25, Color(1.0, 0.55, 0.12, 0.6))
	draw_circle(m, r, Color(1.0, 0.85, 0.35, 0.95))
	draw_circle(m, r * 0.6, Color(1.0, 1.0, 0.95))
	draw_arc(m, r * 1.35, t * 6.0, t * 6.0 + 2.2, 12, Color(0.8, 0.35, 1.0, 0.8), 2.5)     # a rift crackle round the ball
	draw_arc(m, r * 1.45, -t * 5.0 + 3.0, -t * 5.0 + 4.6, 10, Color(0.8, 0.35, 1.0, 0.7), 2.0)


## A sheet whose mech carries its gun and melee weapon on its own LEFT side (Rift Titan): the far shoulder and
## wrist when facing right, the near ones when facing left, so they are drawn behind the body facing right.
func left_handed() -> bool:
	return Sprites.Defs.SHEETS.get(sheet, {}).get("left_handed", false)


func _sock_behind(s: Array) -> bool:
	if left_handed():
		return facing > 0.0
	return int(s[3]) == 1


## Where the cannon's base sits on the mount in the frame being drawn (art/<sheet>_sockets.json "mount", made by
## tools/pack_pixellab.gd from tools/pixellab/<sheet>/mounts.json), game units, x forward, y up; null = none.
func _mount_point():
	var mount: Dictionary = _socket_table().get("mount", {})
	if mount.is_empty():
		return null
	var pose := sprite_pose()
	var list: Array = mount.get(pose[0], [])
	if list.is_empty():
		return null
	var m: Array = list[posmod(int(pose[1]), list.size())]
	return Vector2(m[0], m[1])
