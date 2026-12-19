extends Control
## The main menu, built in code: Play (stage select), Hangar (choose and buy
## mechs), Armoury (choose your primary and secondary guns), Loot Boxes, Codes,
## and the daily reward pop-up. Everything is saved through the Profile autoload.

const Ui = preload("res://scripts/ui.gd")
const Mechs = preload("res://scripts/mechs.gd")
const Weapons = preload("res://scripts/weapons.gd")
const Stages = preload("res://scripts/stages.gd")
const Sprites = preload("res://scripts/sprites.gd")
const StageLayer = preload("res://scripts/stage_layer.gd")
const Main = preload("res://scripts/main.gd")
const ChestOpening = preload("res://scripts/chest_opening.gd")
const StarRow = preload("res://scripts/star_row.gd")
const World = preload("res://scripts/world.gd")
const WorldMap = preload("res://scripts/world_map.gd")
const Story = preload("res://scripts/story.gd")


## A little window that shows a mech's sprite, animated.
class MechView extends Control:
	const Defs = preload("res://scripts/sprite_defs.gd")
	var sheet := "rustback"
	var anim := "idle"
	var zoom := 1.0
	var dim := false

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var frame := int(Time.get_ticks_msec() * (0.004 if anim == "idle" else 0.01))
		# a big redrawn mech is shrunk until its whole frame fits the box
		var z := zoom
		var cx := size.x * 0.5 - 10.0 * z
		var d: Dictionary = Defs.SHEETS.get(sheet, {})
		if not d.is_empty():
			var u: float = d.get("unit", 2.0)
			z = minf(z, (size.y - 16.0) / (d.h * u))
			z = minf(z, (size.x - 12.0) / (d.w * u))
			cx = size.x * 0.5 - (d.w * 0.5 - d.ox) * u * z     # the middle of the frame sits in the middle of the box
		draw_set_transform(Vector2(cx, size.y - 6.0), 0.0, Vector2(z, z))
		Sprites.draw(self, sheet, anim, frame, Color(0.15, 0.15, 0.2) if dim else Color.WHITE)


## A weapon icon: a coloured gun shape.
class GunIcon extends Control:
	const ICON_MAX_SCALE := 1.3
	var gun := "blaster"
	var owned := true
	var _art: Texture2D = null     # a PixelLab picture (player.GUN_ART), loaded before drawing

	func _ready() -> void:
		var path := ("res://art/melee_" if Weapons.is_melee(gun) else "res://art/gun_") + gun + ".png"
		if Weapons.is_melee(gun) and ResourceLoader.exists("res://art/melee_" + gun + "_icon.png"):
			path = "res://art/melee_" + gun + "_icon.png"      # a weapon in two parts (Wrecking Ball) has a whole picture for icons
		if ResourceLoader.exists(path):
			_art = load(path)
			queue_redraw()

	func _draw() -> void:
		if _art == null:
			return     # every weapon has a picture (art/gun_*.png, art/melee_*.png); the old drawn icons are gone
		if _art != null:
			var tex := _art
			var k := floorf(minf(size.x / tex.get_width(), size.y / tex.get_height()))
			if not Weapons.is_melee(gun):
				# one pixel size for every gun, so a small picture is not blown up to fill the card (it stays in step with its size in a fight)
				k = minf(minf((size.x - 14.0) / tex.get_width(), (size.y - 14.0) / tex.get_height()), ICON_MAX_SCALE)
			if k < 1.0:
				k = minf(size.x / tex.get_width(), size.y / tex.get_height())
			var s := tex.get_size() * k
			draw_texture_rect(tex, Rect2((size - s) * 0.5, s), false, Color.WHITE if owned else Color(0.07, 0.07, 0.1))   # not owned yet: a dark silhouette
			return


var header: Control
var content: Control
var res_label: Label
var level_label: Label
var xp_bar: ProgressBar
var popup = null
var hangar_pick := ""
var p2_pick := ""             # player 2's blue ring in the garage (2 players)
var hangar_on := false
var armoury_on := false
var armoury_btns := {}        # gun / melee id -> its tile
var armoury_back: Button = null
var top_hint_slot: Control = null     # controller mode: the button hints take the place of BACK
var team_pad_test := false      # tests: pretend a controller is plugged in
var armoury_from_team := false  # the armoury was opened from the Team Hangar: back returns there
var p2_gun_pick := ""            # 2 players, armoury: the gun under player 2's blue ring
var p2_melee_pick := ""          # same, on the MELEE tab
var _pad_mode_seen := false
var _pad_mode_t := 0.0
var armoury_tabs: Array = []
var armoury_right: VBoxContainer = null
var hangar_btns := {}         # mech id -> its button in the garage grid
var hangar_info: VBoxContainer = null
var hangar_actions: VBoxContainer = null
var hangar_buy_btn: Button = null
var p2_ring: Panel = null
var armoury_pick := ""
var armoury_tab := "guns"      # "guns", "melee" or "ammo" (ARMOURY_TABS)
const ARMOURY_TABS := ["guns", "melee", "ammo"]
var ammo_pick := "cores"
var melee_pick := ""
var code_msg: Label
var code_edit: LineEdit


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	Main.setup_input_actions()
	add_to_group("pad_menu")    # a controller highlight is kept on this screen (pad.gd)
	# Hidden speed test (launched over adb with --perf-test): plays stage 1 by itself on a
	# throwaway profile, never touching a save slot. --perf-pvp plays the PvP arena instead.
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	if "--perf-test" in args and not Profile.autoplay:
		Profile.testing = true
		Profile.slot = 0
		Profile.data = Profile.defaults()
		for a in args:   # --perf-gun=inferno tests with that gun, --perf-mech=colossus with that mech
			if a.begins_with("--perf-gun="):
				Profile.data.primary = a.get_slice("=", 1)
				Profile.data.weapons.append(Profile.data.primary)
			elif a.begins_with("--perf-mech="):
				Profile.data.selected = a.get_slice("=", 1)
				Profile.data.owned.append(Profile.data.selected)
			elif a == "--perf-pvp":   # the PvP arena instead of stage 1 (player 2 just stands there)
				Profile.pvp = true
		Profile.autoplay = true
		Profile.current_stage = 0
		get_tree().change_scene_to_file.call_deferred("res://main.tscn")
		return
	Audio.play_music("menu")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	header = _build_header()
	v.add_child(header)
	content = MarginContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		content.add_theme_constant_override("margin_" + side, 20)
	v.add_child(content)
	# coming back from a stage goes straight to the menu; a fresh start shows the title
	if Profile.in_session:
		_enter_home()
	else:
		show_title()


func _build_background() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	for kind in ["sky", "far"]:
		var l = StageLayer.new()
		l.kind = kind
		l.theme = Stages.STAGES[0].theme
		l.position = Vector2(0.0, 120.0)
		layer.add_child(l)
	var ground := ColorRect.new()
	ground.color = Color("1e1a2e")
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ground.offset_top = 580.0
	layer.add_child(ground)


func _build_header() -> Control:
	var pc := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.04, 0.09, 0.85)
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	pc.add_theme_stylebox_override("panel", st)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	pc.add_child(h)
	h.add_child(Ui.label("MECH BRAWLER", 34, Color("ffe066")))
	var lv := VBoxContainer.new()
	level_label = Ui.label("", 18)
	lv.add_child(level_label)
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(180, 12)
	xp_bar.show_percentage = false
	lv.add_child(xp_bar)
	h.add_child(lv)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(spacer)
	res_label = Ui.label("", 24)
	h.add_child(res_label)
	_refresh_header()
	return pc


func _refresh_header() -> void:
	var d: Dictionary = Profile.data
	level_label.text = "LEVEL %d   XP %d / %d" % [d.level, d.xp, Profile.xp_for_level(d.level)]
	xp_bar.max_value = Profile.xp_for_level(d.level)
	xp_bar.value = d.xp
	res_label.text = "GOLD %d    IRON %d    TITANIUM %d    LOOT BOXES %d" % [d.gold, d.iron, d.titanium, d.loot_boxes]


func _clear() -> void:
	content.visible = true    # (hidden while a loot box chest is being opened)
	team_on = false
	hangar_on = false
	armoury_on = false
	for c in content.get_children():
		c.queue_free()
	_refresh_header()


func _back_row(parent: Control) -> Button:
	var b := Ui.button("< BACK", show_home, 22, 160.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	parent.add_child(b)
	return b


# ---------------------------------------------------------------- title screen

## The first screen: 3 save slots. A filled slot has PLAY and a small DELETE
## (which asks first). An empty slot has NEW GAME. Nothing here can overwrite a
## filled slot, so progress is only lost by deleting it on purpose.
func show_title() -> void:
	_clear()
	header.visible = false
	var center := CenterContainer.new()
	content.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	center.add_child(v)
	var logo := Ui.label("MECH BRAWLER", 84, Color("ffe066"))
	logo.add_theme_constant_override("outline_size", 14)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(logo)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var cards := []
	for n in range(1, Profile.SLOTS + 1):
		var card := _slot_card(n)
		row.add_child(card)
		cards.append(card)
	_wire_slot_focus(cards)
	var note := Ui.label("The game saves by itself as you play.", 16, Color("c0c4cc"))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)
	# PC (the full-screen build has no window to close): a way out of the game
	if not OS.has_feature("mobile"):
		var quit := Ui.button("QUIT GAME", func(): Profile.save_game(); get_tree().quit(), 16, 160.0)
		quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(quit)


