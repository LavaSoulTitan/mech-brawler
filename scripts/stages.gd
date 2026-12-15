extends RefCounted
## The stages. Each one is a street with 3 fight zones and a boss at the end.
## Stage 1 has hand-placed scenery; the others are laid out by a seeded random
## mix (the same every time you play), using the `mix` of prop kinds.
##
## waves: the enemies in each fight zone (grunt, shooter, heavy, hopper, sniper,
##   mortar; see enemy.gd).
## hp / dmg: how much tougher the robots are than on stage 1.
## boss: which boss waits at the end (see BOSSES in boss.gd).
## theme: colours for the sky, buildings and road (see stage_layer.gd).
##   "night": true = a Neon Night stage: darker robots and mechs, stronger lights,
##   neon reflected in the wet road, lamp light cones. "rain": true adds rain (rain.gd).
## biome: which backdrop and scenery is drawn: "city" (stages 1-6, the default),
##   "suburbs", "country", "desert" or "jungle" (stages 7-12, outside the city).
## mix: how often each prop kind turns up (stages 2-12).
## specials: the interactive things a stage always has in the same places
##   (trampolines, geysers, beehives...): [kind, x, lane y]. A stage with
##   specials gets these instead of the city's hydrants and secret wall.
## summon: which robot the boss calls in as backup (default "grunt").

const WAVE_X := [900.0, 1800.0, 2700.0]
const BOSS_X := 3380.0       # walk past this and the boss arrives

