extends SceneTree
## Screenshots of the three Riftborn Earth robots (grunt, shooter, heavy) in stage 1 next to Rustback: standing,
## winding up, striking, hurt. Needs a display (not --headless), on a throwaway profile:
##   godot --path . --rendering-driver opengl3 --quit-after 600 -s tools/shot_earth_enemies.gd -- C:/temp/earth [grunt,shooter,heavy or hopper,sniper,mortar]
var frames := 0
var game
var out := ""
var es := []
var kinds := ["grunt", "shooter", "heavy"]

func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		var args := OS.get_cmdline_user_args()
		out = args[0] if args.size() > 0 else "user://earth"
		if args.size() > 1:
			kinds = Array(args[1].split(","))
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
	if frames == 40:
		var p = game.player.position
		var i := 0
		for k in kinds:
			var e = game._spawn_enemy(k, p + Vector2(260.0 + 230.0 * i, 20.0 + 25.0 * i))
			e.set_physics_process(false)
			e.facing = -1.0
			es.append(e)
			i += 1
		game.player.set_physics_process(false)
	if frames in [50, 60, 70, 80]:
		var st := [["idle", 0], ["windup", 1], ["strike", 2], ["hurt", 3]]
		var s = st[[50, 60, 70, 80].find(frames)]
		for e in es:
			e.state_time = 0.1
			match s[0]:
				"windup": e.state = e.State.WINDUP
				"strike": e.state = e.State.RECOVER; e.state_time = 0.2 if not e.kind in ["shooter", "sniper", "mortar"] else 0.1
				"hurt": e.state = e.State.HURT
				_: e.state = e.State.WALK; e.moving = false
			e.queue_redraw()
		_save("_" + s[0])
	if frames == 90:
		quit()
	return false

func _save(tag: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png(out + tag + ".png")
	print("saved ", out + tag + ".png")
