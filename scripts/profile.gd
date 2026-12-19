extends Node
## The player's saved progress (an autoload called "Profile", so every script can
## reach it). There are 3 save slots: user://save_1.json, save_2.json, save_3.json.
## On Windows they are in %APPDATA%\Godot\app_userdata\Mech Brawler\ and on the
## tablet inside the app. user://last_slot.txt remembers the slot played last.
##
## A slot is only ever filled by NEW GAME on an empty slot, and only emptied by
## DELETE (with a confirm) on the title screen, so progress can't be wiped by accident.

const Mechs = preload("res://scripts/mechs.gd")
const Weapons = preload("res://scripts/weapons.gd")
const Stages = preload("res://scripts/stages.gd")
const SLOTS := 3
const RIFT_STAGE := 11   # the Lost Temple (world.gd TEMPLE_STAGE): clearing it finds the rift
var old_save := "user://save.json"            # the single save from before slots existed
var last_slot_file := "user://last_slot.txt"
var save_prefix := "user://save_"             # tests point this at different files

## Daily reward for each day of a streak (it loops after day 7).
const DAILY := [
	{"gold": 50}, {"iron": 10}, {"titanium": 2}, {"gold": 100},
	{"loot_boxes": 1}, {"iron": 20}, {"titanium": 5, "loot_boxes": 1},
]

signal saved   # the HUD shows a little "GAME SAVED" when this fires

var data := {}
var slot := 0                   # the save slot being played (1-3), 0 = none chosen yet
var current_stage := 0          # which stage the game scene plays (not saved)
var in_session := false         # true once a slot was picked on the title screen (not saved)
var testing := false            # tests set this so they never touch any save file
var autoplay := false           # speed test: the stage plays itself (see menu.gd --perf-test)
var survival := false          # the game scene runs the SURVIVAL ARENA instead of a stage (not saved)
var pvp := false               # the game scene runs the PVP ARENA (main._start_pvp; not saved)
## The halfway checkpoint of a long stage (main.gd): set when its mini-boss is beaten, so a
## knock-out in the second half can TRY FROM CHECKPOINT. {} = none. use_checkpoint asks the
## next stage start to resume from it. Neither is saved (a fresh start plays from the beginning).
var checkpoint := {}
var use_checkpoint := false
var map_stage := -1             # the stage last started from the world map this session (not saved)
var menu_screen := ""           # the menu screen to open on returning from a stage ("evolution"), not saved


func _ready() -> void:
	migrate_old_save()
	data = defaults()
	# Playing a stage straight from the editor (F6) uses the slot played last.
	if not testing and FileAccess.file_exists(last_slot_file):
		var s := int(FileAccess.get_file_as_string(last_slot_file).strip_edges())
		if s >= 1 and s <= SLOTS and slot_exists(s):
			slot = s
			load_game()


func defaults() -> Dictionary:
	return {
		"gold": 0, "iron": 0, "titanium": 0,
		"xp": 0, "level": 1,
		"owned": ["rustback"], "selected": "rustback",
		"weapons": ["blaster"], "primary": "blaster", "secondary": "",
		"melee_owned": [], "melee": "",   # collectable melee weapons (weapons.gd MELEE); "" = fists
		"loot_boxes": 0,
		"stages_unlocked": 1, "stages_cleared": [],
		"used_codes": [],
		"daily_last": -1, "daily_streak": 0,
		# co-op: 1 or 2 players, and player 2's mech and guns ("" = same as player 1's)
		"players": 1, "p2_selected": "", "p2_primary": "", "p2_secondary": "",
		"p2_melee": "",   # player 2's melee weapon ("" = fists)
		# hard mode (New Game+, opens once every stage is cleared): its own stage progress,
		# whether the stage select is showing hard mode, and loot boxes with better odds
		"hard": false, "hard_unlocked": 1, "hard_cleared": [],
		"lucky_boxes": 0,
		# stars (see the end of stages.gd): one number per stage, bits 1, 2, 4 = stars 1, 2, 3;
		# star_rewards = the star totals whose reward was given; secret_open = the secret stage
		"stars": [], "hard_stars": [], "star_rewards": [], "secret_open": false,
		# survival arena high scores, best first: {"score", "wave", "mech"} (1 player / 2 players)
		"survival_1p": [], "survival_2p": [],
		# story scenes already shown in this save (world.gd STORY: "intro", "rift_opens")
		"story_seen": [],
		# the Mythical meter (Weapons.PITY_BOXES): loot boxes opened since the last new Mythical gun
		"mythic_pity": 0,
		# true once the one-time gift (pick a Mythical gun) was given or isn't needed; saves from
		# before the gift have no such key, so they get it on their next visit to the home screen
		"mythic_gift": false,
		# nuke cores: ammo for the super weapons (Weapons.uses_cores, the Nuclear Cannon)
		"cores": 0,
		# DREADFERNO'S EVOLUTION QUEST (stages.gd QUEST_*): trials cleared (0-5, in order), and the
		# checkpoint inside the trial being played ({} = none): {"stage", "wave", "x", "time", "props", "secret"}
		"evo_trials": 0, "evo_checkpoint": {},
	}


