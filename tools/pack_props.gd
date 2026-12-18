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
	"urn1": 64.0, "urn2": 64.0, "urn3": 64.0, "lantern1": 110.0, "lantern2": 110.0, "lantern3": 110.0,
	"frostfish1": 70.0, "frostfish2": 70.0, "frostfish3": 70.0, "icedrum": 70.0, "buoy1": 130.0, "buoy2": 70.0,
	"obsidian1": 130.0, "obsidian2": 130.0, "obsidian3": 70.0, "brazier1": 64.0, "brazier2": 110.0, "brazier3": 64.0,
	"sporepod1": 130.0, "sporepod2": 64.0, "sporepod3": 130.0, "bonepile1": 70.0, "bonepile2": 70.0, "bonepile3": 70.0,
	"propane1": 70.0, "propane2": 70.0, "propane3": 70.0, "trolley1": 70.0, "trolley2": 70.0, "trolley3": 70.0,
	"o2rack1": 70.0, "o2rack2": 70.0, "o2rack3": 70.0, "pipes1": 70.0, "pipes2": 70.0, "pipes3": 120.0,
	# flat redraws of the props that were drawn in code (2026-12-18): the height of the code drawing, so nothing changes size
	"sign": 86.0, "bin": 71.0, "mailbox": 79.0, "bbq": 66.0, "gnome": 46.0, "shed": 147.0, "haybale": 69.0, "woodfence": 50.0,
	"scarecrow": 113.0, "barn": 153.0, "oildrum": 78.0, "geyser": 20.0, "shrine": 152.0, "log": 47.0, "palm": 249.0, "mushroom": 63.0,
	"statue": 122.0, "totem": 161.0, "iceblock": 66.0, "snowman": 84.0, "container": 139.0, "basalt": 82.0, "tiki": 85.0, "hut": 140.0,
	"tesla": 131.0, "cargo": 64.0, "windsock": 100.0, "seavent": 25.0, "coral": 92.0, "clam": 44.0, "minisub": 105.0, "glowcap": 54.0,
	"crystal": 90.0, "pod": 50.0, "cocoon": 138.0, "wall": 152.0, "sprinkler": 24.0, "trough": 42.0, "beehive": 80.0, "cactus": 100.0,
	"lifeboat": 111.0, "car": 87.0, "minivan": 95.0, "tractor": 121.0, "rock": 106.0, "vending": 110.0}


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
