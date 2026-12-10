extends Control
## The loot box opening show, over the whole menu screen:
##   1. CHARGE (2 s): the treasure chest shakes harder and harder, its lights flash
##      faster, and a glow builds up. The glow climbs the rarity ladder (blue, then
##      purple for a Rare, then gold for a Legendary), so a rare gun is teased.
##   2. BURST: a white flash, the lid flies open, sparks shoot out.
##   3. REVEAL: light rays spin in the rarity colour, the gun rises out of the
##      chest, then its name, rarity and the buttons appear.
## A tap or the A button during the charge skips to the burst.
## The box was already opened and saved (Profile.open_loot_box) before this starts,
## so closing the app half way through loses nothing.
##
## Light on the tablet: one control draws the dimmer, rays, halo and at most
## MAX_SPARKS little squares; it only exists while a chest is being opened.
##
## menu.gd makes it with setup() and gets told what was picked through `chosen`
## ("next", "equip" or "ok").

const Sprites = preload("res://scripts/sprites.gd")
const Weapons = preload("res://scripts/weapons.gd")
const Ui = preload("res://scripts/ui.gd")

signal chosen(what: String)

const CHARGE := 2.0          # seconds of shaking before the burst
const OPEN_TIME := 0.24      # the lid's 4 frames
const RISE := 0.6            # the gun floating up out of the chest
const MAX_SPARKS := 40
const LADDER := ["Common", "Rare", "Legendary", "Mythical"]
const REVEAL_SOUND := {"Common": "reveal_common", "Rare": "reveal_rare", "Legendary": "reveal_legendary", "Mythical": "reveal_legendary"}


## A loot box: the futuristic treasure chest from art/chest.png (made by
## tools/make_sprites.gd), hovering gently, with an optional glow and shake.
class ChestView extends Control:
	var anim := "closed"
	var frame := 0
	var zoom := 1.0
	var glow := 0.0                    # 0..1, a halo behind the chest
	var glow_color := Color("5be3ff")
	var shake := 0.0                   # how far it jiggles (pixels)
	var bob := true
	var phase := 0.0                   # so a row of chests doesn't bob in step

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() * 0.001
		var base := Vector2(size.x * 0.5, size.y - 10.0 * zoom)
		var off := Vector2(0.0, (sin(t * 2.2 + phase) * 4.0 - 4.0) * zoom if bob else 0.0)
		if shake > 0.0:
			off += Vector2(randf_range(-shake, shake), randf_range(-shake, shake) * 0.4)
		# ground shadow
		draw_set_transform(base + Vector2(0, 4.0 * zoom), 0.0, Vector2(zoom, zoom * 0.22))
		draw_circle(Vector2.ZERO, 56.0, Color(0, 0, 0, 0.35))
		# glow: a few see-through circles behind the chest
		if glow > 0.0:
			draw_set_transform(base + off + Vector2(0, -76.0 * zoom), 0.0, Vector2(zoom, zoom))
			for i in 5:
				var c := glow_color
				c.a = glow * 0.13
				draw_circle(Vector2.ZERO, 60.0 + i * 18.0, c)
		draw_set_transform(base + off, 0.0, Vector2(zoom, zoom))
		Sprites.draw(self, "chest", anim, frame)


var weapon := ""
var is_new := true
var iron := 0
var boxes_left := 0
var gun_icon: Control                  # menu.gd's GunIcon for this weapon

var t := 0.0
var stage := "charge"                  # charge, open, reveal, done
var rarity := "Common"
var color := Color.WHITE
var chest: ChestView
var flash := 0.0
var sparks: Array = []                 # [position, velocity, life]
var info: VBoxContainer
var ray_spin := 0.0


## Build the show for one opened box. icon: a GunIcon control for the weapon.
func setup(result: Dictionary, icon: Control, left: int) -> void:
	weapon = result.weapon
	is_new = result.new
	iron = result.iron
	boxes_left = left
	rarity = Weapons.item(weapon).rarity
	color = Weapons.RARITY_COLOR.get(rarity, Color.WHITE)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP        # taps don't reach the menu behind
	add_to_group("pad_scope")                       # the controller stays in here (pad.gd)
	add_to_group("chest_opening")
	set_meta("born", Time.get_ticks_msec())
	chest = ChestView.new()
	chest.zoom = 2.0
	chest.bob = false
	chest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(chest)
	gun_icon = icon
	gun_icon.visible = false
	gun_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gun_icon.size = Vector2(80, 50)
	gun_icon.pivot_offset = gun_icon.size * 0.5
	add_child(gun_icon)
	Audio.duck(true)
	Audio.play("chest_charge")


func _exit_tree() -> void:
	# OPEN NEXT starts a new show before this one is gone: leave the music quiet for it
	for n in get_tree().get_nodes_in_group("chest_opening"):
		if n != self and not n.is_queued_for_deletion():
			return
	Audio.duck(false)


## Where the chest stands: its feet, in this control's coordinates.
func _chest_feet() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.5 + 170.0)