func slot_path(n: int) -> String:
	return save_prefix + str(n) + ".json"


## The save from before there were slots becomes slot 1.
func migrate_old_save() -> void:
	if testing or not FileAccess.file_exists(old_save) or FileAccess.file_exists(slot_path(1)):
		return
	DirAccess.rename_absolute(ProjectSettings.globalize_path(old_save), ProjectSettings.globalize_path(slot_path(1)))


func slot_exists(n: int) -> bool:
	return not testing and FileAccess.file_exists(slot_path(n))


## Read a slot's file into a dictionary (defaults filled in), without playing it.
func read_slot(n: int) -> Dictionary:
	var d := defaults()
	if not slot_exists(n):
		return d
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(slot_path(n)))
	if parsed is Dictionary:
		for k in parsed:
			if d.has(k):
				d[k] = parsed[k]
	# JSON stores numbers as floats; keep counters whole
	for k in ["gold", "iron", "titanium", "xp", "level", "loot_boxes", "stages_unlocked", "daily_last", "daily_streak", "players",
			"hard_unlocked", "lucky_boxes", "mythic_pity", "cores", "evo_trials"]:
		d[k] = int(d[k])
	for k in ["stages_cleared", "hard_cleared", "stars", "hard_stars", "star_rewards"]:
		var cleared: Array = []
		for s in d[k]:
			cleared.append(int(s))
		d[k] = cleared
	d.hard = bool(d.hard)
	d.secret_open = bool(d.secret_open)
	d.mythic_gift = bool(d.mythic_gift)
	if not (d.evo_checkpoint is Dictionary) or not d.evo_checkpoint.has("stage"):
		d.evo_checkpoint = {}
	else:
		for k in ["stage", "wave", "props"]:
			d.evo_checkpoint[k] = int(d.evo_checkpoint.get(k, 0))
		d.evo_checkpoint.hard = false
	d.lucky_boxes = mini(d.lucky_boxes, d.loot_boxes)
	# a save from before the Rift War: clearing stage 12 now also opens the next region
	for c in d.stages_cleared:
		d.stages_unlocked = unlock_after(c, d.stages_unlocked)
	for c in d.hard_cleared:
		d.hard_unlocked = unlock_after(c, d.hard_unlocked)
	return d


## Start playing a slot that has a save in it.
func load_slot(n: int) -> void:
	slot = n
	load_game()
	_remember_slot()


func load_game() -> void:
	data = read_slot(slot) if slot > 0 else defaults()


## Start a new game in an EMPTY slot. Refuses (returns false) if the slot is in use.
func new_game_in(n: int) -> bool:
	if slot_exists(n):
		return false
	slot = n
	data = defaults()
	data.mythic_gift = true   # the gift is for saves made before the Mythical meter existed
	save_game()
	_remember_slot()
	return true


## Empty a slot for good (the title screen asks first).
func delete_slot(n: int) -> void:
	if testing:
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(n)))
	if slot == n:
		slot = 0
		data = defaults()


func _remember_slot() -> void:
	if testing:
		return
	var f := FileAccess.open(last_slot_file, FileAccess.WRITE)
	if f != null:
		f.store_string(str(slot))


## Is a slot being played? (Saving only happens then.)
func has_save() -> bool:
	return slot > 0 and slot_exists(slot)


