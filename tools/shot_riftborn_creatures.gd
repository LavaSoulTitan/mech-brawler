extends SceneTree
## Screenshots of the rooted Riftborn creatures (tendrilpod, broodegg, rift) in stage 1 next to Rustback, in six poses.
## Needs a display (not --headless), on a throwaway profile:
##   godot --path . --rendering-driver opengl3 --quit-after 700 -s tools/shot_riftborn_creatures.gd -- C:/temp/rb [tendrilpod,broodegg,rift]
var frames := 0
var game
var out := ""
var es := []
var kinds := ["tendrilpod", "broodegg", "rift"]   # also skitterwing, spitbloat, shellback
const POSES := ["idle", "lash_windup", "lash", "spit_windup", "spit", "hurt"]

func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		var args := OS.get_cmdline_user_args()
		out = args[0] if args.size() > 0 else "user://rb"
		if args.size() > 1:
			kinds = Array(args[1].split(","))
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
	if frames == 40:
		var p = game.player.position
		var i := 0
		for k in kinds:
			var e = game._spawn_enemy(k, p + Vector2(260.0 + 230.0 * i, 20.0))
			e.set_physics_process(false)
			e.facing = -1.0
			es.append(e)
			i += 1
		game.player.set_physics_process(false)
	for n in POSES.size():
		if frames == 50 + n * 10:
			for e in es:
				e.state_time = 0.1
				e.lashing = POSES[n].begins_with("lash")
				match POSES[n]:
					"lash_windup", "spit_windup": e.state = e.State.WINDUP; e.state_time = 0.5
					"lash", "spit": e.state = e.State.RECOVER; e.state_time = 0.2
					"hurt": e.state = e.State.HURT
					_: e.state = e.State.WALK
				e.queue_redraw()
			_save("_" + str(n) + "_" + POSES[n])
	if frames == 120:
		quit()
	return false

func _save(tag: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png(out + tag + ".png")
	print("saved ", out + tag + ".png")
