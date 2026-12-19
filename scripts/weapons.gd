extends RefCounted
## Every gun a mech can fire.
##
## Every gun (apart from the arm blaster and Dreadferno's breath) comes out of loot boxes
## and is kept for ever. (The Spread Blaster and Rockets used to lie in the street as
## temporary pickups with ammo; since 2026-12-10 they are loot-box guns like the rest.)
## In the Hangar you choose a PRIMARY and a SECONDARY gun; the SWAP button switches between
## them in a fight. They never run out, but they heat up (heat = heat per shot, a gun
## overheats at 100 and has to cool: player.COOL_RATE a second, faster once overheated).
## Each gun has its own heat, so swapping lets the other one cool down. The heat values
## were retuned on 2026-12-10 so a gun fires about 2.5 times as long before it overheats.
##
## type: energy, projectile or particle (just for the Hangar list).
## shots: one [shot kind, up/down drift] per projectile (shot kinds are in player_shot.gd).
## jitter: random extra drift for each shot (sprays). rate: seconds between shots.
## recoil: pushes the mech back. look: how the gun is drawn on the mech's arm.
## color: the gun's colour on the arm and in menus.

const GUNS := {
	"blaster": {"name": "ARM BLASTER", "type": "energy", "rate": 0.2, "heat": 13.6, "ammo": 0,
		"shots": [["bolt", 0.0]], "rarity": "Starter", "look": "built_in", "color": "5be3ff",
		"info": "Your mech's own gun. Never runs out, but overheats."},
	# ---- Common
	"spread": {"name": "SPREAD BLASTER", "type": "energy", "rate": 0.3, "heat": 19.0, "ammo": 0,
		"shots": [["spread", -160.0], ["spread", 0.0], ["spread", 160.0]], "rarity": "Common", "look": "spread", "color": "4f8a2a",
		"info": "Three pellets in a fan across the lanes."},
	"rapid": {"name": "RAPID BLASTER", "type": "energy", "rate": 0.12, "heat": 8.4,
		"shots": [["bolt", 0.0]], "rarity": "Common", "look": "rifle", "color": "4fa8ff",
		"info": "A blaster that fires really fast."},
	"twin": {"name": "TWIN BLASTER", "type": "energy", "rate": 0.22, "heat": 14.7,
		"shots": [["bolt", -40.0], ["bolt", 40.0]], "rarity": "Common", "look": "twin", "color": "5be3ff",
		"info": "Two bolts at once."},
	"machine_gun": {"name": "MACHINE GUN", "type": "projectile", "rate": 0.08, "heat": 5.6, "jitter": 25.0,
		"shots": [["bullet", 0.0]], "rarity": "Common", "look": "rifle", "color": "7a7a6a",
		"info": "A hail of bullets."},
	"shotgun": {"name": "SCRAP SHOTGUN", "type": "projectile", "rate": 0.55, "heat": 31.7, "jitter": 140.0, "recoil": 60.0,
		"shots": [["shell", 0.0], ["shell", 0.0], ["shell", 0.0], ["shell", 0.0], ["shell", 0.0]],
		"rarity": "Common", "look": "tube", "color": "8a5a3a", "info": "Five pellets. Hits much harder up close."},
	"flamethrower": {"name": "FLAMETHROWER", "type": "particle", "rate": 0.05, "heat": 4.4, "jitter": 60.0,
		"shots": [["flame", 0.0]], "rarity": "Common", "look": "tank", "color": "d6362f",
		"info": "Fire that goes through robots. Hotter up close."},
	"grenade": {"name": "GRENADE LAUNCHER", "type": "projectile", "rate": 0.75, "heat": 41.9, "recoil": 50.0,
		"shots": [["grenade", 0.0]], "rarity": "Common", "look": "tube", "color": "4f6a3a",
		"info": "Lobs bouncing bombs over crates."},
	# ---- Rare
	"rocket": {"name": "ROCKET LAUNCHER", "type": "projectile", "rate": 0.6, "heat": 38.0, "ammo": 0, "recoil": 120.0,
		"shots": [["rocket", 0.0]], "rarity": "Rare", "look": "rocket", "color": "6b7a3a",
		"info": "Big rockets that blow up (they never hurt you)."},
	"scatter": {"name": "SCATTER CANNON", "type": "energy", "rate": 0.45, "heat": 27.8,
		"shots": [["spread", -220.0], ["spread", -110.0], ["spread", 0.0], ["spread", 110.0], ["spread", 220.0]],
		"rarity": "Rare", "look": "spread", "color": "9dff5a", "info": "Five pellets in a wide fan across lanes."},
	"plasma": {"name": "PLASMA LANCE", "type": "energy", "rate": 0.5, "heat": 30.6,
		"shots": [["plasma", 0.0]], "rarity": "Rare", "look": "rifle", "color": "c86bff",
		"info": "Big plasma ball, goes through robots."},
	"laser": {"name": "LASER RIFLE", "type": "energy", "rate": 0.35, "heat": 21.5,
		"shots": [["laser", 0.0]], "rarity": "Rare", "look": "rifle", "color": "ff4a6a",
		"info": "A beam that hits everything in the lane."},
	"frost": {"name": "FROST SPRAYER", "type": "particle", "rate": 0.06, "heat": 4.6, "jitter": 50.0,
		"shots": [["frost", 0.0]], "rarity": "Rare", "look": "tank", "color": "9fd0ff",
		"info": "Icy spray. Frozen robots move slowly. Colder up close."},
	"acid": {"name": "ACID SPITTER", "type": "particle", "rate": 0.25, "heat": 16.0, "jitter": 30.0,
		"shots": [["acid", 0.0], ["acid", 0.0]], "rarity": "Rare", "look": "tank", "color": "7dff3a",
		"info": "Sticky acid blobs that melt robots."},
	"saw": {"name": "SAW LAUNCHER", "type": "projectile", "rate": 0.45, "heat": 27.0,
		"shots": [["saw", 0.0]], "rarity": "Rare", "look": "tube", "color": "c0c4cc",
		"info": "Spinning saw blades that slice through robots."},
	"sonic": {"name": "SONIC BOOMER", "type": "energy", "rate": 0.6, "heat": 34.1,
		"shots": [["sonic", 0.0]], "rarity": "Rare", "look": "dish", "color": "ffe066",
		"info": "A sound wave that hits the lanes next to you too."},
	# ---- Legendary
	"rocket_pod": {"name": "ROCKET POD", "type": "projectile", "rate": 0.8, "heat": 45.4, "recoil": 90.0,
		"shots": [["rocket", 0.0]], "rarity": "Legendary", "look": "rocket", "color": "6b7a3a",
		"info": "Endless rockets (they need to cool)."},
	"storm": {"name": "STORM COIL", "type": "energy", "rate": 0.2, "heat": 13.2,
		"shots": [["zap", 0.0]], "rarity": "Legendary", "look": "dish", "color": "b8f4ff",
		"info": "Lightning bolts that go through robots."},
	"railgun": {"name": "RAIL GUN", "type": "projectile", "rate": 0.9, "heat": 51.8, "recoil": 140.0,
		"shots": [["rail", 0.0]], "rarity": "Legendary", "look": "rifle", "color": "3f8ad0",
		"info": "One massive slug that smashes through everything."},
	"swarm": {"name": "SWARM MISSILES", "type": "projectile", "rate": 0.7, "heat": 40.0,
		"shots": [["homing", -90.0], ["homing", 0.0], ["homing", 90.0]], "rarity": "Legendary", "look": "rocket", "color": "d6a02f",
		"info": "Three mini-missiles that chase robots into their lanes."},
	"inferno": {"name": "INFERNO CANNON", "type": "particle", "rate": 0.07, "heat": 5.8, "jitter": 80.0,
		"shots": [["inferno", 0.0]], "rarity": "Legendary", "look": "tank", "color": "ff8a1a",
		"info": "A roaring wall of fire. Hotter up close."},
	"inferno_beam": {"name": "INFERNO BEAM", "type": "energy", "rate": 0.07, "heat": 5.0, "recoil": 25.0,
		"shots": [["lava", 0.0]], "rarity": "Legendary", "look": "fusion", "color": "ff5a1a",
		"info": "A fusion reactor that pours out a beam of white-hot lava. Huge damage and sets robots on fire."},
	# ---- Dreadferno's own fire breath (never in a loot box: only the kaiju breathes it)
	"dread_breath": {"name": "FIRE BREATH", "type": "particle", "rate": 0.06, "heat": 4.2, "ammo": 0,
		"shots": [["dreadfire", 0.0]], "rarity": "Starter", "look": "none", "color": "ff6a1a",
		"info": "Dreadferno breathes a river of fire. Sets robots alight."},
	# ---- Mythical: the rarest of all (designed by the player)
	"inferno_rack": {"name": "INFERNO RACK", "type": "projectile", "rate": 0.11, "heat": 7.0, "recoil": 30.0,
		"shots": [["firemissile", 0.0]], "rarity": "Mythical", "look": "rack", "color": "ff4a1a",
		"info": "A black launcher that fires flaming missiles super fast. Very high damage, and sets robots on fire."},
	# the player's design: a gun made of Riftborn dark energy (a pink and purple barrel, a void orb at the
	# muzzle). Its crackling streams can warp a robot high into the sky (rift_warp.gd): it crashes back down
	# in purple rift fire and takes massive fall damage. Bosses get a void flare instead.
	"void_warper": {"name": "VOID WARPER", "type": "energy", "rate": 0.1, "heat": 6.5, "recoil": 20.0,
		"shots": [["voidstream", 0.0]], "rarity": "Mythical", "look": "void", "color": "ff4ae0",
		"info": "Made of Riftborn dark energy. Its streams can warp a robot high into the sky, and it crashes down in purple rift fire!"},
	# GLACIER FANG: an ice-crystal cannon. Its frost lance pierces and FREEZES robots solid
	# (enemy.freeze); the next hit shatters the ice for big extra damage (Cfg.FREEZE_SHATTER).
	# With the Glacior mech it is the FROZEN SET (player.glacior_set).
	"glacier_fang": {"name": "GLACIER FANG", "type": "energy", "rate": 0.38, "heat": 21.0, "recoil": 40.0,
		"shots": [["frostlance", 0.0]], "rarity": "Mythical", "look": "fang", "color": "9fe4ff",
		"info": "An ice-crystal cannon. Its frost lance freezes robots solid, and the next hit SHATTERS them for huge damage!"},
	# NUCLEAR CANNON (the designer's drawing): a dark brown cannon with a green window at the back,
	# a red-rimmed glowing core near the front and a forked two-prong muzzle. One shot every 1.5 s;
	# the core goes off in a nuclear blast (main.nuke) that finishes the first boss in one hit.
	# The heat is low on purpose: the slow rate is its limit, not overheating.
	"nuke_cannon": {"name": "NUCLEAR CANNON", "type": "energy", "rate": 1.5, "heat": 30.0, "recoil": 170.0,
		"shots": [["nuke", 0.0]], "rarity": "Mythical", "look": "nuke", "color": "5aff4a", "cores": true,
		"info": "A nuclear-powered cannon. Each shot is a NUCLEAR BLAST that can wipe out a boss in one hit, but it fires only once every 1.5 seconds."},
	# THUNDERSTRIKE (Kyle's drawing, Tesla coil version): a white and gold cannon with a forked tuning-fork muzzle. Each shot is a
	# furious bolt with a THUNDER CLAP at the muzzle; it hits the first robot in its lane and then JUMPS from
	# robot to robot (player_shot.thunder_chain: same lane only, each jump weaker). Damage and reach are guesses.
	"thunderstrike": {"name": "THUNDERSTRIKE", "type": "energy", "rate": 0.5, "heat": 24.0, "recoil": 60.0,
		"shots": [["thunderbolt", 0.0]], "rarity": "Mythical", "look": "tesla", "color": "ffe45a",
		"info": "A forked lightning cannon. Its bolt cracks like thunder and JUMPS from robot to robot, through a whole crowd!"},
	# ---- the friendly Riftborn's own breath (never in a loot box)
	"frost_breath": {"name": "FROST BREATH", "type": "particle", "rate": 0.07, "heat": 4.6, "ammo": 0,
		"shots": [["frostbreath", 0.0]], "rarity": "Starter", "look": "none", "color": "bfefff",
		"info": "Shivertail breathes a blast of freezing mist. Robots slow down, then freeze solid."},
	"volt_breath": {"name": "LIGHTNING SPIT", "type": "energy", "rate": 0.16, "heat": 9.0, "ammo": 0,
		"shots": [["voltspit", 0.0]], "rarity": "Starter", "look": "none", "color": "ffe866",
		"info": "Voltwing spits crackling lightning that jumps to a robot nearby."},
	"blaze_breath": {"name": "BLAZING BREATH", "type": "particle", "rate": 0.055, "heat": 3.6, "ammo": 0,
		"shots": [["blazefire", 0.0]], "rarity": "Starter", "look": "none", "color": "ff9a2a",
		"info": "Dreadblaze breathes a roaring river of white-hot fire. Longer, hotter and it burns for longer."},
}

