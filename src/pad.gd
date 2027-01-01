class_name Pad
extends CanvasLayer
## Plays the game with a controller. The left stick moves a pointer of its own, which sends the same
## events as a mouse, so the rest of the game needs to know nothing of it. The cross goes from button
## to button, or cell by cell in the mountain. The buttons are listed in keys.gd.

const HAND := 77  ## number of the device in the events that are made here
const DEAD := 0.22  ## a stick this close to its middle rests
const QUICK := 1250.0  ## pixels per second with the stick at its end
const PAN := 1150.0
const FIRST := 0.32  ## seconds until a held cross repeats
const REPEAT := 0.075
const EDGE := 70.0  ## the cross moves the view instead of the pointer this close to the edge
const WAKE := 4.0  ## pixels the mouse has to move to take over
const DIRS := {JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT, JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN}

static var greeted := false

var main: Node
var at := Vector2.ZERO  ## pointer, in pixels of the viewport
var sent := Vector2.INF
var on: Control  ## button that the cross has chosen, the pointer stays on it
var down := false  ## A is held
var more := false  ## the shoulder that stands for Shift is held
var cross := Vector2.ZERO
var cross_t := 0.0
var home := Vector2.INF  ## where the pointer was before a menu opened
var scope := ""  ## which menu is open
var page := ""
var last := 0
var mark: Control


func setup(m: Node) -> void:
	main = m
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.ignore_joypad_on_unfocused_application = true
	mark = Control.new()
	mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.draw.connect(_draw_mark)
	add_child(mark)
	at = _screen() * 0.5
	mark.visible = Keys.pad  # still in use when a new mountain starts
	last = Time.get_ticks_msec()
	Input.joy_connection_changed.connect(_on_plug)


func _exit_tree() -> void:
	if down:
		_press(false)


func _screen() -> Vector2:
	return mark.get_viewport_rect().size


func _on_plug(_device: int, plugged: bool) -> void:
	if plugged or not Keys.pad:
		return
	hold(false)
	if main.playing and not main.menu.visible:
		main.menu.show_pause("The controller is gone")


## Changes between controller and mouse: symbols, pointer and all.
func hold(controller: bool) -> void:
	if controller == Keys.pad:
		return
	if down:
		_press(false)
	on = null
	more = false
	cross = Vector2.ZERO
	Keys.hold(controller)
	mark.visible = controller
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if controller else Input.MOUSE_MODE_VISIBLE
	if controller:
		at = main.mouse_at if Rect2(Vector2.ONE, _screen()).has_point(main.mouse_at) else _screen() * 0.5
		sent = Vector2.INF
		scope = ""
		page = ""
		if main.playing and not greeted:
			greeted = true
			main.hud.flash("%s build   %s cancel   %s back   %s menu, with all controls" % [Keys.Y, Keys.X, Keys.B, Keys.MENU], 8.0)
	main.hud.show_mode(main.mode)
	if main.menu.visible and main.menu.again.is_valid():
		main.menu.again.call()


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		var woke := not Keys.pad
		if e.pressed:
			hold(true)
		if not (woke and e.button_index == JOY_BUTTON_A):  # that one only shows the pointer
			_on_button(e.button_index, e.pressed)
	elif e is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		if absf(e.axis_value) > 0.5:
			hold(true)
	elif e.device == HAND:
		return
	elif e is InputEventMouseMotion:
		if e.relative.length() > WAKE:
			hold(false)
	elif (e is InputEventMouseButton or e is InputEventKey) and e.is_pressed():
		hold(false)


