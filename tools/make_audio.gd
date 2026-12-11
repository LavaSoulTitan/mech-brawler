extends SceneTree
## The sound maker: synthesizes every sound effect and music track of the game
## from scratch (pulse, triangle, saw, sine and noise waves, like a 16-bit
## console's sound chip) and writes them as WAV files into audio/sfx and
## audio/music. Nothing is copied from anywhere: all tunes are original.
## Run it (from the project folder) with:
##   godot --headless --path . --quit-after 600 -s tools/make_audio.gd
## then let Godot import the new files:  godot --headless --path . --import
##
## Music tracks loop: the WAV files carry a loop point ("smpl" chunk) that
## Godot's importer reads, and the echo tail is wrapped round to the start so
## the loop is seamless.
##
## Sound names here must match Audio.SFX_NAMES in scripts/audio.gd.

const RATE := 22050
const SFX_DIR := "res://audio/sfx/"
const MUSIC_DIR := "res://audio/music/"

var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	rng.seed = 20261209
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SFX_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MUSIC_DIR))
	var t := Time.get_ticks_msec()
	_make_sfx()
	print("sound effects made in %d ms" % (Time.get_ticks_msec() - t))
	for id in SONGS:
		t = Time.get_ticks_msec()
		_save_wav(MUSIC_DIR + id + ".wav", _render_song(SONGS[id]), true)
		print("music %s made in %d ms" % [id, Time.get_ticks_msec() - t])
	# Made last, so adding them didn't change the random noise of anything made before.
	_make_weapon_feel_sfx()
	_make_organic_sfx()
	quit()


## The Riftborn are creatures, not robots (2026-12-10): wet, squishy, splatty sounds for
## their hits, steps and bursting, and for Dreadferno. Made last of all (keeps the noise of
## every sound made before it the same).
func _make_organic_sfx() -> void:
	_sfx("squish", 0.2, func(b):            # a hit on something soft and slimy
		layer(b, 0, 0.16, 900, 160, "noise", 0.7, 0.5, 1.6)
		layer(b, 0, 0.18, 260, 80, "sine", 0.6, 0.5, 1.4, 0.003, 0.08)
		layer(b, 0.05, 0.05, 480, 900, "sine", 0.25, 0.5, 1.5), 0.75)
	_sfx("splat", 0.55, func(b):            # a Riftborn bursting into goo
		layer(b, 0, 0.3, 1400, 120, "noise", 0.9, 0.5, 1.3)
		layer(b, 0, 0.4, 200, 45, "sine", 0.8, 0.5, 1.2, 0.003, 0.06)
		for k in 4:                            # drips and blobs landing after
			var t := 0.12 + k * 0.08 + rng.randf_range(0.0, 0.03)
			layer(b, t, 0.05, rng.randf_range(500, 700), rng.randf_range(900, 1300), "sine", 0.22, 0.5, 1.4)
			layer(b, t, 0.04, 700, 250, "noise", 0.15, 0.5, 2.0), 0.85)
	_sfx("squelch", 0.15, func(b):          # a wet footstep
		layer(b, 0, 0.12, 520, 150, "noise", 0.55, 0.5, 2.0)
		layer(b, 0, 0.12, 130, 70, "sine", 0.5, 0.5, 1.6)
		layer(b, 0.05, 0.03, 350, 620, "sine", 0.15, 0.5, 1.5), 0.55)
	_sfx("gloop", 0.4, func(b):             # bubbling goo
		for k in 5:
			var t := k * 0.065 + rng.randf_range(0.0, 0.02)
			var f := rng.randf_range(220, 340)
			layer(b, t, 0.07, f, f * 2.4, "sine", 0.35, 0.5, 1.2)
		layer(b, 0, 0.3, 400, 150, "noise", 0.15, 0.5, 1.0), 0.6)
	_sfx("creature_hurt", 0.38, func(b):    # a gurgling growl (Dreadferno hit)
		layer(b, 0, 0.34, 160, 95, "saw", 0.45, 0.5, 1.0, 0.01, 0.05, 28.0)
		layer(b, 0, 0.3, 700, 200, "noise", 0.35, 0.5, 1.4)
		layer(b, 0, 0.3, 120, 60, "sine", 0.45, 0.5, 1.2), 0.8)
	_sfx("kaiju_step", 0.32, func(b):       # a huge, heavy, squishy footfall
		layer(b, 0, 0.3, 75, 35, "sine", 1.0, 0.5, 1.4)
		layer(b, 0, 0.18, 400, 90, "noise", 0.6, 0.5, 1.6)
		layer(b, 0.01, 0.08, 1200, 300, "noise", 0.3, 0.5, 2.0), 0.8)


