extends SceneTree
## A picture of REAL HEIGHTS in a PvP arena (docs/architecture.md "REAL HEIGHTS"): the taller cover, and real shots
## fired with the game's own try_fire, frozen where they are or marked where they stopped. Yellow = the bolt's line
## from the muzzle, white dashes = the same line on the floor (where its shadow runs), red cross = stopped by cover,
## green ring = hit the mech.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1920x1080 --quit-after 400 -s tools/shot_pvp_heights.gd -- <out folder> [steel|volcanic|crystal|frost] [plain]
## ("plain" leaves the lines and words off.)

const DT := 1.0 / 60.0
## Each arena: its cover [[kind, x, y], ...] and its shots [shooter mech, shooter spot, target mech, target spot, words].
const SCENES := {
	"steel": {
		"cover": [["pvp_barrels", 540.0, 1180.0], ["pvp_container", 1330.0, 800.0], ["pvp_crates", 1820.0, 1180.0],
			["pvp_barrier", 420.0, 700.0], ["pvp_barrier_v", 2080.0, 740.0], ["pvp_container_v", 2380.0, 780.0],
			["pvp_container_low", 1170.0, 1250.0], ["pvp_drums", 760.0, 800.0]],
		"shots": [["rustback", Vector2(200.0, 1180.0), "rustback", Vector2(880.0, 1180.0), "over low cover"],
			["rustback", Vector2(960.0, 800.0), "rustback", Vector2(1760.0, 800.0), "tall cover stops it"],
			["colossus", Vector2(1500.0, 1180.0), "rustback", Vector2(2180.0, 1180.0), "a Titan's gun is higher"]]},
	"volcanic": {
		"cover": [["pvp_basalt", 700.0, 1000.0], ["pvp_slab", 1750.0, 1000.0], ["pvp_slab", 1280.0, 700.0], ["pvp_basalt", 2250.0, 720.0]],
		"shots": [["rustback", Vector2(340.0, 1000.0), "rustback", Vector2(1060.0, 1000.0), "over low cover"],
			["rustback", Vector2(1400.0, 1000.0), "rustback", Vector2(2120.0, 1000.0), "tall cover stops it"]]},
	"crystal": {
		"cover": [["pvp_cr_small", 700.0, 1000.0], ["pvp_cr_wall", 1750.0, 1000.0], ["pvp_cr_spire", 1280.0, 700.0],
			["pvp_cr_cluster", 2250.0, 720.0]],
		"shots": [["rustback", Vector2(340.0, 1000.0), "rustback", Vector2(1060.0, 1000.0), "over low cover"],
			["rustback", Vector2(1400.0, 1000.0), "rustback", Vector2(2120.0, 1000.0), "tall cover stops it"]]},
	"frost": {
		"cover": [["pvp_fr_rocks", 700.0, 1000.0], ["pvp_fr_pillar", 1750.0, 1000.0], ["pvp_fr_pillar", 1280.0, 700.0],
			["pvp_fr_rocks", 2250.0, 720.0]],
		"shots": [["rustback", Vector2(340.0, 1000.0), "rustback", Vector2(1060.0, 1000.0), "over low cover"],
			["rustback", Vector2(1400.0, 1000.0), "rustback", Vector2(2120.0, 1000.0), "tall cover stops it"]]},
}

var frames := 0
var game
var out := "/tmp/out"
var arena := "steel"
var marks: Array = []


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		var args := OS.get_cmdline_user_args()
		if args.size() > 0:
			out = args[0]
		if args.size() > 1 and SCENES.has(args[1]):
			arena = args[1]
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.owned = ["rustback", "colossus"]
		profile.data.p2_selected = "rustback"
		profile.current_stage = 0
		profile.pvp = true
		var Main = load("res://scripts/main.gd")
		Main.pvp_cover_fixed = SCENES[arena].cover
		Main.pvp_arena_fixed = arena
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
	elif frames == 170:
		_stage()
	elif frames == 176:
		await process_frame
		root.get_texture().get_image().save_png("%s/pvp_heights_%s.png" % [out, arena])
		print("saved %s/pvp_heights_%s.png" % [out, arena])
		quit()
	return false


