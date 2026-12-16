extends SceneTree
## Screenshot of the guns' shots in flight (shot_art.gd): every textured kind fired in its own row
## across stage 1 at its real rate, plus a few flying left and aimed up, saved as one PNG.
## Needs a display (not --headless), on a throwaway profile (never the real saves):
##   godot --path . --rendering-driver opengl3 --fixed-fps 60 --quit-after 400 -s tools/shot_weapon_fx.gd -- C:/temp/fx.png [stage index] [kinds]

## [kind, seconds between shots]
const ROWS := [["bolt", 0.2], ["bullet", 0.08], ["shell", 0.11], ["rocket", 0.6], ["homing", 0.5], ["flame", 0.05],
	["inferno", 0.07], ["frost", 0.06], ["plasma", 0.5], ["laser", 0.35], ["rail", 0.9], ["acid", 0.25],
	["spread", 0.3], ["sonic", 0.6], ["saw", 0.45], ["zap", 0.2], ["grenade", 0.75]]

var frames := 0
var game
var out := ""
var timers: Array = []
var rows: Array = ROWS


func _process(delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		var args := OS.get_cmdline_user_args()
		if args.size() > 2:   # only these rows, e.g. spread,sonic,saw
			var only := Array(args[2].split(","))
			rows = ROWS.filter(func(r): return r[0] in only)
		out = args[0] if args.size() > 0 else "user://weapon_fx.png"
		profile.current_stage = int(args[1]) if args.size() > 1 else 0
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames < 60:
		return false
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	for c in get_nodes_in_group("breakable"):
		c.remove_from_group("breakable")
		c.visible = false
	if frames == 60:
		game.player.visible = false
		game.player.set_physics_process(false)
		game.ui_layer.visible = false
		for r in rows:
			timers.append(0.0)
	var mid: float = game.camera.get_screen_center_position().x
	for i in rows.size():
		timers[i] -= delta
		if timers[i] <= 0.0:
			timers[i] = rows[i][1]
			var lift := 640.0 - i * (600.0 / rows.size())
			game.fire_player_shot(Vector2(mid - 600.0, 672.0), 1.0, rows[i][0], lift, 0.0)
			if i in [0, 3, 5]:   # the same, flying left from the right-hand side (flipped pictures)
				game.fire_player_shot(Vector2(mid + 600.0, 672.0), -1.0, rows[i][0], lift + 22.0, 0.0)
			if i == 0 or i == 3:   # aimed up and to the right
				game.fire_player_shot(Vector2(mid + 100.0, 672.0), Vector2(1.0, 0.6), rows[i][0], 40.0 + i * 40.0, 0.0)
	if frames == 200:
		root.get_texture().get_image().save_png(out)
		print("saved ", out)
		quit()
	return false