## Heavier gun layers and the melee weapons (weapons.gd FEEL and MELEE).
func _make_weapon_feel_sfx() -> void:
	# ---- gun layers
	_sfx("boom_tail", 0.5, func(b):          # the low rumble after a big gun fires
		layer(b, 0, 0.45, 70, 30, "sine", 1.0, 0.5, 1.4)
		layer(b, 0, 0.35, 600, 120, "noise", 0.5, 0.5, 1.6)
		layer(b, 0, 0.06, 2400, 900, "noise", 0.5, 0.5, 2.0), 0.85)
	_sfx("casing", 0.2, func(b):             # an empty shell tinkling on the street
		clang(b, 0, 0.08, 2600, 0.5)
		clang(b, 0.09, 0.07, 2900, 0.3), 0.4)
	_sfx("sizzle", 0.16, func(b):            # an energy shot burning into metal
		layer(b, 0, 0.15, 9000, 4000, "noise", 0.6, 0.5, 1.2)
		layer(b, 0, 0.1, 900, 400, "saw", 0.2, 0.5, 1.5), 0.5)
	_sfx("piston_bang", 0.45, func(b):       # the Pile Lance firing its spike
		layer(b, 0, 0.05, 4000, 1500, "noise", 0.9, 0.5, 1.5)
		layer(b, 0, 0.3, 140, 40, "sine", 1.0, 0.5, 1.2)
		clang(b, 0.01, 0.35, 330, 0.5)
		layer(b, 0.05, 0.3, 1400, 300, "noise", 0.3, 0.5, 1.5), 0.95)
	# ---- melee swings
	_sfx("baton_swing", 0.2, func(b):
		layer(b, 0, 0.16, 3800, 1200, "noise", 0.4, 0.5, 1.0, 0.02)
		layer(b, 0, 0.18, 1800, 900, "saw", 0.2, 0.5, 1.0, 0.003, 0.06), 0.5)
	_sfx("baton_zap", 0.22, func(b):
		layer(b, 0, 0.2, 9000, 3000, "noise", 0.6, 0.5, 1.0)
		layer(b, 0, 0.2, 2200, 600, "saw", 0.35, 0.5, 1.0, 0.003, 0.1)
		layer(b, 0, 0.1, 180, 70, "sine", 0.6, 0.5, 1.5), 0.6)
	_sfx("heavy_swing", 0.32, func(b):       # a big slow whoosh
		layer(b, 0, 0.3, 1800, 300, "noise", 0.6, 0.5, 0.8, 0.06)
		layer(b, 0, 0.26, 140, 60, "sine", 0.4, 0.5, 1.0, 0.05), 0.6)
	_sfx("wrench_clang", 0.5, func(b):
		layer(b, 0, 0.06, 5000, 1500, "noise", 0.7, 0.5, 2.0)
		layer(b, 0, 0.16, 170, 60, "sine", 0.9, 0.5, 1.5)
		clang(b, 0, 0.45, 520, 0.6), 0.85)
	_sfx("saber_swing", 0.28, func(b):       # an energy blade humming through the air
		layer(b, 0, 0.26, 180, 120, "saw", 0.45, 0.5, 0.7, 0.02, 0.04)
		layer(b, 0, 0.26, 183, 122, "saw", 0.35, 0.5, 0.7, 0.02)
		layer(b, 0, 0.2, 2600, 900, "noise", 0.25, 0.5, 1.0, 0.03), 0.6)
	_sfx("saber_hit", 0.3, func(b):
		layer(b, 0, 0.25, 8000, 2500, "noise", 0.6, 0.5, 1.2)
		layer(b, 0, 0.28, 260, 90, "saw", 0.5, 0.5, 1.0, 0.003, 0.05)
		layer(b, 0, 0.12, 160, 60, "sine", 0.6, 0.5, 1.5), 0.8)
	_sfx("saw_rev", 0.3, func(b):            # a chainsaw blade revving
		layer(b, 0, 0.28, 90, 140, "pulse", 0.5, 0.3, 0.4, 0.01, 0.0, 38.0)
		layer(b, 0, 0.28, 3000, 5000, "noise", 0.3, 0.5, 0.6, 0.01, 0.0, 38.0), 0.6)
	_sfx("lance_thrust", 0.22, func(b):
		layer(b, 0, 0.12, 5000, 1800, "noise", 0.5, 0.5, 1.0, 0.01)
		layer(b, 0, 0.08, 400, 200, "pulse", 0.3, 0.5, 1.5)
		layer(b, 0.04, 0.15, 120, 80, "sine", 0.5, 0.5, 1.2), 0.6)
	_sfx("chain_swing", 0.42, func(b):       # a heavy ball on a rattling chain
		layer(b, 0, 0.4, 1200, 250, "noise", 0.6, 0.5, 0.7, 0.08)
		clang(b, 0.03, 0.05, 1800, 0.15)
		clang(b, 0.08, 0.05, 1890, 0.15)
		clang(b, 0.13, 0.05, 1980, 0.15)
		clang(b, 0.18, 0.05, 2070, 0.15), 0.6)
	_sfx("wreck_hit", 0.6, func(b):          # a huge crunching smash
		layer(b, 0, 0.12, 3000, 400, "noise", 1.0, 0.5, 1.2)
		layer(b, 0, 0.5, 110, 28, "sine", 1.0, 0.5, 1.1)
		layer(b, 0, 0.1, 300, 90, "pulse", 0.5, 0.5, 1.0)
		clang(b, 0.01, 0.3, 260, 0.35), 1.0)
	_sfx("hammer_slam", 0.55, func(b):
		layer(b, 0, 0.08, 4000, 800, "noise", 0.8, 0.5, 1.5)
		layer(b, 0, 0.45, 95, 30, "sine", 1.0, 0.5, 1.2)
		clang(b, 0, 0.4, 380, 0.45)
		layer(b, 0.02, 0.3, 1600, 2400, "saw", 0.15, 0.5, 1.0, 0.003, 0.05), 0.95)


# ================================================================ basic pieces

static func midi_freq(m: float) -> float:
	return 440.0 * pow(2.0, (m - 69.0) / 12.0)


const NOTE_PC := {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


## "C5", "F#4", "Bb3" -> midi number.
static func note_midi(s: String) -> int:
	var pc: int = NOTE_PC[s[0]]
	var i := 1
	if s[i] == "#":
		pc += 1
		i += 1
	elif s[i] == "b":
		pc -= 1
		i += 1
	return pc + 12 * (int(s.substr(i)) + 1)


func _buf(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE))
	return b


## One layer of sound: a wave that slides from f0 to f1 (Hz) over `dur` seconds,
## starting at t0, fading out with the curve `fall` (bigger = shorter ping).
## wave: pulse, tri, saw, sine, noise (noise pitch = how often it changes).
## vib = wobble amount (fraction of pitch), trem = volume flutter speed (Hz).
func layer(b: PackedFloat32Array, t0: float, dur: float, f0: float, f1: float, wave: String,
		vol: float, duty := 0.5, fall := 1.0, attack := 0.003, vib := 0.0, trem := 0.0) -> void:
	var start := int(t0 * RATE)
	var n := int(dur * RATE)
	var phase := 0.0
	var held := 0.0
	for i in n:
		var j := start + i
		if j >= b.size():
			break
		var x := float(i) / n
		var f := f0 * pow(f1 / f0, x)
		if vib > 0.0:
			f *= 1.0 + vib * sin(TAU * 7.0 * i / RATE)
		var old := phase
		phase = fmod(phase + f / RATE, 1.0)
		var v := 0.0
		match wave:
			"pulse":
				v = 1.0 if phase < duty else -1.0
			"tri":
				v = 4.0 * absf(phase - 0.5) - 1.0
			"saw":
				v = 2.0 * phase - 1.0
			"sine":
				v = sin(TAU * phase)
			"noise":
				if phase < old or i == 0:
					held = rng.randf_range(-1.0, 1.0)
				v = held
		var env := pow(1.0 - x, fall)
		if i < attack * RATE:
			env *= i / (attack * RATE)
		if trem > 0.0:
			env *= 0.6 + 0.4 * sin(TAU * trem * i / RATE)
		b[j] += v * env * vol


## Notes in a row, e.g. "C5 E5 G5 - C6": each token is one step of `step`
## seconds, "-" holds the note before, "." is silence.
func melody(b: PackedFloat32Array, t0: float, tokens: String, step: float, wave: String, vol: float,
		duty := 0.5, fall := 0.6, vib := 0.0, detune := 1.0) -> void:
	var toks := tokens.split(" ", false)
	var i := 0
	while i < toks.size():
		var tok := toks[i]
		if tok == "-" or tok == ".":
			i += 1
			continue
		var len_ := 1
		while i + len_ < toks.size() and toks[i + len_] == "-":
			len_ += 1
		var f := midi_freq(note_midi(tok)) * detune
		layer(b, t0 + i * step, len_ * step, f, f, wave, vol, duty, fall, 0.004, vib)
		i += len_


## A cluster of bell-like partials (metal clangs, chimes, glass).
func clang(b: PackedFloat32Array, t0: float, dur: float, base: float, vol: float) -> void:
	for r in [1.0, 1.59, 2.14, 2.76]:
		layer(b, t0, dur * (1.2 - r * 0.15), base * r, base * r * 0.99, "sine", vol / r, 0.5, 2.0)


