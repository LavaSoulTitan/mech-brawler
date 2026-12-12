extends Control

const Weapons = preload("res://scripts/weapons.gd")
## Heads-up display: the player's health bar (top left) and big banner
## messages in the middle of the screen ("FIGHT!", "GO >>", "KNOCKED OUT!").

var mech_name := "RUSTBACK"
var hp := 100
var max_hp := 100
var shown_hp := 100.0     # slides down after a hit so you can see how much you lost
var energy := 0
var max_energy := 100
var player = null         # set by main.gd; the weapon panel reads from it
var boss = null           # set by main.gd during the boss fight
var player2 = null        # co-op: player 2's mech (its panel is top right)
var p2_shown_hp := 0.0
var gold := 0
var iron := 0
var titanium := 0

var saved_time := 0.0    # > 0 while "GAME SAVED" shows
var banner := ""
var banner_time := 0.0
var banner_blink := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_health(value: int, maximum: int) -> void:
	hp = value
	max_hp = maximum


## Inferno's FIRE WAVE line: how many uses are left, or how far the recharge has got.
static func inferno_text(p) -> String:
	if p.inferno_charges > 0:
		return "FIRE WAVE x%d" % p.inferno_charges
	return "FIRE WAVE RECHARGING %d%%" % int(p.special_meter() * 100.0)


func set_energy(value: int, maximum: int) -> void:
	energy = value
	max_energy = maximum


func set_resources(g: int, i: int, t: int) -> void:
	gold = g
	iron = i
	titanium = t


## Show a big message. seconds <= 0 keeps it up until the next one.
func show_banner(text: String, seconds: float, blink: bool = false) -> void:
	banner = text
	banner_time = seconds if seconds > 0.0 else INF
	banner_blink = blink


## Flash a small "GAME SAVED" note (the game autosaves at checkpoints).
func show_saved() -> void:
	saved_time = 1.6


func _process(delta: float) -> void:
	saved_time = maxf(saved_time - delta, 0.0)
	shown_hp = move_toward(shown_hp, float(hp), delta * 40.0)
	if player2 != null:
		p2_shown_hp = move_toward(p2_shown_hp, float(player2.hp), delta * 40.0)
	if banner_time != INF:
		banner_time -= delta
		if banner_time <= 0.0:
			banner = ""
	queue_redraw()


func _counter(font: Font, p: Vector2, text: String, outline: Color) -> void:
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, outline)
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)