func _slot_card(n: int) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.panel_style())
	card.custom_minimum_size = Vector2(340, 300)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var title := Ui.label("SAVE %d" % n, 30, Color("ffe066"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	if Profile.slot_exists(n):
		var d := Profile.read_slot(n)
		var mech_name: String = Mechs.MECHS[d.selected].name if Mechs.MECHS.has(d.selected) else "?"
		for line in ["Level %d" % d.level, mech_name, "%d gold   %d iron   %d titanium" % [d.gold, d.iron, d.titanium],
				"%d mechs   %d guns   %d stars" % [d.owned.size(), d.weapons.size(), Profile.stars_in(d)],
				("%d of %d HARD stages cleared" % [d.hard_cleared.size(), Stages.count()]) if d.stages_cleared.size() >= Stages.count()
					else ("%d of %d stages cleared" % [d.stages_cleared.size(), Stages.count()])]:
			var l := Ui.label(line, 18)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(spacer)
		var play := Ui.button("PLAY", func(): _play_slot(n), 32, 280.0)
		play.custom_minimum_size.y = 76.0
		play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(play)
		card.set_meta("main", play)
		var del := Ui.button("delete", func(): _ask_delete(n), 14, 90.0)
		del.custom_minimum_size.y = 34.0
		del.size_flags_horizontal = Control.SIZE_SHRINK_END
		v.add_child(del)
		card.set_meta("del", del)
	else:
		var l := Ui.label("Empty", 22, Color("c0c4cc"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(spacer)
		var ng := Ui.button("NEW GAME", func(): _new_game(n), 28, 280.0)
		ng.custom_minimum_size.y = 76.0
		ng.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ng)
		card.set_meta("main", ng)
		var below := Control.new()   # same height as the small "delete" under PLAY, so NEW GAME lines up with PLAY
		below.custom_minimum_size.y = 34.0
		v.add_child(below)
	return card


## Controller / keyboard focus on the save cards: left and right only ever move
## between the PLAY / NEW GAME buttons; "delete" is reached only by pressing down
## from PLAY, and up goes back. Left and right on "delete" do nothing.
func _wire_slot_focus(cards: Array) -> void:
	for i in cards.size():
		var main: Control = cards[i].get_meta("main")
		var del: Control = cards[i].get_meta("del", null)
		main.focus_neighbor_left = (cards[maxi(i - 1, 0)].get_meta("main") as Control).get_path()
		main.focus_neighbor_right = (cards[mini(i + 1, cards.size() - 1)].get_meta("main") as Control).get_path()
		if del != null:
			main.focus_neighbor_bottom = del.get_path()
			del.focus_neighbor_top = main.get_path()
			del.focus_neighbor_left = del.get_path()
			del.focus_neighbor_right = del.get_path()


func _play_slot(n: int) -> void:
	Profile.load_slot(n)
	_enter_home()


func _new_game(n: int) -> void:
	if Profile.new_game_in(n):
		_enter_home()
	else:
		show_title()   # the slot is not empty after all: never overwrite it


## Deleting takes two deliberate taps: "delete", then a red confirm.
func _ask_delete(n: int) -> void:
	var d := Profile.read_slot(n)
	_popup("DELETE SAVE %d?" % n, ["Level %d, %d gold, %d mechs, %d guns." % [d.level, d.gold, d.owned.size(), d.weapons.size()],
		"This save will be gone for good. It can't be undone!"],
		[["NO, KEEP IT", _close_popup], ["YES, DELETE IT", func(): _delete_slot(n)]])


func _delete_slot(n: int) -> void:
	_close_popup()
	Profile.delete_slot(n)
	show_title()

func _enter_home() -> void:
	Profile.in_session = true
	header.visible = true
	show_home()
	# back from an Evolution Quest trial: straight to the quest (or to the Hangar to meet Dreadblaze)
	match Profile.menu_screen:
		"evolution":
			show_evolution()
		"hangar":
			hangar_pick = Profile.EVO_TO
			show_hangar()
		"team_hangar":   # (from the PvP arena's end screen)
			show_team_hangar()
	Profile.menu_screen = ""
	if not Profile.daily_waiting().is_empty():
		_show_daily()
	else:
		_check_gift()


# ---------------------------------------------------------------- home

func show_home() -> void:
	_clear()
	evo_from_map = false
	armoury_from_team = false
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 40)
	content.add_child(h)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(col)
	var play := Ui.button("PLAY", show_stages, 40, 360.0)
	play.custom_minimum_size.y = 90.0
	col.add_child(play)
	# the two arenas side by side (the column is full): robots, or each other
	var arenas := HBoxContainer.new()
	arenas.add_theme_constant_override("separation", 12)
	arenas.add_child(Ui.button("SURVIVAL", show_survival, 24, 174.0))
	arenas.add_child(Ui.button("PVP ARENA", show_pvp, 24, 174.0))
	col.add_child(arenas)
	if Profile.data.players == 2:
		col.add_child(Ui.button("TEAM HANGAR  (2 players)", show_team_hangar, 26, 360.0))
	else:
		col.add_child(Ui.button("HANGAR  (mechs)", _hangar_enter, 26, 360.0))
	col.add_child(Ui.button("ARMOURY  (guns)", show_armoury, 26, 360.0))
	if Profile.quest_open() and not Profile.evolved():   # Dreadferno's side quest
		col.add_child(Ui.button("EVOLUTION QUEST  (%d / %d)" % [Profile.quest_next(), Stages.QUEST_TRIALS], show_evolution, 22, 360.0))
	col.add_child(Ui.button("LOOT BOXES  (%d)" % Profile.data.loot_boxes, show_loot, 26, 360.0))
	col.add_child(Ui.button("CODES", show_codes, 26, 360.0))
	col.add_child(Ui.button("SETTINGS", show_sound, 26, 360.0))
	# the selected mech, big, on the right
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(right)
	var m: Dictionary = Profile.mech()
	var view := MechView.new()
	view.sheet = _sheet_for(Profile.data.selected)
	view.zoom = 1.6 * m.get("view", 1.0)
	view.custom_minimum_size = Vector2(420, 330)
	right.add_child(view)
	var name_l := Ui.label(m.name, 32, Color("ffe066"))
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(name_l)
	var guns := "%s" % Weapons.GUNS[Profile.data.primary].name
	if Profile.data.secondary != "":
		guns += "  +  " + Weapons.GUNS[Profile.data.secondary].name
	if m.get("creature", false):
		var kit := _ally_kit(Profile.data.selected)
		guns = kit[0] + "  +  " + kit[1]
	var g_l := Ui.label(guns, 18)
	g_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(g_l)
	var title_b := Ui.button("TITLE SCREEN", show_title, 14, 150.0)
	title_b.custom_minimum_size.y = 36.0
	title_b.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(title_b)


func _sheet_for(id: String) -> String:
	return "rustback" if id == "rustback" else "mech_" + id


## A Riftborn ally's own weapons: [its claws, its breath] (they have no guns).
func _ally_kit(id: String) -> Array:
	var m: Dictionary = Mechs.MECHS[id]
	var claws: String = {"freeze": "FROST CLAWS", "shock": "THUNDER CLAWS"}.get(m.get("claw", "burn"), "FLAMING CLAWS")
	return [claws, Weapons.GUNS[m.get("breath", "dread_breath")].name]


# ---------------------------------------------------------------- stages

## The PLAY screen is the WORLD MAP (world_map.gd, data and story in world.gd).
## Pick a pin to see the stage below the map, tap it again (or PLAY) to play.
## The first visit in a save shows the story intro; clearing the Lost Temple shows
## "The Rift Opens" (each once per save, Profile.data.story_seen; STORY replays them).
var map_view = null
var map_info := {}         # the labels of the info bar under the map
var map_pick = null        # the picked pin (stage index, "secret" or "r<region>")


func show_stages() -> void:
	_clear()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	content.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	v.add_child(head)
	var back := Ui.button("< BACK", show_home, 20, 130.0)
	head.add_child(back)
	head.add_child(Ui.label("WORLD MAP", 30, Color("ffe066")))
	# 1 or 2 players (co-op: two mechs on one screen, a controller for player 2)
	var two: bool = Profile.data.players == 2
	head.add_child(Ui.button("2 PLAYERS" if two else "1 PLAYER", _toggle_players, 20, 170.0))
	if two:
		head.add_child(Ui.button("TEAM HANGAR", show_team_hangar, 18, 170.0))
	# NORMAL / HARD MODE (hard mode opens once every stage is cleared)
	var hard: bool = Profile.playing_hard()
	if Profile.hard_open():
		var hb := Ui.button("HARD MODE" if hard else "NORMAL", _toggle_hard, 20, 170.0)
		if hard:
			hb.modulate = HARD_COLOR
		head.add_child(hb)
	head.add_child(Ui.button("STORY", _replay_story, 20, 120.0))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var stars_box := VBoxContainer.new()
	head.add_child(stars_box)
	stars_box.add_child(Ui.label("STARS: %d" % Profile.total_stars(), 22, Color("ffd34a")))
	var next: Array = Profile.next_star_reward()
	if not next.is_empty():
		stars_box.add_child(Ui.label("next reward at %d" % next[0], 14, Color("c0c4cc")))
	# the map
	var frame := PanelContainer.new()
	var fs := Ui.panel_style()
	for side in ["left", "right", "top", "bottom"]:
		fs.set("content_margin_" + side, 4)
	frame.add_theme_stylebox_override("panel", fs)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(frame)
	map_view = WorldMap.new()
	map_view.hard = hard
	map_view.data = Profile.data
	map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_view.picked.connect(_map_picked)
	map_view.play.connect(_play)
	map_view.quest.connect(_open_evolution_from_map)
	frame.add_child(map_view)
	# the info bar under the map: the picked stage and PLAY
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", Ui.panel_style())
	bar.custom_minimum_size.y = 118.0
	v.add_child(bar)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	bar.add_child(h)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	h.add_child(col)
	map_info = {"title": Ui.label("", 26, Color("ffe066")), "line": Ui.label("", 18), "story": Ui.label("", 16, Color("c0c4cc"))}
	map_info.story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for k in ["title", "line", "story"]:
		col.add_child(map_info[k])
	map_info.stars = StarRow.new().setup(0, 13.0)
	h.add_child(map_info.stars)
	map_info.play = Ui.button("PLAY", func(): _play_pick(), 34, 220.0)
	map_info.play.custom_minimum_size.y = 78.0
	h.add_child(map_info.play)
	var unlocked: int = Profile.data.hard_unlocked if hard else Profile.data.stages_unlocked
	# start on the stage last played (this session) if it is open, else the newest one
	var start = Profile.current_stage if Profile.map_stage >= 0 else -1   # (NEXT STAGE moves current_stage on)
	if start == Stages.SECRET and Profile.data.secret_open:
		start = "secret"
	elif start < 0 or start >= unlocked or World.region_of(start) < 0:
		start = 0
		for i in World.route():   # the newest open stage on the route
			if i < unlocked:
				start = i
	map_view.select(start, false)   # the map centres on it once it knows its size
	_focus_pick()
	_story_check()


func _map_picked(key) -> void:
	map_pick = key
	var hard: bool = Profile.playing_hard()
	var coop: bool = Profile.data.players == 2
	var can_play := false
	var mask := 0
	if key is int:
		var st: Dictionary = Stages.STAGES[key]
		var reg: Dictionary = World.REGIONS[World.region_of(key)]
		var unlocked: bool = key < (Profile.data.hard_unlocked if hard else Profile.data.stages_unlocked)
		can_play = unlocked
		mask = Profile.stars_of(key, hard)
		map_info.title.text = "STAGE %d: %s" % [Stages.number(key), st.name] + ("   (HARD)" if hard else "")
		var route: Array = World.route()
		var before: int = route[maxi(0, route.find(key) - 1)]
		map_info.line.text = ("CHALLENGE: " + Stages.challenge_text(key, coop)) if unlocked \
			else "LOCKED: beat stage %d's boss to open it." % Stages.number(before)
		map_info.story.text = reg.name + ".  " + reg.story
	elif str(key) == "secret":
		can_play = Profile.data.secret_open
		var st: Dictionary = Stages.STAGES[Stages.SECRET]
		map_info.title.text = ("SECRET: %s" % st.name) if can_play else "SECRET STAGE"
		if can_play:
			mask = Profile.stars_of(Stages.SECRET, hard)
			map_info.line.text = "CHALLENGE: " + Stages.challenge_text(Stages.SECRET, coop)
			map_info.story.text = "The robots' hidden factory: every robot, and the golden SCRAP KING."
		else:
			map_info.line.text = "Collect %d stars to open it." % _secret_stars()
			map_info.story.text = "Nobody knows what is up on this hill..."
	elif str(key) == "evo":
		var evo := World.evo_state(Profile.data)
		can_play = evo != "locked"
		map_info.title.text = "RIFTBORN EVOLUTION CHAMBER"
		if evo == "evolved":
			map_info.line.text = "EVOLVED! Dreadferno became DREADBLAZE. Replay the trials any time."
		elif can_play:
			map_info.line.text = "EVOLUTION QUEST: trial %d of %d next. Played as Dreadferno." % [mini(Profile.quest_next() + 1, Stages.QUEST_TRIALS), Stages.QUEST_TRIALS]
		elif Profile.rift_found():
			map_info.line.text = "LOCKED: recruit DREADFERNO in the Hangar to enter."
		else:
			map_info.line.text = "LOCKED: find the rift under the LOST TEMPLE, then recruit DREADFERNO."
		map_info.story.text = "Five tough trials through the rifts lead here, where a Riftborn can EVOLVE."
	else:
		var reg: Dictionary = World.REGIONS[int(String(key).substr(1).get_slice("_", 0))]
		map_info.title.text = reg.name
		map_info.line.text = World.ACT_NAMES[reg.act]
		map_info.story.text = reg.story
	map_info.stars.mask = mask
	map_info.stars.visible = key is int or (can_play and str(key) == "secret")
	map_info.stars.queue_redraw()
	map_info.play.disabled = not can_play
	map_info.play.text = "PLAY" if can_play else ("SOON" if key is String and key.begins_with("r") else "LOCKED")
	if str(key) == "evo" and can_play:
		map_info.play.text = "ENTER"


func _play_pick() -> void:
	if map_pick is int:
		_play(map_pick)
	elif str(map_pick) == "secret" and Profile.data.secret_open:
		_play(Stages.SECRET)
	elif str(map_pick) == "evo" and World.evo_state(Profile.data) != "locked":
		_open_evolution_from_map()


## With a controller, the highlight starts on the picked pin (A then plays it).
func _focus_pick() -> void:
	if Pad.using_pad and map_view != null and is_instance_valid(map_view) and map_view.pins.has(map_pick):
		map_view.pins[map_pick].grab_focus.call_deferred()


## The star total that opens the secret stage (from Stages.STAR_REWARDS).
func _secret_stars() -> int:
	for r in Stages.STAR_REWARDS:
		if r[1].has("secret"):
			return r[0]
	return 0


## Show the story scenes this save has not seen yet (the intro, then the rift).
func _story_check() -> void:
	var due: Array = []
	for id in World.STORY_ORDER:
		if not (id in Profile.data.story_seen) and World.story_open(id, Profile.data):
			due.append(id)
	if due.is_empty():
		return
	for id in due:
		Profile.data.story_seen.append(id)
	Profile.save_game()
	add_child(Story.make(due, _focus_pick))


## STORY on the map: watch the scenes this save has reached again.
func _replay_story() -> void:
	var open: Array = []
	for id in World.STORY_ORDER:
		if World.story_open(id, Profile.data):
			open.append(id)
	add_child(Story.make(open, _focus_pick))


## Three little stars in the bottom right corner of a stage button.
func _add_stars(b: Control, mask: int) -> void:
	var row = StarRow.new().setup(mask, 9.0)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	row.offset_left = -64.0
	row.offset_top = -24.0
	row.offset_right = -4.0
	row.offset_bottom = -4.0
	b.add_child(row)


## Hard mode buttons are tinted red.
const HARD_COLOR := Color(1.0, 0.55, 0.5)


func _toggle_hard() -> void:
	Profile.set_hard(not Profile.playing_hard())
	show_stages()


## The region each stage is in, shown under its name on the stage select.
const REGION_NAMES := {"city": "CITY", "suburbs": "SUBURBS", "country": "COUNTRYSIDE", "desert": "DESERT", "jungle": "JUNGLE"}


func _toggle_players() -> void:
	Profile.set_players(1 if Profile.data.players == 2 else 2)
	show_stages()


func _play(index: int) -> void:
	Profile.map_stage = index
	Profile.current_stage = index
	Profile.survival = false
	Profile.pvp = false
	Profile.save_game()
	get_tree().change_scene_to_file("res://main.tscn")


# ---------------------------------------------------------------- hangar

## Entry from the home screen or the Team Hangar: start on the mech(s) each player has selected.
func _hangar_enter() -> void:
	hangar_pick = ""
	p2_pick = ""
	show_hangar()


## The MECH GARAGE. Controller: the highlight starts on the mech you have selected, A selects the
## mech under it (the highlight stays there) and buying is a second A on the BUY button.
## 2 players: the yellow highlight is player 1's (any controller / mouse / keyboard that is
## player 1's), the blue ring is player 2's and is moved by player 2's controller only.
func show_hangar() -> void:
	_clear()
	hangar_on = true
	_pad_mode_seen = Pad.using_pad
	if hangar_pick == "":
		hangar_pick = Profile.data.selected
	if p2_pick == "":
		p2_pick = Profile.p2_mech()
	hangar_btns.clear()
	hangar_info = null
	hangar_actions = null
	var two: bool = Profile.data.players == 2
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	content.add_child(h)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	h.add_child(left)
	var back: Button = _top_bar(left, show_team_hangar if two else show_home)   # (null in controller mode: hints instead)
	# size the boxes so every row (names included) fits on the screen
	var ids: Array = Mechs.ORDER
	var cols := 6
	var rows := ceili(float(ids.size()) / cols)
	var avail: float = get_viewport_rect().size.y - 40.0 - 52.0 - 6.0 * 2.0   # content margins, back button, gaps
	if header != null and header.visible:
		avail -= header.size.y if header.size.y > 0.0 else 84.0
	var tile_h := clampf((avail - 8.0 * (rows - 1)) / rows, 96.0, 140.0)
	var grid := GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	left.add_child(grid)
	for id in ids:
		var m: Dictionary = Mechs.MECHS[id]
		var b := Ui.button("", _hangar_press.bind(id), 14, 112.0)
		b.custom_minimum_size = Vector2(112, tile_h)
		b.set_meta("mech", id)
		b.focus_entered.connect(_hangar_focus.bind(id))
		var view := MechView.new()
		view.sheet = _sheet_for(id)
		view.zoom = 0.55 / m.size * m.get("view", 1.0) * (tile_h / 140.0)
		view.dim = not Profile.owns(id)
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		view.offset_bottom = -26.0
		b.add_child(view)
		var n := Ui.label(m.name, 12, _tier_color(m.tier))
		n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		n.offset_top = -24.0
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.clip_text = true
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(n)
		grid.add_child(b)
		hangar_btns[id] = b
	_hangar_style()
	# focus order: along the rows, up from the top row is BACK, down from BACK is the picked mech
	var n_ids := ids.size()
	for i in n_ids:
		var b: Button = hangar_btns[ids[i]]
		var r := i / cols
		var c := i % cols
		var left_i := i - 1 if c > 0 else mini(i + cols - 1, n_ids - 1)
		var right_i := i + 1 if (c < cols - 1 and i + 1 < n_ids) else r * cols
		var up_i := i - cols
		var down_i := i + cols if i + cols < n_ids else (n_ids - 1 if r < rows - 1 else i)
		b.focus_neighbor_left = b.get_path_to(hangar_btns[ids[left_i]])
		b.focus_neighbor_right = b.get_path_to(hangar_btns[ids[right_i]])
		if down_i != i:
			b.focus_neighbor_bottom = b.get_path_to(hangar_btns[ids[down_i]])
		if up_i >= 0:
			b.focus_neighbor_top = b.get_path_to(hangar_btns[ids[up_i]])
		elif back != null:
			b.focus_neighbor_top = b.get_path_to(back)
	if back != null:
		back.focus_neighbor_bottom = back.get_path_to(hangar_btns[ids[0]])
	hangar_btns[Profile.data.selected].set_meta("pad_first", true)   # where the controller highlight starts (pad.gd)
	if hangar_btns.has(hangar_pick):
		hangar_btns[hangar_pick].set_meta("pad_first", true)
	if Pad.using_pad:
		hangar_btns[hangar_pick].grab_focus.call_deferred()

	# details on the right
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	_side_panel(h, right, _panel_h("mechs"))
	hangar_info = VBoxContainer.new()
	hangar_info.add_theme_constant_override("separation", 6)
	right.add_child(hangar_info)
	hangar_actions = VBoxContainer.new()
	right.add_child(hangar_actions)
	_hangar_details()


## Highlight the selected mechs on the grid: player 1's (gold), player 2's (blue, 2 players).
func _hangar_style() -> void:
	var two: bool = Profile.data.players == 2
	var p1: String = Profile.data.selected
	var p2: String = Profile.p2_mech()
	for id in hangar_btns:
		var b: Button = hangar_btns[id]
		for c in b.get_children():
			if c.has_meta("hangar_tag"):
				c.queue_free()
				b.remove_child(c)
		var is1: bool = id == p1
		var is2: bool = two and id == p2
		if is1:
			b.add_theme_stylebox_override("normal", Ui._box(Color("5a4a2a"), Color("ffe066")))
		elif is2:
			b.add_theme_stylebox_override("normal", Ui._box(Color("1f4a5a"), TEAM_COLORS[1]))
		else:
			b.remove_theme_stylebox_override("normal")
			b.add_theme_stylebox_override("normal", Ui._box(Ui.BUTTON, Color(1, 1, 1, 0.35)))
		if two:
			var tags := ""
			if is1:
				tags = "P1"
			if is2:
				tags += (" " if tags != "" else "") + "P2"
			if tags != "":
				var t := Ui.label(tags, 12, Color("1a1426"))
				t.set_meta("hangar_tag", true)
				t.add_theme_stylebox_override("normal", Ui._box(TEAM_COLORS[1] if not is1 else TEAM_COLORS[0], Color(0, 0, 0, 0.4), 4))
				t.position = Vector2(4, 4)
				t.mouse_filter = Control.MOUSE_FILTER_IGNORE
				b.add_child(t)
	if two and hangar_btns.has(p2_pick):
		_p2_ring_to(p2_pick)


## The blue ring that is player 2's cursor.
func _p2_ring_to(id: String) -> void:
	if p2_ring != null and is_instance_valid(p2_ring) and p2_ring.get_parent() != null:
		p2_ring.get_parent().remove_child(p2_ring)
		p2_ring.queue_free()
	if true:   # a fresh ring each time (the old one goes with its tile)
		p2_ring = Panel.new()
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0, 0, 0, 0)
		s.border_color = TEAM_COLORS[1]
		s.set_border_width_all(5)
		s.set_corner_radius_all(12)
		p2_ring.add_theme_stylebox_override("panel", s)
		p2_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b: Button = hangar_btns[id]
	b.add_child(p2_ring)
	p2_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p2_ring.offset_left = -5.0
	p2_ring.offset_top = -5.0
	p2_ring.offset_right = 5.0
	p2_ring.offset_bottom = 5.0


## The highlight moved onto a mech: show it on the right.
func _hangar_focus(id: String) -> void:
	if id != hangar_pick:
		hangar_pick = id
		_hangar_details()


## A / tap / click on a mech: select it if it is yours (the highlight stays where it is).
## One you do not own shows its details; with a controller the highlight then jumps to BUY.
func _hangar_press(id: String) -> void:
	hangar_pick = id
	_hangar_details()   # (also brings the touch buttons back after a tap)
	if Profile.owns(id):
		if Profile.data.selected != id:
			Profile.select_mech(id)
			_hangar_style()
			_hangar_details()
	elif Pad.using_pad and hangar_buy_btn != null and is_instance_valid(hangar_buy_btn) and not hangar_buy_btn.disabled:
		hangar_buy_btn.grab_focus.call_deferred()


func _hangar_details() -> void:
	if hangar_info == null or not is_instance_valid(hangar_info):
		return
	for box in [hangar_info, hangar_actions]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	hangar_buy_btn = null
	var two: bool = Profile.data.players == 2
	_mech_details(hangar_info, Profile.data.selected, true, "PLAYER 1  SELECTED" if two else "YOUR MECH", TEAM_COLORS[0], "")
	if two:
		var gap := Control.new()   # a clear divider between the two players
		gap.custom_minimum_size.y = 18.0
		hangar_info.add_child(gap)
		var line := ColorRect.new()
		line.color = Color(1, 1, 1, 0.55)
		line.custom_minimum_size.y = 3.0
		hangar_info.add_child(line)
		var gap2 := Control.new()
		gap2.custom_minimum_size.y = 10.0
		hangar_info.add_child(gap2)
		_mech_details(hangar_info, Profile.p2_mech(), true, "PLAYER 2  SELECTED", TEAM_COLORS[1], "")
	_hangar_actions(hangar_actions, hangar_pick)
	# the last column: right goes on to BUY / RECRUIT / EVOLUTION QUEST when there is one
	var first_act: Control = null
	var acts := []
	_pad_buttons(hangar_actions, acts)
	if not acts.is_empty():
		first_act = acts[0]
	var ids: Array = Mechs.ORDER
	for i in ids.size():
		var b: Button = hangar_btns[ids[i]]
		var r := i / 6
		if i % 6 == 5 or i == ids.size() - 1:
			b.focus_neighbor_right = b.get_path_to(first_act) if first_act != null else b.get_path_to(hangar_btns[ids[r * 6]])
	for a in acts:
		a.focus_neighbor_left = a.get_path_to(hangar_btns[hangar_pick])


func _pad_buttons(node: Node, out: Array) -> void:
	for c in node.get_children():
		if c is BaseButton and not c.disabled:
			out.append(c)
		_pad_buttons(c, out)


## One mech's picture, name, stats and special. `compact` (2 players) is smaller so both fit.
func _mech_details(parent: Control, id: String, compact: bool, who: String, who_color: Color, selected_id: String) -> void:
	var m: Dictionary = Mechs.MECHS[id]
	if who != "":
		var tag := who + ("   SELECTED" if id == selected_id else "")
		parent.add_child(Ui.label(tag, 16, who_color))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16 if not compact else 10)
	parent.add_child(top)
	var view2 := MechView.new()
	view2.sheet = _sheet_for(id)
	var big: bool = compact and Profile.data.players != 2   # 1 player: the selected mech card has room for a 2x picture
	view2.zoom = (1.43 if not compact else (1.04 if big else 0.73)) * m.get("view", 1.0)
	view2.anim = "walk"
	view2.dim = not Profile.owns(id)
	view2.custom_minimum_size = Vector2(285, 330) if not compact else (Vector2(224, 236) if big else Vector2(157, 165))
	top.add_child(view2)
	var info := VBoxContainer.new()
	top.add_child(info)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	name_row.add_child(Ui.label(m.name, 30 if not compact else 22, Color("ffe066")))
	name_row.add_child(_tier_chip(m, 15 if not compact else 12))
	info.add_child(name_row)
	var info_l := Ui.label(m.info, 16 if not compact else 12)
	info_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	info_l.custom_minimum_size.x = 250 if not compact else (230 if big else 270)
	info.add_child(info_l)
	info.add_child(_stat_bar("HEALTH", m.hp / 300.0, str(m.hp), compact))
	info.add_child(_stat_bar("SPEED", m.speed / 1.4, String.num(m.speed, 2), compact))
	info.add_child(_stat_bar("POWER", m.power / 2.2, String.num(m.power, 2), compact))
	info.add_child(_stat_bar("JUMP", m.jump / 1.2, String.num(m.jump, 2), compact))
	var fs := 16 if not compact else 12
	var sp := Ui.label("SPECIAL: " + Mechs.SPECIALS[m.special], fs, Color("8fb8ff"))
	sp.autowrap_mode = TextServer.AUTOWRAP_WORD
	sp.custom_minimum_size.x = 440 if not compact else 400
	parent.add_child(sp)
	if compact:
		return   # the extra notes are on the full panel (1 player)
	if m.get("double_jump", false):
		parent.add_child(Ui.label("Can DOUBLE JUMP (jump again in the air)", 16, Color("b8f4ff")))
	if m.get("revive", false):
		parent.add_child(Ui.label("Comes back to life once per stage", 16, Color("ffb347")))
	if m.special == "inferno_burst":
		var setl := Ui.label("With the INFERNO BLADE + INFERNO BEAM: blazes with flame, DOUBLE damage!", 16, Color("ff8a3a"))
		setl.autowrap_mode = TextServer.AUTOWRAP_WORD
		setl.custom_minimum_size.x = 440
		parent.add_child(setl)
	if m.special == "blizzard":
		var setg := Ui.label("With the GLACIER FANG: the FROZEN SET. A frosty aura, DOUBLE damage and longer freezes!", 16, Color("9fe4ff"))
		setg.autowrap_mode = TextServer.AUTOWRAP_WORD
		setg.custom_minimum_size.x = 440
		parent.add_child(setg)
	if m.get("glide", false):
		parent.add_child(Ui.label("Hold JUMP in the air to GLIDE", 16, Color("fff08a")))


