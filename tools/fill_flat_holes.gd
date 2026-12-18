extends SceneTree
## PixelLab's background remover sometimes empties the inside of a flat prop (the shed's walls). This reports the
## see-through pixels that are closed in by the drawing, and with "fill" paints them from the code-drawn start
## picture (docs/concepts/props_flat/init/<kind>.png, the same canvas).
##   godot --headless --path . --quit-after 60 -s tools/fill_flat_holes.gd -- [fill] <kind>=<picture.png> ...
func _process(_delta: float) -> bool:
	var fill := false
	for a in OS.get_cmdline_user_args():
		if a == "fill":
			fill = true
			continue
		var kind: String = a.get_slice("=", 0)
		var path: String = a.get_slice("=", 1)
		var im := Image.load_from_file(path)
		im.convert(Image.FORMAT_RGBA8)
		var w := im.get_width()
		var h := im.get_height()
		var outside := {}
		var todo: Array[Vector2i] = []
		for x in w:
			todo.append(Vector2i(x, 0))
			todo.append(Vector2i(x, h - 1))
		for y in h:
			todo.append(Vector2i(0, y))
			todo.append(Vector2i(w - 1, y))
		while not todo.is_empty():
			var p: Vector2i = todo.pop_back()
			if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h or outside.has(p) or im.get_pixelv(p).a >= 0.5:
				continue
			outside[p] = true
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				todo.append(p + d)
		var init := Image.load_from_file("docs/concepts/props_flat/init/%s.png" % kind)
		init.convert(Image.FORMAT_RGBA8)
		var holes := 0
		for y in h:
			for x in w:
				if im.get_pixel(x, y).a < 0.5 and not outside.has(Vector2i(x, y)):
					holes += 1
					if fill and x < init.get_width() and y < init.get_height() and init.get_pixel(x, y).a > 0.5:
						im.set_pixel(x, y, init.get_pixel(x, y))
		if holes > 0:
			print(kind, " holes ", holes, " of ", w * h, " filled" if fill else "")
		if fill:
			im.save_png(path)
	quit()
	return true
