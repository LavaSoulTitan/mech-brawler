extends Node2D
## One stage of the game. Builds the whole scene in code, so there is nothing to
## wire up in the editor. Which stage and which mech come from the Profile
## autoload (chosen in the menu); running main.tscn on its own plays stage 1.

const Cfg = preload("res://scripts/config.gd")
const StageLayer = preload("res://scripts/stage_layer.gd")
const Player = preload("res://scripts/player.gd")
const Prop = preload("res://scripts/prop.gd")
const Enemy = preload("res://scripts/enemy.gd")
const Riftborn = preload("res://scripts/riftborn.gd")
const Boss = preload("res://scripts/boss.gd")
const Kaiju = preload("res://scripts/kaiju.gd")
const Bullet = preload("res://scripts/bullet.gd")
const Pickup = preload("res://scripts/pickup.gd")
const Explosion = preload("res://scripts/explosion.gd")
const Floater = preload("res://scripts/floater.gd")
const Impact = preload("res://scripts/impact.gd")
const PlayerShot = preload("res://scripts/player_shot.gd")
const TouchControls = preload("res://scripts/touch_controls.gd")
const Hud = preload("res://scripts/hud.gd")
const Stages = preload("res://scripts/stages.gd")
const Mechs = preload("res://scripts/mechs.gd")
const Weapons = preload("res://scripts/weapons.gd")
const Ui = preload("res://scripts/ui.gd")
const Glow = preload("res://scripts/glow.gd")
const Rain = preload("res://scripts/rain.gd")
const StarRow = preload("res://scripts/star_row.gd")
const HazeArt = preload("res://scripts/haze_art.gd")
const Rival = preload("res://scripts/rival.gd")
const PvpArenaArt = preload("res://scripts/pvp_arena_art.gd")
const ShotArt = preload("res://scripts/shot_art.gd")

const EXPLOSION_RADIUS := 150.0
const EXPLOSION_DEPTH := 70.0     # explosions reach a little across lanes, unlike punches

const MAX_ON_SCREEN := 6
const MAX_ON_SCREEN_COOP := 10  # 2 players: more robots at once
## 2 players (user, 2026-12-09, made tougher after a playtest): twice as many robots per
## fight zone, arriving faster; robots and bosses have twice the health (so each hit
## does half as much) and hit 50% harder.
const COOP_EXTRA_ENEMIES := 1.0
const COOP_HEALTH := 2.0
const COOP_DAMAGE := 1.5
const COOP_SPAWN_GAP := 0.5     # seconds between robots arriving (0.9 with 1 player)
const BULLET_POOL_SIZE := 24
const SHOT_POOL_SIZE := 96   # (was 48: shots that fly to the edge of the PvP arena live longer)

## XP for each robot beaten, and for clearing the stage. Gold bonus per stage clear.
const XP_FOR := {"grunt": 5, "shooter": 6, "heavy": 12, "hopper": 6, "sniper": 7, "mortar": 9,
	"skitterwing": 7, "spitbloat": 10, "crawler": 3, "shellback": 10, "riftbrute": 14, "tendrilpod": 8,
	"broodegg": 8, "rift": 12}
const CLEAR_XP := 50
const BOSS_XP := 60
const CLEAR_GOLD := 50

## Which tune each stage plays (they take turns).
const STAGE_MUSIC := ["stage1", "stage2", "stage3"]

## The game world is drawn at 1/PIXEL_SCALE resolution and blown up with sharp
## edges, which gives everything a chunky pixel-art look (and is cheaper for the
## tablet to draw). 1 = off, 2 = arcade pixels. The HUD and buttons stay sharp.
const PIXEL_SCALE := 2

## 2-player co-op (Profile.data.players == 2). Both mechs share one screen and one
## save: everything picked up goes into the same gold / iron / titanium / loot boxes.
## A knocked-out mech comes back next to its partner after RESPAWN_TIME seconds;
## the stage is only lost when both are knocked out at once.
const RESPAWN_TIME := 5.0
const LEASH_MARGIN := 200.0      # the two mechs stay at most a screen width minus this apart
const PLAYER_COLORS := [Color("ffd34a"), Color("5be3ff")]   # the P1 / P2 tags

var stage_index := 0
var stage_def: Dictionary
var player                       # player 1 (the touch controls, mouse and HUD follow it)
var players: Array = []          # every mech in the stage (1 or 2)
var coop := false
var p2_has_pad := false
var pad_of := [NO_PAD, NO_PAD]   # co-op: each player's controller (see _assign_controllers)
var lock_min := 40.0             # how far left / right the mechs may walk (screen locks)
var lock_max := Cfg.stage_width - 40.0
var camera: Camera2D
var stage: SubViewport           # the low-resolution "screen" the world is drawn into
var world: Node2D
var shake_amount := 0.0
var sky_layer
var far_layer
var mid_layer
var front_layer                  # foreground silhouettes, slide past faster than the street
var cloud_layer = null           # drifting clouds (only with SETTINGS > EXTRA EFFECTS)
var haze_layer = null            # the most distant hills and peaks (same)
var cloud_drift := 0.0
var glow                         # the light layer (glow.gd)
var night := false               # a night stage: darker world, brighter lights
var hud
var ui_layer: CanvasLayer
var controls
var fps_label: Label
var help_label: Label            # keyboard or controller help line
var pad_help_row: Control = null    # the controller help line, with button icons

var bullets: Array = []
var shots: Array = []       # the mech's own shots (pooled)
# What the player has picked up this run (it is also saved straight away).
var run := {"gold": 0, "iron": 0, "titanium": 0, "xp": 0, "loot_boxes": 0}
var waves: Array = []
var wave_index := 0
var in_wave := false
var boss_started := false
## The camera pulls back for a kaiju (it is taller than the screen): view_zoom 1 = normal, smaller = further out.
## view_y is the height the camera looks at (a smaller y looks higher up, to fit the kaiju's head in).
var view_zoom := 1.0
var view_zoom_to := 1.0
var view_y := Cfg.BASE_HEIGHT * 0.5
var view_y_to := Cfg.BASE_HEIGHT * 0.5
var boss = null
var finished := false
var to_spawn: Array = []
var alive: Array = []
var spawn_timer := 0.0
var spawn_side := 1.0
var arena_left := 0.0
var arena_right := 0.0
## Hard mode (New Game+, see the end of stages.gd): tougher, faster robots, remixed
## fight zones and better loot. Chosen on the stage select once every stage is cleared.
var hard := false
var robot_hp := 1.0     # the stage's robot health and damage (higher on hard)
var robot_dmg := 1.0
## For the stars (see the end of stages.gd): how the run is going.
var run_time := 0.0          # seconds played (pauses and the end of stage don't count)
var knocked_out := false     # a mech went down at some point
var props_broken := 0
var secret_found := false
var challenge_shown := false  # the "CHALLENGE DONE!" banner was shown
var quest := false           # an Evolution Quest trial (stages.gd QUEST_*): Dreadferno only, 1 player, no stars


func _ready() -> void:
	Engine.max_fps = 60
	Engine.time_scale = 1.0
	get_tree().paused = false
	add_to_group("game")
	stage_index = clampi(Profile.current_stage, 0, Stages.total() - 1)
	stage_def = Stages.STAGES[stage_index]
	quest = Stages.is_quest(stage_index)
	pvp = Profile.pvp
	if pvp:
		pvp_arena = pvp_arena_fixed if pvp_arena_fixed != "" else Profile.pvp_arena_pick()
	survival = Profile.survival and not pvp
	Cfg.stage_width = PVP_WIDTH if pvp else Stages.width(stage_index)   # (before anything is built: the long stages are longer)
	Cfg.LANE_TOP = PVP_LANE_TOP if pvp else Cfg.STREET_LANE_TOP     # (the arena has a much deeper floor)
	Cfg.LANE_BOTTOM = PVP_LANE_BOTTOM if pvp else Cfg.STREET_LANE_BOTTOM
	Cfg.free_aim = pvp   # (in the arena shots fly at any angle across the floor)
	hard = Profile.playing_hard() and not survival and not quest and not pvp   # (no hard mode in the Evolution Quest)
	robot_hp = Stages.hard_hp(stage_index) if hard else stage_def.hp
	robot_dmg = Stages.hard_dmg(stage_index) if hard else stage_def.dmg
	var wave_list: Array = Stages.hard_waves(stage_index) if hard else stage_def.waves
	if not survival and not pvp:
		waves = Stages.wave_plan(stage_index, wave_list)
	coop = Profile.data.get("players", 1) == 2 and not Profile.autoplay and not quest   # (the quest is Dreadferno's alone)
	coop = coop or pvp   # (the arena is always 2 players)
	_setup_input_actions()
	_build_stage_view()
	_build_backdrop()
	_build_world()
	_build_ui()
	_assign_controllers()
	if (coop and p2_has_pad) or pvp:   # (in the arena player 2 is there from the start)
		_join_p2()
	Input.joy_connection_changed.connect(_on_joy_changed)
	Profile.saved.connect(hud.show_saved)
	Audio.duck(false)
	Audio.play_music(STAGE_MUSIC[stage_index % STAGE_MUSIC.size()])
	Profile.save_game()   # autosave: stage start
	if pvp:
		_start_pvp()
		return
	if survival:
		_start_survival()
		return
	if _resume_checkpoint():
		return
	hud.show_banner("%s: %s%s" % [Stages.label(stage_index), stage_def.name, "  (HARD)" if hard else ""], 2.5, hard or quest)
	if quest:
		_announce_quest()
	else:
		_announce_challenge()


## TRY FROM CHECKPOINT after a knock-out: start just past the beaten mini-boss, with the
## clock, things broken and the secret found so far. Any other start forgets the checkpoint.
func _resume_checkpoint() -> bool:
	var cp: Dictionary = Profile.checkpoint
	var use := Profile.use_checkpoint
	Profile.use_checkpoint = false
	if not use or cp.is_empty() or cp.stage != stage_index or cp.hard != hard or survival:
		Profile.checkpoint = {}
		return false
	wave_index = cp.wave
	run_time = cp.time
	props_broken = cp.props
	secret_found = cp.secret
	knocked_out = true   # (they were knocked out to get here)
	for p in players:
		p.position.x = cp.x - 90.0 * p.pid
	camera.position = Vector2(_focus_x(), Cfg.BASE_HEIGHT * 0.5)
	camera.reset_smoothing()
	hud.show_banner("CHECKPOINT!  GO  >>", 2.5, true)
	return true


func _process(delta: float) -> void:
	_apply_bounds()
	view_zoom = move_toward(view_zoom, view_zoom_to, delta * 0.35)
	view_y = move_toward(view_y, view_y_to, delta * 220.0)
	camera.zoom = Vector2.ONE / float(PIXEL_SCALE) * view_zoom
	camera.position = PVP_CAMERA if pvp else Vector2(_focus_x(), view_y)   # (the arena: one fixed screen)
	# help line: the controller buttons once a controller is used (also on the tablet)
	var hints_on: bool = Audio.show_hints   # SETTINGS > CONTROL HINTS (off by default)
	help_label.text = "" if (Pad.using_pad or not hints_on) else KEY_HELP
	pad_help_row.visible = Pad.using_pad and hints_on
	help_label.position.y = 172.0 if (Pad.using_pad and hints_on) else 140.0
	if coop:
		help_label.text += ("" if help_label.text == "" else "\n") + _coop_help()
	help_label.visible = (hints_on and (Pad.using_pad or not OS.has_feature("mobile"))) or coop
	# PC: hold the right mouse button to aim at the pointer (the mech fires that way)
	player.mouse_aim = Vector2.ZERO
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not get_tree().paused:
		var feet: Vector2 = player.get_global_transform_with_canvas().origin * view_shrink
		var gun_at: Vector2 = feet - Vector2(0.0, (140.0 * player.size + player.height) * (PVP_ZOOM if pvp else 1.0))
		var v: Vector2 = get_viewport().get_mouse_position() - gun_at
		if v.length() > 20.0:
			player.mouse_aim = v.normalized()
	# Screen shake: jiggle the camera, calming down quickly.
	if shake_amount > 0.0:
		camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_amount
		shake_amount = move_toward(shake_amount, 0.0, delta * 60.0)
	else:
		camera.offset = Vector2.ZERO
	# Parallax: the sky stays put, distant buildings scroll slower than the street.
	var left := camera.get_screen_center_position().x - get_viewport_rect().size.x * 0.5
	if sky_layer != null:   # (the PvP arena has one still backdrop instead)
		sky_layer.position.x = left
		far_layer.position.x = left * 0.6
		mid_layer.position.x = left * MID_SCROLL
	if haze_layer != null:
		haze_layer.position.x = left * HAZE_SCROLL
	if cloud_layer != null:
		# pinned to the camera, sliding slowly with it and drifting on the wind
		cloud_drift += delta * CLOUD_DRIFT
		cloud_layer.position.x = left - wrapf(left * CLOUD_SCROLL + cloud_drift, 0.0, CLOUD_W)
	if front_layer != null:
		front_layer.position.x = -left * (FRONT_SCROLL - 1.0)
	fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	if Profile.autoplay:   # speed test: walk right, fire, punch, never die
		player.hp = player.max_hp
		for p in players:   # (the PvP arena: neither mech goes down, so the rounds run out as draws)
			p.hp = p.max_hp
		Input.action_press("move_right")
		Input.action_press("fire")
		var f := Engine.get_process_frames()
		for a in [["attack", 12], ["jump", 100], ["special", 240], ["swap", 600]]:
			if f % a[1] == 0:
				Input.action_press(a[0])
			else:
				Input.action_release(a[0])
		if f % 240 == 0:
			player.energy = player.MAX_ENERGY
	if PERF_LOG:
		_perf_t += delta
		if _perf_t >= 2.0:
			_perf_t = 0.0
			print("PERF x=%d fps=%d nodes=%d draws=%d prims=%d proc=%.1f phys=%.1f debris=%d pickups=%d enemies=%d" % [
				player.position.x, Engine.get_frames_per_second(),
				Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				get_tree().get_nodes_in_group("debris").size(),
				get_tree().get_nodes_in_group("pickups").size(),
				get_tree().get_nodes_in_group("enemies").size()])


const PERF_LOG := true   # prints frame stats every 2 s (shows in adb logcat on the tablet)
var _perf_t := 0.0


func _physics_process(delta: float) -> void:
	if not finished and not lost:
		run_time += delta
	_update_waves(delta)
	# co-op: knocked-out mechs come back when their countdown runs out
	for p in players:
		if p.dead and p.respawn_in > 0.0 and not lost:
			p.respawn_in -= delta
			if p.respawn_in <= 0.0:
				_respawn(p)


## Game controller (Xbox layout; Godot maps other gamepads to the same names).
## Left stick or D-pad: move. Right stick: aim and fire. RT: fire straight ahead.
## A: jump. X: punch. B: special. LB: primary gun, RB: secondary gun, Y: swap.
## START or VIEW (BACK): pause. Menus: see pad.gd.
const PAD_DEADZONE := 0.3
const PAD_MAP := {
	"move_left": [JOY_BUTTON_DPAD_LEFT, [JOY_AXIS_LEFT_X, -1.0]],
	"move_right": [JOY_BUTTON_DPAD_RIGHT, [JOY_AXIS_LEFT_X, 1.0]],
	"move_up": [JOY_BUTTON_DPAD_UP, [JOY_AXIS_LEFT_Y, -1.0]],
	"move_down": [JOY_BUTTON_DPAD_DOWN, [JOY_AXIS_LEFT_Y, 1.0]],
	"jump": [JOY_BUTTON_A],
	"attack": [JOY_BUTTON_X],
	"aim_left": [[JOY_AXIS_RIGHT_X, -1.0]],     # right stick aims (and fires)
	"aim_right": [[JOY_AXIS_RIGHT_X, 1.0]],
	"aim_up": [[JOY_AXIS_RIGHT_Y, -1.0]],
	"aim_down": [[JOY_AXIS_RIGHT_Y, 1.0]],
	"fire": [[JOY_AXIS_TRIGGER_RIGHT, 1.0]],
	"gun_1": [JOY_BUTTON_LEFT_SHOULDER],
	"gun_2": [JOY_BUTTON_RIGHT_SHOULDER],
	"special": [JOY_BUTTON_B],
	"swap": [JOY_BUTTON_Y],
	"pause": [JOY_BUTTON_START, JOY_BUTTON_BACK],
}
const KEY_HELP := "WASD: move  Arrows or right mouse: aim + fire  L: fire  Space: jump  J: punch  I: special  1/2 or Q: gun  Esc: pause"
# (the controller help line is built with button icons in setup: pad_help_row)


