extends Node
## Every sound and all the music (an autoload called "Audio", so any script can
## call Audio.play("coin") or Audio.play_music("boss")).
##
## The sounds and tunes are original, made by tools/make_audio.gd into audio/.
## They play on two buses, "Music" and "SFX", whose volumes the player sets on the
## SOUND screen (saved in user://settings.cfg, the same for every save slot).
##
## The tablet is a budget device, so sound effects share a small pool of players
## (VOICES): a sound never makes a new node. Each sound has rules (RULES) for how
## many copies may play at once and how soon it may play again, so a machine gun
## or a big chain of explosions can't pile up dozens of voices.

const SETTINGS_FILE := "user://settings.cfg"
const VOICES := 12

const SFX_NAMES := [
	"click", "error", "buy", "unlock", "reward", "box_shake", "box_open", "level_up",
	"jump", "jump2", "land", "swing", "swing_big", "hit", "hit_big", "ping", "player_hurt", "revive",
	"swap", "overheat", "empty", "weapon_get", "step", "heavy_thump",
	"bolt", "rapid", "twin", "spread", "laser", "plasma", "zap", "sonic", "bullet", "shotgun",
	"rocket_fire", "grenade_fire", "saw_fire", "rail", "homing", "flame", "frost", "acid", "inferno",
	"enemy_shot", "enemy_swing", "robot_die", "boss_swing", "boss_charge", "boss_angry", "quake", "summon", "warning",
	"explosion", "wood_hit", "wood_break", "metal_hit", "metal_break", "glass", "stone_hit", "stone_break",
	"alarm", "water",
	"coin", "clink", "sparkle", "heal", "energy_up", "lootbox",
	"fight", "go", "stage_clear", "ko",
	"shockwave", "dash", "lightning", "fang", "shield", "cloak",
	"chest_charge", "chest_burst", "reveal_common", "reveal_rare", "reveal_legendary",
	"boom_tail", "casing", "sizzle", "piston_bang",
	"baton_swing", "baton_zap", "heavy_swing", "wrench_clang", "saber_swing", "saber_hit",
	"saw_rev", "lance_thrust", "chain_swing", "wreck_hit", "hammer_slam",
	"squish", "splat", "squelch", "gloop", "creature_hurt", "kaiju_step",
]
const MUSIC_NAMES := ["menu", "stage1", "stage2", "stage3", "boss"]

## name: [most copies at once, shortest gap between two starts (s), volume dB, pitch wobble]
const RULES := {
	"click": [2, 0.03, -3.0, 0.0],
	"bolt": [3, 0.05, -5.0, 0.05], "rapid": [3, 0.05, -6.0, 0.05], "twin": [3, 0.05, -5.0, 0.04],
	"bullet": [3, 0.05, -6.0, 0.08], "spread": [2, 0.08, -4.0, 0.04],
	"flame": [1, 0.1, -5.0, 0.06], "frost": [1, 0.1, -5.0, 0.06], "inferno": [1, 0.1, -4.0, 0.06],
	"acid": [2, 0.08, -4.0, 0.08], "homing": [2, 0.1, -4.0, 0.05],
	"hit": [3, 0.03, 0.0, 0.07], "hit_big": [2, 0.05, 0.0, 0.05], "ping": [2, 0.05, -8.0, 0.1],
	"swing": [2, 0.05, -4.0, 0.08], "swing_big": [1, 0.05, -2.0, 0.05],
	"enemy_shot": [3, 0.05, -4.0, 0.05], "enemy_swing": [2, 0.06, -5.0, 0.08],
	"robot_die": [2, 0.06, -1.0, 0.08], "explosion": [3, 0.07, 0.0, 0.08],
	"wood_hit": [2, 0.04, -2.0, 0.1], "metal_hit": [2, 0.05, -4.0, 0.08], "stone_hit": [2, 0.05, -2.0, 0.08],
	"wood_break": [2, 0.05, -1.0, 0.08], "metal_break": [2, 0.06, -1.0, 0.06], "stone_break": [1, 0.1, 0.0, 0.0],
	"coin": [3, 0.035, -4.0, 0.06], "heal": [1, 0.2, 0.0, 0.0],
	"step": [2, 0.08, -10.0, 0.08], "heavy_thump": [2, 0.1, -2.0, 0.05], "clink": [2, 0.04, -5.0, 0.05], "sparkle": [1, 0.1, -3.0, 0.0],
	"alarm": [1, 1.0, -9.0, 0.0], "water": [1, 1.0, -6.0, 0.0],
	"jump": [1, 0.05, -5.0, 0.03], "jump2": [1, 0.05, -5.0, 0.0], "land": [1, 0.1, -3.0, 0.05],
	"player_hurt": [1, 0.1, -1.0, 0.04], "overheat": [1, 0.3, -4.0, 0.0], "empty": [1, 0.15, -5.0, 0.0],
	"stage_clear": [1, 0.5, 0.0, 0.0], "ko": [1, 0.5, 0.0, 0.0], "warning": [1, 1.0, -3.0, 0.0],
	"boom_tail": [2, 0.1, -3.0, 0.06], "casing": [2, 0.06, -10.0, 0.15], "sizzle": [2, 0.06, -7.0, 0.1],
	"piston_bang": [1, 0.1, 0.0, 0.04], "saw_rev": [1, 0.08, -4.0, 0.05], "baton_zap": [2, 0.05, -5.0, 0.08],
	"wreck_hit": [1, 0.08, 0.0, 0.04], "hammer_slam": [1, 0.08, 0.0, 0.04],
	"squish": [3, 0.04, -3.0, 0.12], "splat": [2, 0.06, -1.0, 0.1], "squelch": [2, 0.07, -11.0, 0.15],
	"gloop": [1, 0.15, -6.0, 0.1], "creature_hurt": [1, 0.1, -1.0, 0.06], "kaiju_step": [2, 0.12, -4.0, 0.08],
}
const DEFAULT_RULE := [2, 0.04, -2.0, 0.03]
const MUSIC_DB := -4.0       # music sits a little under the sound effects