## The Y detail overview of a mech (full picture, stats, notes) with its actions.
func _open_detail_mech(id: String) -> void:
	var m: Dictionary = Mechs.MECHS[id]
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_mech_details(box, id, false, "", Color.WHITE, "")
	var buttons := []
	var hint := func(t: String, k: String) -> String: return t + ("  (" + k + ")" if Pad.using_pad else "")
	if Profile.owns(id):
		if Profile.data.selected != id:
			buttons.append([hint.call("SELECT", "A"), _detail_do.bind(_hangar_press.bind(id))])
		if id == Profile.EVO_FROM:
			buttons.append([hint.call("EVOLUTION QUEST", "X"), func(): _close_popup(); show_evolution()])
	elif m.get("evolved", false):
		buttons.append([hint.call("EVOLUTION QUEST", "X"), func(): _close_popup(); show_evolution()])
	elif m.get("rift", false):
		if Profile.ally_ready(id):
			buttons.append(["RECRUIT", func(): _close_popup(); _buy_mech(id)])
	elif Profile.buy_block_reason(id) == "":
		buttons.append(["BUY", func(): _close_popup(); _buy_mech(id)])
	_detail_popup("MECH DETAILS", box, buttons)


## What the picked mech lets you do: select hint, BUY, RECRUIT or the Evolution Quest.
func _hangar_actions(parent: Control, id: String) -> void:
	var m: Dictionary = Mechs.MECHS[id]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	if Profile.owns(id):
		var hint := "" if (Profile.data.selected == id or Pad.using_pad) else "Tap to select"
		var sl := Ui.label(hint if Profile.data.players != 2 or Profile.data.selected != id else "", 22, Color("ffe066") if Profile.data.selected == id else Color("c0c4cc"))
		sl.custom_minimum_size.y = 40.0
		row.add_child(sl)
		if id == Profile.EVO_FROM:   # Dreadferno's side quest
			if not Pad.using_pad:
				row.add_child(Ui.button("EVOLUTION QUEST", show_evolution, 20, 270.0))
	elif m.get("evolved", false):
		# Dreadferno's evolved form: only the Evolution Quest gives it
		if not Pad.using_pad:
			row.add_child(Ui.button("EVOLUTION QUEST", show_evolution, 22, 270.0))
		var el := Ui.label("EVOLVE DREADFERNO: win all %d trials of its Evolution Quest (%d done)." % [Stages.QUEST_TRIALS, Profile.quest_next()]
			if Profile.quest_open() else "Recruit DREADFERNO first, then take on its Evolution Quest.", 16, Color("ffb040"))
		el.autowrap_mode = TextServer.AUTOWRAP_WORD
		el.custom_minimum_size.x = 300
		row.add_child(el)
	elif m.get("rift", false):
		# a Riftborn ally: free, but only once the rift in its own region is reached
		var found: bool = Profile.ally_ready(id)
		var join := Ui.button("RECRUIT", _buy_mech.bind(id), 26, 180.0)
		join.disabled = not found
		hangar_buy_btn = join
		row.add_child(join)
		var msg := "It has left the Hollow Deep to fight on our side. Free!" if found \
			else "LOCKED: %s and find its rift first." % Profile.ally_where(id).to_upper()
		var ml := Ui.label(msg, 16, Color("9dff5a") if found else Color("ff8a7a"))
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD
		ml.custom_minimum_size.x = 320
		row.add_child(ml)
	else:
		var c: Array = m.cost
		var price := "%d GOLD" % c[0]
		if c[1] > 0:
			price += " + %d IRON" % c[1]
		if c[2] > 0:
			price += " + %d TITANIUM" % c[2]
		var reason := Profile.buy_block_reason(id)
		var buy := Ui.button("BUY", _buy_mech.bind(id), 26, 160.0)
		buy.disabled = reason != ""
		hangar_buy_btn = buy
		row.add_child(buy)
		var pv := VBoxContainer.new()
		pv.add_child(Ui.label(price, 18))
		pv.add_child(Ui.label("Needs level %d  (you are level %d)" % [m.level, Profile.data.level], 16,
			Color("ff8a7a") if Profile.data.level < m.level else Color("9dff5a")))
		if m.tier == "Titan":
			pv.add_child(Ui.label("Titans always need titanium.", 14, Color("5be3ff")))
		elif m.tier == "Mythical":
			pv.add_child(Ui.label("Mythical: the rarest mech of all!", 14, Color("ff5cf0")))
		row.add_child(pv)
	row.add_child(_details_button(_open_detail_mech.bind(id)))
	if Pad.using_pad:
		var hints := [["A", "select"], ["Y", "details"], ["B", "back"]]
		if id == Profile.EVO_FROM or (Profile.data.players == 2 and p2_pick == Profile.EVO_FROM):
			hints.append(["X", "evolution quest"])   # last in the row (P2 on Dreadferno counts too)
		_set_top_hints(hints)
	if Profile.data.players == 2:
		var help := Control.new()
		parent.add_child(help)


## Player 2's controller in the garage (2 players): moves the blue ring, A selects, B goes back.
func _hangar_p2_input(event: InputEvent) -> void:
	var dir := Vector2i.ZERO
	var press := false
	var back := false
	var evo := false
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_UP: dir = Vector2i(0, -1)
			JOY_BUTTON_DPAD_DOWN: dir = Vector2i(0, 1)
			JOY_BUTTON_DPAD_LEFT: dir = Vector2i(-1, 0)
			JOY_BUTTON_DPAD_RIGHT: dir = Vector2i(1, 0)
			JOY_BUTTON_A: press = true
			JOY_BUTTON_X: evo = true
			JOY_BUTTON_B, JOY_BUTTON_BACK: back = true
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var key := "%d_%d" % [event.device, event.axis]
		if absf(event.axis_value) < 0.3:
			_stick_armed[key] = true
		elif absf(event.axis_value) > 0.6 and _stick_armed.get(key, true):
			_stick_armed[key] = false
			var s := 1 if event.axis_value > 0.0 else -1
			dir = Vector2i(s, 0) if event.axis == JOY_AXIS_LEFT_X else Vector2i(0, s)
	get_viewport().set_input_as_handled()   # player 2's controller never moves player 1's highlight
	if evo:
		if p2_pick == Profile.EVO_FROM:
			Audio.play("click")
			show_evolution()
		return
	if back:
		show_team_hangar()
		return
	var ids: Array = Mechs.ORDER
	var i := ids.find(p2_pick)
	if dir != Vector2i.ZERO:
		var cols := 6
		if dir.x != 0:
			i = wrapi(i + dir.x, 0, ids.size())
		else:
			var j := i + dir.y * cols
			if j >= 0 and j < ids.size():
				i = j
			elif dir.y > 0:
				i = (i % cols) if i / cols < (ids.size() - 1) / cols else i
				i = mini(i, ids.size() - 1)
		p2_pick = ids[i]
		_p2_ring_to(p2_pick)
		Audio.play("click")
		_hangar_details()
	elif press:
		if Profile.owns(p2_pick):
			Profile.select_p2_mech(p2_pick)
			Audio.play("click")
			_hangar_style()
			_hangar_details()



func _stat_bar(name: String, frac: float, text: String, compact: bool = false) -> Control:
	var h := HBoxContainer.new()
	var l := Ui.label(name, 14 if not compact else 11)
	l.custom_minimum_size.x = 80 if not compact else 56
	h.add_child(l)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(200, 14) if not compact else Vector2(150, 9)
	bar.max_value = 1.0
	bar.value = clampf(frac, 0.05, 1.0)
	bar.show_percentage = false
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bar)
	if text != "":
		h.add_child(Ui.label(text, 14 if not compact else 11))
	return h


func _tier_color(tier: String) -> Color:
	return {"Common": Color("c0c4cc"), "Rare": Color("6fb6ff"), "Legendary": Color("ffb030"), "Titan": Color("ff6a5a"),
		"Riftborn": Color("ff8a3a"),
		"Mythical": Color("ff5cf0")}.get(tier, Color.WHITE)



