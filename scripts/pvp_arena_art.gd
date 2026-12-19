extends Node2D
## The PVP ARENA's backdrop (main._build_pvp_backdrop): the grandstand along the back and
## the steel deck the mechs fight on, from PixelLab pictures packed by tools/pack_pvp_arena.gd.
## 1 picture pixel = 2 world units, like the mech sprites. It is a handful of pictures
## drawn once (no per-frame drawing), so it costs the tablet next to nothing.

const STANDS_BOTTOM := 420.0   # where the grandstand's armoured wall meets the floor
const LEFT := -1000.0          # drawn wider than the arena, for wide screens and shake
const RIGHT := 3600.0
const TOP := -700.0
const BOTTOM := 2000.0

# Held here so they stay loaded (a picture first loaded inside _draw shows as a white box).
var stands: Texture2D = preload("res://art/pvp_arena/stands.png")
var floor_tex: Texture2D = preload("res://art/pvp_arena/floor.png")
var kerb: Texture2D = preload("res://art/pvp_arena/kerb.png")

## Which arena (main.pvp_arena): "steel" is the original grandstand and steel deck. "volcanic" and "crystal" are open
## battlegrounds (user, 2026-12-16: no audience): a wide backdrop picture, a deck floor and a glow along the horizon.
var arena := "steel"
var back: Texture2D = null
var sky_color := Color("0b0d1c")
const BACK_BOTTOM := 420.0
const FLOOR_BOTTOM := 1500.0   # where the open arenas' floor picture ends (the camera never sees further)
const ARENA_GLOW := {"volcanic": Color(1.0, 0.4, 0.1, 0.55), "crystal": Color(0.5, 0.8, 1.0, 0.5), "frost": Color(0.75, 0.95, 1.0, 0.55)}


func _ready() -> void:
	if arena != "steel":
		back = load("res://art/pvp_arena/%s_back.png" % arena)
		floor_tex = load("res://art/pvp_arena/%s_floor.png" % arena)
		sky_color = back.get_image().get_pixel(0, 0)
		_make_deck_node()


func _draw() -> void:
	if arena != "steel":
		_draw_open_arena()
		return
	var sw := stands.get_width() * 2.0
	var sh := stands.get_height() * 2.0
	var stands_top := STANDS_BOTTOM - sh
	# the night sky over the stands: the colour of the picture's top edge
	draw_rect(Rect2(LEFT, TOP, RIGHT - LEFT, stands_top - TOP + 4.0), Color("0b0d1c"))
	# the deck: steel panels, tiled edge to edge, behind a hazard-striped kerb
	var fw := floor_tex.get_width() * 2.0
	var fh := floor_tex.get_height() * 2.0
	var kh := kerb.get_height() * 2.0
	_draw_deck(STANDS_BOTTOM + kh - 4.0, fw, fh)
	# the grandstand
	var x := LEFT
	while x < RIGHT:
		_pic(stands, Vector2(x, stands_top))
		x += sw
	x = LEFT
	while x < RIGHT:
		_pic(kerb, Vector2(x, STANDS_BOTTOM - 4.0))
		x += kerb.get_width() * 2.0
	# the shadow of the wall on the deck, and a strip of light along its foot
	for k in 4:
		draw_rect(Rect2(LEFT, STANDS_BOTTOM + kh - 4.0 + k * 10.0, RIGHT - LEFT, 10.0), Color(0.0, 0.0, 0.05, 0.4 - k * 0.1))
	draw_rect(Rect2(LEFT, STANDS_BOTTOM - 6.0, RIGHT - LEFT, 4.0), Color(1.0, 0.55, 0.2, 0.7))


## The deck in PERSPECTIVE (the designer's parent asked for a sense of depth): the panels
## shrink and their seams lean in towards a vanishing point high above the middle of the
## arena, the rows get shallower towards the back, and the far rows are darker. Each panel
## is one textured quad (a few hundred, drawn once). `top`: where the deck starts; fw, fh:
## one panel's size at the front of the screen (scale 1).
const VANISH := Vector2(1280.0, -1100.0)   # where the seams would meet
const SCALE_AT := 1440.0                   # the screen line where a panel is its full size
const FAR_LIGHT := 0.42                    # how bright the back row is (the front is 1)

func _depth_scale(y: float) -> float:
	return (y - VANISH.y) / (SCALE_AT - VANISH.y)


