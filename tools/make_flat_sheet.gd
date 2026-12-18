extends SceneTree
## Concept sheet for the flat prop redraws: each group shows the code-drawn prop ("NOW") and its PixelLab options
## (A, B, C...) scaled to the same height, so they can be compared like for like. Needs a display (no --headless).
##   godot --path . --rendering-driver opengl3 -s tools/make_flat_sheet.gd -- manifest.txt out.png [groups per row] [zoom]
## Manifest: first line = title; then one line per prop: label|now.png|optionA.png|optionB.png...
## (paths relative to the manifest; a missing file is skipped). Option numbers run through the whole sheet.
const PAD := 26
const TOP := 34


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var lines := FileAccess.get_file_as_string(args[0]).strip_edges().split("\n")
	var dir := args[0].get_base_dir()
	var per_row := int(args[2]) if args.size() > 2 else 3
	var zoom := float(args[3]) if args.size() > 3 else 2.0
	var groups := []
	for i in range(1, lines.size()):
		var p: PackedStringArray = lines[i].strip_edges().split("|")
		if p.size() < 2:
			continue
		var ref := Image.load_from_file(dir + "/" + p[1])
		if ref == null:
			continue
		ref.convert(Image.FORMAT_RGBA8)
		var th := int(ref.get_height() * zoom)
		ref.resize(int(ref.get_width() * zoom), th, Image.INTERPOLATE_NEAREST)
		var cells := [[ref, "NOW"]]
		for j in range(2, p.size()):
			var im := Image.load_from_file(dir + "/" + p[j])
			if im == null:
				continue
			im.convert(Image.FORMAT_RGBA8)
			im = im.get_region(im.get_used_rect())
			var w := maxi(1, int(round(im.get_width() * float(th) / im.get_height())))
			im.resize(w, th, Image.INTERPOLATE_NEAREST)
			cells.append([im, char(63 + j)])   # A, B, C...
		var gw := PAD
		for c in cells:
			gw += maxi(c[0].get_width(), 40) + PAD
		groups.append({"label": p[0], "cells": cells, "w": gw, "h": th})
	# lay the groups out in rows
	var rows := []
	for i in groups.size():
		if i % per_row == 0:
			rows.append([])
		rows[-1].append(groups[i])
	var W := 0
	var H := 50
	for r in rows:
		var rw := PAD
		var rh := 0
		for g in r:
			rw += g.w + PAD
			rh = maxi(rh, g.h)
		W = maxi(W, rw)
		H += rh + TOP + 40 + PAD
	var out := Image.create(W, H, false, Image.FORMAT_RGBA8)
	out.fill(Color("3a4050"))
	var labels := [[20, 10, lines[0], 22, Color.WHITE]]
	var y := 50
	for r in rows:
		var rh := 0
		for g in r:
			rh = maxi(rh, g.h)
		var x := PAD
		for g in r:
			out.fill_rect(Rect2i(x, y, g.w, rh + TOP + 40), Color("4a5164"))
			labels.append([x + 8, y + 4, g.label, 18, Color("ffd23a")])
			var cx: int = x + PAD
			for c in g.cells:
				var im: Image = c[0]
				var cw := maxi(im.get_width(), 40)
				out.blend_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(cx + (cw - im.get_width()) / 2, y + TOP + rh - im.get_height()))
				labels.append([cx, y + TOP + rh + 6, c[1], 18, Color("9fe0ff") if c[1] != "NOW" else Color("c8ccd8")])
				cx += cw + PAD
			x += g.w + PAD
		y += rh + TOP + 40 + PAD
	var root_ctl := Control.new()
	root_ctl.size = Vector2(W, H)
	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(out)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root_ctl.add_child(tr)
	for l in labels:
		var lb := Label.new()
		lb.text = l[2]
		lb.position = Vector2(l[0], l[1])
		lb.add_theme_font_size_override("font_size", l[3])
		lb.add_theme_color_override("font_color", l[4])
		root_ctl.add_child(lb)
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.add_child(root_ctl)
	root.add_child(vp)
	await process_frame
	await process_frame
	await process_frame
	vp.get_texture().get_image().save_png(args[1])
	quit()