func _buy_mech(id: String) -> void:
	if Profile.buy_mech(id):
		Audio.play("buy")
		Profile.select_mech(id)
		if Mechs.MECHS[id].get("creature", false):
			var sp_name: String = Mechs.SPECIALS[Mechs.MECHS[id].special].get_slice(":", 0)
			_popup("NEW ALLY!", [Mechs.MECHS[id].name + " joined the Titan Guard!", "It fights with %s, and SPECIAL unleashes its %s." % [_ally_kit(id)[0], sp_name]],
				[["ROAR!", func(): _close_popup(); show_hangar()]])
		else:
			_popup("NEW MECH!", [Mechs.MECHS[id].name + " joined your hangar!"], [["GREAT!", func(): _close_popup(); show_hangar()]])
	show_hangar()


# ---------------------------------------------------------------- team hangar (2 players)

## 2-player mode: the screen is split down the middle, player 1 (yellow) on the left
## and player 2 (blue) on the right. Each side has its own mech, gun 1 and gun 2,
## changed with < > arrows. Each controller drives its own side at the same time:
## up / down picks a line, left / right changes it, B goes back. Controllers are
## shared out the same way as in a stage (main._assign_controllers): with one
## controller it is player 2's, and player 1 uses the mouse, touch or keyboard
## (WASD / arrows). Buying mechs is in the HANGAR (the 1-player Hangar).
const TEAM_ROWS := ["mech", "primary", "secondary", "melee"]
const TEAM_COLORS := [Color("ffd34a"), Color("5be3ff")]
var team_on := false
var team_row := [0, 0]      # the highlighted line on each side


func show_team_hangar() -> void:
	_clear()
	team_on = true
	armoury_from_team = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	content.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	v.add_child(top)
	var pad_mode: bool = team_pad_test or Input.get_connected_joypads().size() > 0   # a controller: button hints instead of BACK / HANGAR
	if pad_mode:
		var hints := Ui.pad_hints([["D-pad", "pick line, change"], ["Y", "hangar"], ["X", "armoury"], ["B", "back"]], 32.0, 18)
		hints.custom_minimum_size.y = 52.0
		top.add_child(hints)
	else:
		top.add_child(Ui.button("< BACK", _leave_team, 22, 160.0))
	top.add_child(Ui.label("TEAM HANGAR", 30, Color("ffe066")))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	if not pad_mode:
		top.add_child(Ui.button("ARMOURY", _open_team_armoury, 20, 200.0))
		top.add_child(Ui.button("HANGAR", _open_shop, 20, 200.0))
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 16)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(halves)
	for pid in 2:
		halves.add_child(_team_side(pid))
	var help := _team_help_node(pad_mode)
	if help != null:
		v.add_child(help)


## The 1-player Hangar, where mechs are bought. A controller's Y (or M on the keyboard)
## opens it too: the controllers work the two halves here, so they can't reach the button.
func _open_team_armoury() -> void:
	team_on = false
	armoury_from_team = true
	show_armoury()


func _open_shop() -> void:
	team_on = false
	_hangar_enter()


func _leave_team() -> void:
	team_on = false
	show_home()


func _team_help() -> String:
	var n := Input.get_connected_joypads().size()
	if n >= 2:
		return "Each controller works its own side: up/down picks a line, left/right changes it.  Y = HANGAR,  X = ARMOURY,  B = back."
	if n == 1:
		return "P1: mouse, touch or keyboard (WASD, M = hangar).  P2: the controller (up/down, left/right, Y = hangar, X = armoury)."
	return "Tap the < > arrows to change.  Keyboard: WASD for player 1, M = HANGAR.  Plug in a controller for player 2."


func _team_mech(pid: int) -> String:
	return Profile.data.selected if pid == 0 else Profile.p2_mech()


func _team_side(pid: int) -> Control:
	var col: Color = TEAM_COLORS[pid]
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", Ui._box(Color(0.06, 0.06, 0.1, 0.85), col))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	box.add_child(v)
	var id := _team_mech(pid)
	var m: Dictionary = Mechs.MECHS[id]
	var title := Ui.label("PLAYER %d" % (pid + 1), 26, col)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var view := MechView.new()
	view.sheet = _sheet_for(id)
	view.zoom = 0.62 / m.size * m.get("view", 1.0)
	view.anim = "walk"
	view.custom_minimum_size = Vector2(0, 118)   # (smaller since the MELEE line came in)
	v.add_child(view)
	var info := Ui.label("%s  -  HEALTH %d  -  %s" % [m.tier.to_upper(), m.hp, Mechs.SPECIALS[m.special].get_slice(":", 0)], 14, _tier_color(m.tier))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.clip_text = true
	v.add_child(info)
	var guns: Array = Profile.guns_for(pid)
	v.add_child(_team_line(pid, 0, "MECH", m.name, _tier_color(m.tier)))
	if m.get("creature", false):
		# a Riftborn kaiju has no guns or melee weapons: it fights with its own fire and claws
		# (the guns chosen here are kept for when this player goes back to a mech)
		var fire := _tier_color(m.tier)
		var kit := _ally_kit(id)
		v.add_child(_team_line(pid, 1, "GUN 1", kit[1], fire))
		v.add_child(_team_line(pid, 2, "GUN 2", "(none)", Color("c0c4cc")))
		v.add_child(_team_line(pid, 3, "MELEE", kit[0], fire))
		return box
	v.add_child(_team_line(pid, 1, "GUN 1", Weapons.GUNS[guns[0]].name, Weapons.RARITY_COLOR[Weapons.GUNS[guns[0]].rarity]))
	var g2: String = Weapons.GUNS[guns[1]].name if guns[1] != "" else "(none)"
	var c2: Color = Weapons.RARITY_COLOR[Weapons.GUNS[guns[1]].rarity] if guns[1] != "" else Color("c0c4cc")
	v.add_child(_team_line(pid, 2, "GUN 2", g2, c2))
	var mel := Profile.melee_for(pid)
	v.add_child(_team_line(pid, 3, "MELEE", Weapons.MELEE[mel].name if mel != "" else "FISTS",
		Weapons.RARITY_COLOR[Weapons.MELEE[mel].rarity] if mel != "" else Color("c0c4cc")))
	return box


## One line of a side: LABEL  <  value  >. The highlighted line has a coloured frame.
func _team_line(pid: int, row: int, what: String, value: String, value_col: Color) -> Control:
	var frame := PanelContainer.new()
	var lit: bool = team_row[pid] == row
	frame.add_theme_stylebox_override("panel", Ui._box(Color(0.12, 0.12, 0.18) if lit else Color(0, 0, 0, 0), TEAM_COLORS[pid] if lit else Color(0, 0, 0, 0), 8))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	frame.add_child(h)
	var l := Ui.label(what, 18)
	l.custom_minimum_size.x = 70
	h.add_child(l)
	var left := Ui.button("<", _team_change.bind(pid, row, -1), 22, 54.0)
	left.focus_mode = Control.FOCUS_NONE
	left.custom_minimum_size.y = 50.0
	h.add_child(left)
	var val := Ui.label(value, 20, value_col)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val.clip_text = true
	h.add_child(val)
	var right := Ui.button(">", _team_change.bind(pid, row, 1), 22, 54.0)
	right.focus_mode = Control.FOCUS_NONE
	right.custom_minimum_size.y = 50.0
	h.add_child(right)
	return frame


## Step a side's mech or gun to the next / previous one it owns.
func _team_change(pid: int, row: int, step: int) -> void:
	team_row[pid] = row
	match TEAM_ROWS[row]:
		"mech":
			var owned: Array = Mechs.ORDER.filter(func(i): return Profile.owns(i))
			var next: String = owned[wrapi(owned.find(_team_mech(pid)) + step, 0, owned.size())]
			if pid == 0:
				Profile.select_mech(next)
			else:
				Profile.select_p2_mech(next)
		"primary", "secondary":
			var slot: String = TEAM_ROWS[row]
			var guns: Array = Profile.guns_for(pid)
			var choices: Array = Weapons.collection_order().filter(func(g): return g in Profile.data.weapons)
			if slot == "secondary":
				choices = [""] + choices.filter(func(g): return g != guns[0])
			var cur: String = guns[0] if slot == "primary" else guns[1]
			var next: String = choices[wrapi(choices.find(cur) + step, 0, choices.size())]
			Profile.equip_for(pid, slot, next)
		"melee":
			var choices: Array = [""] + Weapons.MELEE_LOOT.filter(func(w): return w in Profile.data.melee_owned)
			var next: String = choices[wrapi(choices.find(Profile.melee_for(pid)) + step, 0, choices.size())]
			Profile.equip_melee_for(pid, next)
	Audio.play("click")
	show_team_hangar()


## Which side a controller belongs to on the Team Hangar (-1 = none), like in a stage.
func _team_side_of(device: int) -> int:
	var pads: Array = Pad.in_order()   # first controller switched on = player 1
	if pads.size() >= 2:
		return pads.find(device) if pads.find(device) < 2 else -1
	return 1 if pads.size() == 1 and device == pads[0] else -1


func _input(event: InputEvent) -> void:
	if armoury_on and event is InputEventJoypadButton and event.pressed and popup == null \
			and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		get_viewport().set_input_as_handled()   # LB / RB: GUNS / MELEE tabs, either player
		var ti: int = ARMOURY_TABS.find(armoury_tab) + (-1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
		var want: String = ARMOURY_TABS[clampi(ti, 0, ARMOURY_TABS.size() - 1)]
		if want != armoury_tab:
			armoury_tab = want
			show_armoury()
		return
	if armoury_on and (popup == null or _detail_open()) and armoury_tab != "ammo" and Profile.data.players == 2 and (event is InputEventJoypadButton or event is InputEventJoypadMotion) \
			and _team_side_of(event.device) == 1:
		_armoury_p2_input(event)
		return
	if hangar_on and popup == null and Profile.data.players == 2 and (event is InputEventJoypadButton or event is InputEventJoypadMotion) \
			and _team_side_of(event.device) == 1:
		_hangar_p2_input(event)
		return
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y and (hangar_on or armoury_on):
		var fy := get_viewport().gui_get_focus_owner()
		if _detail_open():
			get_viewport().set_input_as_handled()
			_close_detail()
			return
		if popup == null and fy != null:
			if hangar_on and fy.has_meta("mech"):
				get_viewport().set_input_as_handled()
				_open_detail_mech(fy.get_meta("mech"))
				return
			if armoury_on and fy.has_meta("gun"):
				get_viewport().set_input_as_handled()
				_open_detail_gun(fy.get_meta("gun"))
				return
			if armoury_on and fy.has_meta("melee"):
				get_viewport().set_input_as_handled()
				_open_detail_melee(fy.get_meta("melee"))
				return
	if popup == null and (hangar_on or armoury_on) and Pad.using_pad and top_hint_slot != null and event is InputEventJoypadButton \
			and event.pressed and event.button_index in [JOY_BUTTON_B, JOY_BUTTON_BACK]:
		get_viewport().set_input_as_handled()   # no BACK button in controller mode: B is back
		_back_action()
		return
	if _detail_open() and event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X:
		var xb := _x_button(popup)   # the button wearing the X badge (BUY, SECONDARY...)
		if xb != null:
			get_viewport().set_input_as_handled()
			xb.pressed.emit()
			return
	if popup == null and event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X:
		var fo := get_viewport().gui_get_focus_owner()
		if armoury_on and fo != null and fo.has_meta("gun") and fo.get_meta("gun") in Profile.data.weapons:
			get_viewport().set_input_as_handled()
			var gid: String = fo.get_meta("gun")
			_equip("secondary", "" if gid == Profile.data.secondary else gid)   # X = secondary gun (again on it = remove)
			return
		if armoury_on and fo != null and fo.has_meta("gun") and not (fo.get_meta("gun") in Profile.data.weapons) \
				and not Weapons.buy_cost(fo.get_meta("gun")).is_empty():
			get_viewport().set_input_as_handled()
			_buy_gun(fo.get_meta("gun"))   # X = BUY a Mythical gun you can afford
			return
		if hangar_on and fo != null and fo.get_meta("mech", "") == Profile.EVO_FROM:
			get_viewport().set_input_as_handled()
			Audio.play("click")
			show_evolution()   # X = the Evolution Quest
			return
	if not team_on or popup != null:
		return
	var pid := -1
	var dir := Vector2i.ZERO
	var back := false
	var shop := false
	var armoury := false
	if event is InputEventJoypadButton and event.pressed:
		pid = _team_side_of(event.device)
		match event.button_index:
			JOY_BUTTON_DPAD_UP: dir = Vector2i(0, -1)
			JOY_BUTTON_DPAD_DOWN: dir = Vector2i(0, 1)
			JOY_BUTTON_DPAD_LEFT: dir = Vector2i(-1, 0)
			JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_A: dir = Vector2i(1, 0)
			JOY_BUTTON_B, JOY_BUTTON_BACK: back = true
			JOY_BUTTON_Y: shop = true
			JOY_BUTTON_X: armoury = true
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		pid = _team_side_of(event.device)
		# one step per push of the stick: act when it crosses 0.6, re-arm below 0.3
		var key := "%d_%d" % [event.device, event.axis]
		if absf(event.axis_value) < 0.3:
			_stick_armed[key] = true
		elif absf(event.axis_value) > 0.6 and _stick_armed.get(key, true):
			_stick_armed[key] = false
			var s := 1 if event.axis_value > 0.0 else -1
			dir = Vector2i(s, 0) if event.axis == JOY_AXIS_LEFT_X else Vector2i(0, s)
	elif event is InputEventKey and event.pressed and not event.echo:
		pid = 0
		match event.physical_keycode:
			KEY_W, KEY_UP: dir = Vector2i(0, -1)
			KEY_S, KEY_DOWN: dir = Vector2i(0, 1)
			KEY_A, KEY_LEFT: dir = Vector2i(-1, 0)
			KEY_D, KEY_RIGHT, KEY_ENTER, KEY_SPACE: dir = Vector2i(1, 0)
			KEY_ESCAPE, KEY_BACKSPACE: back = true
			KEY_M: shop = true
	else:
		return
	if event is InputEventJoypadButton or event is InputEventJoypadMotion or dir != Vector2i.ZERO or back or shop or armoury:
		get_viewport().set_input_as_handled()   # the controller works this screen, not the menu highlight
	if armoury:
		Audio.play("click")
		_open_team_armoury.call_deferred()
	elif shop:
		Audio.play("click")
		_open_shop.call_deferred()
	elif back:
		_leave_team()
	elif pid >= 0 and dir.y != 0:
		team_row[pid] = wrapi(team_row[pid] + dir.y, 0, TEAM_ROWS.size())
		Audio.play("click")
		show_team_hangar()
	elif pid >= 0 and dir.x != 0:
		_team_change(pid, team_row[pid], dir.x)


var _stick_armed := {}


# ---------------------------------------------------------------- armoury (guns)

func show_armoury() -> void:
	_clear()
	armoury_on = true
	_pad_mode_seen = Pad.using_pad
	armoury_btns.clear()
	if armoury_pick == "":
		armoury_pick = Profile.data.primary
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	content.add_child(h)
	var left := VBoxContainer.new()
	h.add_child(left)
	armoury_back = _top_bar(left, show_team_hangar if armoury_from_team else show_home)
	# two tabs: guns (primary / secondary) and melee weapons (the ATTACK button)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	left.add_child(tabs)
	armoury_tabs.clear()
	for t in [["GUNS", "guns"], ["MELEE", "melee"], ["AMMO", "ammo"]]:
		var tb := Ui.button(t[0], func(): armoury_tab = t[1]; show_armoury(), 18, 190.0)
		tb.custom_minimum_size.y = 40.0
		if armoury_tab == t[1]:
			tb.add_theme_stylebox_override("normal", Ui._box(Color("5a4a2a"), Color("ffe066")))
		tabs.add_child(tb)
		armoury_tabs.append(tb)
		if Pad.using_pad and t[1] != "melee":   # LB / RB (previous / next tab) sit on the outer tabs
			var bd := Ui.ButtonBadge.new("LB" if t[1] == "guns" else "RB", 26.0)
			bd.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT if t[1] == "guns" else Control.PRESET_CENTER_RIGHT)
			var w: float = maxf(bd.custom_minimum_size.x, 40.0)
			if t[1] == "guns":
				bd.offset_left = 12.0
				bd.offset_right = 12.0 + w
			else:
				bd.offset_left = -12.0 - w
				bd.offset_right = -12.0
			bd.offset_top = -13.0
			bd.offset_bottom = 13.0
			bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tb.add_child(bd)
	if armoury_tab == "melee":
		_show_melee_armoury(left, h)
		return
	if armoury_tab == "ammo":
		_show_ammo_armoury(left, h)
		return
	var grid := GridContainer.new()
	var gun_ids: Array = Weapons.collection_order()
	grid.columns = 6
	var tile_h := _armoury_tile_h(gun_ids.size(), 6, 86.0)
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	left.add_child(grid)
	for id in gun_ids:
		var g: Dictionary = Weapons.GUNS[id]
		var owned: bool = id in Profile.data.weapons
		var b := Ui.button("", _gun_press.bind(id), 12, 104.0)
		b.set_meta("gun", id)
		b.focus_entered.connect(_gun_focus.bind(id))
		armoury_btns[id] = b
		b.custom_minimum_size = Vector2(104, tile_h)
		if id == Profile.data.primary:
			b.add_theme_stylebox_override("normal", Ui._box(Color("5a4a2a"), Color("ffe066")))
		elif id == Profile.data.secondary:
			b.add_theme_stylebox_override("normal", Ui._box(Color("1f4a5a"), TEAM_COLORS[1]))
		var icon := GunIcon.new()
		icon.gun = id
		icon.owned = owned
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.offset_bottom = -22.0
		b.add_child(icon)
		var tag := ""
		if id == Profile.data.primary:
			tag = "[1] "
		elif id == Profile.data.secondary:
			tag = "[2] "
		var n := Ui.label(tag + (g.name if owned else "???"), 10,
			Weapons.RARITY_COLOR[g.rarity] if owned else Color(0.5, 0.5, 0.55))   # a gun you do not own stays a mystery, even one for sale
		n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		n.offset_top = -22.0
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.clip_text = true
		b.add_child(n)
		grid.add_child(b)
	_armoury_nav(grid)
	var have_g: int = Profile.data.weapons.size()
	var all_g: int = Weapons.collection_order().size()
	left.add_child(Ui.label("%d / %d guns collected.%s" % [have_g, all_g, "" if have_g >= all_g else " Get more from LOOT BOXES."], 16))

	armoury_right = VBoxContainer.new()
	armoury_right.add_theme_constant_override("separation", 8)
	armoury_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side_panel(h, armoury_right, _panel_h("guns"))
	if Profile.data.players == 2:
		if not armoury_btns.has(p2_gun_pick):
			p2_gun_pick = Profile.guns_for(1)[0]
		_p2_gun_ring()
	_pad_start(armoury_pick if armoury_btns.has(armoury_pick) else Profile.data.primary)
	_armoury_details()


