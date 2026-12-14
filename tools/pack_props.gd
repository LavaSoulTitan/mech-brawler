extends SceneTree
## Packs the raw PixelLab prop pictures in tools/pixellab/props/ into art/props/ for prop.gd ("pic").
## Each picture is trimmed to its drawn pixels and scaled so one art pixel = 2 game units (the world is drawn
## at half resolution), to the height listed in HEIGHTS (game units). The prop's feet are the bottom of the picture.
## Run: godot --headless --path . --quit-after 120 -s tools/pack_props.gd
const RAW := "res://tools/pixellab/props/"
const OUT := "res://art/props/"
## picture name -> height in game units
const HEIGHTS := {"barrel_steel": 70.0, "barrel_chem": 70.0, "barrel_explosive": 70.0, "crate_steel": 62.0,
	"pallet": 100.0, "tyres": 80.0, "generator": 90.0, "transformer": 140.0,
	"dumpster": 84.0, "dumpster_neon": 84.0, "phonebooth": 150.0, "newsbox": 90.0, "wheeliebins": 76.0, "picnic": 120.0,
	"churns": 70.0, "haywagon": 130.0, "fuelpump": 130.0, "wreck1": 78.0, "wreck2": 78.0, "wreck3": 78.0,
	"urn1": 64.0, "urn2": 64.0, "urn3": 64.0, "lantern1": 110.0, "lantern2": 110.0, "lantern3": 110.0}


func _process(_delta: float) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for name in HEIGHTS:
		var im := Image.load_from_file(ProjectSettings.globalize_path(RAW + name + ".png"))
		im.convert(Image.FORMAT_RGBA8)
		im = im.get_region(im.get_used_rect())
		var h := int(HEIGHTS[name] / 2.0)
		var w := maxi(1, int(round(im.get_width() * float(h) / im.get_height())))
		im.resize(w, h, Image.INTERPOLATE_LANCZOS)
		for y in h:
			for x in w:
				var c := im.get_pixel(x, y)
				if c.a < 0.5:
					im.set_pixel(x, y, Color(0, 0, 0, 0))
				else:
					c.a = 1.0
					im.set_pixel(x, y, c)
		im.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
		print("packed ", name, " ", w, "x", h, " = ", w * 2, "x", h * 2, " game units")
	quit()
	return true
