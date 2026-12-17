extends SceneTree
## Screenshot of the hangar with a given mech picked: godot --path . --rendering-driver opengl3 -s tools/shot_hangar.gd -- <out.png> <mech id>
func _init() -> void:
	call_deferred("_go")


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "hangar.png"
	var pick: String = args[1] if args.size() > 1 else "voltwing"
	root.get_node("Profile").testing = true
	var m = load("res://menu.tscn").instantiate()
	root.add_child(m)
	await create_timer(0.5).timeout
	m.hangar_pick = pick
	m.show_hangar()
	await create_timer(0.8).timeout
	root.get_texture().get_image().save_png(out)
	quit()
