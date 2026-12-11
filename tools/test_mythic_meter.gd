extends SceneTree
## Checks the Mythical meter, buying Mythical guns and the one-time gift, on a throwaway
## profile (never the real saves).
##   godot --headless --path . --fixed-fps 60 --quit-after 600 -s tools/test_mythic_meter.gd

var frames := 0
var menu
var problems: Array = []


func _process(_delta: float) -> bool:
	frames += 1
	var profile = root.get_node("Profile")
	var Weapons = load("res://scripts/weapons.gd")
	if frames == 2:
		profile.testing = true
		profile.in_session = true
		var myth: Array = Weapons.mythicals()
		print("mythical guns: ", myth)
		if myth.size() < 2:
			problems.append("expected at least 2 Mythical guns")
		# 1) the meter: every box fills it; box PITY_BOXES is a Mythical the player lacks
		for run in 20:
			profile.data = profile.defaults()
			profile.data.weapons = ["blaster", myth[0]]   # already has one Mythical
			profile.data.loot_boxes = 200
			var got := ""
			var opened := 0
			while got == "" and opened < Weapons.PITY_BOXES:
				var r: Dictionary = profile.open_loot_box()
				opened += 1
				if r.new and not r.melee and Weapons.item(r.weapon).rarity == "Mythical":   # the meter is for Mythical guns
					got = r.weapon
					if r.weapon == myth[0]:
						problems.append("got the Mythical it already had as 'new'")
					if profile.data.mythic_pity != 0 and not profile.missing_mythicals().is_empty():
						problems.append("meter not emptied after a new Mythical")
			if got == "":
				problems.append("no new Mythical after %d boxes" % opened)
		# 2) everything owned: the meter stops and boxes roll as before
		profile.data = profile.defaults()
		profile.data.weapons = ["blaster"] + myth
		profile.data.loot_boxes = 30
		for i in 30:
			profile.open_loot_box()
		if profile.data.mythic_pity != 0 or profile.boxes_to_mythic() != 0:
			problems.append("meter moved with every Mythical owned")
		# 3) buying
		profile.data = profile.defaults()
		var c: Array = Weapons.buy_cost(myth[1])
		if c.is_empty() or not Weapons.buy_cost("blaster").is_empty():
			problems.append("buy costs wrong")
		if profile.buy_gun(myth[1]):
			problems.append("bought with no money")
		profile.data.gold = c[0]
		profile.data.iron = c[1]
		profile.data.titanium = c[2]
		if not profile.buy_gun(myth[1]) or not (myth[1] in profile.data.weapons):
			problems.append("could not buy with exact money")
		if profile.data.gold != 0 or profile.data.iron != 0 or profile.data.titanium != 0:
			problems.append("money not taken")
		if profile.buy_gun(myth[1]):
			problems.append("bought the same gun twice")
		# 4) gift: an old save (no mythic_gift key) gets to pick one it doesn't have
		profile.data = profile.defaults()
		profile.data.weapons = ["blaster", myth[0]]
		var choices: Array = profile.gift_choices()
		print("gift choices: ", choices)
		if myth[0] in choices or choices.is_empty():
			problems.append("gift offers an owned gun or nothing")
		# then the menu shows it
		profile.data.loot_boxes = 3
		profile.data.mythic_pity = 9
		profile.data.daily_last = profile.today()   # no daily reward in the way
		menu = load("res://menu.tscn").instantiate()
		root.add_child(menu)
	elif frames == 10:
		menu._enter_home()
	elif frames == 20:
		if menu.popup == null or _buttons(Weapons.GUNS[profile.gift_choices()[0]].name).is_empty():
			problems.append("no gift pop-up")
		else:
			var gift: String = profile.gift_choices()[0]
			_buttons(Weapons.GUNS[gift].name)[0].pressed.emit()
			if not (gift in profile.data.weapons) or profile.data.primary != gift or not profile.data.mythic_gift:
				problems.append("gift not given")
			if not profile.gift_choices().is_empty():
				problems.append("gift offered again")
	elif frames == 30:
		menu._close_popup()
		menu.show_loot()
	elif frames == 40:
		var found := false
		for l in menu.content.find_children("*", "Label", true, false):
			if "MYTHICAL METER" in l.text:
				found = true
		if not found:
			problems.append("no meter on the loot box screen")
		menu.armoury_pick = Weapons.mythicals()[0]
		menu.show_armoury()
	elif frames == 50:
		print("RESULT: ", "OK" if problems.is_empty() else "PROBLEMS: " + str(problems))
		quit()
	return false


func _buttons(text: String) -> Array:
	var out := []
	for b in root.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree():
			out.append(b)
	return out