## A mech that only stands there for the picture.
func _dummy(id: String, pos: Vector2, face: float, aim: Vector2, rise: float) -> void:
	var p = load("res://scripts/player.gd").new()
	p.setup(id, "blaster", "")
	p.position = pos
	p.facing = face
	game.world.add_child(p)
	p.set_physics_process(false)
	p.aim_dir = aim
	p.aim_rise = rise
	p.aiming = true
	p.stance = "gun"
	p.queue_redraw()


func _stage() -> void:
	var p1 = game.players[0]
	var p2 = game.players[1]
	game.ui_layer.visible = false
	p1.set_physics_process(false)
	p2.set_physics_process(false)
	for row in SCENES[arena].shots:
		p1.setup(row[0], "blaster", "")
		p2.setup(row[2], "blaster", "")
		p1.position = row[1]
		p2.position = row[3]
		for p in [p1, p2]:
			p.height = 0.0
			p.floor_h = 0.0
			p.invuln_timer = 0.0
			p.hurt_timer = 0.0
		p1.facing = 1.0
		p2.facing = -1.0
		p1.aim_dir = Vector2(1.0, 0.0)
		p1.fire_cooldown = 0.0
		p1.heat.clear()
		for r in get_nodes_in_group("rivals"):
			r._follow()
		var cover_hp := {}
		for c in get_nodes_in_group("breakable"):
			cover_hp[c] = c.hp
		var hp0: int = p2.hp
		var before: Array = game.shots.filter(func(x): return x.active)
		p1.try_fire()
		var s = null
		for x in game.shots:
			if x.active and not (x in before):
				s = x
		if s == null:
			print("no shot fired by ", row[0])
			continue
		var tip: Vector2 = s.origin
		var tip_lift: float = s.origin_lift
		var half: float = row[1].distance_to(row[3]) * 0.5
		var n := 0
		while s.active and n < 400:
			s._physics_process(DT)
			n += 1
			if s.travelled > half and p2.hp == hp0 and row[4].begins_with("over"):
				break     # (a shot that clears the cover is left in the air over it)
		var flying: bool = s.active
		if flying:
			s.set_physics_process(false)
			s.queue_redraw()
		var struck := ""
		for c in cover_hp:
			if c.hp < cover_hp[c]:
				struck = c.kind
				c.hp = cover_hp[c]
		marks.append({"tip": tip, "tip_lift": tip_lift, "end": s.position, "lift": s.lift, "flying": flying,
			"hit": p2.hp < hp0, "struck": struck, "words": row[4], "rise": s.rise})
		print("%s -> %s: rise %.3f, muzzle %.0f up, ended %.0f up, hit mech %s, struck '%s', flying %s" % [row[0], row[2],
			s.rise, tip_lift, s.lift, p2.hp < hp0, struck, flying])
		_dummy(row[0], row[1], 1.0, p1.aim_dir, p1.aim_rise)
		_dummy(row[2], row[3], -1.0, Vector2(-1.0, 0.0), 0.0)
	p1.visible = false     # (the real mechs fired the shots; the ones in the picture are stand-ins)
	p2.visible = false
	if "plain" in OS.get_cmdline_user_args():
		return
	var over := Node2D.new()
	over.z_index = 200
	game.world.add_child(over)
	var font: Font = ThemeDB.fallback_font
	over.draw.connect(func():
		for m in marks:
			var a: Vector2 = m.tip + Vector2(0.0, -m.tip_lift)
			var e: Vector2 = m.end + Vector2(0.0, -m.lift)
			over.draw_dashed_line(m.tip, m.end, Color(1, 1, 1, 0.9), 4.0, 14.0)
			over.draw_line(a, e, Color(1.0, 0.9, 0.2, 0.95), 5.0)
			over.draw_dashed_line(m.end, e, Color(1, 1, 1, 0.6), 2.0, 8.0)
			if m.hit:
				over.draw_arc(e, 24.0, 0.0, TAU, 24, Color(0.3, 1.0, 0.4), 7.0)
			elif not m.flying:
				over.draw_line(e + Vector2(-16, -16), e + Vector2(16, 16), Color(1, 0.15, 0.15), 7.0)
				over.draw_line(e + Vector2(-16, 16), e + Vector2(16, -16), Color(1, 0.15, 0.15), 7.0)
			over.draw_string(font, m.tip + Vector2(-40.0, 70.0), m.words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 40, Color(1, 1, 1)))
	over.queue_redraw()