func _on_button(b: int, pressed: bool) -> void:
	if b == JOY_BUTTON_RIGHT_SHOULDER:
		more = pressed and _scope() == "world"
	if b == JOY_BUTTON_A:
		if pressed != down and not (pressed and on is Slider):
			_press(pressed)
		return
	if DIRS.has(b):
		if pressed:
			cross = DIRS[b]
			cross_t = FIRST
			_step(cross)
		elif cross == DIRS[b]:
			cross = Vector2.ZERO
		return
	if not pressed:
		return
	var where := _scope()
	if where == "menu":
		if b == JOY_BUTTON_B:
			main.menu.back()
		elif b == JOY_BUTTON_START and main.playing:
			main.menu.close()
		return
	match b:
		JOY_BUTTON_B:
			if down and main.drag_from.x >= 0:
				main.drag_from = Vector2i(-1, -1)  # nothing is marked
				return
			if on:
				_leave()
			main.selected = null
			main.set_mode("dig")
		JOY_BUTTON_X:
			main.set_mode("dig" if main.mode == "cancel" else "cancel")
		JOY_BUTTON_Y:
			main.set_mode("dig" if where == "tree" else "build")
		JOY_BUTTON_LEFT_SHOULDER:
			if where == "tree":
				_part(-1)
			else:
				main.aim_smite()
		JOY_BUTTON_RIGHT_SHOULDER:
			if where == "tree":
				_part(1)
		JOY_BUTTON_START:
			main.menu.show_pause()
		JOY_BUTTON_BACK:
			main.set_speed(main.last_speed if main.speed == 0.0 else 0.0)
		JOY_BUTTON_LEFT_STICK:
			main.call_repair()
		JOY_BUTTON_RIGHT_STICK:
			main.set_speed(main.last_speed if main.speed == 0.0 else {1.0: 2.0, 2.0: 4.0}.get(main.speed, 1.0))


## Which part of the screen the controller acts on.
func _scope() -> String:
	if main.menu.visible:
		return "menu"
	return "tree" if main.hud.build_row.visible else "world"


func _axis(x: JoyAxis, y: JoyAxis) -> Vector2:
	var v := Vector2.ZERO
	for d in Input.get_connected_joypads():
		var one := Vector2(Input.get_joy_axis(d, x), Input.get_joy_axis(d, y))
		if one.length() > v.length():
			v = one
	return v.limit_length() * clampf((v.length() - DEAD) / (1.0 - DEAD), 0.0, 1.0)


func _pull(a: JoyAxis) -> float:
	var most := 0.0
	for d in Input.get_connected_joypads():
		most = maxf(most, Input.get_joy_axis(d, a))
	return clampf((most - 0.12) / 0.88, 0.0, 1.0)


func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec()  # the clock of the game may stand still
	var dt := minf((now - last) / 1000.0, 0.05)
	last = now
	if Keys.pad:
		run(dt, _axis(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y), _axis(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y), _pull(JOY_AXIS_TRIGGER_RIGHT) - _pull(JOY_AXIS_TRIGGER_LEFT))


## One step of the pointer. `move` and `look` are the sticks, `zoom` the triggers.
func run(dt: float, move: Vector2, look: Vector2, zoom: float) -> void:
	_follow_scope()
	if cross != Vector2.ZERO:
		cross_t -= dt
		if cross_t <= 0.0:
			cross_t = REPEAT if on == null else REPEAT * 2.0
			_step(cross)
	var where := _scope()
	if move != Vector2.ZERO:
		on = null
		at += move * move.length() * QUICK * dt * _screen().y / 1080.0
	elif on and not (is_instance_valid(on) and on.is_visible_in_tree()):
		on = null
	elif on:
		at = _middle(on)  # it may be on its way through a scroll box
	var out := at - at.clamp(Vector2.ONE, _screen() - Vector2.ONE)
	at -= out
	if where == "tree":
		main.hud.build_scroll.scroll_vertical += int(look.y * PAN * dt)
		if look.y != 0.0:
			on = null
	elif where == "world":
		var way := look + Vector2(signf(out.x) * absf(move.x), signf(out.y) * absf(move.y))
		if way != Vector2.ZERO:
			main.cam.position += way * PAN * dt / main.cam.zoom.x
			main._keep_view_inside()
		if zoom != 0.0:
			main._zoom_at(pow(3.2, zoom * dt), at)
		if main.mode == "smite" and move == Vector2.ZERO and on == null:
			_stay_on_elf()
	if at.distance_to(sent) > 0.01 or main.drag_from.x >= 0:
		_send_motion()
	mark.queue_redraw()


