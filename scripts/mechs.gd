extends RefCounted
## Every mech in the game: stats, price, what unlocks it and its special ability.
## Tweak the numbers here. The look of each mech (colours, size) is painted by
## tools/make_sprites.gd into art/<sheet>.png.
##
## hp: health. speed: 1.0 = Rustback. power: punch damage multiplier.
## jump: 1.0 = normal jump height. size: drawing size (matches the sprite sheet).
## cost: [gold, iron, titanium]. level: player level needed to buy it.
## special: see SPECIALS below. Extras: double_jump, revive (once per stage).

const ORDER := ["rustback", "sparrow", "grunt", "stormcaller", "viper", "ironclad",
	"phoenix", "specter", "colossus", "leviathan", "dreadferno"]

const MECHS := {
	"rustback": {"name": "RUSTBACK", "tier": "Common", "level": 1, "cost": [0, 0, 0],
		"hp": 100, "speed": 1.0, "power": 1.0, "jump": 1.0, "size": 1.0,
		"special": "shockwave", "info": "Balanced starter mech."},
	"sparrow": {"name": "SPARROW-X", "tier": "Common", "level": 1, "cost": [150, 0, 0],
		"hp": 80, "speed": 1.3, "power": 0.9, "jump": 1.1, "size": 0.9, "double_jump": true,
		"special": "dash", "info": "Fast and light. Can double jump."},
	"grunt": {"name": "GRUNT MK1", "tier": "Common", "level": 1, "cost": [150, 0, 0],
		"hp": 140, "speed": 0.8, "power": 1.2, "jump": 0.9, "size": 1.1,
		"special": "slam", "info": "Slow and tough."},
	"stormcaller": {"name": "STORMCALLER", "tier": "Rare", "level": 3, "cost": [600, 20, 0],
		"hp": 110, "speed": 1.0, "power": 1.0, "jump": 1.0, "size": 1.05,
		"special": "lightning", "info": "Electric. Its special zaps robots anywhere on screen."},
	"viper": {"name": "VIPER FRAME", "tier": "Rare", "level": 3, "cost": [600, 20, 0],
		"hp": 95, "speed": 1.2, "power": 1.5, "jump": 1.05, "size": 1.0,
		"special": "fang", "info": "Quick, and hits very hard."},
	"ironclad": {"name": "IRONCLAD", "tier": "Rare", "level": 3, "cost": [600, 30, 0],
		"hp": 180, "speed": 0.85, "power": 1.2, "jump": 0.9, "size": 1.15,
		"special": "iron_wall", "info": "Heavy armour. Its special makes it unhittable."},
	"phoenix": {"name": "PHOENIX PRIME", "tier": "Legendary", "level": 6, "cost": [3000, 50, 0],
		"hp": 150, "speed": 1.15, "power": 1.6, "jump": 1.15, "size": 1.1, "revive": true,
		"special": "fire_burst", "info": "Fire! Comes back to life once per stage."},
	"specter": {"name": "SPECTER ZERO", "tier": "Legendary", "level": 6, "cost": [3000, 50, 0],
		"hp": 130, "speed": 1.3, "power": 1.6, "jump": 1.1, "size": 1.05, "double_jump": true,
		"special": "cloak", "info": "Stealth. Cloaks: robots lose track of it."},
	"colossus": {"name": "COLOSSUS", "tier": "Titan", "level": 10, "cost": [1500, 60, 12],
		"hp": 300, "speed": 0.75, "power": 2.2, "jump": 0.85, "size": 1.3,
		"special": "ground_pound", "info": "Huge health, devastating hits, ground-pound special."},
	"leviathan": {"name": "LEVIATHAN", "tier": "Titan", "level": 10, "cost": [1500, 60, 12],
		"hp": 240, "speed": 1.0, "power": 1.8, "jump": 1.0, "size": 1.3,
		"special": "shield_dome", "info": "Balanced Titan with a shield dome."},
	# DREADFERNO: the first friendly Riftborn, a kaiju drawn by the designer. Not a mech: it has no
	# guns. Its long flaming claws reach about twice as far as a mech's fists and set robots on
	# fire, FIRE is its flame breath, and its special is a huge fire beam. It only joins once
	# the rift under the Lost Temple has been found ("rift": true, Profile.rift_found()).
	# creature: drawn and played as a creature (player.gd). reach: claw reach x a mech's fists.
	# view: how big it is drawn in the menus (it is long, so a bit smaller).
	"dreadferno": {"name": "DREADFERNO", "tier": "Riftborn", "level": 1, "cost": [0, 0, 0],
		"hp": 220, "speed": 0.95, "power": 1.7, "jump": 0.95, "size": 1.35, "creature": true, "rift": true,
		"reach": 2.0, "view": 0.6, "special": "dread_beam",
		"info": "A Riftborn kaiju who fights for us! Long flaming claws, fire breath and a fiery spine."},
}

## Special abilities. They use ENERGY (the blue bar), then need a short rest.
const SPECIAL_COST := 50
const SPECIAL_COOLDOWN := 4.0
const SPECIALS := {
	"shockwave": "SHOCKWAVE: a blast down your lane",
	"dash": "AIR DASH: zoom forward through robots",
	"slam": "GROUND SLAM: knocks down everything near you",
	"lightning": "CHAIN LIGHTNING: zaps 4 robots anywhere",
	"fang": "FANG STRIKE: a huge hit in front",
	"iron_wall": "IRON WALL: nothing can hurt you for 5 s",
	"fire_burst": "FIRE BURST: an explosion that only hurts robots",
	"cloak": "CLOAK: robots can't see you for 5 s, double damage",
	"ground_pound": "GROUND POUND: a massive quake",
	"shield_dome": "SHIELD DOME: blocks everything and pushes robots away",
	"dread_beam": "DREAD BEAM: its spine blazes, then a giant fire beam roars down the lane",
}

## Codes: type a mech's name on the Codes screen to unlock it (once per player).
## Titans can't be unlocked with a code: they always need titanium.
## PHOENIX is the special legendary code.
const CODES := {
	"RUSTBACK": "rustback", "SPARROW": "sparrow", "SPARROWX": "sparrow",
	"GRUNT": "grunt", "GRUNTMK1": "grunt", "STORMCALLER": "stormcaller",
	"VIPER": "viper", "VIPERFRAME": "viper", "IRONCLAD": "ironclad",
	"PHOENIX": "phoenix", "PHOENIXPRIME": "phoenix",
}
const TITAN_CODES := ["COLOSSUS", "LEVIATHAN"]
## Riftborn allies: their code only works once the rift has been found.
const RIFT_CODES := {"DREADFERNO": "dreadferno"}