const STAGES := [
	{"name": "NEON STREET", "boss": "wrecker", "hp": 1.0, "dmg": 1.0,
		"waves": [["grunt", "grunt"], ["grunt", "shooter", "grunt"], ["heavy", "grunt", "shooter", "grunt"]],
		"theme": {"sky": ["141838", "6b2f63", "f08a5d"], "sun": "ffcf6a", "far": ["3a2f5c", "262449"],
			"buildings": ["6d4c5c", "4f6a7a", "7a6a4f", "5c4f7a", "4f7a62"], "road": "34343f", "pavement": "8d8a96", "art": "stage1", "art_roof": ["241c2c", "5a4a66"]}},
	{"name": "DOCKLANDS", "boss": "volt", "hp": 1.15, "dmg": 1.1,
		"waves": [["grunt", "shooter", "grunt"], ["heavy", "grunt", "grunt", "shooter"], ["shooter", "shooter", "grunt", "heavy", "grunt"]],
		"mix": {"crate": 4, "barrel": 3, "explosive": 2, "chemdrum": 1, "pallet": 2, "tyres": 2, "generator": 1, "car": 1, "dumpster": 1, "sign": 1, "vending": 1},
		"theme": {"sky": ["060a1e", "15284f", "3f6d9a"], "sun": "e8f0ff", "far": ["1f2f4f", "142038"],
			"buildings": ["3e4f63", "4f5c6e", "2f4a5a", "5a4f4a", "3a5a5a"], "road": "2b2f3a", "pavement": "6e7682", "moon": true, "night": true, "art": "stage2", "art_roof": ["10182c", "3a4a68"], "art_fill": "141a28", "art_road_dy": 44.0,
			"art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"]}},
	{"name": "SCRAP FACTORY", "boss": "crusher", "hp": 1.3, "dmg": 1.2,
		"waves": [["grunt", "grunt", "heavy"], ["shooter", "heavy", "grunt", "shooter"], ["heavy", "heavy", "grunt", "shooter", "grunt"]],
		"mix": {"crate": 2, "barrel": 3, "explosive": 3, "chemdrum": 2, "pallet": 1, "tyres": 2, "generator": 1, "transformer": 1, "car": 1, "sign": 1, "vending": 1},
		"theme": {"sky": ["2a1a10", "7a3a1a", "f0a040"], "sun": "fff0a0", "far": ["4a3020", "33231a"],
			"buildings": ["6a5040", "5a5a5a", "7a5a3a", "4a4a52", "6a4a3a"], "road": "38332e", "pavement": "8a8070", "art": "stage3", "art_roof": ["1c1210", "5a3a2a"], "art_fill": "1b1714", "art_road_dy": 44.0,
			"art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"]}},
	{"name": "RAINY DOWNTOWN", "boss": "wrecker2", "hp": 1.45, "dmg": 1.3,
		"waves": [["grunt", "shooter", "shooter", "grunt"], ["heavy", "grunt", "shooter", "heavy"], ["grunt", "grunt", "shooter", "shooter", "heavy", "heavy"]],
		"mix": {"crate": 2, "barrel": 2, "explosive": 2, "dumpster": 2, "dumpster_neon": 2, "phonebooth": 2, "newsbox": 2, "car": 2, "sign": 2, "vending": 2},
		"theme": {"sky": ["0a1418", "1c3a40", "3f7070"], "sun": "c8fff0", "far": ["1a3036", "10222a"],
			"buildings": ["2f4a4f", "3a3f55", "4a3a4f", "2f4f3f", "4f4f5a"], "road": "23282d", "pavement": "5e6a70", "moon": true, "night": true, "rain": true,
			"art": "stage4", "art_roof": ["0c1a20", "2f5560"], "art_fill": "10161a", "art_road_dy": 44.0,
			"art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"]}},
	{"name": "DESERT HIGHWAY", "boss": "volt2", "hp": 1.6, "dmg": 1.4,
		"waves": [["heavy", "shooter", "grunt", "grunt"], ["shooter", "shooter", "heavy", "grunt", "grunt"], ["heavy", "heavy", "shooter", "shooter", "grunt", "grunt"]],
		"mix": {"crate": 4, "barrel": 3, "explosive": 3, "car": 2, "sign": 2, "vending": 1},
		"theme": {"sky": ["3a7ac8", "7ab0e0", "f8d890"], "sun": "fff8d0", "far": ["c89a6a", "a87a4f"],
			"buildings": ["c8a070", "b08a5a", "d0b080", "a07050", "b89a7a"], "road": "4a4440", "pavement": "b8a890",
			"art": "stage5", "art_fill": "2a2622", "art_road_dy": 44.0,
			"art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"]}},
	{"name": "ROBOT HQ", "boss": "overlord", "hp": 1.8, "dmg": 1.5,
		"waves": [["heavy", "shooter", "shooter", "grunt", "grunt"], ["heavy", "heavy", "shooter", "grunt", "grunt", "shooter"], ["heavy", "heavy", "shooter", "shooter", "grunt", "grunt", "grunt"]],
		"mix": {"crate": 2, "barrel": 2, "explosive": 3, "pallet": 1, "generator": 1, "transformer": 2, "chemdrum": 1, "car": 1, "sign": 1, "vending": 2, "dumpster_neon": 1, "newsbox": 1},
		"theme": {"sky": ["1a0508", "4a0a14", "b02a2a"], "sun": "ff8a6a", "far": ["3a1018", "260a10"],
			"buildings": ["4a2a30", "3a3040", "5a2a2a", "2f2f3a", "4a3a3a"], "road": "2a2428", "pavement": "6a5a60", "night": true,
			"art": "stage6", "art_fill": "140c10", "art_road_dy": 44.0,
			"art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"]}},

	# ---- Beyond the city: the robots fall back to the suburbs, the farms, the desert
	# and at last to an old temple deep in the jungle.
	{"name": "MAPLE LANE", "biome": "suburbs", "boss": "mower", "hp": 1.9, "dmg": 1.55, "summon": "hopper",
		"waves": [["grunt", "hopper", "grunt", "shooter"], ["hopper", "hopper", "heavy", "shooter", "grunt"],
			["heavy", "hopper", "shooter", "shooter", "grunt", "hopper"]],
		"mix": {"fence": 4, "bin": 4, "mailbox": 3, "gnome": 2, "minivan": 1, "bbq": 2, "crate": 1, "wheeliebins": 3, "picnic": 2},
		"specials": [["trampoline", 760.0, 600.0], ["sprinkler", 1420.0, 560.0], ["trampoline", 2050.0, 520.0],
			["shed", 2330.0, 478.0], ["sprinkler", 2600.0, 640.0], ["trampoline", 3150.0, 620.0]],
		"theme": {"art": "stage7", "art_fill": "3a5a2a", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["3a7ad0", "7ab8ec", "d8f0ff"], "sun": "fff8d0", "far": ["7aa86a", "5a8a55"],
			"buildings": ["e8d8b0", "b8d0e0", "f0c0a0", "c8e0b0", "e0e0e8"], "roof": ["a04a3a", "4a5a7a", "6a4a3a"],
			"grass": "5fae48", "road": "3f4148", "pavement": "b8b4aa", "day": true}},
	{"name": "HAYFIELD FARM", "biome": "country", "boss": "harvester", "hp": 2.0, "dmg": 1.6, "summon": "hopper",
		"waves": [["hopper", "grunt", "sniper", "grunt"], ["heavy", "hopper", "sniper", "grunt", "hopper"],
			["heavy", "heavy", "sniper", "hopper", "shooter", "grunt"]],
		"mix": {"haybale": 5, "woodfence": 3, "scarecrow": 2, "crate": 2, "barrel": 2, "explosive": 1, "churns": 3, "haywagon": 2},
		"specials": [["beehive", 980.0, 520.0], ["tractor", 1500.0, 620.0], ["trough", 1880.0, 560.0],
			["barn", 2240.0, 478.0], ["beehive", 2420.0, 640.0], ["trough", 2900.0, 600.0]],
		"theme": {"art": "stage8", "art_fill": "4a3a22", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["4a88d8", "88c0ec", "fff0c0"], "sun": "fff4b0", "far": ["6aa050", "4f8a40"],
			"buildings": ["b03a2a", "c8a060", "8a6a4a"], "grass": "7ab850", "field": "e0c060",
			"road": "8a6a48", "pavement": "6f9a48", "day": true}},
	{"name": "RUSTY BADLANDS", "biome": "desert", "boss": "stinger", "hp": 2.15, "dmg": 1.65, "summon": "sniper",
		"waves": [["sniper", "grunt", "hopper", "grunt"], ["mortar", "heavy", "grunt", "sniper", "hopper"],
			["mortar", "heavy", "sniper", "hopper", "grunt", "grunt"]],
		"mix": {"rock": 3, "cactus": 4, "skull": 2, "oildrum": 3, "pot": 2, "haybale": 1, "woodfence": 2, "fuelpump": 2, "wreck1": 2, "wreck2": 2, "wreck3": 2},
		"specials": [["geyser", 1100.0, 600.0], ["tumbleweed", 1300.0, 540.0], ["geyser", 2000.0, 520.0],
			["shrine", 2300.0, 478.0], ["tumbleweed", 2500.0, 640.0], ["geyser", 2850.0, 640.0]],
		"theme": {"art": "stage9", "art_fill": "3a1c10", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["3a1a3a", "b8483a", "f8b060"], "sun": "ffe080", "far": ["a8503a", "7a3a2a"],
			"buildings": ["c0603a", "a04a30", "d88a50"], "road": "a86a40", "pavement": "b87a50"}},
	{"name": "SCORCHED DUNES", "biome": "desert", "boss": "warden", "hp": 2.3, "dmg": 1.7, "summon": "sniper",
		"waves": [["mortar", "sniper", "grunt", "hopper", "grunt"], ["heavy", "mortar", "sniper", "hopper", "hopper"],
			["heavy", "heavy", "mortar", "sniper", "sniper", "hopper", "grunt"]],
		"mix": {"rock": 2, "cactus": 3, "skull": 2, "oildrum": 3, "pot": 4, "fuelpump": 1, "wreck1": 1, "wreck2": 2, "wreck3": 1},
		"specials": [["tumbleweed", 900.0, 600.0], ["geyser", 1350.0, 560.0], ["tumbleweed", 1800.0, 520.0],
			["geyser", 2300.0, 640.0], ["shrine", 2600.0, 478.0], ["tumbleweed", 3000.0, 580.0], ["geyser", 3250.0, 520.0]],
		"theme": {"art": "stage10", "art_fill": "4a2a14", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["2a78c8", "78b8e8", "fff0c8"], "sun": "fffbe0", "far": ["e0b070", "c8955a"],
			"buildings": ["e8c080", "d0a060", "f0d098"], "road": "d8b070", "pavement": "e0bc78", "ruins": true, "day": true}},
	{"name": "JUNGLE RIVER", "biome": "jungle", "boss": "ape", "hp": 2.45, "dmg": 1.75, "summon": "hopper",
		"waves": [["hopper", "hopper", "sniper", "grunt", "heavy"], ["mortar", "hopper", "heavy", "sniper", "grunt", "hopper"],
			["heavy", "heavy", "mortar", "sniper", "hopper", "hopper", "grunt"]],
		"mix": {"log": 3, "palm": 3, "pot": 1, "urn1": 2, "urn2": 3, "urn3": 2, "lantern1": 2, "lantern2": 3, "lantern3": 2, "crate": 2, "explosive": 2},
		"specials": [["mushroom", 820.0, 600.0], ["palm", 1250.0, 520.0], ["mushroom", 1900.0, 640.0],
			["totem", 2350.0, 478.0], ["palm", 2700.0, 600.0], ["mushroom", 3100.0, 540.0]],
		"theme": {"art": "stage11", "art_fill": "1a2a14", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["1a4a5a", "4a9a8a", "d0f0c0"], "sun": "f8ffd0", "far": ["2a6a40", "1a5030"],
			"buildings": ["2f7a3a", "3f8a2a", "1f6a4a"], "road": "6a4a2a", "pavement": "4a7a2a", "day": true}},
	{"name": "LOST TEMPLE", "biome": "jungle", "boss": "idol", "hp": 2.6, "dmg": 1.8, "summon": "mortar",
		# the first Riftborn (riftborn.gd) slip out of the rift under the temple
		# (crawlers scurry out first, and in the last fight a rift tears open: smash it quick)
		"waves": [["heavy", "hopper", "sniper", "skitterwing", "crawler", "crawler"], ["heavy", "heavy", "hopper", "sniper", "skitterwing", "spitbloat"],
			["heavy", "heavy", "mortar", "mortar", "skitterwing", "skitterwing", "spitbloat", "rift"]],
		"mix": {"log": 2, "palm": 2, "pot": 1, "urn1": 2, "urn2": 2, "urn3": 3, "lantern1": 3, "lantern2": 2, "lantern3": 3, "explosive": 3, "statue": 1},
		"specials": [["mushroom", 760.0, 560.0], ["palm", 1500.0, 640.0], ["mushroom", 2050.0, 520.0],
			["totem", 2500.0, 478.0], ["mushroom", 2900.0, 640.0], ["palm", 3200.0, 540.0]],
		"theme": {"art": "stage12", "art_fill": "101a14", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["0a1a24", "2a4a4a", "e89a5a"], "sun": "ffd890", "far": ["1f4a30", "143824"],
			"buildings": ["6a7a5a", "5a6a50", "7a8a6a"], "road": "5a5a48", "pavement": "6a7058", "ruins": true}},

	# ---- The SECRET stage (index 12, Stages.SECRET): opened by collecting stars (STAR_REWARDS).
	# Every kind of robot, and a golden boss that knows every attack.
	{"name": "CHROME CITADEL", "boss": "scrapking", "hp": 2.7, "dmg": 1.85, "summon": "heavy", "secret": true,
		"waves": [["heavy", "sniper", "hopper", "mortar", "shooter", "grunt"],
			["heavy", "heavy", "hopper", "hopper", "sniper", "mortar", "grunt"],
			["heavy", "heavy", "mortar", "mortar", "sniper", "sniper", "hopper", "hopper", "shooter"]],
		"mix": {"crate": 2, "barrel": 2, "explosive": 4, "pallet": 1, "transformer": 1, "vending": 3, "car": 2, "sign": 2, "dumpster_neon": 2, "phonebooth": 1, "newsbox": 1},
		"theme": {"art": "stage13b", "art_fill": "1a1228", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["0a0418", "2a1050", "8a40c0"], "sun": "ffe8a0", "far": ["2a1a48", "1a1030"],
			"buildings": ["5a4a7a", "4a5a8a", "6a5a6a", "3a3a5a", "7a6a4a"], "road": "26222e", "pavement": "6a6278",
			"moon": true, "night": true}},

	# ---- THE RIFT WAR, Act 2 (world.gd). These are LONG stages ("long": twice the street,
	# 6 fight zones, a MINI-BOSS halfway ("mini", at MINI_X), then the boss at the end).
	# Robots and Riftborn fight side by side now.
	# FROSTBITE HARBOUR: a frozen sea port. Snow falls ("snow"), the last stage has the
	# rift glowing out on the ice ("rift") and the first kaiju, GLACIMAW (kaiju.gd).
	{"name": "FROSTBITE DOCKS", "biome": "frost", "long": true, "boss": "icebreaker", "mini": "frosthound",
		"hp": 2.7, "dmg": 1.85, "summon": "crawler",
		"waves": [["grunt", "crawler", "crawler", "shooter", "crawler"],
			["heavy", "skitterwing", "grunt", "crawler", "sniper"],
			["shellback", "grunt", "shooter", "crawler", "crawler", "skitterwing"],
			["broodegg", "heavy", "grunt", "shooter", "skitterwing"],
			["shellback", "hopper", "crawler", "crawler", "spitbloat", "grunt"],
			["riftbrute", "heavy", "sniper", "skitterwing", "crawler", "crawler"]],
		"mix": {"crate": 4, "barrel": 2, "explosive": 2, "iceblock": 3, "snowman": 2, "oildrum": 1, "frostfish1": 2, "frostfish2": 1, "frostfish3": 1, "icedrum": 1, "buoy1": 1, "buoy2": 1},
		"specials": [["hydrant", 1300.0, 640.0], ["container", 2350.0, 478.0], ["hydrant", 4300.0, 520.0],
			["hydrant", 6100.0, 620.0]],
		"theme": {"art": "stage13", "art_fill": "2a3440", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["8aa8c8", "c8dcec", "f4f8fc"], "sun": "ffffff", "far": ["9ab4cc", "7a94b0"],
			"buildings": ["6a7a8a", "5a6a80", "7a8a9a"], "road": "8a96a4", "pavement": "a8b4c0", "day": true, "snow": true}},
	{"name": "ICEBREAKER BAY", "biome": "frost", "long": true, "boss": "glacierape", "mini": "frostwarden",
		"hp": 2.85, "dmg": 1.9, "summon": "skitterwing",
		"waves": [["crawler", "crawler", "skitterwing", "hopper", "grunt"],
			["tendrilpod", "shellback", "shooter", "crawler", "grunt"],
			["riftbrute", "spitbloat", "sniper", "crawler", "crawler"],
			["rift", "heavy", "grunt", "shooter", "skitterwing"],
			["broodegg", "shellback", "mortar", "crawler", "spitbloat"],
			["riftbrute", "tendrilpod", "heavy", "skitterwing", "skitterwing", "crawler"]],
		"mix": {"crate": 3, "barrel": 2, "explosive": 3, "iceblock": 4, "snowman": 1, "oildrum": 2, "frostfish1": 2, "frostfish2": 1, "frostfish3": 1, "icedrum": 1, "buoy1": 1, "buoy2": 1},
		"specials": [["hydrant", 1500.0, 540.0], ["hydrant", 3900.0, 640.0], ["container", 5400.0, 478.0]],
		"theme": {"art": "stage14", "art_fill": "2a3a4a", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["2a3a5a", "6a7aa0", "e8c0b0"], "sun": "ffe0c0", "far": ["6a7a98", "4a5a78"],
			"buildings": ["5a6a7a", "4a5a70", "6a6a80"], "road": "7a8696", "pavement": "98a4b0", "snow": true}},
	{"name": "GLACIER RIFT", "biome": "frost", "long": true, "boss": "glacimaw", "mini": "icebreaker",
		"hp": 3.0, "dmg": 2.0, "summon": "crawler",
		"waves": [["crawler", "crawler", "crawler", "skitterwing", "shellback"],
			["rift", "tendrilpod", "grunt", "heavy", "spitbloat"],
			["riftbrute", "shellback", "skitterwing", "crawler", "crawler", "sniper"],
			["broodegg", "rift", "heavy", "spitbloat", "crawler"],
			["riftbrute", "riftbrute", "skitterwing", "crawler", "crawler", "mortar"],
			["rift", "tendrilpod", "shellback", "riftbrute", "spitbloat", "skitterwing"]],
		"mix": {"crate": 3, "barrel": 1, "explosive": 3, "iceblock": 5, "snowman": 1, "frostfish1": 2, "frostfish2": 1, "frostfish3": 1, "icedrum": 1, "buoy1": 1, "buoy2": 1},
		"specials": [["container", 1900.0, 478.0], ["hydrant", 4600.0, 600.0]],
		"theme": {"art": "stage15", "art_fill": "141c34", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["0a0a1a", "3a1a5a", "9a6ac0"], "sun": "e8d0ff", "far": ["5a5a7a", "3a3a56"],
			"buildings": ["4a5a6a", "3a4a60", "5a5a70"], "road": "6a7484", "pavement": "8892a0", "snow": true, "rift": true}},
	# EMBER ISLES: volcanic islands. Ash drifts down ("ash"), lava vents throw mechs up and
	# set robots on fire, and the rift glows in the crater ("rift") where SCORCHBACK waits.
	{"name": "ASHFALL SHORE", "biome": "ember", "long": true, "boss": "slagcrusher", "mini": "cinderhound",
		"hp": 3.1, "dmg": 2.05, "summon": "crawler",
		"waves": [["crawler", "crawler", "grunt", "shooter", "skitterwing"],
			["shellback", "heavy", "crawler", "crawler", "sniper"],
			["tendrilpod", "riftbrute", "grunt", "skitterwing", "crawler"],
			["broodegg", "hopper", "shooter", "spitbloat", "crawler"],
			["rift", "heavy", "shellback", "skitterwing", "crawler"],
			["riftbrute", "mortar", "heavy", "spitbloat", "crawler", "crawler"]],
		"mix": {"crate": 3, "barrel": 2, "explosive": 2, "basalt": 4, "tiki": 2, "oildrum": 2, "palm": 1, "obsidian1": 2, "obsidian2": 1, "obsidian3": 1, "brazier1": 2, "brazier2": 1, "brazier3": 1},
		"specials": [["lavavent", 1350.0, 600.0], ["hut", 2300.0, 478.0], ["lavavent", 4300.0, 540.0],
			["lavavent", 6150.0, 640.0]],
		"theme": {"art": "stage16", "art_fill": "1a1210", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["3a1a1a", "8a3a2a", "e8904a"], "sun": "ffc070", "far": ["5a3a36", "3a2626"],
			"buildings": ["3e3232", "4a3a38", "362a2a"], "road": "423838", "pavement": "544646", "ash": true}},
	{"name": "MAGMA FALLS", "biome": "ember", "long": true, "boss": "emberape", "mini": "magmawarden",
		"hp": 3.25, "dmg": 2.1, "summon": "skitterwing",
		"waves": [["skitterwing", "skitterwing", "crawler", "hopper", "grunt"],
			["tendrilpod", "shellback", "shooter", "crawler", "spitbloat"],
			["riftbrute", "sniper", "heavy", "crawler", "crawler"],
			["rift", "broodegg", "grunt", "skitterwing"],
			["shellback", "shellback", "mortar", "spitbloat", "crawler"],
			["riftbrute", "tendrilpod", "heavy", "skitterwing", "spitbloat", "crawler"]],
		"mix": {"crate": 3, "barrel": 1, "explosive": 3, "basalt": 5, "tiki": 1, "oildrum": 2, "obsidian1": 2, "obsidian2": 1, "obsidian3": 1, "brazier1": 2, "brazier2": 1, "brazier3": 1},
		"specials": [["lavavent", 1500.0, 540.0], ["lavavent", 3900.0, 640.0], ["hut", 5350.0, 478.0],
			["lavavent", 6000.0, 560.0]],
		"theme": {"art": "stage17", "art_fill": "1c0e0c", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["1a0a0a", "5a1a14", "c0502a"], "sun": "ff9a50", "far": ["4a2e2a", "2e1e1c"],
			"buildings": ["362a2a", "42302c", "2e2424"], "road": "3a3030", "pavement": "4a3c3c", "ash": true}},
	{"name": "THE CALDERA", "biome": "ember", "long": true, "boss": "scorchback", "mini": "slagcrusher",
		"hp": 3.4, "dmg": 2.2, "summon": "crawler",
		"waves": [["crawler", "crawler", "crawler", "skitterwing", "shellback", "spitbloat"],
			["rift", "tendrilpod", "riftbrute", "heavy"],
			["broodegg", "shellback", "skitterwing", "skitterwing", "sniper"],
			["rift", "riftbrute", "spitbloat", "crawler", "mortar"],
			["riftbrute", "riftbrute", "shellback", "crawler", "crawler"],
			["rift", "broodegg", "tendrilpod", "riftbrute", "spitbloat", "skitterwing"]],
		"mix": {"crate": 3, "barrel": 1, "explosive": 3, "basalt": 6, "oildrum": 1, "obsidian1": 2, "obsidian2": 1, "obsidian3": 1, "brazier1": 2, "brazier2": 1, "brazier3": 1},
		"specials": [["hut", 1900.0, 478.0], ["lavavent", 3000.0, 620.0], ["lavavent", 4600.0, 560.0],
			["lavavent", 6400.0, 640.0]],
		"theme": {"art": "stage18", "art_fill": "1a0c0a", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["0a0410", "3a0a2a", "a03a3a"], "sun": "ffb0a0", "far": ["3e2a36", "241a22"],
			"buildings": ["30262a", "3a2c2e", "2a2024"], "road": "362e30", "pavement": "463a3c", "ash": true, "rift": true}},
	# STORMREACH SKYPORT: an airship port in the clouds, in a thunderstorm ("rain", "storm":
	# lightning flashes). Lots of flyers. Wind vents throw mechs high; tesla coils zap robots.
	# STORMWING waits in the eye of the storm ("rift").
	{"name": "SKYPORT DOCKS", "biome": "sky", "long": true, "boss": "thundercrusher", "mini": "galehound",
		"hp": 3.5, "dmg": 2.25, "summon": "skitterwing",
		"waves": [["skitterwing", "skitterwing", "grunt", "shooter", "crawler"],
			["spitbloat", "heavy", "skitterwing", "sniper", "crawler"],
			["shellback", "skitterwing", "skitterwing", "hopper", "spitbloat"],
			["rift", "heavy", "shooter", "skitterwing", "crawler"],
			["riftbrute", "spitbloat", "spitbloat", "sniper", "skitterwing"],
			["broodegg", "riftbrute", "mortar", "skitterwing", "skitterwing", "spitbloat"]],
		"mix": {"crate": 3, "barrel": 2, "explosive": 3, "cargo": 4, "windsock": 2, "propane1": 1, "propane2": 1, "propane3": 1, "trolley1": 2, "trolley2": 1, "trolley3": 1},
		"specials": [["windvent", 1350.0, 600.0], ["tesla", 2000.0, 520.0], ["lifeboat", 2450.0, 478.0],
			["windvent", 4300.0, 540.0], ["tesla", 5700.0, 640.0], ["windvent", 6200.0, 620.0]],
		"theme": {"art": "stage19", "art_fill": "2a3040", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["2a3048", "4a5470", "8a94b0"], "sun": "e0e8ff", "far": ["5a6480", "3a425a"],
			"buildings": ["4a5466", "56607a", "3e4658"], "road": "5a6270", "pavement": "6e7686", "rain": true, "storm": true}},
	{"name": "THE STORMFRONT", "biome": "sky", "long": true, "boss": "stormape", "mini": "skywarden",
		"hp": 3.65, "dmg": 2.3, "summon": "spitbloat",
		"waves": [["skitterwing", "skitterwing", "skitterwing", "hopper", "grunt"],
			["tendrilpod", "spitbloat", "shooter", "skitterwing", "heavy"],
			["riftbrute", "sniper", "spitbloat", "crawler", "crawler"],
			["rift", "broodegg", "skitterwing", "shellback"],
			["shellback", "mortar", "spitbloat", "spitbloat", "skitterwing"],
			["riftbrute", "tendrilpod", "heavy", "skitterwing", "skitterwing", "spitbloat"]],
		"mix": {"crate": 2, "barrel": 2, "explosive": 3, "cargo": 5, "windsock": 1, "propane1": 1, "propane2": 1, "propane3": 1, "trolley1": 2, "trolley2": 1, "trolley3": 1},
		"specials": [["tesla", 1500.0, 600.0], ["windvent", 2300.0, 540.0], ["windvent", 3900.0, 640.0],
			["lifeboat", 5350.0, 478.0], ["tesla", 6000.0, 540.0]],
		"theme": {"art": "stage20", "art_fill": "1a2030", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["1a1e30", "343a54", "6a6e8a"], "sun": "d0d8ff", "far": ["4a5270", "2e344a"],
			"buildings": ["3e4658", "4a5268", "343a4c"], "road": "4e5664", "pavement": "626a7a", "rain": true, "storm": true}},
	{"name": "EYE OF THE STORM", "biome": "sky", "long": true, "boss": "stormwing", "mini": "thundercrusher",
		"hp": 3.8, "dmg": 2.4, "summon": "skitterwing",
		"waves": [["skitterwing", "skitterwing", "spitbloat", "crawler", "crawler", "shellback"],
			["rift", "tendrilpod", "riftbrute", "skitterwing"],
			["broodegg", "spitbloat", "spitbloat", "skitterwing", "sniper"],
			["rift", "riftbrute", "shellback", "skitterwing", "mortar"],
			["riftbrute", "riftbrute", "spitbloat", "skitterwing", "crawler"],
			["rift", "broodegg", "tendrilpod", "riftbrute", "spitbloat", "skitterwing"]],
		"mix": {"crate": 2, "barrel": 1, "explosive": 3, "cargo": 5, "propane1": 1, "propane2": 1, "propane3": 1, "trolley1": 2, "trolley2": 1, "trolley3": 1},
		"specials": [["lifeboat", 1900.0, 478.0], ["tesla", 2600.0, 560.0], ["windvent", 3000.0, 620.0],
			["tesla", 4700.0, 620.0], ["windvent", 6400.0, 560.0]],
		"theme": {"art": "stage21", "art_fill": "2a2a30", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["0a0a18", "2a1a40", "5a4a80"], "sun": "e8d0ff", "far": ["3e3a60", "26243e"],
			"buildings": ["363c50", "40465c", "2e3244"], "road": "464c5a", "pavement": "5a6070", "rain": true, "storm": true, "rift": true}},
	# ---- THE RIFT WAR, Act 3: Into the Hollow Deep.
	# THE ABYSSAL TRENCH: a deep-sea research station on the ocean floor, above the great
	# rift. Bubbles rise ("bubbles"), sea vents throw mechs up, anemones sting robots.
	# TIDEFANG waits where the great rift glows ("rift").
	{"name": "SUNKEN STATION", "biome": "deep", "long": true, "boss": "pressurecrusher", "mini": "trenchhound",
		"hp": 3.95, "dmg": 2.45, "summon": "crawler",
		"waves": [["crawler", "crawler", "spitbloat", "grunt", "shooter"],
			["shellback", "tendrilpod", "heavy", "crawler", "sniper"],
			["riftbrute", "spitbloat", "skitterwing", "crawler", "crawler"],
			["rift", "broodegg", "shooter", "spitbloat"],
			["shellback", "shellback", "hopper", "tendrilpod", "crawler"],
			["riftbrute", "riftbrute", "mortar", "spitbloat", "crawler", "crawler"]],
		"mix": {"crate": 2, "barrel": 2, "explosive": 3, "coral": 4, "anemone": 3, "clam": 2, "o2rack1": 1, "o2rack2": 1, "o2rack3": 1, "pipes1": 2, "pipes2": 1, "pipes3": 1},
		"specials": [["seavent", 1350.0, 600.0], ["minisub", 2350.0, 478.0], ["seavent", 4300.0, 540.0],
			["seavent", 6150.0, 640.0]],
		"theme": {"art": "stage22", "art_fill": "0c1c24", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["02101e", "0a2a44", "1a4a6a"], "sun": "a0e8ff", "far": ["143450", "0a1e30"],
			"buildings": ["2a4456", "30505e", "243a4a"], "road": "3e5260", "pavement": "536a78", "bubbles": true}},
	{"name": "KELP CANYON", "biome": "deep", "long": true, "boss": "reefape", "mini": "abysswarden",
		"hp": 4.1, "dmg": 2.5, "summon": "spitbloat",
		"waves": [["spitbloat", "spitbloat", "crawler", "hopper", "grunt"],
			["tendrilpod", "tendrilpod", "shellback", "shooter", "crawler"],
			["riftbrute", "sniper", "heavy", "spitbloat", "crawler"],
			["rift", "broodegg", "skitterwing", "shellback"],
			["riftbrute", "mortar", "spitbloat", "tendrilpod", "crawler"],
			["rift", "riftbrute", "heavy", "shellback", "spitbloat", "crawler"]],
		"mix": {"crate": 2, "barrel": 1, "explosive": 3, "coral": 5, "anemone": 4, "clam": 1, "o2rack1": 1, "o2rack2": 1, "o2rack3": 1, "pipes1": 2, "pipes2": 1, "pipes3": 1},
		"specials": [["seavent", 1500.0, 540.0], ["seavent", 3900.0, 640.0], ["minisub", 5350.0, 478.0],
			["seavent", 6000.0, 560.0]],
		"theme": {"art": "stage23", "art_fill": "0c2418", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["010c16", "06223a", "12405a"], "sun": "90e0ff", "far": ["10304a", "081a2a"],
			"buildings": ["243e50", "2a4858", "1e3444"], "road": "384c5a", "pavement": "4c6270", "bubbles": true}},
	{"name": "THE ABYSS", "biome": "deep", "long": true, "boss": "tidefang", "mini": "pressurecrusher",
		"hp": 4.25, "dmg": 2.6, "summon": "crawler",
		"waves": [["crawler", "crawler", "crawler", "spitbloat", "shellback", "tendrilpod"],
			["rift", "riftbrute", "spitbloat", "heavy"],
			["broodegg", "shellback", "shellback", "skitterwing", "sniper"],
			["rift", "rift", "riftbrute", "crawler"],
			["riftbrute", "riftbrute", "tendrilpod", "spitbloat", "crawler"],
			["rift", "broodegg", "tendrilpod", "riftbrute", "shellback", "spitbloat"]],
		"mix": {"crate": 2, "explosive": 3, "coral": 5, "anemone": 3, "clam": 1, "o2rack1": 1, "o2rack2": 1, "o2rack3": 1, "pipes1": 2, "pipes2": 1, "pipes3": 1},
		"specials": [["minisub", 1900.0, 478.0], ["seavent", 3000.0, 620.0], ["seavent", 4600.0, 560.0],
			["seavent", 6400.0, 640.0]],
		"theme": {"art": "stage24", "art_fill": "080c14", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["02040c", "120a2a", "2a1a4a"], "sun": "d0b0ff", "far": ["1a1e3e", "0c0e22"],
			"buildings": ["22344a", "283c52", "1c2c3e"], "road": "344456", "pavement": "485a6a", "bubbles": true, "rift": true}},
	# THE HOLLOW DEEP (the finale): through the great rift into the invaders' own world.
	# Glowing spores drift ("spores"), rift vents throw mechs up, glow-caps bounce them.
	# THE RIFT MOTHER waits at the heart of it all, under her great eye ("rift").
	{"name": "THE RIFT GATE", "biome": "hollow", "long": true, "boss": "hivecrusher", "mini": "voidhound",
		"hp": 4.4, "dmg": 2.65, "summon": "crawler",
		"waves": [["crawler", "crawler", "skitterwing", "riftbrute", "shooter"],
			["rift", "shellback", "spitbloat", "heavy", "crawler"],
			["broodegg", "riftbrute", "skitterwing", "skitterwing", "sniper"],
			["rift", "tendrilpod", "shellback", "spitbloat", "hopper"],
			["riftbrute", "riftbrute", "mortar", "crawler", "crawler", "skitterwing"],
			["rift", "rift", "broodegg", "shellback", "spitbloat"]],
		"mix": {"crate": 1, "explosive": 3, "crystal": 5, "pod": 2, "glowcap": 1, "sporepod1": 2, "sporepod2": 1, "sporepod3": 1, "bonepile1": 2, "bonepile2": 1, "bonepile3": 1},
		"specials": [["riftvent", 1350.0, 600.0], ["glowcap", 2250.0, 560.0], ["cocoon", 4150.0, 478.0],
			["riftvent", 6150.0, 640.0]],
		"theme": {"art": "stage25", "art_fill": "180c28", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["08020e", "1e0a2e", "3a1a52"], "sun": "e0b0ff", "far": ["3a2050", "221232"],
			"buildings": ["3a2448", "42284e", "30203c"], "road": "2e2238", "pavement": "40304e", "spores": true}},
	{"name": "CRYSTAL HIVE", "biome": "hollow", "long": true, "boss": "hollowape", "mini": "voidwarden",
		"hp": 4.55, "dmg": 2.7, "summon": "skitterwing",
		"waves": [["broodegg", "crawler", "crawler", "spitbloat", "heavy"],
			["riftbrute", "tendrilpod", "tendrilpod", "skitterwing", "shooter"],
			["rift", "shellback", "shellback", "spitbloat", "crawler"],
			["broodegg", "broodegg", "riftbrute", "sniper", "skitterwing"],
			["rift", "riftbrute", "mortar", "hopper", "spitbloat", "crawler"],
			["rift", "riftbrute", "riftbrute", "shellback", "tendrilpod", "skitterwing"]],
		"mix": {"crate": 1, "explosive": 3, "crystal": 6, "pod": 2, "glowcap": 1, "sporepod1": 2, "sporepod2": 1, "sporepod3": 1, "bonepile1": 2, "bonepile2": 1, "bonepile3": 1},
		"specials": [["glowcap", 1500.0, 540.0], ["riftvent", 3900.0, 640.0], ["riftvent", 5300.0, 560.0],
			["cocoon", 6050.0, 478.0]],
		"theme": {"art": "stage26", "art_fill": "0c1a1c", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["06020c", "1a0828", "34164a"], "sun": "c0ffd0", "far": ["341c48", "1e102c"],
			"buildings": ["362244", "3e264a", "2c1e38"], "road": "2a2034", "pavement": "3c2c48", "spores": true}},
	{"name": "HEART OF THE HOLLOW", "biome": "hollow", "long": true, "boss": "riftmother", "mini": "hollowape",
		"hp": 4.7, "dmg": 2.8, "summon": "crawler",
		"waves": [["rift", "crawler", "crawler", "skitterwing", "riftbrute", "spitbloat"],
			["broodegg", "shellback", "shellback", "tendrilpod", "heavy"],
			["rift", "rift", "riftbrute", "skitterwing", "sniper"],
			["broodegg", "riftbrute", "riftbrute", "spitbloat", "mortar"],
			["rift", "tendrilpod", "tendrilpod", "shellback", "crawler", "skitterwing"],
			["rift", "rift", "broodegg", "riftbrute", "riftbrute", "spitbloat"]],
		"mix": {"explosive": 3, "crystal": 6, "pod": 2, "glowcap": 1, "sporepod1": 2, "sporepod2": 1, "sporepod3": 1, "bonepile1": 2, "bonepile2": 1, "bonepile3": 1},
		"specials": [["cocoon", 1900.0, 478.0], ["riftvent", 3000.0, 620.0], ["glowcap", 4600.0, 560.0],
			["riftvent", 6400.0, 640.0]],
		"theme": {"art": "stage27", "art_fill": "140a1c", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["040008", "200828", "4a1a5a"], "sun": "ffe08a", "far": ["40205a", "261236"],
			"buildings": ["3e2650", "462a56", "342040"], "road": "30243c", "pavement": "443452", "spores": true, "rift": true}},

	# ---- DREADFERNO'S EVOLUTION QUEST (index QUEST_FIRST on, see below): five long TRIALS
	# played only as Dreadferno, through the rifts of every region, each ending with a kaiju
	# GUARDIAN; the last one is the RIFTBORN EVOLUTION CHAMBER. "quest": a trial (not on the
	# world map, no stars, no hard mode, 1 player). "tip": a hint on the quest screen.
	{"name": "ASHEN TRAIL", "quest": true, "biome": "ember", "long": true, "boss": "scorchback", "mini": "cinderhound",
		"hp": 2.6, "dmg": 1.8, "summon": "crawler",
		"tip": "SCORCHBACK's weak spot is the glowing core in its belly. It opens while it breathes fire: step out of its lane, then claw it!",
		"waves": [["crawler", "crawler", "crawler", "grunt", "shooter"],
			["shellback", "crawler", "crawler", "skitterwing", "heavy"],
			["tendrilpod", "riftbrute", "crawler", "spitbloat"],
			["broodegg", "shellback", "shooter", "skitterwing", "crawler"],
			["rift", "riftbrute", "heavy", "crawler", "crawler"],
			["riftbrute", "tendrilpod", "mortar", "spitbloat", "skitterwing", "crawler"]],
		"mix": {"crate": 3, "barrel": 2, "explosive": 2, "basalt": 4, "tiki": 2, "oildrum": 2, "obsidian1": 2, "obsidian2": 1, "obsidian3": 1, "brazier1": 2, "brazier2": 1, "brazier3": 1},
		"specials": [["lavavent", 1350.0, 600.0], ["lavavent", 4300.0, 540.0], ["lavavent", 6150.0, 640.0]],
		"theme": {"art": "quest1", "art_fill": "241c1a", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["2a0e0e", "7a2a1e", "e07a3a"], "sun": "ffb060", "far": ["5a3432", "3a2424"],
			"buildings": ["3e3030", "4a3836", "362828"], "road": "403434", "pavement": "524444", "ash": true}},
	{"name": "FROZEN GAUNTLET", "quest": true, "biome": "frost", "long": true, "boss": "glacimaw", "mini": "frostwarden",
		"hp": 2.9, "dmg": 2.0, "summon": "skitterwing",
		"tip": "A fire beast on the ice! GLACIMAW's tail sweeps every lane: JUMP over it. Burn its belly when it opens.",
		"waves": [["skitterwing", "skitterwing", "crawler", "crawler", "hopper"],
			["shellback", "shellback", "tendrilpod", "grunt"],
			["riftbrute", "spitbloat", "sniper", "crawler", "crawler"],
			["rift", "broodegg", "heavy", "skitterwing"],
			["riftbrute", "shellback", "spitbloat", "mortar", "crawler"],
			["rift", "riftbrute", "tendrilpod", "skitterwing", "skitterwing", "crawler"]],
		"mix": {"crate": 3, "barrel": 1, "explosive": 3, "iceblock": 5, "snowman": 1, "frostfish1": 2, "frostfish2": 1, "frostfish3": 1, "icedrum": 1, "buoy1": 1, "buoy2": 1},
		"specials": [["hydrant", 1500.0, 540.0], ["hydrant", 4600.0, 600.0]],
		"theme": {"art": "quest2", "art_fill": "202a40", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["10142a", "3a3a6a", "b08ac8"], "sun": "f0e0ff", "far": ["5a627e", "3a405a"],
			"buildings": ["4a5a6a", "3a4a60", "5a5a70"], "road": "6a7484", "pavement": "8892a0", "snow": true}},
	{"name": "STORM ASCENT", "quest": true, "biome": "sky", "long": true, "boss": "stormwing", "mini": "skywarden",
		"hp": 3.2, "dmg": 2.2, "summon": "skitterwing",
		"tip": "The sky is full of flyers: aim your FIRE BREATH up at them. When STORMWING flies up, keep moving: lightning is coming!",
		"waves": [["skitterwing", "skitterwing", "skitterwing", "spitbloat", "grunt"],
			["spitbloat", "spitbloat", "shellback", "sniper", "crawler"],
			["riftbrute", "skitterwing", "skitterwing", "tendrilpod"],
			["rift", "spitbloat", "heavy", "skitterwing", "hopper"],
			["broodegg", "riftbrute", "spitbloat", "skitterwing", "mortar"],
			["rift", "riftbrute", "shellback", "skitterwing", "skitterwing", "spitbloat"]],
		"mix": {"crate": 2, "barrel": 2, "explosive": 3, "cargo": 5, "windsock": 1, "propane1": 1, "propane2": 1, "propane3": 1, "trolley1": 2, "trolley2": 1, "trolley3": 1},
		"specials": [["windvent", 1350.0, 600.0], ["tesla", 2000.0, 520.0], ["windvent", 4300.0, 540.0],
			["tesla", 5700.0, 640.0]],
		"theme": {"art": "quest3", "art_fill": "1a1c30", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["14182a", "30365a", "6a6a9a"], "sun": "d8e0ff", "far": ["4a5270", "2e344a"],
			"buildings": ["3e4658", "4a5268", "343a4c"], "road": "4e5664", "pavement": "626a7a", "rain": true, "storm": true}},
	{"name": "DROWNED DEPTHS", "quest": true, "biome": "deep", "long": true, "boss": "tidefang", "mini": "reefape",
		"hp": 3.5, "dmg": 2.4, "summon": "crawler",
		"tip": "Shellbacks bounce fire off their front: get BEHIND them. Smash every rift first, before it lets more Riftborn through!",
		"waves": [["crawler", "crawler", "crawler", "spitbloat", "shellback"],
			["tendrilpod", "tendrilpod", "riftbrute", "crawler"],
			["rift", "shellback", "shellback", "spitbloat", "sniper"],
			["broodegg", "broodegg", "heavy", "skitterwing"],
			["rift", "riftbrute", "riftbrute", "spitbloat", "crawler"],
			["rift", "broodegg", "tendrilpod", "riftbrute", "shellback", "spitbloat"]],
		"mix": {"crate": 2, "explosive": 3, "coral": 5, "anemone": 3, "clam": 1, "o2rack1": 1, "o2rack2": 1, "o2rack3": 1, "pipes1": 2, "pipes2": 1, "pipes3": 1},
		"specials": [["seavent", 1350.0, 600.0], ["seavent", 4300.0, 540.0], ["seavent", 6150.0, 640.0]],
		"theme": {"art": "quest4", "art_fill": "081820", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["020810", "0a1e3a", "1e3a5a"], "sun": "a0d8ff", "far": ["12304a", "081a2a"],
			"buildings": ["22384a", "283e52", "1c2c3e"], "road": "364858", "pavement": "4a5e6e", "bubbles": true}},
	{"name": "THE EVOLUTION CHAMBER", "quest": true, "biome": "hollow", "long": true, "boss": "pyraxis", "mini": "hollowape",
		"hp": 3.8, "dmg": 2.6, "summon": "crawler",
		"tip": "The last trial! PYRAXIS guards the chamber. Get out from under the orange rings, and save your DREAD BEAM for when its belly glows.",
		"waves": [["rift", "crawler", "crawler", "skitterwing", "riftbrute"],
			["broodegg", "shellback", "tendrilpod", "spitbloat", "heavy"],
			["rift", "riftbrute", "riftbrute", "skitterwing", "sniper"],
			["broodegg", "rift", "shellback", "spitbloat", "mortar"],
			["rift", "riftbrute", "tendrilpod", "tendrilpod", "crawler", "skitterwing"],
			["rift", "rift", "broodegg", "riftbrute", "riftbrute", "spitbloat"]],
		"mix": {"explosive": 3, "crystal": 6, "pod": 2, "glowcap": 1, "sporepod1": 2, "sporepod2": 1, "sporepod3": 1, "bonepile1": 2, "bonepile2": 1, "bonepile3": 1},
		"specials": [["riftvent", 1350.0, 600.0], ["glowcap", 2250.0, 560.0], ["riftvent", 4600.0, 560.0],
			["riftvent", 6400.0, 640.0]],
		"theme": {"art": "quest5", "art_fill": "1a0c0a", "art_road_dy": 44.0, "art_props": ["props_a", "props_b", "props_c", "props_d", "props_e", "props_f"], "sky": ["0a0204", "3a0a14", "8a2a1a"], "sun": "ffc070", "far": ["40202a", "26121a"],
			"buildings": ["3e2236", "46283e", "34202e"], "road": "30242c", "pavement": "443440", "spores": true, "rift": true}},
]