## The sound each gun makes when it fires (sound names are in audio.gd).
const SOUNDS := {
	"blaster": "bolt", "spread": "spread", "rocket": "rocket_fire", "rapid": "rapid", "twin": "twin",
	"machine_gun": "bullet", "shotgun": "shotgun", "flamethrower": "flame", "grenade": "grenade_fire",
	"scatter": "spread", "plasma": "plasma", "laser": "laser", "frost": "frost", "acid": "acid",
	"saw": "saw_fire", "sonic": "sonic", "rocket_pod": "rocket_fire", "storm": "zap", "railgun": "rail",
	"swarm": "homing", "inferno": "inferno", "inferno_beam": "inferno", "inferno_rack": "rocket_fire", "void_warper": "plasma", "dread_breath": "flame",
	"glacier_fang": "frost", "frost_breath": "frost", "volt_breath": "zap", "blaze_breath": "flame", "nuke_cannon": "rail", "thunderstrike": "lightning",
}

## How each gun FEELS when it fires, so no two guns are alike (player.gd uses this):
##   kick:   how far the barrel slams back (pixels), then slides forward again
##   shake:  screen shake for every shot
##   flash:  the muzzle flash picture (drawn in player.gd: ring, star, cone, flame, frost,
##           beam, arc, backblast, rail, wave, fan, splat, spark, puff, fusion)
##   size:   how big the flash is; time: how long it shows (s); col: its colour
##   casing: empty shells thrown out of the side (count), shell: their colour
##   smoke:  smoke puffs from the barrel; stop: freeze-frame on firing (only the biggest)
##   extra:  a second sound layered on top (makes heavy guns sound heavier)
const FEEL := {
	"blaster": {"kick": 5.0, "shake": 0.6, "flash": "ring", "size": 0.9, "time": 0.06, "col": "8af0ff"},
	"rapid": {"kick": 3.0, "shake": 0.5, "flash": "ring", "size": 0.7, "time": 0.04, "col": "7ab8ff"},
	"twin": {"kick": 5.0, "shake": 0.8, "flash": "ring", "size": 0.8, "time": 0.06, "col": "8af0ff", "double": true},
	"machine_gun": {"kick": 6.0, "shake": 1.4, "flash": "star", "size": 0.9, "time": 0.04, "col": "ffd34a",
		"casing": 1, "shell": "d9b23a"},
	"shotgun": {"kick": 18.0, "shake": 7.0, "flash": "cone", "size": 1.5, "time": 0.09, "col": "ffb347",
		"casing": 1, "shell": "c0392b", "smoke": 3, "extra": "boom_tail"},
	"flamethrower": {"kick": 1.5, "shake": 0.7, "flash": "flame", "size": 1.0, "time": 0.07, "col": "ff7a2a"},
	"grenade": {"kick": 12.0, "shake": 3.5, "flash": "puff", "size": 1.2, "time": 0.12, "col": "e0d8c8",
		"smoke": 2, "extra": "casing"},
	"spread": {"kick": 9.0, "shake": 3.0, "flash": "fan", "size": 1.1, "time": 0.07, "col": "b8ff7a"},
	"rocket": {"kick": 16.0, "shake": 5.0, "flash": "backblast", "size": 1.3, "time": 0.14, "col": "ffb347",
		"smoke": 4},
	"scatter": {"kick": 11.0, "shake": 4.0, "flash": "fan", "size": 1.4, "time": 0.08, "col": "b8ff7a"},
	"plasma": {"kick": 14.0, "shake": 5.0, "flash": "ring", "size": 1.8, "time": 0.12, "col": "d89bff",
		"extra": "boom_tail"},
	"laser": {"kick": 6.0, "shake": 2.0, "flash": "beam", "size": 1.2, "time": 0.1, "col": "ff6a8a"},
	"frost": {"kick": 1.5, "shake": 0.6, "flash": "frost", "size": 1.0, "time": 0.07, "col": "c8e8ff"},
	"acid": {"kick": 7.0, "shake": 1.6, "flash": "splat", "size": 1.0, "time": 0.09, "col": "9dff5a"},
	"saw": {"kick": 9.0, "shake": 3.0, "flash": "spark", "size": 1.2, "time": 0.09, "col": "fff2a8"},
	"sonic": {"kick": 10.0, "shake": 4.5, "flash": "wave", "size": 1.4, "time": 0.14, "col": "ffe066"},
	"rocket_pod": {"kick": 18.0, "shake": 6.0, "flash": "backblast", "size": 1.5, "time": 0.15, "col": "ffb347",
		"smoke": 5, "extra": "boom_tail"},
	"storm": {"kick": 5.0, "shake": 2.5, "flash": "arc", "size": 1.3, "time": 0.09, "col": "b8f4ff"},
	"railgun": {"kick": 30.0, "shake": 14.0, "flash": "rail", "size": 1.8, "time": 0.16, "col": "cfe8ff",
		"casing": 1, "shell": "7aa8d8", "smoke": 4, "stop": 0.05, "extra": "boom_tail"},
	"swarm": {"kick": 10.0, "shake": 4.0, "flash": "backblast", "size": 1.0, "time": 0.12, "col": "ffd34a",
		"smoke": 3},
	"inferno": {"kick": 2.5, "shake": 1.8, "flash": "flame", "size": 1.6, "time": 0.08, "col": "ffae3a"},
	"inferno_beam": {"kick": 4.0, "shake": 2.6, "flash": "fusion", "size": 1.5, "time": 0.09, "col": "ff6a1a",
		"smoke": 1, "extra": "sizzle"},
	"dread_breath": {"kick": 0.0, "shake": 1.2, "flash": "flame", "size": 1.2, "time": 0.08, "col": "ff7a2a"},
	"inferno_rack": {"kick": 10.0, "shake": 3.0, "flash": "backblast", "size": 1.2, "time": 0.08, "col": "ff8a2a",
		"smoke": 1, "extra": "inferno"},
	"void_warper": {"kick": 6.0, "shake": 2.2, "flash": "void", "size": 1.4, "time": 0.09, "col": "ff4ae0", "extra": "sizzle"},
	"glacier_fang": {"kick": 14.0, "shake": 4.0, "flash": "frost", "size": 1.8, "time": 0.12, "col": "dff6ff",
		"smoke": 2, "extra": "boom_tail"},
	"nuke_cannon": {"kick": 34.0, "shake": 12.0, "flash": "nuke", "size": 2.0, "time": 0.22, "col": "7dff6a",
		"smoke": 5, "stop": 0.06, "extra": "heavy_thump"},
	"thunderstrike": {"kick": 22.0, "shake": 6.0, "flash": "thunder", "size": 1.0, "time": 0.2, "col": "ffe45a",
		"smoke": 1, "stop": 0.03, "extra": "boom_tail"},
	"frost_breath": {"kick": 0.0, "shake": 0.8, "flash": "frost", "size": 1.1, "time": 0.08, "col": "dff6ff"},
	"volt_breath": {"kick": 0.0, "shake": 1.6, "flash": "arc", "size": 1.1, "time": 0.08, "col": "fff08a"},
	"blaze_breath": {"kick": 0.0, "shake": 1.5, "flash": "flame", "size": 1.5, "time": 0.08, "col": "ffb04a", "extra": "sizzle"},
}