var music_volume := 0.7      # 0..1 (the sliders show 0..10)
var sfx_volume := 0.8
var current_music := ""
var wanted_music := ""     # the track the game asked for (even if switched off)
var game_music := true       # false = no music in stages and boss fights (menu music still plays)
## SETTINGS > EXTRA EFFECTS: drifting clouds, the most distant hills and the extra glow
## from lava, rift energy and burning robots. OFF = a little lighter for slow tablets.
var extra_effects := true
var show_hints := false      # the control help line in stages (off by default)

var _sfx := {}               # name -> AudioStream
var _music := {}             # name -> AudioStream (loaded the first time it plays)
var _voices: Array[AudioStreamPlayer] = []
var _voice_sound: Array[String] = []
var _voice_start: Array[int] = []
var _last := {}              # name -> time it last started (ms)
var _music_players: Array[AudioStreamPlayer] = []
var _music_now := 0          # which of the two music players is playing
var _music_tween: Tween
var _ducked := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # menu clicks and music keep going while paused
	_make_bus("Music")
	_make_bus("SFX")
	_load_settings()
	for n in SFX_NAMES:
		var path := "res://audio/sfx/%s.wav" % n
		if ResourceLoader.exists(path):
			_sfx[n] = load(path)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_voices.append(p)
		_voice_sound.append("")
		_voice_start.append(0)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		_music_players.append(p)
	_apply_volumes()


func _make_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, bus_name)
	AudioServer.set_bus_send(i, "Master")


# ---------------------------------------------------------------- sound effects

## Play a sound effect. pitch > 1 = higher. Quietly does nothing for an unknown name.
func play(sound: String, pitch := 1.0, volume_db := 0.0) -> void:
	if sfx_volume <= 0.0 or not _sfx.has(sound):
		return
	var rule: Array = RULES.get(sound, DEFAULT_RULE)
	var now := Time.get_ticks_msec()
	if now - int(_last.get(sound, -100000)) < int(rule[1] * 1000.0):
		return
	# Pick a player: a free one, unless this sound already has its fill of copies
	# (then restart its oldest copy). If every player is busy, take over the one
	# that has been playing longest (it is nearly finished).
	var copies := 0
	var oldest_same := -1
	var free := -1
	var oldest := 0
	for i in VOICES:
		if _voices[i].playing:
			if _voice_sound[i] == sound:
				copies += 1
				if oldest_same == -1 or _voice_start[i] < _voice_start[oldest_same]:
					oldest_same = i
			if _voice_start[i] < _voice_start[oldest]:
				oldest = i
		elif free == -1:
			free = i
	var v := free
	if copies >= rule[0]:
		v = oldest_same
	elif v == -1:
		v = oldest
	var p := _voices[v]
	p.stream = _sfx[sound]
	p.volume_db = rule[2] + volume_db
	var wobble: float = rule[3]
	p.pitch_scale = pitch * (1.0 + randf_range(-wobble, wobble))
	p.play()
	_voice_sound[v] = sound
	_voice_start[v] = now
	_last[sound] = now


