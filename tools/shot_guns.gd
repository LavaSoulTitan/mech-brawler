extends SceneTree
## Gun gallery screenshot: two rows of three mechs on stage 1, each holding a different gun and
## aiming a different way, saved as one PNG (to look at gun sizes and where they sit).
## Needs a display (not --headless), on a throwaway profile (never the real saves):
##   godot --path . --rendering-driver opengl3 --quit-after 400 -s tools/shot_guns.gd -- C:/temp/guns.png
## Optional second argument: a list of guns, comma separated, e.g. -- C:/temp/g.png rapid,railgun
## Optional third argument: the mechs, comma separated (they take turns).

var frames := 0
var game
var gallery: Array = []
var out := ""
var guns: Array = ["blaster", "scatter", "rocket", "railgun", "inferno_beam", "inferno_rack"]
var mechs: Array = ["rustback", "colossus", "sparrow", "inferno", "ironclad"]
const ANGLES := [0.0, 20.0, 45.0, -15.0, 70.0, 0.0, 30.0, 90.0, 10.0, -35.0]


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		var args := OS.get_cmdline_user_args()
		out = args[0] if args.size() > 0 else "user://guns.png"
		if args.size() > 1 and args[1] != "":
			guns = Array(args[1].split(","))
		if args.size() > 2 and args[2] != "":
			mechs = Array(args[2].split(","))
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames < 60:
		return false
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	for b in get_nodes_in_group("pickups"):
		b.queue_free()
	if frames == 60:
		game.player.visible = false
		game.player.set_physics_process(false)
		var Player = load("res://scripts/player.gd")
		game.ui_layer.visible = false
		var mid: float = game.camera.get_screen_center_position().x
		for i in guns.size():
			var p = Player.new()
			p.setup(mechs[i % mechs.size()], guns[i], "")
			var row := i / 3
			p.position = Vector2(mid - 210.0 + (i % 3) * 210.0, 520.0 + row * 150.0)
			game.world.add_child(p)
			p.set_physics_process(false)
			gallery.append(p)
	for i in gallery.size():
		var p = gallery[i]
		var a := deg_to_rad(ANGLES[i % ANGLES.size()])
		p.facing = 1.0
		p.aim_dir = Vector2(cos(a), sin(a))
		p.stance = "gun"
		p.queue_redraw()
	if frames == 90:
		_save()
	return false


func _save() -> void:
	await process_frame
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