## Collectable melee weapons. They come out of loot boxes (like guns) and are kept for
## ever; one is equipped in the Armoury's MELEE slot and replaces the bare fists for the
## ATTACK combo. All original designs.
##   reach / damage: added to every punch of the combo. speed: >1 swings faster.
##   look: how it is drawn (player.gd). glow: an energy weapon that leaves a bright trail.
##   wide: the swing also hits the lanes next to you. knock_all: every hit knocks down.
##   push: how much further robots are knocked back. multi: hits twice per swing.
##   finish: what the 3rd hit of the combo does extra (slash wave, piston blast,
##           ground quake, chain lightning, spin). shake / stop: extra hit feel.
##   swing / hit: the swing and impact sounds.
const MELEE := {
	"shock_baton": {"name": "SHOCK BATON", "rarity": "Common", "look": "baton", "color": "5bb8ff",
		"reach": 40.0, "damage": 1, "speed": 1.15, "finish": "chain", "shake": 1.0, "stop": 0.0,
		"swing": "baton_swing", "hit": "baton_zap", "type": "energy",
		"info": "Quick electric stick. The last hit zaps the robots nearby."},
	"torque_wrench": {"name": "TORQUE WRENCH", "rarity": "Common", "look": "wrench", "color": "c0c4cc",
		"reach": 45.0, "damage": 2, "speed": 0.85, "push": 1.6, "shake": 3.0, "stop": 0.02,
		"swing": "heavy_swing", "hit": "wrench_clang", "type": "heavy",
		"info": "A giant spanner. Slow, but every hit really clangs."},
	"arc_saber": {"name": "ARC SABER", "rarity": "Rare", "look": "saber", "color": "ff4a8a", "glow": true,
		"reach": 75.0, "damage": 2, "speed": 1.2, "finish": "slash", "shake": 1.5, "stop": 0.0,
		"swing": "saber_swing", "hit": "saber_hit", "type": "energy",
		"info": "A blade of pure energy. The last hit throws a slash wave."},
	"buzz_cleaver": {"name": "BUZZ CLEAVER", "rarity": "Rare", "look": "cleaver", "color": "ffb030",
		"reach": 60.0, "damage": 1, "speed": 1.0, "multi": true, "shake": 2.0, "stop": 0.0,
		"swing": "saw_rev", "hit": "metal_hit", "type": "heavy",
		"info": "A chainsaw sword. Every swing bites twice."},
	"pile_lance": {"name": "PILE LANCE", "rarity": "Rare", "look": "lance", "color": "5be3ff",
		"reach": 120.0, "damage": 2, "speed": 0.9, "push": 2.2, "finish": "piston", "shake": 3.0, "stop": 0.02,
		"swing": "lance_thrust", "hit": "hit_big", "type": "heavy",
		"info": "A long spear with a piston. The last hit fires it with a BANG."},
	"wrecking_ball": {"name": "WRECKING BALL", "rarity": "Legendary", "look": "ball", "color": "6e7682",
		"reach": 85.0, "damage": 4, "speed": 0.7, "wide": true, "knock_all": true, "push": 1.8,
		"finish": "spin", "shake": 9.0, "stop": 0.05,
		"swing": "chain_swing", "hit": "wreck_hit", "type": "heavy",
		"info": "A huge iron ball on a chain. Smashes robots in three lanes at once."},
	"quake_hammer": {"name": "QUAKE HAMMER", "rarity": "Legendary", "look": "hammer", "color": "ffd35a", "glow": true,
		"reach": 55.0, "damage": 3, "speed": 0.8, "push": 1.4, "finish": "quake", "shake": 6.0, "stop": 0.04,
		"swing": "heavy_swing", "hit": "hammer_slam", "type": "heavy",
		"info": "A glowing war hammer. The last hit smashes the ground and knocks everyone over."},
	# designed by the player: a wavy golden blade wrapped in flames, black guard and grip
	"inferno_blade": {"name": "INFERNO BLADE", "rarity": "Legendary", "look": "flame_blade", "color": "ff7a1a", "glow": true,
		"reach": 100.0, "damage": 3, "speed": 1.05, "burn": 2.0, "finish": "fire_slash", "shake": 3.0, "stop": 0.03,
		"swing": "saber_swing", "hit": "sizzle", "type": "energy",
		"info": "A blade of living fire. Every hit sets robots alight, and the last hit throws a wave of flame."},
	# RIFTCLEAVER (Mythical): a huge two-handed axe cut from rift crystal. Hits three lanes; the
	# last hit tears open a mini rift (rift_rip.gd) that drags robots in and slams them down.
	"riftcleaver": {"name": "RIFTCLEAVER", "rarity": "Mythical", "look": "rift_axe", "color": "b45cff", "glow": true,
		"reach": 90.0, "damage": 4, "speed": 0.85, "wide": true, "push": 1.4, "finish": "rift_pull", "shake": 6.0, "stop": 0.04,
		"swing": "heavy_swing", "hit": "hammer_slam", "type": "heavy",
		"info": "A giant axe of rift crystal that hits three lanes. The last hit tears open a mini rift that drags robots in and SLAMS them down!"},
}
const MELEE_LOOT := ["shock_baton", "torque_wrench", "arc_saber", "buzz_cleaver", "pile_lance",
	"wrecking_ball", "quake_hammer", "inferno_blade", "riftcleaver"]

