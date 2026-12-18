extends Node
## Autoload "Pad": game controller support (an Xbox controller over Bluetooth or USB,
## or any gamepad Godot knows) for menus and pop-ups. In a stage the controller
## drives the mech through the input actions made in main.setup_input_actions().
##
## How the menus work with a controller:
## - The first controller press highlights a button (it does not press it yet).
## - D-pad or left stick moves the highlight, A presses, B goes back (or closes a
##   pop-up), START also closes a pop-up (like RESUME on the pause screen).
## - While a pop-up is open, the highlight stays inside it.
## - Touching the screen or using the mouse hides the highlight again, and the
##   on-screen touch controls come back (touch_controls.gd checks using_pad).
##
## A pop-up made with Ui.panel() is in group "pad_scope". Buttons whose meta
## "pad_back" is true are what B presses (Ui.button sets it for BACK, OK, DONE...).

var grace_ms := 600     # a new pop-up ignores the controller this long (no accidental presses)

var using_pad := false          # true after controller input, false after touch / mouse
var _last_focus: Control = null
var _check_t := 0.0

## Controllers in the order they were switched on, first first (user, 2026-12-17: the
## first controller connected is always player 1). Ones already on when the game starts
## come in the order the device lists them. A controller that switches off keeps its place,
## so a pad that sleeps and wakes up (same number) is still first.
var order: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	var now := Input.get_connected_joypads()
	now.sort()
	order = now
	Input.joy_connection_changed.connect(_on_joy_connection)


func _on_joy_connection(device: int, connected: bool) -> void:
	if connected and not (device in order):
		order.append(device)


## Where a controller comes in the switch-on order (0 = first).
func rank(device: int) -> int:
	var i := order.find(device)
	return i if i >= 0 else order.size() + device


## The given controllers (default: the connected ones), first switched on first.
func in_order(pads: Array = Input.get_connected_joypads()) -> Array:
	var out := pads.duplicate()
	out.sort_custom(func(a, b): return rank(a) < rank(b))
	return out


func _input(event: InputEvent) -> void:
	# A tap or click hides the controller highlight, but only once the finger lifts: taking the
	# focus away while a button is still held down cancels that button press.
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		using_pad = false
		if not event.pressed:
			_drop_focus.call_deferred()
		return
	var pad_press: bool = event is InputEventJoypadButton and event.pressed
	var pad_tilt: bool = event is InputEventJoypadMotion and absf(event.axis_value) > 0.5 \
		and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]
	if not (pad_press or pad_tilt or event is InputEventJoypadMotion):
		return
	if pad_press or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		using_pad = true
	var scope := _scope()
	if scope == null or not (pad_press or pad_tilt):
		return
	if scope.has_meta("born") and Time.get_ticks_msec() - int(scope.get_meta("born")) < grace_ms:
		get_viewport().set_input_as_handled()
		return
	# B goes back; START closes a pop-up (RESUME on the pause screen)
	if pad_press and (event.button_index == JOY_BUTTON_B \
			or (event.button_index == JOY_BUTTON_START and scope.is_in_group("pad_scope"))):
		var back := _back_button(scope)
		if back != null:
			back.pressed.emit()
			get_viewport().set_input_as_handled()
			return
	var owner := get_viewport().gui_get_focus_owner()
	if owner == null or not owner.is_visible_in_tree() or not scope.is_ancestor_of(owner):
		# first press: just show the highlight
		var first := _first_button(scope)
		if first != null:
			first.grab_focus()
			get_viewport().set_input_as_handled()


## The part of the screen the highlight may move in: the newest open pop-up, or the whole scene.
func _scope() -> Node:
	var best: Node = null
	for n in get_tree().get_nodes_in_group("pad_scope"):
		if n.is_queued_for_deletion() or not n.is_inside_tree() or not n.is_visible_in_tree():
			continue
		best = n
	if best == null:
		best = get_tree().current_scene
	return best


func _buttons(node: Node, out: Array) -> void:
	for c in node.get_children():
		if c is Control and not c.is_visible_in_tree():
			continue
		if c.is_queued_for_deletion():
			continue
		if c is BaseButton and not c.disabled and c.focus_mode != Control.FOCUS_NONE:
			out.append(c)
		_buttons(c, out)


## The button to highlight first. In a pop-up: its first button (RESUME, NO KEEP IT...).
## On a menu screen: the first one that is not BACK.
func _first_button(scope: Node) -> Control:
	var all := []
	_buttons(scope, all)
	for b in all:
		if b.get_meta("pad_first", false):
			return b
	for b in all:
		if scope.is_in_group("pad_scope") or not b.get_meta("pad_back", false):
			return b
	return all[0] if not all.is_empty() else null


## While playing with a controller, a new screen or pop-up gets its highlight by
## itself. Only menus and pop-ups are searched (never the busy stage scene).

func _process(delta: float) -> void:
	_check_t -= delta
	if not using_pad or _check_t > 0.0:
		return
	_check_t = 0.1
	var scope := _scope()
	if scope == null or not (scope.is_in_group("pad_scope") or scope.is_in_group("pad_menu")):
		return
	if scope.has_meta("born") and Time.get_ticks_msec() - int(scope.get_meta("born")) < grace_ms:
		return
	var owner := get_viewport().gui_get_focus_owner()
	if owner != null and owner.is_visible_in_tree() and scope.is_ancestor_of(owner):
		return
	var first := _first_button(scope)
	if first != null:
		first.grab_focus()


func _back_button(scope: Node) -> BaseButton:
	var all := []
	_buttons(scope, all)
	for b in all:
		if b.get_meta("pad_back", false):
			return b
	return null


## Keep the highlight inside an open pop-up (the D-pad could otherwise wander onto
## the dimmed buttons behind it).
func _on_focus_changed(c: Control) -> void:
	var scope := _scope()
	if scope != null and scope.is_in_group("pad_scope") and not scope.is_ancestor_of(c) \
			and is_instance_valid(_last_focus) and scope.is_ancestor_of(_last_focus):
		_last_focus.grab_focus.call_deferred()
		return
	_last_focus = c


## After a tap or click, hide the highlight (keep it in a text box so typing works).
func _drop_focus() -> void:
	var owner := get_viewport().gui_get_focus_owner()
	if owner != null and not (owner is LineEdit):
		get_viewport().gui_release_focus()
