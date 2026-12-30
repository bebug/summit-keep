class_name Intro
extends CanvasLayer
## The logo of the maker, once when the game starts. Any key, button or click skips it.

const PAPER := Color("f1ebdf")
const MEET := 0.75  ## seconds until the two letters are together
const HOLD := 2.9
const GONE := 3.5

static var seen := false

var main: Node
var t := 0.0
var back: ColorRect
var parts := {}
var struck := false
var last := 0


func setup(m: Node) -> void:
	main = m
	seen = true
	layer = 90
	back = ColorRect.new()
	back.color = PAPER
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	for k: String in ["name", "f", "b"]:
		var p := TextureRect.new()
		p.texture = load("res://art/logo/%s.svg" % k)
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.add_child(p)
		parts[k] = p
	_show()


func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec()  # the clock of the game stands still
	t += minf((now - last) / 1000.0, 0.05)  # the first frames are slow
	last = now
	if t >= MEET and not struck:
		struck = true
		main.sound.ui("chisel", 0.7)
	if t >= GONE:
		main.intro_over()
		queue_free()
		return
	_show()


func _show() -> void:
	var size := back.size
	var wide := minf(size.x * 0.40, 780.0)
	var box := Rect2(Vector2((size.x - wide) * 0.5 + wide * 0.015, size.y * 0.5 - wide * 0.12), Vector2(wide, wide * 0.24))
	var way := 1.0 - minf(t / MEET, 1.0)
	way = way * way * way  # they brake
	var bump := 0.012 * wide * sin(clampf((t - MEET) / 0.25, 0.0, 1.0) * PI)  # and push each other a little
	var come := smoothstep(MEET + 0.1, MEET + 0.8, t)
	_put("f", box, -way * size.x * 0.45 - bump, minf(t / 0.3, 1.0))
	_put("b", box, way * size.x * 0.45 + bump, minf(t / 0.3, 1.0))
	_put("name", box, -(1.0 - come) * wide * 0.05, come)
	back.modulate.a = 1.0 - smoothstep(HOLD, GONE, t)


func _put(k: String, box: Rect2, x: float, a: float) -> void:
	parts[k].position = box.position + Vector2(x, 0)
	parts[k].size = box.size
	parts[k].modulate.a = a


func _input(e: InputEvent) -> void:
	if (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) and e.is_pressed():
		t = maxf(t, HOLD)
	if not e is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
