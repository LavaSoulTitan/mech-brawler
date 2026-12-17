extends SceneTree
## Screenshots of the THUNDERSTRIKE in the game: the muzzle clap the moment it fires, and the bolt jumping along a line
## of robots. Saves <out>_clap.png and <out>_chain.png. Needs a display (not --headless), throwaway profile:
##   godot --path . --rendering-driver opengl3 --fixed-fps 60 --quit-after 300 -s tools/shot_thunderstrike.gd -- C:/temp/ts [mech id]

var frames := 0
var game
var player
var out := "user://thunderstrike"
var things: Array = []
var t_fire := 0


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		var args := OS.get_cmdline_user_args()
		if args.size() > 0:
			out = args[0]
		profile.data.weapons = ["blaster", "thunderstrike"]
		profile.data.primary = "thunderstrike"
		profile.data.secondary = "blaster"
		if args.size() > 1:
			profile.data.selected = args[1]
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames < 60:
		return false
	for e in get_nodes_in_group("enemies"):
		if not (e in things):
			e.queue_free()
	for c in get_nodes_in_group("breakable"):
		c.remove_from_group("breakable")
		c.visible = false
	player = game.player
	player.hp = 9999
	player.position = Vector2(player.position.x, 580.0)
	player.facing = 1.0
	player.move_dir = Vector2.ZERO
	player.aim_dir = Vector2(1.0, 0.0)
	if frames == 61:
		for i in 5:
			var e = load("res://scripts/enemy.gd").new()
			e.kind = "grunt"
			e.position = Vector2(player.position.x + 300.0 + i * 130.0, 580.0 + (i % 2) * 6.0 - (90.0 if i == 2 else 0.0))
			e.entered = true
			game.world.add_child(e)
			e.set_physics_process(false)
			e.hp = 500
			e.max_hp = 500
			things.append(e)
	if frames == 70:
		player.try_fire()
		t_fire = frames
	if frames == t_fire + 2 and t_fire > 0:
		root.get_texture().get_image().save_png(out + "_clap.png")
	if frames == t_fire + 17 and t_fire > 0:
		root.get_texture().get_image().save_png(out + "_chain.png")
		print("saved ", out)
		quit()
	return false