## Write the save. It goes to a temporary file first and is then swapped in, so
## a crash or a flat battery in the middle of saving can never break the save.
## PVP ARENA options (menu.show_pvp_options, user 2026-12-16 and 19): best of N rounds (wins needed = N/2 rounded up),
## round length in seconds and the two players' names. Saved in data.pvp_opts.
const PVP_DEFAULTS := {"wins": 2, "time": 90, "p1": "PLAYER 1", "p2": "PLAYER 2", "arena": "steel", "mode": "duel", "dmg": 100, "twist": "none", "hats": false}
## MODE, DAMAGE and TWIST (PVP OPTIONS in the menu, user 2026-12-19; main.gd "PvP variety"):
## mode "duel" (knock the other mech out) or "zones" (ZONE CONTROL: stand in the glowing zone to score, it moves);
## dmg: how much of their normal damage the mechs do to each other, in percent (lower = longer fights);
## twist: a rule change for the match ("random" = a different one every round).
const PVP_MODES := ["duel", "zones"]
const PVP_MODE_NAMES := {"duel": "DUEL", "zones": "ZONE CONTROL"}
const PVP_DMG_RANGE := Vector2i(10, 100)   # the DAMAGE slider (percent, steps of 5)
const PVP_TWISTS := ["none", "mob", "lowgrav", "turbo", "random"]
const PVP_TWIST_NAMES := {"none": "NONE", "mob": "MOB FRENZY", "lowgrav": "LOW GRAVITY", "turbo": "TURBO", "random": "RANDOM"}
const PVP_TWIST_HELP := {"none": "No twist: a plain fight.", "mob": "Mobs of robots charge in and attack everyone. Smash the most!",
	"lowgrav": "Jumps are high and floaty.", "turbo": "Mechs are faster and specials charge twice as fast.",
	"random": "A different twist every round."}
## Which arena: steel (the original deck), volcanic, crystal, or random (a new pick every match; user 2026-12-16).
const PVP_ARENAS := ["steel", "volcanic", "crystal", "frost", "random"]
const PVP_ARENA_NAMES := {"steel": "STEEL DECK", "volcanic": "VOLCANIC", "crystal": "CRYSTAL", "frost": "FROST", "random": "RANDOM"}


func pvp_opts() -> Dictionary:
	var o: Dictionary = PVP_DEFAULTS.duplicate()
	var saved = data.get("pvp_opts", {})
	if saved is Dictionary:
		for key in o:
			if saved.has(key):
				o[key] = saved[key]
	o.wins = clampi(int(o.wins), 1, 5)
	o.time = clampi(int(o.time), 30, 300)
	if not (o.arena in PVP_ARENAS):
		o.arena = "steel"
	if not (o.mode in PVP_MODES):
		o.mode = "duel"
	if not (o.twist in PVP_TWISTS):
		o.twist = "none"
	o.hats = bool(o.hats)
	o.dmg = clampi(int(round(float(o.dmg) / 5.0)) * 5, PVP_DMG_RANGE.x, PVP_DMG_RANGE.y)
	for key in ["p1", "p2"]:
		o[key] = String(o[key]).strip_edges().left(12)
		if o[key] == "":
			o[key] = PVP_DEFAULTS[key]
	return o


func set_pvp_opt(key: String, value) -> void:
	var o: Dictionary = pvp_opts()
	o[key] = value
	data.pvp_opts = o


## A PVP match is over: count it (matches won by each side, the winning streak, the best streak ever). Returns the record.
## Nothing here is gold or loot: it is just a scoreboard (user, 2026-12-16: "saved wins and best streak").
func pvp_match_done(winner: int, winner_name: String) -> Dictionary:
	var r: Dictionary = pvp_record()
	r.wins[winner] += 1
	r.streak = r.streak + 1 if r.streak_who == winner else 1
	r.streak_who = winner
	if r.streak > r.best:
		r.best = r.streak
		r.best_name = winner_name
	data.pvp_record = r
	save_game()
	return r


func pvp_record() -> Dictionary:
	var r: Dictionary = {"wins": [0, 0], "streak_who": -1, "streak": 0, "best": 0, "best_name": ""}
	var saved = data.get("pvp_record", {})
	if saved is Dictionary:
		for key in r:
			if saved.has(key):
				r[key] = saved[key]
	r.wins = [int(r.wins[0]), int(r.wins[1])]
	return r


