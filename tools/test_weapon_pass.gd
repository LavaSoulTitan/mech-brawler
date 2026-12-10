extends SceneTree
## Checks the weapons and aiming pass of 2026-12-10 on a throwaway profile (never the real saves):
##  - no weapons lie in the street or drop from robots and props; the Spread Blaster and
##    Rockets come out of loot boxes instead
##  - Dreadferno walks over a weapon pickup without taking it
##  - the right stick aims at any angle (not just 8 directions)
##  - a gun fires about 2.5x as long before it overheats, and cools down faster
##  - rarer guns are drawn bigger
##  - Dreadferno's head turns to where it breathes fire, and the fire comes from its jaws
##  - a melee swing steps across to a robot a little outside the lane, and tilts down at a crawler
##   godot --headless --path . --fixed-fps 60 --quit-after 3000 -s tools/test_weapon_pass.gd

var frames := 0
var t := 0
var game
var p
var problems: Array = []
var dummy
var mark := 0
var hp_before := 0
var pickup


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		var profile = root.get_node("Profile")
		profile.testing = true
		profile.data = profile.defaults()
		profile.current_stage = 0
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if game == null:
		return false
	t += 1
	p = game.players[0]
	p.invuln_timer = 1.0
	p.hp = maxi(p.hp, 40)
	match t:
		20:
			_tables()
			for b in get_nodes_in_group("pickups"):
				if b.kind in ["spread", "rocket", "pipe"]:
					problems.append("a %s still lies in the street" % b.kind)
			game._lock_arena(0.0)
			for e in get_nodes_in_group("enemies"):
				e.remove_from_group("enemies")
				e.queue_free()
		# ---- the right stick aims at any angle
		30:
			Input.action_press("aim_right", 0.94)
			Input.action_press("aim_up", 0.34)
		34:
			var deg := rad_to_deg(p.aim_dir.angle())
			print("stick at 20 deg -> aim %.1f deg" % deg)
			if absf(deg - 20.0) > 3.0:
				problems.append("analogue aim: wanted about 20 degrees, got %.1f" % deg)
			Input.action_release("aim_right")
			Input.action_release("aim_up")
			p.heat.clear()
			p.overheated.clear()
		# ---- heat: hold FIRE with the arm blaster until it overheats
		40:
			p.slots = ["blaster", ""]
			p.active_slot = 0
			Input.action_press("fire")
			mark = t
		_ when t > 40 and t < 1500 and mark > 0:
			if p.is_overheated("blaster"):
				Input.action_release("fire")
				var secs := (t - mark) / 60.0
				print("blaster overheats after %.1f s of fire" % secs)
				if secs < 7.0:
					problems.append("blaster overheats too soon (%.1f s, was about 4 s)" % secs)
				mark = -t
			elif t == 1499:
				problems.append("blaster never overheated")
		_ when mark < 0 and not p.is_overheated("blaster"):
			var secs := (t + mark) / 60.0
			print("blaster cooled down in %.1f s" % secs)
			if secs > 2.0:
				problems.append("overheat cool-down too long (%.1f s, was 2.5 s)" % secs)
			mark = 0
			t = 1600
		1610:
			var order := ["blaster", "rapid", "scatter", "railgun", "inferno_rack"]
			for i in order.size() - 1:
				if p.gun_scale(order[i + 1]) <= p.gun_scale(order[i]) and i > 0:
					problems.append("%s is not drawn bigger than %s" % [order[i + 1], order[i]])
			# ---- Dreadferno
			p.setup("dreadferno")
			pickup = load("res://scripts/pickup.gd").new()
			pickup.kind = "spread"
			pickup.position = p.position
			pickup.landed = true
			pickup.life = INF
			game.world.add_child(pickup)
		1650:
			if not is_instance_valid(pickup) or p.pickup_gun != "":
				problems.append("Dreadferno picked up a street gun")
			elif is_instance_valid(pickup):
				pickup.queue_free()
			p.give_weapon("rocket")
			if p.pickup_gun != "":
				problems.append("Dreadferno was given a street gun")
			p.facing = 1.0
			p.aim_dir = Vector2(cos(deg_to_rad(50.0)), sin(deg_to_rad(50.0)))
			var pose: String = p.breath_pose()
			var level: Vector2 = p.mouth_offset("breath")
			var up: Vector2 = p.mouth_offset(pose)
			print("aim 50 deg -> %s, mouth %s (level %s)" % [pose, up, level])
			if pose != "breath_up2":
				problems.append("Dreadferno's head did not turn to 50 degrees (%s)" % pose)
			if up.y <= level.y + 10.0:
				problems.append("Dreadferno's mouth did not rise when looking up")
			p.aim_dir = Vector2(1.0, 0.0)
			if p.breath_pose() != "breath":
				problems.append("Dreadferno's head is not level when aiming straight ahead")
			p.setup("rustback", "blaster", "", "arc_saber")
			p.melee = "arc_saber"
		# ---- melee assist: a robot a little outside the lane is stepped across to and hit
		1660:
			p.facing = 1.0
			_place("grunt", Vector2(150.0, 48.0), 0.0)
			mark = int(p.position.y)
			p.try_attack()
		1700:
			var moved := absf(p.position.y - mark)
			print("melee assist: stepped %.0f across, robot %s" % [moved, "hit" if dummy.hp < hp_before else "missed"])
			if moved < 10.0:
				problems.append("melee assist did not step across to the robot's lane")
			if dummy.hp >= hp_before:
				problems.append("melee assist: the swing missed a robot just outside the lane")
			p.attacking = false
			p.combo_timer = 0.0
		1710:
			_place("grunt", Vector2(150.0, 200.0), 0.0)
			mark = int(p.position.y)
			p.try_attack()
		1750:
			if dummy.hp < hp_before:
				problems.append("melee hit a robot far outside its lane (lane rule broken)")
			p.attacking = false
			p.combo_timer = 0.0
		1760:
			_place("crawler", Vector2(120.0, 0.0), 0.0)
			p.try_attack()
		1768:
			print("melee tilt at a crawler: %.2f" % p.melee_tilt)
			if p.melee_tilt < 0.1:
				problems.append("the melee weapon did not tilt down towards a crawler")
		1800:
			_clear()
			print("PROBLEMS: ", problems if not problems.is_empty() else "none")
			quit(1 if not problems.is_empty() else 0)
	return false