func _process(delta: float) -> void:
	t += delta
	ray_spin += delta * 0.6
	flash = maxf(flash - delta * 2.5, 0.0)
	chest.size = Vector2(400, 300)
	chest.position = _chest_feet() - Vector2(200, 300 - 20.0)
	match stage:
		"charge":
			var k := t / CHARGE
			chest.shake = 1.0 + 11.0 * k * k
			# lights flash faster and faster
			var blink := int(t * (4.0 + 20.0 * k)) % 2
			chest.anim = "glow" if blink == 1 else "closed"
			chest.frame = 1 if k > 0.7 else 0
			chest.glow = 0.3 + 0.7 * k
			var step := 0
			if k > 0.45 and LADDER.find(rarity) >= 1:
				step = 1
			if k > 0.8 and LADDER.find(rarity) >= 2:
				step = 2
			if k > 0.93 and LADDER.find(rarity) >= 3:
				step = 3
			chest.glow_color = Weapons.RARITY_COLOR[LADDER[step]]
			if t >= CHARGE:
				_burst()
		"open":
			chest.frame = mini(int((t - CHARGE) / OPEN_TIME * 4.0), 3)
			if t >= CHARGE + OPEN_TIME:
				stage = "reveal"
				Audio.play(REVEAL_SOUND.get(rarity, "reveal_common"))
		"reveal":
			var k := clampf((t - CHARGE - OPEN_TIME) / RISE, 0.0, 1.0)
			var e := 1.0 - pow(1.0 - k, 3.0)
			gun_icon.visible = true
			gun_icon.scale = Vector2.ONE * (0.8 + 1.8 * e)
			gun_icon.position = _chest_feet() + Vector2(0, -150.0 - 150.0 * e) - gun_icon.size * 0.5
			if k >= 1.0:
				stage = "done"
				_show_info()
		"done":
			gun_icon.position.y = _chest_feet().y - 300.0 - gun_icon.size.y * 0.5 + sin(t * 2.5) * 6.0
	for s in sparks:
		s[0] += s[1] * delta
		s[1].y += 500.0 * delta
		s[2] -= delta
	sparks = sparks.filter(func(s): return s[2] > 0.0)
	queue_redraw()


func _burst() -> void:
	stage = "open"
	chest.shake = 0.0
	chest.anim = "open"
	chest.frame = 0
	chest.glow = 1.0
	chest.glow_color = color
	flash = 1.0
	Audio.play("chest_burst")
	var from := _chest_feet() + Vector2(0, -150)
	for i in MAX_SPARKS:
		var a := randf_range(-PI * 0.95, -PI * 0.05)
		var v := Vector2(cos(a), sin(a)) * randf_range(200.0, 650.0)
		sparks.append([from + Vector2(randf_range(-60, 60), 0), v, randf_range(0.6, 1.4)])


## A tap or A during the charge skips to the burst.
func _input(event: InputEvent) -> void:
	if stage != "charge" or t < 0.3:
		return
	var press: bool = (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A)
	if press:
		t = CHARGE
		get_viewport().set_input_as_handled()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.05, 0.9))
	if stage == "reveal" or stage == "done":
		# light rays spinning behind the chest
		var c := _chest_feet() + Vector2(0, -160)
		var n: int = {"Legendary": 14, "Mythical": 20}.get(rarity, 10)
		var reach := maxf(size.x, size.y)
		var ray := color
		ray.a = 0.22
		for i in n:
			var a := ray_spin + TAU * i / n
			draw_colored_polygon(PackedVector2Array([c,
				c + Vector2(cos(a - 0.08), sin(a - 0.08)) * reach,
				c + Vector2(cos(a + 0.08), sin(a + 0.08)) * reach]), ray)
	for s in sparks:
		var sc: Color = color.lightened(0.4)
		sc.a = clampf(s[2] * 1.5, 0.0, 1.0)
		draw_rect(Rect2(s[0] - Vector2(4, 4), Vector2(8, 8)), sc)
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, flash * 0.85))


## Name, rarity and what happened, then the buttons.
func _show_info() -> void:
	var g: Dictionary = Weapons.item(weapon)
	var top := VBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 70.0
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	var name_l := Ui.label(g.name, 56, color)
	name_l.add_theme_constant_override("outline_size", 12)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(name_l)
	var kind_word := "MELEE" if Weapons.is_melee(weapon) else String(g.type).to_upper()
	var kind := Ui.label("%s  %s WEAPON" % [rarity.to_upper(), kind_word], 26, color)
	kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(kind)
	info = VBoxContainer.new()
	info.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	info.offset_top = -170.0
	info.offset_bottom = -20.0
	info.add_theme_constant_override("separation", 12)
	add_child(info)
	var what: String = "NEW!  " + g.get("info", "") if is_new else "You already have this one:  +%d IRON" % iron
	var l := Ui.label(what, 26, Color("ffe066") if is_new else Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	info.add_child(row)
	if boxes_left > 0:
		row.add_child(Ui.button("OPEN NEXT  (%d)" % boxes_left, func(): chosen.emit("next"), 26, 280.0))
	row.add_child(Ui.button("EQUIP" if Weapons.is_melee(weapon) else "EQUIP AS PRIMARY", func(): chosen.emit("equip"), 26, 280.0))
	row.add_child(Ui.button("OK", func(): chosen.emit("ok"), 26, 160.0))
	set_meta("born", Time.get_ticks_msec())   # a mashed A button doesn't press these straight away