## Scale to a set loudness and fade the very end so nothing clicks.
func _finish(b: PackedFloat32Array, peak := 0.85) -> PackedFloat32Array:
	var m := 0.0001
	for v in b:
		m = maxf(m, absf(v))
	var k := peak / m
	var fade := mini(200, b.size())
	for i in b.size():
		var g := k
		if i >= b.size() - fade:
			g *= float(b.size() - i) / fade
		b[i] = clampf(b[i] * g, -1.0, 1.0)
	return b


func _save_wav(path: String, b: PackedFloat32Array, loop := false) -> void:
	var n := b.size()
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	for i in n:
		pcm.encode_s16(i * 2, int(clampf(b[i], -1.0, 1.0) * 32767.0))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer("RIFF".to_ascii_buffer())
	f.store_32(4 + 24 + 8 + n * 2 + (68 if loop else 0))
	f.store_buffer("WAVE".to_ascii_buffer())
	f.store_buffer("fmt ".to_ascii_buffer())
	f.store_32(16)
	f.store_16(1)           # plain PCM
	f.store_16(1)           # mono
	f.store_32(RATE)
	f.store_32(RATE * 2)
	f.store_16(2)
	f.store_16(16)
	f.store_buffer("data".to_ascii_buffer())
	f.store_32(n * 2)
	f.store_buffer(pcm)
	if loop:
		# sampler chunk: one forward loop over the whole file
		f.store_buffer("smpl".to_ascii_buffer())
		f.store_32(60)
		for v in [0, 0, int(1000000000.0 / RATE), 60, 0, 0, 0, 1, 0]:
			f.store_32(v)
		for v in [0, 0, 0, n, 0, 0]:   # cue id, type (forward), start, end, fraction, play count
			f.store_32(v)
	f.close()


# ================================================================ sound effects

func _sfx(sound_name: String, seconds: float, build: Callable, peak := 0.85) -> void:
	var b := _buf(seconds)
	build.call(b)
	_save_wav(SFX_DIR + sound_name + ".wav", _finish(b, peak))


