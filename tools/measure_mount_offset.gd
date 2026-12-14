extends SceneTree
## How much higher or lower a restyled mech's head/hull top is than Rustback's in idle frame 0, where the shoulder
## cannon rides. Prints the sprite_defs "mount_off" (game units, y up) that puts the cannon on this mech's own
## head height. Run: godot --headless --path . --quit-after 300 -s tools/measure_mount_offset.gd
const Defs := preload("res://scripts/sprite_defs.gd")

func _top(sheet: String) -> int:
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://art/%s.png" % sheet))
	var d: Dictionary = Defs.SHEETS[sheet]
	var at: Vector2i = Defs.frame_pos(sheet, 0)
	var gp: Vector2 = d.gun_pivot
	var cx := int(gp.x / 2.0) + int(d.ox)
	var best := 9999
	for x in range(cx - 14, cx + 15):
		for y in int(d.h):
			if img.get_pixel(at.x + x, at.y + y).a > 0.5:
				best = mini(best, y)
				break
	return best

func _initialize() -> void:
	var rust := _top("rustback")
	print("rustback top y ", rust)
	for id in ["mech_grunt", "mech_stormcaller", "mech_viper", "mech_ironclad", "mech_phoenix", "mech_specter", "mech_inferno", "mech_sparrow"]:
		var t := _top(id)
		print(id, " top y ", t, " -> mount_off Vector2(0.0, ", -(t - rust) * 2.0, ")")
	quit()
