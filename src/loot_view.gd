class_name LootView
extends Node2D
## The gold that beaten elves drop. It lies where they fell until the wave is over, for only then it is
## paid, and then flies to its place among the goods. Only pictures: the store has the gold at once.

const FALL := 0.45  ## seconds until a nugget lies still
const FLY := 0.75
const MOST := 60  ## nuggets on the path
const SIZE := 8.0

var main: Node
var lying: Array = []  ## from, to: places in the mountain; t: seconds since it fell; high: of its leap
var flying: Array = []  ## from: place on the screen; wait, t: seconds; n: gold it stands for; bow: how far it swings out
var held := 0  ## gold in the air, which the numbers do not show yet
var last := Time.get_ticks_msec()
var front: Control  ## draws what flies, in front of the boxes


func setup(m: Node) -> void:
	main = m
	var layer := CanvasLayer.new()
	layer.layer = 61
	add_child(layer)
	front = Control.new()
	front.set_anchors_preset(Control.PRESET_FULL_RECT)
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.draw.connect(_draw_flying)
	layer.add_child(front)


## An elf has fallen at this place, in cells, and at `s` on the path.
func drop(from: Vector2, s: float, n: int) -> void:
	if Bounce.calm:
		return
	for k in mini(n, MOST - lying.size()):
		var to := clampf(s + randf_range(-1.1, 1.1), 0.0, main.raid.length)
		while to > 0.0 and main.raid.on_wall(to):  # down to the foot of the wall
			to -= 0.25
		lying.append({"from": from * World.CELL + Vector2(0, -8), "to": main.raid.at(to) * World.CELL + Vector2(0, -2.5), "t": 0.0, "high": randf_range(14.0, 30.0)})


## The wave is paid: everything on the path flies to the store. Without any it comes out of the hall.
func pay(gold: int) -> void:
	var from := PackedVector2Array()
	var view := get_viewport_rect()
	for c in lying:
		from.append((get_canvas_transform() * _place(c)).clamp(view.position - Vector2(30, 30), view.end + Vector2(30, 30)))
	lying.clear()
	if from.is_empty():
		for k in 6:
			from.append((get_canvas_transform() * (Vector2(main.world.depot()) * World.CELL)).clamp(view.position, view.end))
	send(from, gold)


## Nuggets fly from these places on the screen to the gold among the goods.
func send(from: PackedVector2Array, gold: int) -> void:
	if gold <= 0 or Bounce.calm or main.hud.gold_place() == Vector2.INF:
		return
	held += gold
	var n := from.size()
	for k in n:
		flying.append({"from": from[k] + Vector2(randf_range(-9, 9), randf_range(-9, 9)), "wait": minf(0.05 * k, 0.9 * k / n), "t": 0.0,
			"n": gold * (k + 1) / n - gold * k / n, "bow": randf_range(-0.28, 0.28)})


func _process(dt: float) -> void:
	var now := Time.get_ticks_msec()
	var real := minf((now - last) / 1000.0, 0.05)  # flies on while a boss speaks and the game stands
	last = now
	for c in lying:
		c["t"] = c["t"] + dt
	for c in flying:
		if c["wait"] > 0.0:
			c["wait"] = c["wait"] - real
			continue
		c["t"] = c["t"] + real
		if c["t"] >= FLY:
			held -= c["n"]
			main.hud.gold_came()
	flying = flying.filter(func(c: Dictionary): return c["t"] < FLY)
	queue_redraw()
	front.queue_redraw()


func _place(c: Dictionary) -> Vector2:
	var u := minf(c["t"] / FALL, 1.0)
	return (c["from"] as Vector2).lerp(c["to"], u) - Vector2(0, 4.0 * c["high"] * u * (1.0 - u))


func _draw() -> void:
	var tex := Hud.icon("gold")
	for c in lying:
		draw_texture_rect(tex, Rect2(_place(c) - Vector2(SIZE, SIZE) * 0.5, Vector2(SIZE, SIZE)), false)


func _draw_flying() -> void:
	var to: Vector2 = main.hud.gold_place()
	if to == Vector2.INF:
		return
	var tex := Hud.icon("gold")
	var small := clampf(SIZE * main.cam.zoom.x, 14.0, 40.0)
	for c in flying:
		var u: float = c["t"] / FLY
		var from: Vector2 = c["from"]
		var p: Vector2 = from.lerp(to, u * u) + (to - from).orthogonal() * c["bow"] * sin(u * PI)  # slow at first
		var size := lerpf(small, 30.0, u) * (1.0 + 0.35 * sin(u * PI))
		Art.put_glow(front, p, size, Color(1.0, 0.8, 0.3, 0.35))
		front.draw_texture_rect(tex, Rect2(p - Vector2(size, size) * 0.5, Vector2(size, size)), false)
