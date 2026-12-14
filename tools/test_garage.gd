extends SceneTree
## godot --headless --path . --fixed-fps 60 --quit-after 300 -s tools/test_garage.gd
var _n := 0
func _process(_d: float) -> bool:
	_n += 1
	if _n == 3:
		var p = root.get_node("Profile")
		p.testing = true
		var msg: String = p.redeem_code("garage")
		print(msg)
		var all := true
		for id in load("res://scripts/mechs.gd").MECHS:
			if not p.owns(id):
				all = false
				print("missing ", id)
		print("GARAGE ", "PASS" if all else "FAIL", " owned ", p.data.owned.size())
		print(p.redeem_code("GARAGE"))
		quit()
	return false
