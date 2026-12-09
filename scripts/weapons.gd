extends RefCounted
## Every gun a mech can fire.
##
## Two sorts:
##  - Pickup guns (spread, rocket) are found in a stage. They have ammo and are
##    lost when it runs out.
##  - Collection guns come out of loot boxes and are kept for ever. In the Hangar
##    you choose a PRIMARY and a SECONDARY gun; the SWAP button switches between
##    them in a fight. They never run out, but they heat up (heat = heat per
##    shot, a gun overheats at 100 and has to cool). Each gun has its own heat,
##    so swapping lets the other one cool down.
##
## type: energy, projectile or particle (just for the Hangar list).
## shots: one [shot kind, up/down drift] per projectile (shot kinds are in player_shot.gd).
## jitter: random extra drift for each shot (sprays). rate: seconds between shots.
## recoil: pushes the mech back. look: how the gun is drawn on the mech's arm.
## color: the gun's colour on the arm and in menus.

const GUNS := {
	"blaster": {"name": "ARM BLASTER", "type": "energy", "rate": 0.2, "heat": 13.0, "ammo": 0,
		"shots": [["bolt", 0.0]], "rarity": "Starter", "look": "built_in", "color": "5be3ff",
		"info": "Your mech's own gun. Never runs out, but overheats."},
	# ---- pickup guns (temporary, found in stages)
	"spread": {"name": "SPREAD BLASTER", "type": "energy", "rate": 0.3, "heat": 0.0, "ammo": 30,
		"shots": [["spread", -160.0], ["spread", 0.0], ["spread", 160.0]], "rarity": "Pickup", "look": "spread", "color": "4f8a2a"},
	"rocket": {"name": "ROCKETS", "type": "projectile", "rate": 0.6, "heat": 0.0, "ammo": 6, "recoil": 120.0,
		"shots": [["rocket", 0.0]], "rarity": "Pickup", "look": "rocket", "color": "6b7a3a"},
	# ---- collection guns: Common
	"rapid": {"name": "RAPID BLASTER", "type": "energy", "rate": 0.12, "heat": 8.0,
		"shots": [["bolt", 0.0]], "rarity": "Common", "look": "rifle", "color": "4fa8ff",
		"info": "A blaster that fires really fast."},
	"twin": {"name": "TWIN BLASTER", "type": "energy", "rate": 0.22, "heat": 14.0,
		"shots": [["bolt", -40.0], ["bolt", 40.0]], "rarity": "Common", "look": "twin", "color": "5be3ff",
		"info": "Two bolts at once."},
	"machine_gun": {"name": "MACHINE GUN", "type": "projectile", "rate": 0.08, "heat": 6.0, "jitter": 25.0,
		"shots": [["bullet", 0.0]], "rarity": "Common", "look": "rifle", "color": "7a7a6a",
		"info": "A hail of bullets."},
	"shotgun": {"name": "SCRAP SHOTGUN", "type": "projectile", "rate": 0.55, "heat": 24.0, "jitter": 140.0, "recoil": 60.0,
		"shots": [["shell", 0.0], ["shell", 0.0], ["shell", 0.0], ["shell", 0.0], ["shell", 0.0]],
		"rarity": "Common", "look": "tube", "color": "8a5a3a", "info": "Five pellets, short range, big punch."},
	"flamethrower": {"name": "FLAMETHROWER", "type": "particle", "rate": 0.05, "heat": 4.5, "jitter": 60.0,
		"shots": [["flame", 0.0]], "rarity": "Common", "look": "tank", "color": "d6362f",
		"info": "Short-range fire that goes through robots."},
	"grenade": {"name": "GRENADE LAUNCHER", "type": "projectile", "rate": 0.75, "heat": 30.0, "recoil": 50.0,
		"shots": [["grenade", 0.0]], "rarity": "Common", "look": "tube", "color": "4f6a3a",
		"info": "Lobs bouncing bombs over crates."},
	# ---- Rare
	"scatter": {"name": "SCATTER CANNON", "type": "energy", "rate": 0.45, "heat": 24.0,
		"shots": [["spread", -220.0], ["spread", -110.0], ["spread", 0.0], ["spread", 110.0], ["spread", 220.0]],
		"rarity": "Rare", "look": "spread", "color": "9dff5a", "info": "Five pellets in a wide fan across lanes."},
	"plasma": {"name": "PLASMA LANCE", "type": "energy", "rate": 0.5, "heat": 26.0,
		"shots": [["plasma", 0.0]], "rarity": "Rare", "look": "rifle", "color": "c86bff",
		"info": "Big plasma ball, goes through robots."},
	"laser": {"name": "LASER RIFLE", "type": "energy", "rate": 0.35, "heat": 18.0,
		"shots": [["laser", 0.0]], "rarity": "Rare", "look": "rifle", "color": "ff4a6a",
		"info": "A beam that hits everything in the lane."},
	"frost": {"name": "FROST SPRAYER", "type": "particle", "rate": 0.06, "heat": 5.0, "jitter": 50.0,
		"shots": [["frost", 0.0]], "rarity": "Rare", "look": "tank", "color": "9fd0ff",
		"info": "Icy spray. Frozen robots move slowly."},
	"acid": {"name": "ACID SPITTER", "type": "particle", "rate": 0.25, "heat": 14.0, "jitter": 30.0,
		"shots": [["acid", 0.0], ["acid", 0.0]], "rarity": "Rare", "look": "tank", "color": "7dff3a",
		"info": "Sticky acid blobs that melt robots."},
	"saw": {"name": "SAW LAUNCHER", "type": "projectile", "rate": 0.45, "heat": 22.0,
		"shots": [["saw", 0.0]], "rarity": "Rare", "look": "tube", "color": "c0c4cc",
		"info": "Spinning saw blades that slice through robots."},
	"sonic": {"name": "SONIC BOOMER", "type": "energy", "rate": 0.6, "heat": 25.0,
		"shots": [["sonic", 0.0]], "rarity": "Rare", "look": "dish", "color": "ffe066",
		"info": "A sound wave that hits the lanes next to you too."},
	# ---- Legendary
	"rocket_pod": {"name": "ROCKET POD", "type": "projectile", "rate": 0.8, "heat": 34.0, "recoil": 90.0,
		"shots": [["rocket", 0.0]], "rarity": "Legendary", "look": "rocket", "color": "6b7a3a",
		"info": "Endless rockets (they need to cool)."},
	"storm": {"name": "STORM COIL", "type": "energy", "rate": 0.2, "heat": 12.0,
		"shots": [["zap", 0.0]], "rarity": "Legendary", "look": "dish", "color": "b8f4ff",
		"info": "Lightning bolts that go through robots."},
	"railgun": {"name": "RAIL GUN", "type": "projectile", "rate": 0.9, "heat": 40.0, "recoil": 140.0,
		"shots": [["rail", 0.0]], "rarity": "Legendary", "look": "rifle", "color": "3f8ad0",
		"info": "One massive slug that smashes through everything."},
	"swarm": {"name": "SWARM MISSILES", "type": "projectile", "rate": 0.7, "heat": 30.0,
		"shots": [["homing", -90.0], ["homing", 0.0], ["homing", 90.0]], "rarity": "Legendary", "look": "rocket", "color": "d6a02f",
		"info": "Three mini-missiles that chase robots into their lanes."},
	"inferno": {"name": "INFERNO CANNON", "type": "particle", "rate": 0.07, "heat": 6.5, "jitter": 80.0,
		"shots": [["inferno", 0.0]], "rarity": "Legendary", "look": "tank", "color": "ff8a1a",
		"info": "A roaring wall of fire."},
}

