extends SceneTree
## Saves a picture of every prop that is still DRAWN IN CODE (no "pic", no PvP cover), one PNG each on a clear
## background, in game units (1 px = 1 game unit). They are the references for the PixelLab redraws: flat, side-on.
##   godot --path . --rendering-driver opengl3 --quit-after 200 -s tools/shot_code_props.gd -- <out folder> [kinds]
## With a comma list of kinds it saves those instead, picture or not (to compare a redraw with the old drawing).
var frames := 0
var views := {}
var out := "docs/concepts/props_flat/ref"
var only := PackedStringArray()


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 3:
		var args := OS.get_cmdline_user_args()
		if args.size() > 0:
			out = args[0]
		if args.size() > 1:
			only = args[1].split(",")
		DirAccess.make_dir_recursive_absolute(out)
		var Prop = load("res://scripts/prop.gd")
		for k in Prop.KINDS:
			var st: Dictionary = Prop.KINDS[k]
			if (only.is_empty() and (st.has("pic") or st.has("cover"))) or (not only.is_empty() and k not in only):
				continue
			var size := Vector2i(int(st.half_w * 2.0) + 160, int(st.height) + 200)
			var vp := SubViewport.new()
			vp.size = size
			vp.transparent_bg = true
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			root.add_child(vp)
			var p = Prop.new()
			p.kind = k
			p.position = Vector2(size.x * 0.5, size.y - 30.0)
			p.process_mode = Node.PROCESS_MODE_DISABLED
			if not only.is_empty() and st.get("alarm", false):
				p.alarm = 4.0   # show the alarm lights
			vp.add_child(p)
			views[k] = vp
	elif frames == 12:
		for k in views:
			var img: Image = views[k].get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			# drop the ground shadow (see-through black) and trim
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if c.a < 0.6 and c.r + c.g + c.b < 0.2:
						img.set_pixel(x, y, Color(0, 0, 0, 0))
			var used := img.get_used_rect()
			if used.size.x > 0:
				img = img.get_region(used)
			img.save_png("%s/%s.png" % [out, k])
			print(k, " ", img.get_size())
		quit()
		return true
	return false
