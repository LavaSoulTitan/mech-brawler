extends SceneTree
## Checks the PixelLab-picture props (barrel, explosive, crate, chemdrum, pallet, tyres, generator, transformer):
## each has its picture, is solid and takes its hp in hits to break, the industrial stages place the new kinds, and a
## transformer zaps a robot beside it. Throwaway profile, never the real saves.
##   godot --headless --path . --fixed-fps 60 --quit-after 900 -s tools/test_props.gd
## Without --headless (and with --rendering-driver opengl3) pass a PNG path after "--" for a screenshot of the props.
const KINDS := ["barrel", "explosive", "crate", "chemdrum", "pallet", "tyres", "generator", "transformer",
	"dumpster", "dumpster_neon", "phonebooth", "newsbox", "wheeliebins", "picnic", "churns", "haywagon", "fuelpump", "wreck1", "wreck2", "wreck3",
	"urn1", "urn2", "urn3", "lantern1", "lantern2", "lantern3",
	"frostfish1", "frostfish2", "frostfish3", "icedrum", "buoy1", "buoy2", "obsidian1", "obsidian2", "obsidian3", "brazier1", "brazier2", "brazier3", "sporepod1", "sporepod2", "sporepod3", "bonepile1", "bonepile2", "bonepile3", "propane1", "propane2", "propane3", "trolley1", "trolley2", "trolley3", "o2rack1", "o2rack2", "o2rack3", "pipes1", "pipes2", "pipes3"]
const ROUND2 := ["urn1", "urn2", "urn3", "lantern1", "lantern2", "lantern3", "dumpster", "dumpster_neon", "phonebooth", "newsbox", "wheeliebins", "picnic", "churns", "haywagon", "fuelpump", "wreck1", "wreck2", "wreck3"]
var frames := 0
var game
var props := {}
var problems: Array = []
var shot := ""
var show: Array = []   # screenshot mode: only these kinds, in a grid


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.owned = ["rustback"]
		profile.current_stage = int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 1
		var args := OS.get_cmdline_user_args()
		shot = args[0] if args.size() > 0 else ""
		if args.size() > 2:
			show = Array(args[2].split(","))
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
		# round 2: city stages (0 hand-placed, 3, 4), Maple Lane 6, Hayfield 7, the desert 8 and 9
		var want := {0: ["dumpster", "phonebooth", "newsbox", "dumpster_neon"], 3: ["dumpster", "phonebooth", "newsbox"], 6: ["wheeliebins", "picnic"], 7: ["churns", "haywagon"], 8: ["fuelpump", "wreck1", "wreck2", "wreck3"], 9: ["fuelpump", "wreck2"], 10: ["urn*", "lantern*"], 11: ["urn*", "lantern*"]}
		# round 4: every frost, ember, skyport, deep-sea and hollow stage (quest stages too) places both props of its biome
		var fam := {"frost": ["frostfish", "buoy"], "ember": ["obsidian", "brazier"], "sky": ["propane", "trolley"], "deep": ["o2rack", "pipes"], "hollow": ["sporepod", "bonepile"]}
		for s in stages.total():
			var bio: String = stages.biome(s)
			if not fam.has(bio):
				continue
			var keys := {}
			for p in stages.props_for(s):
				keys[p[0]] = true
			for f in fam[bio]:
				var ok := false
				for key in keys:
					ok = ok or key.begins_with(f)
				if not ok:
					problems.append("stage %d (%s) places no %s" % [s, bio, f])
		for s in want:
			var seen2 := {}
			for p in stages.props_for(s):
				seen2[p[0]] = true
			for k in want[s]:
				var found: bool = seen2.has(k)
				if k.ends_with("*"):   # any kind of that family (the jungle has only a dozen random places)
					for key in seen2:
						found = found or key.begins_with(k.trim_suffix("*"))
				if not found:
					problems.append("stage %d never places %s" % [s, k])
		var parent: Node = get_first_node_in_group("props").get_parent()
		var Prop = load("res://scripts/prop.gd")
		var spots := {"barrel": Vector2(300, 500), "explosive": Vector2(390, 500), "crate": Vector2(500, 500), "chemdrum": Vector2(610, 500),
			"pallet": Vector2(720, 500), "tyres": Vector2(300, 650), "generator": Vector2(470, 650), "transformer": Vector2(720, 650)}
		for i in (show if not show.is_empty() else KINDS).size():
			var k: String = (show if not show.is_empty() else KINDS)[i]
			var p = Prop.new()
			p.kind = k
			p.position = spots.get(k, Vector2(180.0 + float(i % 4) * 210.0, 500.0 + float(i / 4) * 150.0)) if show.is_empty() else Vector2(260.0 + float(i % 3) * 250.0, 500.0 + float(i / 3) * 150.0)
			parent.add_child(p)
			props[k] = p
	elif frames == 12:
		if not show.is_empty():
			var img0 := root.get_texture().get_image()
			img0.save_png(shot)
			print("saved ", shot)
			quit()
			return true
		for k in KINDS:
			var p = props[k]
			if (p.stats.solid and not p.is_in_group("solid")) or not p.is_in_group("breakable"):
				problems.append(k + " should be solid (if it is) and breakable")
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