## Who plays with what, in co-op (shown under the help line).
func _coop_help() -> String:
	var n := Input.get_connected_joypads().size()
	if n >= 2:
		return "2 PLAYERS: controller 1 = P1 (yellow), controller 2 = P2 (blue)"
	if n == 1:
		return "2 PLAYERS: keyboard / touch = P1 (yellow), the controller = P2 (blue)"
	return "2 PLAYERS: plug in a controller for P2"


static func setup_input_actions() -> void:
	var map := {
		"move_left": [KEY_A],
		"move_right": [KEY_D],
		"move_up": [KEY_W],
		"move_down": [KEY_S],
		"aim_left": [KEY_LEFT],     # arrow keys aim and fire (twin-stick on a keyboard)
		"aim_right": [KEY_RIGHT],
		"aim_up": [KEY_UP],
		"aim_down": [KEY_DOWN],
		"gun_1": [KEY_1],
		"gun_2": [KEY_2],
		"jump": [KEY_SPACE, KEY_K],
		"attack": [KEY_J, KEY_X],
		"fire": [KEY_L, KEY_C],
		"special": [KEY_I, KEY_V],
		"swap": [KEY_Q, KEY_TAB],
		"pause": [KEY_ESCAPE, KEY_P],
	}
	for action in map:
		if InputMap.has_action(action):
			continue   # already set up (the scene was restarted)
		InputMap.add_action(action, PAD_DEADZONE)
		for key in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
		for p in PAD_MAP.get(action, []):
			InputMap.action_add_event(action, _pad_event(p))
	# Player 2's actions ("p2_jump"...): controller only; which controller is set by assign_pads()
	for action in PAD_MAP:
		if not InputMap.has_action(P2 + action):
			InputMap.add_action(P2 + action, PAD_DEADZONE)
	# menus: A presses the highlighted button, B goes back (see pad.gd)
	for action in ["ui_accept", "ui_cancel"]:
		var b := JOY_BUTTON_A if action == "ui_accept" else JOY_BUTTON_B
		var has := false
		for e in InputMap.action_get_events(action):
			has = has or (e is InputEventJoypadButton and e.button_index == b)
		if not has:
			InputMap.action_add_event(action, _pad_event(b))


## A controller event for PAD_MAP: a button number, or [axis, direction].
## device -1 = any controller.
static func _pad_event(p, device: int = -1) -> InputEvent:
	if p is Array:
		var m := InputEventJoypadMotion.new()
		m.device = device
		m.axis = p[0]
		m.axis_value = p[1]
		return m
	var b := InputEventJoypadButton.new()
	b.device = device
	b.button_index = p
	return b


const P2 := "p2_"       # prefix of player 2's input actions
const NO_PAD := -2      # assign_pads(): this player has no controller


## Which controller drives which mech. p1 / p2: a controller number, -1 = any
## controller, NO_PAD = none. Player 1 always also has the keyboard, mouse and touch.
static func assign_pads(p1: int, p2: int) -> void:
	for action in PAD_MAP:
		for pair in [[action, p1], [P2 + action, p2]]:
			if not InputMap.has_action(pair[0]):
				continue
			for e in InputMap.action_get_events(pair[0]):
				if e is InputEventJoypadButton or e is InputEventJoypadMotion:
					InputMap.action_erase_event(pair[0], e)
			if pair[1] != NO_PAD:
				for p in PAD_MAP[action]:
					InputMap.action_add_event(pair[0], _pad_event(p, pair[1]))


## Co-op: hand out the controllers. Two or more: one each (player 1 can still use the
## keyboard / touch). Just one: player 1 plays on the keyboard or touch screen and the
## controller is player 2's. None: player 2 waits for one to be plugged in.
func _assign_controllers(pads: Array = Input.get_connected_joypads()) -> void:
	if not coop:
		assign_pads(-1, NO_PAD)
		return
	# A player keeps their controller for the whole stage: if one switches off (a wireless pad
	# going to sleep) and comes back, it goes back to the same player instead of the two
	# controllers trading players, which swapped guns and moved the wrong mech.
	# The controller switched on first is player 1's (user, 2026-12-17: Kyle loves being P1),
	# Pad.order keeps the switch-on order.
	var pad: Node = get_node_or_null("/root/Pad")
	if pad != null:
		pads = pad.in_order(pads)
	for i in 2:
		if not (pad_of[i] in pads):
			pad_of[i] = NO_PAD
	var free: Array = pads.filter(func(d): return not (d in pad_of))
	if pad_of[0] == NO_PAD and pad_of[1] == NO_PAD and free.size() >= 2:
		pad_of = [free[0], free[1]]
	elif pad_of[0] == NO_PAD and pad_of[1] != NO_PAD and not free.is_empty() \
			and pads.find(pad_of[1]) < pads.find(free[0]):
		# Player 2 had the only controller (player 1 was on the keyboard / touch screen) and a
		# later one has come on: the first controller moves over to player 1.
		pad_of = [pad_of[1], free[0]]
		hud.show_banner("P1 = FIRST CONTROLLER   P2 = SECOND", 3.0)
	else:
		if pad_of[1] == NO_PAD and not free.is_empty():
			pad_of[1] = free.pop_front()   # player 2 needs a controller most (player 1 has the keyboard)
		if pad_of[0] == NO_PAD and not free.is_empty():
			pad_of[0] = free.pop_front()
	assign_pads(pad_of[0] if not pads.is_empty() else -1, pad_of[1])
	p2_has_pad = pad_of[1] != NO_PAD
	controls.always_show = pad_of[0] == NO_PAD and p2_has_pad   # player 1 is on the touch screen or keyboard
	if players.size() > 1 and not p2_has_pad:
		hud.show_banner("PLAYER 2: PLUG IN A CONTROLLER", 3.0)


func _on_joy_changed(_device: int, _connected: bool) -> void:
	_assign_controllers()
	if coop and p2_has_pad:
		_join_p2()


func _exit_tree() -> void:
	assign_pads(-1, NO_PAD)   # back to "any controller" for the menus and 1-player stages


func _setup_input_actions() -> void:
	setup_input_actions()


func _unhandled_input(event: InputEvent) -> void:
	if (event.is_action_pressed("pause") or event.is_action_pressed(P2 + "pause")) and not finished and not _all_down():
		toggle_pause()


func _all_down() -> bool:
	return _alive_players().is_empty()


func _build_stage_view() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	var view := SubViewportContainer.new()
	view.stretch = true
	# The arena is zoomed out 2x (everything half size, twice the room), so it is drawn at the
	# full resolution to keep the smaller mechs sharp: the camera zoom stays the same.
	view_shrink = 1 if pvp else PIXEL_SCALE
	view.stretch_shrink = view_shrink
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage = SubViewport.new()
	stage.snap_2d_transforms_to_pixel = true
	stage.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	view.add_child(stage)


func _build_backdrop() -> void:
	if pvp:
		_build_pvp_backdrop()
		return
	var backdrop := Node2D.new()
	backdrop.z_index = -100
	stage.add_child(backdrop)
	sky_layer = _make_layer(backdrop, "sky")
	if Audio.extra_effects:
		cloud_layer = _make_layer(backdrop, "clouds")
		cloud_layer.modulate.a = HazeArt.cloud_alpha(Stages.biome(stage_index), stage_def.theme)
		var tile: Sprite2D = cloud_layer.get_child(0)
		for k in [1, 2]:   # the tile repeated, so the sky is always covered while it slides
			var copy: Sprite2D = tile.duplicate()
			copy.position.x += CLOUD_W * k
			cloud_layer.add_child(copy)
		haze_layer = _make_layer(backdrop, "haze")
	far_layer = _make_layer(backdrop, "far")
	mid_layer = _make_layer(backdrop, "mid")
	_make_layer(backdrop, "near")
	# foreground: poles, wires and leaves that pass in front of the fight
	var front := Node2D.new()
	front.z_index = 30
	stage.add_child(front)
	front_layer = _make_layer(front, "front")
	night = stage_def.theme.get("night", false)


## Parallax speeds (the street itself is 1): distant buildings 0.6, the middle row
## MID_SCROLL, and the foreground FRONT_SCROLL (faster than the street, so it feels close).
const MID_SCROLL := 0.8
const FRONT_SCROLL := 1.3
## The extra far layers (graphics upgrade 2): the distant hills and peaks scroll at
## HAZE_SCROLL; the clouds are one CLOUD_W tile repeated, sliding CLOUD_SCROLL of the
## camera's movement and drifting CLOUD_DRIFT units a second on the wind.
const HAZE_SCROLL := 0.3
const CLOUD_W := 2600.0
const CLOUD_SCROLL := 0.1
const CLOUD_DRIFT := 9.0

## The area each backdrop layer draws into (world units), used to bake it into a picture.
## (Longer stages need wider pictures; the widest, "front" on a long stage, stays under
## the tablet's 8192-pixel texture limit at the half-resolution bake.)
static func layer_rect(kind: String) -> Rect2:
	var w := Cfg.stage_width
	match kind:
		"sky":
			return Rect2(-300.0, -400.0, 2600.0, 880.0)
		"far":
			return Rect2(-100.0, -40.0, w * 0.4 + 1900.0, 940.0)
		"mid":
			return Rect2(-100.0, -40.0, w * (1.0 - MID_SCROLL) + 1700.0, 480.0)
		"haze":
			return Rect2(-300.0, -100.0, w * (1.0 - HAZE_SCROLL) + 2100.0, 900.0)
		"clouds":
			return Rect2(0.0, -420.0, CLOUD_W, 720.0)
		"near":
			return Rect2(-300.0, -40.0, w + 600.0, 980.0)
	return Rect2(-200.0, -60.0, w * FRONT_SCROLL + 400.0, 1000.0)   # "front"


## Each layer is thousands of little shapes. Drawing them every frame was far too slow
## on the tablet, so the layer is drawn ONCE into an off-screen picture (at the stage's
## low resolution) and the game then shows just that picture: one quad per layer.
## Returns the node to move for parallax.
func _make_layer(parent: Node, kind: String) -> Node2D:
	var layer = StageLayer.new()
	layer.kind = kind
	layer.theme = stage_def.theme
	layer.stage_name = stage_def.name
	layer.biome = Stages.biome(stage_index)
	var rect: Rect2 = layer_rect(kind)
	var bake := SubViewport.new()
	bake.disable_3d = true
	bake.transparent_bg = true
	bake.size = Vector2i(ceili(rect.size.x / PIXEL_SCALE), ceili(rect.size.y / PIXEL_SCALE))
	bake.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	bake.render_target_update_mode = SubViewport.UPDATE_ONCE
	var holder := Node2D.new()
	holder.scale = Vector2.ONE / float(PIXEL_SCALE)
	holder.position = -rect.position / float(PIXEL_SCALE)
	holder.add_child(layer)
	bake.add_child(holder)
	add_child(bake)   # outside the stage view; it only renders once
	var mover := Node2D.new()
	parent.add_child(mover)
	var picture := Sprite2D.new()
	picture.texture = bake.get_texture()
	picture.centered = false
	picture.position = rect.position
	picture.scale = Vector2(PIXEL_SCALE, PIXEL_SCALE)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mover.add_child(picture)
	return mover


func _build_world() -> void:
	# Everything in here is drawn back-to-front by its y position, which is what
	# lets the mech walk behind and in front of crates and enemies.
	world = Node2D.new()
	world.y_sort_enabled = true
	stage.add_child(world)

	if pvp:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		pvp_geyser_spots = []
		if pvp_arena == "volcanic":
			pvp_geyser_spots = pvp_geysers_fixed.duplicate() if not pvp_geysers_fixed.is_empty() else pvp_geyser_layout(rng, pvp_lava_image(), pvp_cover_fixed)
		pvp_cover = pvp_cover_fixed if not pvp_cover_fixed.is_empty() else pvp_cover_layout(rng, pvp_arena)
	for entry in (pvp_cover if pvp else Stages.props_for(stage_index)):
		var prop = Prop.new()
		prop.kind = entry[0]
		prop.position = Vector2(entry[1], entry[2])
		world.add_child(prop)
	if pvp and pvp_arena == "volcanic":
		_build_pvp_geysers()
	if pvp and pvp_arena == "frost":
		_build_pvp_frost()

	player = _add_player(0, Vector2(200.0, (Cfg.LANE_TOP + Cfg.LANE_BOTTOM) * 0.5))

	for i in BULLET_POOL_SIZE:
		var b = Bullet.new()
		world.add_child(b)
		bullets.append(b)
	ShotArt.warm()   # the shots' pictures, painted now so the first shot does not stutter
	for i in SHOT_POOL_SIZE:
		var s = PlayerShot.new()
		world.add_child(s)
		shots.append(s)

	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_right = int(Cfg.stage_width)
	camera.limit_smoothed = true
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	camera.position = Vector2(player.position.x, Cfg.BASE_HEIGHT * 0.5)
	camera.zoom = Vector2.ONE / float(PIXEL_SCALE)   # show the full 1280-wide view in the small stage
	stage.add_child(camera)
	camera.make_current()
	camera.reset_smoothing()

	# Lights on top of everything; at night the world is darker so they stand out.
	glow = Glow.new()
	glow.game = self
	glow.night = night
	glow.strength = 1.5 if night else 1.0
	glow.ambient_on = Audio.extra_effects
	glow.region_boost = Glow.REGION_BOOST.get(Stages.biome(stage_index), 1.0)
	stage.add_child(glow)
	if night:
		world.modulate = NIGHT_TINT
	if stage_def.theme.get("rain", false) or stage_def.theme.get("snow", false) or stage_def.theme.get("ash", false) \
			or stage_def.theme.get("spores", false) \
			or stage_def.theme.get("bubbles", false):
		var rain = Rain.new()
		rain.camera = camera
		rain.snow = stage_def.theme.get("snow", false) or stage_def.theme.get("ash", false) or stage_def.theme.get("bubbles", false) \
			or stage_def.theme.get("spores", false)
		rain.bubbles = stage_def.theme.get("bubbles", false)
		rain.ash = stage_def.theme.get("ash", false) or stage_def.theme.get("spores", false)
		rain.spores = stage_def.theme.get("spores", false)
		rain.storm = stage_def.theme.get("storm", false)
		stage.add_child(rain)


## How much darker (and bluer) the robots, mechs and props are on a night stage.
const NIGHT_TINT := Color(0.66, 0.7, 0.9)


## A light that pops and fades (muzzle flashes, hits, explosions): see glow.gd.
func light(ground_pos: Vector2, lift: float, radius: float, color: Color, life: float = 0.15) -> void:
	if glow != null:
		glow.flash(ground_pos, lift, radius, color, life)


## Put a mech in the street. pid 0 = player 1, 1 = player 2 (own mech and guns).
func _add_player(pid: int, where: Vector2):
	var p = Player.new()
	var d: Dictionary = Profile.data
	var want: String = d.selected if pid == 0 else Profile.p2_mech()
	var mech_id: String = want if Mechs.MECHS.has(want) and want in d.owned else "rustback"
	if quest:   # an Evolution Quest trial is always played as Dreadferno (or Dreadblaze, once evolved)
		mech_id = Profile.quest_mech()
	var guns: Array = Profile.guns_for(pid)
	var primary: String = guns[0] if Weapons.GUNS.has(guns[0]) and guns[0] in d.weapons else "blaster"
	var secondary: String = guns[1] if Weapons.GUNS.has(guns[1]) and guns[1] in d.weapons else ""
	p.setup(mech_id, primary, secondary, Profile.melee_for(pid))
	p.pid = pid
	p.act = "" if pid == 0 else P2
	if coop:
		p.tag = "P%d" % (pid + 1)
		p.tag_color = PLAYER_COLORS[pid]
	p.position = where
	world.add_child(p)
	p.died.connect(_on_player_died.bind(p))
	p.landed.connect(func(_speed): shake(3.0))
	players.append(p)
	if pvp:
		p.speed_y *= PVP_DEPTH_SPEED   # (the arena floor is much deeper than a street)
		var r = Rival.new()   # lets the other mech's attacks reach this one (rival.gd)
		r.mech = p
		world.add_child(r)
	return p


