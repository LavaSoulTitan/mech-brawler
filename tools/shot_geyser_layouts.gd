extends SceneTree
## Screenshots of random volcanic geyser layouts with every vent erupting, to see them sit on grey rock:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 --quit-after 1500 -s tools/shot_geyser_layouts.gd -- docs/concepts/pvp_arenas/shots/geyser3 [seeds...]
## (not --headless: it needs a picture)
var frames := 0
var game
var dir := ""
var seeds: Array = [11, 22, 33]
var idx := 0
var t0 := 0
func _process(_d) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		var args := OS.get_cmdline_user_args()
		dir = args[0] if args.size() > 0 else "."
		if args.size() > 1:
			seeds = []
			for s in args.slice(1):
				seeds.append(int(s))
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.owned = ["rustback", "sparrow"]
		profile.data.p2_selected = "sparrow"
		profile.current_stage = 0
		profile.pvp = true
		t0 = frames
		_start()
	elif game != null and frames - t0 == 175:
		for g in get_nodes_in_group("pvp_geysers"):
			g.clock = 5.45
		for p in game.players:
			p.position = Vector2(300.0 + 1700.0 * p.pid, 1290.0)
	elif game != null and frames - t0 == 179:
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(dir) + "/layout_%d.png" % seeds[idx])
		game.queue_free()
		game = null
		idx += 1
		if idx >= seeds.size():
			quit()
		else:
			t0 = frames
			_start()
	return false

func _start() -> void:
	var Main = load("res://scripts/main.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = seeds[idx]
	Main.pvp_arena_fixed = "volcanic"
	Main.pvp_cover_fixed = []
	Main.pvp_geysers_fixed = Main.pvp_geyser_layout(rng, Main.pvp_lava_image())
	Main.pvp_geyser_spots = Main.pvp_geysers_fixed.duplicate()
	Main.pvp_cover_fixed = Main.pvp_cover_layout(rng, "volcanic")
	print("seed ", seeds[idx], " vents ", Main.pvp_geysers_fixed)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
