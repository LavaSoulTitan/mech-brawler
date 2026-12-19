extends RefCounted
## Every mech in the game: stats, price, what unlocks it and its special ability.
## Tweak the numbers here. The look of each mech (colours, size) is painted by
## tools/make_sprites.gd into art/<sheet>.png.
##
## hp: health. speed: 1.0 = Rustback. power: punch damage multiplier.
## jump: 1.0 = normal jump height. size: drawing size (matches the sprite sheet).
## cost: [gold, iron, titanium]. level: player level needed to buy it.
## special: see SPECIALS below. Extras: double_jump, revive (once per stage).

const ORDER := ["rustback", "sparrow", "grunt", "stormcaller", "viper", "ironclad", "medic",
	"phoenix", "specter", "colossus", "leviathan", "inferno", "rifttitan", "glacior",
	"dreadferno", "dreadblaze", "shivertail", "voltwing"]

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
	# MEDIC: the designer's healer (white and red). Its LIFE DRAIN steals health from robots and shares it with a partner.
	"medic": {"name": "MEDIC", "tier": "Rare", "level": 3, "cost": [10000, 1000, 20],
		"hp": 200, "speed": 1.0, "power": 0.9, "jump": 1.0, "size": 1.1,
		"special": "life_drain", "info": "Steals health from robots and shares it with its partner."},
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
	# DREADBLAZE: Dreadferno EVOLVED (the designer's drawing): bigger, darker, a crest of flaming spikes,
	# flaming hands and feet, and a huge mane of fire running down its long tail. Never bought or coded:
	# it is earned by finishing DREADFERNO'S EVOLUTION QUEST (Stages.QUEST_FIRST, Profile.evolve). Dreadferno
	# stays in the hangar too. "evolved": the quest gives it. "art": its sheet is painted this much bigger than
	# Dreadferno's (the mouth and the live flames scale with it).
	"dreadblaze": {"name": "DREADBLAZE", "tier": "Riftborn", "level": 1, "cost": [0, 0, 0],
		"hp": 320, "speed": 1.0, "power": 2.4, "jump": 1.0, "size": 1.6, "creature": true, "evolved": true,
		"reach": 2.3, "view": 0.5, "breath": "blaze_breath", "special": "blaze_beam",
		"info": "Dreadferno, EVOLVED! Bigger and fierier: a blazing crest, flaming hands and feet, and a river of fire down its tail."},
	# MYTHICAL (the tier above Legendary and Titan), designed by the player: a hunched fire beast
	# with a mane of flame. With the Inferno Blade AND the Inferno Beam equipped it blazes with
	# flame and does double damage (Player.inferno_set). Its special has its own charges.
	"inferno": {"name": "INFERNO", "tier": "Mythical", "level": 10, "cost": [30000, 10000, 1000],
		"hp": 300, "speed": 1.05, "power": 2.4, "jump": 1.1, "size": 1.2, "double_jump": true,
		"special": "inferno_burst",
		"info": "Mythical fire beast. With the Inferno Blade and Inferno Beam it blazes with flame for maximum damage."},
	# RIFT TITAN (Mythical, designed by the player): a tall, lean, athletic Titan in pink armour
	# slashed with purple, powered by Riftborn energy. Faster and jumpier than the other Titans.
	# Its special sprays rift energy up into the air (rift_blob.gd), see RIFT_* below.
	"rifttitan": {"name": "RIFT TITAN", "tier": "Mythical", "level": 10, "cost": [30000, 10000, 1000],
		"hp": 260, "speed": 1.35, "power": 2.2, "jump": 1.25, "size": 1.35, "double_jump": true,
		"special": "rift_storm",
		"info": "Mythical Titan charged with Riftborn energy. Tall, fast and athletic: double jump, and a Rift Storm that hunts robots down."},
	# GLACIOR (Mythical): an ice titan in frost-white armour with crystal spikes. Its BLIZZARD
	# special freezes every robot on screen. With the Glacier Fang equipped it is the FROZEN SET
	# (Player.glacior_set): a frosty aura, double damage, and longer freezes.
	"glacior": {"name": "GLACIOR", "tier": "Mythical", "level": 10, "cost": [30000, 10000, 1000],
		"hp": 320, "speed": 0.95, "power": 2.3, "jump": 1.0, "size": 1.3,
		"special": "blizzard",
		"info": "Mythical ice titan. Its Absolute Zero freezes every robot on screen. With the Glacier Fang it is the Frozen Set: double damage!"},
	# More friendly Riftborn, played like Dreadferno ("creature"). Each one joins once the rift in
	# its region is closed: rift_stage = the stage index that must be cleared (Stages.STAGES).
	# breath: its FIRE gun (weapons.gd). claw: what its claws do (burn / freeze / shock).
	# glide: holding JUMP in the air floats down slowly.
	"shivertail": {"name": "SHIVERTAIL", "tier": "Riftborn", "level": 1, "cost": [0, 0, 0],
		"hp": 170, "speed": 1.25, "power": 1.3, "jump": 1.15, "size": 1.2, "creature": true, "rift": true,
		"rift_stage": 15, "double_jump": true, "reach": 1.6, "view": 0.65, "breath": "frost_breath", "claw": "freeze",
		"special": "blizzard_dash",
		"info": "A quick frost raptor from Frostbite Harbour. Icy claws, freezing breath and a double jump."},
	"voltwing": {"name": "VOLTWING", "tier": "Riftborn", "level": 1, "cost": [0, 0, 0],
		"hp": 190, "speed": 1.1, "power": 1.5, "jump": 1.2, "size": 1.25, "creature": true, "rift": true,
		"rift_stage": 21, "glide": true, "reach": 1.7, "view": 0.62, "breath": "volt_breath", "claw": "shock",
		"special": "thunder_dive",
		"info": "A storm creature from Stormreach. Hold JUMP to glide, spit lightning, and crash down with a Thunder Dive!"},
}

