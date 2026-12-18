extends SceneTree
func _init():
	var D = load("res://scripts/sprite_defs.gd")
	var sh: String = OS.get_cmdline_user_args()[0]
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://art/%s.png" % sh))
	var arm := Image.load_from_file(ProjectSettings.globalize_path("res://art/%s_arms.png" % sh))
	var d: Dictionary = D.SHEETS[sh]
	var picks := []
	for a in ["jab","jab2","upper","wthrust","wswing","wsmash","wthrust_l","wswing_l","wsmash_l"]:
		for f in 3: picks.append([a, f])
	var s := 2
	var cols := 9
	var big := Image.create(d.w * s * cols, d.h * s * ceili(picks.size() / float(cols)), false, Image.FORMAT_RGBA8)
	big.fill(Color(0.35, 0.4, 0.45))
	for i in picks.size():
		var ox: int = (i % cols) * d.w * s
		var oy: int = (i / cols) * d.h * s
		var at: Vector2i = D.frame_pos(sh, D.frame_index(sh, picks[i][0], picks[i][1]))
		for y in d.h:
			for x in d.w:
				var c := img.get_pixel(at.x + x, at.y + y)
				var a := arm.get_pixel(at.x + x, at.y + y)
				if a.a > 0.5: c = Color(1, 0, 1)
				if c.a > 0.5: big.fill_rect(Rect2i(ox + x * s, oy + y * s, s, s), c)
		big.fill_rect(Rect2i(ox, oy + int(d.waist) * s, d.w * s, 1), Color(1, 1, 0))
	big.save_png("C:/temp/levA/arms_%s.png" % sh)
	quit()
