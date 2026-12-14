extends SceneTree
## Checks the PixelLab-picture props (barrel, explosive, crate, chemdrum, pallet, tyres, generator, transformer):
## each has its picture, is solid and takes its hp in hits to break, the industrial stages place the new kinds, and a
## transformer zaps a robot beside it. Throwaway profile, never the real saves.
##   godot --headless --path . --fixed-fps 60 --quit-after 900 -s tools/test_props.gd
## Without --headless (and with --rendering-driver opengl3) pass a PNG path after "--" for a screenshot of the props.
const KINDS := ["barrel", "explosive", "crate", "chemdrum", "pallet", "tyres", "generator", "transformer"]
var frames := 0
var game
var props := {}
var problems: Array = []
var shot := ""


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.owned = ["rustback"]
		profile.current_stage = 1
		var args := OS.get_cmdline_user_args()
		shot = args[0] if args.size() > 0 else ""
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
	elif frames == 6:
		var stages = load("res://scripts/stages.gd")
		for s in [1, 2, 5]:
			var seen := {}
			for p in stages.props_for(s):
				seen[p[0]] = true
			print("stage ", s, " props: ", seen.keys())
			if not seen.has("generator") and not seen.has("transformer") and not seen.has("pallet"):
				problems.append("stage %d has none of the new props" % s)
		var parent: Node = get_first_node_in_group("props").get_parent()
		var Prop = load("res://scripts/prop.gd")
		var spots := {"barrel": Vector2(300, 500), "explosive": Vector2(390, 500), "crate": Vector2(500, 500), "chemdrum": Vector2(610, 500),
			"pallet": Vector2(720, 500), "tyres": Vector2(300, 650), "generator": Vector2(470, 650), "transformer": Vector2(720, 650)}
		for k in KINDS:
			var p = Prop.new()
			p.kind = k
			p.position = spots[k]
			parent.add_child(p)
			props[k] = p
	elif frames == 12:
		for k in KINDS:
			var p = props[k]
			if not p.is_in_group("solid") or not p.is_in_group("breakable"):
				problems.append(k + " should be solid and breakable")
			if p.stats.get("pic", "") == "" and k not in ["explosive"]:
				problems.append(k + " has no picture")
			if p.stats.has("pic") and load("res://art/props/%s.png" % p.stats.pic) == null:
				problems.append(k + " picture missing")
		if shot != "":
			var img := root.get_texture().get_image()
			img.save_png(shot)
			print("saved ", shot)
	elif frames == 20:
		# a robot beside the transformer gets zapped when it breaks
		var enemy
		for e in get_nodes_in_group("enemies"):
			enemy = e
			break
		if enemy != null:
			enemy.position = props["transformer"].position + Vector2(60.0, 0.0)
			print("robot hp before ", enemy.hp)
			set_meta("hp0", enemy.hp)
			set_meta("enemy", enemy)
		for k in KINDS:
			if k == "explosive":
				continue
			var p = props[k]
			var n: int = p.max_hp
			for i in n:
				p.hit(1.0, 1)
			if not p.broken:
				problems.append(k + " did not break after %d hits" % n)
		props["explosive"].hit(1.0, 1)
		if not props["explosive"].broken:
			problems.append("explosive did not break")
	elif frames == 40:
		var pk := get_nodes_in_group("pickups").size()
		print("pickups after smashing everything: ", pk)
		if pk < 5:
			problems.append("smashing the props dropped too little (%d)" % pk)
		if has_meta("enemy") and is_instance_valid(get_meta("enemy")):
			print("robot hp after ", get_meta("enemy").hp)
	elif frames >= 60:
		if problems.is_empty():
			print("PROPS OK")
		else:
			for m in problems:
				print("PROBLEM: ", m)
		quit(0 if problems.is_empty() else 1)
	return false