## Glacior's BLIZZARD: freezes every robot within BLIZZARD_RANGE (any lane, flyers too) for
## BLIZZARD_FREEZE seconds and does BLIZZARD_DAMAGE. Bosses get chilled and frostbite.
const BLIZZARD_RANGE := 900.0
const BLIZZARD_FREEZE := 3.0
const BLIZZARD_DAMAGE := 5
## The Frozen Set (Glacior + Glacier Fang): all its damage x this.
const GLACIOR_SET_MULT := 2

## Shivertail's BLIZZARD DASH: it races forward DASH_DIST in DASH_TIME, can't be hurt, and
## freezes and hurts every robot it passes (its lane and the ones next to it).
const ICE_DASH_TIME := 0.38
const ICE_DASH_SPEED := 1300.0
const ICE_DASH_DAMAGE := 4
const ICE_DASH_FREEZE := 2.5

## Voltwing's THUNDER DIVE: it springs high into the air, then crashes down. Where it lands,
## lightning strikes: every robot within DIVE_REACH (an ellipse: along the street, across the
## lanes) takes DIVE_DAMAGE and is knocked down, and the lightning jumps on to DIVE_CHAIN more.
const DIVE_LAUNCH := 1500.0
const DIVE_REACH := Vector2(320.0, 130.0)
const DIVE_DAMAGE := 9
const DIVE_CHAIN := 3
## Voltwing's glide: while JUMP is held and it is falling, it falls no faster than this.
const GLIDE_FALL := 170.0

## Rift Titan's RIFT STORM (player._rift_storm, rift_blob.gd): RIFT_GLOBS globs of purple
## rift energy spray up out of its shoulders and each bursts in the air into RIFT_SPLIT
## splodges. The splodges home in on robots anywhere within RIFT_RANGE (spread out over
## them, nearest first), rain down, STICK, and blow up RIFT_STICK seconds later for
## RIFT_DAMAGE (half that to anything right next to it). With no robots about they land
## on the street in front and blow up there. It uses energy like the other specials.
const RIFT_GLOBS := 5
const RIFT_SPLIT := 3
const RIFT_RANGE := 950.0
const RIFT_DAMAGE := 7
const RIFT_STICK := Vector2(1.0, 1.8)    # seconds stuck before it blows (random in this range)
const RIFT_SPLASH := 80.0

## Inferno's FIRE WAVE: INFERNO_CHARGES uses, then it needs INFERNO_FUEL damage dealt with
## the Inferno weapons (Beam, Blade, Rack, Cannon) to fill back up. Time
## does not recharge it, and it does not use energy. With the full Inferno set (blade + beam)
## all of Inferno's damage is multiplied by INFERNO_SET_MULT.
const INFERNO_CHARGES := 2
const INFERNO_FUEL := 150
const INFERNO_GAP := 0.8          # seconds between the two bursts
const INFERNO_BURST_DAMAGE := 12
const INFERNO_BURST_BURN := 4.0
const INFERNO_BURST_REACH := Vector2(470.0, 210.0)
const INFERNO_SET_MULT := 2
const INFERNO_SHOTS := ["lava", "inferno", "fireslash", "firemissile"]