## The sound each gun makes when it fires (sound names are in audio.gd).
const SOUNDS := {
	"blaster": "bolt", "spread": "spread", "rocket": "rocket_fire", "rapid": "rapid", "twin": "twin",
	"machine_gun": "bullet", "shotgun": "shotgun", "flamethrower": "flame", "grenade": "grenade_fire",
	"scatter": "spread", "plasma": "plasma", "laser": "laser", "frost": "frost", "acid": "acid",
	"saw": "saw_fire", "sonic": "sonic", "rocket_pod": "rocket_fire", "storm": "zap", "railgun": "rail",
	"swarm": "homing", "inferno": "inferno",
}

## Stronger guns sound bigger: louder and deeper, and legendary guns add a bass thump.
## rarity -> [extra volume dB, pitch]
const SOUND_POWER := {"Starter": [0.0, 1.0], "Pickup": [1.5, 0.97], "Common": [1.0, 0.98],
	"Rare": [2.5, 0.93], "Legendary": [4.0, 0.86]}

## What can come out of a loot box, and how likely each rarity is.
const LOOT := ["rapid", "twin", "machine_gun", "shotgun", "flamethrower", "grenade",
	"scatter", "plasma", "laser", "frost", "acid", "saw", "sonic",
	"rocket_pod", "storm", "railgun", "swarm", "inferno"]
const RARITY_WEIGHT := {"Common": 60.0, "Rare": 30.0, "Legendary": 10.0}
## A weapon you already own turns into this much iron.
const DUPLICATE_IRON := {"Common": 10, "Rare": 25, "Legendary": 60}
const RARITY_COLOR := {"Starter": Color("c0c4cc"), "Pickup": Color("ffe066"), "Common": Color("9dd6ff"),
	"Rare": Color("b07cff"), "Legendary": Color("ffb030")}


## Pick a random loot-box weapon (rarer ones come up less often).
static func roll_loot() -> String:
	var total := 0.0
	for id in LOOT:
		total += RARITY_WEIGHT[GUNS[id].rarity]
	var r := randf() * total
	for id in LOOT:
		r -= RARITY_WEIGHT[GUNS[id].rarity]
		if r <= 0.0:
			return id
	return LOOT[0]


## Collection order for menus: the blaster, then loot guns.
static func collection_order() -> Array:
	return ["blaster"] + LOOT
