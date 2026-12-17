extends SceneTree
## Screenshots of the volcanic arena's middle lava geyser in each stage (idle crack, warning, three frames of the
## eruption, cooling), cropped round the vent and enlarged 2x, saved into a folder:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 --quit-after 600 -s tools/shot_geysers.gd -- docs/concepts/pvp_arenas/shots/geyser
## (not --headless: it needs a picture)
const STEPS := [["1_idle", 2.5], ["2_warning_early", 3.7], ["3_warning_late", 4.8], ["4_erupt_start", 5.12], ["5_erupt_mid_a", 5.45],
	["6_erupt_mid_b", 5.62], ["7_erupt_end", 5.88], ["8_cooling_red", 0.3], ["9_cooling_dim", 0.9]]
var frames := 0
var game
var dir := ""
var step := 0
func _process(_d) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		var args := OS.get_cmdline_user_args()
		dir = args[0] if args.size() > 0 else "."
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.owned = ["rustback", "sparrow"]
		profile.data.p2_selected = "sparrow"
		profile.current_stage = 0
		profile.pvp = true
		var Main = load("res://scripts/main.gd")
		Main.pvp_arena_fixed = "volcanic"
		Main.pvp_cover_fixed = [["pvp_slab", 560.0, 650.0], ["pvp_basalt", 2000.0, 1200.0]]
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
	elif frames > 170 and (frames - 170) % 4 == 0 and step < STEPS.size():
		var mid
		for g in get_nodes_in_group("pvp_geysers"):
			if is_equal_approx(g.position.x, 1280.0):
				mid = g
		for p in game.players:   # (out of the way, and out of the damage)
			p.position = Vector2(300.0 + 400.0 * p.pid, 1300.0)
		mid.clock = STEPS[step][1]
		step += 1
	elif frames > 170 and (frames - 170) % 4 == 2 and step > 0 and step <= STEPS.size():
		var img := root.get_texture().get_image()
		var crop := img.get_region(Rect2i(300, 200, 680, 340))
		crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_NEAREST)
		crop.save_png(ProjectSettings.globalize_path(dir) + "/geyser_" + STEPS[step - 1][0] + ".png")
		if step == STEPS.size():
			quit()
	return false
