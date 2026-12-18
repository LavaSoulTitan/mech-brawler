extends SceneTree
func _init():
	var D = load("res://scripts/sprite_defs.gd")
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var sh := a[0]
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://art/%s.png" % sh))
	var d: Dictionary = D.SHEETS[sh]
	var picks := []
	for i in range(1, a.size(), 2): picks.append([a[i], int(a[i + 1])])
	var s := 6
	var y0 := 40
	var hh := 60
	var big := Image.create(d.w * s * picks.size(), hh * s, false, Image.FORMAT_RGBA8)
	big.fill(Color(0.35, 0.4, 0.45))
	for i in picks.size():
		var at: Vector2i = D.frame_pos(sh, D.frame_index(sh, picks[i][0], picks[i][1]))
		for y in hh:
			for x in d.w:
				var c := img.get_pixel(at.x + x, at.y + y0 + y)
				if c.a > 0.5: big.fill_rect(Rect2i(i * d.w * s + x * s, y * s, s, s), c)
			if (y0 + y) % 10 == 0: big.fill_rect(Rect2i(i * d.w * s, y * s, 12, 1), Color(1, 1, 0))
		for x in range(0, d.w, 10): big.fill_rect(Rect2i(i * d.w * s + x * s, 0, 1, 12), Color(1, 1, 0))
		big.fill_rect(Rect2i(i * d.w * s, (int(d.waist) - y0) * s, d.w * s, 1), Color(0, 1, 1))
	big.save_png("C:/temp/levA/one.png")
	quit()