func save_game() -> void:
	if testing or slot == 0:
		saved.emit()
		return
	var path := slot_path(slot)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	saved.emit()


## Save when the game is closed, or when the tablet switches to another app.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_game()



# ---------------------------------------------------------------- resources and XP

func add(kind: String, amount: int) -> void:
	data[kind] = int(data[kind]) + amount


func can_afford(cost: Array) -> bool:
	return data.gold >= cost[0] and data.iron >= cost[1] and data.titanium >= cost[2]


## XP needed to go from this level to the next. Small steps early on.
static func xp_for_level(level: int) -> int:
	return 80 + 40 * (level - 1)


## Adds XP; returns how many levels were gained.
func add_xp(amount: int) -> int:
	data.xp += amount
	var gained := 0
	while data.xp >= xp_for_level(data.level):
		data.xp -= xp_for_level(data.level)
		data.level += 1
		gained += 1
	return gained


# ---------------------------------------------------------------- mechs

func mech() -> Dictionary:
	return Mechs.MECHS[data.selected]


func owns(id: String) -> bool:
	return id in data.owned


## Has the rift under the Lost Temple been found (stage 12 cleared)? Riftborn allies such as
## Dreadferno only join after that.
func rift_found() -> bool:
	return RIFT_STAGE in data.stages_cleared


## Has this Riftborn ally's rift been reached? Each one names the stage that must be cleared
## (Mechs "rift_stage"; Dreadferno's is the Lost Temple, RIFT_STAGE). True for anything else.
func ally_ready(id: String) -> bool:
	var m: Dictionary = Mechs.MECHS[id]
	if not m.get("rift", false):
		return true
	return int(m.get("rift_stage", RIFT_STAGE)) in data.stages_cleared


## Where a Riftborn ally's rift is: "clear <STAGE NAME>".
func ally_where(id: String) -> String:
	var idx := int(Mechs.MECHS[id].get("rift_stage", RIFT_STAGE))
	return "clear %s" % Stages.STAGES[idx].name


# ---------------------------------------------------------------- the Evolution Quest
## DREADFERNO'S EVOLUTION QUEST (stages.gd QUEST_*): open once Dreadferno is on the team.
const EVO_FROM := "dreadferno"
const EVO_TO := "dreadblaze"


func quest_open() -> bool:
	return owns(EVO_FROM) or owns(EVO_TO)


func evolved() -> bool:
	return owns(EVO_TO)


## The trial to play next (0-4), or QUEST_TRIALS once all are done.
func quest_next() -> int:
	return mini(int(data.get("evo_trials", 0)), Stages.QUEST_TRIALS)


## The mech the quest's trials are played with: the evolved form if it is picked, else Dreadferno.
func quest_mech() -> String:
	return EVO_TO if data.selected == EVO_TO and owns(EVO_TO) else EVO_FROM


## The saved checkpoint of a trial, or {} if there is none.
func quest_checkpoint(index: int) -> Dictionary:
	var cp: Dictionary = data.get("evo_checkpoint", {})
	return cp if not cp.is_empty() and int(cp.stage) == index else {}


## A checkpoint inside a trial is reached: keep it in the save, so the trial can go on from
## there later, even after the game was closed.
## (The furthest checkpoint of a trial is kept: replaying from the start never loses one.)
func quest_save_checkpoint(cp: Dictionary) -> void:
	var old := quest_checkpoint(int(cp.stage))
	var frontier := int(cp.stage) == Stages.QUEST_FIRST + quest_next()   # (replays of cleared trials keep none)
	if frontier and (old.is_empty() or int(cp.wave) >= int(old.wave)):
		data.evo_checkpoint = cp.duplicate()
	save_game()


## A trial is cleared. Returns true if this was the first clear of the last trial: Dreadferno
## EVOLVES (Dreadblaze joins and is picked; Dreadferno stays in the hangar, nothing is taken away).
func quest_trial_cleared(trial: int) -> bool:
	if quest_checkpoint(Stages.QUEST_FIRST + trial).size() > 0:
		data.evo_checkpoint = {}
	data.evo_trials = maxi(int(data.evo_trials), trial + 1)
	var evolves := trial == Stages.QUEST_TRIALS - 1 and not owns(EVO_TO)
	if evolves:
		data.owned.append(EVO_TO)
		data.selected = EVO_TO
	save_game()
	return evolves


