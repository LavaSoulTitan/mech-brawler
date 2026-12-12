extends SceneTree
## Checks the WORLD MAP (the PLAY screen) and the story scenes on a throwaway profile
## (never the real saves): a new save sees the intro once; picking a pin fills in the
## info bar; a second tap plays; locked and COMING SOON pins can't be played; a save
## that has cleared the Lost Temple sees "The Rift Opens" once; old saves load fine.
##   godot --headless --path . --fixed-fps 60 --quit-after 900 -s tools/test_world_map.gd
## Without --headless (and with --rendering-driver opengl3) it also saves screenshots:
## pass a folder after "--", e.g.  -- C:/temp/shots

var frames := 0
var menu
var shots := ""
var problems: Array = []
var played := -1
var drag_from := 0.0
var shot_queue: Array = []


func _process(_delta: float) -> bool:
	frames += 1
	_take_shots()
	var profile = root.get_node("Profile")
	if frames == 2:
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.daily_last = profile.today()   # no daily reward pop-up
		profile.in_session = true
		var args := OS.get_cmdline_user_args()
		shots = args[0] if args.size() > 0 else ""
		menu = load("res://menu.tscn").instantiate()
		root.add_child(menu)
	elif frames == 6:
		menu.show_stages()
	elif frames == 12:
		var story = _story()
		print("intro shown on a new save: ", story != null, "  seen: ", profile.data.story_seen)
		if story == null or not ("intro" in profile.data.story_seen):
			problems.append("the intro did not show on a new save")
		_shot("story_intro")
	elif frames == 14:
		var story = _story()
		if story != null:
			for k in 3:
				story._next()
			_shot("story_intro_4")
			story._next()   # the last page closes it
	elif frames == 18:
		if _story() != null:
			problems.append("the intro did not close after its last page")
		_shot("map_new_save")
		var mv = menu.map_view
		print("pins: ", mv.pins.size(), "  picked: ", menu.map_pick, "  title: ", menu.map_info.title.text)
		if mv.pins.size() != 12 + 1 + 15 + 1:
			problems.append("expected 29 pins (12 stages, secret, 15 coming soon, the Evolution Chamber), got %d" % mv.pins.size())
		if menu.map_pick != 0 or menu.map_info.play.disabled:
			problems.append("a new save should start on stage 1, ready to play")
		# a locked stage and a COMING SOON pin can't be played
		mv._tap(5)
		if menu.map_pick != 5 or not menu.map_info.play.disabled:
			problems.append("stage 6 should be picked but locked")
		mv._tap(5)
		mv._tap("r4_0")
		print("coming soon: ", menu.map_info.title.text, " / ", menu.map_info.story.text)
		if not menu.map_info.play.disabled:
			problems.append("a COMING SOON pin can be played")
		mv._tap("secret")
		if not menu.map_info.play.disabled:
			problems.append("the secret stage can be played before it is opened")
		mv.play.connect(func(i): played = i)
		menu.map_view.play.disconnect(menu._play)   # don't really start the stage
		mv._tap(0)
		mv._tap(0)
		if played != 0:
			problems.append("tapping stage 1 twice did not play it")
	elif frames == 22:
		# leave and come back: the intro is not shown again
		menu.show_home()
	elif frames == 24:
		menu.show_stages()
	elif frames == 28:
		if _story() != null:
			problems.append("the intro showed a second time")
		# a save that has cleared all 12 stages (as if from before the map existed)
		menu.show_home()
		var d: Dictionary = profile.data
		d.stages_cleared = range(12)
		d.stages_unlocked = 13
		d.stars = [7, 7, 3, 1, 7, 3, 1, 1, 7, 3, 1, 7]
		d.secret_open = true
		d.story_seen = []
	elif frames == 30:
		menu.show_stages()
	elif frames == 36:
		var story = _story()
		print("story pages for an old finished save: ", story.pages.size() if story != null else 0)
		if story == null or story.pages.size() != 9:   # intro 4 + The Rift Opens 5 (the last page meets Dreadferno)
			problems.append("an old finished save should see the intro and The Rift Opens")
		if story != null:
			for k in 6:
				story._next()
			_shot("story_kaiju")
	elif frames == 40:
		var story = _story()
		if story != null:
			story._next()
			_shot("story_world")
	elif frames == 43:
		if _story() != null:
			_story()._finish()
	elif frames == 46:
		var mv = menu.map_view
		print("picked on a finished save: ", menu.map_pick, "  ", menu.map_info.title.text)
		if menu.map_pick != 11:
			problems.append("a finished save should start on stage 12")
		mv._tap("secret")
		if menu.map_info.play.disabled:
			problems.append("the opened secret stage can't be played")
		mv.show_pin(0, true)
		_shot("map_finished_left")
	elif frames == 49:
		menu.map_view.show_pin("r8_2", true)
		_shot("map_finished_right")
	elif frames == 52:
		# dragging pans the map
		var mv = menu.map_view
		mv.show_pin(0, true)
		drag_from = mv.scroll
		var at: Vector2 = mv.get_global_rect().get_center()
		_mouse(at, true)
		for k in 6:
			var m := InputEventMouseMotion.new()
			m.position = _win(at - Vector2(40.0 * (k + 1), 0.0))
			Input.parse_input_event(m)
		_mouse(at - Vector2(240, 0), false)
	elif frames == 55:
		var mv = menu.map_view
		var before := drag_from
		print("drag: scroll %.0f -> %.0f  (map %s, max %.0f, groups %d)" % [before, mv.scroll, mv.size, mv._max_scroll(), get_nodes_in_group("pad_scope").size()])
		if mv.scroll <= before + 100.0:
			problems.append("dragging did not pan the map")
	elif frames == 58:
		print("PROBLEMS: ", problems if not problems.is_empty() else "none")
		quit(1 if not problems.is_empty() else 0)
	return false


func _story():
	for c in menu.get_children():
		if c.get_script() == load("res://scripts/story.gd") and not c.is_queued_for_deletion():
			return c
	return null


func _mouse(at: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = _win(at)
	e.pressed = pressed
	Input.parse_input_event(e)


func _shot(name: String) -> void:
	shot_queue.append([frames + 2, name])   # taken once the screen has redrawn


func _take_shots() -> void:
	for s in shot_queue.duplicate():
		if frames >= s[0]:
			shot_queue.erase(s)
			if shots != "" and DisplayServer.get_name() != "headless":
				root.get_texture().get_image().save_png(shots.path_join(s[1] + ".png"))


## Injected mouse events are in window pixels (a headless window is scaled).
func _win(at: Vector2) -> Vector2:
	return root.get_final_transform() * at