func _hex(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 6:
		var a := TAU * float(i) / 6.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var outline := Color(0.0, 0.0, 0.0, 0.85)

	# health bar
	var pos := Vector2(16.0, 14.0)
	draw_string_outline(font, pos + Vector2(0.0, 22.0), mech_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, outline)
	draw_string(font, pos + Vector2(0.0, 22.0), mech_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	var bar := Rect2(pos + Vector2(0.0, 32.0), Vector2(320.0, 22.0))
	draw_rect(bar.grow(3.0), outline)
	draw_rect(bar, Color(0.25, 0.08, 0.08))
	var frac_shown := clampf(shown_hp / float(max_hp), 0.0, 1.0)
	var frac := clampf(float(hp) / float(max_hp), 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac_shown, bar.size.y)), Color(1.0, 0.85, 0.5))
	var col := Color("5ee35e") if frac > 0.5 else (Color("ffcf3a") if frac > 0.25 else Color("ff4a3a"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), col)

	# energy bar (fills from hits and energy cells; powers the special later)
	var ebar := Rect2(pos + Vector2(0.0, 60.0), Vector2(220.0, 10.0))
	draw_rect(ebar.grow(2.0), outline)
	draw_rect(ebar, Color(0.08, 0.12, 0.25))
	var efrac := clampf(float(energy) / float(max_energy), 0.0, 1.0)
	var ecol := Color("6fb6ff") if efrac < 1.0 else Color("6fb6ff").lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.01))
	draw_rect(Rect2(ebar.position, Vector2(ebar.size.x * efrac, ebar.size.y)), ecol)

	# special: say when it is ready (Inferno's FIRE WAVE shows its uses or its recharge)
	if player != null and player.special == "inferno_burst":
		var sp := Vector2(ebar.end.x + 12.0, ebar.end.y + 2.0)
		var txt := inferno_text(player)
		draw_string_outline(font, sp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, outline)
		draw_string(font, sp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ff8a3a"))
	elif player != null and player.special_ready():
		var sp := Vector2(ebar.end.x + 12.0, ebar.end.y + 2.0)
		if int(Time.get_ticks_msec() * 0.006) % 2 == 0:
			draw_string_outline(font, sp, "SPECIAL READY!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, outline)
			draw_string(font, sp, "SPECIAL READY!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("6fb6ff"))

	# weapon panel: gun name with ammo or heat bar, the other gun, and the pipe if held
	if player != null:
		var wy := pos.y + 92.0
		var gid: String = player.current_gun()
		var gun_name: String = Weapons.GUNS[gid].name
		var label := gun_name
		if player.holding_pickup():
			label += "  x" + str(player.gun_ammo)
		var no_cores := false
		if Weapons.uses_cores(gid) and not player.holding_pickup():
			var n := int(Profile.data.cores)
			no_cores = n <= 0
			label += "  NO CORES" if no_cores else "  CORES x%d" % n
		var gcol := Color("ffe066") if player.holding_pickup() else Color(Weapons.GUNS[gid].color).lightened(0.3)
		if no_cores:
			gcol = Color("ff8a7a")
		draw_string_outline(font, Vector2(pos.x, wy), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, outline)
		draw_string(font, Vector2(pos.x, wy), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, gcol)
		var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		if not player.holding_pickup():
			# heat bar: goes red and flashes "OVERHEAT" if you hold fire too long
			var hb := Rect2(Vector2(pos.x + lw + 12.0, wy - 12.0), Vector2(90.0, 10.0))
			draw_rect(hb.grow(2.0), outline)
			draw_rect(hb, Color(0.15, 0.1, 0.1))
			var hf := clampf(player.gun_heat(gid) / 100.0, 0.0, 1.0)
			var hot: bool = player.is_overheated(gid)
			var hcol := Color("ff4a3a") if hot else Color("ffb347").lerp(Color("ff4a3a"), hf)
			draw_rect(Rect2(hb.position, Vector2(hb.size.x * hf, hb.size.y)), hcol)
			if hot and int(Time.get_ticks_msec() * 0.008) % 2 == 0:
				var op := Vector2(hb.end.x + 10.0, wy)
				draw_string_outline(font, op, "OVERHEAT", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, outline)
				draw_string(font, op, "OVERHEAT", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ff4a3a"))
		var other: String = player.slots[1 - player.active_slot]
		var line2 := ""
		if other != "":
			line2 = "SWAP TO: " + Weapons.GUNS[other].name
		if player.pipe_hits > 0:
			line2 += ("    " if line2 != "" else "") + "PIPE  x" + str(player.pipe_hits)
		elif player.melee != "":
			line2 += ("    " if line2 != "" else "") + "MELEE: " + Weapons.MELEE[player.melee].name
		if line2 != "":
			draw_string_outline(font, Vector2(pos.x, wy + 20.0), line2, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, outline)
			draw_string(font, Vector2(pos.x, wy + 20.0), line2, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("d0d6de"))

	# boss health bar, along the bottom middle
	if boss != null and is_instance_valid(boss):
		var s1 := get_viewport_rect().size
		var bw := 560.0
		var br := Rect2(Vector2((s1.x - bw) * 0.5, 64.0), Vector2(bw, 18.0))
		draw_string_outline(font, br.position + Vector2(0.0, -4.0), boss.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, outline)
		draw_string(font, br.position + Vector2(0.0, -4.0), boss.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ff8a7a"))
		draw_rect(br.grow(3.0), outline)
		draw_rect(br, Color(0.2, 0.05, 0.05))
		var bf := clampf(float(boss.hp) / float(boss.max_hp), 0.0, 1.0)
		draw_rect(Rect2(br.position, Vector2(br.size.x * bf, br.size.y)), Color("ff3b3b") if not boss.angry else Color("ff3b3b").lerp(Color("ffcf3a"), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.01)))
		draw_rect(Rect2(br.position, Vector2(br.size.x * bf, 4.0)), Color(1, 1, 1, 0.35))
	# gold / iron / titanium counters, top middle
	var s0 := get_viewport_rect().size
	var cx := s0.x * 0.5 - 150.0
	var cy := 30.0
	# coin
	draw_circle(Vector2(cx, cy), 13.0, Color("b8860b"))
	draw_circle(Vector2(cx, cy), 10.0, Color("ffd34a"))
	_counter(font, Vector2(cx + 20.0, cy + 9.0), str(gold), outline)
	# iron nut
	cx += 110.0
	draw_colored_polygon(_hex(Vector2(cx, cy), 12.0), Color("9aa3ad"))
	draw_circle(Vector2(cx, cy), 4.0, Color("454a54"))
	_counter(font, Vector2(cx + 20.0, cy + 9.0), str(iron), outline)
	# titanium crystal
	cx += 110.0
	draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - 14.0), Vector2(cx + 9.0, cy - 2.0), Vector2(cx, cy + 14.0), Vector2(cx - 9.0, cy - 2.0)]), Color("5be3ff"))
	_counter(font, Vector2(cx + 20.0, cy + 9.0), str(titanium), outline)

	if player2 != null and is_instance_valid(player2):
		_draw_p2(font, outline)

	# "game saved" note, top right under the FPS counter
	if saved_time > 0.0:
		var s2 := get_viewport_rect().size
		var a := clampf(saved_time / 0.4, 0.0, 1.0)
		var sp := Vector2(s2.x - 190.0, 128.0 if player2 == null else 196.0)
		draw_string_outline(font, sp, "GAME SAVED", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0, 0, 0, 0.85 * a))
		draw_string(font, sp, "GAME SAVED", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.6, 1.0, 0.6, a))

	# banner
	if banner != "" and not (banner_blink and int(Time.get_ticks_msec() * 0.004) % 2 == 1):
		var s := get_viewport_rect().size
		var size := 64
		var w := font.get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var p := Vector2((s.x - w) * 0.5, s.y * 0.32)
		draw_string_outline(font, p, banner, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 12, outline)
		draw_string(font, p, banner, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("ffe066"))


