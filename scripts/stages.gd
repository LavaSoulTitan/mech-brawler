extends RefCounted
## The stages. Each one is a street with 3 fight zones and a boss at the end.
## Stage 1 has hand-placed scenery; the others are laid out by a seeded random
## mix (the same every time you play), using the `mix` of prop kinds.
##
## waves: the enemies in each fight zone (grunt, shooter, heavy; see enemy.gd).
## hp / dmg: how much tougher the robots are than on stage 1.
## boss: which boss waits at the end (see BOSSES in boss.gd).
## theme: colours for the sky, buildings and road (see stage_layer.gd).

const WAVE_X := [900.0, 1800.0, 2700.0]
const BOSS_X := 3380.0       # walk past this and the boss arrives

const STAGES := [
	{"name": "NEON STREET", "boss": "wrecker", "hp": 1.0, "dmg": 1.0,
		"waves": [["grunt", "grunt"], ["grunt", "shooter", "grunt"], ["heavy", "grunt", "shooter", "grunt"]],
		"theme": {"sky": ["141838", "6b2f63", "f08a5d"], "sun": "ffcf6a", "far": ["3a2f5c", "262449"],
			"buildings": ["6d4c5c", "4f6a7a", "7a6a4f", "5c4f7a", "4f7a62"], "road": "34343f", "pavement": "8d8a96"}},
	{"name": "DOCKLANDS", "boss": "volt", "hp": 1.15, "dmg": 1.1,
		"waves": [["grunt", "shooter", "grunt"], ["heavy", "grunt", "grunt", "shooter"], ["shooter", "shooter", "grunt", "heavy", "grunt"]],
		"mix": {"crate": 5, "barrel": 4, "explosive": 2, "car": 1, "sign": 1, "vending": 1},
		"theme": {"sky": ["060a1e", "15284f", "3f6d9a"], "sun": "e8f0ff", "far": ["1f2f4f", "142038"],
			"buildings": ["3e4f63", "4f5c6e", "2f4a5a", "5a4f4a", "3a5a5a"], "road": "2b2f3a", "pavement": "6e7682", "moon": true}},
	{"name": "SCRAP FACTORY", "boss": "crusher", "hp": 1.3, "dmg": 1.2,
		"waves": [["grunt", "grunt", "heavy"], ["shooter", "heavy", "grunt", "shooter"], ["heavy", "heavy", "grunt", "shooter", "grunt"]],
		"mix": {"crate": 3, "barrel": 4, "explosive": 4, "car": 1, "sign": 1, "vending": 1},
		"theme": {"sky": ["2a1a10", "7a3a1a", "f0a040"], "sun": "fff0a0", "far": ["4a3020", "33231a"],
			"buildings": ["6a5040", "5a5a5a", "7a5a3a", "4a4a52", "6a4a3a"], "road": "38332e", "pavement": "8a8070"}},
	{"name": "RAINY DOWNTOWN", "boss": "wrecker2", "hp": 1.45, "dmg": 1.3,
		"waves": [["grunt", "shooter", "shooter", "grunt"], ["heavy", "grunt", "shooter", "heavy"], ["grunt", "grunt", "shooter", "shooter", "heavy", "heavy"]],
		"mix": {"crate": 3, "barrel": 3, "explosive": 2, "car": 2, "sign": 2, "vending": 2},
		"theme": {"sky": ["0a1418", "1c3a40", "3f7070"], "sun": "c8fff0", "far": ["1a3036", "10222a"],
			"buildings": ["2f4a4f", "3a3f55", "4a3a4f", "2f4f3f", "4f4f5a"], "road": "23282d", "pavement": "5e6a70", "moon": true}},
	{"name": "DESERT HIGHWAY", "boss": "volt2", "hp": 1.6, "dmg": 1.4,
		"waves": [["heavy", "shooter", "grunt", "grunt"], ["shooter", "shooter", "heavy", "grunt", "grunt"], ["heavy", "heavy", "shooter", "shooter", "grunt", "grunt"]],
		"mix": {"crate": 4, "barrel": 3, "explosive": 3, "car": 2, "sign": 2, "vending": 1},
		"theme": {"sky": ["3a7ac8", "7ab0e0", "f8d890"], "sun": "fff8d0", "far": ["c89a6a", "a87a4f"],
			"buildings": ["c8a070", "b08a5a", "d0b080", "a07050", "b89a7a"], "road": "4a4440", "pavement": "b8a890"}},
	{"name": "ROBOT HQ", "boss": "overlord", "hp": 1.8, "dmg": 1.5,
		"waves": [["heavy", "shooter", "shooter", "grunt", "grunt"], ["heavy", "heavy", "shooter", "grunt", "grunt", "shooter"], ["heavy", "heavy", "shooter", "shooter", "grunt", "grunt", "grunt"]],
		"mix": {"crate": 3, "barrel": 3, "explosive": 4, "car": 1, "sign": 1, "vending": 2},
		"theme": {"sky": ["1a0508", "4a0a14", "b02a2a"], "sun": "ff8a6a", "far": ["3a1018", "260a10"],
			"buildings": ["4a2a30", "3a3040", "5a2a2a", "2f2f3a", "4a3a3a"], "road": "2a2428", "pavement": "6a5a60"}},
]

## Stage 1's hand-placed scenery: [kind, x, lane y]. Kinds are in prop.gd.
## Lane y runs from 470 (back, by the pavement) to 680 (front, nearest the camera).
const STAGE1_PROPS := [
	["crate", 560.0, 540.0], ["barrel", 700.0, 630.0], ["sign", 820.0, 482.0],
	["crate", 1060.0, 610.0], ["explosive", 1160.0, 520.0], ["vending", 1320.0, 478.0],
	["hydrant", 1240.0, 640.0], ["hydrant", 2780.0, 520.0],
	["barrel", 1460.0, 655.0], ["crate", 1620.0, 560.0], ["explosive", 1900.0, 500.0],
	["car", 2080.0, 610.0], ["sign", 2230.0, 482.0], ["crate", 2360.0, 650.0],
	["wall", 2520.0, 476.0], ["barrel", 2640.0, 570.0], ["vending", 2900.0, 478.0],
	["explosive", 3020.0, 625.0], ["crate", 3160.0, 520.0], ["barrel", 3260.0, 600.0],
	["crate", 3560.0, 655.0], ["explosive", 3850.0, 500.0],
]
## Pickup weapons lying in the street on stage 1: [kind, x, lane y].
const STAGE1_WEAPONS := [["pipe", 640.0, 590.0], ["spread", 1720.0, 640.0], ["rocket", 2980.0, 560.0]]


static func count() -> int:
	return STAGES.size()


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
	var out: Array = []
	var x := 480.0
	while x < 3900.0:
		var k: String = bag[rng.randi() % bag.size()]
		var y := rng.randf_range(500.0, 665.0)
		if k in ["sign", "vending"]:
			y = 482.0 if k == "sign" else 478.0
		out.append([k, x, y])
		x += rng.randf_range(120.0, 210.0)
	# every stage has two hydrants and a secret wall (with a titanium stash)
	out.append(["hydrant", 1300.0 + index * 40.0, 640.0])
	out.append(["hydrant", 2650.0, 520.0])
	out.append(["wall", 2200.0 + index * 90.0, 476.0])
	return out


static func weapons_for(index: int) -> Array:
	if index == 0:
		return STAGE1_WEAPONS
	var kinds := ["pipe", "spread", "rocket"]
	return [[kinds[index % 3], 640.0, 590.0], [kinds[(index + 1) % 3], 1720.0, 640.0], [kinds[(index + 2) % 3], 2980.0, 560.0]]