func _armoury_details() -> void:
	var right := armoury_right
	if right == null or not is_instance_valid(right):
		return
	for c in right.get_children():
		right.remove_child(c)
		c.queue_free()
	# what you have selected (always shown) ...
	var two: bool = Profile.data.players == 2
	right.add_child(Ui.label("PLAYER 1" if two else "YOUR GUNS", 22, Color("ffe066")))
	_gun_slot_card(right, "PRIMARY", Profile.data.primary)
	_gun_slot_card(right, "SECONDARY", Profile.data.secondary)
	if two:
		var gap := Control.new()   # a clear divider between the two players
		gap.custom_minimum_size.y = 14.0
		right.add_child(gap)
		var gl := ColorRect.new()
		gl.color = Color(1, 1, 1, 0.55)
		gl.custom_minimum_size.y = 3.0
		right.add_child(gl)
		var gap2 := Control.new()
		gap2.custom_minimum_size.y = 6.0
		right.add_child(gap2)
		right.add_child(Ui.label("PLAYER 2", 22, TEAM_COLORS[1]))
		var pg: Array = Profile.guns_for(1)
		_gun_slot_card(right, "PRIMARY", pg[0])
		_gun_slot_card(right, "SECONDARY", pg[1])
	if Pad.using_pad or Input.get_connected_joypads().size() > 0:
		var sw := HBoxContainer.new()
		sw.add_theme_constant_override("separation", 6)
		sw.add_child(Ui.label("In a fight", 13, Color("c0c4cc")))
		sw.add_child(Ui.ButtonBadge.new("Y", 22.0))
		sw.add_child(Ui.label("switches between them.", 13, Color("c0c4cc")))
		right.add_child(sw)
	else:
		right.add_child(Ui.label("In a fight, SWAP (or Q) switches between them.", 13, Color("c0c4cc")))
	if Pad.using_pad:   # a controller: Y shows the details, so no text block for the highlighted gun
		var x_hint := "remove secondary" if armoury_pick == Profile.data.secondary else "secondary"
		if not (armoury_pick in Profile.data.weapons) and not Weapons.buy_cost(armoury_pick).is_empty():
			x_hint = "buy"
		_set_top_hints([["A", "primary"], ["X", x_hint], ["Y", "details"], ["B", "back"]])
		return
	right.add_child(HSeparator.new())
	# ... and the one under the highlight
	var id: String = armoury_pick
	var g2: Dictionary = Weapons.GUNS[id]
	var owned2: bool = id in Profile.data.weapons
	var for_sale: bool = not owned2 and not Weapons.buy_cost(id).is_empty()
	var rc: Color = Weapons.RARITY_COLOR[g2.rarity]
	if not (owned2 or for_sale):
		right.add_child(Ui.label("???", 24, Color(0.6, 0.6, 0.65)))
		right.add_child(Ui.label("A %s %s weapon. Find it in a loot box!" % [g2.rarity.to_lower(), g2.type], 16))
		right.add_child(_details_button(_open_detail_gun.bind(id)))
		return
	right.add_child(Ui.label(g2.name if owned2 else "???", 24, rc if owned2 else Color(0.6, 0.6, 0.65)))
	right.add_child(Ui.label("%s   %s weapon" % [g2.rarity.to_upper(), g2.type.to_upper()], 14, rc))
	var inf := Ui.label(g2.get("info", "") if owned2 else "Buy it to find out what it does!", 15)
	inf.autowrap_mode = TextServer.AUTOWRAP_WORD
	inf.custom_minimum_size.x = 380
	right.add_child(inf)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	right.add_child(row)
	if owned2:
		var p := Ui.button("PRIMARY" + ("  (A)" if Pad.using_pad else ""), _equip.bind("primary", id), 18, 150.0)
		p.disabled = Profile.data.primary == id
		p.visible = not Pad.using_pad   # a controller has A / X
		row.add_child(p)
		var s := Ui.button("SECONDARY" + ("  (X)" if Pad.using_pad else ""), _equip.bind("secondary", id), 18, 150.0)
		s.disabled = Profile.data.secondary == id
		s.visible = not Pad.using_pad
		row.add_child(s)
		row.add_child(_details_button(_open_detail_gun.bind(id)))
		if Profile.data.secondary != "" and not Pad.using_pad:   # a controller: X on the secondary gun removes it
			var rm := Ui.button("REMOVE SECONDARY", _equip.bind("secondary", ""), 14, 180.0)
			rm.custom_minimum_size.y = 40.0
			rm.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			right.add_child(rm)
		if Weapons.uses_cores(id):
			# a super weapon's ammo: nuke cores (Weapons.CORE_*), cheap and shared by both players
			var crow := HBoxContainer.new()
			crow.add_theme_constant_override("separation", 10)
			right.add_child(crow)
			crow.add_child(Ui.label("NUKE CORES: %d" % int(Profile.data.cores), 18, Color("7dff6a")))
			var bc := Ui.button("BUY %d FOR %d GOLD" % [Weapons.CORE_PACK, Weapons.CORE_PRICE], _buy_cores, 16, 220.0)
			bc.custom_minimum_size.y = 44.0
			bc.disabled = Profile.data.gold < Weapons.CORE_PRICE
			crow.add_child(bc)
			var ci := Ui.label("One core a shot. +%d for every stage you clear. No cores = a smaller blast." % Weapons.CORE_STAGE,
				13, Color("c0c4cc"))
			ci.autowrap_mode = TextServer.AUTOWRAP_WORD
			ci.custom_minimum_size.x = 380
			right.add_child(ci)
	else:
		# Mythical guns are for sale too, so the player can save up for one
		var c: Array = Weapons.buy_cost(id)
		right.add_child(Ui.label("%d GOLD   %d IRON   %d TITANIUM" % [c[0], c[1], c[2]], 18, Color("ffe066")))
		var buy := Ui.button("BUY", _buy_gun.bind(id), 22, 150.0)
		buy.disabled = not Profile.can_afford(c)
		row.add_child(buy)
		row.add_child(_details_button(_open_detail_gun.bind(id)))
		if buy.disabled:
			var need := []
			for i in 3:
				var have: int = Profile.data[["gold", "iron", "titanium"][i]]
				if have < c[i]:
					need.append("%d %s" % [c[i] - have, ["GOLD", "IRON", "TITANIUM"][i]])
			right.add_child(Ui.label("You need " + ", ".join(need) + " more.", 14, Color("c0c4cc")))
	if Pad.using_pad:
		var x_text := "remove secondary" if (armoury_pick == Profile.data.secondary) else "secondary"
		_set_top_hints([["A", "primary"], ["X", x_text], ["Y", "details"], ["B", "back"]])