## Why a mech can't be bought yet ("" if it can).
func buy_block_reason(id: String) -> String:
	var m: Dictionary = Mechs.MECHS[id]
	if owns(id):
		return "Owned"
	if m.get("evolved", false):
		return "Finish the Evolution Quest"
	if m.get("rift", false) and not ally_ready(id):
		return "Find the rift first"
	if data.level < m.level:
		return "Needs level %d" % m.level
	if not can_afford(m.cost):
		return "Not enough resources"
	return ""


func buy_mech(id: String) -> bool:
	if buy_block_reason(id) != "":
		return false
	var c: Array = Mechs.MECHS[id].cost
	data.gold -= c[0]
	data.iron -= c[1]
	data.titanium -= c[2]
	data.owned.append(id)
	save_game()
	return true


func select_mech(id: String) -> void:
	if owns(id):
		data.selected = id
		save_game()


## Co-op: player 2's mech (player 1's mech until one is picked in the Hangar).
func p2_mech() -> String:
	var id: String = data.get("p2_selected", "")
	return id if id != "" and owns(id) else data.selected


func select_p2_mech(id: String) -> void:
	if owns(id):
		data.p2_selected = id
		save_game()


## A player's two guns: [primary, secondary]. pid 0 = player 1, 1 = player 2.
## Player 2 has player 1's guns until they pick their own in the Team Hangar.
func guns_for(pid: int) -> Array:
	var pri: String = data.primary
	var sec: String = data.secondary
	if pid == 1 and data.get("p2_primary", "") in data.weapons:
		pri = data.p2_primary
		sec = data.p2_secondary if data.p2_secondary in data.weapons else ""
	return [pri, sec]


## A player's melee weapon ("" = fists). Each player picks their own.
func melee_for(pid: int) -> String:
	var id: String = data.melee if pid == 0 else data.get("p2_melee", "")
	return id if id in data.melee_owned else ""


## Equip a melee weapon for either player ("" = fists).
func equip_melee_for(pid: int, id: String) -> void:
	if pid == 0:
		equip("melee", id)
	elif id == "" or id in data.melee_owned:
		data.p2_melee = id
		save_game()


## Like equip(), for either player. slot: "primary" or "secondary"; id "" = no secondary.
func equip_for(pid: int, slot: String, id: String) -> void:
	if pid == 0:
		equip(slot, id)
		return
	if not (id in data.weapons) and not (id == "" and slot == "secondary"):
		return
	var g := guns_for(1)
	var i := 0 if slot == "primary" else 1
	if g[1 - i] == id:   # already in the other slot: swap them
		g[1 - i] = g[i]
	g[i] = id
	if g[0] == "":
		g[0] = "blaster"
	data.p2_primary = g[0]
	data.p2_secondary = g[1]
	save_game()


## Co-op on or off (1 or 2 players). Saved, so it stays as it was left.
func set_players(n: int) -> void:
	data.players = clampi(n, 1, 2)
	save_game()


## Type a code. Returns a friendly message for the screen.
func redeem_code(text: String) -> String:
	var code := text.strip_edges().to_upper().replace(" ", "").replace("-", "")
	if code == "":
		return "Type a code first!"
	if code == ARSENAL_CODE:
		return _unlock_arsenal()
	if code == GARAGE_CODE:
		return _unlock_garage()
	if code in Mechs.TITAN_CODES:
		return "Titans can't be unlocked with a code. Build one with titanium!"
	if Mechs.RIFT_CODES.has(code):
		var rid: String = Mechs.RIFT_CODES[code]
		if not ally_ready(rid):
			return "That name means nothing yet... Find its rift first! (%s)" % ally_where(rid)
		if owns(rid):
			return "%s is already on your team!" % Mechs.MECHS[rid].name
		data.owned.append(rid)
		save_game()
		return "%s JOINED YOUR TEAM!" % Mechs.MECHS[rid].name
	if code == "DREADBLAZE":
		if owns(EVO_TO):
			return "DREADBLAZE is already on your team!"
		return "Dreadferno has to EVOLVE first! Finish the Evolution Quest."
	if code in Mechs.MYTHIC_CODES:
		return "Mythical mechs can't be unlocked with a code. Save up and build it!"
	if not Mechs.CODES.has(code):
		return "Hmm, that code doesn't work. Try a mech's name!"
	var id: String = Mechs.CODES[code]
	if id in data.used_codes or owns(id):
		return "You already have %s!" % Mechs.MECHS[id].name
	data.used_codes.append(id)
	data.owned.append(id)
	save_game()
	return "UNLOCKED: %s!" % Mechs.MECHS[id].name


