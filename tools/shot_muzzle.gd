extends SceneTree
## Where do shots come out? Six mechs on stage 1, each firing a different gun at a different angle,
## saved as one PNG a moment after they fire (to check that every shot starts at the muzzle tip).
## Needs a display (not --headless), on a throwaway profile (never the real saves):
##   godot --path . --rendering-driver opengl3 --fixed-fps 60 --quit-after 400 -s tools/shot_muzzle.gd -- C:/temp/m.png blaster,rocket,flamethrower,laser,railgun,storm [mechs] [frames after firing]

var frames := 0
var game
var gallery: Array = []
var out := ""
var guns: Array = ["blaster", "rocket", "flamethrower", "laser", "railgun", "storm"]
var mechs: Array = ["rustback", "colossus", "sparrow", "leviathan", "ironclad", "grunt"]
var after := 3
const ANGLES := [0.0, 20.0, 45.0, -15.0, 70.0, 0.0]


func _process(delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		var args := OS.get_cmdline_user_args()
		out = args[0] if args.size() > 0 else "user://muzzle.png"
		if args.size() > 1 and args[1] != "":
			guns = Array(args[1].split(","))
		if args.size() > 2 and args[2] != "":
			mechs = Array(args[2].split(","))
		if args.size() > 3:
			after = int(args[3])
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
		var Player = load("res://scripts/player.gd")
		game.ui_layer.visible = false
		var mid: float = game.camera.get_screen_center_position().x
		for i in guns.size():
			var p = Player.new()
			p.setup(mechs[i % mechs.size()], guns[i], "")
			p.position = Vector2(mid - 520.0 + (i % 3) * 330.0, 520.0 + (i / 3) * 150.0)
			game.world.add_child(p)
			p.set_physics_process(false)
			gallery.append(p)
	for i in gallery.size():
		var p = gallery[i]
		var a := deg_to_rad(ANGLES[i % ANGLES.size()])
		p.facing = 1.0
		p.aim_dir = Vector2(cos(a), sin(a))
		p.stance = "gun"
		p.heat.clear()
		p._update_gun(delta)
		if frames >= 90 and frames <= 150 - after:
			p.try_fire()
		p.queue_redraw()
	if frames == 150:
		root.get_texture().get_image().save_png(out)
		print("saved ", out)
		quit()
	return false