## The redrawn mechs' specials (2026-12-16, pictures in special_art.gd and shield_art.gd). The numbers are
## guesses until they are playtested.
const RIPPER_REACH := 500.0           # Rustback GROUND RIPPER (was a 360 shockwave)
const DASH_POP_REACH := 150.0         # Sparrow-X AFTERBURNER DASH: the sonic boom where the dash ends
const DASH_POP_DAMAGE := 2
const STORM_TARGETS := 5              # Stormcaller STORM CALL (was 4 robots)
const FANG_VENOM := 3.0               # Viper TWIN FANG: seconds of venom after the bite
const BULWARK_REACH := Vector2(300.0, 110.0)   # Ironclad BULWARK: the clang as the armour locks on
const BULWARK_DAMAGE := 2
const AEGIS_REACH := Vector2(380.0, 130.0)     # Leviathan AEGIS: the burst as the shield deploys (was 260, 2 damage)
const AEGIS_DAMAGE := 5
const PHOENIX_REACH := Vector2(400.0, 140.0)   # Phoenix Prime PHOENIX RISING: the ring of fire
const PHOENIX_DAMAGE := 5
const PHOENIX_BURN := 3.0
const GHOST_FLASH_REACH := Vector2(260.0, 100.0)   # Specter GHOST PROTOCOL: the blade flash as it reappears
const GHOST_FLASH_DAMAGE := 4
const TITANFALL_DAMAGE := 8           # Colossus TITANFALL (was a 6 damage Ground Pound)
const TITANFALL_TOSS := 820.0         # how hard robots are thrown up
const SCORCH_TIME := 3.0              # Inferno ERUPTION: the road keeps burning this long
const SCORCH_TICK := 0.5

## Special abilities. They use ENERGY (the blue bar), then need a short rest.
const SPECIAL_COST := 50
const SPECIAL_COOLDOWN := 4.0
const SPECIALS := {
	"shockwave": "GROUND RIPPER: tears the road open down your lane behind a giant shockwave",
	"dash": "AFTERBURNER DASH: rockets forward through robots and ends in a sonic boom",
	"slam": "CRATER SLAM: smashes a crater that knocks down everything near you",
	"lightning": "STORM CALL: a storm cloud strikes 5 robots anywhere with lightning",
	"fang": "TWIN FANG: giant jaws snap shut in front for a huge hit, and the venom keeps hurting",
	"iron_wall": "BULWARK: golden armour locks on for 5 s. Nothing can hurt you, and it slams robots away",
	"fire_burst": "PHOENIX RISING: leaps up on wings of flame and a ring of fire sets robots alight",
	"life_drain": "LIFE DRAIN: 3 s, steals health from the 4 nearest robots (each point heals 3) and shares it between you and your partner; in PvP it also drains the other mech",
	"cloak": "GHOST PROTOCOL: vanish for 5 s behind a hologram decoy, double damage, then reappear with a blade flash",
	"ground_pound": "TITANFALL: smashes a molten crater, throws up a ring of road slabs and hurls robots into the air",
	"shield_dome": "AEGIS: a shield that hugs the hull for 6 s and bursts out when it deploys, blasting robots away",
	"dread_beam": "DREAD BEAM: its spine blazes, then a giant fire beam roars down the lane",
	"blaze_beam": "BLAZE LANCE: a beam as thick as its head sets the road alight, then ends in a SUPERNOVA of fire all round",
	"rift_storm": "RIFT STORM: sprays rift energy into the sky that rains down on robots, sticks, then blows up",
	"inferno_burst": "ERUPTION: a pillar of fire and a wall of flame in all directions that leaves the road burning. 2 uses, then deal damage with Inferno weapons to recharge it",
	"blizzard": "ABSOLUTE ZERO: frost races over the road and locks every robot on screen in a crystal of ice",
	"blizzard_dash": "GLACIER RUSH: races forward as a ridge of ice bursts up behind it, locking every robot it passes in a crystal",
	"thunder_dive": "THUNDER DIVE: leaps sky high, then crashes down in a blast of lightning",
}

## Codes: type a mech's name on the Codes screen to unlock it (once per player).
## Titans can't be unlocked with a code: they always need titanium.
## PHOENIX is the special legendary code.
const CODES := {
	"RUSTBACK": "rustback", "SPARROW": "sparrow", "SPARROWX": "sparrow",
	"GRUNT": "grunt", "GRUNTMK1": "grunt", "STORMCALLER": "stormcaller",
	"VIPER": "viper", "VIPERFRAME": "viper", "IRONCLAD": "ironclad", "MEDIC": "medic",
	"PHOENIX": "phoenix", "PHOENIXPRIME": "phoenix",
}
const TITAN_CODES := ["COLOSSUS", "LEVIATHAN"]
## Riftborn allies: their code only works once the rift has been found.
const RIFT_CODES := {"DREADFERNO": "dreadferno", "SHIVERTAIL": "shivertail", "VOLTWING": "voltwing"}
## Mythical mechs can't be coded either.
const MYTHIC_CODES := ["INFERNO", "RIFTTITAN", "GLACIOR"]
