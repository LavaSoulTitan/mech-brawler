extends SceneTree
## Checks that the playable Riftborn (Dreadferno, Shivertail, Voltwing) keep walking:
## - walking along the street and in and out of the screen (up and down the lanes),
## - walking while they breathe fire (the legs keep stepping, the head turns to the aim),
## - marching off the screen by themselves at the end of a stage (auto_exit).
## On a throwaway profile (never the real saves).
##   godot --headless --path . --fixed-fps 60 --quit-after 2400 -s tools/test_creature_walk.gd

const ALLIES := ["dreadferno", "shivertail", "voltwing"]
const CASES := ["right", "down", "up", "fire_walk", "fire_up_walk", "auto_exit"]

var frames := 0
var game
var player
var problems: Array = []
var ally := 0
var case_i := 0
var t0 := 0
var seen := {}


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		_start(profile)
		return false
	if game == null or frames < t0:
		return false
	if frames == t0:
		player = game.player
		for e in get_nodes_in_group("enemies"):
			e.queue_free()
		player.position = Vector2(700.0, 580.0)
		seen.clear()
		return false
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	var f := frames - t0
	var c: String = CASES[case_i]
	_drive(c)
	if f > 20:
		var pose: Array = player.sprite_pose()
		seen[pose[0] + ":" + str(pose[1] % 8)] = true
	if f == 90:
		_check(c)
		_release()
		case_i += 1
		t0 = frames + 1
		player.position = Vector2(700.0, 580.0)
		player.auto_exit = false
		player.heat.clear()
		player.overheated.clear()
		if case_i >= CASES.size():
			case_i = 0
			ally += 1
			if ally >= ALLIES.size():
				_finish()
				return true
			game.queue_free()
			game = null
			_start(profile)
	return false


func _start(profile) -> void:
	var id: String = ALLIES[ally]
	profile.data.owned.append(id)
	profile.select_mech(id)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	t0 = frames + 30


func _drive(c: String) -> void:
	_release()
	player.hp = player.max_hp
	player.hurt_timer = 0.0
	match c:
		"right":
			Input.action_press("move_right")
		"down":
			Input.action_press("move_down")
		"up":
			Input.action_press("move_up")
		"fire_walk":
			Input.action_press("move_right")
			Input.action_press("fire")
			player.heat.clear()
			player.overheated.clear()
		"fire_up_walk":
			Input.action_press("move_left")
			Input.action_press("aim_up")
			player.heat.clear()
			player.overheated.clear()
		"auto_exit":
			player.auto_exit = true


func _release() -> void:
	for a in ["move_right", "move_left", "move_up", "move_down", "fire", "aim_up"]:
		Input.action_release(a)


func _check(c: String) -> void:
	var keys := seen.keys()
	var walk_frames := 0
	var anims := {}
	for k in keys:
		var a: String = k.split(":")[0]
		anims[a] = true
		if a.ends_with("walk"):
			walk_frames += 1
	var name := "%s %s" % [ALLIES[ally], c]
	print(name, ": ", anims.keys(), " walk frames seen ", walk_frames)
	if walk_frames < 4:
		problems.append(name + ": the legs did not walk (" + str(anims.keys()) + ")")
	if c.begins_with("fire") and not anims.keys().any(func(a): return a.begins_with("breath") and a.ends_with("_walk")):
		problems.append(name + ": no walking breath pose while firing")
	if c == "fire_up_walk" and not anims.keys().any(func(a): return a.begins_with("breath_up")):
		problems.append(name + ": the head did not turn up while aiming up")


func _finish() -> void:
	if problems.is_empty():
		print("CREATURE WALK OK")
	else:
		for p in problems:
			print("PROBLEM: ", p)
