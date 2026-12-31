class_name Fold
extends Control
## A small chip that opens into a whole box while the mouse is on it. The box lies over
## everything beside it, so nothing moves. A click pins it open, then it takes its own room.

const DELAY := 120  ## ms the mouse rests on the chip before it opens, so that passing by does nothing
const EDGE := 6.0  ## the mouse may leave the box by this much

static var remember := true  ## off in tests, so that they leave the player's settings alone

var chip: PanelContainer
var full: PanelContainer
var pinned := false
var open := false
var key := ""
var since := 0  ## when the mouse came onto the chip, 0 while it is elsewhere
var hot := false
var mouse := Vector2.INF


## `over` holds the open boxes. It comes last in the tree and so gets the mouse first.
func _init(name_: String, over: Control) -> void:
	key = name_
	mouse_filter = MOUSE_FILTER_IGNORE
	size_flags_horizontal = SIZE_SHRINK_BEGIN
	chip = PanelContainer.new()
	add_child(chip)
	full = PanelContainer.new()
	full.visible = false
	over.add_child(full)
	Bounce.door(full, Vector2.ZERO, 0.92)
	for p: PanelContainer in [chip, full]:
		p.mouse_filter = MOUSE_FILTER_STOP
		p.gui_input.connect(_on_input)
	Keys.bind(full, "tooltip_text", "{Click} to keep this box open")
	full.draw.connect(_draw_nail)
	var f := ConfigFile.new()
	f.load(Sound.SETTINGS)
	pinned = f.get_value("boxes", key, false)


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		mouse = e.position


func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec()
	if open:
		if not full.get_global_rect().grow(EDGE).has_point(mouse):
			open = false
	elif get_viewport().gui_get_hovered_control() == chip and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if since == 0:
			since = now
		if now - since >= DELAY:
			_open()
	else:
		since = 0
	_place()


func _open() -> void:
	open = true
	since = 0
	if not pinned:
		full.custom_minimum_size = Vector2.ZERO
	full.move_to_front()


func _place() -> void:
	full.visible = (open or pinned) and is_visible_in_tree()
	chip.visible = not full.visible
	if full.visible:
		full.global_position = global_position
		full.size = Vector2.ZERO  # as small as its contents allow
		# grows with its text, but does not shrink again at once: that would flicker
		full.custom_minimum_size = full.custom_minimum_size.max(full.size)
	chip.size = Vector2.ZERO
	custom_minimum_size = full.size if pinned and full.visible else chip.get_combined_minimum_size()


## Orange board for a chip that wants to be looked at.
func glow(on: bool, bright: StyleBox, plain: StyleBox) -> void:
	if on != hot:
		hot = on
		chip.add_theme_stylebox_override("panel", bright if on else plain)


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		pin(not pinned)
		get_viewport().set_input_as_handled()


func pin(on: bool) -> void:
	pinned = on
	Keys.bind(full, "tooltip_text", "{Click} to let this box fold up again" if on else "{Click} to keep this box open")
	if not open:
		_open()
	full.queue_redraw()
	if remember:
		var f := ConfigFile.new()
		f.load(Sound.SETTINGS)
		f.set_value("boxes", key, on)
		f.save(Sound.SETTINGS)


## A nail in the corner: golden when it holds the box open, else only its hole.
func _draw_nail() -> void:
	var at := Vector2(full.size.x - 13.0, 13.0)
	full.draw_circle(at, 5.0, Color(Hud.INK, 0.85 if pinned else 0.3), true, -1.0, true)
	if pinned:
		full.draw_circle(at, 3.6, Color(0.98, 0.76, 0.28), true, -1.0, true)
		full.draw_circle(at + Vector2(-1.1, -1.1), 1.2, Color(1.0, 0.95, 0.75), true, -1.0, true)