## Player 2's panel, top right: name, health, energy and gun (mirrors player 1's).
func _draw_p2(font: Font, outline: Color) -> void:
	var p2 = player2
	var right := get_viewport_rect().size.x - 100.0   # clear of the pause button
	var cyan := Color("5be3ff")
	var title: String = "P2  " + p2.mech_name
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_string_outline(font, Vector2(right - tw, 36.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, outline)
	draw_string(font, Vector2(right - tw, 36.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, cyan)
	var bar := Rect2(Vector2(right - 320.0, 46.0), Vector2(320.0, 22.0))
	draw_rect(bar.grow(3.0), outline)
	draw_rect(bar, Color(0.25, 0.08, 0.08))
	var frac_shown := clampf(p2_shown_hp / float(p2.max_hp), 0.0, 1.0)
	var frac := clampf(float(p2.hp) / float(p2.max_hp), 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac_shown, bar.size.y)), Color(1.0, 0.85, 0.5))
	var col := Color("5ee35e") if frac > 0.5 else (Color("ffcf3a") if frac > 0.25 else Color("ff4a3a"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), col)
	var ebar := Rect2(Vector2(right - 220.0, 74.0), Vector2(220.0, 10.0))
	draw_rect(ebar.grow(2.0), outline)
	draw_rect(ebar, Color(0.08, 0.12, 0.25))
	var efrac := clampf(float(p2.energy) / float(p2.MAX_ENERGY), 0.0, 1.0)
	draw_rect(Rect2(ebar.position, Vector2(ebar.size.x * efrac, ebar.size.y)), Color("6fb6ff"))
	var line: String = ""
	var lcol := Color("d0d6de")
	if p2.dead:
		line = "BACK IN %d" % ceili(p2.respawn_in) if p2.respawn_in > 0.0 else "KNOCKED OUT"
		lcol = Color("ff8a7a")
	else:
		line = Weapons.GUNS[p2.current_gun()].name
		if p2.holding_pickup():
			line += "  x" + str(p2.gun_ammo)
		if p2.special == "inferno_burst":
			line = inferno_text(p2) + "   " + line
		elif p2.special_ready():
			line = "SPECIAL READY!   " + line
	var lw := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_string_outline(font, Vector2(right - lw, 106.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, outline)
	draw_string(font, Vector2(right - lw, 106.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, lcol)
