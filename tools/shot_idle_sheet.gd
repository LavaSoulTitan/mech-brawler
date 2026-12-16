extends SceneTree
## Contact sheet of every playable mech on its idle frame 0, at in-game size, with the gun pivot (yellow cross)
## and the melee socket (cyan cross) marked, so the placement can be reviewed and pinned.
## Needs a display (xvfb-run is fine). Never touches the real saves.
##   godot --path . --rendering-driver opengl3 --quit-after 900 -s tools/shot_idle_sheet.gd -- out.png
## Prints a report line per mech (sheet, art type, whether placement data exists).

const ORDER := ["rustback", "sparrow", "grunt", "stormcaller", "viper", "ironclad", "medic", "phoenix", "specter",
	"colossus", "leviathan", "rifttitan", "inferno", "glacior", "dreadferno", "shivertail", "voltwing", "dreadblaze"]
const COLS := 5
const CELL := Vector2(440.0, 560.0)
const ZOOM := 1.5
const MELEE := "shock_baton"
const GUN := "blaster"

var frames := 0
var out := "user://idle_sheet.png"
var players := []
var overlay: Node2D
var done := false


func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		var profile = root.get_node("Profile")
		profile.testing = true
		profile.data = profile.defaults()
		var args := OS.get_cmdline_user_args()
		if args.size() > 0:
			out = args[0]
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		root.size = Vector2i(int(CELL.x * ZOOM) * COLS, int(CELL.y * ZOOM) * ceili(ORDER.size() / float(COLS)))
		var bg := ColorRect.new()
		bg.color = Color(0.16, 0.18, 0.22)
		bg.size = Vector2(root.size)
		root.add_child(bg)
		var world := Node2D.new()
		world.scale = Vector2(ZOOM, ZOOM)
		root.add_child(world)
		var Player = load("res://scripts/player.gd")
		for i in ORDER.size():
			var id: String = ORDER[i]
			var p = Player.new()
			p.setup(id, GUN, "", "" if Mechs_is_creature(id) else MELEE)
			p.position = Vector2((i % COLS) * CELL.x + CELL.x * 0.5, (i / COLS) * CELL.y + CELL.y - 40.0)
			world.add_child(p)
			p.set_physics_process(false)
			players.append(p)
		overlay = Node2D.new()
		overlay.z_index = 100
		overlay.draw.connect(_draw_overlay)
		world.add_child(overlay)
	if frames > 10 and not done:
		# idle frame 0 = (ticks * 0.004) % 4 == 0 (player._pose); wait for that moment, then grab it
		if int(Time.get_ticks_msec() * 0.004) % 4 == 0 and Time.get_ticks_msec() % 250 < 120:
			done = true
			overlay.queue_redraw()
			_grab.call_deferred()
	return false


func Mechs_is_creature(id: String) -> bool:
	return load("res://scripts/mechs.gd").MECHS[id].get("creature", false)


func _grab() -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()


func _draw_overlay() -> void:
	var font := ThemeDB.fallback_font
	for i in players.size():
		var p = players[i]
		var id: String = ORDER[i]
		var m: Dictionary = load("res://scripts/mechs.gd").MECHS[id]
		var base: Vector2 = p.position
		var cell := Vector2((i % COLS) * CELL.x, (i / COLS) * CELL.y)
		overlay.draw_rect(Rect2(cell + Vector2(4, 4), CELL - Vector2(8, 8)), Color(1, 1, 1, 0.25), false, 1.0)
		overlay.draw_line(base + Vector2(-120, 0), base + Vector2(120, 0), Color(1, 1, 1, 0.25), 1.0)
		var gp: Vector2 = p.gun_pivot(GUN) * Vector2(1.0, -1.0)
		_cross(base + gp, Color(1.0, 0.9, 0.1))
		var info := "no melee socket (claws)"
		if not p.creature:
			var list: Array = p._socket_list("idle")
			if list.is_empty():
				info = "NO melee socket data"
			else:
				var s: Array = list[0]
				_cross(base + Vector2(s[0], s[1]) * p._attach_k(), Color(0.2, 0.95, 1.0))
				info = "melee socket ok"
		var art: String = "PixelLab" if load("res://scripts/sprite_defs.gd").SHEETS.get(p.sheet, {}).get("pixellab", false) else "OLD art"
		overlay.draw_string(font, cell + Vector2(12, 30), "%s  (%s)" % [m.name, m.tier], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		overlay.draw_string(font, cell + Vector2(12, 48), "%s | size %.2f | %s" % [art, m.size, info], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.8, 0.85, 0.9))
		print(id, " | ", m.tier, " | ", art, " | sheet ", p.sheet, " | ", info, " | gun pivot ", p.gun_pivot(GUN))
	overlay.draw_string(font, Vector2(8, CELL.y * 4 - 4), "Idle frame 0, in-game size x1.5. Yellow + = gun pivot (blaster). Cyan + = melee socket (right fist).", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 0.6))


func _cross(at: Vector2, col: Color) -> void:
	overlay.draw_line(at + Vector2(-9, 0), at + Vector2(9, 0), Color.BLACK, 4.0)
	overlay.draw_line(at + Vector2(0, -9), at + Vector2(0, 9), Color.BLACK, 4.0)
	overlay.draw_line(at + Vector2(-8, 0), at + Vector2(8, 0), col, 2.0)
	overlay.draw_line(at + Vector2(0, -8), at + Vector2(0, 8), col, 2.0)
