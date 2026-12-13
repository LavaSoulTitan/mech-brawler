extends SceneTree
## Packs the raw PixelLab pictures of one backdrop set (tools/pixellab/<set>/) into art/<set>/.
## The set's theme in stages.gd points at it with "art": "<set>". Raw files: skyline_raw.png,
## shops_a_raw.png, shops_b_raw.png (a strip of buildings, or of trees and fences...), road_raw.png,
## cables_fg_raw.png, optional lamp_fg_raw.png, and props/props_a..f.png.
## Run: godot --headless --path . --quit-after 120 -s tools/pack_art_set.gd -- <set> [top_rows_to_cut] [b_start_x] [keyout]
## (the top rows of a building strip are cut because the roof is drawn in code; use 0 for trees and hills)

var set_name := ""


func _load(name: String) -> Image:
	var im := Image.load_from_file(ProjectSettings.globalize_path("res://tools/pixellab/%s/%s" % [set_name, name]))
	im.convert(Image.FORMAT_RGBA8)
	return im


func _save(im: Image, name: String) -> void:
	var dir := ProjectSettings.globalize_path("res://art/%s/" % set_name)
	DirAccess.make_dir_recursive_absolute(dir)
	im.save_png(dir + name)
	print("saved ", name, " ", im.get_size())


## A picture followed by its mirror image, so it can repeat with no visible seam.
func _mirrored(src: Image) -> Image:
	var w := src.get_width()
	var out := Image.create(w * 2, src.get_height(), false, Image.FORMAT_RGBA8)
	out.blit_rect(src, Rect2i(0, 0, w, src.get_height()), Vector2i(0, 0))
	var flip := src.duplicate()
	flip.flip_x()
	out.blit_rect(flip, Rect2i(0, 0, w, src.get_height()), Vector2i(w, 0))
	return out


## Makes the plain background around a picture clear: a flood from the border over colours close to the corner colour.
## A road picture that came with a plain grey backdrop above the ground: make that grey clear (flood from the top edge).
func _clear_top_grey(p: Image) -> Image:
	var bg := p.get_pixel(0, 0)
	if absf(bg.r - bg.g) > 0.05 or absf(bg.g - bg.b) > 0.05 or bg.r < 0.45:
		return p
	var seen := {}
	var todo: Array[Vector2i] = []
	for x in p.get_width():
		todo.append(Vector2i(x, 0))
	while not todo.is_empty():
		var q: Vector2i = todo.pop_back()
		if q.x < 0 or q.y < 0 or q.x >= p.get_width() or q.y >= p.get_height() or seen.has(q):
			continue
		seen[q] = true
		var c := p.get_pixel(q.x, q.y)
		if absf(c.r - bg.r) + absf(c.g - bg.g) + absf(c.b - bg.b) < 0.06:
			p.set_pixel(q.x, q.y, Color(0, 0, 0, 0))
			todo.append(q + Vector2i(1, 0))
			todo.append(q + Vector2i(-1, 0))
			todo.append(q + Vector2i(0, 1))
			todo.append(q + Vector2i(0, -1))
	return p

## Cuts off flat grey padding rows at the top of a picture.
func _trim_flat_top(p: Image) -> Image:
	var y := 0
	while y < p.get_height() - 8:
		var c := p.get_pixel(0, y)
		var flat := true
		for x in p.get_width():
			var d := p.get_pixel(x, y)
			if absf(d.r - c.r) + absf(d.g - c.g) + absf(d.b - c.b) > 0.04:
				flat = false
				break
		if not flat:
			break
		y += 1
	return p.get_region(Rect2i(0, y, p.get_width(), p.get_height() - y))

## Cuts off flat grey padding rows at the bottom of a picture (some generated roads come with them).
func _trim_flat_bottom(p: Image) -> Image:
	var h := p.get_height()
	while h > 8:
		var c := p.get_pixel(0, h - 1)
		var flat := true
		for x in p.get_width():
			var d := p.get_pixel(x, h - 1)
			if absf(d.r - c.r) + absf(d.g - c.g) + absf(d.b - c.b) > 0.04:
				flat = false
				break
		if not flat:
			break
		h -= 1
	return p.get_region(Rect2i(0, 0, p.get_width(), h))

func _clear_background(p: Image) -> void:
	var bg := p.get_pixel(p.get_width() / 2, p.get_height() - 1)   # the bottom middle is background in these pictures
	var seen := {}
	var todo: Array[Vector2i] = []
	for x in p.get_width():
		todo.append(Vector2i(x, 0))
		todo.append(Vector2i(x, p.get_height() - 1))
	for y in p.get_height():
		todo.append(Vector2i(0, y))
		todo.append(Vector2i(p.get_width() - 1, y))
	while not todo.is_empty():
		var q: Vector2i = todo.pop_back()
		if q.x < 0 or q.y < 0 or q.x >= p.get_width() or q.y >= p.get_height() or seen.has(q):
			continue
		seen[q] = true
		var c := p.get_pixel(q.x, q.y)
		if c.a < 0.1 or (absf(c.r - bg.r) + absf(c.g - bg.g) + absf(c.b - bg.b)) < 0.25:
			p.set_pixel(q.x, q.y, Color(0, 0, 0, 0))
			todo.append(q + Vector2i(1, 0))
			todo.append(q + Vector2i(-1, 0))
			todo.append(q + Vector2i(0, 1))
			todo.append(q + Vector2i(0, -1))


func _process(_delta: float) -> bool:
	var args := OS.get_cmdline_user_args()
	set_name = args[0]
	var top := int(args[1]) if args.size() > 1 else 40
	var bx := int(args[2]) if args.size() > 2 else 0
	var keyout := args.size() > 3 and args[3] == "keyout"   # the foreground picture came with a white background: make it clear
	_save(_mirrored(_load("skyline_raw.png")), "skyline.png")
	_save(_mirrored(_clear_top_grey(_trim_flat_bottom(_trim_flat_top(_load("road_raw.png"))))), "road.png")
	var a := _load("shops_a_raw.png")
	var b := _load("shops_b_raw.png")
	var h := a.get_height() - top
	var out := Image.create(a.get_width() + b.get_width() - bx, h, false, Image.FORMAT_RGBA8)
	out.blit_rect(a, Rect2i(0, top, a.get_width(), h), Vector2i(0, 0))
	out.blit_rect(b, Rect2i(bx, top, b.get_width() - bx, h), Vector2i(a.get_width(), 0))
	_save(out, "shops.png")
	for f in ["a", "b", "c", "d", "e", "f"]:
		var p := _load("props/props_" + f + ".png")
		_save(p.get_region(p.get_used_rect()), "props_" + f + ".png")
	for f in ["lamp_fg", "cables_fg"]:
		if FileAccess.file_exists(ProjectSettings.globalize_path("res://tools/pixellab/%s/%s_raw.png" % [set_name, f])):
			var p := _load(f + "_raw.png")
			if keyout:
				_clear_background(p)
				for y in p.get_height():
					for x in p.get_width():
						var c := p.get_pixel(x, y)
						if c.r > 0.95 and c.g > 0.95 and c.b > 0.95:   # leftover white patches
							p.set_pixel(x, y, Color(0, 0, 0, 0))
			_save(p.get_region(p.get_used_rect()), f + ".png")
	quit()
	return false