## Player 2 joins (at the start, or when a controller is plugged in during the stage).
func _join_p2() -> void:
	if players.size() > 1 or finished or lost:
		return
	var p2 = _add_player(1, Vector2(clampf(player.position.x - 90.0, lock_min, lock_max), clampf(player.position.y + 40.0, Cfg.LANE_TOP, Cfg.LANE_BOTTOM)))
	p2.height = 500.0       # drops in from the sky
	p2.invuln_timer = 2.0
	hud.player2 = p2
	hud.p2_shown_hp = p2.hp
	hud.mech_name = "P1  " + player.mech_name
	fps_label.offset_top = 150.0   # out of the way of player 2's panel
	fps_label.offset_bottom = 170.0
	if is_inside_tree():
		hud.show_banner("PLAYER 2 JOINED!", 1.8)


## Living mechs.
func _alive_players() -> Array:
	return players.filter(func(p): return not p.dead)


## How far right the leading mech has got (the fight zones start from this).
func _lead_x() -> float:
	var x := -INF
	for p in _alive_players():
		x = maxf(x, p.position.x)
	return x


## Where the camera looks: the middle of the living mechs.
func _focus_x() -> float:
	var live := _alive_players()
	if live.is_empty():
		live = players
	var lo := INF
	var hi := -INF
	for p in live:
		lo = minf(lo, p.position.x)
		hi = maxf(hi, p.position.x)
	return (lo + hi) * 0.5


## Keep each mech inside the screen lock, and (in co-op) close enough to its partner
## that both fit on the shared screen.
func _apply_bounds() -> void:
	var leash := INF if pvp else get_viewport_rect().size.x / view_zoom_to - LEASH_MARGIN   # (the arena fits on one screen)
	for p in players:
		var lo := lock_min
		var hi := lock_max
		if not p.auto_exit:
			for q in players:
				if q != p and not q.dead and not q.auto_exit:
					lo = maxf(lo, q.position.x - leash)
					hi = minf(hi, q.position.x + leash)
		p.arena_min = lo
		p.arena_max = maxf(hi, lo)
		if not p.dead and not p.auto_exit:
			p.position.x = clampf(p.position.x, p.arena_min, p.arena_max)


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_layer)

	hud = Hud.new()
	ui_layer.add_child(hud)
	hud.mech_name = player.mech_name
	player.health_changed.connect(hud.set_health)
	player.energy_changed.connect(hud.set_energy)
	hud.player = player   # the HUD reads the weapon, ammo, heat and special from the mech
	hud.set_health(player.hp, player.max_hp)
	hud.set_energy(player.energy, player.MAX_ENERGY)
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE

	controls = TouchControls.new()
	ui_layer.add_child(controls)
	controls.process_mode = Node.PROCESS_MODE_PAUSABLE
	controls.jump_pressed.connect(player.try_jump)
	controls.attack_pressed.connect(player.try_attack)
	controls.special_pressed.connect(player.try_special)
	controls.swap_pressed.connect(player.try_swap)
	controls.pause_pressed.connect(toggle_pause)
	controls.player = player
	player.controls = controls

	help_label = Ui.label(KEY_HELP, 14)
	var title := help_label
	title.position = Vector2(16.0, 140.0)
	title.visible = not OS.has_feature("mobile")   # keyboard help is for the PC only (see _process)
	ui_layer.add_child(title)
	pad_help_row = Ui.pad_hints([["LS", "move"], ["RS", "aim + fire"], ["A", "jump"], ["X", "punch"], ["B", "special"], ["LB/RB", "gun 1/2"], ["START", "pause"]], 22.0, 13)
	pad_help_row.position = Vector2(16.0, 140.0)
	pad_help_row.visible = false
	ui_layer.add_child(pad_help_row)

	fps_label = Ui.label("", 16)
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ui_layer.add_child(fps_label)
	fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fps_label.offset_left = -180.0
	fps_label.offset_right = -16.0
	fps_label.offset_top = 80.0
	fps_label.offset_bottom = 100.0


# ---------------------------------------------------------------- bullets

## Called by the mech when it fires. Re-uses a sleeping shot from the pool.
## dir: 1 / -1, or an aim vector (x along the street, y up) for a shot aimed up or down.
## start_back: how far behind the muzzle tip the shot starts (its picture is cut off at the tip).
func fire_player_shot(ground_pos: Vector2, dir, kind: String, lift: float, drift: float, by = null, start_back := 0.0, rise := 0.0) -> void:
	for s in shots:
		if not s.active:
			s.by = by   # before fire(): a mech's shots get aim assist
			s.start_back = start_back
			s.rise = rise     # (PvP arena: the gun's tilt, player.aim_rise)
			s.fire(ground_pos, dir, kind, lift, drift)
			return


## Where an "edge" shot (player_shot.gd KINDS) runs out: x of the left and right edges of the playing
## area. In a stage that is what the camera shows; in the PvP arena it is the whole deck.
func shot_edges() -> Vector2:
	if pvp:
		return Vector2(0.0, Cfg.stage_width)
	var mid: float = camera.get_screen_center_position().x
	var half: float = get_viewport_rect().size.x * 0.5 / maxf(view_zoom, 0.1)
	return Vector2(mid - half, mid + half)


## Called by Gunner enemies and bosses. Re-uses a sleeping bolt from the pool.
func fire_bullet(ground_pos: Vector2, dir: float, lift: float, damage: int) -> void:
	for b in bullets:
		if not b.active:
			b.fire(ground_pos, dir, lift, damage)
			Audio.play("enemy_shot")
			return


# ---------------------------------------------------------------- game feel

## Jiggle the screen. Bigger number = bigger shake. Shakes don't stack, the biggest wins.
func shake(amount: float) -> void:
	shake_amount = maxf(shake_amount, amount)


