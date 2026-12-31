class_name GameMenu
extends CanvasLayer
## Menu over the paused game: title, continue, save, load, new mountain, quit, and the pages of the bosses.

const PAGES := "res://art/pages/"
const PICTURE := 460.0  ## side of the picture of a boss
const TITLE_WAY := 0.40  ## the menu of the title stands in this left part of the screen
const TITLE_DOWN := 0.34  ## and below this, under the name carved in the picture
const CAREFUL := 0.5  ## seconds before a page that opened by itself can be closed

var main: Node
var box: VBoxContainer
var title: Label
var note: Label
var mid: CenterContainer
var shade: ColorRect
var scene: TextureRect  ## picture of the title
var on_title := false
var ready_at := 0  ## ms, no closing before
var pages_shown := 0  ## counts them, so that the controller notices a new one
var leave := Callable()  ## what a step back does here
var again := Callable()  ## shows this page anew, if it depends on the device in use


func setup(m: Node, theme: Theme) -> void:
	main = m
	layer = 70
	visible = false
	scene = TextureRect.new()
	scene.texture = picture("title")
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scene)
	shade = ColorRect.new()
	shade.color = Color(0.08, 0.04, 0.08, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	mid = CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	mid.theme = theme
	add_child(mid)
	Bounce.door(mid)
	Bounce.door(shade, Vector2(0.5, 0.5), 1.0)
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


## A picture that is easy to replace: png, webp or jpg with this name in art/pages.
static func picture(name: String) -> Texture2D:
	for end in ["png", "webp", "jpg"]:
		if ResourceLoader.exists(PAGES + name + "." + end):
			return load(PAGES + name + "." + end)
	return null


## `to` is where a step back leads.
func _open(head: String, text: String, to := Callable()) -> void:
	if visible:
		Bounce.come(mid, 0.97)  # only turns a page
	pages_shown += 1
	leave = to
	again = Callable()
	main.set_speed(0.0)
	visible = true
	ready_at = 0
	scene.visible = on_title
	shade.visible = not on_title
	mid.anchor_right = TITLE_WAY if on_title else 1.0
	mid.anchor_top = TITLE_DOWN if on_title else 0.0
	title.visible = true
	title.text = head
	note.text = text
	note.visible = text != ""
	for c in box.get_children():
		if c != title and c != note:
			box.remove_child(c)
			c.queue_free()


func close() -> void:
	if Time.get_ticks_msec() < ready_at:
		return
	visible = false
	main.set_speed(main.last_speed)


func back() -> void:
	if leave.is_valid():
		leave.call()


func _button(text: String, on_click: Callable) -> Button:
	var b := Button.new()
	Keys.bind(b, "text", text)
	b.custom_minimum_size = Vector2(400, 52)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_click)
	box.add_child(b)
	return b


func _load_buttons() -> void:
	for slot in [[SaveGame.MANUAL, "Load game"], [SaveGame.AUTO, "Load autosave"]]:
		var t := SaveGame.when(slot[0])
		if t != "":
			_button("%s   (%s)" % [slot[1], t], _load.bind(slot[0]))


## First screen of the game.
func show_start() -> void:
	on_title = true
	_open("Summit Keep", "")
	title.visible = not ResourceLoader.exists(PAGES + "title.png")  # the placeholder does not show the name
	if SaveGame.newest() != "":
		_button("Continue   (%s)" % SaveGame.when(SaveGame.newest()), func(): _load(SaveGame.newest()))
	_button("New mountain", main.new_mountain)
	_button("Settings", show_settings.bind(show_start))
	_button("Controls", show_controls.bind(show_start))
	_button("Quit", func(): main.get_tree().quit())


func show_pause(text := "") -> void:
	_open("Summit Keep", text, close)
	_button("Resume", close)
	_button("Save game   {save}", func(): show_pause("Game saved" if main.save_game() else "Could not save the game"))
	_load_buttons()
	_button("Settings", show_settings.bind(show_pause))
	_button("Controls", show_controls.bind(show_pause))
	_button("New mountain", _ask_new)
	_button("Save and quit", main.save_and_quit)


## Sliders for the volume, and less motion. `to` is the page to return to.
func show_settings(to: Callable) -> void:
	var done := func():
		Sound.store()
		to.call()
	_open("Settings", "", done)
	Keys.bind(note, "text", "{mute}")
	note.visible = true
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
		show_settings(to))
	var less := _button("Less motion: on" if Bounce.calm else "Less motion: off", func():
		Bounce.set_calm(not Bounce.calm)
		show_settings(to))
	less.tooltip_text = "Boxes and buttons stand still, the view does not shake, no gold flies,\nand damage numbers only rise."
	_button("Back", done)


## What every key does, or every button of the controller, whichever is in use.
func show_controls(to: Callable) -> void:
	_open("Controls", "", to)
	again = show_controls.bind(to)
	mid.anchor_right = 1.0  # too large for the corner below the title
	mid.anchor_top = 0.0
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 5)
	box.add_child(grid)
	for line: Array in Keys.LIST:
		var key: String = line[int(Keys.pad)]
		if key == "":
			continue
		var l := Label.new()
		l.text = key
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if Keys.pad:
			l.add_theme_font_size_override("font_size", 28)
		grid.add_child(l)
		var what := Label.new()
		what.text = line[2]
		grid.add_child(what)
	_button("Back", to)


func _ask_new() -> void:
	_open("New mountain?", "Everything since the last save is lost.", show_pause)
	_button("Start a new mountain", main.new_mountain)
	_button("Back", show_pause)


## A boss speaks to the player. `facts` is for the player's own use, `icon` belongs to it.
func show_boss(kind: String, head: String, words: String, facts: String, answer: String, icon: Texture2D = null) -> void:
	_open(head, "", close)
	ready_at = Time.get_ticks_msec() + int(CAREFUL * 1000)
	_boss_row(kind, words, facts, icon)
	_button(answer, close)


func _boss_row(kind: String, words: String, facts: String, icon: Texture2D = null) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	box.add_child(row)
	var frame := PanelContainer.new()
	var edge := StyleBoxFlat.new()
	edge.bg_color = Color("3a2418")
	edge.set_corner_radius_all(6)
	edge.set_content_margin_all(7)
	frame.add_theme_stylebox_override("panel", edge)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(frame)
	var pic := TextureRect.new()
	pic.texture = picture("boss_" + kind)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.custom_minimum_size = Vector2(PICTURE, PICTURE)
	frame.add_child(pic)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 24)
	row.add_child(col)
	_text(col, "\u201c%s\u201d" % words.replace("\n", " "), 27)
	if facts == "":
		return
	col.add_child(HSeparator.new())
	var under := HBoxContainer.new()
	under.add_theme_constant_override("separation", 16)
	col.add_child(under)
	if icon:
		var i := TextureRect.new()
		i.texture = icon
		i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		i.custom_minimum_size = Vector2(110, 90)
		under.add_child(i)
	_text(under, facts, 20).size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _text(to: Control, words: String, size: int) -> Label:
	var l := Label.new()
	l.text = words
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 440.0 if to is HBoxContainer else 580.0
	l.add_theme_font_size_override("font_size", size)
	to.add_child(l)
	return l


func show_win() -> void:
	_open("The Summit Keep stands!", "The Fallen king is beaten, the last assault is broken, and golden roofs shine over the valley.\nYour clan has completed its mountain.", close)
	_boss_row("king", BossTalk.WORDS["king"]["falls"], "")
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
