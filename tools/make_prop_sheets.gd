extends SceneTree
## Concept helper: builds a contact sheet of prop concepts, each drawn at its true game size next to a
## Rustback silhouette (1 sprite px = 2 game units). Needs a display (no --headless).
## godot --path . --rendering-driver opengl3 -s tools/make_prop_sheets.gd -- manifest.txt out.png
## Manifest: first line = title; then one line per option: file.png|label|game_height_units
const Z := 3.0  # screen pixels per sprite pixel
const GROUND := 60

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var lines := FileAccess.get_file_as_string(args[0]).strip_edges().split("\n")
	var dir := args[0].get_base_dir()
	var title: String = lines[0]
	# Rustback silhouette
	var sheet := Image.load_from_file(ProjectSettings.globalize_path("res://art/rustback.png"))
	var mech := Image.create(144, 128, false, Image.FORMAT_RGBA8)
	mech.blit_rect(sheet, Rect2i(0, 0, 144, 128), Vector2i.ZERO)
	var mrect := mech.get_used_rect()
	mech = mech.get_region(mrect)
	var mh := int(mrect.size.y * Z)
	mech.resize(int(mrect.size.x * Z), mh, Image.INTERPOLATE_NEAREST)
	for y in mech.get_height():
		for x in mech.get_width():
			var c := mech.get_pixel(x, y)
			if c.a > 0.1:
				mech.set_pixel(x, y, Color(0.55, 0.62, 0.8, 0.85))
	var items := []
	var total_w: int = mech.get_width() + 70
	var max_h: int = mech.get_height()
	for i in range(1, lines.size()):
		var p: PackedStringArray = lines[i].split("|")
		var img := Image.load_from_file(dir + "/" + p[0])
		var r := img.get_used_rect()
		img = img.get_region(r)
		var th := float(p[2]) / 2.0 * Z
		var s := th / float(r.size.y)
		img.resize(maxi(1, int(r.size.x * s)), maxi(1, int(th)), Image.INTERPOLATE_NEAREST)
		items.append([img, p[1]])
		total_w += maxi(img.get_width(), 190) + 40
		max_h = maxi(max_h, img.get_height())
	var W := total_w + 20
	var H := max_h + GROUND + 80
	var out := Image.create(W, H, false, Image.FORMAT_RGBA8)
	out.fill(Color("2a253a"))
	var base := H - GROUND
	for x in W:
		out.set_pixel(x, base, Color("4a4560"))
	var x := 20
	out.blend_rect(mech, Rect2i(0, 0, mech.get_width(), mech.get_height()), Vector2i(x, base - mech.get_height()))
	var labels := [[x, "RUSTBACK", mech.get_width()]]
	x += mech.get_width() + 70
	var n := 1
	for it in items:
		var im: Image = it[0]
		var cw := maxi(im.get_width(), 190)
		out.blend_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(x + (cw - im.get_width()) / 2, base - im.get_height()))
		labels.append([x, it[1], cw])
		n += 1
		x += cw + 40
	var root_ctl := Control.new()
	root_ctl.size = Vector2(W, H)
	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(out)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root_ctl.add_child(tr)
	var tl := Label.new()
	tl.text = title
	tl.position = Vector2(20, 10)
	tl.add_theme_font_size_override("font_size", 22)
	root_ctl.add_child(tl)
	for l in labels:
		var lb := Label.new()
		lb.text = l[1]
		lb.position = Vector2(l[0], base + 12)
		lb.size = Vector2(l[2], 40)
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.add_theme_font_size_override("font_size", 16)
		lb.add_theme_color_override("font_color", Color("ffd23a") if l[1] != "RUSTBACK" else Color("9aa6cc"))
		root_ctl.add_child(lb)
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.add_child(root_ctl)
	root.add_child(vp)
	await process_frame
	await process_frame
	await process_frame
	vp.get_texture().get_image().save_png(args[1])
	quit()
