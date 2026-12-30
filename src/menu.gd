class_name GameMenu
extends CanvasLayer
## Menu over the paused game: continue, save, load, new mountain, quit.

var main: Node
var box: VBoxContainer
var title: Label
var note: Label


func setup(m: Node, theme: Theme) -> void:
	main = m
	layer = 70
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.04, 0.08, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	mid.theme = theme
	add_child(mid)
	var panel := PanelContainer.new()
	mid.add_child(panel)
	var pad := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + s, 22)
	panel.add_child(pad)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	pad.add_child(box)
	title = Label.new()
	title.add_theme_font_size_override("font_size", 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	note = Label.new()
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)


func _open(head: String, text: String) -> void:
	main.set_speed(0.0)
	visible = true
	title.text = head
	note.text = text
	note.visible = text != ""
	for c in box.get_children():
		if c != title and c != note:
			box.remove_child(c)
			c.queue_free()


func close() -> void:
	visible = false
	main.set_speed(main.last_speed)


func _button(text: String, on_click: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(400, 52)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_click)
	box.add_child(b)


func _load_buttons() -> void:
	for slot in [[SaveGame.MANUAL, "Load game"], [SaveGame.AUTO, "Load autosave"]]:
		var t := SaveGame.when(slot[0])
		if t != "":
			_button("%s   (%s)" % [slot[1], t], _load.bind(slot[0]))


## First screen when there is a saved game.
func show_start() -> void:
	_open("Summit Keep", "")
	_button("Continue   (%s)" % SaveGame.when(SaveGame.newest()), func(): _load(SaveGame.newest()))
	_button("New mountain", main.new_mountain)
	_button("Sound", show_sound.bind(show_start))
	_button("Quit", func(): main.get_tree().quit())


func show_pause(text := "") -> void:
	_open("Summit Keep", text)
	_button("Resume", close)
	_button("Save game   [F5]", func(): show_pause("Game saved" if main.save_game() else "Could not save the game"))
	_load_buttons()
	_button("Sound", show_sound.bind(show_pause))
	_button("New mountain", _ask_new)
	_button("Save and quit", main.save_and_quit)


## Sliders for the volume, `back` is the page to return to.
func show_sound(back: Callable) -> void:
	_open("Sound", "M switches all of it off and on during the game")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	for bus: String in Sound.BUSES:
		var l := Label.new()
		l.text = "Everything" if bus == "Master" else bus
		grid.add_child(l)
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.value = Sound.levels[bus]
		s.custom_minimum_size = Vector2(270, 34)
		s.focus_mode = Control.FOCUS_NONE
		s.scrollable = false
		s.value_changed.connect(func(n: float):
			Sound.set_level(bus, n)
			if bus in ["Master", "Effects"]:
				main.sound.ui("anvil", 0.6))
		s.drag_ended.connect(func(_changed: bool): Sound.store())
		grid.add_child(s)
	_button("Sound is off" if Sound.muted else "Sound is on", func():
		Sound.set_muted(not Sound.muted)
		show_sound(back))
	_button("Back", func():
		Sound.store()
		back.call())


func _ask_new() -> void:
	_open("New mountain?", "Everything since the last save is lost.")
	_button("Start a new mountain", main.new_mountain)
	_button("Back", show_pause)


func show_win() -> void:
	_open("The Summit Keep stands!", "The Fallen king is beaten, the last assault is broken, and golden roofs shine over the valley.\nYour clan has completed its mountain.")
	_button("Keep playing", close)
	_button("New mountain", _ask_new)


func show_defeat() -> void:
	_open("The keep has fallen", "The elves took the summit in wave %d." % main.raid.wave)
	_load_buttons()
	_button("New mountain", main.new_mountain)
	_button("Quit", func(): main.get_tree().quit())


func _load(path: String) -> void:
	if not main.load_game(path):
		note.text = "This saved game cannot be read"
		note.visible = true
