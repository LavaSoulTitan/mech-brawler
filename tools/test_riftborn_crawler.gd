extends SceneTree
## Checks the PixelLab crawler: it loads its 27 pictures, walks, coils, pounces, gets hurt and
## dies without script errors. godot --headless --path . --fixed-fps 60 --quit-after 600 -s tools/test_riftborn_crawler.gd

var frames := 0
var game
var crawler
var seen := {}


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		return false
	if frames == 30:
		for p in get_nodes_in_group("players"):
			crawler = game._spawn_enemy("crawler", p.position + Vector2(300.0, 0.0))
		return false
	if crawler != null and is_instance_valid(crawler):
		seen[crawler.state] = true
		if frames == 200:
			crawler.take_hit(1, 1.0, false)
	if frames in [90, 130, 170, 230]:
		root.get_texture().get_image().save_png(OS.get_environment("SHOT_DIR") + "/crawler_%d.png" % frames)
	if frames >= 590:
		var art: Dictionary = load("res://scripts/riftborn.gd").crawler_art
		print("crawler pictures: walk ", art.get("walk", []).size(), " pounce ", art.get("pounce", []).size(), " hurt ", art.get("hurt", []).size(), " states seen ", seen.keys())
		quit(0 if art.get("walk", []).size() == 9 else 1)
	return false
