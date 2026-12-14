extends SceneTree
## A full-screen picture of a kaiju fight (camera pulled back) with the kaiju standing in the top lane and the
## bottom lane. Saves <out>/top.png and <out>/bottom.png. Needs a display (not --headless):
##   godot --path . --rendering-driver opengl3 --fixed-fps 60 --quit-after 900 -s tools/shot_kaiju_view.gd -- C:/temp/view [boss id] [stage index]
## Window is 1280 x 800 (the Fire tablet's shape).

var frames := 0
var game
var out := ""
var id := "glacimaw"
const Cfg = preload("res://scripts/config.gd")


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		var args := OS.get_cmdline_user_args()
		out = args[0] if args.size() > 0 else "user://view"
		id = args[1] if args.size() > 1 else "glacimaw"
		profile.current_stage = int(args[2]) if args.size() > 2 else 0
		DirAccess.make_dir_recursive_absolute(out)
		root.size = Vector2i(1280, 800)
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames == 20:
		game._start_boss()
		if id != game.stage_def.boss:
			game.boss.queue_free()
			game.boss = game._make_boss(id)
			game.world.add_child(game.boss)
			game._kaiju_view(id)
			game._lock_arena(Cfg.stage_width)
		game.boss.set_process(false)
		game.boss.set_physics_process(false)
	if frames > 20:
		var b = game.boss
		b.facing = -1.0
		b.state = 1   # CHOOSE: standing
		b.moving = false
		var lane := Cfg.LANE_TOP if frames < 200 else Cfg.LANE_BOTTOM
		b.position = Vector2(game.player.position.x + 420.0, lane)
		game.player.position.y = (Cfg.LANE_TOP + Cfg.LANE_BOTTOM) * 0.5
		b.queue_redraw()
		if frames == 190 or frames == 380:
			root.get_texture().get_image().save_png(out + ("/top.png" if frames == 190 else "/bottom.png"))
		if frames > 390:
			quit()
	return false
