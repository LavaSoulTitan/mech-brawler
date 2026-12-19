extends SceneTree
## Santa hats check (user, 2026-12-19): every playable mech in a row in a PvP arena with the SANTA HATS option on.
## Saves <out>_a.png (idle) and <out>_b.png (walking) pictures of the row. Needs a display (not --headless):
##   godot --path . --rendering-driver opengl3 --quit-after 400 -s tools/shot_santa_hats.gd -- C:/temp/hats

var frames := 0
var game
var out := ""
var mechs := ["rustback", "sparrow", "grunt", "stormcaller", "viper", "ironclad", "medic", "phoenix", "specter", "colossus",
	"leviathan", "dreadferno", "shivertail", "voltwing", "dreadblaze", "inferno", "rifttitan", "glacior"]
var row: Array = []


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		var args := OS.get_cmdline_user_args()
		out = args[0] if args.size() > 0 else "user://hats"
		profile.testing = true
		profile.data = profile.defaults()
		profile.current_stage = 0
		profile.pvp = true
		profile.set_pvp_opt("hats", true)
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames == 40:
		var Player = load("res://scripts/player.gd")
		var first := 0
		for a in OS.get_cmdline_user_args():
			if a.begins_with("first="):     # show only 5 mechs, from this one on, so each is big enough to judge
				first = int(a.trim_prefix("first="))
		for i in range(first, mini(first + 5, mechs.size())):
			var p = Player.new()
			p.setup(mechs[i], "", "")
			p.position = game.camera.get_screen_center_position() + Vector2(-480.0 + (i - first) * 240.0, 150.0)
			game.world.add_child(p)
			p.set_physics_process(false)
			row.append(p)
	if frames == 60:
		_save("_a")
	if frames == 62:
		for p in row:
			p.stride = 1.0
	if frames == 66:
		_save("_b")
	if frames == 70:
		quit()
	return false


func _save(tag: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png(out + tag + ".png")
	print("saved ", out + tag + ".png")