## The long stages (Act 2 on): twice the street, 6 fight zones and a mini-boss halfway.
const LONG_WIDTH := 8000.0
const LONG_WAVE_X := [900.0, 1800.0, 2700.0, 4700.0, 5600.0, 6500.0]
const MINI_X := 3600.0          # the mini-boss's fight, between the 3rd and 4th zones
const MINI_HP := 0.55           # a mini-boss has this share of its full boss health


static func is_long(index: int) -> bool:
	return STAGES[index].get("long", false)


## How long the street is.
static func width(index: int) -> float:
	return LONG_WIDTH if is_long(index) else 4000.0


## Walk past this and the boss arrives.
static func boss_x(index: int) -> float:
	return width(index) - (4000.0 - BOSS_X)


## The fight zones in order: {"x", "enemies"}, and for a long stage the mini-boss
## fight {"x", "enemies": [], "mini": boss id} halfway.
static func wave_plan(index: int, wave_list: Array) -> Array:
	var xs: Array = LONG_WAVE_X if is_long(index) else WAVE_X
	var out: Array = []
	for i in mini(xs.size(), wave_list.size()):
		out.append({"x": xs[i], "enemies": wave_list[i]})
	if STAGES[index].has("mini") and out.size() > 3:
		out.insert(3, {"x": MINI_X, "enemies": [], "mini": STAGES[index].mini})
	return out