func _make_sfx() -> void:
	# ---- menus
	_sfx("click", 0.06, func(b): layer(b, 0, 0.05, 1500, 1100, "pulse", 0.5, 0.25, 2.0), 0.5)
	_sfx("error", 0.35, func(b):
		layer(b, 0, 0.12, 190, 180, "pulse", 0.5, 0.5, 0.3)
		layer(b, 0.15, 0.18, 150, 140, "pulse", 0.5, 0.5, 0.5), 0.55)
	_sfx("buy", 0.6, func(b):
		layer(b, 0, 0.06, 1047, 1047, "pulse", 0.5, 0.25, 0.5)
		layer(b, 0.06, 0.08, 1568, 1568, "pulse", 0.5, 0.25, 0.5)
		melody(b, 0.16, "C5 E5 G5 C6 - -", 0.06, "pulse", 0.4, 0.125, 1.0)
		layer(b, 0.16, 0.4, 131, 131, "tri", 0.5, 0.5, 1.0))
	_sfx("unlock", 1.1, func(b):
		melody(b, 0, "G5 C6 E6 G6 - - - - -", 0.07, "pulse", 0.45, 0.25, 1.0, 0.01)
		melody(b, 0, "E5 G5 C6 E6 - - - - -", 0.07, "pulse", 0.3, 0.5, 1.0)
		layer(b, 0, 1.0, 131, 131, "tri", 0.5, 0.5, 1.2)
		for i in 6:
			layer(b, 0.3 + i * 0.09, 0.12, rng.randf_range(2600, 4200), 4000, "sine", 0.12, 0.5, 2.0))
	_sfx("reward", 0.9, func(b):
		melody(b, 0, "C6 G5 C6 E6 G6 - - -", 0.075, "pulse", 0.45, 0.25, 1.0)
		layer(b, 0, 0.8, 262, 262, "tri", 0.5, 0.5, 1.2))
	_sfx("box_shake", 0.7, func(b):
		for i in 7:
			layer(b, i * 0.1, 0.06, 900, 400, "noise", 0.6, 0.5, 2.0)
			layer(b, i * 0.1, 0.05, 220, 160, "pulse", 0.25, 0.5, 2.0), 0.6)
	_sfx("box_open", 1.4, func(b):
		layer(b, 0, 0.3, 3000, 400, "noise", 0.6, 0.5, 2.0)
		melody(b, 0.08, "C5 E5 G5 C6 E6 G6 C7 - - - - -", 0.06, "pulse", 0.4, 0.125, 1.0, 0.01)
		melody(b, 0.08, "G4 C5 E5 G5 C6 E6 G6 - - - - -", 0.06, "pulse", 0.25, 0.5, 1.0)
		layer(b, 0.4, 0.9, 131, 131, "tri", 0.5, 0.5, 1.0)
		for i in 10:
			layer(b, 0.45 + i * 0.07, 0.15, rng.randf_range(2500, 5000), 5000, "sine", 0.1, 0.5, 2.0))
	# ---- the treasure chest opening (menu.gd): charge up, burst, then a fanfare by rarity
	# (the random generator is put back afterwards, so the sounds below stay the same)
	var rng_keep := rng.state
	_sfx("chest_charge", 1.9, func(b):
		layer(b, 0, 1.9, 70, 260, "saw", 0.35, 0.5, 0.05, 0.3, 0.01, 6.0)   # rising engine hum
		layer(b, 0, 1.9, 140, 520, "pulse", 0.15, 0.25, 0.05, 0.4, 0.02)
		var t := 0.0
		var gap := 0.22
		while t < 1.8:                     # rattles that come faster and faster
			layer(b, t, 0.05, 1400, 500, "noise", 0.45, 0.5, 2.0)
			layer(b, t, 0.04, 260 + t * 200, 200, "pulse", 0.2, 0.5, 2.0)
			t += gap
			gap = maxf(gap * 0.84, 0.045)
		layer(b, 1.3, 0.6, 1200, 4200, "sine", 0.15, 0.5, 0.1, 0.4), 0.7)
	_sfx("chest_burst", 1.0, func(b):
		layer(b, 0, 0.5, 5000, 300, "noise", 0.8, 0.5, 1.5)
		layer(b, 0, 0.7, 120, 40, "sine", 0.9, 0.5, 1.0)
		layer(b, 0, 0.35, 900, 120, "pulse", 0.3, 0.5, 1.5)
		for i in 8:
			layer(b, 0.1 + i * 0.08, 0.15, rng.randf_range(3000, 6000), 6000, "sine", 0.1, 0.5, 2.0), 0.9)
	_sfx("reveal_common", 0.9, func(b):
		melody(b, 0, "C5 E5 G5 C6 - - - -", 0.07, "pulse", 0.4, 0.25, 1.0)
		layer(b, 0, 0.8, 131, 131, "tri", 0.45, 0.5, 1.2))
	_sfx("reveal_rare", 1.4, func(b):
		melody(b, 0, "D5 F#5 A5 D6 F#5 A5 D6 F#6 - - - - - -", 0.065, "pulse", 0.4, 0.25, 0.9, 0.01)
		melody(b, 0, "A4 D5 F#5 A5 D5 F#5 A5 D6 - - - - - -", 0.065, "pulse", 0.25, 0.5, 0.9)
		layer(b, 0, 1.3, 147, 147, "tri", 0.5, 0.5, 1.0)
		for i in 8:
			layer(b, 0.5 + i * 0.08, 0.15, rng.randf_range(2500, 5000), 5000, "sine", 0.1, 0.5, 2.0))
	_sfx("reveal_legendary", 2.4, func(b):
		melody(b, 0, "C5 . C5 . C5 G5 - - Bb5 - C6 - - - - - - - - - - - - -", 0.09, "pulse", 0.4, 0.25, 0.7, 0.012)
		melody(b, 0, "G4 . G4 . G4 D5 - - F5 - G5 - - - - - - - - - - - - -", 0.09, "pulse", 0.28, 0.5, 0.7, 0.012)
		melody(b, 0, "E5 . E5 . E5 B5 - - D6 - E6 - - - - - - - - - - - - -", 0.09, "saw", 0.12, 0.5, 0.7)
		layer(b, 0, 2.3, 65, 65, "tri", 0.55, 0.5, 0.8)
		layer(b, 0.9, 1.4, 131, 131, "tri", 0.4, 0.5, 1.0)
		for i in 18:
			layer(b, 0.9 + i * 0.07, 0.2, rng.randf_range(2500, 6500), 6500, "sine", 0.1, 0.5, 2.0))
	rng.state = rng_keep
	_sfx("level_up", 1.3, func(b):
		melody(b, 0, "C5 E5 G5 C6 E5 G5 C6 E6 G5 C6 E6 G6 - - - - -", 0.055, "pulse", 0.4, 0.25, 0.8, 0.01)
		layer(b, 0.66, 0.6, 523, 523, "pulse", 0.2, 0.5, 1.2)
		layer(b, 0.66, 0.6, 659, 659, "pulse", 0.2, 0.5, 1.2)
		layer(b, 0, 1.25, 131, 131, "tri", 0.45, 0.5, 0.8))

	# ---- the mech
	_sfx("jump", 0.18, func(b): layer(b, 0, 0.16, 260, 720, "pulse", 0.5, 0.25, 1.2), 0.55)
	_sfx("jump2", 0.18, func(b):
		layer(b, 0, 0.15, 480, 1100, "pulse", 0.4, 0.125, 1.2)
		layer(b, 0, 0.12, 4000, 8000, "noise", 0.15, 0.5, 2.0), 0.55)
	_sfx("land", 0.16, func(b):
		layer(b, 0, 0.1, 1200, 300, "noise", 0.5, 0.5, 2.0)
		layer(b, 0, 0.14, 120, 45, "sine", 0.8, 0.5, 1.5), 0.7)
	_sfx("swing", 0.14, func(b): layer(b, 0, 0.12, 3500, 900, "noise", 0.6, 0.5, 1.0, 0.02), 0.45)
	_sfx("swing_big", 0.24, func(b):
		layer(b, 0, 0.22, 3000, 500, "noise", 0.6, 0.5, 1.0, 0.03)
		layer(b, 0, 0.16, 220, 90, "sine", 0.35, 0.5, 1.0), 0.6)
	_sfx("hit", 0.14, func(b):
		layer(b, 0, 0.08, 5000, 1500, "noise", 0.7, 0.5, 2.0)
		layer(b, 0, 0.12, 190, 60, "sine", 0.9, 0.5, 1.5)
		layer(b, 0, 0.03, 700, 300, "pulse", 0.3, 0.5, 1.0), 0.8)
	_sfx("hit_big", 0.3, func(b):
		layer(b, 0, 0.2, 3500, 500, "noise", 0.8, 0.5, 1.5)
		layer(b, 0, 0.26, 160, 38, "sine", 1.0, 0.5, 1.2)
		layer(b, 0, 0.07, 450, 140, "pulse", 0.45, 0.5, 1.0), 0.95)
	_sfx("ping", 0.07, func(b):
		layer(b, 0, 0.05, 1900, 1400, "pulse", 0.35, 0.25, 2.0)
		layer(b, 0, 0.03, 7000, 5000, "noise", 0.3, 0.5, 2.0), 0.45)
	_sfx("player_hurt", 0.26, func(b):
		layer(b, 0, 0.22, 520, 140, "pulse", 0.55, 0.5, 1.0)
		layer(b, 0, 0.12, 2500, 800, "noise", 0.45, 0.5, 2.0)
		layer(b, 0, 0.15, 140, 60, "sine", 0.6, 0.5, 1.5), 0.85)
	_sfx("revive", 1.2, func(b):
		layer(b, 0, 0.8, 300, 3000, "noise", 0.3, 0.5, 0.5, 0.2)
		melody(b, 0.1, "C5 E5 G5 C6 E6 G6 C7 - - - - -", 0.07, "pulse", 0.4, 0.25, 0.8, 0.01)
		layer(b, 0.1, 1.0, 131, 262, "saw", 0.25, 0.5, 1.0))
	_sfx("swap", 0.16, func(b):
		layer(b, 0, 0.035, 900, 700, "pulse", 0.4, 0.5, 2.0)
		layer(b, 0.02, 0.04, 3000, 2000, "noise", 0.4, 0.5, 2.0)
		layer(b, 0.08, 0.05, 1300, 1200, "pulse", 0.4, 0.5, 2.0)
		layer(b, 0.09, 0.05, 4000, 3000, "noise", 0.4, 0.5, 2.0), 0.55)
	_sfx("overheat", 0.6, func(b):
		layer(b, 0, 0.55, 7000, 2500, "noise", 0.45, 0.5, 1.0, 0.02)
		layer(b, 0, 0.09, 1000, 1000, "pulse", 0.35, 0.5, 0.3)
		layer(b, 0.12, 0.12, 700, 650, "pulse", 0.35, 0.5, 0.3), 0.6)
	_sfx("empty", 0.15, func(b):
		layer(b, 0, 0.04, 260, 240, "pulse", 0.5, 0.5, 1.0)
		layer(b, 0.07, 0.06, 180, 160, "pulse", 0.5, 0.5, 1.0), 0.5)
	_sfx("weapon_get", 0.5, func(b):
		layer(b, 0, 0.05, 3500, 2000, "noise", 0.5, 0.5, 2.0)
		layer(b, 0.0, 0.05, 320, 260, "pulse", 0.4, 0.5, 1.0)
		layer(b, 0.12, 0.07, 2500, 1500, "noise", 0.5, 0.5, 2.0)
		layer(b, 0.12, 0.1, 160, 90, "sine", 0.7, 0.5, 1.5)
		melody(b, 0.22, "G5 D6 - -", 0.06, "pulse", 0.35, 0.25, 1.0), 0.7)

	_sfx("step", 0.12, func(b):
		layer(b, 0, 0.09, 150, 70, "sine", 0.8, 0.5, 1.5)
		layer(b, 0, 0.03, 1400, 700, "noise", 0.35, 0.5, 2.0)
		clang(b, 0, 0.07, 420, 0.25), 0.6)
	_sfx("heavy_thump", 0.35, func(b):
		layer(b, 0, 0.32, 95, 32, "sine", 1.0, 0.5, 1.2)
		layer(b, 0, 0.12, 900, 200, "noise", 0.5, 0.5, 1.5), 0.9)

	# ---- guns (one sound per kind of shot)
	_sfx("bolt", 0.13, func(b):
		layer(b, 0, 0.12, 1500, 280, "pulse", 0.55, 0.25, 1.0)
		layer(b, 0, 0.04, 5000, 3000, "noise", 0.15, 0.5, 2.0), 0.5)
	_sfx("rapid", 0.08, func(b): layer(b, 0, 0.075, 1800, 500, "pulse", 0.5, 0.125, 1.0), 0.45)
	_sfx("twin", 0.13, func(b):
		layer(b, 0, 0.11, 1300, 330, "pulse", 0.4, 0.25, 1.0)
		layer(b, 0, 0.11, 1365, 345, "pulse", 0.4, 0.5, 1.0), 0.5)
	_sfx("spread", 0.16, func(b):
		layer(b, 0, 0.14, 950, 240, "pulse", 0.5, 0.5, 1.0)
		layer(b, 0, 0.06, 4000, 2000, "noise", 0.3, 0.5, 2.0), 0.55)
	_sfx("laser", 0.25, func(b):
		layer(b, 0, 0.23, 2600, 1700, "saw", 0.35, 0.5, 0.8, 0.003, 0.03)
		layer(b, 0, 0.23, 2615, 1712, "pulse", 0.25, 0.125, 0.8), 0.5)
	_sfx("plasma", 0.34, func(b):
		layer(b, 0, 0.32, 320, 110, "sine", 0.7, 0.5, 0.8, 0.003, 0.05)
		layer(b, 0, 0.3, 640, 220, "pulse", 0.3, 0.125, 1.0)
		layer(b, 0, 0.1, 3000, 1000, "noise", 0.2, 0.5, 2.0), 0.65)
	_sfx("zap", 0.2, func(b):
		layer(b, 0, 0.18, 9000, 2500, "noise", 0.5, 0.5, 1.0)
		layer(b, 0, 0.18, 1600, 700, "saw", 0.3, 0.5, 1.0, 0.003, 0.08), 0.55)
	_sfx("sonic", 0.4, func(b):
		layer(b, 0, 0.38, 190, 85, "sine", 0.8, 0.5, 0.7, 0.01, 0.0, 30.0)
		layer(b, 0, 0.38, 380, 170, "tri", 0.4, 0.5, 0.8), 0.7)
	_sfx("bullet", 0.07, func(b):
		layer(b, 0, 0.06, 5000, 1400, "noise", 0.7, 0.5, 1.5)
		layer(b, 0, 0.035, 300, 100, "pulse", 0.4, 0.5, 1.0), 0.5)
	_sfx("shotgun", 0.3, func(b):
		layer(b, 0, 0.26, 3500, 350, "noise", 0.9, 0.5, 1.5)
		layer(b, 0, 0.2, 150, 45, "sine", 0.8, 0.5, 1.2), 0.75)
	_sfx("rocket_fire", 0.42, func(b):
		layer(b, 0, 0.4, 700, 2600, "noise", 0.6, 0.5, 0.8, 0.02)
		layer(b, 0, 0.1, 110, 60, "sine", 0.5, 0.5, 1.5), 0.6)
	_sfx("grenade_fire", 0.15, func(b):
		layer(b, 0, 0.13, 240, 110, "sine", 0.8, 0.5, 1.2)
		layer(b, 0, 0.05, 2000, 1200, "noise", 0.3, 0.5, 2.0), 0.6)
	_sfx("saw_fire", 0.27, func(b):
		layer(b, 0, 0.25, 900, 1300, "saw", 0.35, 0.5, 0.8, 0.003, 0.06)
		layer(b, 0, 0.25, 925, 1330, "saw", 0.35, 0.5, 0.8), 0.5)
	_sfx("rail", 0.5, func(b):
		layer(b, 0, 0.05, 3200, 3200, "pulse", 0.35, 0.5, 0.5)
		layer(b, 0.02, 0.45, 1700, 80, "saw", 0.55, 0.5, 1.0)
		layer(b, 0.02, 0.3, 3500, 500, "noise", 0.5, 0.5, 1.5)
		layer(b, 0.02, 0.3, 130, 40, "sine", 0.7, 0.5, 1.2), 0.8)
	_sfx("homing", 0.32, func(b):
		layer(b, 0, 0.22, 600, 1500, "pulse", 0.3, 0.125, 1.0)
		layer(b, 0, 0.3, 1200, 2600, "noise", 0.35, 0.5, 1.0, 0.02), 0.5)
	_sfx("flame", 0.13, func(b): layer(b, 0, 0.13, 900, 650, "noise", 0.6, 0.5, 0.6, 0.01), 0.45)
	_sfx("frost", 0.13, func(b):
		layer(b, 0, 0.13, 7000, 5000, "noise", 0.4, 0.5, 0.6, 0.01)
		layer(b, 0, 0.13, 2600, 2900, "sine", 0.12, 0.5, 1.0), 0.4)
	_sfx("acid", 0.24, func(b):
		layer(b, 0, 0.12, 380, 900, "sine", 0.6, 0.5, 0.5)
		layer(b, 0.1, 0.12, 600, 1200, "sine", 0.45, 0.5, 0.8), 0.5)
	_sfx("inferno", 0.15, func(b):
		layer(b, 0, 0.15, 500, 350, "noise", 0.7, 0.5, 0.5, 0.01)
		layer(b, 0, 0.15, 90, 70, "saw", 0.2, 0.5, 0.8), 0.5)

	# ---- robots and bosses
	_sfx("enemy_shot", 0.16, func(b):
		layer(b, 0, 0.15, 820, 190, "pulse", 0.45, 0.5, 1.0)
		layer(b, 0, 0.05, 3000, 2000, "noise", 0.2, 0.5, 2.0), 0.5)
	_sfx("enemy_swing", 0.15, func(b): layer(b, 0, 0.14, 1800, 450, "noise", 0.5, 0.5, 1.0, 0.02), 0.4)
	_sfx("robot_die", 0.45, func(b):
		layer(b, 0, 0.35, 2500, 200, "noise", 0.8, 0.5, 1.2)
		layer(b, 0, 0.32, 620, 55, "pulse", 0.5, 0.5, 1.0)
		layer(b, 0, 0.25, 110, 40, "sine", 0.6, 0.5, 1.2)
		clang(b, 0.03, 0.3, 700, 0.25), 0.85)
	_sfx("boss_swing", 0.3, func(b):
		layer(b, 0, 0.28, 1300, 280, "noise", 0.7, 0.5, 1.0, 0.03)
		layer(b, 0, 0.22, 130, 50, "sine", 0.5, 0.5, 1.0), 0.7)
	_sfx("boss_charge", 0.8, func(b):
		layer(b, 0, 0.75, 80, 420, "saw", 0.45, 0.5, 0.3, 0.05)
		layer(b, 0, 0.75, 300, 1500, "noise", 0.35, 0.5, 0.3, 0.05), 0.6)
	_sfx("boss_angry", 1.0, func(b):
		layer(b, 0, 0.95, 115, 70, "saw", 0.6, 0.5, 0.8, 0.05, 0.05)
		layer(b, 0, 0.95, 118, 72, "pulse", 0.4, 0.25, 0.8, 0.05, 0.04)
		layer(b, 0, 0.95, 500, 250, "noise", 0.45, 0.5, 0.8, 0.05), 0.85)
	_sfx("quake", 0.9, func(b):
		layer(b, 0, 0.85, 320, 40, "noise", 1.0, 0.5, 1.2)
		layer(b, 0, 0.75, 62, 26, "sine", 1.0, 0.5, 1.0)
		layer(b, 0, 0.12, 3000, 800, "noise", 0.4, 0.5, 2.0), 0.95)
	_sfx("summon", 0.5, func(b):
		layer(b, 0, 0.08, 720, 720, "pulse", 0.4, 0.5, 0.3)
		layer(b, 0.13, 0.08, 720, 720, "pulse", 0.4, 0.5, 0.3)
		layer(b, 0.26, 0.2, 1080, 1080, "pulse", 0.4, 0.5, 0.6), 0.55)
	_sfx("warning", 1.7, func(b):
		for i in 2:
			layer(b, i * 0.82, 0.4, 480, 900, "pulse", 0.4, 0.5, 0.0, 0.01)
			layer(b, i * 0.82 + 0.4, 0.4, 900, 480, "pulse", 0.4, 0.5, 0.2)
			layer(b, i * 0.82, 0.8, 240, 240, "tri", 0.3, 0.5, 0.3), 0.6)

	# ---- props and explosions
	_sfx("explosion", 1.0, func(b):
		layer(b, 0, 0.95, 1600, 55, "noise", 1.0, 0.5, 1.6)
		layer(b, 0, 0.55, 95, 28, "sine", 0.9, 0.5, 1.2)
		layer(b, 0, 0.15, 6000, 2000, "noise", 0.4, 0.5, 2.0), 0.95)
	_sfx("wood_hit", 0.1, func(b):
		layer(b, 0, 0.07, 320, 190, "sine", 0.7, 0.5, 2.0)
		layer(b, 0, 0.04, 1600, 900, "noise", 0.4, 0.5, 2.0), 0.6)
	_sfx("wood_break", 0.4, func(b):
		layer(b, 0, 0.32, 2200, 300, "noise", 0.7, 0.5, 1.5)
		for i in 4:
			layer(b, i * 0.05, 0.06, rng.randf_range(200, 380), 150, "sine", 0.5, 0.5, 2.0), 0.75)
	_sfx("metal_hit", 0.35, func(b):
		clang(b, 0, 0.3, 820, 0.6)
		layer(b, 0, 0.04, 4000, 2000, "noise", 0.4, 0.5, 2.0), 0.6)
	_sfx("metal_break", 0.6, func(b):
		layer(b, 0, 0.5, 1800, 200, "noise", 0.8, 0.5, 1.5)
		clang(b, 0, 0.5, 600, 0.4)
		clang(b, 0.08, 0.4, 950, 0.3)
		layer(b, 0, 0.3, 100, 40, "sine", 0.6, 0.5, 1.2), 0.8)
	_sfx("glass", 0.6, func(b):
		layer(b, 0, 0.25, 9000, 6000, "noise", 0.35, 0.5, 2.0)
		for i in 10:
			layer(b, rng.randf_range(0.0, 0.35), 0.15, rng.randf_range(2800, 5200), 5000, "sine", 0.2, 0.5, 2.0), 0.6)
	_sfx("stone_hit", 0.15, func(b):
		layer(b, 0, 0.1, 900, 300, "noise", 0.7, 0.5, 2.0)
		layer(b, 0, 0.12, 115, 60, "sine", 0.6, 0.5, 1.5), 0.7)
	_sfx("stone_break", 0.8, func(b):
		layer(b, 0, 0.75, 750, 70, "noise", 0.9, 0.5, 1.3)
		layer(b, 0, 0.5, 85, 30, "sine", 0.8, 0.5, 1.2)
		for i in 5:
			layer(b, 0.1 + i * 0.08, 0.06, 1500, 600, "noise", 0.3, 0.5, 2.0), 0.9)
	_sfx("alarm", 2.0, func(b):
		for i in 6:
			layer(b, i * 0.32, 0.3, 620, 1050, "pulse", 0.4, 0.5, 0.0, 0.01), 0.4)
	_sfx("water", 2.2, func(b):
		layer(b, 0, 0.25, 2500, 900, "noise", 0.6, 0.5, 1.0)
		layer(b, 0, 2.2, 6000, 4500, "noise", 0.35, 0.5, 0.6, 0.05, 0.0, 9.0)
		layer(b, 0, 2.2, 1500, 1200, "noise", 0.25, 0.5, 0.6, 0.05), 0.5)

	# ---- pickups
	_sfx("coin", 0.4, func(b):
		# two little metal chimes and a sprinkle of tiny tings: coins landing in a pile
		clang(b, 0, 0.3, 2100, 0.5)
		clang(b, 0.055, 0.35, 2790, 0.45)
		for i in 4:
			layer(b, rng.randf_range(0.01, 0.14), 0.08, rng.randf_range(4200, 6200), 6000, "sine", 0.12, 0.5, 2.0)
		layer(b, 0, 0.02, 9000, 7000, "noise", 0.15, 0.5, 2.0), 0.5)
	_sfx("clink", 0.22, func(b):
		clang(b, 0, 0.12, 2200, 0.5)
		clang(b, 0.06, 0.14, 2700, 0.4), 0.45)
	_sfx("sparkle", 0.6, func(b):
		melody(b, 0, "E6 G#6 B6 E7 G#7 - - -", 0.04, "pulse", 0.35, 0.125, 1.5)
		for i in 8:
			layer(b, 0.1 + i * 0.05, 0.12, rng.randf_range(3000, 6000), 6000, "sine", 0.15, 0.5, 2.0), 0.55)
	_sfx("heal", 0.9, func(b):
		# a warm rising shimmer: health flowing back in
		layer(b, 0, 0.8, 330, 1320, "tri", 0.45, 0.5, 0.7, 0.05, 0.0, 12.0)
		melody(b, 0.05, "C5 E5 G5 C6 E6 - - - - -", 0.07, "pulse", 0.3, 0.25, 0.9, 0.012)
		melody(b, 0.05, "G4 C5 E5 G5 C6 - - - - -", 0.07, "sine", 0.35, 0.5, 0.9)
		for i in 7:
			layer(b, 0.2 + i * 0.07, 0.14, rng.randf_range(2500, 4500), 5000, "sine", 0.1, 0.5, 2.0), 0.6)
	_sfx("energy_up", 0.4, func(b):
		layer(b, 0, 0.36, 300, 1300, "saw", 0.35, 0.5, 0.6)
		layer(b, 0, 0.36, 303, 1315, "pulse", 0.3, 0.125, 0.6), 0.5)
	_sfx("lootbox", 0.8, func(b):
		melody(b, 0, "G5 C6 E6 G6 - - - - -", 0.07, "pulse", 0.45, 0.25, 1.0, 0.01)
		layer(b, 0, 0.6, 196, 196, "tri", 0.4, 0.5, 1.0), 0.6)

	# ---- banners and jingles
	_sfx("fight", 0.6, func(b):
		for m in ["E4", "B4", "E5", "G5"]:
			var f := midi_freq(note_midi(m))
			layer(b, 0, 0.5, f, f, "pulse", 0.25, 0.25, 1.5)
		layer(b, 0, 0.5, 4000, 2000, "noise", 0.4, 0.5, 2.0)
		layer(b, 0, 0.3, 150, 50, "sine", 0.6, 0.5, 1.2), 0.7)
	_sfx("go", 0.35, func(b):
		layer(b, 0, 0.08, 880, 880, "pulse", 0.4, 0.25, 0.3)
		layer(b, 0.12, 0.2, 1320, 1320, "pulse", 0.4, 0.25, 1.0), 0.5)
	_sfx("stage_clear", 3.0, func(b):
		var s := 0.1   # step length (an eighth at 150 bpm is 0.2)
		melody(b, 0, "C5 - C5 - C5 - E5 - G5 - - - E5 - G5 - C6 - - - - - - - - - - -", s, "pulse", 0.4, 0.25, 0.4, 0.006)
		melody(b, 0, "E4 - E4 - E4 - G4 - C5 - - - G4 - C5 - E5 - - - - - - - - - - -", s, "pulse", 0.25, 0.5, 0.4)
		melody(b, 0, "C3 - - - C3 - - - G2 - - - G2 - - - C3 - - - - - - - - - - -", s, "tri", 0.5, 0.5, 0.3)
		for i in 8:
			layer(b, i * 0.2, 0.05, 7000, 6000, "noise", 0.15, 0.5, 2.0)
		layer(b, 1.6, 1.2, 5000, 2000, "noise", 0.25, 0.5, 2.0), 0.8)
	_sfx("ko", 2.4, func(b):
		melody(b, 0, "G4 - - F#4 - - F4 - - E4 - - - - - - - -", 0.12, "pulse", 0.4, 0.5, 0.3, 0.012)
		melody(b, 0, "C3 - - B2 - - Bb2 - - A2 - - - - - - - -", 0.12, "tri", 0.5, 0.5, 0.3), 0.7)

	# ---- specials
	_sfx("shockwave", 0.7, func(b):
		layer(b, 0, 0.65, 130, 38, "sine", 0.9, 0.5, 1.2)
		layer(b, 0, 0.6, 1600, 200, "noise", 0.7, 0.5, 1.2)
		layer(b, 0, 0.3, 420, 100, "saw", 0.3, 0.5, 1.0), 0.9)
	_sfx("dash", 0.35, func(b):
		layer(b, 0, 0.32, 600, 4200, "noise", 0.6, 0.5, 0.8, 0.01)
		layer(b, 0, 0.3, 300, 1300, "pulse", 0.3, 0.125, 1.0), 0.65)
	_sfx("lightning", 0.7, func(b):
		layer(b, 0, 0.65, 11000, 900, "noise", 0.8, 0.5, 1.0, 0.002, 0.0, 23.0)
		layer(b, 0, 0.45, 90, 40, "sine", 0.7, 0.5, 1.0)
		layer(b, 0, 0.3, 2000, 400, "saw", 0.3, 0.5, 1.5, 0.002, 0.15), 0.9)
	_sfx("fang", 0.4, func(b):
		layer(b, 0, 0.35, 200, 950, "saw", 0.5, 0.5, 1.0)
		layer(b, 0, 0.35, 2000, 5000, "noise", 0.4, 0.5, 1.0), 0.75)
	_sfx("shield", 0.8, func(b):
		layer(b, 0, 0.45, 300, 900, "tri", 0.6, 0.5, 0.6)
		layer(b, 0.1, 0.7, 900, 920, "pulse", 0.25, 0.125, 1.0, 0.003, 0.02), 0.6)
	_sfx("cloak", 0.7, func(b):
		layer(b, 0, 0.65, 1300, 180, "sine", 0.6, 0.5, 0.8, 0.003, 0.0, 18.0)
		layer(b, 0, 0.5, 5000, 1000, "noise", 0.2, 0.5, 1.0), 0.6)


