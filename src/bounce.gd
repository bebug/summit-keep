class_name Bounce
extends RefCounted
## Small springs for boxes and buttons. They only change how a control looks, never its place or
## where it can be clicked, and run by the clock on the wall, so also while the game is paused.

const COME := 0.26  ## seconds until a box that opens stands still
const OVER := 0.28  ## how far it swings beyond its size, as a part of the way there
const GO := 0.10
const FROM := 0.88  ## size of a box when it begins to open
const GROW := 9.0  ## pixels a button gets wider under the pointer
const DOWN := 0.94  ## size of a button that is held down

static var calm := false  ## the player wants less motion


static func setup() -> void:
	var f := ConfigFile.new()
	f.load(Sound.SETTINGS)
	calm = bool(f.get_value("look", "less_motion", false))


static func set_calm(on: bool) -> void:
	calm = on
	if Fold.remember:
		var f := ConfigFile.new()
		f.load(Sound.SETTINGS)
		f.set_value("look", "less_motion", on)
		f.save(Sound.SETTINGS)


## Stops what the control is doing and hands out a new tween. Null if nothing should move.
static func _fresh(c: Control) -> Tween:
	if c.has_meta("spring"):
		var old: Tween = c.get_meta("spring")
		if old:
			old.kill()
		c.remove_meta("spring")
	if calm or not c.is_inside_tree():
		c.offset_transform_scale = Vector2.ONE
		return null
	var t := c.create_tween().set_ignore_time_scale()
	c.set_meta("spring", t)
	return t


# --- boxes

## From now on the box springs open and shrinks away, whoever shows and hides it.
## `pivot` is the part of it that stays in place, from 0 to 1.
static func door(c: Control, pivot := Vector2(0.5, 0.5), from := FROM) -> void:
	c.offset_transform_enabled = true
	c.offset_transform_pivot_ratio = pivot
	c.visibility_changed.connect(func():
		if c.is_visible_in_tree():
			come(c, from)
		else:
			_go.call_deferred(c, from))


static func come(c: Control, from := FROM) -> void:
	if c.has_meta("ghost"):
		c.remove_meta("ghost")
		_paint(c, true)
	var t := _fresh(c)
	if t == null:
		c.modulate.a = 1.0
		return
	c.offset_transform_scale = Vector2.ONE * from
	c.modulate.a = 0.0
	t.tween_property(c, "modulate:a", 1.0, COME * 0.4)
	var over := 1.0 + (1.0 - from) * OVER
	t.parallel().tween_property(c, "offset_transform_scale", Vector2.ONE * over, COME * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "offset_transform_scale", Vector2.ONE, COME * 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## The box is hidden already and takes no more clicks. Its last picture stays a moment and shrinks.
static func _go(c: Control, from: float) -> void:
	if not is_instance_valid(c) or not c.is_inside_tree() or c.is_visible_in_tree():
		return
	var above := c.get_parent() as CanvasItem
	var t := _fresh(c) if above == null or above.is_visible_in_tree() else null
	if t == null:
		_gone(c)
		return
	c.set_meta("ghost", true)
	_paint(c, true)
	t.tween_property(c, "modulate:a", 0.0, GO)
	t.parallel().tween_property(c, "offset_transform_scale", Vector2.ONE * from, GO).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(_gone.bind(c))


static func _gone(c: Control) -> void:
	if c.has_meta("ghost"):
		c.remove_meta("ghost")
		_paint(c, false)
	c.offset_transform_scale = Vector2.ONE
	c.modulate.a = 1.0


## Shows or hides only the picture of a control and all in it. The nodes know nothing of it.
static func _paint(c: CanvasItem, on: bool) -> void:
	RenderingServer.canvas_item_set_visible(c.get_canvas_item(), on)
	for k in c.get_children(true):
		if k is CanvasItem:
			_paint(k, on and k.visible)


## A short jump on the spot, for something that has just changed.
static func nudge(c: Control, high := 1.25) -> void:
	c.offset_transform_enabled = true
	var t := _fresh(c)
	if t:
		c.offset_transform_scale = Vector2.ONE * high
		t.tween_property(c, "offset_transform_scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- buttons

## Every button that enters the tree comes through here.
static func wire(n: Node) -> void:
	if not n is Button or n.has_meta("wired"):
		return
	var b: Button = n
	b.set_meta("wired", true)
	b.offset_transform_enabled = true
	b.mouse_entered.connect(func(): _to(b, _rest(b), 0.09))
	b.mouse_exited.connect(func(): _to(b, 1.0, 0.12))
	b.button_down.connect(func(): _to(b, DOWN, 0.05))
	b.button_up.connect(hop.bind(b))
	b.toggled.connect(func(on: bool):
		if on:
			hop(b))
	b.hidden.connect(func(): _to(b, 1.0, 0.0))


## Size of a button that nobody presses. Wide ones grow by less, so that all grow by the same width.
static func _rest(b: Button) -> float:
	return 1.0 + minf(GROW / maxf(b.size.x, 1.0), 0.1) if b.is_hovered() and not b.disabled else 1.0


static func _to(b: Button, big: float, secs: float) -> void:
	var t := _fresh(b)
	if t:
		t.tween_property(b, "offset_transform_scale", Vector2.ONE * big, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## The button has been chosen.
static func hop(b: Button) -> void:
	var t := _fresh(b)
	if t == null:
		return
	var rest := _rest(b)
	var high := rest + minf(GROW * 1.6 / maxf(b.size.x, 1.0), 0.16)
	t.tween_property(b, "offset_transform_scale", Vector2.ONE * high, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(b, "offset_transform_scale", Vector2.ONE * rest, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