## The number shown on the map and the clear screen (the secret stage has no number,
## so the stages after it are 13, 14...).
static func number(index: int) -> int:
	return index + 1 if index < SECRET else index


## "STAGE 14", "SECRET STAGE", or "TRIAL 2 OF 5".
static func label(index: int) -> String:
	if is_quest(index):
		return "TRIAL %d OF %d" % [trial_of(index) + 1, QUEST_TRIALS]
	return "SECRET STAGE" if index == SECRET else "STAGE %d" % number(index)


## The stage that comes next on the route (the secret stage is skipped), or -1.
## The Evolution Quest's trials are not on the route.
static func next_stage(index: int) -> int:
	if index == SECRET or is_quest(index):
		return -1
	var n := index + 1
	if n == SECRET:
		n += 1
	return n if n < QUEST_FIRST else -1


# ---------------------------------------------------------------- the Evolution Quest
## DREADFERNO'S EVOLUTION QUEST (the designer's idea, 2026-12-11): five long TRIALS, played
## only as Dreadferno (or its evolved form), through the rifts of every region to the
## RIFTBORN EVOLUTION CHAMBER, where Dreadferno evolves into DREADBLAZE. They are
## STAGES[QUEST_FIRST] on, played in order from the EVOLUTION QUEST screen
## (menu.show_evolution), not from the world map. Hard through skill, not luck: nothing
## random to collect. Progress is saved for every trial (Profile.data.evo_trials) and at
## the CHECKPOINTS inside a trial (Profile.data.evo_checkpoint), so a knock-out, or
## stopping for the day, never sends the player all the way back.
const QUEST_FIRST := 28
const QUEST_TRIALS := 5
## The checkpoints inside a trial: once this many zones of the stage's wave plan are done
## (the mini-boss counts as a zone), the run is saved there. 7 = every zone: the guardian is next.
const QUEST_CHECKPOINTS := [2, 4, 7]
const QUEST_BOSS_HP := 1.2       # the guardians are a little tougher than in their own region
## Rewards for clearing each trial the first time (a replay gives a quarter).
const QUEST_REWARD := [{"gold": 800, "iron": 60, "titanium": 6}, {"gold": 1000, "iron": 80, "titanium": 8},
	{"gold": 1200, "iron": 100, "titanium": 10}, {"gold": 1500, "iron": 120, "titanium": 12},
	{"gold": 2500, "iron": 200, "titanium": 25}]