func _draw_deck(top: float, fw: float, fh: float) -> void:
	var y := top
	while y < BOTTOM:
		var s_top := _depth_scale(y)
		var bottom := y + fh * _depth_scale(y + fh * s_top * 0.5)   # (the row's height at its own depth)
		var s_bot := _depth_scale(bottom)
		var light_top := _light(y, top)
		var light_bot := _light(bottom, top)
		var cols := PackedColorArray([light_top, light_top, light_bot, light_bot])
		var uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		# panels side by side out from the middle, until they run off both edges
		var k := -int(ceil((VANISH.x - LEFT) / (fw * s_top))) - 1
		while true:
			var u0 := k * fw
			var u1 := u0 + fw
			var x0t := VANISH.x + u0 * s_top
			var x1t := VANISH.x + u1 * s_top
			if x0t > RIGHT:
				break
			var pts := PackedVector2Array([Vector2(x0t, y), Vector2(x1t, y),
				Vector2(VANISH.x + u1 * s_bot, bottom), Vector2(VANISH.x + u0 * s_bot, bottom)])
			draw_polygon(pts, cols, uvs, floor_tex)
			k += 1
		y = bottom


## Dark at the back of the deck, full light at the front.
func _light(y: float, top: float) -> Color:
	var t := clampf((y - top) / (SCALE_AT - top), 0.0, 1.0)
	var v := lerpf(FAR_LIGHT, 1.0, sqrt(t))
	return Color(v, v, v * 1.05)


func _pic(tex: Texture2D, at: Vector2) -> void:
	draw_set_transform(at, 0.0, Vector2(2.0, 2.0))
	draw_texture(tex, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The open arenas: sky colour, the backdrop picture tiled along the back (its foot on the horizon), the
## perspective deck below it, a shade where the deck meets the backdrop and a glow along the line.
func _draw_open_arena() -> void:
	var bw := back.get_width() * 2.0
	var bh := back.get_height() * 2.0
	draw_rect(Rect2(LEFT, TOP, RIGHT - LEFT, BACK_BOTTOM - bh - TOP + 4.0), sky_color)
	# the picked floor picture as it was drawn (it already has its own perspective): one picture deep, a picture and
	# its mirror repeated along the arena
	# (the floor is drawn by the child node _make_deck_node: it is drawn smooth, the rest of the backdrop crisp)
	var x := LEFT
	while x < RIGHT:
		_pic(back, Vector2(x, BACK_BOTTOM - bh))
		x += bw
	for k in 4:
		draw_rect(Rect2(LEFT, BACK_BOTTOM - 4.0 + k * 10.0, RIGHT - LEFT, 10.0), Color(0.0, 0.0, 0.05, 0.4 - k * 0.1))
	draw_rect(Rect2(LEFT, BACK_BOTTOM - 6.0, RIGHT - LEFT, 4.0), ARENA_GLOW[arena])


## Where a floor position lands in the open arenas' floor picture (the pixel in <arena>_floor.png), exactly as
## _draw_open_arena places it: one picture deep from the horizon to FLOOR_BOTTOM, a picture and its mirror along
## the arena. The VOLCANIC arena's lava damage (main.pvp_lava_at) reads its glowing cracks from this.
static func floor_pixel(pos: Vector2, pic_w: int, pic_h: int) -> Vector2i:
	var fs := (FLOOR_BOTTOM - BACK_BOTTOM + 4.0) / pic_h
	var pw := pic_w * fs
	var fx0 := LEFT - fmod(LEFT, pw) - pw
	var u := fposmod(pos.x - fx0, pw) / fs
	var v := (pos.y - (BACK_BOTTOM - 4.0)) / fs
	return Vector2i(clampi(int(u), 0, pic_w - 1), clampi(int(v), 0, pic_h - 1))


## Is that pixel of the floor picture glowing lava (bright orange or yellow, not the dark red edge or the rock)?
static func is_lava_pixel(c: Color) -> bool:
	return c.a > 0.5 and c.r > 0.85 and c.b < 0.3 and c.g > 0.25


## The open arenas' floor picture is enlarged 4x (tools/pack_pvp_arena.gd _upscale4), so it is drawn with LINEAR filtering
## by its own node, behind the rest of the backdrop (its first rows run under the backdrop's foot).
func _make_deck_node() -> void:
	var deck := Node2D.new()
	deck.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	deck.show_behind_parent = true
	add_child(deck)
	deck.draw.connect(func() -> void:
		var fs := (FLOOR_BOTTOM - BACK_BOTTOM + 4.0) / floor_tex.get_height()
		var tw := floor_tex.get_width() * fs
		var fx := LEFT - fmod(LEFT, tw) - tw
		while fx < RIGHT:
			deck.draw_texture_rect(floor_tex, Rect2(fx, BACK_BOTTOM - 4.0, tw, floor_tex.get_height() * fs), false)
			fx += tw)


## Plain grey rock of the floor picture: not glowing lava and not the red edge of a lava gap (a geyser's crack only goes here).
static func is_rock_pixel(c: Color) -> bool:
	return c.a > 0.5 and not is_lava_pixel(c) and c.r - c.b <= 0.12
