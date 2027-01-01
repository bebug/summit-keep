class_name GameMenu
extends CanvasLayer
## Menu over the paused game: title, continue, save, load, new mountain, quit, and the pages of the bosses.

const PAGES := "res://art/pages/"
const PICTURE := 460.0  ## side of the picture of a boss
## Where the eyes are in the pictures of the bosses, in parts of the picture. Of the rider, not of her eagle.
const EYES := {"bulwark": [Vector2(0.417, 0.320), Vector2(0.487, 0.300)], "rider": [Vector2(0.503, 0.351), Vector2(0.567, 0.349)],
	"witch": [Vector2(0.455, 0.402), Vector2(0.519, 0.394)], "king": [Vector2(0.478, 0.313), Vector2(0.533, 0.314)]}
const CROSS_OUT := 1.6  ## seconds until a beaten boss is grey and crossed out
const TITLE_SKY := 0.335  ## middle of the open sky between the clouds, in parts of the picture. Name and menu stand there
const TITLE_KEEP := 0.88  ## in a narrow window this part of the picture stays in view: the castle
const TITLE_TOP := 0.25  ## of what has to go in a low window, so much is cut off above
const NAME_WIDE := 0.41  ## width of the name, in parts of the picture
const TITLE_ROOM := 490.0  ## height the menu needs
const TITLE_GAP := 26.0  ## around the name
const CAREFUL := 0.5  ## seconds before a page that opened by itself can be closed

var main: Node
var box: VBoxContainer
var title: Label
var note: Label
var mid: CenterContainer
var shade: ColorRect
var scene: TextureRect  ## picture of the title
var name_pic: TextureRect  ## the name of the game, cut out by tools/cut_logo.py
var corner := false  ## the page stands under the name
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
	scene.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(scene)
	name_pic = TextureRect.new()
	name_pic.texture = load("res://art/logo/logo.png")
	name_pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	name_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(name_pic)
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
	get_viewport().size_changed.connect(_seat)


## Fits the picture of the title to the window. It fills it, and what has to go is cut off so that the sky
## on the left and the castle stay in view. Name and menu stand in the sky, one above the other.
## The window is never smaller than 1920x1080 units, so there is always room for both.
func _seat() -> void:
	var room := get_viewport().get_visible_rect().size
	var whole := scene.texture.get_size() if scene.texture else room
	scene.size = whole * maxf(room.x / whole.x, room.y / whole.y)
	var x := minf(0.0, room.x - scene.size.x * TITLE_KEEP)
	scene.position = Vector2(maxf(x, room.x - scene.size.x), (room.y - scene.size.y) * TITLE_TOP)
	name_pic.visible = on_title and corner
	mid.offset_left = 0.0
	mid.offset_top = 0.0
	mid.offset_right = 0.0
	if not corner:
		return
	var shape := name_pic.texture.get_size()
	var wide := minf(scene.size.x * NAME_WIDE, room.x - TITLE_GAP * 2.0)
	wide = minf(wide, (room.y - TITLE_ROOM - TITLE_GAP * 2.0) * shape.x / shape.y)
	name_pic.size = shape * wide / shape.x
	var half := wide * 0.5 + TITLE_GAP
	var at := clampf(scene.position.x + scene.size.x * TITLE_SKY, half, room.x - half)
	name_pic.position = Vector2(at - wide * 0.5, TITLE_GAP)
	mid.offset_top = TITLE_GAP + name_pic.size.y
	mid.offset_left = maxf(0.0, at * 2.0 - room.x)
	mid.offset_right = minf(0.0, at * 2.0 - room.x)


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
	corner = on_title
	_seat()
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


## The saved games of one mountain, the latest first.
func _load_buttons(place: int) -> void:
	for path: String in SaveGame.files(place):
		_button("%s   (%s)" % ["Load game" if path == SaveGame.manual(place) else "Load autosave", SaveGame.when(path)], _load.bind(path))


## One button for every mountain that is saved.
func _place_buttons(on_click: Callable) -> void:
	for p: int in SaveGame.taken():
		var path: String = SaveGame.files(p)[0]
		_button("%d.  %s%s   (%s)" % [p, SaveGame.about(path), ", this one" if main.playing and p == main.place else "", SaveGame.when(path)], on_click.bind(p)).custom_minimum_size.x = 560


## All saved mountains. `to` is the page to return to.
func show_places(to: Callable) -> void:
	_open("Load game", "", to)
	_place_buttons(func(p: int): _show_place(p, to))
	_button("Back", to)


func _show_place(p: int, to: Callable) -> void:
	var list := show_places.bind(to)
	_open("Mountain %d" % p, SaveGame.about(SaveGame.files(p)[0]), list)
	_load_buttons(p)
	_button("Delete", func():
		_ask_delete(p, _show_place.bind(p, to), func():
			SaveGame.clear(p)
			if SaveGame.taken().is_empty():
				to.call()
			else:
				list.call()))
	_button("Back", list)


func _ask_delete(p: int, no: Callable, yes: Callable) -> void:
	_open("Delete mountain %d?" % p, "%s.\nIts saved games are gone for good." % SaveGame.about(SaveGame.files(p)[0]), no)
	_button("Back", no)
	_button("Delete it", yes)