## A testing code from the parent: every mech at once (Titans, Mythicals, Riftborn and Dreadblaze too).
const GARAGE_CODE := "GARAGE"

func _unlock_garage() -> String:
	var added := 0
	for id in Mechs.MECHS:
		if not owns(id):
			data.owned.append(id)
			added += 1
	if added == 0:
		return "You already have every mech!"
	save_game()
	return "GARAGE UNLOCKED: %d new mechs!" % added


## A testing code from the parent: every loot-box gun and melee weapon at once.
const ARSENAL_CODE := "ARSENAL"

func _unlock_arsenal() -> String:
	var added := 0
	for g in Weapons.LOOT:
		if not (g in data.weapons):
			data.weapons.append(g)
			_new_gun(g)
			added += 1
	for m in Weapons.MELEE_LOOT:
		if not (m in data.melee_owned):
			data.melee_owned.append(m)
			added += 1
	if added == 0:
		return "You already have every weapon!"
	save_game()
	return "ARSENAL UNLOCKED: %d new weapons!" % added


# ---------------------------------------------------------------- weapons and loot boxes

## Open a loot box. Returns {"weapon": id, "new": bool, "iron": n}.
func open_loot_box() -> Dictionary:
	if data.loot_boxes <= 0:
		return {}
	data.loot_boxes -= 1
	# lucky boxes (from hard mode) are opened first and have better odds
	var luck := 1.0
	if data.lucky_boxes > 0:
		data.lucky_boxes -= 1
		luck = Weapons.LUCKY
	# the Mythical meter: the PITY_BOXES-th box is a Mythical gun the player doesn't have yet
	var missing := missing_mythicals()
	var pity := false
	var id := ""
	if not missing.is_empty():
		data.mythic_pity += 1
		if data.mythic_pity >= Weapons.PITY_BOXES:
			id = missing.pick_random()
			pity = true
	if id == "":
		id = Weapons.roll_loot(luck)
	var melee := Weapons.is_melee(id)
	var owned: Array = data.melee_owned if melee else data.weapons   # melee weapons have their own list
	var result := {"weapon": id, "new": true, "iron": 0, "melee": melee, "lucky": luck > 1.0, "pity": pity}
	if id in owned:
		result.new = false
		result.iron = Weapons.DUPLICATE_IRON[Weapons.item(id).rarity]
		data.iron += result.iron
	else:
		owned.append(id)
		_new_gun(id)
		if id in missing:
			data.mythic_pity = 0
	if missing_mythicals().is_empty():
		data.mythic_pity = 0
	save_game()
	return result


## Mythical loot-box guns the player doesn't have yet.
func missing_mythicals() -> Array:
	return Weapons.mythicals().filter(func(g): return not (g in data.weapons))


## How many more loot boxes until a Mythical gun is certain (1 = the next one),
## or 0 when every Mythical gun is already collected.
func boxes_to_mythic() -> int:
	if missing_mythicals().is_empty():
		return 0
	return maxi(1, Weapons.PITY_BOXES - int(data.mythic_pity))


## Buy a gun in the Armoury (only Mythical ones are for sale, Weapons.BUY_COST).
func buy_gun(id: String) -> bool:
	var c := Weapons.buy_cost(id)
	if c.is_empty() or id in data.weapons or not can_afford(c):
		return false
	data.gold -= c[0]
	data.iron -= c[1]
	data.titanium -= c[2]
	data.weapons.append(id)
	_new_gun(id)
	if missing_mythicals().is_empty():
		data.mythic_pity = 0
	save_game()
	return true


## A gun just joined the collection: a super weapon comes with its first nuke cores.
func _new_gun(id: String) -> void:
	if Weapons.uses_cores(id):
		data.cores = int(data.cores) + Weapons.CORE_START