## Stronger guns sound bigger: louder and deeper, and legendary guns add a bass thump.
## rarity -> [extra volume dB, pitch]
const SOUND_POWER := {"Starter": [0.0, 1.0], "Pickup": [1.5, 0.97], "Common": [1.0, 0.98],
	"Rare": [2.5, 0.93], "Legendary": [4.0, 0.86], "Mythical": [5.0, 0.8]}

## What can come out of a loot box, and how likely each rarity is.
const LOOT := ["rapid", "twin", "spread", "machine_gun", "shotgun", "flamethrower", "grenade",
	"rocket", "scatter", "plasma", "laser", "frost", "acid", "saw", "sonic",
	"rocket_pod", "storm", "railgun", "swarm", "inferno", "inferno_beam", "inferno_rack", "void_warper", "glacier_fang", "nuke_cannon", "thunderstrike"]
const RARITY_WEIGHT := {"Common": 60.0, "Rare": 30.0, "Legendary": 10.0, "Mythical": 3.0}
## A weapon you already own turns into this much iron.
const DUPLICATE_IRON := {"Common": 10, "Rare": 25, "Legendary": 60, "Mythical": 200}
const RARITY_COLOR := {"Starter": Color("c0c4cc"), "Pickup": Color("ffe066"), "Common": Color("9dd6ff"),
	"Rare": Color("b07cff"), "Legendary": Color("ffb030"), "Mythical": Color("ff5cf0")}