## Finds a place for a new mountain. If there is none, the player has to give one up.
func _new_mountain(back_to: Callable) -> void:
	if not main.park():
		_open("New mountain?", "Could not save this mountain, so it would be lost.", back_to)
		_button("Back", back_to)
		return
	var free := SaveGame.free_place()
	if free > 0:
		main.new_mountain(free)
		return
	_open("No room for a new mountain", "All %d places are taken. Which mountain shall make room?" % SaveGame.PLACES, back_to)
	_place_buttons(func(p: int):
		_ask_delete(p, _new_mountain.bind(back_to), func():
			SaveGame.clear(p)
			main.new_mountain(p)))
	_button("Back", back_to)


## First screen of the game.
func show_start() -> void:
	on_title = true
	_open("Summit Keep", "")
	title.visible = false  # the large name says it
	if SaveGame.newest() != "":
		_button("Continue   (%s)" % SaveGame.when(SaveGame.newest()), func(): _load(SaveGame.newest()))
	if not SaveGame.taken().is_empty():
		_button("Load game", show_places.bind(show_start))
	_button("New mountain", _new_mountain.bind(show_start))
	_button("Settings", show_settings.bind(show_start))
	_button("Controls", show_controls.bind(show_start))
	if not View.web():
		_button("Quit", func(): main.get_tree().quit())


func show_pause(text := "") -> void:
	_open("Summit Keep", text, close)
	_button("Resume", close)
	_button("Save game   {save}", func(): show_pause("Game saved" if main.save_game() else "Could not save the game"))
	if not SaveGame.taken().is_empty():
		_button("Load game", show_places.bind(show_pause))
	_button("Settings", show_settings.bind(show_pause))
	_button("Controls", show_controls.bind(show_pause))
	_button("New mountain", _ask_new)
	_button("Save and go to the title" if View.web() else "Save and quit", main.save_and_quit)


## Sliders for the volume, full screen or window, and less motion. `to` is the page to return to.
func show_settings(to: Callable) -> void:
	var done := func():
		Sound.store()
		to.call()
	_open("Settings", "", done)
	again = show_settings.bind(to)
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
	_button("Full screen" if View.web() else ("Full screen: on" if View.full else "Full screen: off"), func():
		View.toggle()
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
	corner = false  # too large for the place below the name, so this page stands alone
	_seat()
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
	_open("New mountain?", "This one is saved and keeps its place. You find it under Load game.", show_pause)
	_button("Start a new mountain", _new_mountain.bind(show_pause))
	_button("Back", show_pause)


## A boss speaks to the player. `facts` is for the player's own use, `icon` belongs to it.
func show_boss(kind: String, head: String, words: String, facts: String, answer: String, icon: Texture2D = null, beaten := false) -> void:
	_open(head, "", close)
	ready_at = Time.get_ticks_msec() + int(CAREFUL * 1000)
	_boss_row(kind, words, facts, icon, beaten)
	_button(answer, close)


## Tip for the moment when the keep takes harm for the first time.
func show_lightning(price: int, gold: int) -> void:
	_open("The elves strike at the keep!", "", close)
	ready_at = Time.get_ticks_msec() + int(CAREFUL * 1000)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	box.add_child(row)
	var pic := TextureRect.new()
	pic.texture = Hud.icon("lightning")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(130, 130)
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	row.add_child(col)
	_text(col, "You can strike them down yourself, with lightning for gold.", 24)
	var how := _text(col, "", 20)
	Keys.bind(how, "text", "1.  Press {smite}, or choose Lightning in the box of the wave\n2.  {Clickon} an elf under the open sky. A ring closes in on it\n3.  {again} when the ring lies right on the elf: up to twice the damage")
	_text(col, "It also works while the game is paused. The next stroke costs %d gold, and you have %d. Each further one in the same wave costs more." % [price, gold], 20)
	_button("Aim lightning", func():
		close()
		if not visible:
			main.aim_at_gate())
	_button("Go on", close)


func _boss_row(kind: String, words: String, facts: String, icon: Texture2D = null, beaten := false) -> void:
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
	if beaten:
		_cross_out(pic, kind)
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


## The picture loses its colours, and a brush crosses out both eyes.
func _cross_out(pic: TextureRect, kind: String) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/beaten.gdshader")
	mat.set_shader_parameter("eyes", PackedVector2Array(EYES[kind]))
	mat.set_shader_parameter("reach", EYES[kind][0].distance_to(EYES[kind][1]) * 0.6)  # so that the two do not run into each other
	pic.material = mat
	if Bounce.calm:
		return
	mat.set_shader_parameter("done", 0.0)
	var t := pic.create_tween().set_ignore_time_scale()  # the game stands still
	t.tween_interval(0.5)
	t.tween_property(mat, "shader_parameter/done", 1.0, CROSS_OUT)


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
	_boss_row("king", BossTalk.WORDS["king"]["falls"], "", null, true)
	_button("Keep playing", close)
	_button("New mountain", _ask_new)


func show_defeat() -> void:
	_open("The keep has fallen", "The elves took the summit in wave %d." % main.raid.wave)
	_load_buttons(main.place)
	if SaveGame.taken().any(func(p: int): return p != main.place):
		_button("Other mountains", show_places.bind(show_defeat))
	_button("New mountain", _new_mountain.bind(show_defeat))
	if not View.web():
		_button("Quit", func(): main.get_tree().quit())


func _load(path: String) -> void:
	if not main.load_game(path):
		note.text = "This saved game cannot be read, or the present one cannot be saved"
		note.visible = true
