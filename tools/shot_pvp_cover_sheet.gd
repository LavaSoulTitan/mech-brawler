extends SceneTree
## One strip for the TALL COVER review sheet (docs/architecture.md "TALL COVER"): one kind of PvP cover in its own
## arena, drawn by the game itself, once for each damage picture (A = new ... D = nearly gone; crystal has only A),
## with a Rustback beside it for scale. tools/make_pvp_cover_sheet.py runs this for every tall kind and puts the
## strips on one numbered sheet.
##   xvfb-run -a -s "-screen 0 3840x2160x24" godot --path . --rendering-driver opengl3 --resolution 3840x2160 \
##     --quit-after 400 -s tools/shot_pvp_cover_sheet.gd -- <out folder> <kind> <number>
## Prints "CROP x0 y0 x1 y1" in arena units (the part of the picture the strip is on).

const ARENA := {"pvp_container": "steel", "pvp_container_v": "steel", "pvp_barrier": "steel", "pvp_barrier_v": "steel",
	"pvp_crates": "steel", "pvp_container_low": "steel", "pvp_slab": "volcanic", "pvp_cr_wall": "crystal",
	"pvp_cr_spire": "crystal", "pvp_fr_pillar": "frost"}
var row_y := 1150.0    # the lane the strip stands in (volcanic: the one found by _rock_row)
const GAP := 150.0        # clear floor between two pieces
const MECH_ROOM := 230.0  # the Rustback's share of the strip

var frames := 0
var game
var out := "/tmp/out"
var kind := "pvp_container"
var number := "1"
var spots: Array = []
var mech_x := 255.0
var front := 0.0     # how far the piece comes towards the camera from its middle (its half depth)


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		var args := OS.get_cmdline_user_args()
		if args.size() > 0:
			out = args[0]
		if args.size() > 1 and ARENA.has(args[1]):
			kind = args[1]
		if args.size() > 2:
			number = args[2]
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.owned = ["rustback"]
		profile.data.p2_selected = "rustback"
		profile.current_stage = 0
		profile.pvp = true
		var Main = load("res://scripts/main.gd")
		var Prop = load("res://scripts/prop.gd")
		var st: Dictionary = Prop.KINDS[kind]
		var copies := 1 if st.get("indestructible", false) else 4
		front = st.half_d
		var cover: Array = []
		var x: float = 140.0 + MECH_ROOM + st.half_w
		for i in copies:
			spots.append(x)
			x += st.half_w * 2.0 + GAP
		if ARENA[kind] == "volcanic":
			_rock_row(Main, st.half_w * 2.0 + GAP, copies)     # (cover never stands on the lava cracks: the game's own rule)
		for sx in spots:
			cover.append([kind, sx, row_y])
		mech_x = spots[0] - st.half_w - MECH_ROOM * 0.5
		Main.pvp_cover_fixed = cover
		Main.pvp_arena_fixed = ARENA[kind]
		Main.pvp_storm_off = true
		Main.pvp_geysers_fixed = [Vector2(1280.0, 560.0), Vector2(2300.0, 560.0), Vector2(2300.0, 1300.0)]
		print("CROP %d %d %d %d" % [int(mech_x - MECH_ROOM * 0.5 - 40.0), int(row_y - st.height - 150.0), int(spots[-1] + st.half_w + 60.0), int(row_y + front + 96.0)])
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
	elif frames == 170:
		_stage()
	elif frames == 176:
		await process_frame
		root.get_texture().get_image().save_png("%s/cover_strip_%s.png" % [out, kind])
		print("saved %s/cover_strip_%s.png" % [out, kind])
		quit()
	return false


## VOLCANIC: the lane and the spots where every piece of the strip (and the Rustback) stands wholly on grey rock,
## by the rule the game's own layouts keep (main._cover_on_rock). The tightest strip found is used.
func _rock_row(Main, step: float, copies: int) -> void:
	var best_span := 99999.0
	var y := 760.0
	while y <= 1240.0:
		var x0 := 420.0
		while x0 <= 1400.0:
			if Main._cover_on_rock("volcanic", "pvp_basalt", Vector2(x0 - step * 0.5 - 60.0, y)):     # (room for the Rustback)
				var found: Array = []
				var x := x0
				while x <= 2400.0 and found.size() < copies:
					if Main._cover_on_rock("volcanic", kind, Vector2(x, y)):
						found.append(x)
						x += step
					else:
						x += 10.0
				if found.size() == copies and found[-1] - found[0] < best_span and found[0] == x0:
					best_span = found[-1] - found[0]
					spots = found
					row_y = y
			x0 += 20.0
		y += 20.0


func _stage() -> void:
	game.ui_layer.visible = false
	for p in game.players:
		p.set_physics_process(false)
		p.visible = false
	var pieces: Array = []
	for c in get_nodes_in_group("props"):
		if c.kind == kind:
			pieces.append(c)
	pieces.sort_custom(func(a, b): return a.position.x < b.position.x)
	for i in pieces.size():
		var c = pieces[i]
		c.hp = int(floor(c.max_hp * (1.0 - i / 4.0)))
		c.cover_stage = i
		c.set_process(false)     # (no smoke over the last picture, no see-through)
		c.modulate.a = 1.0
		c.queue_redraw()
	# a Rustback for scale, standing level with the pieces
	var m = load("res://scripts/player.gd").new()
	m.setup("rustback", "blaster", "")
	m.position = Vector2(mech_x, row_y)
	m.facing = 1.0
	game.world.add_child(m)
	m.set_physics_process(false)
	m.stance = "gun"
	m.queue_redraw()
	var over := Node2D.new()
	over.z_index = 200
	game.world.add_child(over)
	var font: Font = ThemeDB.fallback_font
	over.draw.connect(func():
		for i in spots.size():
			var tag := "%s%s" % [number, "ABCD"[i]]
			var at := Vector2(spots[i] - 28.0, row_y + front + 74.0)     # (under the piece's front edge)
			over.draw_rect(Rect2(at + Vector2(-10.0, -44.0), Vector2(84.0, 56.0)), Color(0, 0, 0, 0.75))
			over.draw_string(font, at, tag, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 44, Color(1.0, 0.9, 0.2)))
	over.queue_redraw()
