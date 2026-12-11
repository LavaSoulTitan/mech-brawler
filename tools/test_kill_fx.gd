extends SceneTree
## Checks the Legendary / Mythical kill effects (kill_fx.gd) and the Riftborn's wet,
## squishy sounds, on a throwaway profile (never the real saves):
##  - every Legendary and Mythical gun and melee weapon has a kill style, ordinary ones don't
##  - robots and Riftborn finished by each style play that effect (a "killfx" node)
##  - a real Rail Gun shot marks the robot it hits with the gun that fired it
##  - Riftborn squish when hit and splat when they burst; robots still ping
##  - the new sounds are loaded
##   godot --headless --path . --fixed-fps 60 --quit-after 2400 -s tools/test_kill_fx.gd
## Without --headless (and with --rendering-driver opengl3) pass a folder after "--"
## to save screenshots, e.g.  -- C:/temp/shots

var KillFx   # load()ed at run time: it uses the Audio autoload
const Weapons = preload("res://scripts/weapons.gd")
const KILLS := [["grunt", "inferno_beam", "melt"], ["crawler", "inferno_rack", "nova"],
	["grunt", "storm", "zap"], ["heavy", "railgun", "rail"], ["shellback", "swarm", "chain"],
	["grunt", "wrecking_ball", "launch"], ["riftbrute", "quake_hammer", "crush"],
	["crawler", "arc_saber", ""], ["grunt", "blaster", ""]]

var frames := 0
var t := 0
var game
var audio
var shots := ""
var problems: Array = []
var seen := {}
var step := 0
var victim
var spawned := false
var shot_taken := false
var fx_age := 0
var want := ""
var wait := 0
var rail_target


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		var profile = root.get_node("Profile")
		profile.testing = true
		profile.data = profile.defaults()
		profile.current_stage = 0
		audio = root.get_node("Audio")
		KillFx = load("res://scripts/kill_fx.gd")
		var args := OS.get_cmdline_user_args()
		shots = args[0] if args.size() > 0 else ""
		_check_tables()
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if game == null:
		return false
	t += 1
	var p = game.players[0]
	p.invuln_timer = 1.0
	p.hp = maxi(p.hp, 40)
	for fx in get_nodes_in_group("killfx"):
		seen[fx.style] = true
	if t == 30:
		game._lock_arena(0.0)
	elif t > 40 and step < KILLS.size():
		_run_kill()
	elif step == KILLS.size():
		step += 1
		_rail_shot(p)
	elif step == KILLS.size() + 1:
		wait += 1
		if wait == 50:
			Input.action_release("fire")
		if wait == 120:
			step += 1
			if rail_target == null or not is_instance_valid(rail_target) or rail_target.last_weapon != "railgun":
				problems.append("a Rail Gun shot didn't mark its robot with the gun (got '%s')"
					% ("" if rail_target == null or not is_instance_valid(rail_target) else rail_target.last_weapon))
			_finish()
	return false


func _check_tables() -> void:
	for table in [Weapons.GUNS, Weapons.MELEE]:
		for id in table:
			var big: bool = table[id].get("rarity", "") in ["Legendary", "Mythical"]
			var s: String = KillFx.style_for(id)
			if big and s == "":
				problems.append("%s is %s but has no kill effect" % [id, table[id].rarity])
			if not big and s != "":
				problems.append("%s is only %s but has a kill effect" % [id, table[id].get("rarity", "?")])


## One victim per row: spawn it, hit it once (to hear it), finish it with the weapon.
func _run_kill() -> void:
	var row: Array = KILLS[step]
	if not spawned:
		spawned = true
		_clear()
		for fx in get_nodes_in_group("killfx"):
			fx.queue_free()
		seen.clear()
		audio._last.clear()
		victim = game._spawn_enemy(row[0], game.players[0].position + Vector2(220.0, 0.0))
		want = row[2]
		shot_taken = false
		fx_age = 0
		wait = 0
		return
	wait += 1
	var live := is_instance_valid(victim)
	if wait == 5 and live:
		victim.take_shot(1, victim.facing)   # from behind: a shellback's front turns shots
		var riftborn: bool = victim.is_in_group("riftborn")
		var sound := "squish" if riftborn else "ping"
		if not audio._last.has(sound):
			problems.append("%s made no '%s' sound when shot" % [row[0], sound])
		if riftborn and audio._last.has("ping"):
			problems.append("%s (a Riftborn) still pings like metal" % row[0])
	elif wait == 10 and live:
		victim.last_weapon = row[1]
		victim.take_shot(9999, victim.facing, 1.0)
	elif wait > 10 and wait < 140 and not shot_taken and get_nodes_in_group("killfx").size() > 0:
		fx_age += 1
		if fx_age == 8 or (want == "nova" and fx_age == 12):
			shot_taken = true
			_shot(row[1])
	elif wait == 140:
		if want != "" and not seen.has(want):
			problems.append("%s finished by %s: no '%s' effect" % [row[0], row[1], want])
		if want == "" and not seen.is_empty():
			problems.append("%s finished by %s: an effect played (%s) but shouldn't" % [row[0], row[1], seen.keys()])
		if KILLS[step][0] in ["crawler", "shellback", "riftbrute"] and not audio._last.has("splat"):
			problems.append("%s burst without a splat" % row[0])
		print("%s + %s -> %s" % [row[0], row[1], seen.keys()])
		spawned = false
		step += 1


## A real shot: the player fires the Rail Gun at a heavy right in front.
func _rail_shot(p) -> void:
	_clear()
	p.setup(p.mech_id, "railgun", "blaster")
	rail_target = game._spawn_enemy("heavy", p.position + Vector2(260.0, 0.0))
	rail_target.max_hp = 9999
	rail_target.hp = 9999
	p.facing = 1.0
	wait = 0
	Input.action_press("fire")


func _clear() -> void:
	for e in game.alive.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	game.alive.clear()


func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png(shots.path_join("kill_" + name + ".png"))


func _finish() -> void:
	for s in ["squish", "splat", "squelch", "gloop", "creature_hurt", "kaiju_step"]:
		if not audio._sfx.has(s):
			problems.append("sound not loaded: " + s)
	print("PROBLEMS: ", "none" if problems.is_empty() else "")
	for pr in problems:
		print("  - ", pr)
	quit()