static func is_quest(index: int) -> bool:
	return index >= 0 and index < STAGES.size() and STAGES[index].get("quest", false)


## Which trial a stage is (0 = the first), or -1.
static func trial_of(index: int) -> int:
	return index - QUEST_FIRST if is_quest(index) else -1

## Stage 1's hand-placed scenery: [kind, x, lane y]. Kinds are in prop.gd.
## Lane y runs from 470 (back, by the pavement) to 680 (front, nearest the camera).
const STAGE1_PROPS := [
	["crate", 560.0, 540.0], ["barrel", 700.0, 630.0], ["sign", 820.0, 482.0],
	["crate", 1060.0, 610.0], ["explosive", 1160.0, 520.0], ["vending", 1320.0, 478.0],
	["hydrant", 1240.0, 640.0], ["hydrant", 2780.0, 520.0],
	["dumpster", 940.0, 640.0], ["phonebooth", 1500.0, 484.0], ["newsbox", 1760.0, 484.0], ["dumpster_neon", 2440.0, 650.0],
	["barrel", 1460.0, 655.0], ["crate", 1620.0, 560.0], ["explosive", 1900.0, 500.0],
	["car", 2080.0, 610.0], ["sign", 2230.0, 482.0], ["crate", 2360.0, 650.0],
	["wall", 2520.0, 476.0], ["barrel", 2640.0, 570.0], ["vending", 2900.0, 478.0],
	["explosive", 3020.0, 625.0], ["crate", 3160.0, 520.0], ["barrel", 3260.0, 600.0],
	["crate", 3560.0, 655.0], ["explosive", 3850.0, 500.0],
]
## Props that stand against the back of the street (their lane y is fixed).
const BACK_ROW := {"sign": 482.0, "vending": 478.0, "mailbox": 484.0, "fence": 476.0,
	"woodfence": 476.0, "scarecrow": 484.0, "statue": 478.0, "phonebooth": 484.0, "newsbox": 484.0}


