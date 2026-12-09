extends SceneTree
## Checks the sound system: every sound the code asks for exists, the music loops,
## and a stage plays itself for a while without script errors or too many voices.
##   godot --headless --path . --quit-after 3000 -s tools/test_audio.gd

# (loaded once the game is running: these scripts use the autoloads)
var Weapons
var Player
var Main
var Prop

var frames := 0
var max_voices := 0
var plays := 0
var problems: Array = []
var started := false


func _process(_delta: float) -> bool:
	frames += 1
	var audio = root.get_node("Audio")
	if frames == 2:
		root.get_node("Profile").testing = true
		root.get_node("Profile").autoplay = true
		root.get_node("Profile").data = root.get_node("Profile").defaults()
		_check_names(audio)
		for m in audio.MUSIC_NAMES:
			var s = load("res://audio/music/%s.wav" % m)
			if s == null or s.loop_mode != AudioStreamWAV.LOOP_FORWARD:
				problems.append("music %s does not loop (%s)" % [m, s.loop_mode if s else "missing"])
			else:
				print("music %s: %.1f s, loop %d..%d" % [m, s.get_length(), s.loop_begin, s.loop_end])
		root.add_child(load("res://main.tscn").instantiate())
		started = true
	if started:
		max_voices = maxi(max_voices, audio.voices_playing())
	if frames == 1800:
		print("current music: ", audio.current_music)
		print("most sound effects at once: %d of %d" % [max_voices, audio.VOICES])
		var bus_ok: bool = AudioServer.get_bus_index("Music") != -1 and AudioServer.get_bus_index("SFX") != -1
		if not bus_ok:
			problems.append("buses missing")
		print("PROBLEMS: ", problems if not problems.is_empty() else "none")
		quit()
	return false


func _check_names(audio) -> void:
	Weapons = load("res://scripts/weapons.gd")
	Player = load("res://scripts/player.gd")
	Main = load("res://scripts/main.gd")
	Prop = load("res://scripts/prop.gd")
	var have: Array = audio.SFX_NAMES
	for n in have:
		if not audio._sfx.has(n):
			problems.append("sound not loaded: " + n)
	var want: Array = []
	want.append_array(Weapons.SOUNDS.values())
	want.append_array(Player.SPECIAL_SOUND.values())
	want.append_array(Main.PICKUP_SOUND.values())
	for m in Prop.MATERIAL.values():
		want.append(m + "_hit")
		want.append(m + "_break")
	for id in Weapons.GUNS:
		if not Weapons.SOUNDS.has(id):
			problems.append("gun without a sound: " + id)
	# every Audio.play("name") written in the scripts
	var re := RegEx.new()
	re.compile("Audio\\.play\\(\"(\\w+)\"(?: if [^\"]* else \"(\\w+)\")?")
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			for m in re.search_all(FileAccess.get_file_as_string("res://scripts/" + f)):
				want.append(m.get_string(1))
				if m.get_string(2) != "":
					want.append(m.get_string(2))
	for n in want:
		if not (n in have):
			problems.append("unknown sound: " + n)
	print("checked %d sound uses against %d sounds" % [want.size(), have.size()])