# ================================================================ music
## Each song: tempo, sections (4 bars each: a chord per bar and a lead tune of
## 32 eighth notes), the order the sections play in, and its bass and drum style.
## Chords: root note + "m" for minor (e.g. "Em", "C", "Bb", "F#m").

const SONGS := {
	"menu": {"bpm": 152, "bass": "drive", "drums": "rock", "lead": 1.0,
		"order": ["A", "B", "A", "C"],
		"A": [["Am", "F", "C", "G"],
			"A5 . A5 . E5 - A5 -  C6 - B5 - A5 - G5 -  E5 . E5 . G5 - C6 -  B5 - - - G5 - D5 -"],
		"B": [["F", "G", "Em", "Am"],
			"F5 - A5 - C6 - A5 -  G5 - B5 - D6 - B5 -  E5 - G5 - B5 - E6 -  - - - - C6 - B5 -"],
		"C": [["F", "G", "E", "Am"],
			"C6 - A5 - F5 - A5 -  D6 - B5 - G5 - B5 -  G#5 - B5 - E6 - D6 -  C6 - - - A5 - - -"]},
	"stage1": {"bpm": 150, "bass": "drive", "drums": "rock", "lead": 1.0,
		"order": ["A", "B", "A", "C"],
		"A": [["Em", "C", "D", "Em"],
			"E5 . E5 . B4 - E5 -  G5 - E5 - C5 - E5 -  F#5 - A5 - F#5 - D5 -  E5 - - - B4 - - -"],
		"B": [["Am", "C", "D", "B"],
			"A5 - G5 - E5 - C5 -  G5 - - - E5 - G5 -  A5 - F#5 - D5 - A5 -  B5 - - - D#5 - F#5 -"],
		"C": [["C", "D", "Em", "Em"],
			"C6 - B5 - G5 - E5 -  D6 - A5 - F#5 - D5 -  E5 - G5 - B5 - E6 -  - - - - B5 - G5 -"]},
	"stage2": {"bpm": 138, "bass": "drive", "drums": "rock", "lead": 1.0,
		"order": ["A", "B", "A", "C"],
		"A": [["Dm", "Bb", "C", "Dm"],
			"D5 D5 . F5 - D5 G5 -  F5 - D5 - Bb4 - D5 -  E5 - G5 - C6 - G5 -  A5 - - - - - . ."],
		"B": [["Gm", "Bb", "A", "A"],
			"G5 - Bb5 - A5 - G5 -  F5 - D5 - F5 - Bb5 -  A5 - - C#5 E5 - A5 -  G5 - F5 - E5 - C#5 -"],
		"C": [["Bb", "C", "Dm", "Dm"],
			"D6 - C6 - Bb5 - F5 -  E5 - G5 - C6 - E6 -  D6 - - - A5 - F5 -  D5 - - - . . . ."]},
	"stage3": {"bpm": 160, "bass": "gallop", "drums": "drive", "lead": 1.0,
		"order": ["A", "B", "A", "C"],
		"A": [["Gm", "Gm", "Eb", "F"],
			"G4 - Bb4 - D5 - G5 -  F5 - D5 - Bb4 - D5 -  Eb5 - G5 - Bb5 - G5 -  F5 - - - C5 - F5 -"],
		"B": [["Gm", "Eb", "Cm", "D"],
			"Bb5 - A5 - G5 - D5 -  Eb5 - G5 - Bb5 - - -  C6 - Bb5 - G5 - Eb5 -  D5 - F#5 - A5 - D6 -"],
		"C": [["Eb", "F", "Gm", "D"],
			"G5 - - Bb5 - - Eb6 -  F5 - - A5 - - C6 -  D6 - C6 - Bb5 - A5 -  F#5 - - - D5 - - -"]},
	"boss": {"bpm": 172, "bass": "gallop", "drums": "boss", "lead": 1.0,
		"order": ["A", "B", "A", "B"],
		"A": [["Cm", "Cm", "Ab", "Bb"],
			"C5 C5 . C5 Eb5 - G5 -  F#5 - G5 - Eb5 - C5 -  Ab5 - G5 - F5 - Eb5 -  D5 - F5 - Bb5 - - -"],
		"B": [["Cm", "Db", "Cm", "G"],
			"C6 - B5 - C6 - G5 -  Ab5 - F5 - Db5 - F5 -  G5 - Eb5 - C5 - Eb5 -  D5 - F5 - G5 - B5 -"]},
}