## The 12 main stages (the secret stage after them is not counted: it is opened by stars).
static func count() -> int:
	return SECRET


## Every stage, the secret one included.
static func total() -> int:
	return STAGES.size()


## "city", "suburbs", "country", "desert" or "jungle".
static func biome(index: int) -> String:
	return STAGES[index].get("biome", "city")


static func props_for(index: int) -> Array:
	if index == 0:
		return STAGE1_PROPS
	var st: Dictionary = STAGES[index]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + index * 77
	var bag: Array = []
	for k in st.mix:
		for n in st.mix[k]:
			bag.append(k)
	var specials: Array = st.get("specials", [])
	var out: Array = []
	var x := 480.0
	while x < width(index) - 100.0:
		var k: String = bag[rng.randi() % bag.size()]
		var y := rng.randf_range(500.0, 665.0)
		if k in BACK_ROW:
			y = BACK_ROW[k]
		if not _near_special(specials, x, y):
			out.append([k, x, y])
		x += rng.randf_range(120.0, 210.0)
	if st.has("specials"):
		out.append_array(specials)
		return out
	# every city stage has two hydrants and a secret wall (with a titanium stash)
	out.append(["hydrant", 1300.0 + index * 40.0, 640.0])
	out.append(["hydrant", 2650.0, 520.0])
	out.append(["wall", 2200.0 + index * 90.0, 476.0])
	return out


