extends Node
## Autoload "Display": full screen on the PC.
## The exported Windows game starts full screen at the monitor's own resolution
## (4K on a 4K screen). The game is designed at 1280 x 720 and scaled up, so the
## menus and HUD stay sharp and the pixel-art world just gets bigger pixels.
## F11 or Alt+Enter switches between full screen and a window (any PC build,
## also when testing with F5 in the editor, which starts in a window).
## The tablet is always full screen, so none of this runs there.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("pc") and OS.has_feature("template") and not _windowed_asked():
		set_fullscreen(true)


## `--windowed` on the command line keeps the exported game in a window.
func _windowed_asked() -> bool:
	return "--windowed" in OS.get_cmdline_args() or "--windowed" in OS.get_cmdline_user_args()


func set_fullscreen(on: bool) -> void:
	if on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func is_fullscreen() -> bool:
	var m := DisplayServer.window_get_mode()
	return m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_FULLSCREEN


func _input(event: InputEvent) -> void:
	if not OS.has_feature("pc") or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
		set_fullscreen(not is_fullscreen())
		get_viewport().set_input_as_handled()