## Pick a random loot-box weapon, gun or melee (rarer ones come up less often).
## luck > 1 (a lucky box from hard mode) makes Rare and Legendary items more likely.
static func roll_loot(luck: float = 1.0) -> String:
	var pool: Array = LOOT + MELEE_LOOT
	var total := 0.0
	for id in pool:
		total += _loot_weight(id, luck)
	var r := randf() * total
	for id in pool:
		r -= _loot_weight(id, luck)
		if r <= 0.0:
			return id
	return LOOT[0]


## MYTHICAL METER (the player found Mythicals far too rare): every loot box fills it by one
## while there is a Mythical gun still to find, and the PITY_BOXES-th box is always a
## Mythical gun the player does not have yet. A new Mythical found any other way empties it too.
## Other boxes can still give weapons the player already has (they turn into iron).
const PITY_BOXES := 15

## Mythical guns can also be bought in the Armoury (gold, iron, titanium), no level needed.
## Price set by the parent (2026-12-11).
const BUY_COST := {"Mythical": [20000, 400, 40]}

## NUKE CORES (user, 2026-12-12): ammo for the super weapons (guns with "cores": true, so far
## only the Nuclear Cannon). Every other gun never runs out. Kept generous and cheap: getting
## a core gun brings CORE_START cores, the Armoury sells CORE_PACK for CORE_PRICE gold, each
## stage cleared gives CORE_STAGE, and a boss drops CORE_BOSS cores CORE_BOSS_CHANCE of the
## time. With none left the gun still fires, a weaker blast (shot "nukelite"), never a dead gun.
const CORE_START := 30
const CORE_PACK := 10
const CORE_PRICE := 100
const CORE_STAGE := 5
const CORE_BOSS := 3
const CORE_BOSS_CHANCE := 0.35