## Freeze the action for a split second so big hits feel heavy.
func hit_stop(seconds: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0


## A punch landed on something: flash a star, shake a little, freeze a moment.
func impact(ground_pos: Vector2, lift: float, big: bool) -> void:
	var fx = Impact.new()
	fx.position = ground_pos + Vector2(0.0, 2.0)
	fx.lift = lift
	fx.big = big
	world.add_child(fx)
	light(ground_pos, lift, 110.0 if big else 70.0, Color(1.0, 0.85, 0.5, 0.8))
	shake(9.0 if big else 4.0)
	Audio.play("hit_big" if big else "hit")
	hit_stop(0.09 if big else 0.045)


## A mech's shot hit a robot. Each kind of shot has its own colour and weight
## (player_shot.gd IMPACT): size 0 = sparks only (fire sprays), 1 = small star,
## 2 = big star with a shock ring. The number of stars at once is capped for the tablet.
func shot_impact(ground_pos: Vector2, lift: float, dir: float, color: Color, size: int,
		shake_amount: float, stop: float, sound: String) -> void:
	Cfg.sparks(world, ground_pos, lift, dir, color, 3 if size < 2 else 6)
	light(ground_pos, lift, [50.0, 80.0, 130.0][clampi(size, 0, 2)], Color(color.r, color.g, color.b, 0.7))
	if size > 0 and get_tree().get_node_count_in_group("impacts") < 10:
		var fx = Impact.new()
		fx.position = ground_pos + Vector2(0.0, 2.0)
		fx.lift = lift
		fx.big = size >= 2
		fx.ring = size >= 2
		fx.color = color.lightened(0.2)
		fx.grow = 0.7 if size == 1 else 1.0
		world.add_child(fx)
	shake(shake_amount)
	if stop > 0.0:
		hit_stop(stop)
	if sound != "":
		Audio.play(sound)


# ---------------------------------------------------------------- items

## Roll a drop table ([kind, chance, min, max] rows) and scatter the items.
func drop_items(ground_pos: Vector2, table: Array) -> void:
	if pvp:
		return   # (nothing is earned in the arena: MOB FRENZY robots drop nothing)
	for row in table:
		var chance: float = row[1]
		if hard and row[0] == "titanium":
			chance *= Stages.HARD_TITANIUM
		if randf() > chance:
			continue
		var count := randi_range(row[2], row[3])
		if hard and row[0] in ["gold", "iron"]:
			count = int(round(count * Stages.HARD_LOOT))
		for i in count:
			var item = Pickup.new()
			item.kind = row[0]
			item.position = ground_pos + Vector2(0.0, randf_range(-12.0, 12.0))
			world.add_child.call_deferred(item)
			item.pop(randf_range(-120.0, 120.0))


## Called by a pickup when a mech walks over it. Resources are saved straight
## away, so you keep them even if you get knocked out.
func collect(kind: String, who, where: Vector2) -> void:
	var text := ""
	var color := Color.WHITE
	Audio.play(PICKUP_SOUND.get(kind, "coin"))
	match kind:
		"gold", "iron", "titanium":
			run[kind] += 1
			Profile.add(kind, 1)
			hud.set_resources(run.gold, run.iron, run.titanium)
			text = "+1 " + kind.to_upper()
			color = {"gold": Color("ffd34a"), "iron": Color("c0c4cc"), "titanium": Color("5be3ff")}[kind]
			if kind == "titanium":
				hud.show_banner("TITANIUM!", 1.5)
		"lootbox":
			run.loot_boxes += 1
			Profile.add("loot_boxes", 1)
			text = "LOOT BOX!"
			color = Color("ffb030")
			hud.show_banner("LOOT BOX!", 1.5)
		"core":
			Profile.add("cores", 1)
			text = "+1 NUKE CORE"
			color = Color("7dff6a")
			for p in players:
				p.weapon_changed.emit()
		"repair":
			who.heal(30)
			text = "+30 HEALTH"
			color = Color("5ee35e")
		"energy":
			who.add_energy(50)
			text = "+50 ENERGY"
			color = Color("6fb6ff")
		"spread", "rocket":
			who.give_weapon(kind)
			text = {"spread": "SPREAD BLASTER!", "rocket": "ROCKETS!"}[kind]
			color = Color("ffe066")
	if world == null:
		return
	var f = Floater.new()
	f.text = text
	f.color = color
	f.position = where + Vector2(0.0, -70.0)
	world.add_child(f)


## The sound each kind of pickup makes.
const PICKUP_SOUND := {"gold": "coin", "iron": "clink", "titanium": "sparkle", "lootbox": "lootbox",
	"repair": "heal", "energy": "energy_up", "core": "energy_up", "spread": "weapon_get", "rocket": "weapon_get"}


## Just the picture and the noise of an explosion (no damage).
func explode_fx(ground_pos: Vector2) -> void:
	var fx = Explosion.new()
	fx.radius = EXPLOSION_RADIUS
	fx.position = ground_pos
	light(ground_pos, 70.0, EXPLOSION_RADIUS * 2.4, Color(1.0, 0.6, 0.25, 1.0), 0.6)
	world.add_child.call_deferred(fx)
	shake(16.0)
	Audio.play("explosion")
	Cfg.sparks(world, ground_pos, 50.0, 1.0, Color("ffb347"), 8)
	Cfg.sparks(world, ground_pos, 50.0, -1.0, Color("ffef8a"), 8)


## A big boom: hurts everything close by, mech included, and sets off other barrels.
## `by`: the mech whose attack it is (PvP: its own mech is not hurt).
func explode(ground_pos: Vector2, hurts_player: bool = true, weapon: String = "", by = null) -> void:
	explode_fx(ground_pos)
	hit_stop(0.07)
	for p in get_tree().get_nodes_in_group("players"):
		if hurts_player and _in_blast(ground_pos, p.position) and p.height < 100.0:
			p.take_hit(20, _away(ground_pos, p.position))
	for e in Cfg.foes(get_tree(), by):
		if _in_blast(ground_pos, e.position) and e.can_be_hit() and e.height < 160.0:
			if "last_weapon" in e:
				e.last_weapon = weapon   # a Rocket Pod's blast gets its finish, a barrel's does not
			e.take_hit(5, _away(ground_pos, e.position), true)
	for c in get_tree().get_nodes_in_group("breakable"):
		if _in_blast(ground_pos, c.position):
			c.hit.call_deferred(_away(ground_pos, c.position), 3)   # chain reaction, a moment later


## The NUCLEAR CANNON's blast (the designer's gun). The robot or boss it hit takes
## NUKE_DIRECT (enough to finish the first boss in one shot); everything else within
## NUKE_RADIUS along the street and NUKE_DEPTH across the lanes takes NUKE_SPLASH and is
## knocked down. It never hurts a mech. `direct` may be null (it went off on a crate or
## at the end of its flight). `by` is the mech that fired it (set bonuses).
const NUKE_DIRECT := 120
const NUKE_SPLASH := 30
const NUKE_RADIUS := 300.0
const NUKE_DEPTH := 120.0
## With no nuke cores left (weak): a much smaller blast, so the gun is never dead.
const NUKE_WEAK_DIRECT := 20
const NUKE_WEAK_SPLASH := 6
const NUKE_WEAK_RADIUS := 170.0
const NukeBlast = preload("res://scripts/nuke_blast.gd")

func nuke(ground_pos: Vector2, direct, weapon: String = "", by = null, weak: bool = false) -> void:
	var radius := NUKE_WEAK_RADIUS if weak else NUKE_RADIUS
	var depth := NUKE_DEPTH * (0.7 if weak else 1.0)
	var direct_dmg := NUKE_WEAK_DIRECT if weak else NUKE_DIRECT
	var splash := NUKE_WEAK_SPLASH if weak else NUKE_SPLASH
	var fx = NukeBlast.new()
	fx.radius = radius
	fx.position = ground_pos
	world.add_child.call_deferred(fx)
	light(ground_pos, 120.0, radius * 3.0, Color(0.6, 1.0, 0.4, 1.0), 1.0)
	shake(14.0 if weak else 34.0)
	hit_stop(0.05 if weak else 0.12)
	Audio.play("explosion", 0.8 if weak else 0.6, -2.0 if weak else 4.0)
	Audio.play("heavy_thump", 0.7, 2.0)
	if not weak:
		Audio.play("boom_tail", 0.6, 0.0)
	Cfg.sparks(world, ground_pos, 60.0, 1.0, Color("b8ff7a"), 10)
	Cfg.sparks(world, ground_pos, 60.0, -1.0, Color("f4ffb0"), 10)
	var mult := 1
	if by != null and is_instance_valid(by) and by.has_method("shot_damage"):
		mult = maxi(1, by.shot_damage("nuke", 1))
	if direct != null and is_instance_valid(direct) and direct.can_be_hit():
		if "last_weapon" in direct:
			direct.last_weapon = weapon
		if direct is Boss:
			direct.take_shot(direct_dmg * mult, _away(ground_pos, direct.position), 3.0)
		else:
			direct.take_hit(direct_dmg * mult, _away(ground_pos, direct.position), true)
	for e in Cfg.foes(get_tree(), by):
		if e == direct or not e.can_be_hit() or e.height > 300.0:
			continue
		if absf(e.position.x - ground_pos.x) < radius and absf(e.position.y - ground_pos.y) < depth:
			if "last_weapon" in e:
				e.last_weapon = weapon
			e.take_hit(splash * mult, _away(ground_pos, e.position), true)
	for c in get_tree().get_nodes_in_group("breakable"):
		if absf(c.position.x - ground_pos.x) < radius and absf(c.position.y - ground_pos.y) < depth:
			c.hit.call_deferred(_away(ground_pos, c.position), 5)


## A boss sometimes carries nuke cores (only once the player owns a gun that uses them).
func _add_core_drop(drops: Array) -> void:
	if Profile.has_core_gun() and randf() < Weapons.CORE_BOSS_CHANCE:
		drops.append(["core", 1.0, Weapons.CORE_BOSS, Weapons.CORE_BOSS])


func _in_blast(center: Vector2, p: Vector2) -> bool:
	return absf(p.x - center.x) < EXPLOSION_RADIUS and absf(p.y - center.y) < EXPLOSION_DEPTH


func _away(center: Vector2, p: Vector2) -> float:
	return 1.0 if p.x >= center.x else -1.0


func show_message(text: String) -> void:
	hud.show_banner(text, 1.8)


# ---------------------------------------------------------------- the stage's challenge (3rd star)

## Called by a prop when it breaks (by anything: punches, shots, explosions).
func prop_broken(prop) -> void:
	props_broken += 1
	if prop.stats.get("secret", false):
		secret_found = true
	_check_challenge()


## Has the stage's challenge been met? ("time" and "health" are judged at the end.)
func challenge_done() -> bool:
	var c: Array = Stages.CHALLENGES[stage_index]
	match c[0]:
		"props":
			return props_broken >= c[1]
		"secret":
			return secret_found
		"time":
			return run_time <= Stages.challenge_time(stage_index, _two_players())
		"health":
			var best := 0.0
			for p in players:
				if not p.dead:
					best = maxf(best, float(p.hp) / p.max_hp)
			return best * 100.0 >= c[1]
	return false


## "6 / 12", "2:41", ... for the pause screen.
func _challenge_progress() -> String:
	var c: Array = Stages.CHALLENGES[stage_index]
	match c[0]:
		"props":
			return "(%d / %d)" % [mini(props_broken, c[1]), c[1]]
		"secret":
			return "(FOUND!)" if secret_found else "(not yet)"
		"time":
			var s := int(run_time)
			return "(time so far %d:%02d)" % [s / 60, s % 60]
	return ""


## Cheer once when a challenge that can be finished early (props, secret) is done.
func _check_challenge() -> void:
	if challenge_shown or finished or survival or quest or pvp or not (Stages.CHALLENGES[stage_index][0] in ["props", "secret"]):
		return
	if challenge_done():
		challenge_shown = true
		hud.show_banner("CHALLENGE DONE!  " + Stages.challenge_text(stage_index), 2.0, true)
		Audio.play("level_up")


## An Evolution Quest trial: say how many checkpoints it has, after the trial's name.
func _announce_quest() -> void:
	await get_tree().create_timer(2.6).timeout
	if is_instance_valid(hud) and not in_wave and not finished:
		hud.show_banner("EVOLUTION QUEST: %d CHECKPOINTS, THEN THE GUARDIAN!" % Stages.QUEST_CHECKPOINTS.size(), 2.4)


## Tell the player the stage's challenge just after the stage name.
func _announce_challenge() -> void:
	await get_tree().create_timer(2.6).timeout
	if is_instance_valid(hud) and not in_wave and not finished:
		hud.show_banner("CHALLENGE: " + Stages.challenge_text(stage_index, coop), 2.2)


# ---------------------------------------------------------------- waves and the boss

func _update_waves(delta: float) -> void:
	if pvp:
		_update_pvp(delta)
		return
	if survival:
		_update_survival(delta)
		return
	if finished:
		return
	if in_wave:
		spawn_timer -= delta
		if not to_spawn.is_empty() and spawn_timer <= 0.0 and alive.size() < (MAX_ON_SCREEN_COOP if _two_players() else MAX_ON_SCREEN):
			_spawn_enemy(to_spawn.pop_front())
			spawn_timer = COOP_SPAWN_GAP if _two_players() else 0.9
		if to_spawn.is_empty() and alive.is_empty() and not boss_started:
			_end_wave()
	elif _all_down():
		return
	elif wave_index < waves.size() and _lead_x() >= waves[wave_index].x:
		_start_wave()
	elif wave_index >= waves.size() and not boss_started and _lead_x() >= Stages.boss_x(stage_index):
		_start_boss()


func _lock_arena(left: float) -> void:
	var width := get_viewport_rect().size.x / view_zoom_to
	arena_left = clampf(left, 0.0, Cfg.stage_width - width)
	arena_right = arena_left + width
	camera.limit_left = int(arena_left)
	camera.limit_right = int(arena_right)
	lock_min = arena_left + 40.0
	lock_max = arena_right - 40.0


func _start_wave() -> void:
	in_wave = true
	to_spawn = waves[wave_index].enemies.duplicate()
	if _two_players():   # extra robots, picked from the same wave so it keeps its mix
		var extra := ceili(to_spawn.size() * COOP_EXTRA_ENEMIES)
		for i in extra:
			to_spawn.insert(mini(i * 3 + 2, to_spawn.size()), to_spawn[i % to_spawn.size()])
	spawn_timer = 0.3
	# Lock the screen: the camera can't scroll and the mechs can't walk off the
	# edges until every enemy is beaten. Centred on the mechs, so they are inside it.
	_lock_arena(_focus_x() - get_viewport_rect().size.x * 0.5)
	if waves[wave_index].has("mini"):
		_start_mini(waves[wave_index].mini)
		return
	hud.show_banner("FIGHT!", 1.2)
	Audio.play("fight")


## A long stage's MINI-BOSS (halfway): a boss with less health, in an ordinary
## fight zone. Beating it ends the zone and the stage goes on.
func _start_mini(id: String) -> void:
	Profile.save_game()   # autosave: before the mini-boss
	var b = _make_boss(id)
	b.position = Vector2(arena_right + 140.0, (Cfg.LANE_TOP + Cfg.LANE_BOTTOM) * 0.5)
	b.died.connect(_on_mini_died)
	world.add_child(b)
	b.max_hp = maxi(1, int(round(b.max_hp * Stages.MINI_HP)))   # (_ready gave it full boss health)
	b.hp = b.max_hp
	b.display_name = "MINI-BOSS: " + b.display_name
	alive.append(b)
	hud.boss = b
	hud.show_banner("WARNING!  " + b.display_name, 2.5, true)
	Audio.play("warning")
	Audio.play_music("boss")
	shake(8.0)


func _on_mini_died(b) -> void:
	alive.erase(b)
	if hud.boss == b:
		hud.boss = null
	run.xp += int(BOSS_XP * 0.5 * (stage_index + 1) * (Stages.HARD_XP if hard else 1.0))
	drop_items(b.position, [["gold", 1.0, 8 + stage_index * 2, 12 + stage_index * 2], ["iron", 1.0, 2, 4],
		["titanium", 1.0, 1, 2], ["repair", 1.0, 1, 1]])
	# anything it called in powers down with it
	for e in alive.duplicate():
		if is_instance_valid(e):
			e.take_hit(999, 1.0, true)
	Audio.play_music(STAGE_MUSIC[stage_index % STAGE_MUSIC.size()])


## A boss of the stage's (or the given) kind, tuned for hard mode and co-op.
func _make_boss(id: String):
	var b = Kaiju.new() if Boss.BOSSES[id].get("kaiju", false) else Boss.new()
	b.boss_id = id
	b.hp_mult = (COOP_HEALTH if _two_players() else 1.0) * (Stages.HARD_BOSS_HP if hard else 1.0) \
		* (Stages.QUEST_BOSS_HP if quest else 1.0)
	b.dmg_mult = robot_dmg * (COOP_DAMAGE if _two_players() else 1.0)
	if hard:
		b.angry_at = Stages.HARD_BOSS_ANGRY
	b.arena_min = arena_left + 60.0
	b.arena_max = arena_right - 60.0
	return b


func _start_boss() -> void:
	Profile.save_game()   # autosave: just before the boss fight
	boss_started = true
	in_wave = true
	to_spawn = []
	_kaiju_view(stage_def.boss)
	_lock_arena(Cfg.stage_width)   # the last screen of the street
	boss = _make_boss(stage_def.boss)
	boss.position = Vector2(arena_right + 140.0, (Cfg.LANE_TOP + Cfg.LANE_BOTTOM) * 0.5)
	boss.died.connect(_on_boss_died)
	world.add_child(boss)
	alive.append(boss)
	hud.boss = boss
	hud.show_banner("WARNING!  " + boss.display_name, 2.5, true)
	Audio.play("warning")
	Audio.play_music("boss")
	shake(10.0)


## The boss calls in two robots to help (Scrappers, or the stage's "summon" kind).
func boss_summon() -> void:
	for i in 2:
		_spawn_enemy(stage_def.get("summon", "grunt"))
	hud.show_banner("BACKUP ARRIVING!", 1.2)
	Audio.play("summon")


## Brings in one enemy (a robot, or a Riftborn creature) and returns it.
## at: where to put it (Vector2.INF = just off-screen, walking in; creatures that
## never move, like a Brood Egg or a small rift, are put inside the fight area).
func _spawn_enemy(kind: String, at: Vector2 = Vector2.INF) -> Node2D:
	var e = Riftborn.new() if Riftborn.is_rift(kind) else Enemy.new()
	e.kind = kind
	e.hp_mult = robot_hp * (COOP_HEALTH if _two_players() else 1.0)
	e.dmg_mult = robot_dmg * (COOP_DAMAGE if _two_players() else 1.0)
	if hard:
		e.speed_mult = Stages.HARD_SPEED
		e.windup_mult = Stages.HARD_WINDUP
	# Alternate sides, starting just off-screen so they walk in.
	spawn_side = -spawn_side
	var x := arena_right + 70.0 if spawn_side > 0.0 else arena_left - 70.0
	if x < 20.0 or x > Cfg.stage_width - 20.0:
		x = arena_right + 70.0 if x < 20.0 else arena_left - 70.0
	e.position = Vector2(x, randf_range(Cfg.LANE_TOP + 10.0, Cfg.LANE_BOTTOM - 10.0))
	if at == Vector2.INF and Riftborn.is_rooted(kind):
		at = Vector2(randf_range(arena_left + 200.0, arena_right - 200.0), randf_range(Cfg.LANE_TOP + 20.0, Cfg.LANE_BOTTOM - 20.0))
	if at != Vector2.INF:
		e.position = at
		e.entered = true
	e.arena_min = arena_left + 40.0
	e.arena_max = arena_right - 40.0
	e.died.connect(_on_enemy_died)
	world.add_child(e)
	alive.append(e)
	return e


func _on_enemy_died(e) -> void:
	alive.erase(e)
	if pvp:   # MOB FRENZY: the mech that hit it last smashed it (end-of-match stats); nothing is earned
		var by = e.get("last_by")
		if by != null and is_instance_valid(by) and by in players and pvp_state == "fight":
			pvp_stats[by.pid].kills += 1
			by.add_energy(6)
		return
	run.xp += int(XP_FOR.get(e.kind, 5) * (Stages.HARD_XP if hard else 1.0))
	if survival:
		_survival_score(XP_FOR.get(e.kind, 5) * 10 * sv_wave, e.position)
	for p in _alive_players():
		p.add_energy(6)


func _end_wave() -> void:
	Profile.save_game()   # autosave: after each fight zone
	in_wave = false
	var was_mini: bool = waves[wave_index].has("mini")
	wave_index += 1
	camera.limit_left = 0
	camera.limit_right = int(Cfg.stage_width)
	lock_min = 40.0
	lock_max = Cfg.stage_width - 40.0
	# the halfway checkpoint (an Evolution Quest trial has more, QUEST_CHECKPOINTS, kept in the save)
	var quest_cp: int = Stages.QUEST_CHECKPOINTS.find(wave_index) if quest else -1
	if (was_mini or quest_cp >= 0) and not survival:
		Profile.checkpoint = {"stage": stage_index, "hard": hard, "wave": wave_index, "x": waves[wave_index - 1].x + 160.0,
			"time": run_time, "props": props_broken, "secret": secret_found}
		if quest:
			Profile.quest_save_checkpoint(Profile.checkpoint)
	if quest_cp >= 0:
		var n := Stages.QUEST_CHECKPOINTS.size()
		hud.show_banner("CHECKPOINT %d OF %d SAVED!  %s" % [quest_cp + 1, n, "THE GUARDIAN AWAITS  >>" if quest_cp == n - 1 else "GO  >>"], 2.8, true)
		Audio.play("level_up")
	elif wave_index >= waves.size():
		hud.show_banner("BOSS AHEAD  >>", 2.5, true)
	else:
		hud.show_banner("MINI-BOSS DOWN!  CHECKPOINT!  GO  >>" if was_mini else "GO  >>", 2.5, true)
	Audio.play("go")


func _on_boss_died(b) -> void:
	alive.erase(b)
	hud.boss = null
	finished = true
	Profile.save_game()   # autosave: boss beaten (the rewards are saved again on the clear screen)
	run.xp += int(BOSS_XP * (stage_index + 1) * (Stages.HARD_XP if hard else 1.0))
	# the boss's treasure
	var drops: Array = [["gold", 1.0, 12 + stage_index * 4, 16 + stage_index * 4], ["iron", 1.0, 3, 5],
		["titanium", 1.0, 2 + int(stage_index * 0.5), 3 + int(stage_index * 0.5)], ["lootbox", 1.0, 1, 1]]
	_add_core_drop(drops)
	if hard:   # hard mode bosses carry twice the titanium
		drops.append(drops[2])
	drop_items(b.position, drops)
	# any robots still around power down
	for e in alive.duplicate():
		if is_instance_valid(e):
			e.take_hit(999, 1.0, true)
	# co-op: a knocked-out partner gets straight back up to share the win
	if not _all_down():
		for p in players:
			if p.dead:
				_respawn(p)
	hud.show_banner("GUARDIAN DEFEATED!  TRIAL CLEAR!" if quest else "STAGE CLEAR!", 0.0)
	Audio.stop_music(0.4)
	Audio.play("stage_clear")
	Engine.time_scale = 1.0
	# Give the player a moment to grab the boss's treasure (6 s at most)...
	var waited := 0.0
	while waited < 6.0 and (waited < 2.5 or _loot_left()):
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
	_collect_leftovers()
	# ...then the mech marches off the right of the screen, on to the next stage.
	if not _all_down():
		controls.visible = false
		lock_max = Cfg.stage_width + 1000.0
		var edge := camera.get_screen_center_position().x + get_viewport_rect().size.x * 0.5 / view_zoom
		for p in players:
			p.auto_exit = true
		waited = 0.0
		while waited < 7.0 and players.any(func(p): return not p.dead and p.position.x < edge + 120.0 * p.size):
			await get_tree().create_timer(0.1).timeout
			waited += 0.1
	_show_stage_clear()


## Is any of the boss's treasure still lying on the street?
func _loot_left() -> bool:
	for item in get_tree().get_nodes_in_group("pickups"):
		if item.kind in ["gold", "iron", "titanium", "lootbox"]:
			return true
	return false


## When the stage ends, everything still lying on the street is scooped up.
func _collect_leftovers() -> void:
	for item in get_tree().get_nodes_in_group("pickups"):
		if item.kind in ["gold", "iron", "titanium", "lootbox"]:
			collect(item.kind, player, item.position)
			item.queue_free()


func _show_stage_clear() -> void:
	controls.visible = false
	if quest:
		_show_trial_clear()
		return
	var gold_bonus := CLEAR_GOLD * (stage_index + 1) * (2 if hard else 1)
	var boxes := Stages.HARD_CLEAR_BOXES if hard else 1
	Profile.add("gold", gold_bonus)
	Profile.add("loot_boxes", boxes)
	var core_gift := Weapons.CORE_STAGE if Profile.has_core_gun() else 0
	Profile.add("cores", core_gift)
	if hard:
		Profile.add("lucky_boxes", boxes)
	run.xp += int(CLEAR_XP * (Stages.HARD_XP if hard else 1.0))
	var level_before: int = Profile.data.level
	var levels := Profile.add_xp(run.xp)
	var was_open: bool = Profile.hard_open()
	var cleared_list: Array = Profile.data.hard_cleared if hard else Profile.data.stages_cleared
	var first_clear: bool = not (stage_index in cleared_list)
	var nxt := Stages.next_stage(stage_index)   # (-1: the secret stage, or the last stage there is)
	var act1_end: bool = stage_index == Stages.count() - 1
	var final_bonus := 0
	if hard:
		if first_clear and act1_end:
			final_bonus = Stages.HARD_FINAL_TITANIUM
			Profile.add("titanium", final_bonus)
		Profile.hard_stage_cleared(stage_index)
	else:
		Profile.stage_cleared(stage_index)
	# stars: 1 for the clear, 1 for no knock-outs, 1 for the stage's challenge
	var earned := 1 | (0 if knocked_out else 2) | (4 if challenge_done() else 0)
	var stars_before: int = Profile.stars_of(stage_index, hard)
	Profile.add_stars(stage_index, hard, earned)
	var star_gifts: Array = Profile.claim_star_rewards()
	Profile.save_game()
	var lines := [
		"Gold: %d  (+%d bonus)    Iron: %d    Titanium: %d" % [run.gold, gold_bonus, run.iron, run.titanium],
		(("Loot boxes: %d   (+%d LUCKY boxes for a hard clear)" % [run.loot_boxes, boxes]) if hard
			else ("Loot boxes: %d   (+1 for clearing the stage)" % run.loot_boxes)) + "    XP: +%d" % run.xp,
	]
	lines.append("Stars: CLEAR %s   NO KNOCK-OUTS %s   %s %s" % ["YES", "YES" if earned & 2 else "no",
		Stages.challenge_text(stage_index, _two_players()), "YES" if earned & 4 else "no"])
	if core_gift > 0:
		lines.append("Nuke cores: +%d   (you have %d)" % [core_gift, Profile.data.cores])
	for g in star_gifts:
		lines.append("NEW %d-STAR REWARD: %s!" % [g[0], Stages.reward_text(g[1], Mechs.MECHS)])
	if levels > 0:
		lines.append("LEVEL UP!  Level %d -> %d" % [level_before, Profile.data.level])
	if stage_index == Stages.SECRET:
		lines.append("YOU CONQUERED THE CHROME CITADEL!")
	elif first_clear and nxt >= 0:
		lines.append(("NEW HARD STAGE UNLOCKED: " if hard else "NEW STAGE UNLOCKED: ") + Stages.STAGES[nxt].name)
	var buttons := []
	if nxt >= 0:
		buttons.append(["NEXT STAGE", _go_stage.bind(nxt)])
	if act1_end and hard:
		lines.append("YOU BEAT ACT 1 ON HARD MODE! YOU ARE A TRUE MECH CHAMPION!")
		if final_bonus > 0:
			lines.append("Champion's prize: +%d TITANIUM" % final_bonus)
	elif act1_end:
		lines.append("THE CITY IS SAVED! BUT A RIFT HAS OPENED...")
		if Profile.hard_open():
			lines.append("HARD MODE UNLOCKED! Pick it on the world map." if not was_open
				else "Try HARD MODE on the world map!")
	elif nxt < 0 and stage_index != Stages.SECRET:
		lines.append("YOU HAVE BEATEN EVERY STAGE SO FAR! MORE OF THE WORLD IS COMING SOON.")
	buttons.append(["PLAY AGAIN", _go_stage.bind(stage_index)])
	buttons.append(["HANGAR", _go_menu])
	var title := "SECRET STAGE CLEAR!" if stage_index == Stages.SECRET else "STAGE %d CLEAR!" % Stages.number(stage_index)
	var star_row = StarRow.new().setup(Profile.stars_of(stage_index, hard), 26.0, earned & ~stars_before)
	var panel = Ui.panel(title + ("  (HARD)" if hard else ""), lines, buttons, [star_row])
	ui_layer.add_child(panel)
	if levels > 0 or not star_gifts.is_empty():
		Audio.play("level_up")


## An Evolution Quest trial is won: its rewards and the quest's progress. After the last
## trial Dreadferno EVOLVES: the evolution show (evolution_show.gd) plays before the panel.
func _show_trial_clear() -> void:
	var trial := Stages.trial_of(stage_index)
	var first: bool = trial >= int(Profile.data.evo_trials)
	var reward: Dictionary = Stages.QUEST_REWARD[trial]
	var got: Array = []
	for k in reward:
		var amount: int = reward[k] if first else maxi(1, int(reward[k]) / 4)
		Profile.add(k, amount)
		got.append("%s +%d" % [k.to_upper(), amount])
	Profile.add("loot_boxes", 1)
	run.xp += CLEAR_XP * 2
	var level_before: int = Profile.data.level
	var levels := Profile.add_xp(run.xp)
	var evolves := Profile.quest_trial_cleared(trial)   # (saves)
	Profile.checkpoint = {}
	if evolves:
		var EvolutionShow = load("res://scripts/evolution_show.gd")
		var show = EvolutionShow.new()
		ui_layer.add_child(show)
		await show.finished
		show.queue_free()
	var done := Profile.quest_next()
	var lines := [
		("TRIAL REWARD:  " if first else "REPLAY REWARD:  ") + "   ".join(got) + "   LOOT BOX +1",
		"Picked up: gold %d, iron %d, titanium %d.    XP: +%d" % [run.gold, run.iron, run.titanium, run.xp],
		"EVOLUTION QUEST: %d of %d trials done" % [done, Stages.QUEST_TRIALS],
	]
	if levels > 0:
		lines.append("LEVEL UP!  Level %d -> %d" % [level_before, Profile.data.level])
	var buttons := []
	if evolves:
		lines.append("DREADFERNO HAS EVOLVED INTO DREADBLAZE!")
		lines.append("Dreadblaze is waiting in your HANGAR (and Dreadferno is still there too).")
		Profile.menu_screen = "hangar"
		buttons.append(["MEET DREADBLAZE", _go_menu])
	else:
		var nxt := stage_index + 1
		if trial + 1 < Stages.QUEST_TRIALS and trial + 1 <= done:
			lines.append("NEXT: TRIAL %d, %s" % [trial + 2, Stages.STAGES[nxt].name])
			buttons.append(["NEXT TRIAL", _go_stage.bind(nxt)])
		elif Profile.evolved():
			lines.append("Dreadferno has already evolved. Play the trials again any time!")
		buttons.append(["PLAY AGAIN", _go_stage.bind(stage_index)])
		buttons.append(["EVOLUTION QUEST", _go_menu])
	var title := "EVOLUTION COMPLETE!" if evolves else "TRIAL %d CLEAR!" % (trial + 1)
	var panel = Ui.panel(title, lines, buttons, [quest_track(done)])
	ui_layer.add_child(panel)
	Audio.play("level_up")


## The Evolution Quest's progress as a row of 5 blocks, lit for each trial done.
static func quest_track(done: int) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	for i in Stages.QUEST_TRIALS:
		var c := ColorRect.new()
		c.custom_minimum_size = Vector2(64, 16)
		c.color = Color("ff7a1a") if i < done else Color(0.25, 0.2, 0.22)
		if i == Stages.QUEST_TRIALS - 1 and done >= Stages.QUEST_TRIALS:
			c.color = Color("ffd84a")
		row.add_child(c)
	return row


func _on_player_died(who) -> void:
	if pvp:
		_pvp_down(who)
		return
	knocked_out = true
	if not _all_down():
		# co-op: the partner fights on, and this mech is back in a few seconds
		hud.show_banner("P%d DOWN!" % (who.pid + 1), 1.5)
		Audio.play("ko")
		who.respawn_in = RESPAWN_TIME   # counted down in _physics_process
		return
	lost = true
	for p in players:
		p.respawn_in = 0.0
	hud.show_banner("KNOCKED OUT!", 0.0)
	Audio.stop_music(0.3)
	Audio.play("ko")
	if survival:   # the end of a survival run: all the XP is kept
		_survival_over()
		return
	Profile.add_xp(int(run.xp * 0.5))    # half the XP is kept even when knocked out
	run.xp = 0
	Profile.save_game()
	await get_tree().create_timer(2.0).timeout
	controls.visible = false
	var first := "Both mechs are down! You keep everything you picked up." if players.size() > 1 else "You keep everything you picked up."
	if quest and Profile.checkpoint.is_empty():   # a trial's checkpoint saved on an earlier day
		Profile.checkpoint = Profile.quest_checkpoint(stage_index).duplicate()
	var cp: Dictionary = Profile.checkpoint
	var buttons := [["TRY AGAIN", _go_stage.bind(stage_index)], ["HANGAR", _go_menu]]
	if not cp.is_empty() and cp.stage == stage_index and cp.hard == hard:
		buttons = [["TRY FROM CHECKPOINT", _go_stage.bind(stage_index, true)], ["RESTART STAGE", _go_stage.bind(stage_index)],
			["HANGAR", _go_menu]]
	var panel = Ui.panel("KNOCKED OUT!", [first, "Try again, or visit the Hangar for a new mech."], buttons)
	ui_layer.add_child(panel)


var lost := false   # every mech is down: the stage is over


## Bring a knocked-out mech back next to a living partner, dropping in from the sky.
func _respawn(who) -> void:
	var live := _alive_players()
	if live.is_empty() or not who.dead:
		return
	var buddy = live[0]
	var x: float = clampf(buddy.position.x - 90.0 * buddy.facing, lock_min, lock_max)
	who.respawn(Vector2(x, buddy.position.y))
	hud.show_banner("P%d IS BACK!" % (who.pid + 1), 1.2)


var pause_panel = null


func _notification(what: int) -> void:
	# Android back button/gesture: pause instead of quitting the app (quit_on_go_back is off).
	# Leaving the app (home button, notifications) also pauses, so nothing hits the mech meanwhile.
	if not is_instance_valid(player):
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		toggle_pause()
	elif OS.has_feature("mobile") and pause_panel == null \
			and (what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED):
		toggle_pause()


func toggle_pause() -> void:
	if finished or _all_down():
		return
	if pause_panel != null:
		pause_panel.queue_free()
		pause_panel = null
		if is_instance_valid(sound_panel):
			sound_panel.queue_free()
		get_tree().paused = false
		controls.visible = true
		Audio.duck(false)
		return
	get_tree().paused = true
	controls.visible = false
	Audio.duck(true)
	pause_panel = Ui.panel("PAUSED", ["MECH VS MECH" if pvp else "%s: %s%s" % [Stages.label(stage_index).capitalize(), stage_def.name, "  (HARD MODE)" if hard else ""],
		("PVP ARENA: round %d   P1 %d - %d P2" % [pvp_round, pvp_wins[0], pvp_wins[1]]) if pvp
			else ("SURVIVAL ARENA: wave %d, score %d" % [sv_wave, sv_score]) if survival
			else ("Evolution Quest: checkpoints reached %d of %d" % [Stages.QUEST_CHECKPOINTS.filter(func(w): return w <= wave_index).size(), Stages.QUEST_CHECKPOINTS.size()]) if quest
			else "Challenge: %s   %s" % [Stages.challenge_text(stage_index, _two_players()), _challenge_progress()]],
		[["RESUME", toggle_pause], ["SETTINGS", _show_sound], ["START AGAIN" if survival or pvp else "RESTART STAGE", _go_stage.bind(stage_index)], ["HANGAR", _go_menu]])
	ui_layer.add_child(pause_panel)


## The SETTINGS pop-up (volumes, in-game music), on top of the pause screen.
func _show_sound() -> void:
	var p = Ui.settings_panel(func(): sound_panel.queue_free())
	sound_panel = p
	ui_layer.add_child(p)


var sound_panel = null


func _go_stage(index: int, from_checkpoint := false) -> void:
	Profile.use_checkpoint = from_checkpoint
	get_tree().paused = false
	Engine.time_scale = 1.0
	Profile.save_game()
	Profile.current_stage = index
	get_tree().reload_current_scene()


func _go_menu() -> void:
	get_tree().paused = false
	Profile.survival = false
	Profile.pvp = false
	if quest and Profile.menu_screen == "":   # back to the Evolution Quest screen
		Profile.menu_screen = "evolution"
	Audio.duck(false)
	Engine.time_scale = 1.0
	Profile.save_game()
	get_tree().change_scene_to_file("res://menu.tscn")


## Are two mechs in this stage? (Co-op is on and player 2 has joined.)
func _two_players() -> bool:
	return players.size() > 1


# ---------------------------------------------------------------- survival arena
## SURVIVAL ARENA (menu.show_survival): one locked screen of a stage, endless waves of
## robots that get tougher each wave, a boss every SV_BOSS_EVERY waves, and a score.
## It ends when every mech is down (in 2-player a mech still comes back after
## RESPAWN_TIME while the partner holds on). The best scores go in a table in the save
## (Profile.add_survival_score), one for 1 player and one for 2 players. Everything
## picked up is kept, like a stage.

var survival := false
var sv_wave := 0             # the wave being fought (1, 2, 3...)
var sv_score := 0
var sv_break := 0.0          # countdown to the next wave
var sv_label: Label          # "WAVE 3   SCORE 1250" under the HUD's resources
var sv_bosses := 0           # bosses beaten this run

const SV_ARENA_LEFT := 1150.0   # the screen of the street the arena is on
const SV_BREAK := 3.0           # seconds between waves
const SV_BOSS_EVERY := 5
## The robots that can turn up, and the first wave each one does.
const SV_KINDS := [["grunt", 1], ["shooter", 2], ["heavy", 3], ["hopper", 4], ["skitterwing", 5], ["sniper", 6], ["mortar", 7],
	["spitbloat", 8], ["crawler", 9], ["shellback", 10], ["tendrilpod", 11], ["riftbrute", 12], ["broodegg", 13], ["rift", 14]]
## Bosses in the order they come (it loops, getting tougher each time round).
const SV_BOSSES := ["wrecker", "volt", "crusher", "mower", "harvester", "wrecker2", "stinger",
	"volt2", "warden", "ape", "overlord", "idol", "scrapking"]
## Robots get this much tougher and harder-hitting with every wave.
const SV_HP_STEP := 0.15
const SV_DMG_STEP := 0.07


func _start_survival() -> void:
	_lock_arena(SV_ARENA_LEFT)
	var mid := (arena_left + arena_right) * 0.5
	for p in players:
		p.position.x = mid - 120.0 + 90.0 * p.pid
	camera.position = Vector2(mid, Cfg.BASE_HEIGHT * 0.5)
	camera.reset_smoothing()
	sv_label = Ui.label("", 26, Color("ffe066"))
	sv_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sv_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	sv_label.offset_left = -300.0
	sv_label.offset_right = 300.0
	sv_label.offset_top = 56.0
	sv_label.offset_bottom = 90.0
	ui_layer.add_child(sv_label)
	sv_break = SV_BREAK
	hud.show_banner("SURVIVAL ARENA", 2.5, true)
	_update_sv_label()


func _update_sv_label() -> void:
	sv_label.text = "WAVE %d     SCORE %d" % [maxi(sv_wave, 1), sv_score]


func _survival_score(points: int, where: Vector2) -> void:
	sv_score += points
	_update_sv_label()
	if world != null:
		var f = Floater.new()
		f.text = "+%d" % points
		f.color = Color("ffe066")
		f.position = where + Vector2(0.0, -110.0)
		world.add_child(f)


func _update_survival(delta: float) -> void:
	if lost:
		return
	if in_wave:
		spawn_timer -= delta
		if not to_spawn.is_empty() and spawn_timer <= 0.0 and alive.size() < (MAX_ON_SCREEN_COOP if _two_players() else MAX_ON_SCREEN):
			_spawn_enemy(to_spawn.pop_front())
			spawn_timer = COOP_SPAWN_GAP if _two_players() else 0.9
		if to_spawn.is_empty() and alive.is_empty():
			_survival_wave_done()
		return
	sv_break -= delta
	if sv_break <= 0.0:
		_survival_next_wave()


## The robots in wave n: more of them, and more kinds, as the waves go on.
static func survival_wave(n: int) -> Array:
	var pool: Array = []
	for k in SV_KINDS:
		if n >= k[1]:
			pool.append(k[0])
	var out: Array = []
	var count := mini(2 + n, 14)
	if n % SV_BOSS_EVERY == 0:
		count = mini(n / SV_BOSS_EVERY + 1, 6)   # a boss wave: the boss and a few helpers
	for i in count:
		# grunts stay common, the newest kinds a little rarer
		out.append(pool[mini(randi() % pool.size(), randi() % pool.size())] if randf() < 0.4 else pool.pick_random())
	return out


func _survival_next_wave() -> void:
	sv_wave += 1
	robot_hp = 1.0 + SV_HP_STEP * (sv_wave - 1)
	robot_dmg = 1.0 + SV_DMG_STEP * (sv_wave - 1)
	to_spawn = survival_wave(sv_wave)
	if _two_players():   # extra robots, like a stage's fight zones
		var extra := ceili(to_spawn.size() * COOP_EXTRA_ENEMIES)
		for i in extra:
			to_spawn.append(to_spawn[i % to_spawn.size()])
	in_wave = true
	spawn_timer = 0.3
	_update_sv_label()
	if sv_wave % SV_BOSS_EVERY == 0:
		_spawn_survival_boss()
	else:
		hud.show_banner("WAVE %d" % sv_wave, 1.5, sv_wave % SV_BOSS_EVERY == SV_BOSS_EVERY - 1)
		Audio.play("fight")


func _spawn_survival_boss() -> void:
	var round_no := sv_wave / SV_BOSS_EVERY - 1
	boss = Boss.new()
	boss.boss_id = SV_BOSSES[round_no % SV_BOSSES.size()]
	boss.hp_mult = (1.0 + 0.1 * (sv_wave - SV_BOSS_EVERY)) * (COOP_HEALTH if _two_players() else 1.0)
	boss.dmg_mult = robot_dmg * (COOP_DAMAGE if _two_players() else 1.0)
	boss.position = Vector2(arena_right + 140.0, (Cfg.LANE_TOP + Cfg.LANE_BOTTOM) * 0.5)
	boss.arena_min = arena_left + 60.0
	boss.arena_max = arena_right - 60.0
	boss.died.connect(_on_survival_boss_died)
	world.add_child(boss)
	alive.append(boss)
	hud.boss = boss
	hud.show_banner("WAVE %d  BOSS: %s" % [sv_wave, boss.display_name], 2.5, true)
	Audio.play("warning")
	Audio.play_music("boss")
	shake(10.0)


func _on_survival_boss_died(b) -> void:
	alive.erase(b)
	hud.boss = null
	boss = null
	sv_bosses += 1
	run.xp += BOSS_XP * (sv_wave / SV_BOSS_EVERY)
	_survival_score(1000 * (sv_wave / SV_BOSS_EVERY), b.position)
	var sv_drops: Array = [["gold", 1.0, 10 + sv_wave, 14 + sv_wave], ["iron", 1.0, 3, 5],
		["titanium", 1.0, 1, 2 + sv_wave / 10], ["lootbox", 1.0, 1, 1]]
	_add_core_drop(sv_drops)
	drop_items(b.position, sv_drops)
	Audio.play("stage_clear")
	Audio.play_music(STAGE_MUSIC[stage_index % STAGE_MUSIC.size()])


func _survival_wave_done() -> void:
	in_wave = false
	sv_break = SV_BREAK
	_survival_score(100 * sv_wave, Vector2((arena_left + arena_right) * 0.5, (Cfg.LANE_TOP + Cfg.LANE_BOTTOM) * 0.5))
	hud.show_banner("WAVE %d CLEARED!" % sv_wave, 2.0)
	Audio.play("go")
	# supplies drop in for the next wave: a repair kit (one each in 2-player) and an energy cell
	var mid := Vector2((arena_left + arena_right) * 0.5, (Cfg.LANE_TOP + Cfg.LANE_BOTTOM) * 0.5)
	drop_items(mid, [["repair", 1.0, players.size(), players.size()], ["energy", 0.6, 1, 1]])
	# a knocked-out partner gets back up for the next wave
	if not _all_down():
		for p in players:
			if p.dead:
				_respawn(p)
	Profile.save_game()   # autosave: after each wave


## Every mech is down: the run is over. Keep the XP, put the score in the table.
func _survival_over() -> void:
	in_wave = false
	to_spawn.clear()
	var two := players.size() > 1 or coop
	var mech_name: String = Mechs.MECHS[player.mech_id].name if Mechs.MECHS.has(player.mech_id) else ""
	run.xp += 10 * sv_wave
	var levels := Profile.add_xp(run.xp)
	var wave_reached := maxi(sv_wave, 1)
	var place := Profile.add_survival_score(2 if two else 1, sv_score, wave_reached, mech_name)
	Profile.save_game()
	await get_tree().create_timer(2.0).timeout
	controls.visible = false
	var lines := ["You reached WAVE %d and scored %d!" % [wave_reached, sv_score]]
	if place == 0:
		lines.append("NEW HIGH SCORE!")
	elif place > 0:
		lines.append("NEW: number %d on the high score table!" % (place + 1))
	lines.append("You keep everything you picked up.   XP: +%d   Bosses beaten: %d" % [run.xp, sv_bosses])
	if levels > 0:
		lines.append("LEVEL UP!  Level %d" % Profile.data.level)
	lines.append("HIGH SCORES (%s)" % ("2 PLAYERS" if two else "1 PLAYER"))
	var table: Array = Profile.survival_scores(2 if two else 1)
	for i in table.size():
		var row: Dictionary = table[i]
		lines.append("%s%d.  %d   wave %d   %s" % ["> " if i == place else "", i + 1, int(row.score), int(row.wave), row.mech])
	run.xp = 0
	var panel = Ui.panel("SURVIVAL OVER", lines,
		[["TRY AGAIN", _go_stage.bind(stage_index)], ["HANGAR", _go_menu]])
	ui_layer.add_child(panel)
	if place == 0:
		Audio.play("level_up")


# ---------------------------------------------------------------- PvP arena
## PVP ARENA (menu.show_pvp, asked for 2026-12-13): the two mechs fight EACH OTHER on one
## fixed screen. Best of 3 rounds (PVP_WINS_NEEDED), full health and half energy at the
## start of each round, PVP_ROUND_TIME seconds a round (then the mech with more health left,
## as a share of its own, wins it). Every attack hits the other mech through its stand-in
## (rival.gd), with the lane rule as usual. The camera is zoomed out 2x (PVP_ZOOM): the
## world view is drawn at full resolution instead of half (view_shrink), so everything is
## half size and sharp, and the arena is a whole PVP_WIDTH-wide screen. Cover (pvp_cover_layout,
## prop.gd "cover" kinds) is very tough and shows 4 stages of damage. Nothing is won or
## kept: no gold, no loot, no XP, so it can't change the save. Player 2 needs a controller
## (as in co-op); with none, player 2's mech just stands there until one is plugged in.

var pvp := false
var pvp_fighting := false     # hits count (rival.can_be_hit); false between rounds
var pvp_round := 0
var pvp_wins := [0, 0]
var pvp_state := ""           # "intro" (ROUND n... FIGHT!), "fight", "over" (round won), "done"
var pvp_timer := 0.0          # intro / end-of-round countdown
var pvp_clock := 0.0          # time left in the round
var pvp_energy := 0.0         # energy trickles back during a round (PVP_ENERGY_RATE a second)
var pvp_label: Label
var view_shrink := PIXEL_SCALE   # the world view's pixel size (1 in the arena: full resolution)

const PVP_ZOOM := 0.5           # everything in the arena is drawn this size
const PVP_WIDTH := 2560.0       # the arena: one screen at PVP_ZOOM
const PVP_CAMERA := Vector2(1280.0, 720.0)
const PVP_LANE_TOP := 520.0     # the deck runs from the foot of the grandstand...
const PVP_LANE_BOTTOM := 1330.0 # ...to the front of the screen
const PVP_DEPTH_SPEED := 1.8    # mechs walk up and down the deep deck this much faster
const PVP_SPAWN := [Vector2(260.0, 925.0), Vector2(2300.0, 925.0)]
## COVER: a new layout every battle (user, 2026-12-13: "evenly but randomly placed each battle",
## and more kinds). pvp_cover_layout() puts pieces in a few of the cells of a grid over the left
## half of the deck (PVP_COVER_COLS x PVP_COVER_ROWS), nudged a random amount (PVP_COVER_JITTER),
## and copies each one, the same kind, point-symmetric round the middle onto the right half, so
## neither side has the better spot. Sometimes one more piece sits in the very middle.
## A rematch reloads the stage, so it gets a new layout too.
const PVP_MIDDLE := Vector2(1280.0, 925.0)   # the middle of the deck (the layout is symmetric round it)
## A fixed layout instead of a random one (tests set it): [[kind, x, y], ...]
static var pvp_cover_fixed: Array = []
const PVP_COVER_KINDS := ["pvp_barrier", "pvp_barrier_v", "pvp_container", "pvp_container_v", "pvp_drums",
	"pvp_barrels", "pvp_crates"]
const PVP_COVER_COLS := [620.0, 940.0]
const PVP_COVER_ROWS := [665.0, 925.0, 1185.0]
const PVP_COVER_JITTER := Vector2(90.0, 60.0)
const PVP_COVER_GAP := 70.0       # at least this much room between two pieces (to walk through)
const PVP_COVER_MIDDLE := 0.7     # the chance of a piece in the middle
## The arenas (user, 2026-12-16): steel deck (above), VOLCANIC (destructible basalt cover, lava geysers) and CRYSTAL
## (indestructible crystal cover). Each has its own cover kinds (a kind may repeat: a piece is taken off the list each time).
static var pvp_arena_fixed := ""   # (tests: force an arena)
var pvp_arena := "steel"
const PVP_ARENA_KINDS := {
	"steel": ["pvp_barrier", "pvp_barrier_v", "pvp_container", "pvp_container_v", "pvp_drums", "pvp_barrels", "pvp_crates", "pvp_container_low"],
	"volcanic": ["pvp_slab", "pvp_basalt", "pvp_slab", "pvp_basalt", "pvp_slab", "pvp_basalt"],
	"crystal": ["pvp_cr_cluster", "pvp_cr_wall", "pvp_cr_spire", "pvp_cr_small", "pvp_cr_wall", "pvp_cr_spire"],
	"frost": ["pvp_fr_pillar", "pvp_fr_rocks", "pvp_fr_pillar", "pvp_fr_rocks", "pvp_fr_pillar", "pvp_fr_rocks"]}
## (REAL HEIGHTS, 2026-12-20: a tall piece is taller than the guns, 202 to 252 units up, so it stops their shots; a low one is fired over)
const PVP_TALL := {"steel": 250.0, "volcanic": 250.0, "crystal": 250.0, "frost": 250.0}   # what counts as a tall piece to hide behind
const PVP_MIDDLE_CHANCE := {"steel": 0.7, "volcanic": 0.0, "crystal": 0.7, "frost": 0.0}   # (volcanic: the middle belongs to a geyser)
## The pinned fallback layout of the lava geysers (the random one is pvp_geyser_layout): one in the middle and a pair point-symmetric round it.
const PVP_GEYSERS := [Vector2(1280.0, 925.0), Vector2(850.0, 1110.0), Vector2(1710.0, 740.0)]
const PVP_GEYSER_CLEAR := Vector2(150.0, 130.0)   # cover this close to a vent (x, y) is moved elsewhere
const PVP_GEYSER_PHASE := [3.0, 0.0, 0.0]        # where in their cycle each vent starts (the sides erupt together, the middle in between)
## Lava geysers (user, 2026-12-17: "the cracks should only ever draw completely on the grey rock areas ... evenly distributed
## across the arena, although the positions can be random for each arena"): a NEW layout every battle, from the same rng as the
## cover. pvp_geyser_layout() makes a point-symmetric pair round PVP_MIDDLE (one in the left third, its twin in the right third,
## so the arena stays fair) and one more near the middle line, in the row the pair leaves free (so they are not in one line).
## A spot is only taken when the WHOLE drawn fissure (PVP_GEYSER_FOOT, bigger than the biggest drawn crack, with a margin) lies on
## grey rock of the floor picture (no glowing lava and no red hex-gap edge under it, read from the same mask as the lava damage),
## and it keeps clear of the cover, the start spots, the edges and the other vents. PVP_GEYSERS is the pinned fallback layout.
const PVP_GEYSER_COUNT := 3
const PVP_GEYSER_FOOT := Vector2(128.0, 60.0)    # half size (x, y) of the ellipse that must be bare rock (the drawn crack is about 96 x 36 units: a margin of 4 mask pixels)
const PVP_GEYSER_X := Vector2(420.0, 2140.0)     # vents stay between these x (the edges and the start spots)
const PVP_GEYSER_Y := Vector2(600.0, 1250.0)
const PVP_GEYSER_SPAWN_CLEAR := 320.0
const PVP_GEYSER_APART := 480.0                  # at least this far between two vents
static var pvp_geysers_fixed: Array = []         # tests pin a layout: [Vector2, ...] (first = the lone one, then the pair)
static var pvp_geyser_spots: Array = []          # this battle's vents
static var pvp_geyser_tries := 0                 # candidates tried by the last layout (for the notes)
static var _lava_cache: Image = null


static func pvp_lava_image() -> Image:
	if _lava_cache == null:
		_lava_cache = (load("res://art/pvp_arena/volcanic_floor_lava.png") as Texture2D).get_image()
		_lava_cache.convert(Image.FORMAT_RGBA8)
	return _lava_cache


## Is the whole fissure footprint round `at` bare grey rock? (sampled every 8 units, same mapping as pvp_lava_at)
static func geyser_on_rock(img: Image, at: Vector2) -> bool:
	var f := PVP_GEYSER_FOOT + Vector2(8.0, 8.0)   # (+ one sample step, so nothing slips between the samples)
	var y := -f.y
	while y <= f.y:
		var x := -f.x
		while x <= f.x:
			if (x * x) / (f.x * f.x) + (y * y) / (f.y * f.y) <= 1.0:
				var px: Vector2i = PvpArenaArt.floor_pixel(at + Vector2(x, y), img.get_width(), img.get_height())
				if not PvpArenaArt.is_rock_pixel(img.get_pixelv(px)):
					return false
			x += 8.0
		y += 8.0
	return true


static func _geyser_ok(img: Image, at: Vector2, others: Array, cover: Array) -> bool:
	if at.x < PVP_GEYSER_X.x or at.x > PVP_GEYSER_X.y or at.y < PVP_GEYSER_Y.x or at.y > PVP_GEYSER_Y.y:
		return false
	for s in PVP_SPAWN:
		if at.distance_to(s) < PVP_GEYSER_SPAWN_CLEAR:
			return false
	for o in others:
		if at.distance_to(o) < PVP_GEYSER_APART:
			return false
	for e in cover:
		var me: Dictionary = Prop.KINDS[e[0]]
		if absf(e[1] - at.x) < me.half_w + PVP_GEYSER_CLEAR.x + PVP_GEYSER_FOOT.x * 0.5 and absf(e[2] - at.y) < me.half_d + PVP_GEYSER_CLEAR.y + PVP_GEYSER_FOOT.y * 0.5:
			return false
	return geyser_on_rock(img, at)


## [lone vent, pair one, pair two] (PVP_GEYSER_COUNT of them). cover: cover pieces already placed (tests pin those).
static func pvp_geyser_layout(rng: RandomNumberGenerator, img: Image, cover: Array = []) -> Array:
	pvp_geyser_tries = 0
	var bands := [Vector2(620.0, 800.0), Vector2(800.0, 1050.0), Vector2(1050.0, 1230.0)]
	for attempt in 60:
		# the pair: the left third, any row; its twin is point-symmetric round the middle (right third, mirrored row)
		var band: Vector2 = bands[rng.randi() % 3]
		var pair: Array = []
		for t in 40:
			pvp_geyser_tries += 1
			var a := Vector2(rng.randf_range(PVP_GEYSER_X.x, 1010.0), rng.randf_range(band.x, band.y))
			var b: Vector2 = PVP_MIDDLE * 2.0 - a
			if _geyser_ok(img, a, [], cover) and _geyser_ok(img, b, [a], cover):
				pair = [a, b]
				break
		if pair.is_empty():
			continue
		var out: Array = []
		# the third: near the middle line, in a row away from the pair (not all in one line)
		for t in 60:
			pvp_geyser_tries += 1
			var c := Vector2(rng.randf_range(1050.0, 1510.0), rng.randf_range(PVP_GEYSER_Y.x, PVP_GEYSER_Y.y))
			if absf(c.y - pair[0].y) < 160.0 and absf(c.y - pair[1].y) < 160.0:
				continue
			if _geyser_ok(img, c, pair, cover):
				out = [c, pair[0], pair[1]]
				break
		if not out.is_empty():
			return out
	# no luck by chance: the best spot of a grid over the whole deck (the one farthest from the others)
	var out: Array = []
	for n in PVP_GEYSER_COUNT:
		var best := Vector2.ZERO
		var best_d := -1.0
		var gy := PVP_GEYSER_Y.x
		while gy <= PVP_GEYSER_Y.y:
			var gx := PVP_GEYSER_X.x
			while gx <= PVP_GEYSER_X.y:
				var at := Vector2(gx, gy)
				pvp_geyser_tries += 1
				var d := 99999.0
				for o in out:
					d = minf(d, at.distance_to(o))
				if d > best_d and _geyser_ok(img, at, out, cover):
					best_d = d
					best = at
				gx += 40.0
			gy += 40.0
		if best_d >= 0.0:
			out.append(best)
	return out if out.size() == PVP_GEYSER_COUNT else PVP_GEYSERS.duplicate()

## The volcanic floor's glowing cracks hurt (user, 2026-12-16): a mech standing on the ground on lava takes PVP_LAVA_DAMAGE every
## PVP_LAVA_TICK seconds, unless it is jumping (or dashing or diving) or standing on cover. Both players the same, no stun or
## knock-back, not counted in the match stats. The feet cover PVP_LAVA_FOOT units (5 points) so thin cracks are fair. Guesses, untested.
const PVP_LAVA_DAMAGE := 3
const PVP_LAVA_TICK := 0.3
const PVP_LAVA_FOOT := 18.0
const PVP_LAVA_AIR := 6.0   # higher than this above the ground = jumping, safe
var pvp_lava_img: Image = null
var pvp_lava_timer := [0.0, 0.0]

## [[kind, x, y], ...] for one battle. rng: pass a seeded one for a fixed layout (tests).
static func pvp_cover_layout(rng: RandomNumberGenerator, arena := "steel") -> Array:
	for attempt in 40:
		var out: Array = []
		# each kind at most once (a pair, or the middle piece), in a random order
		var kinds: Array = PVP_ARENA_KINDS[arena].duplicate()
		for i in range(kinds.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var t = kinds[i]
			kinds[i] = kinds[j]
			kinds[j] = t
		if rng.randf() < PVP_MIDDLE_CHANCE[arena]:
			out.append([kinds.pop_back(), PVP_MIDDLE.x, PVP_MIDDLE.y])
		var cells: Array = []
		for cx in PVP_COVER_COLS:
			for cy in PVP_COVER_ROWS:
				cells.append(Vector2(cx, cy))
		for i in range(cells.size() - 1, 0, -1):   # shuffle (with rng, so a seed fixes the layout)
			var j := rng.randi() % (i + 1)
			var c: Vector2 = cells[i]
			cells[i] = cells[j]
			cells[j] = c
		var want := out.size() + 2 * (3 + rng.randi() % 2)   # 3 or 4 pairs
		for cell in cells:
			if out.size() >= want:
				break
			if kinds.is_empty():
				break
			var kind: String = kinds.back()
			for tries in (24 if arena == "volcanic" else 8):
				var at: Vector2 = cell + Vector2(rng.randf_range(-1.0, 1.0) * PVP_COVER_JITTER.x, rng.randf_range(-1.0, 1.0) * PVP_COVER_JITTER.y)
				var twin: Vector2 = PVP_MIDDLE * 2.0 - at
				if _cover_fits(out, kind, at) and _cover_fits(out, kind, twin) and _geyser_clear(arena, kind, at) and _geyser_clear(arena, kind, twin) and _cover_fits([[kind, at.x, at.y]], kind, twin) and _cover_on_rock(arena, kind, at) and _cover_on_rock(arena, kind, twin):
					out.append([kind, at.x, at.y])
					out.append([kind, twin.x, twin.y])
					kinds.pop_back()
					break
		# a mix: at least one tall piece to hide behind and one low one to shoot over
		var tall := 0
		var low := 0
		for e in out:
			if Prop.KINDS[e[0]].height > PVP_TALL[arena]:
				tall += 1
			else:
				low += 1
		if out.size() >= 6 and tall > 0 and low > 0:
			return out
	if arena == "volcanic":
		return _volcanic_cover_search()
	return [["pvp_crates", 1280.0, 925.0], ["pvp_barrier", 820.0, 690.0], ["pvp_barrier", 1740.0, 1160.0]]


## Volcanic cover (user, 2026-12-17: the same rule as the vents): the whole base of a piece (its width and depth plus
## PVP_COVER_ROCK_MARGIN, sampled like the geyser footprint) must be bare grey rock of the lava mask.
const PVP_COVER_ROCK_MARGIN := 24.0

static func _cover_on_rock(arena: String, kind: String, at: Vector2) -> bool:
	if arena != "volcanic":
		return true
	var img: Image = pvp_lava_image()
	var me: Dictionary = Prop.KINDS[kind]
	var hw: float = me.half_w + PVP_COVER_ROCK_MARGIN + 8.0
	var hd: float = me.half_d + PVP_COVER_ROCK_MARGIN + 8.0
	var y := -hd
	while y <= hd:
		var x := -hw
		while x <= hw:
			var px: Vector2i = PvpArenaArt.floor_pixel(at + Vector2(x, y), img.get_width(), img.get_height())
			if not PvpArenaArt.is_rock_pixel(img.get_pixelv(px)):
				return false
			x += 8.0
		y += 8.0
	return true


## The last resort when random tries all failed (volcanic only): three symmetric pairs on the best rock found by a grid search
## over the left half (a tall basalt stack and two low slabs), each as far from the others and the vents as it can be.
static func _volcanic_cover_search() -> Array:
	var out: Array = []
	for kind in ["pvp_basalt", "pvp_slab", "pvp_slab"]:
		var best := Vector2.ZERO
		var best_d := -1.0
		var gy := 620.0
		while gy <= 1230.0:
			var gx := 460.0
			while gx <= 1100.0:
				var at := Vector2(gx, gy)
				var twin: Vector2 = PVP_MIDDLE * 2.0 - at
				var d := 99999.0
				for e in out:
					d = minf(d, at.distance_to(Vector2(e[1], e[2])))
					d = minf(d, twin.distance_to(Vector2(e[1], e[2])))
				for s in PVP_SPAWN:
					d = minf(d, at.distance_to(s))
				if d > best_d and _cover_fits(out, kind, at) and _cover_fits(out, kind, twin) and _geyser_clear("volcanic", kind, at) \
						and _geyser_clear("volcanic", kind, twin) and _cover_on_rock("volcanic", kind, at) and _cover_on_rock("volcanic", kind, twin) \
						and d >= 250.0 and _cover_fits([[kind, at.x, at.y]], kind, twin):
					best_d = d
					best = at
				gx += 40.0
			gy += 40.0
		if best_d >= 0.0:
			out.append([kind, best.x, best.y])
			out.append([kind, PVP_MIDDLE.x * 2.0 - best.x, PVP_MIDDLE.y * 2.0 - best.y])
	return out


static func _geyser_clear(arena: String, kind: String, at: Vector2) -> bool:
	if arena != "volcanic":
		return true
	var me: Dictionary = Prop.KINDS[kind]
	for g in (pvp_geyser_spots if not pvp_geyser_spots.is_empty() else PVP_GEYSERS):
		if absf(g.x - at.x) < me.half_w + PVP_GEYSER_CLEAR.x and absf(g.y - at.y) < me.half_d + PVP_GEYSER_CLEAR.y:
			return false
	return true


static func _cover_fits(placed: Array, kind: String, at: Vector2) -> bool:
	var me: Dictionary = Prop.KINDS[kind]
	for e in placed:
		var other: Dictionary = Prop.KINDS[e[0]]
		if absf(e[1] - at.x) < me.half_w + other.half_w + PVP_COVER_GAP \
				and absf(e[2] - at.y) < me.half_d + other.half_d + PVP_COVER_GAP:
			return false
	return true


var pvp_cover: Array = []   # this battle's layout (pvp_cover_layout)
var pvp_wins_needed := 2      # best of 3 (Profile.pvp_opts, set in _start_pvp)
var pvp_round_secs := 90.0
var pvp_names := ["PLAYER 1", "PLAYER 2"]
var pvp_stats := [{"hits": 0, "dmg": 0, "kills": 0}, {"hits": 0, "dmg": 0, "kills": 0}]   # per mech, whole match (kills: MOB FRENZY robots)

## ---- PVP VARIETY (user, 2026-12-19; PVP RULES in the menu, Profile.pvp_opts mode / dmg / twist; docs/architecture.md "PvP variety")
## DAMAGE: the mechs do pvp_dmg of their normal damage to each other (Player.pvp_hit; hazards and robots are not changed).
## TWIST: "mob" MOB FRENZY (mobs of robots charge in and attack everyone; whoever smashes one gets it in the end stats),
##   "lowgrav" LOW GRAVITY, "turbo" TURBO; the option "random" picks a different one every round (pvp_twist is this round's).
## MODE "zones" = ZONE CONTROL (pvp_zone.gd): stand in the glowing zone alone to score PVP_ZONE_RATE points a second, the
##   zone moves every few seconds, first to PVP_ZONE_TARGET takes the round (time up: more points). A knocked-out mech
##   is back after PVP_ZONE_RESPAWN seconds and the other side gets PVP_ZONE_KO_POINTS.
## The CRYSTAL arena has LIGHTNING STRIKES (pvp_lightning.gd), in every mode. All numbers are guesses, not playtested.
var pvp_mode := "duel"
var pvp_dmg := 1.0
var pvp_hats := false   # the SANTA HATS option (user, 2026-12-19; santa_hat.gd, drawn by Player._draw)
var pvp_twist_opt := "none"
var pvp_twist := "none"
const PVP_TWIST_POOL := ["mob", "lowgrav", "turbo"]   # what RANDOM picks from
const PVP_LOWGRAV := 0.45          # gravity in LOW GRAVITY (jumps go about twice as high and hang)
const PVP_TURBO_SPEED := 1.4       # TURBO: mechs move this much faster...
const PVP_TURBO_ENERGY := 2.0      # ...and the special meter fills this much faster
const PVP_MOB_FIRST := 3.0         # MOB FRENZY: seconds into the round before the first mob
const PVP_MOB_GAP := 8.0           # seconds between mobs
const PVP_MOB_SIZE := 4            # robots in a mob
const PVP_MOB_MAX := 8             # never more robots than this in the arena
const PVP_MOB_KINDS := ["grunt", "grunt", "grunt", "grunt", "shooter", "shooter", "hopper", "hopper", "heavy"]
const PVP_MOB_HEALTH := 1.0        # robot health and damage in the arena (1 = as in an early stage, alone)
const PVP_MOB_DAMAGE := 1.0
const PVP_MOB_SPEED := 1.4
var pvp_mob_timer := 0.0
const PVP_ZONE_RATE := 5.0
const PVP_ZONE_TARGET := 100
const PVP_ZONE_RESPAWN := 3.0
const PVP_ZONE_KO_POINTS := 10
const PVP_ZONE_X := Vector2(420.0, 2140.0)   # zones come up between these (clear of the edges)
const PVP_ZONE_Y := Vector2(640.0, 1220.0)
const PVP_ZONE_APART := 600.0      # a zone moves at least this far
var pvp_points := [0.0, 0.0]
var pvp_respawn := [0.0, 0.0]
var pvp_zone = null
const PVP_STORM_GAP := Vector2(2.5, 4.5)   # CRYSTAL: seconds between lightning strikes (random in this range)
const PVP_STORM_AIMED := 0.5       # the chance a strike is aimed at where a mech is standing (else anywhere on the floor)
const PVP_STORM_FIRST := 4.0
var pvp_storm_timer := 0.0
static var pvp_storm_off := false  # (tests that need a quiet crystal arena)


## ZONE CONTROL: the mech `pid` held the zone alone for `delta` seconds.
func pvp_zone_score(pid: int, delta: float) -> void:
	if pvp_state != "fight":
		return
	pvp_points[pid] += PVP_ZONE_RATE * delta
	if pvp_points[pid] >= PVP_ZONE_TARGET:
		pvp_points[pid] = PVP_ZONE_TARGET
		_pvp_round_won(pid, "%s HOLDS THE ZONE!" % pvp_names[pid])


## Where the zone comes up next: a random spot on open floor (not on cover or a geyser), a good way from `from`.
func pvp_zone_spot(from: Vector2) -> Vector2:
	var best := PVP_MIDDLE
	var best_d := -1.0
	for attempt in 40:
		var at := Vector2(randf_range(PVP_ZONE_X.x, PVP_ZONE_X.y), randf_range(PVP_ZONE_Y.x, PVP_ZONE_Y.y))
		var ok := true
		for e in pvp_cover:
			var k: Dictionary = Prop.KINDS[e[0]]
			if absf(e[1] - at.x) < k.half_w + 150.0 and absf(e[2] - at.y) < k.half_d + 80.0:
				ok = false
		for g in pvp_geyser_spots:
			if absf(g.x - at.x) < 260.0 and absf(g.y - at.y) < 140.0:
				ok = false
		if not ok:
			continue
		var d := at.distance_to(from)
		if d >= PVP_ZONE_APART:
			return at
		if d > best_d:
			best_d = d
			best = at
	return best


## This round's twist put on the mechs (and taken off again: every round starts from the mech's own numbers).
func _pvp_apply_twist() -> void:
	for p in players:
		if not p.has_meta("pvp_speed"):
			p.set_meta("pvp_speed", Vector2(p.speed_x, p.speed_y))
		var base: Vector2 = p.get_meta("pvp_speed")
		var fast := PVP_TURBO_SPEED if pvp_twist == "turbo" else 1.0
		p.speed_x = base.x * fast
		p.speed_y = base.y * fast
		p.gravity_scale = PVP_LOWGRAV if pvp_twist == "lowgrav" else 1.0


## The robots of MOB FRENZY (not the mechs' stand-ins).
func pvp_robots() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(e): return not e.is_in_group("rivals"))


func _pvp_clear_robots() -> void:
	for e in pvp_robots():
		e.queue_free()
	for b in get_tree().get_nodes_in_group("pvp_strikes"):
		if not b.struck:
			b.queue_free()


## MOB FRENZY: a mob runs in from one side every PVP_MOB_GAP seconds. They go for the nearest mech, whoever it is.
func _update_pvp_mob(delta: float) -> void:
	if pvp_twist != "mob":
		return
	pvp_mob_timer -= delta
	if pvp_mob_timer > 0.0:
		return
	pvp_mob_timer = PVP_MOB_GAP
	var room: int = PVP_MOB_MAX - pvp_robots().size()
	if room <= 0:
		return
	var side := -1.0 if randf() < 0.5 else 1.0
	for i in mini(PVP_MOB_SIZE, room):
		var e = Enemy.new()
		e.kind = PVP_MOB_KINDS.pick_random()
		e.hp_mult = PVP_MOB_HEALTH
		e.dmg_mult = PVP_MOB_DAMAGE
		e.speed_mult = PVP_MOB_SPEED   # (they RUN in)
		e.position = Vector2((-80.0 - 70.0 * i) if side < 0.0 else (PVP_WIDTH + 80.0 + 70.0 * i), randf_range(Cfg.LANE_TOP + 40.0, Cfg.LANE_BOTTOM - 40.0))
		e.arena_min = 40.0
		e.arena_max = PVP_WIDTH - 40.0
		e.died.connect(_on_enemy_died)
		world.add_child(e)
	hud.show_banner("MOB INCOMING!", 1.0)
	Audio.play("summon")


## CRYSTAL arena: a lightning strike every few seconds, half of them aimed at where a mech is standing right now.
func _update_pvp_storm(delta: float) -> void:
	if pvp_arena != "crystal" or pvp_storm_off:
		return
	pvp_storm_timer -= delta
	if pvp_storm_timer > 0.0:
		return
	pvp_storm_timer = randf_range(PVP_STORM_GAP.x, PVP_STORM_GAP.y)
	var at := Vector2(randf_range(200.0, PVP_WIDTH - 200.0), randf_range(Cfg.LANE_TOP + 40.0, Cfg.LANE_BOTTOM - 40.0))
	var up: Array = _alive_players()
	if not up.is_empty() and randf() < PVP_STORM_AIMED:
		at = up.pick_random().position + Vector2(randf_range(-30.0, 30.0), randf_range(-15.0, 15.0))
	pvp_strike_at(at)


## ---- FROST arena (user, 2026-12-19; picks C2, C11, C7, C8, C10): SLIPPERY ICE patches (pvp_ice.gd) that the mechs
## slide on, and a BLIZZARD (pvp_blizzard.gd) whose gusts shove everyone sideways. Numbers are guesses.
const PVP_ICE_COUNT := 5            # patches: one near the middle and two point-symmetric pairs
const PVP_ICE_X := Vector2(380.0, 2180.0)
const PVP_ICE_Y := Vector2(640.0, 1230.0)
const PVP_ICE_APART := Vector2(380.0, 200.0)   # patches keep this far from each other (x, y)
const PVP_ICE_SPAWN_CLEAR := 300.0
static var pvp_ice_fixed: Array = []   # tests pin the patches
var pvp_ice_spots: Array = []
var pvp_blizzard = null


func _pvp_ice_ok(at: Vector2, placed: Array) -> bool:
	if at.x < PVP_ICE_X.x or at.x > PVP_ICE_X.y or at.y < PVP_ICE_Y.x or at.y > PVP_ICE_Y.y:
		return false
	for s in PVP_SPAWN:
		if at.distance_to(s) < PVP_ICE_SPAWN_CLEAR:
			return false
	for o in placed:
		if absf(o.x - at.x) < PVP_ICE_APART.x and absf(o.y - at.y) < PVP_ICE_APART.y:
			return false
	for e in pvp_cover:
		var k: Dictionary = Prop.KINDS[e[0]]
		if absf(e[1] - at.x) < k.half_w + 170.0 and absf(e[2] - at.y) < k.half_d + 95.0:
			return false
	return true


## A new, fair layout every battle: a patch near the middle, then pairs mirrored through the middle of the deck.
func pvp_ice_layout() -> Array:
	var out: Array = []
	for attempt in 40:
		var c: Vector2 = PVP_MIDDLE + Vector2(randf_range(-80.0, 80.0), randf_range(-120.0, 120.0))
		if _pvp_ice_ok(c, out):
			out.append(c)
			break
	for attempt in 200:
		if out.size() >= PVP_ICE_COUNT:
			break
		var a := Vector2(randf_range(PVP_ICE_X.x, PVP_MIDDLE.x - 200.0), randf_range(PVP_ICE_Y.x, PVP_ICE_Y.y))
		var b: Vector2 = PVP_MIDDLE * 2.0 - a
		if _pvp_ice_ok(a, out) and _pvp_ice_ok(b, out + [a]):
			out.append(a)
			out.append(b)
	return out


func _build_pvp_frost() -> void:
	pvp_ice_spots = pvp_ice_fixed.duplicate() if not pvp_ice_fixed.is_empty() else pvp_ice_layout()
	var Ice = preload("res://scripts/pvp_ice.gd")
	for i in pvp_ice_spots.size():
		var patch = Ice.new()
		patch.position = pvp_ice_spots[i]
		patch.flip = i % 2 == 1
		world.add_child(patch)
	pvp_blizzard = preload("res://scripts/pvp_blizzard.gd").new()
	stage.add_child(pvp_blizzard)


## Is that floor position on slippery ice?
func pvp_on_ice(at: Vector2) -> bool:
	for patch in get_tree().get_nodes_in_group("pvp_ice"):
		if patch.covers(at):
			return true
	return false


## Every frame of a FROST round: who is sliding, and the blizzard's shove (harder on ice, none in the air or on cover).
func _update_pvp_frost(_delta: float) -> void:
	if pvp_arena != "frost":
		return
	var wind: float = pvp_blizzard.wind() if pvp_blizzard != null else 0.0
	for p in players:
		var grounded: bool = p.height <= p.floor_h + 1.0 and p.floor_h <= 1.0
		p.on_ice = grounded and pvp_on_ice(p.position)
		p.push = Vector2(wind * (pvp_blizzard.PVP_GUST_ICE if p.on_ice else 1.0), 0.0) if not p.dead else Vector2.ZERO


func pvp_strike_at(at: Vector2):
	var bolt = preload("res://scripts/pvp_lightning.gd").new()
	bolt.position = at
	world.add_child(bolt)
	return bolt


## The mech `by` (0 or 1) landed a hit for `damage` (called from Player.pvp_hit).
func pvp_count_hit(by: int, damage: int) -> void:
	if pvp and by >= 0 and by < 2 and pvp_state == "fight":
		pvp_stats[by].hits += 1
		pvp_stats[by].dmg += damage
const PVP_INTRO := 2.2
const PVP_ROUND_END := 3.0
const PVP_START_ENERGY := 50
const PVP_ENERGY_RATE := 3.0
const PVP_EVEN_HP := 200   # EVEN MATCH: both mechs get this health (menu.show_pvp switch, Profile.data.pvp_even, default on)


## The arena backdrop is baked ONCE into a texture (like the street layers, _make_layer): drawn live,
## its few hundred floor panels cost the tablet ~300 draw calls and a third of its frame rate.
## Baked at half size (PVP_ZOOM), which is exactly the screen's pixel size in the arena.
const PVP_BAKE_RECT := Rect2(-200.0, -200.0, 2960.0, 1840.0)   # the part of the arena the camera can see

func _build_pvp_backdrop() -> void:
	var art = PvpArenaArt.new()
	art.arena = pvp_arena
	if pvp_arena == "volcanic":
		pvp_lava_img = (load("res://art/pvp_arena/volcanic_floor_lava.png") as Texture2D).get_image()
		pvp_lava_img.convert(Image.FORMAT_RGBA8)
	var bake := SubViewport.new()
	bake.disable_3d = true
	bake.size = Vector2i(ceili(PVP_BAKE_RECT.size.x * PVP_ZOOM), ceili(PVP_BAKE_RECT.size.y * PVP_ZOOM))
	bake.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	bake.render_target_update_mode = SubViewport.UPDATE_ONCE
	var holder := Node2D.new()
	holder.scale = Vector2(PVP_ZOOM, PVP_ZOOM)
	holder.position = -PVP_BAKE_RECT.position * PVP_ZOOM
	holder.add_child(art)
	bake.add_child(holder)
	add_child(bake)   # outside the stage view; it only renders once
	var picture := Sprite2D.new()
	picture.texture = bake.get_texture()
	picture.centered = false
	picture.position = PVP_BAKE_RECT.position
	picture.scale = Vector2.ONE / PVP_ZOOM
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.z_index = -100
	stage.add_child(picture)


## Is this floor position on glowing lava (any of the 5 points under a mech's feet)? Only the volcanic arena has lava.
func pvp_lava_at(pos: Vector2) -> bool:
	if pvp_lava_img == null:
		return false
	for off in [Vector2.ZERO, Vector2(PVP_LAVA_FOOT, 0.0), Vector2(-PVP_LAVA_FOOT, 0.0), Vector2(0.0, PVP_LAVA_FOOT * 0.6), Vector2(0.0, -PVP_LAVA_FOOT * 0.6)]:
		var px: Vector2i = PvpArenaArt.floor_pixel(pos + off, pvp_lava_img.get_width(), pvp_lava_img.get_height())
		if PvpArenaArt.is_lava_pixel(pvp_lava_img.get_pixelv(px)):
			return true
	return false


## Does the lava burn this mech right now? (on the ground, on lava, not on cover, not dashing or diving)
func pvp_lava_burns(p) -> bool:
	return pvp_lava_img != null and not p.dead and p.floor_h <= 1.0 and p.height <= p.floor_h + PVP_LAVA_AIR \
		and p.dash_timer <= 0.0 and not p.diving and pvp_lava_at(p.position)


func _update_pvp_lava(delta: float) -> void:
	if pvp_lava_img == null:
		return
	for p in players:
		if not pvp_lava_burns(p):
			pvp_lava_timer[p.pid] = 0.0
			continue
		pvp_lava_timer[p.pid] -= delta
		if pvp_lava_timer[p.pid] <= 0.0:
			pvp_lava_timer[p.pid] = PVP_LAVA_TICK
			if p.pvp_hittable():
				p.pvp_hit(PVP_LAVA_DAMAGE, 0.0, false, true, true)
				Cfg.sparks(world, p.position, 20.0, 0.0, Color("ff7a1a"), 3)
				Audio.play("sizzle", 1.0, -4.0)


## The volcanic arena's three lava geysers (pvp_geyser.gd), staggered, point-symmetric round the middle.
func _build_pvp_geysers() -> void:
	var Geyser = preload("res://scripts/pvp_geyser.gd")
	for i in pvp_geyser_spots.size():
		var g = Geyser.new()
		g.position = pvp_geyser_spots[i]
		g.variant = i
		g.clock = PVP_GEYSER_PHASE[i]
		g.set_meta("start_clock", PVP_GEYSER_PHASE[i])
		world.add_child(g)


func _start_pvp() -> void:
	var o: Dictionary = Profile.pvp_opts()
	pvp_wins_needed = o.wins
	pvp_round_secs = float(o.time)
	pvp_names = [o.p1, o.p2]
	pvp_mode = o.mode
	pvp_dmg = float(o.dmg) / 100.0
	pvp_hats = o.hats
	pvp_twist_opt = o.twist
	if pvp_mode == "zones":
		pvp_zone = preload("res://scripts/pvp_zone.gd").new()
		pvp_zone.colors = PLAYER_COLORS
		pvp_zone.position = PVP_MIDDLE
		world.add_child(pvp_zone)
	lock_min = 60.0
	lock_max = PVP_WIDTH - 60.0
	camera.limit_left = int(PVP_CAMERA.x - PVP_WIDTH)
	camera.limit_right = int(PVP_CAMERA.x + PVP_WIDTH)
	camera.position_smoothing_enabled = false
	camera.position = PVP_CAMERA
	camera.reset_smoothing()
	pvp_label = Ui.label("", 26, Color("ffe066"))
	pvp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pvp_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	pvp_label.offset_left = -300.0
	pvp_label.offset_right = 300.0
	pvp_label.offset_top = 56.0
	pvp_label.offset_bottom = 90.0 if o.mode != "zones" else 124.0
	ui_layer.add_child(pvp_label)
	_pvp_new_round()


func _pvp_new_round() -> void:
	pvp_round += 1
	pvp_state = "intro"
	pvp_timer = PVP_INTRO
	pvp_clock = pvp_round_secs
	pvp_fighting = false
	for r in get_tree().get_nodes_in_group("rivals"):
		r.burn_timer = 0.0
	for g in get_tree().get_nodes_in_group("pvp_geysers"):   # (every round starts with the vents quiet)
		g.clock = g.get_meta("start_clock")
	_pvp_clear_robots()
	pvp_points = [0.0, 0.0]
	pvp_respawn = [0.0, 0.0]
	pvp_mob_timer = PVP_MOB_FIRST
	pvp_storm_timer = PVP_STORM_FIRST
	if pvp_twist_opt == "random":   # a different twist every round
		var pool: Array = PVP_TWIST_POOL.filter(func(t): return t != pvp_twist)
		pvp_twist = pool.pick_random()
	else:
		pvp_twist = pvp_twist_opt
	_pvp_apply_twist()
	if pvp_zone != null:
		pvp_zone.move_to(pvp_zone_spot(pvp_zone.position) if pvp_round > 1 else PVP_MIDDLE if pvp_arena != "volcanic" else pvp_zone_spot(PVP_SPAWN[0]))
	for p in players:
		p.max_hp = PVP_EVEN_HP if Profile.data.get("pvp_even", true) else int(Mechs.MECHS[p.mech_id].hp)   # EVEN MATCH (user 2026-12-16)
		p.respawn(PVP_SPAWN[p.pid])
		p.height = 0.0   # (no drop from the sky: they line up for the round)
		p.facing = 1.0 if p.pid == 0 else -1.0
		p.invuln_timer = 0.0
		p.revives_left = 1 if Mechs.MECHS[p.mech_id].get("revive", false) else 0
		p.energy = PVP_START_ENERGY
		p.energy_changed.emit(p.energy, p.MAX_ENERGY)
	var last: bool = pvp_wins[0] == pvp_wins_needed - 1 and pvp_wins[1] == pvp_wins_needed - 1
	var what: String = "FINAL ROUND!" if last else "ROUND %d" % pvp_round
	if pvp_twist != "none":
		what += "   " + Profile.PVP_TWIST_NAMES[pvp_twist] + "!"
	elif pvp_mode == "zones" and pvp_round == 1:
		what += "   HOLD THE ZONE!"
	hud.show_banner(what, PVP_INTRO - 0.4, last)
	Audio.play("warning")
	_update_pvp_label()


func _update_pvp_label() -> void:
	if pvp_label != null:
		pvp_label.text = "%s  %d  -  %d  %s      ROUND %d      %d" % [pvp_names[0], pvp_wins[0], pvp_wins[1], pvp_names[1], pvp_round, ceili(maxf(pvp_clock, 0.0))]
		if pvp_mode == "zones":
			pvp_label.text += "\nZONE   %d  -  %d   (first to %d)" % [int(pvp_points[0]), int(pvp_points[1]), PVP_ZONE_TARGET]


func _update_pvp(delta: float) -> void:
	match pvp_state:
		"intro":
			pvp_timer -= delta
			if pvp_timer <= 0.0:
				pvp_state = "fight"
				pvp_fighting = true
				hud.show_banner("FIGHT!", 1.0, true)
				Audio.play("fight")
		"fight":
			pvp_clock -= delta
			_update_pvp_lava(delta)
			_update_pvp_frost(delta)
			_update_pvp_mob(delta)
			_update_pvp_storm(delta)
			for p in players:   # ZONE CONTROL: a knocked-out mech comes back
				if pvp_respawn[p.pid] > 0.0:
					pvp_respawn[p.pid] -= delta
					if pvp_respawn[p.pid] <= 0.0 and pvp_state == "fight":
						p.respawn(PVP_SPAWN[p.pid])
						p.facing = 1.0 if p.pid == 0 else -1.0
			if pvp_state != "fight":
				return   # (the zone was won this frame)
			pvp_energy += delta * PVP_ENERGY_RATE * (PVP_TURBO_ENERGY if pvp_twist == "turbo" else 1.0)
			if pvp_energy >= 1.0:
				for p in players:
					if not p.dead:
						p.add_energy(int(pvp_energy))
				pvp_energy -= floorf(pvp_energy)
			if pvp_clock <= 0.0:
				_pvp_time_up()
		"over":
			pvp_timer -= delta
			if pvp_timer <= 0.0:
				if pvp_wins.max() >= pvp_wins_needed:
					_pvp_match_over()
				else:
					_pvp_new_round()
	if Engine.get_physics_frames() % 15 == 0:
		_update_pvp_label()


## A mech is knocked out: the other one wins the round.
func _pvp_down(who) -> void:
	Audio.play("ko")
	if not pvp_fighting:
		return   # (both went down at once: the first one counted)
	if pvp_mode == "zones":   # no knock-out win here: back in a moment, and the other side gets a few points
		pvp_respawn[who.pid] = PVP_ZONE_RESPAWN
		hud.show_banner("%s IS DOWN!  +%d TO %s" % [pvp_names[who.pid], PVP_ZONE_KO_POINTS, pvp_names[1 - who.pid]], 1.5)
		pvp_zone_score(1 - who.pid, float(PVP_ZONE_KO_POINTS) / PVP_ZONE_RATE)
		return
	_pvp_round_won(1 - who.pid, "%s WINS THE ROUND!" % pvp_names[1 - who.pid])


## Time up: the mech with more of its own health left wins the round (a draw counts for nobody).
func _pvp_time_up() -> void:
	var share: Array = players.map(func(p): return float(p.hp) / float(p.max_hp))
	if pvp_mode == "zones":   # ZONE CONTROL: the points decide
		share = [float(int(pvp_points[0])), float(int(pvp_points[1]))]
	if players.size() < 2 or is_equal_approx(share[0], share[1]):
		_pvp_round_won(-1, "TIME UP!  A DRAW")
	else:
		var w: int = 0 if share[0] > share[1] else 1
		_pvp_round_won(w, "TIME UP!  %s WINS THE ROUND!" % pvp_names[w])


func _pvp_round_won(winner: int, text: String) -> void:
	pvp_fighting = false
	pvp_state = "over"
	pvp_timer = PVP_ROUND_END
	if winner >= 0:
		pvp_wins[winner] += 1
	hud.show_banner(text, PVP_ROUND_END - 0.3, true)
	_pvp_clear_robots()
	for p in players:   # (the wind drops, nobody slides on through the break)
		p.push = Vector2.ZERO
		p.on_ice = false
	hit_stop(0.15)
	shake(10.0)
	_update_pvp_label()


func _pvp_match_over() -> void:
	pvp_state = "done"
	finished = true
	var w: int = 0 if pvp_wins[0] > pvp_wins[1] else 1
	Audio.play("stage_clear")
	var names: Array = players.map(func(p): return p.mech_name)
	var rec: Dictionary = Profile.pvp_match_done(w, pvp_names[w])
	var lines: Array = ["%s  (%s)   %d  -  %d   %s  (%s)" % [pvp_names[0], names[0], pvp_wins[0], pvp_wins[1], pvp_names[1], names[1] if names.size() > 1 else "?"], "",
		"HITS LANDED   %d  -  %d" % [pvp_stats[0].hits, pvp_stats[1].hits],
		"DAMAGE DEALT   %d  -  %d" % [pvp_stats[0].dmg, pvp_stats[1].dmg], "",
		"MATCHES WON   %s %d  -  %d %s" % [pvp_names[0], rec.wins[0], rec.wins[1], pvp_names[1]],
		"%s is on a streak of %d     BEST STREAK: %d (%s)" % [pvp_names[w], rec.streak, rec.best, rec.best_name]]
	if pvp_twist_opt in ["mob", "random"] or pvp_stats[0].kills + pvp_stats[1].kills > 0:
		lines.insert(4, "ROBOTS SMASHED   %d  -  %d" % [pvp_stats[0].kills, pvp_stats[1].kills])
	var panel = Ui.panel("%s WINS!" % pvp_names[w], lines,
		[["REMATCH", _go_stage.bind(stage_index)], ["TEAM HANGAR", _pvp_to_hangar], ["HOME", _go_menu]])
	ui_layer.add_child(panel)
	controls.visible = false


## Back to the menu, straight to the Team Hangar (to change mechs and guns for a rematch).
func _pvp_to_hangar() -> void:
	Profile.menu_screen = "team_hangar"
	_go_menu()


## A kaiju is taller than the screen, so the camera pulls back and looks higher for its fight (Kaiju.VIEW_HEIGHT
## is its height in game units). Zoom is the most that fits it standing at the top lane; the arena gets wider to match.
func _kaiju_view(id: String) -> void:
	if not Boss.BOSSES[id].get("kaiju", false) or pvp:
		return
	var top: float = Cfg.LANE_TOP - Kaiju.VIEW_HEIGHT.get(id, 450.0) - 30.0   # where its head reaches (game y)
	var bottom := Cfg.LANE_BOTTOM + 30.0
	view_zoom_to = clampf(Cfg.BASE_HEIGHT / (bottom - top), 0.6, 1.0)
	view_y_to = (top + bottom) * 0.5
