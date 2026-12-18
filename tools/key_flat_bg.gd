extends SceneTree
## Clears a plain background (the colour of the top left pixel) from pictures made with no_background off: flood fill from the picture's edges
## through pixels of that colour only, so the same colour inside the object stays.
##   godot --headless --path . --quit-after 60 -s tools/key_flat_bg.gd -- a.png b.png ...
func _process(_delta: float) -> bool:
	for path in OS.get_cmdline_user_args():
		var im := Image.load_from_file(path)
		im.convert(Image.FORMAT_RGBA8)
		var w := im.get_width()
		var h := im.get_height()
		var todo: Array[Vector2i] = []
		for x in w:
			todo.append(Vector2i(x, 0))
			todo.append(Vector2i(x, h - 1))
		for y in h:
			todo.append(Vector2i(0, y))
			todo.append(Vector2i(w - 1, y))
		var bg := im.get_pixel(0, 0)
		var n := 0
		while not todo.is_empty():
			var p: Vector2i = todo.pop_back()
			if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
				continue
			var c := im.get_pixelv(p)
			if c.a < 0.5 or absf(c.r - bg.r) + absf(c.g - bg.g) + absf(c.b - bg.b) > 0.12:
				continue
			im.set_pixelv(p, Color(0, 0, 0, 0))
			n += 1
			todo.append(p + Vector2i(1, 0))
			todo.append(p + Vector2i(-1, 0))
			todo.append(p + Vector2i(0, 1))
			todo.append(p + Vector2i(0, -1))
		im.save_png(path)
		print(path, " cleared ", n, " of ", w * h)
	quit()
	return true
