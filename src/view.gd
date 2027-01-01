class_name View
extends RefCounted
## Full screen or window. A finished game starts on the full screen, one run from the project in a window.

const LEAST := Vector2i(960, 540)
const ROOM := 0.85  ## part of the desktop that a window takes if it would be too large otherwise

static var full := false


static func setup() -> void:
	var f := ConfigFile.new()
	f.load(Sound.SETTINGS)
	full = bool(f.get_value("look", "full_screen", OS.has_feature("template") and not web()))
	if DisplayServer.get_name() == "headless":
		return
	var w := (Engine.get_main_loop() as SceneTree).root
	if web():  # the page has the size, and only a click or a key may fill the screen
		full = _is_full(w)
		return
	w.min_size = LEAST
	if full != _is_full(w):  # a new mountain comes by here, too
		_apply(w)
	elif not full and OS.has_feature("template"):
		_fit(w)


static func set_full(on: bool) -> void:
	full = on
	if Fold.remember:
		var f := ConfigFile.new()
		f.load(Sound.SETTINGS)
		f.set_value("look", "full_screen", on)
		f.save(Sound.SETTINGS)
	if DisplayServer.get_name() != "headless":
		_apply((Engine.get_main_loop() as SceneTree).root)


## In a browser the player can also leave the full screen without the game: ask the window, not the setting.
static func toggle() -> void:
	set_full(not (_is_full((Engine.get_main_loop() as SceneTree).root) if web() else full))


## The game runs on a page in a browser.
static func web() -> bool:
	return OS.has_feature("web")


static func _is_full(w: Window) -> bool:
	return w.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]


static func _apply(w: Window) -> void:
	w.mode = Window.MODE_FULLSCREEN if full else Window.MODE_WINDOWED
	if not full:
		_fit(w)


## The title bar must stay on the desktop, or the window can neither be moved nor closed.
static func _fit(w: Window) -> void:
	if web() or w.mode != Window.MODE_WINDOWED:
		return
	var desk := DisplayServer.screen_get_usable_rect(w.current_screen)
	var frame := w.get_size_with_decorations() - w.size
	if w.size.x + frame.x <= desk.size.x and w.size.y + frame.y <= desk.size.y:
		return
	var tall := minf(desk.size.y, desk.size.x * 9.0 / 16.0) * ROOM
	w.size = Vector2i(roundi(tall * 16.0 / 9.0), roundi(tall))
	w.position = desk.position + (desk.size - w.size) / 2