## Keep the random scenery from landing on top of a special (a trampoline, a geyser...).
static func _near_special(specials: Array, x: float, y: float) -> bool:
	for sp in specials:
		if absf(sp[1] - x) < 140.0 and absf(sp[2] - y) < 80.0:
			return true
	return false


# ---------------------------------------------------------------- hard mode (New Game+)
## Beat all 12 stages and HARD MODE opens on the stage select: the same stages again
## with tougher, faster robots, remixed fight zones and better loot. It has its own
## progress (Profile.data.hard_unlocked / hard_cleared), so the normal stages stay as they were.
##
## Robot health = stage hp * HARD_HP_MULT + HARD_HP_ADD (stage 1 is 2.3x, stage 12 is 4.7x),
## and the same shape for damage. Robots move faster and wind up quicker.
const HARD_HP_MULT := 1.5
const HARD_HP_ADD := 0.8
const HARD_DMG_MULT := 1.25
const HARD_DMG_ADD := 0.25
const HARD_SPEED := 1.15        # robots walk 15% faster
const HARD_WINDUP := 0.8        # and give 20% less warning before a hit
const HARD_BOSS_HP := 1.75      # bosses (their health doesn't scale with the stage)
const HARD_BOSS_ANGRY := 0.75   # bosses get angry at 3/4 health instead of 1/2
## Extra robots in each fight zone, picked from the stage's own robots and from the
## tougher kinds below (the later a stage, the more of the tough ones it can get).
const HARD_EXTRA := [1, 1, 2]
const HARD_POOL := ["shooter", "heavy", "hopper", "sniper", "mortar"]
## Better loot: more gold and iron from everything, titanium twice as likely,
## a bigger clear bonus, and each hard clear gives lucky loot boxes (better odds).
const HARD_LOOT := 1.5          # gold and iron amounts
const HARD_TITANIUM := 2.0      # titanium drop chances
const HARD_XP := 1.5
const HARD_CLEAR_BOXES := 2     # lucky loot boxes for each hard clear
const HARD_FINAL_TITANIUM := 15 # extra titanium for beating the last stage on hard