## How many sound effects are playing right now (for tests).
func voices_playing() -> int:
	var n := 0
	for p in _voices:
		if p.playing:
			n += 1
	return n


# ---------------------------------------------------------------- music

## Start a music track, fading from whatever was playing. Asking for the track
## that is already playing does nothing (so restarting a stage keeps the tune going).
func play_music(track: String, fade := 0.7) -> void:
	wanted_music = track
	if track != "menu" and not game_music:   # in-game music switched off in SETTINGS
		current_music = ""
		_fade(_music_players[_music_now], null, fade)
		return
	if track == current_music and _music_players[_music_now].playing:
		return
	var stream = _music_stream(track)
	if stream == null:
		return
	current_music = track
	var old := _music_players[_music_now]
	_music_now = 1 - _music_now
	var nu := _music_players[_music_now]
	nu.stream = stream
	nu.volume_db = -40.0
	nu.play()
	_fade(old, nu, fade)


## Fade the music out (for the stage-clear and knocked-out jingles).
func stop_music(fade := 0.6) -> void:
	current_music = ""
	wanted_music = ""
	_fade(_music_players[_music_now], null, fade)


func _music_stream(track: String):
	if not _music.has(track):
		var path := "res://audio/music/%s.wav" % track
		if not ResourceLoader.exists(path):
			return null
		_music[track] = load(path)
	return _music[track]


func _fade(out_p: AudioStreamPlayer, in_p, seconds: float) -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	if not out_p.playing and in_p == null:
		return
	_music_tween = create_tween()
	_music_tween.set_ignore_time_scale(true)   # the hit-stop slow-down must not stall a fade
	_music_tween.set_parallel(true)
	if in_p != null:
		_music_tween.tween_property(in_p, "volume_db", 0.0, seconds)
	if out_p.playing:
		_music_tween.tween_property(out_p, "volume_db", -40.0, seconds)
		_music_tween.chain().tween_callback(out_p.stop)


## Quieter music while the game is paused.
func duck(on: bool) -> void:
	_ducked = on
	_apply_volumes()


# ---------------------------------------------------------------- volume settings

func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()
	_save_settings()


## Switch the stage and boss music on or off (the title/menu music always plays).
func set_game_music(on: bool) -> void:
	game_music = on
	_save_settings()
	if wanted_music != "" and wanted_music != "menu":
		play_music(wanted_music, 0.4)


## Show or hide the control hints in stages.
func set_show_hints(on: bool) -> void:
	show_hints = on
	_save_settings()


## Switch the extra effects on or off (the backdrop layers change from the next stage).
func set_extra_effects(on: bool) -> void:
	extra_effects = on
	_save_settings()


func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()
	_save_settings()


func _apply_volumes() -> void:
	var m := music_volume * (0.35 if _ducked else 1.0)
	_set_bus("Music", m, MUSIC_DB)
	_set_bus("SFX", sfx_volume, 0.0)


func _set_bus(bus_name: String, v: float, offset_db: float) -> void:
	var i := AudioServer.get_bus_index(bus_name)
	if i == -1:
		return
	AudioServer.set_bus_mute(i, v <= 0.0)
	# volume feels even when the slider follows the square of the linear gain
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001)) + offset_db)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_FILE) == OK:
		music_volume = clampf(float(cfg.get_value("audio", "music", music_volume)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
		game_music = bool(cfg.get_value("audio", "game_music", game_music))
		extra_effects = bool(cfg.get_value("video", "extra_effects", extra_effects))
		show_hints = bool(cfg.get_value("video", "show_hints", show_hints))


func _save_settings() -> void:
	if Profile.testing:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "game_music", game_music)
	cfg.set_value("video", "extra_effects", extra_effects)
	cfg.set_value("video", "show_hints", show_hints)
	cfg.save(SETTINGS_FILE)