## A small picture + name of the gun in a slot (the right-hand card).
func _gun_slot_card(parent: Control, title: String, id: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	if id != "":
		var icon := GunIcon.new()
		icon.gun = id
		icon.custom_minimum_size = Vector2(110, 50)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
	else:
		var sp := Control.new()
		sp.custom_minimum_size = Vector2(110, 50)
		row.add_child(sp)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(v)
	v.add_child(Ui.label(title, 12, Color("c0c4cc")))
	var nr := HBoxContainer.new()
	nr.add_theme_constant_override("separation", 10)
	v.add_child(nr)
	if id != "":
		var gd: Dictionary = Weapons.GUNS[id]
		nr.add_child(Ui.label(gd.name, 19, Weapons.RARITY_COLOR[gd.rarity]))
		nr.add_child(_rarity_chip(gd.rarity, 11))
		var gi := Ui.label(gd.get("info", ""), 12, Color("c0c4cc"))
		gi.autowrap_mode = TextServer.AUTOWRAP_WORD
		gi.custom_minimum_size.x = 380
		v.add_child(gi)
	else:
		nr.add_child(Ui.label("(none)", 19))


func _details_button(on_press: Callable) -> Button:
	var b := Ui.button("DETAILS" + ("  (Y)" if Pad.using_pad else ""), on_press, 18, 150.0)
	b.custom_minimum_size.y = 46.0
	b.visible = not Pad.using_pad   # a controller has Y for this
	return b


## Is the Y detail overview open?
func _detail_open() -> bool:
	return popup != null and is_instance_valid(popup) and popup.has_meta("detail")


## The Y detail overview: a pop-up over the dimmed screen. buttons = [text, callable] pairs; DONE is added.
func _detail_popup(title: String, box: Control, buttons: Array) -> void:
	_close_popup()
	var all := buttons.duplicate()
	all.append(["DONE", _close_detail])
	popup = Ui.panel(title, [], all, [box])
	popup.set_meta("detail", true)
	_badge_buttons(popup)
	add_child(popup)


func _close_detail() -> void:
	_close_popup()
	_refocus_tile.call_deferred()


func _refocus_tile() -> void:
	if not Pad.using_pad:
		return
	var id: String = hangar_pick if hangar_on else (melee_pick if armoury_tab == "melee" else (ammo_pick if armoury_tab == "ammo" else armoury_pick))
	var d: Dictionary = hangar_btns if hangar_on else armoury_btns
	if d.has(id) and is_instance_valid(d[id]):
		d[id].grab_focus()


## Close the pop-up, then run an action (the screen is rebuilt by the action).
func _detail_do(act: Callable) -> void:
	_close_popup()
	act.call()
	_refocus_tile.call_deferred()


func _open_detail_gun(id: String, pid: int = 0) -> void:
	var g: Dictionary = Weapons.GUNS[id]
	var owned: bool = id in Profile.data.weapons
	var for_sale: bool = not owned and not Weapons.buy_cost(id).is_empty()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var buttons := []
	if not (owned or for_sale):
		box.add_child(Ui.label("???", 28, Color(0.6, 0.6, 0.65)))
		box.add_child(_mystery_icon(id))
		box.add_child(Ui.label("A %s %s weapon. Find it in a loot box!" % [g.rarity.to_lower(), g.type], 20))
		_detail_popup("UNKNOWN GUN", box, buttons)
		return
	var icon := GunIcon.new()
	icon.gun = id
	icon.owned = owned
	icon.custom_minimum_size = Vector2(420, 130)
	box.add_child(icon)
	var rc: Color = Weapons.RARITY_COLOR[g.rarity]
	var rl := Ui.label("%s   %s weapon" % [g.rarity.to_upper(), g.type.to_upper()], 18, rc)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(rl)
	if owned:
		var inf := Ui.label(g.get("info", ""), 20)
		inf.autowrap_mode = TextServer.AUTOWRAP_WORD
		inf.custom_minimum_size.x = 520
		box.add_child(inf)
		box.add_child(_stat_bar("FIRE RATE", 0.1 / g.rate, ""))
		box.add_child(_stat_bar("HEAT", g.heat / 40.0, ""))
	else:
		box.add_child(Ui.label("Buy it to find out what it does!", 20))
	if owned:
		buttons.append(["PRIMARY" + ("  (A)" if Pad.using_pad else ""), _detail_do.bind(_equip_pid.bind(pid, "primary", id))])
		if Profile.guns_for(pid)[1] == id:
			buttons.append(["REMOVE SECONDARY" + ("  (X)" if Pad.using_pad else ""), _detail_do.bind(_equip_pid.bind(pid, "secondary", ""))])
		else:
			buttons.append(["SECONDARY" + ("  (X)" if Pad.using_pad else ""), _detail_do.bind(_equip_pid.bind(pid, "secondary", id))])
	else:
		var c: Array = Weapons.buy_cost(id)
		box.add_child(Ui.label("%d GOLD   %d IRON   %d TITANIUM" % [c[0], c[1], c[2]], 20, Color("ffe066")))
		if Profile.can_afford(c):
			buttons.append(["BUY" + ("  (X)" if Pad.using_pad else ""), _detail_do.bind(_buy_gun.bind(id))])
	_detail_popup(g.name if owned else "UNKNOWN GUN", box, buttons)


## A dark silhouette of a weapon you do not own yet, for the details pop-up.
func _mystery_icon(id: String) -> Control:
	var icon := GunIcon.new()
	icon.gun = id
	icon.owned = false
	icon.custom_minimum_size = Vector2(420, 130)
	return icon


func _buy_cores() -> void:
	_buy_ammo("cores")


func _buy_ammo(id: String) -> void:
	if Profile.buy_ammo(id):
		Audio.play("buy")
		show_armoury()


## The AMMO tab: one tile per kind of ammo in Weapons.AMMO, laid out like the guns tab.
## To add an ammo type, add a row to Weapons.AMMO; nothing here changes.
func _show_ammo_armoury(left: VBoxContainer, h: HBoxContainer) -> void:
	if not Weapons.AMMO.has(ammo_pick):
		ammo_pick = Weapons.AMMO.keys()[0]
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	left.add_child(grid)
	for id in Weapons.AMMO:
		var a: Dictionary = Weapons.AMMO[id]
		var usable := Profile.ammo_usable(id)
		var col := Color(a.color) if usable else Color(0.5, 0.5, 0.55)
		var b := Ui.button("", _ammo_press.bind(id), 12, 104.0)
		b.set_meta("ammo", id)
		b.focus_entered.connect(_ammo_focus.bind(id))
		armoury_btns[id] = b
		b.custom_minimum_size = Vector2(104, 86)
		var cnt := Ui.label("x %d" % Profile.ammo_count(id), 24, col)
		cnt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cnt.offset_bottom = -22.0
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cnt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(cnt)
		var n := Ui.label(a.name, 10, col)
		n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		n.offset_top = -22.0
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.clip_text = true
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(n)
		grid.add_child(b)
	_armoury_nav(grid)
	left.add_child(Ui.label("Ammo for your super weapons. Every other gun never runs out.", 16))
	armoury_right = VBoxContainer.new()
	armoury_right.add_theme_constant_override("separation", 8)
	armoury_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side_panel(h, armoury_right, 240.0)
	_pad_start(ammo_pick)
	_ammo_details()


func _ammo_focus(id: String) -> void:
	if id != ammo_pick:
		ammo_pick = id
		_ammo_details()


## A tap shows the ammo; A on a controller buys a pack.
func _ammo_press(id: String) -> void:
	ammo_pick = id
	if Pad.using_pad:
		_buy_ammo(id)
	else:
		_ammo_details()


func _ammo_details() -> void:
	var right := armoury_right
	if right == null or not is_instance_valid(right) or not Weapons.AMMO.has(ammo_pick):
		return
	for c in right.get_children():
		right.remove_child(c)
		c.queue_free()
	var a: Dictionary = Weapons.AMMO[ammo_pick]
	var col := Color(a.color)
	right.add_child(Ui.label(a.name, 24, col))
	right.add_child(Ui.label("YOU HAVE %d" % Profile.ammo_count(ammo_pick), 16, Color("ffe066")))
	var inf := Ui.label(a.info, 15)
	inf.autowrap_mode = TextServer.AUTOWRAP_WORD
	inf.custom_minimum_size.x = 380
	right.add_child(inf)
	if not Profile.ammo_usable(ammo_pick):
		right.add_child(Ui.label("Needs the %s." % a.gun, 15, Color("c0c4cc")))
	else:
		var price: int = a.price
		var buy := Ui.button("BUY %d FOR %d GOLD" % [a.pack, price] + ("  (A)" if Pad.using_pad else ""), _buy_ammo.bind(ammo_pick), 18, 260.0)
		buy.custom_minimum_size.y = 46.0
		buy.disabled = Profile.data.gold < price
		right.add_child(buy)
		_badge_buttons(right)
		if buy.disabled:
			right.add_child(Ui.label("You need %d more GOLD." % (price - int(Profile.data.gold)), 14, Color("c0c4cc")))
	if Pad.using_pad:
		_set_top_hints([["A", "buy"], ["LB", "tabs"], ["B", "back"]])


func _buy_gun(id: String) -> void:
	if Profile.buy_gun(id):
		Audio.play("buy")
		Profile.equip("primary", id)
		show_armoury()
		_popup("NEW MYTHICAL GUN!", [Weapons.GUNS[id].name + " is yours, and it is your PRIMARY gun now."],
			[["AWESOME!", _close_popup]])


## The one-time gift for saves from before the Mythical meter: pick a Mythical gun you
## don't have yet. Shown on the home screen (after the daily reward, if there is one).
func _check_gift() -> void:
	var choices := Profile.gift_choices()
	if choices.is_empty():
		return
	var buttons := []
	for id in choices:
		buttons.append([Weapons.GUNS[id].name, _claim_gift.bind(id)])
	_popup("A GIFT FOR YOU!", ["Mythical guns are now easier to get.", "To say sorry for the wait, pick one to keep for ever:"], buttons)


func _claim_gift(id: String) -> void:
	Profile.claim_gift(id)
	Audio.play("reward")
	_close_popup()
	show_home()
	_popup("NEW MYTHICAL GUN!", [Weapons.GUNS[id].name + " is yours, and it is your PRIMARY gun now.",
		"Every loot box fills the MYTHICAL METER, and you can buy Mythical guns in the ARMOURY."],
		[["AWESOME!", _close_popup]])


## Box height for an armoury grid so every row (and the line under it) fits the screen.
func _armoury_tile_h(count: int, cols: int, max_h: float) -> float:
	var rows := ceili(float(count) / cols)
	var avail: float = get_viewport_rect().size.y - 40.0 - 64.0 - 40.0 - 40.0 - 12.0 - 8.0   # margins, BACK, tabs, caption, gaps
	if header != null and header.visible:
		avail -= header.size.y if header.size.y > 0.0 else 84.0
	return clampf((avail - 6.0 * (rows - 1)) / rows, 52.0, max_h)


## Focus order: BACK on top, down to the GUNS tab, left / right between GUNS and MELEE,
## down from a tab into the grid, up from the top row to the current tab.
func _armoury_nav(grid: GridContainer) -> void:
	if armoury_tabs.size() < 2 or grid.get_child_count() == 0:
		return
	var cur: Button = armoury_tabs[maxi(ARMOURY_TABS.find(armoury_tab), 0)]
	if armoury_back != null:
		armoury_back.focus_neighbor_bottom = armoury_back.get_path_to(armoury_tabs[0])
	for i in armoury_tabs.size():
		var t: Button = armoury_tabs[i]
		if armoury_back != null:
			t.focus_neighbor_top = t.get_path_to(armoury_back)
		t.focus_neighbor_bottom = t.get_path_to(grid.get_child(0))
		if i > 0:
			t.focus_neighbor_left = t.get_path_to(armoury_tabs[i - 1])
		if i < armoury_tabs.size() - 1:
			t.focus_neighbor_right = t.get_path_to(armoury_tabs[i + 1])
	# every tile gets explicit neighbours (like the garage grid), so right / left move along the row
	var n := grid.get_child_count()
	var cols := grid.columns
	for i in n:
		var b: Control = grid.get_child(i)
		var row_start := (i / cols) * cols
		var row_end := mini(row_start + cols, n) - 1
		var l := i - 1 if i > row_start else row_end
		var r := i + 1 if i < row_end else row_start
		if l != i:
			b.focus_neighbor_left = b.get_path_to(grid.get_child(l))
			b.focus_neighbor_right = b.get_path_to(grid.get_child(r))
		if i >= cols:
			b.focus_neighbor_top = b.get_path_to(grid.get_child(i - cols))
		if i + cols < n:
			b.focus_neighbor_bottom = b.get_path_to(grid.get_child(i + cols))
		elif i + cols >= n and i / cols < (n - 1) / cols:
			b.focus_neighbor_bottom = b.get_path_to(grid.get_child(n - 1))   # a short last row: down goes to its last tile
	for i in mini(grid.columns, grid.get_child_count()):
		var b: Control = grid.get_child(i)
		b.focus_neighbor_top = b.get_path_to(cur)   # the top row goes up to the current tab


## The controller highlight starts on this tile of the armoury (and returns to it after a rebuild).
func _pad_start(id: String) -> void:
	if not armoury_btns.has(id):
		return
	armoury_btns[id].set_meta("pad_first", true)
	if Pad.using_pad:
		armoury_btns[id].grab_focus.call_deferred()


## The highlight moved onto a gun: show it on the right (the grid is not rebuilt, so focus stays put).
func _gun_focus(id: String) -> void:
	if id != armoury_pick:
		armoury_pick = id
		_armoury_details()


## A on a gun you own = PRIMARY (X = SECONDARY, see _input). A tap only shows it (the buttons set it).
func _gun_press(id: String) -> void:
	armoury_pick = id
	if not (id in Profile.data.weapons):
		_open_detail_gun(id)   # a gun you do not have: straight to the details (BUY if it is for sale)
	elif Pad.using_pad:
		Profile.equip("primary", id)
		show_armoury()
	else:
		_armoury_details()


func _melee_focus(id: String) -> void:
	if id != melee_pick:
		melee_pick = id
		_melee_details()


## A on a melee weapon you own equips it. A tap only shows it.
func _melee_press(id: String) -> void:
	melee_pick = id
	if not (id in Profile.data.melee_owned):
		_open_detail_melee(id)   # one you do not have: straight to the (mystery) details
	elif Pad.using_pad:
		Profile.equip("melee", id)
		show_armoury()
	else:
		_melee_details()

## The MELEE tab: collectable melee weapons. The equipped one replaces the bare fists
## for the ATTACK combo.
func _show_melee_armoury(left: VBoxContainer, h: HBoxContainer) -> void:
	if melee_pick == "":
		melee_pick = Profile.data.melee if Profile.data.melee != "" else Weapons.MELEE_LOOT[0]
	var grid := GridContainer.new()
	grid.columns = 5
	var tile_h := _armoury_tile_h(Weapons.MELEE_LOOT.size(), 5, 96.0)
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	left.add_child(grid)
	for id in Weapons.MELEE_LOOT:
		var w: Dictionary = Weapons.MELEE[id]
		var owned: bool = id in Profile.data.melee_owned
		var b := Ui.button("", _melee_press.bind(id), 12, 112.0)
		b.set_meta("melee", id)
		b.focus_entered.connect(_melee_focus.bind(id))
		armoury_btns[id] = b
		b.custom_minimum_size = Vector2(112, tile_h)
		if Profile.data.players == 2 and id == Profile.melee_for(1) and id != Profile.data.melee:
			b.add_theme_stylebox_override("normal", Ui._box(Color("1f4a5a"), TEAM_COLORS[1]))
		if id == Profile.data.melee:
			b.add_theme_stylebox_override("normal", Ui._box(Color("5a4a2a"), Color("ffe066")))
		var icon := GunIcon.new()
		icon.gun = id
		icon.owned = owned
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.offset_bottom = -22.0
		b.add_child(icon)
		var tag2 := ("[E] " if id == Profile.data.melee else "") + ("[P2] " if (Profile.data.players == 2 and id == Profile.melee_for(1)) else "")
		var n := Ui.label(tag2 + (w.name if owned else "???"), 10,
			Weapons.RARITY_COLOR[w.rarity] if owned else Color(0.5, 0.5, 0.55))
		n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		n.offset_top = -22.0
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.clip_text = true
		b.add_child(n)
		grid.add_child(b)
	_armoury_nav(grid)
	var have_m: int = Profile.data.melee_owned.size()
	var all_m: int = Weapons.MELEE_LOOT.size()
	left.add_child(Ui.label("%d / %d melee weapons collected.%s" % [have_m, all_m, "" if have_m >= all_m else " Get more from LOOT BOXES."], 16))

	armoury_right = VBoxContainer.new()
	armoury_right.add_theme_constant_override("separation", 8)
	armoury_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side_panel(h, armoury_right, _panel_h("melee"))
	if Profile.data.players == 2:
		if not armoury_btns.has(p2_melee_pick):
			p2_melee_pick = Profile.melee_for(1) if Profile.melee_for(1) != "" else Weapons.MELEE_LOOT[0]
		_p2_gun_ring(p2_melee_pick)
	_pad_start(melee_pick)
	_melee_details()


func _melee_details() -> void:
	var right := armoury_right
	if right == null or not is_instance_valid(right):
		return
	for c in right.get_children():
		right.remove_child(c)
		c.queue_free()
	var two: bool = Profile.data.players == 2
	for pid in (2 if two else 1):
		right.add_child(Ui.label(("PLAYER %d" % (pid + 1) + "") if two else "YOUR MELEE WEAPON", 22, TEAM_COLORS[pid] if two else Color("ffe066")))
		var cur: String = Profile.melee_for(pid)
		var crow := HBoxContainer.new()
		crow.add_theme_constant_override("separation", 10)
		right.add_child(crow)
		if cur != "":
			var icon := GunIcon.new()
			icon.gun = cur
			icon.custom_minimum_size = Vector2(220, 120)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			crow.add_child(icon)
		else:
			var sp := Control.new()
			sp.custom_minimum_size = Vector2(220, 120)
			crow.add_child(sp)
		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		crow.add_child(cv)
		var nr := HBoxContainer.new()
		nr.add_theme_constant_override("separation", 10)
		cv.add_child(nr)
		if cur != "":
			var mw: Dictionary = Weapons.MELEE[cur]
			nr.add_child(Ui.label(mw.name, 22, Weapons.RARITY_COLOR[mw.rarity]))
			nr.add_child(_rarity_chip(mw.rarity, 12))
			var mi := Ui.label(mw.info, 13, Color("c0c4cc"))
			mi.autowrap_mode = TextServer.AUTOWRAP_WORD
			mi.custom_minimum_size.x = 340
			cv.add_child(mi)
		else:
			nr.add_child(Ui.label("FISTS", 22))
			cv.add_child(Ui.label("Your mech's own punches.", 13, Color("c0c4cc")))
	if Pad.using_pad:   # the X button icon instead of "J / X"
		var ar := HBoxContainer.new()
		ar.add_theme_constant_override("separation", 6)
		ar.add_child(Ui.label("ATTACK", 13, Color("c0c4cc")))
		ar.add_child(Ui.ButtonBadge.new("X", 20.0))
		ar.add_child(Ui.label("swings it in a 3-hit combo.", 13, Color("c0c4cc")))
		right.add_child(ar)
	else:
		right.add_child(Ui.label("ATTACK (or J / X) swings it in a 3-hit combo.", 13, Color("c0c4cc")))
	if Pad.using_pad:   # a controller: Y shows the details, so no description block here
		_set_top_hints([["A", "equip"], ["Y", "details"], ["B", "back"]])
		return
	right.add_child(HSeparator.new())
	var w2: Dictionary = Weapons.MELEE[melee_pick]
	var owned2: bool = melee_pick in Profile.data.melee_owned
	if not owned2:
		right.add_child(Ui.label("???", 24, Color(0.6, 0.6, 0.65)))
		right.add_child(Ui.label("A %s melee weapon. Find it in a loot box!" % w2.rarity.to_lower(), 16))
		right.add_child(_details_button(_open_detail_melee.bind(melee_pick)))
		return
	right.add_child(Ui.label(w2.name, 24, Weapons.RARITY_COLOR[w2.rarity]))
	right.add_child(Ui.label("%s   MELEE weapon" % w2.rarity.to_upper(), 14, Weapons.RARITY_COLOR[w2.rarity]))
	var inf := Ui.label(w2.info, 15)
	inf.autowrap_mode = TextServer.AUTOWRAP_WORD
	inf.custom_minimum_size.x = 380
	right.add_child(inf)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	right.add_child(row)
	var e := Ui.button("EQUIP" + ("  (A)" if Pad.using_pad else ""), func(): Profile.equip("melee", melee_pick); show_armoury(), 18, 150.0)
	e.disabled = Profile.data.melee == melee_pick
	e.visible = not Pad.using_pad
	row.add_child(e)
	row.add_child(_details_button(_open_detail_melee.bind(melee_pick)))
	if Profile.data.melee != "":
		var fb := Ui.button("USE FISTS", func(): Profile.equip("melee", ""); show_armoury(), 14, 150.0)
		fb.custom_minimum_size.y = 40.0
		fb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		right.add_child(fb)
	if Pad.using_pad:
		_set_top_hints([["A", "equip"], ["Y", "details"], ["B", "back"]])


func _open_detail_melee(id: String, pid: int = 0) -> void:
	var w: Dictionary = Weapons.MELEE[id]
	var owned: bool = id in Profile.data.melee_owned
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var buttons := []
	if not owned:
		box.add_child(_mystery_icon(id))
		box.add_child(Ui.label("???", 28, Color(0.6, 0.6, 0.65)))
		box.add_child(Ui.label("A %s melee weapon. Find it in a loot box!" % w.rarity.to_lower(), 20))
		_detail_popup("UNKNOWN WEAPON", box, buttons)
		return
	var icon := GunIcon.new()
	icon.gun = id
	icon.custom_minimum_size = Vector2(420, 130)
	box.add_child(icon)
	var rl := Ui.label("%s   MELEE weapon" % w.rarity.to_upper(), 18, Weapons.RARITY_COLOR[w.rarity])
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(rl)
	var inf := Ui.label(w.info, 20)
	inf.autowrap_mode = TextServer.AUTOWRAP_WORD
	inf.custom_minimum_size.x = 520
	box.add_child(inf)
	box.add_child(_stat_bar("POWER", (w.damage + 1) / 5.0, ""))
	box.add_child(_stat_bar("REACH", w.reach / 120.0, ""))
	box.add_child(_stat_bar("SPEED", w.speed / 1.2, ""))
	if Profile.melee_for(pid) != id:
		buttons.append(["EQUIP" + ("  (A)" if Pad.using_pad else ""), _detail_do.bind(func(): Profile.equip_melee_for(pid, id); show_armoury())])
	_detail_popup(w.name, box, buttons)


func _equip_pid(pid: int, slot: String, id: String) -> void:
	Profile.equip_for(pid, slot, id)
	show_armoury()


func _equip(slot: String, id: String) -> void:
	Profile.equip(slot, id)
	show_armoury()


# ---------------------------------------------------------------- loot boxes

const MAX_CHESTS_SHOWN := 8

## The loot box room: one treasure chest for each box you own. Tap one (or pick it
## with the controller and press A) to open it (chest_opening.gd).
func show_loot() -> void:
	_clear()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	content.add_child(v)
	_back_row(v)
	var n: int = Profile.data.loot_boxes
	v.add_child(Ui.label("LOOT BOXES", 30, Color("ffe066")))
	if n <= 0:
		v.add_child(Ui.label("No loot boxes right now. Win them by clearing stages, from daily rewards, and from big robots.", 20))
	else:
		var lr := HBoxContainer.new()
		lr.add_theme_constant_override("separation", 12)
		lr.add_child(Ui.label("You have %d! %s" % [n, "" if Pad.using_pad else "Tap a chest to open it."], 22))
		if Pad.using_pad:
			lr.add_child(Ui.pad_hints([["A", "open a chest"]], 28.0, 20))
		v.add_child(lr)
	v.add_child(Ui.label("Each one holds a gun to keep for ever. If you already have it, it turns into iron.", 16, Color("c0c4cc")))
	if Profile.data.lucky_boxes > 0:
		v.add_child(Ui.label("%d of them are LUCKY boxes from hard mode: better odds of a Rare or Legendary!" % Profile.data.lucky_boxes, 18, Color("ffb030")))
	v.add_child(_mythic_meter())
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 16)
	row.add_theme_constant_override("v_separation", 8)
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	var clear := StyleBoxEmpty.new()
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(1, 1, 1, 0.08)
	hover.set_corner_radius_all(14)
	for i in mini(n, MAX_CHESTS_SHOWN):
		var b := Ui.button("", _open_box, 26, 170.0)
		b.custom_minimum_size = Vector2(170, 170)
		b.add_theme_stylebox_override("normal", clear)
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_stylebox_override("pressed", hover)
		var c := ChestOpening.ChestView.new()
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.zoom = 1.0
		c.phase = i * 1.3
		c.glow = 0.25
		b.add_child(c)
		row.add_child(b)
	if n > MAX_CHESTS_SHOWN:
		var more := Ui.label("+%d MORE" % (n - MAX_CHESTS_SHOWN), 30, Color("ffe066"))
		more.custom_minimum_size = Vector2(170, 170)
		more.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(more)