## Does the player own a gun that uses nuke cores? (Only then are cores given or sold.)
func has_core_gun() -> bool:
	for g in data.weapons:
		if Weapons.uses_cores(g):
			return true
	return false


## Does the player own a gun that uses this ammo (Weapons.AMMO)?
func ammo_usable(id: String) -> bool:
	if not Weapons.AMMO.has(id):
		return false
	for g in data.weapons:
		if Weapons.GUNS.has(g) and Weapons.GUNS[g].get(Weapons.AMMO[id].flag, false):
			return true
	return false


func ammo_count(id: String) -> int:
	return int(data.get(Weapons.AMMO[id].key, 0)) if Weapons.AMMO.has(id) else 0


## Buy one pack of ammo in the Armoury for gold. false = no gun that uses it, or not enough gold.
func buy_ammo(id: String) -> bool:
	if not ammo_usable(id) or data.gold < Weapons.AMMO[id].price:
		return false
	var a: Dictionary = Weapons.AMMO[id]
	data.gold -= a.price
	data[a.key] = int(data.get(a.key, 0)) + int(a.pack)
	save_game()
	return true


## Buy Weapons.CORE_PACK nuke cores in the Armoury for Weapons.CORE_PRICE gold.
func buy_cores() -> bool:
	return buy_ammo("cores")


## Spend one nuke core for a shot. false = none left (the gun fires its weaker blast).
func use_core() -> bool:
	if int(data.cores) <= 0:
		return false
	data.cores = int(data.cores) - 1
	return true


## The one-time gift: the Mythical guns the player may pick from (only ones not owned),
## or [] if there is no gift waiting (already given, a new save, or all of them owned).
func gift_choices() -> Array:
	if data.mythic_gift:
		return []
	return missing_mythicals()


## Give the gift (one Mythical gun the player doesn't have) and make it the primary gun.
func claim_gift(id: String) -> void:
	if data.mythic_gift:
		return
	data.mythic_gift = true
	if id in missing_mythicals():
		data.weapons.append(id)
		_new_gun(id)
		equip("primary", id)
	if missing_mythicals().is_empty():
		data.mythic_pity = 0
	save_game()


## Put a collection weapon in the primary or secondary slot (the other slot is
## cleared if it held the same gun), or a melee weapon in the "melee" slot ("" = fists).
func equip(slot: String, id: String) -> void:
	if slot == "melee":
		if id == "" or id in data.melee_owned:
			data.melee = id
			save_game()
		return
	if not (id in data.weapons) and id != "":
		return
	var other := "secondary" if slot == "primary" else "primary"
	if data[other] == id:
		data[other] = data[slot]
	data[slot] = id
	if data.primary == "":
		data.primary = "blaster"
	save_game()


# ---------------------------------------------------------------- stages

## How many stages are open (in Stages.STAGES order) once `index` is cleared: the
## next stage on the route opens (the secret stage is skipped: stars open that one).
static func unlock_after(index: int, unlocked: int) -> int:
	var nxt := Stages.next_stage(index)
	return unlocked if nxt < 0 else maxi(unlocked, nxt + 1)


func stage_cleared(index: int) -> void:
	if not (index in data.stages_cleared):
		data.stages_cleared.append(index)
	data.stages_unlocked = unlock_after(index, data.stages_unlocked)
	save_game()


## Hard mode opens once every normal stage has been cleared.
func hard_open() -> bool:
	for i in Stages.count():
		if not (i in data.stages_cleared):
			return false
	return true


## Is the next stage played on hard? (Hard mode chosen on the stage select, and open.)
func playing_hard() -> bool:
	return bool(data.get("hard", false)) and hard_open()


func set_hard(on: bool) -> void:
	data.hard = on and hard_open()
	save_game()


func hard_stage_cleared(index: int) -> void:
	if not (index in data.hard_cleared):
		data.hard_cleared.append(index)
	data.hard_unlocked = unlock_after(index, data.hard_unlocked)
	save_game()


# ---------------------------------------------------------------- daily reward

static func today() -> int:
	var d := Time.get_date_dict_from_system()
	return int(Time.get_unix_time_from_datetime_dict({"year": d.year, "month": d.month, "day": d.day}) / 86400)