## Everything the AMMO tab of the Armoury sells (user, 2026-12-19). One row per kind of ammo:
## "key" = the number in the save, "flag" = the gun field that makes a gun use it,
## "gun" = the name shown when you do not own such a gun. To add an ammo type, add a row here.
const AMMO := {
	"cores": {"name": "NUKE CORES", "color": "7dff6a", "key": "cores", "flag": "cores", "gun": "Nuclear Cannon",
		"pack": CORE_PACK, "price": CORE_PRICE,
		"info": "One core a shot. +5 for every stage you clear. No cores = a smaller blast."},
}


## Does this gun use nuke cores?
static func uses_cores(id: String) -> bool:
	return GUNS.has(id) and GUNS[id].get("cores", false)


## The Mythical guns that come out of loot boxes.
static func mythicals() -> Array:
	return LOOT.filter(func(id): return GUNS[id].rarity == "Mythical")


## What a gun costs in the Armoury: [gold, iron, titanium], or [] if it can't be bought.
static func buy_cost(id: String) -> Array:
	if not GUNS.has(id):
		return []
	return BUY_COST.get(GUNS[id].rarity, [])


## A lucky loot box (from hard mode) makes Rare items this many times more likely,
## Legendary ones twice that, and Mythical ones twice that again.
const LUCKY := 2.0


static func _loot_weight(id: String, luck: float) -> float:
	var rarity: String = item(id).rarity
	var w: float = RARITY_WEIGHT[rarity]
	if rarity == "Rare":
		w *= luck
	elif rarity == "Legendary":
		w *= luck * luck
	elif rarity == "Mythical":
		w *= luck * luck * luck
	return w


## Collection order for menus: the blaster, then loot guns.
static func collection_order() -> Array:
	return ["blaster"] + LOOT


static func is_melee(id: String) -> bool:
	return MELEE.has(id)


## A gun's or a melee weapon's table row.
static func item(id: String) -> Dictionary:
	return MELEE[id] if MELEE.has(id) else GUNS[id]


## How a gun fires (FEEL), with defaults for anything missing.
static func feel(id: String) -> Dictionary:
	return FEEL.get(id, FEEL.blaster)