## The MYTHICAL METER: a pink bar that fills with every box opened; when it is full the
## box is a Mythical gun the player doesn't have yet (Weapons.PITY_BOXES, Profile.boxes_to_mythic).
func _mythic_meter() -> Control:
	var pink: Color = Weapons.RARITY_COLOR["Mythical"]
	var left := Profile.boxes_to_mythic()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	if left == 0:
		h.add_child(Ui.label("MYTHICAL METER: you have every Mythical gun. Amazing!", 20, pink))
		return h
	h.add_child(Ui.label("MYTHICAL METER", 20, pink))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(320, 26)
	bar.max_value = Weapons.PITY_BOXES
	bar.value = Weapons.PITY_BOXES - left
	bar.show_percentage = false
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = pink
	fill.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("fill", fill)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.15, 0.08, 0.18)
	back.border_color = pink
	back.set_border_width_all(2)
	back.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", back)
	h.add_child(bar)
	var text := "THE NEXT BOX IS A NEW MYTHICAL GUN!" if left == 1 else "A new Mythical gun in %d boxes!" % left
	h.add_child(Ui.label(text, 20, pink if left == 1 else Color.WHITE))
	return h


## Open one box: the gun is picked and saved straight away, then the show plays.
func _open_box() -> void:
	if popup != null and is_instance_valid(popup):
		_close_popup()
	var result := Profile.open_loot_box()
	if result.is_empty():
		return
	_refresh_header()
	var icon := GunIcon.new()
	icon.gun = result.weapon
	var opening := ChestOpening.new()
	opening.setup(result, icon, Profile.data.loot_boxes)
	opening.chosen.connect(func(what: String):
		match what:
			"next":
				_open_box()
				return
			"equip":
				Profile.equip("melee" if result.get("melee", false) else "primary", result.weapon)
		_close_popup()
		show_loot())
	add_child(opening)
	content.visible = false
	popup = opening


# ---------------------------------------------------------------- codes

func show_codes() -> void:
	_clear()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	content.add_child(v)
	_back_row(v)
	v.add_child(Ui.label("CODES", 30, Color("ffe066")))
	v.add_child(Ui.label("Know a secret code? Type it here. (Hint: try a mech's name!)", 20))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	code_edit = LineEdit.new()
	code_edit.custom_minimum_size = Vector2(420, 64)
	code_edit.add_theme_font_size_override("font_size", 30)
	code_edit.placeholder_text = "TYPE A CODE"
	code_edit.max_length = 20
	code_edit.text_submitted.connect(func(_t): _redeem())
	row.add_child(code_edit)
	row.add_child(Ui.button("ENTER", _redeem, 28, 160.0))
	code_msg = Ui.label("", 24, Color("ffe066"))
	v.add_child(code_msg)


func _redeem() -> void:
	code_msg.text = Profile.redeem_code(code_edit.text)
	Audio.play("unlock" if code_msg.text.begins_with("UNLOCKED") else "error")
	code_edit.text = ""
	_refresh_header()


# ---------------------------------------------------------------- daily reward

func _show_daily() -> void:
	var r: Dictionary = Profile.daily_waiting()
	var day: int = 1 if Profile.data.daily_last != Profile.today() - 1 else Profile.data.daily_streak + 1
	_popup("DAILY REWARD", ["Day %d of your streak!" % day, _reward_text(r), "Come back tomorrow for more. Days 3 and 7 give titanium!"],
		[["CLAIM!", _claim_daily]])


func _claim_daily() -> void:
	Profile.claim_daily()
	Audio.play("reward")
	_close_popup()
	show_home()
	_check_gift()


func _reward_text(r: Dictionary) -> String:
	var parts := []
	for k in r:
		parts.append("+%d %s" % [r[k], k.replace("_", " ").to_upper()])
	return "  ".join(parts)


# ---------------------------------------------------------------- settings

func show_sound() -> void:
	_close_popup()
	popup = Ui.settings_panel(_close_popup)
	add_child(popup)


# ---------------------------------------------------------------- pop-ups

func _popup(title: String, lines: Array, buttons: Array) -> void:
	_close_popup()
	popup = Ui.panel(title, lines, buttons)
	add_child(popup)


func _close_popup() -> void:
	if popup != null and is_instance_valid(popup):
		popup.queue_free()
	popup = null
	_refresh_header()


# ---------------------------------------------------------------- survival arena

## The SURVIVAL ARENA pop-up: what it is, the high scores, 1 or 2 players, START.
func show_survival() -> void:
	var two: bool = Profile.data.players == 2
	var lines := ["Endless waves of robots on one screen. They get tougher every wave,",
		"and every %d waves a boss turns up. How long can you last?" % Main.SV_BOSS_EVERY, "",
		"HIGH SCORES (%s)" % ("2 PLAYERS" if two else "1 PLAYER")]
	var table: Array = Profile.survival_scores(2 if two else 1)
	if table.is_empty():
		lines.append("No scores yet. Be the first!")
	for i in table.size():
		var row: Dictionary = table[i]
		lines.append("%d.  %d   wave %d   %s" % [i + 1, int(row.score), int(row.wave), row.mech])
	_popup("SURVIVAL ARENA", lines, [["START", _start_survival],
		["2 PLAYERS" if two else "1 PLAYER", _toggle_survival_players], ["< BACK", _close_popup]])


func _toggle_survival_players() -> void:
	Profile.set_players(1 if Profile.data.players == 2 else 2)
	show_home()   # the home screen's Hangar button follows the 1 / 2 player choice
	show_survival()


## Start a run on a random street from the stages played so far (a different backdrop each time).
func _start_survival() -> void:
	Profile.survival = true
	Profile.current_stage = randi() % clampi(Profile.data.stages_unlocked, 1, Stages.count())
	Profile.save_game()
	get_tree().change_scene_to_file("res://main.tscn")


# ---------------------------------------------------------------- PvP arena

## The PVP ARENA pop-up (main.gd "PvP arena"): what it is, who plays with what, FIGHT. Everything adjustable (arena, rules,
## even match, names) lives under OPTIONS (user, 2026-12-19: four buttons fit the screen, six drew off to the right).
func show_pvp() -> void:
	var pads := Input.get_connected_joypads().size()
	var o: Dictionary = Profile.pvp_opts()
	var even: bool = Profile.data.get("pvp_even", true)
	var rules: String = Profile.PVP_MODE_NAMES[o.mode]
	if o.dmg != 100:
		rules += ",  %d%% damage" % o.dmg
	if o.twist != "none":
		rules += ",  " + Profile.PVP_TWIST_NAMES[o.twist]
	if even:
		rules += ",  even match"
	var lines := ["Two mechs, one arena: battle each other!  Best of %d rounds." % (o.wins * 2 - 1),
		"Pick each player's mech and guns in the TEAM HANGAR.", "",
		"ARENA: " + Profile.PVP_ARENA_NAMES[o.arena], "RULES: " + rules, "(change them in OPTIONS)", "",
		"Controllers: one each" if pads >= 2 else "P1: keyboard or touch.  P2: the controller" if pads == 1
			else "Player 2 needs a controller: plug one in"]
	_popup("PVP ARENA", lines, [["FIGHT!", _start_pvp], ["OPTIONS", show_pvp_options], ["TEAM HANGAR", _pvp_hangar], ["< BACK", _close_popup]])


## PVP OPTIONS (user, 2026-12-16 and 2026-12-19): one scrolling list with the names, arena, best-of, round time, even match,
## and the PvP rules (damage %, mode, twist; main.gd "PvP variety"). Sliders and switches change the saved options at once;
## DONE (or B) saves them.
func show_pvp_options() -> void:
	var o: Dictionary = Profile.pvp_opts()
	var rows: Array = []
	for i in 2:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var nl := Ui.label("PLAYER %d NAME" % (i + 1), 24)
		nl.custom_minimum_size.x = Ui.ROW_LABEL_W
		row.add_child(nl)
		var edit := LineEdit.new()
		edit.custom_minimum_size = Vector2(300, 48)
		edit.add_theme_font_size_override("font_size", 24)
		edit.max_length = 12
		edit.text = o.p1 if i == 0 else o.p2
		edit.placeholder_text = "PLAYER %d" % (i + 1)
		edit.text_changed.connect(func(t: String): Profile.set_pvp_opt("p1" if i == 0 else "p2", t.to_upper()))
		row.add_child(edit)
		rows.append(Ui.with_help(row, "Type on a keyboard (up to 12 letters)." if i == 1 else ""))
	rows.append(Ui.choice_row("ARENA", Profile.PVP_ARENAS.map(func(a): return Profile.PVP_ARENA_NAMES[a]), Profile.PVP_ARENAS.find(o.arena),
		func(i: int): Profile.set_pvp_opt("arena", Profile.PVP_ARENAS[i]), "RANDOM picks a new arena every match."))
	rows.append(Ui.slider_row("BEST OF", 1.0, 3.0, 1.0, float(o.wins), func(v: float): return "%d ROUNDS" % (int(v) * 2 - 1),
		func(v: float): Profile.set_pvp_opt("wins", int(v))))
	rows.append(Ui.slider_row("ROUND TIME", 30.0, 300.0, 15.0, float(o.time), func(v: float): return "%d SEC" % int(v),
		func(v: float): Profile.set_pvp_opt("time", int(v))))
	rows.append(Ui.toggle_row("EVEN MATCH", Profile.data.get("pvp_even", true), func(on: bool): Profile.data.pvp_even = on,
		"ON: both mechs get the same health. OFF: every mech keeps its own."))
	rows.append(Ui.choice_row("MODE", Profile.PVP_MODES.map(func(m): return Profile.PVP_MODE_NAMES[m]), Profile.PVP_MODES.find(o.mode),
		func(i: int): Profile.set_pvp_opt("mode", Profile.PVP_MODES[i]),
		"DUEL: knock the other mech out.  ZONE CONTROL: hold the glowing zone (it moves) to score; first to %d." % Main.PVP_ZONE_TARGET))
	rows.append(Ui.slider_row("DAMAGE", float(Profile.PVP_DMG_RANGE.x), float(Profile.PVP_DMG_RANGE.y), 5.0, float(o.dmg),
		func(v: float): return "%d%%" % int(v), func(v: float): Profile.set_pvp_opt("dmg", int(v)),
		"What mechs do to each other. Lower = longer fights."))
	rows.append(Ui.choice_row("TWIST", Profile.PVP_TWISTS.map(func(t): return Profile.PVP_TWIST_NAMES[t]), Profile.PVP_TWISTS.find(o.twist),
		func(i: int): Profile.set_pvp_opt("twist", Profile.PVP_TWISTS[i]),
		"MOB FRENZY: robots charge in, smash the most.  LOW GRAVITY, TURBO.  RANDOM: a new twist each round."))
	rows.append(Ui.toggle_row("SANTA HATS", o.hats, func(on: bool): Profile.set_pvp_opt("hats", on),
		"ON: every mech wears a Santa hat. Just for Christmas fun."))
	_close_popup()
	var scroll_h := clampf(get_viewport_rect().size.y - 300.0, 280.0, 560.0)
	popup = Ui.scroll_panel("PVP OPTIONS", [], rows, [["DONE", _pvp_options_done]], scroll_h)
	add_child(popup)


func _pvp_options_done() -> void:
	Profile.save_game()
	show_pvp()


func _pvp_hangar() -> void:
	_close_popup()
	show_team_hangar()


func _start_pvp() -> void:
	Profile.pvp = true
	Profile.survival = false
	Profile.save_game()
	get_tree().change_scene_to_file("res://main.tscn")