## No street weapons anywhere in the drop tables; the former ones are in the loot pool.
func _tables() -> void:
	var W = load("res://scripts/weapons.gd")
	for id in ["spread", "rocket"]:
		if not id in W.LOOT:
			problems.append("%s is not in the loot boxes" % id)
	var seen := {}
	for i in 4000:
		seen[W.roll_loot()] = true
	if not seen.has("spread") or not seen.has("rocket"):
		problems.append("loot boxes never gave a Spread Blaster or Rockets in 4000 rolls")
	var E = load("res://scripts/enemy.gd")
	var P = load("res://scripts/prop.gd")
	for table in [E.KINDS, P.KINDS]:
		for k in table:
			for row in table[k].get("drops", []):
				if row[0] in ["spread", "rocket", "pipe"]:
					problems.append("%s still drops a %s" % [k, row[0]])


## Put one enemy, held still, at an offset from the mech (x along, y across the lanes).
func _place(kind: String, offset: Vector2, height: float) -> void:
	_clear()
	var riftborn := kind in ["skitterwing", "spitbloat", "crawler"]
	dummy = load("res://scripts/riftborn.gd" if riftborn else "res://scripts/enemy.gd").new()
	dummy.kind = kind
	game.world.add_child(dummy)
	dummy.position = p.position + offset
	if riftborn:
		dummy.entered = true
		dummy.height = height
	dummy.set_physics_process(false)
	dummy.hp = 50
	hp_before = dummy.hp


func _clear() -> void:
	for e in get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.remove_from_group("enemies")
			e.queue_free()