## Is there a reward waiting today? Returns the reward (or {} if already claimed).
func daily_waiting() -> Dictionary:
	if data.daily_last == today():
		return {}
	return DAILY[(_next_streak() - 1) % DAILY.size()]


func _next_streak() -> int:
	if data.daily_last == today() - 1:
		return data.daily_streak + 1
	return 1


## Claim today's reward. Returns {"day": n, "reward": {...}} or {} if nothing waiting.
func claim_daily() -> Dictionary:
	if data.daily_last == today():
		return {}
	var streak := _next_streak()
	var reward: Dictionary = DAILY[(streak - 1) % DAILY.size()]
	for k in reward:
		data[k] = int(data[k]) + int(reward[k])
	data.daily_streak = streak
	data.daily_last = today()
	save_game()
	return {"day": streak, "reward": reward}


# ---------------------------------------------------------------- stars

## A stage's stars as a number: bit 1 = star 1, 2 = star 2, 4 = star 3.
func stars_of(index: int, hard: bool) -> int:
	var list: Array = data.hard_stars if hard else data.stars
	return list[index] if index < list.size() else 0


static func star_count(mask: int) -> int:
	return (mask & 1) + ((mask >> 1) & 1) + ((mask >> 2) & 1)


## Add the stars earned in a run (stars already earned are kept). Returns how many are new.
func add_stars(index: int, hard: bool, mask: int) -> int:
	var list: Array = data.hard_stars if hard else data.stars
	while list.size() <= index:
		list.append(0)
	var before: int = list[index]
	list[index] = before | mask
	return star_count(list[index]) - star_count(before)


func total_stars() -> int:
	return stars_in(data)


## Stars in any save's data (the title screen shows them for each slot).
static func stars_in(d: Dictionary) -> int:
	var n := 0
	for list in [d.stars, d.hard_stars]:
		for m in list:
			n += star_count(int(m))
	return n


## The next star reward still to come: [stars needed, reward] or [] when all are won.
func next_star_reward() -> Array:
	for r in Stages.STAR_REWARDS:
		if not (r[0] in data.star_rewards):
			return r
	return []


## Give every star reward the star total has reached. Returns the rewards given
## (each a [stars, reward] pair) so the clear screen can show them.
func claim_star_rewards() -> Array:
	var given: Array = []
	var total := total_stars()
	for r in Stages.STAR_REWARDS:
		if total < r[0] or r[0] in data.star_rewards:
			continue
		data.star_rewards.append(r[0])
		var reward: Dictionary = r[1].duplicate()
		for k in r[1]:
			match k:
				"mech":
					if owns(reward.mech):
						reward.erase("mech")
						reward["gold"] = int(reward.get("gold", 0)) + Stages.MECH_OWNED_GOLD
						data.gold += Stages.MECH_OWNED_GOLD
					else:
						data.owned.append(reward.mech)
				"secret":
					data.secret_open = true
				"lucky_boxes":
					data.loot_boxes += r[1][k]
					data.lucky_boxes += r[1][k]
				_:
					data[k] = int(data[k]) + int(r[1][k])
		given.append([r[0], reward])
	if not given.is_empty():
		save_game()
	return given


# ---------------------------------------------------------------- survival arena

const SURVIVAL_TABLE := 5   # high scores kept for each of 1 and 2 players


## The high score table for 1 or 2 players (best first).
func survival_scores(players: int) -> Array:
	return data.survival_2p if players == 2 else data.survival_1p


## Add a finished run. Returns its place in the table (0 = new best) or -1 if it didn't make it.
func add_survival_score(players: int, score: int, wave: int, mech_name: String) -> int:
	var table := survival_scores(players)
	var place := table.size()
	for i in table.size():
		if score > int(table[i].score):
			place = i
			break
	if place >= SURVIVAL_TABLE:
		return -1
	table.insert(place, {"score": score, "wave": wave, "mech": mech_name})
	while table.size() > SURVIVAL_TABLE:
		table.pop_back()
	save_game()
	return place


## The arena this match is played in: the chosen one, or (RANDOM) a fresh pick from the three.
func pvp_arena_pick() -> String:
	var a: String = pvp_opts().arena
	if a == "random":
		return ["steel", "volcanic", "crystal", "frost"][randi() % 4]
	return a
