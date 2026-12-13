extends SceneTree
## Debug helper: puts every raw frame of one tools/pixellab/<sheet>/ folder into one picture (one row per animation).
## godot --headless --path . --quit-after 60 -s tools/riftborn_contact.gd -- riftborn_grunt out.png
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := "res://tools/pixellab/" + args[0] + "/"
	var rows := []
	for a in DirAccess.get_directories_at(dir):
		var row := []
		for f in DirAccess.get_files_at(dir + a):
			if f.ends_with(".png"):
				row.append(Image.load_from_file(ProjectSettings.globalize_path(dir + a + "/" + f)))
		rows.append(row)
	var cw: int = rows[0][0].get_width()
	var ch: int = rows[0][0].get_height()
	var n := 0
	for r in rows:
		n = maxi(n, r.size())
	var out := Image.create(cw * n, ch * rows.size(), false, Image.FORMAT_RGBA8)
	out.fill(Color("2a253a"))
	for y in rows.size():
		for x in rows[y].size():
			out.blend_rect(rows[y][x], Rect2i(0, 0, cw, ch), Vector2i(x * cw, y * ch))
	out.save_png(args[1])
	quit()
