extends SceneTree
## Screenshot of the Armoury (to check gun pictures), on a throwaway profile (never the real saves).
## Needs a display: godot --path . --rendering-driver opengl3 --quit-after 300 -s tools/shot_armoury.gd -- C:/temp/arm.png

var frames := 0
var menu


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		var profile = root.get_node("Profile")
		profile.testing = true
		profile.data = profile.defaults()
		profile.in_session = true
		menu = load("res://menu.tscn").instantiate()
		root.add_child(menu)
	if frames == 20:
		if OS.get_cmdline_user_args().size() > 1:
			menu.armoury_tab = OS.get_cmdline_user_args()[1]     # optional: "melee"
		menu.show_armoury()
	if frames == 40:
		for p in get_nodes_in_group("pad_scope"):     # close pop-ups (the daily reward)
			p.queue_free()
	if frames == 50:
		_save()
	return false


func _save() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://armoury.png"
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