# ---------------------------------------------------------------- the Evolution Quest

## DREADFERNO'S EVOLUTION QUEST (stages.gd QUEST_*): five trials, one after the other, played
## only as Dreadferno, ending in the Riftborn Evolution Chamber where it evolves into
## DREADBLAZE. This screen shows the progress (a track of 5 blocks, a card per trial: DONE,
## NEXT or LOCKED, the guardian, a tip) and starts a trial, from its saved checkpoint if it
## has one. Reached from the home screen and from Dreadferno / Dreadblaze in the Hangar.
var evo_pick := -1   # the trial card picked (0-4)
var evo_from_map := false   # opened from the world map's Evolution Chamber pin (BACK goes to the map)


## The world map's Evolution Chamber pin was played: the quest screen, whose BACK returns to the map.
func _open_evolution_from_map() -> void:
	show_evolution()
	evo_from_map = true


## BACK on the quest screen: to the map (on the chamber's pin) if it came from there, else home.
func _evolution_back() -> void:
	if not evo_from_map:
		show_home()
		return
	show_stages()
	map_view.select("evo", false)
	_focus_pick()


func show_evolution() -> void:
	_clear()
	var done := Profile.quest_next()
	if evo_pick < 0 or evo_pick > done or evo_pick >= Stages.QUEST_TRIALS:
		evo_pick = mini(done, Stages.QUEST_TRIALS - 1)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	content.add_child(h)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 8)
	h.add_child(left)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	left.add_child(top)
	var back := Ui.button("< BACK", _evolution_back, 22, 160.0)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(back)
	top.add_child(Ui.label("DREADFERNO'S EVOLUTION QUEST", 30, Color("ff9a3a")))
	var about := Ui.label("Five tough trials through the rifts, played as Dreadferno. Beat each GUARDIAN to reach the "
		+ "RIFTBORN EVOLUTION CHAMBER, where Dreadferno EVOLVES! Every trial has %d checkpoints that are saved." % Stages.QUEST_CHECKPOINTS.size(), 16)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD
	about.custom_minimum_size.x = 820
	left.add_child(about)
	var track_row := HBoxContainer.new()
	track_row.add_theme_constant_override("separation", 14)
	left.add_child(track_row)
	track_row.add_child(Ui.label("EVOLUTION  %d / %d" % [done, Stages.QUEST_TRIALS], 20, Color("ffd84a")))
	track_row.add_child(Main.quest_track(done))
	if not Profile.quest_open():
		var lock := Ui.label("LOCKED: recruit DREADFERNO in the Hangar first (clear THE LOST TEMPLE to find the rift).", 20, Color("ff8a7a"))
		lock.autowrap_mode = TextServer.AUTOWRAP_WORD
		lock.custom_minimum_size.x = 820
		left.add_child(lock)
	# a card for each trial
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 8)
	left.add_child(cards)
	var bosses: Dictionary = load("res://scripts/boss.gd").BOSSES
	for i in Stages.QUEST_TRIALS:
		var st: Dictionary = Stages.STAGES[Stages.QUEST_FIRST + i]
		var status := "DONE" if i < done else ("NEXT" if i == done else "LOCKED")
		var b := Ui.button("", _pick_trial.bind(i), 14, 160.0)
		b.custom_minimum_size = Vector2(160, 118)
		b.disabled = i > done or not Profile.quest_open()
		if i == evo_pick:
			b.add_theme_stylebox_override("normal", Ui._box(Color("5a3a1a"), Color("ffb040")))
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		for line in [["TRIAL %d" % (i + 1), 14, Color("c0c4cc")], [st.name, 15, Color("ffe066")],
				["Guardian: " + bosses[st.boss].name, 12, Color("ff9a6a")],
				[status, 16, {"DONE": Color("9dff5a"), "NEXT": Color("ffb040")}.get(status, Color("8a8a96"))]]:
			var l := Ui.label(line[0], line[1], line[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD
			l.custom_minimum_size.x = 150
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(l)
		b.add_child(v)
		cards.add_child(b)
	# the picked trial: its tip, its checkpoint, and PLAY
	var index := Stages.QUEST_FIRST + evo_pick
	var tip := Ui.label("TIP: " + Stages.STAGES[index].tip, 16, Color("b8f4ff"))
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD
	tip.custom_minimum_size.x = 820
	left.add_child(tip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	left.add_child(row)
	var cp := Profile.quest_checkpoint(index)
	if Profile.quest_open():
		if not cp.is_empty():
			var reached := Stages.QUEST_CHECKPOINTS.filter(func(w): return w <= int(cp.wave)).size()
			row.add_child(Ui.button("GO ON FROM CHECKPOINT %d" % reached, _play_trial.bind(index, true), 22, 330.0))
			row.add_child(Ui.button("START OVER", _play_trial.bind(index, false), 22, 200.0))
		else:
			row.add_child(Ui.button(("PLAY AGAIN: TRIAL %d" if evo_pick < done else "PLAY TRIAL %d") % (evo_pick + 1),
				_play_trial.bind(index, false), 24, 330.0))
		var who := Ui.label("You play as %s." % Mechs.MECHS[Profile.quest_mech()].name, 16)
		who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(who)
	# Dreadferno, and what it becomes (a dark shape until it has evolved)
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 2)
	h.add_child(right)
	var from := MechView.new()
	from.sheet = "mech_dreadferno"
	from.zoom = 0.55
	from.custom_minimum_size = Vector2(300, 170)
	right.add_child(from)
	var arrow := Ui.label("EVOLVES INTO", 18, Color("ffb040"))
	arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(arrow)
	var to := MechView.new()
	to.sheet = "mech_dreadblaze"
	to.zoom = 0.45
	to.anim = "walk" if Profile.evolved() else "idle"
	to.dim = not Profile.evolved()
	to.custom_minimum_size = Vector2(300, 190)
	right.add_child(to)
	var name_l := Ui.label("DREADBLAZE" if Profile.evolved() else "? ? ?", 24, Color("ff7a1a"))
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(name_l)


func _pick_trial(i: int) -> void:
	evo_pick = i
	show_evolution()


## Start a trial (from its saved checkpoint, or from the beginning).
func _play_trial(index: int, from_checkpoint: bool) -> void:
	Profile.current_stage = index
	Profile.survival = false
	Profile.pvp = false
	Profile.checkpoint = Profile.quest_checkpoint(index).duplicate() if from_checkpoint else {}
	Profile.use_checkpoint = from_checkpoint
	Profile.save_game()
	get_tree().change_scene_to_file("res://main.tscn")



## In a pop-up: buttons whose text ends in "  (A)" get the badge instead; DONE gets B (controller only).
func _badge_buttons(node: Node) -> void:
	for c in node.get_children():
		if c is Button:
			var t: String = c.text
			var letter := ""
			if t.length() > 5 and t.substr(t.length() - 4, 2) == " (" and t.ends_with(")") and t[t.length() - 2] in ["A", "B", "X", "Y"]:
				letter = t[t.length() - 2]
				c.text = t.substr(0, t.length() - 4).strip_edges()
			elif t == "DONE":
				letter = "B"
			if letter != "" and Pad.using_pad:
				Ui.badge_button(c, letter)
				if letter == "X":
					c.set_meta("pad_x", true)
		_badge_buttons(c)


## The button in a pop-up that carries the X badge, if any.
func _x_button(node: Node) -> Button:
	for c in node.get_children():
		if c is Button and c.get_meta("pad_x", false) and not c.disabled:
			return c
		var r := _x_button(c)
		if r != null:
			return r
	return null


## The rank of a mech as a small coloured chip: COMMON / RARE / LEGENDARY / TITAN / MYTHICAL / KAIJU.
func _tier_chip(m: Dictionary, size: int) -> Control:
	var tier: String = "KAIJU" if m.get("creature", false) else m.tier.to_upper()
	var col := _tier_color(m.tier)
	var chip := Ui.label(tier, size, col.lightened(0.25))
	var box := Ui._box(Color(col.r, col.g, col.b, 0.22), col, 8)
	box.set_border_width_all(2)
	box.content_margin_left = 9
	box.content_margin_right = 9
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	chip.add_theme_stylebox_override("normal", box)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return chip


## The help line under the Team Hangar: button icons when controllers are plugged in.
func _team_help_node(pad_mode: bool = false) -> Control:
	var n := Input.get_connected_joypads().size()
	if pad_mode:
		# the button hints are at the top; only the keyboard / touch player needs a line here
		if n == 1:
			return Ui.label("P1: mouse, touch or keyboard (WASD, M = hangar).  P2: the controller.", 15, Color("c0c4cc"))
		return null
	return Ui.label(_team_help(), 15, Color("c0c4cc"))


## The top-left of the garage / armoury: a BACK button, or (controller mode) the row of button hints.
func _top_bar(left: VBoxContainer, back_cb: Callable) -> Button:
	top_hint_slot = null
	if Pad.using_pad:
		var slot := HBoxContainer.new()
		slot.custom_minimum_size = Vector2(0, 52)
		left.add_child(slot)
		top_hint_slot = slot
		return null
	var b := Ui.button("< BACK", back_cb, 22, 160.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size.y = 52.0
	left.add_child(b)
	return b


## Controller mode: show these [key, text] hints in the top-left slot.
func _set_top_hints(items: Array) -> void:
	if top_hint_slot == null or not is_instance_valid(top_hint_slot):
		return
	for c in top_hint_slot.get_children():
		top_hint_slot.remove_child(c)
		c.queue_free()
	top_hint_slot.add_child(Ui.pad_hints(items, 32.0, 18))


## B goes back in the garage / armoury when there is no BACK button (controller mode).
func _back_action() -> void:
	if (hangar_on and Profile.data.players == 2) or (armoury_on and armoury_from_team):
		show_team_hangar()
	else:
		show_home()


## Switching between controller and touch / mouse rebuilds the garage and armoury, so BACK
## (touch) and the button hints (controller) swap places. Waits for a finger to lift first.
func _process(delta: float) -> void:
	if not (hangar_on or armoury_on) or popup != null:
		_pad_mode_seen = Pad.using_pad
		return
	if Pad.using_pad == _pad_mode_seen:
		_pad_mode_t = 0.0
		return
	_pad_mode_t += delta
	if _pad_mode_t < 0.35 or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	_pad_mode_seen = Pad.using_pad
	_pad_mode_t = 0.0
	if hangar_on:
		show_hangar()
	else:
		show_armoury()


## 2 players, armoury: player 2's blue ring on a gun tile.
func _p2_gun_ring(id: String = "") -> void:
	if id == "":
		id = p2_gun_pick
	if not armoury_btns.has(id):
		return
	var ring := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0)
	s.border_color = TEAM_COLORS[1]
	s.set_border_width_all(5)
	s.set_corner_radius_all(12)
	ring.add_theme_stylebox_override("panel", s)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	armoury_btns[id].add_child(ring)
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.offset_left = -5.0
	ring.offset_top = -5.0
	ring.offset_right = 5.0
	ring.offset_bottom = 5.0


## Player 2's controller in the 2-player armoury (guns tab): D-pad / stick moves the blue ring,
## A = primary, X = secondary (again on it = none), B = back. Never moves player 1's highlight.
func _armoury_p2_input(event: InputEvent) -> void:
	var dir := Vector2i.ZERO
	var primary := false
	var secondary := false
	var back := false
	var detail := false
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_UP: dir = Vector2i(0, -1)
			JOY_BUTTON_DPAD_DOWN: dir = Vector2i(0, 1)
			JOY_BUTTON_DPAD_LEFT: dir = Vector2i(-1, 0)
			JOY_BUTTON_DPAD_RIGHT: dir = Vector2i(1, 0)
			JOY_BUTTON_A: primary = true
			JOY_BUTTON_X: secondary = true
			JOY_BUTTON_Y: detail = true
			JOY_BUTTON_B, JOY_BUTTON_BACK: back = true
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var key := "%d_%d" % [event.device, event.axis]
		if absf(event.axis_value) < 0.3:
			_stick_armed[key] = true
		elif absf(event.axis_value) > 0.6 and _stick_armed.get(key, true):
			_stick_armed[key] = false
			var sg := 1 if event.axis_value > 0.0 else -1
			dir = Vector2i(sg, 0) if event.axis == JOY_AXIS_LEFT_X else Vector2i(0, sg)
	get_viewport().set_input_as_handled()
	if _detail_open():   # the details pop-up is up: Y / B close it, A / X still pick for player 2
		if detail or back:
			_close_detail()
			return
		if not (primary or secondary):
			return
		_close_popup()
	elif detail:
		if armoury_tab == "melee":
			_open_detail_melee(p2_melee_pick, 1)
		else:
			_open_detail_gun(p2_gun_pick, 1)
		return
	elif back:
		_back_action()
		return
	var melee := armoury_tab == "melee"
	var ids: Array = Weapons.MELEE_LOOT if melee else Weapons.collection_order()
	var pick: String = p2_melee_pick if melee else p2_gun_pick
	var i := ids.find(pick)
	if dir != Vector2i.ZERO:
		var cols := 5 if melee else 6
		if dir.x != 0:
			i = wrapi(i + dir.x, 0, ids.size())
		else:
			var j := i + dir.y * cols
			if j >= 0 and j < ids.size():
				i = j
		if melee:
			p2_melee_pick = ids[i]
		else:
			p2_gun_pick = ids[i]
		show_armoury()
		return
	if melee:
		# A = equip, X = fists
		if primary:
			if pick in Profile.data.melee_owned:
				Profile.equip_melee_for(1, pick)
			else:
				Audio.play("click")
				return
		elif secondary:
			Profile.equip_melee_for(1, "")
		else:
			return
		Audio.play("click")
		show_armoury()
		return
	if primary or secondary:
		var id: String = pick
		if not (id in Profile.data.weapons):
			Audio.play("click")
			return
		var slot := "primary" if primary else "secondary"
		var cur: Array = Profile.guns_for(1)
		if secondary and cur[1] == id:
			id = ""   # X again on the secondary gun removes it
		Profile.equip_for(1, slot, id)
		Audio.play("click")
		show_armoury()


## A weapon's class (rarity) as a coloured chip, like the mech tier chip.
func _rarity_chip(rarity: String, size: int) -> Control:
	var col: Color = Weapons.RARITY_COLOR.get(rarity, Color.WHITE)
	var chip := Ui.label(rarity.to_upper(), size, col.lightened(0.25))
	var box := Ui._box(Color(col.r, col.g, col.b, 0.22), col, 8)
	box.set_border_width_all(2)
	box.content_margin_left = 9
	box.content_margin_right = 9
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	chip.add_theme_stylebox_override("normal", box)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return chip


## The right-hand column of the garage / armoury: a dark, see-through panel so the text stays readable
## over the busy skyline.
func _side_panel(h: HBoxContainer, content: Control, min_h: float = 0.0) -> void:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pc.custom_minimum_size.y = min_h
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.04, 0.08, 0.72)
	sb.border_color = Color(1, 1, 1, 0.16)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	pc.add_theme_stylebox_override("panel", sb)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_child(content)
	h.add_child(pc)


## Height of the right-hand panel on one screen: sized for the item with the most text on THAT screen
## (measured over every gun / melee weapon / mech), so it stays put while the highlight moves.
func _panel_h(screen: String) -> float:
	var two: bool = Profile.data.players == 2
	var pad: bool = Pad.using_pad
	match screen:
		"guns":
			return (450.0 if two else 240.0) if pad else (610.0 if two else 520.0)
		"melee":
			return (390.0 if two else 220.0) if pad else (595.0 if two else 430.0)
	return 610.0 if two else 390.0   # mechs