static func hard_hp(index: int) -> float:
	return STAGES[index].hp * HARD_HP_MULT + HARD_HP_ADD


static func hard_dmg(index: int) -> float:
	return STAGES[index].dmg * HARD_DMG_MULT + HARD_DMG_ADD


## The stage's fight zones, remixed for hard mode: extra robots and a new order.
## Seeded, so a hard stage is the same each time you play it.
static func hard_waves(index: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5000 + index * 131
	# stages 1-3 only borrow the city's robots; later ones can get all of them
	var pool: Array = HARD_POOL.slice(0, 2 + mini(index / 2, HARD_POOL.size() - 2))
	var out: Array = []
	for w in STAGES[index].waves.size():
		var wave: Array = STAGES[index].waves[w].duplicate()
		for i in HARD_EXTRA[w % HARD_EXTRA.size()]:
			wave.append(pool[rng.randi() % pool.size()])
		# shuffle (seeded): robots turn up in a different order than on normal
		for i in range(wave.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var tmp = wave[i]
			wave[i] = wave[j]
			wave[j] = tmp
		out.append(wave)
	return out


# ---------------------------------------------------------------- stars and challenges
## Each stage gives up to 3 stars (kept separately for normal and hard mode, and a star
## once earned is kept for ever, so they can be collected over several runs):
##   star 1: clear the stage
##   star 2: clear it with no knock-outs (in 2-player: neither mech went down)
##   star 3: the stage's own CHALLENGE below
## Challenge kinds: ["props", n] break n things; ["time", s] beat the stage in under
## s seconds (a quarter longer in 2-player: there are more robots); ["secret"] find the
## secret stash; ["health", p] finish with at least p% health (the healthier mech in 2-player).
const SECRET := 12              # index of the secret stage
const CHALLENGES := [
	["props", 12], ["time", 330], ["props", 15], ["secret"], ["health", 50], ["time", 360],
	["secret"], ["props", 15], ["health", 50], ["secret"], ["time", 380], ["props", 15],
	["time", 420],   # the secret stage
	["secret"], ["props", 20], ["health", 40],   # Frostbite Harbour
	["props", 20], ["secret"], ["health", 40],   # Ember Isles
	["secret"], ["health", 40], ["props", 20],   # Stormreach Skyport
	["props", 20], ["secret"], ["health", 40],   # the Abyssal Trench
	["health", 40], ["props", 20], ["secret"],   # the Hollow Deep
	["props", 20], ["props", 20], ["props", 20], ["props", 20], ["props", 20],   # the Evolution Quest (not used: no stars)
]
const STAR_NAMES := ["CLEAR THE STAGE", "NO KNOCK-OUTS"]

## Rewards for the total number of stars (normal + hard + secret stage, up to 78).
## Each is given once. "mech" gives that mech (or MECH_OWNED_GOLD if it is already owned);
## "secret" opens the secret stage; "lucky_boxes" are loot boxes with better odds.
const STAR_REWARDS := [
	[5, {"gold": 300}],
	[10, {"lucky_boxes": 2}],
	[15, {"titanium": 8}],
	[20, {"mech": "specter"}],
	[25, {"secret": true}],
	[30, {"lucky_boxes": 3}],
	[40, {"mech": "phoenix"}],
	[50, {"titanium": 20}],
	[60, {"lucky_boxes": 5}],
	[78, {"gold": 5000, "titanium": 30}],
]
const MECH_OWNED_GOLD := 3000
const COOP_TIME := 1.25


## What the stage's 3rd star asks for, in words.
static func challenge_text(index: int, coop: bool = false) -> String:
	var c: Array = CHALLENGES[index]
	match c[0]:
		"props":
			return "BREAK %d THINGS" % c[1]
		"time":
			var s := challenge_time(index, coop)
			return "BEAT IT IN %d:%02d" % [s / 60, s % 60]
		"secret":
			return "FIND THE SECRET STASH"
		"health":
			return "FINISH WITH %d%% HEALTH" % c[1]
	return ""


static func challenge_time(index: int, coop: bool) -> int:
	return int(CHALLENGES[index][1] * (COOP_TIME if coop else 1.0))


## The words for a star reward.
static func reward_text(r: Dictionary, mechs: Dictionary) -> String:
	var parts: Array = []
	for k in r:
		match k:
			"mech":
				parts.append("the %s mech" % mechs[r.mech].name)
			"secret":
				parts.append("the SECRET STAGE")
			"lucky_boxes":
				parts.append("%d lucky loot boxes" % r[k])
			_:
				parts.append("%d %s" % [r[k], k])
	return " + ".join(parts)
