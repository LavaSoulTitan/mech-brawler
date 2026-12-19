extends RefCounted
## Shared numbers for the prototype. Change these to tweak the stage.

## Total length of the street: 4000 for most stages, longer for the long Rift War
## stages (Stages.width). main.gd sets it before it builds a stage.
static var stage_width := 4000.0
const BASE_HEIGHT := 720.0      # design resolution is 1280 x 720
const SIDEWALK_TOP := 400.0     # where the building walls meet the ground
## Lanes: furthest "into the screen" and closest "to the camera" a mech can walk.
## Static so the PvP arena (main._start_pvp) can widen them; main.gd resets them for every stage.
const STREET_LANE_TOP := 470.0
const STREET_LANE_BOTTOM := 680.0
static var LANE_TOP := STREET_LANE_TOP
static var LANE_BOTTOM := STREET_LANE_BOTTOM
## FREE AIM (the PvP arena only): mechs' shots fly across the floor at any angle instead of
## along their lane (player_shot.floor_aim). Set by main.gd for every stage.
static var free_aim := false
const LANE_TOLERANCE := 34.0    # how far apart (up/down) two things can be and still be "in the same lane"
const BURN_TICK := 0.45        # a robot set on fire by lava loses 1 health this often
## FROZEN SOLID (the Glacier Fang, Glacior's Blizzard, Shivertail): a frozen robot can't move or
## fight. The next hit SHATTERS the ice for FREEZE_SHATTER extra damage, and then it can't be
## frozen again for FREEZE_COOL seconds. Bosses are too big to freeze: they are chilled and take
## FREEZE_BOSS_BONUS damage instead (at most once every FREEZE_COOL seconds).
const FREEZE_SHATTER := 8
const FREEZE_COOL := 1.0
const FREEZE_BOSS_BONUS := 3

const MAX_DEBRIS := 140         # cap on flying bits at once, to keep the tablet smooth

const Debris = preload("res://scripts/debris.gd")


## How many more debris pieces may be spawned right now.
static func debris_room(tree: SceneTree) -> int:
	return maxi(0, MAX_DEBRIS - tree.get_node_count_in_group("debris"))


## The lane rule: attacks only connect when attacker and target are in the same lane.
static func same_lane(y_a: float, y_b: float) -> bool:
	return absf(y_a - y_b) < LANE_TOLERANCE


## Everything a mech's attack can hit (group "enemies"), leaving out the mech's own stand-in
## in the PvP arena (rival.gd: each mech has one, so the other mech's attacks reach it).
## `by` is the attacking mech (null = anyone's attack, nothing left out).
static var last_attacker = null   # the mech whose attack is being worked out right now (MOB FRENZY: who smashed a robot; enemy.last_by)

static func foes(tree: SceneTree, by) -> Array:
	last_attacker = by
	var all := tree.get_nodes_in_group("enemies")
	if by == null or tree.get_node_count_in_group("rivals") == 0:
		return all
	return all.filter(func(e): return e.get("mech") != by)


## A little burst of sparks where a hit lands. `lift` is how high above the ground.
static func sparks(parent: Node, ground_pos: Vector2, lift: float, dir: float, color: Color, count: int = 6) -> void:
	for i in mini(count, debris_room(parent.get_tree())):
		var d = Debris.new()
		d.position = ground_pos + Vector2(randf_range(-10.0, 10.0), -lift + randf_range(-12.0, 12.0))
		d.ground_y = ground_pos.y + randf_range(-4.0, 6.0)
		d.velocity = Vector2(dir * randf_range(80.0, 320.0), randf_range(-520.0, -160.0))
		d.spin = randf_range(-14.0, 14.0)
		d.size = Vector2(randf_range(5.0, 10.0), randf_range(3.0, 6.0))
		d.color = color
		parent.add_child.call_deferred(d)


## A box drawn arcade style: flat colour, a light edge on top, a shaded edge at the
## bottom and right, and a dark outline. Used for all the placeholder art.
static func shaded_box(ci: CanvasItem, rect: Rect2, fill: Color) -> void:
	ci.draw_rect(rect, fill)
	var edge := minf(4.0, rect.size.y * 0.25)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, edge)), fill.lightened(0.28))
	ci.draw_rect(Rect2(rect.position.x, rect.end.y - edge, rect.size.x, edge), fill.darkened(0.3))
	var side := minf(4.0, rect.size.x * 0.2)
	ci.draw_rect(Rect2(rect.end.x - side, rect.position.y + edge, side, rect.size.y - edge * 2.0), fill.darkened(0.18))
	ci.draw_rect(rect, Color(0.06, 0.05, 0.1), false, 2.0)


## Points for a flat ellipse, used for ground shadows.
static func ellipse_points(center: Vector2, rx: float, ry: float, count: int = 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in count:
		var a := TAU * float(i) / float(count)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