## Drum patterns, 16 steps a bar: k = kick, s = snare, h = hi-hat (x = hit).
const DRUMS := {
	"light": {"k": "x.......x.......", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.x."},
	"rock": {"k": "x......xx.x.....", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.x."},
	"drive": {"k": "x...x...x...x...", "s": "....x.......x..x", "h": "xxxxxxxxxxxxxxxx"},
	"boss": {"k": "x..xx...x..xx...", "s": "....x.......x.xx", "h": "xxxxxxxxxxxxxxxx"},
}


## Chord name -> [root pitch class, is minor].
static func chord_info(c: String) -> Array:
	var pc: int = NOTE_PC[c[0]]
	var rest := c.substr(1)
	if rest.begins_with("#"):
		pc += 1
		rest = rest.substr(1)
	elif rest.begins_with("b"):
		pc -= 1
		rest = rest.substr(1)
	return [posmod(pc, 12), rest == "m"]


func _render_song(song: Dictionary) -> PackedFloat32Array:
	var beat: float = 60.0 / song.bpm
	var bar := beat * 4.0
	var bars: int = song.order.size() * 4
	var length := bar * bars
	var tail := 1.5
	var lead := _buf(length + tail)
	var rest := _buf(length + tail)
	var step16 := beat / 4.0
	var bar_i := 0
	for sec_name in song.order:
		var sec: Array = song[sec_name]
		var chords: Array = sec[0]
		var t_sec := bar_i * bar
		# lead tune: a bright pulse, doubled by a quieter wider pulse (a fuller 16-bit sound)
		var lv: float = 0.22 * song.lead
		melody(lead, t_sec, sec[1], beat / 2.0, "pulse", lv, 0.25, 0.35, 0.008)
		melody(lead, t_sec, sec[1], beat / 2.0, "pulse", lv * 0.45, 0.5, 0.35, 0.0, 1.004)
		for c in 4:
			var t := t_sec + c * bar
			var info := chord_info(chords[c])
			var root: int = info[0]
			var third := 3 if info[1] else 4
			_bass(rest, t, step16, root + 36, song.bass)
			# arpeggio of the chord, 16th notes, soft and thin
			var tones := [root + 60, root + 60 + third, root + 67, root + 72]
			for s in 16:
				var f := midi_freq(tones[s % 4])
				layer(rest, t + s * step16, step16 * 0.9, f, f, "pulse", 0.05, 0.125, 1.5)
			# a soft pad: the chord held through the bar (triangle waves)
			for m in [root + 48 + third, root + 55]:
				var f := midi_freq(m)
				layer(rest, t, bar, f, f, "tri", 0.05, 0.5, 0.4, 0.05)
			_drums(rest, t, step16, song.drums, bar_i == bars - 1, c == 0)
			bar_i += 1
	# echo on the lead tune (3/8 of a beat... a dotted eighth), then mix everything
	var delay := int(beat * 0.75 * RATE)
	for i in range(delay, lead.size()):
		lead[i] += lead[i - delay] * 0.32
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in lead.size():
		var v := lead[i] + rest[i]
		var j := i % n   # the tail after the end wraps round to the start: a seamless loop
		out[j] += v
	for i in n:
		# gentle low-pass smooths the harsh edges of the square waves, then a soft limiter
		lp += (out[i] - lp) * 0.55
		out[i] = lp / (1.0 + absf(lp) * 0.6)
	return _finish(out, 0.8)


func _bass(b: PackedFloat32Array, t: float, step16: float, root: int, style: String) -> void:
	var pattern: Array
	match style:
		"pump":   # eighths, root and octave
			pattern = [0, -1, 12, -1, 0, -1, 12, -1, 0, -1, 12, -1, 0, -1, 7, -1]
		"drive":
			pattern = [0, -1, 0, -1, 12, -1, 0, -1, 0, -1, 0, -1, 12, -1, 10, -1]
		"gallop":
			pattern = [0, -1, 0, 0, 12, -1, 0, 0, 0, -1, 0, 0, 12, -1, 10, 7]
	for s in 16:
		if pattern[s] < 0:
			continue
		var len_ := 2 if s + 1 < 16 and pattern[s + 1] < 0 else 1
		var f := midi_freq(root + pattern[s])
		layer(b, t + s * step16, step16 * len_ * 0.95, f, f, "tri", 0.34, 0.5, 0.25, 0.004)
		# a little pulse on top so the bass is heard on small tablet speakers
		layer(b, t + s * step16, step16 * len_ * 0.8, f * 2.0, f * 2.0, "pulse", 0.05, 0.25, 1.0)


func _drums(b: PackedFloat32Array, t: float, step16: float, style: String, last_bar: bool, first_bar: bool) -> void:
	var p: Dictionary = DRUMS[style]
	var snare: String = p.s
	if last_bar:
		snare = snare.substr(0, 12) + "xxxx"   # a drum fill into the loop
	for s in 16:
		var ts := t + s * step16
		if p.k[s] == "x":
			layer(b, ts, 0.16, 150, 42, "sine", 0.55, 0.5, 1.5)
			layer(b, ts, 0.01, 2000, 1000, "noise", 0.1, 0.5, 1.0)
		if snare[s] == "x":
			var vol := 0.3 if (last_bar and s >= 12) else 0.38
			layer(b, ts, 0.15, 5000, 3000, "noise", vol, 0.5, 1.6)
			layer(b, ts, 0.07, 220, 160, "tri", 0.25, 0.5, 1.5)
		if p.h[s] == "x":
			layer(b, ts, 0.03, 11000, 9000, "noise", 0.07 if s % 2 == 0 else 0.045, 0.5, 2.0)
	if first_bar:
		layer(b, t, 0.7, 9000, 4000, "noise", 0.12, 0.5, 2.0)   # cymbal at the start of each section
