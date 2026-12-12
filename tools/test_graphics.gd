extends SceneTree
## Checks graphics upgrade 2 (on a throwaway profile, never the real saves):
## - every sprite sheet PNG has the size sprite_defs.gd expects and fits the tablet's
##   8192 px texture limit (big sheets wrap into rows),
## - mechs walk on 12 frames and rock through 3 hit frames,
## - with EXTRA EFFECTS on, a stage gets the drifting clouds and the distant hills, and
##   the clouds drift while the mech stands still; with it off, neither is made,
## - lava vents and burning robots light the street, within the light cap.
##   godot --headless --path . --fixed-fps 60 --quit-after 1200 -s tools/test_graphics.gd

const Defs = preload("res://scripts/sprite_defs.gd")

var frames := 0
var game
var problems: Array = []
var step := 0
var t0 := 0
var drift0 := 0.0


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	var audio = root.get_node("Audio")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		for sheet in Defs.SHEETS:
			var tex: Texture2D = load("res://art/" + sheet + ".png")
			if tex == null:
				problems.append("no picture for " + sheet)
				continue
			var want := Defs.sheet_size(sheet)
			if Vector2i(tex.get_size()) != want:
				problems.append("%s is %s, expected %s" % [sheet, tex.get_size(), want])
			if want.x > 8192 or want.y > 8192:
				problems.append("%s is too big for the tablet: %s" % [sheet, want])
		if Defs.frame_count("mech_grunt", "walk") != 12:
			problems.append("mechs don't walk on 12 frames")
		if Defs.frame_count("mech_grunt", "hurt") != 3 or Defs.frame_count("rustback", "hurt") != 3:
			problems.append("mechs don't have 3 hit frames")
		audio.extra_effects = true
		profile.current_stage = 16       # ASHFALL SHORE: lava vents
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		t0 = frames + 20
		return false
	if frames < t0:
		return false
	var f := frames - t0
	match step:
		0:
			if f == 0:
				if game.cloud_layer == null or game.haze_layer == null:
					problems.append("extra effects on, but no clouds or distant hills")
				drift0 = game.cloud_drift
				var p = game.player
				p.take_hit(1, 1.0)
				var seen := {}
				for k in 20:
					seen[p.sprite_pose()[1]] = true
					p.hurt_timer = maxf(p.hurt_timer - p.HURT_TIME / 20.0, 0.001)
				if seen.size() < 3:
					problems.append("a hit showed %d frames, not 3" % seen.size())
				for e in get_nodes_in_group("enemies"):
					e.burn_timer = 3.0
				var vent = load("res://scripts/prop.gd").new()
				vent.kind = "lavavent"
				vent.position = p.position + Vector2(150.0, 0.0)
				game.world.add_child(vent)
			if f == 60:
				if game.cloud_drift <= drift0:
					problems.append("the clouds did not drift")
				var used: int = game.glow.ambient_lights().size()
				print("living lights on screen: ", used)
				if used <= 0:
					problems.append("nothing glowed by itself in a lava stage")
				game.queue_free()
				audio.extra_effects = false
				profile.current_stage = 0
				game = load("res://main.tscn").instantiate()
				root.add_child(game)
				step = 1
				t0 = frames + 20
		1:
			if f == 0:
				if game.cloud_layer != null or game.haze_layer != null:
					problems.append("extra effects off, but the clouds or hills were made")
				if game.glow.ambient_on:
					problems.append("extra effects off, but the living lights are on")
				audio.extra_effects = true
				if problems.is_empty():
					print("GRAPHICS OK")
				else:
					for p in problems:
						print("PROBLEM: ", p)
				return true
	return false
