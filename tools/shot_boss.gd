extends SceneTree
## Pictures of one stage boss in each of its poses (idle, walk, windup, strike, hurt, fire, charge, slam),
## next to the player's mech for size. Saves <out>/<pose>.png. Needs a display (not --headless):
##   godot --path . --rendering-driver opengl3 --fixed-fps 60 --quit-after 900 -s tools/shot_boss.gd -- C:/temp/boss [boss id, default wrecker] [right = faces right]

var frames := 0
var game
var boss
var out := ""
var id := "wrecker"
const POSES := [
	["idle", 2, "", false], ["walk", 2, "", true], ["windup", 3, "punch", false], ["strike", 4, "punch", false],
	["hurt", 6, "", false], ["fire", 4, "missiles", false], ["charge", 4, "charge", false],
	["slam_up", 3, "slam", false], ["slam_down", 4, "slam", false]]   # [name, state (Boss.State), attack, moving]


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		var args := OS.get_cmdline_user_args()
		out = args[0] if args.size() > 0 else "user://boss"
		id = args[1] if args.size() > 1 else "wrecker"
		DirAccess.make_dir_recursive_absolute(out)
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames == 20:
		game._start_boss()
		if id != "wrecker":
			game.boss.queue_free()
			game.boss = game._make_boss(id)
			game.world.add_child(game.boss)
		boss = game.boss
		boss.set_process(false)
		boss.set_physics_process(false)
		boss.position = game.player.position + Vector2(300.0, 0.0)
		boss.facing = 1.0 if "right" in OS.get_cmdline_user_args() else -1.0
	if frames > 40:
		var i := (frames - 40) / 12
		var step := (frames - 40) % 12
		if i >= POSES.size():
			quit()
			return false
		var p: Array = POSES[i]
		boss.state = p[1]
		boss.attack = p[2]
		boss.moving = p[3]
		boss.walk_phase = 0.9
		boss.state_time = 0.3
		boss.position = game.player.position + Vector2(300.0, 0.0)
		boss.queue_redraw()
		if step == 8:
			var pos: Vector2 = boss.get_global_transform_with_canvas().origin * game.PIXEL_SCALE
			print(pos, " ", boss.position, " ", game.player.position)
			var img := root.get_texture().get_image()
			var r := Rect2i(int(pos.x) - 520, int(pos.y) - 480, 700, 540).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			img.get_region(r).save_png(out + "/%s.png" % p[0])
	return false