## The pointer goes into a menu that opens, and back to its old place afterwards.
func _follow_scope() -> void:
	var where := _scope()
	var now: String = where + (str(main.menu.pages_shown) if where == "menu" else "")
	if now == page:
		return
	page = now
	if down:
		_press(false)
	if scope in ["", "world"] and where != "world":
		home = at
	elif where == "world" and scope != "" and home != Vector2.INF:
		at = home
	scope = where
	on = null
	if where != "world":
		var all := _choices()
		if not all.is_empty():
			choose(all.reduce(func(a: Control, b: Control): return b if _order(b) < _order(a) else a))


## The topmost comes first, of a line the leftmost.
func _order(c: Control) -> float:
	return c.global_position.y * 10.0 + c.global_position.x


## Everything that the cross can reach now. The shoulders work the buttons above the build tree.
func _choices() -> Array[Control]:
	var out: Array[Control] = []
	match _scope():
		"menu":
			_gather(main.menu.box, out)
		"tree":
			_gather(main.hud.build_scroll, out)
		_:
			_gather(main.hud, out)
	return out


func _gather(n: Node, out: Array[Control]) -> void:
	if n is Control and not n.visible:
		return
	if (n is Button or n is Slider or (n.get_parent() is Fold and n.get_parent().chip == n)) and not out.has(n):
		out.append(n)
	for c in n.get_children():
		_gather(c, out)


func _middle(c: Control) -> Vector2:
	var r := c.get_global_rect()
	if c is Slider:
		return Vector2(lerpf(r.position.x + 19.0, r.end.x - 19.0, c.ratio), r.get_center().y)
	return r.get_center()


func choose(c: Control) -> void:
	on = c
	if main.hud.build_scroll.is_ancestor_of(c):
		if main.hud.glide:
			main.hud.glide.kill()
		main.hud.build_scroll.ensure_control_visible(c)
	at = _middle(c)


## Back from the boxes at the edge into the mountain.
func _leave() -> void:
	on = null
	if home != Vector2.INF:
		at = home


## One press of the cross.
func _step(d: Vector2) -> void:
	if on is Slider and d.x != 0.0:
		on.value += d.x * on.step
		return
	var where := _scope()
	if where == "world" and not down:
		if main.mode == "smite":
			_next_elf(d)
			return
		var under := get_viewport().gui_get_hovered_control()
		if on == null and under == null and main.selected:
			home = at
			var here: Array[Control] = []
			_gather(main.hud.work_panel, here)
			if not here.is_empty():
				choose(here[0])
				return
		if on == null and under == null:
			_step_cell(d)
			return
	elif where == "world":
		_step_cell(d)
		return
	var next := _toward(d)
	if next:
		choose(next)
	elif where == "tree" and d == Vector2.UP:
		main.hud._jump(0.0)  # shows the title above the first row, too


## The nearest button on this side. What lies straight ahead counts as closer.
func _toward(d: Vector2) -> Control:
	var from := on.get_global_rect() if on else Rect2(at, Vector2.ZERO)
	var scroll: ScrollContainer = main.hud.build_scroll
	var inside := on != null and scroll.is_ancestor_of(on)
	var best: Control = null
	var least := INF
	for c in _choices():
		var r := c.get_global_rect()
		if c == on or (not inside and scroll.is_ancestor_of(c) and not scroll.get_global_rect().intersects(r)):
			continue
		var ahead := (r.get_center() - from.get_center()).dot(d)
		if ahead <= 4.0:
			continue
		var side := Vector2(absf(d.y), absf(d.x))
		var gap := maxf(0.0, maxf((r.position - from.end).dot(side), (from.position - r.end).dot(side)))
		var past := maxf(0.0, (r.position - from.end).dot(d) if d.x + d.y > 0.0 else (r.end - from.position).dot(d))
		var far := past + gap * 3.0 + absf((r.get_center() - from.get_center()).dot(side)) * 0.2
		if past == 0.0 and gap > 0.0:
			far += 400.0  # beside it rather than ahead
		if far < least:
			least = far
			best = c
	return best


func _step_cell(d: Vector2) -> void:
	var view: Transform2D = main.get_canvas_transform()
	var cell := ((view.affine_inverse() * at) / World.CELL).floor()
	var to: Vector2 = view * ((cell + d + Vector2(0.5, 0.5)) * World.CELL)
	var held := to.clamp(Vector2(EDGE, EDGE), _screen() - Vector2(EDGE, EDGE))
	var before: Vector2 = main.cam.position
	main.cam.position += (to - held) / main.cam.zoom.x
	main._keep_view_inside()
	at = to - (main.cam.position - before) * main.cam.zoom.x


