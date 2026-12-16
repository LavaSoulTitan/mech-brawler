extends SceneTree
## Every mech (no gun, no melee weapon) on idle frame 0 at 2x in-game size, with a ruler grid in game units from the feet
## (x forward, y up, a line every 20) and the CURRENT gun attachment point (yellow cross = where the gun pivot is hung
## before the gun picture's own offset), so the new attachment point can be pinned on it.
## Needs a display (xvfb-run is fine). Never touches the real saves.
##   godot --path . --rendering-driver opengl3 --quit-after 900 -s tools/shot_idle_attach.gd -- out.png
## Prints a report line per mech (sheet, art type, whether placement data exists).

const ORDER := ["rustback", "sparrow", "grunt", "stormcaller", "viper", "ironclad", "medic", "phoenix", "specter",
	"colossus", "leviathan", "rifttitan", "inferno", "glacior"]
const COLS := 5
const CELL := Vector2(360.0, 480.0)
const ZOOM := 2.0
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
			p.setup(id, "", "", "")
			p.gun_mount = "hand"     # a hand-mounted gun is only drawn in the shoot poses, so no gun shows on idle
			p.stance = "melee"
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
		# ruler grid: a line every 20 game units from the feet (x forward, y up), numbers every 40
		for gx in range(-120, 121, 20):
			var col := Color(1, 1, 1, 0.45 if gx == 0 else 0.16)
			overlay.draw_line(base + Vector2(gx, 20), base + Vector2(gx, -400), col, 1.0)
			if gx % 40 == 0:
				overlay.draw_string(font, base + Vector2(gx - 8, 34), str(gx), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.8, 0.85, 0.9))
		for gy in range(0, 401, 20):
			var col2 := Color(1, 1, 1, 0.45 if gy == 0 else 0.16)
			overlay.draw_line(base + Vector2(-120, -gy), base + Vector2(120, -gy), col2, 1.0)
			if gy % 40 == 0:
				overlay.draw_string(font, base + Vector2(-146, -gy + 4), str(gy), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.8, 0.85, 0.9))
		# the current attachment point = gun_pivot minus the blaster picture's own shift
		p.gun_mount = "shoulder"
		var at: Vector2 = (p.gun_pivot("blaster") - Vector2(-8.0, 26.0)) * Vector2(1.0, -1.0)
		p.gun_mount = "hand"
		_cross(base + at, Color(1.0, 0.9, 0.1))
		var art: String = "PixelLab" if load("res://scripts/sprite_defs.gd").SHEETS.get(p.sheet, {}).get("pixellab", false) else "OLD art"
		overlay.draw_string(font, cell + Vector2(12, 24), "%s  (%s)" % [m.name, m.tier], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		overlay.draw_string(font, cell + Vector2(12, 42), "now: x %.0f, y %.0f (from feet, game units)" % [-at.x * -1.0, -at.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.8, 0.85, 0.9))
		print(id, " | ", m.tier, " | ", art, " | attach now (", at.x, ", ", -at.y, ")")
	overlay.draw_string(font, Vector2(8, CELL.y * ceili(ORDER.size() / float(COLS)) - 4), "Idle frame 0, no gun, 2x in-game size. Grid line every 20 game units from the feet (x forward, y up). Yellow + = where the gun hangs now.", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 0.6))


func _cross(at: Vector2, col: Color) -> void:
	overlay.draw_line(at + Vector2(-9, 0), at + Vector2(9, 0), Color.BLACK, 4.0)
	overlay.draw_line(at + Vector2(0, -9), at + Vector2(0, 9), Color.BLACK, 4.0)
	overlay.draw_line(at + Vector2(-8, 0), at + Vector2(8, 0), col, 2.0)
	overlay.draw_line(at + Vector2(0, -8), at + Vector2(0, 8), col, 2.0)