## Jumps between the parts of the build tree.
func _part(d: int) -> void:
	var tree: BuildTree = main.hud.tree
	var y: float = main.hud.build_scroll.scroll_vertical if on == null or not tree.is_ancestor_of(on) else on.position.y
	var now := 0
	for k in BuildTree.PARTS.size():
		if y >= tree.part_y(BuildTree.PARTS[k]):
			now = k
	var top := tree.part_y(BuildTree.PARTS[clampi(now + d, 0, BuildTree.PARTS.size() - 1)])
	var first: Control = null
	for c in _choices():
		if tree.is_ancestor_of(c) and c.position.y >= top and (first == null or c.position.y * 10.0 + c.position.x < first.position.y * 10.0 + first.position.x):
			first = c
	if first:
		choose(first)
		main.hud.build_scroll.scroll_vertical = int(top)


func _elf_place(e: Elf) -> Vector2:
	return main.get_canvas_transform() * ((main.raid.spot(e) - Vector2(0, 0.8)) * World.CELL)


## While the stick rests, the pointer walks along with the elf below it.
func _stay_on_elf() -> void:
	var e: Elf = main.smite_elf if main.smite_elf else main.raid.smite_target(main.mouse_place())
	if e:
		at = _elf_place(e).clamp(Vector2.ONE, _screen() - Vector2.ONE)


## The cross jumps from elf to elf along their path.
func _next_elf(d: Vector2) -> void:
	if main.smite_elf:
		return
	var under: Elf = main.raid.smite_target(main.mouse_place())
	var best: Elf = null
	var least := INF
	for e: Elf in main.raid.elves:
		if e == under or main.raid.smite_error(e) != "":
			continue
		var way := _elf_place(e) - at
		if way.dot(d) > 0.0 and way.length() < least:
			least = way.length()
			best = e
	if best == null:
		return
	var to := _elf_place(best)
	if not Rect2(Vector2.ZERO, _screen()).grow(-EDGE).has_point(to):
		main.cam.position = main.raid.spot(best) * World.CELL
		main._keep_view_inside()
		main.cam.force_update_scroll()
		to = _elf_place(best)
	at = to


func _send(e: InputEventMouse) -> void:
	e.device = HAND
	e.position = get_tree().root.get_final_transform() * at
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(e)


func _send_motion() -> void:
	var e := InputEventMouseMotion.new()
	e.relative = at - sent if sent != Vector2.INF else Vector2.ZERO
	sent = at
	_send(e)


func _press(pressed: bool) -> void:
	down = pressed
	_send_motion()
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	_send(e)


## A golden frame around a chosen button, else a pointer.
func _draw_mark() -> void:
	if not Keys.pad or main.get_children().any(func(c: Node): return c is Intro):
		return
	if on and is_instance_valid(on):
		var r := on.get_global_rect().grow(3.0)
		if on is Slider:
			r = r.grow(5.0)
		mark.draw_style_box(_frame(Hud.INK, 7, 11), r.grow(2.0))
		mark.draw_style_box(_frame(Color(1.0, 0.80, 0.30), 3, 9), r)
		return
	var s := _screen().y / 1080.0 * (0.92 if down else 1.0)
	var shape := PackedVector2Array([Vector2(0, 0), Vector2(0, 33), Vector2(8, 26), Vector2(14, 39), Vector2(21, 36), Vector2(15, 23), Vector2(26, 22)])
	for i in shape.size():
		shape[i] = at + shape[i] * s
	var shadow := shape.duplicate()
	for i in shadow.size():
		shadow[i] += Vector2(3, 4) * s
	mark.draw_colored_polygon(shadow, Color(0, 0, 0, 0.3))
	mark.draw_colored_polygon(shape, Color(1.0, 0.86, 0.42) if down else Color(1.0, 0.95, 0.84))
	shape.append(shape[0])
	mark.draw_polyline(shape, Hud.INK, 3.0 * s, true)


static func _frame(color: Color, wide: int, round_: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = color
	sb.set_border_width_all(wide)
	sb.set_corner_radius_all(round_)
	return sb
