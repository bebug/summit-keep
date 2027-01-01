class_name Fireworks
extends Node2D
## Fireworks over the keep when the last assault is beaten. Every spark is a short stroke of the brush that follows
## a fixed curve, so there is nothing to move but the clock. That one runs on in a pause, behind the menu.

const LASTS := 32.0
const FIRST := 1.4  ## seconds until the first rocket: the king falls before
const GAP := [0.2, 0.75]
const CLIMB := 0.9  ## seconds a rocket rises
const BURNS := 2.2
const DRAG := 2.4
const FALL := 34.0
const SPARKS := 56
const COLOURS := [Color(1.0, 0.72, 0.25), Color(0.95, 0.35, 0.28), Color(0.45, 0.85, 0.5), Color(0.45, 0.7, 1.0), Color(0.8, 0.5, 1.0), Color(1.0, 0.93, 0.75)]

var main: Node
var left := 0.0
var next := 0.0
var shells := []  ## each: from, to, t, kind, col, tip, sparks (direction and speed of each)


func begin() -> void:
	left = LASTS
	next = FIRST


func run(dt: float) -> void:
	if left <= 0.0 and shells.is_empty():
		return
	left -= dt
	next -= dt
	if next <= 0.0 and left > 0.0:
		next = randf_range(GAP[0], GAP[1])
		_launch()
	for s: Dictionary in shells:
		var before: float = s["t"]
		s["t"] += dt
		if before < CLIMB and s["t"] >= CLIMB:
			main.sound.at("boom", s["to"], 0.45)
	shells = shells.filter(func(s: Dictionary): return s["t"] < CLIMB + BURNS)
	queue_redraw()


func _launch() -> void:
	var c := float(World.CELL)
	var foot := Vector2(main.world.peak_x + 0.5, main.world.floor_row[main.world.peak_x]) * c
	var side := randf_range(-1.0, 1.0)
	var kind := randi() % 3  # ball, ring, willow
	var big := randf_range(0.75, 1.15)
	var sparks := PackedVector2Array()
	for k in SPARKS:
		var far := randf_range(0.35, 1.0) if kind != 1 else randf_range(0.92, 1.0)
		sparks.append(Vector2.from_angle(TAU * (k + randf() * 0.6) / SPARKS) * far * (330.0 if kind != 2 else 260.0) * big)
	var col: Color = COLOURS[0] if kind == 2 else COLOURS.pick_random()
	shells.append({"from": foot + Vector2(side * 3.0 * c, -4.0 * c), "to": foot + Vector2(side * 20.0, -randf_range(12.0, 20.0)) * Vector2(c, c), "t": 0.0, "kind": kind, "col": col, "tip": COLOURS.pick_random(), "sparks": sparks})
	main.sound.at("leap", foot, 0.5)


func _place(s: Dictionary, k: int, t: float) -> Vector2:
	var willow: bool = s["kind"] == 2
	return s["to"] + s["sparks"][k] * (1.0 - exp(-DRAG * t)) / DRAG + Vector2(0, FALL * (1.5 if willow else 0.8) * t * t * 0.5)


func _draw() -> void:
	for s: Dictionary in shells:
		var t: float = s["t"]
		if t < CLIMB:
			var u := 1.0 - pow(1.0 - t / CLIMB, 2.0)
			var tail := 1.0 - pow(1.0 - maxf(t - 0.12, 0.0) / CLIMB, 2.0)
			var head: Vector2 = s["from"].lerp(s["to"], u)
			draw_line(s["from"].lerp(s["to"], tail), head, Color(1.0, 0.8, 0.45, 0.7), 3.0, true)
			Art.put_glow(self, head, 14.0, Color(1.0, 0.85, 0.55, 0.8))
			continue
		t -= CLIMB
		var fade := 1.0 - smoothstep(0.45, 1.0, t / BURNS)
		var bright := maxf(1.0 - t / 0.5, 0.0)
		Art.put_glow(self, s["to"], 210.0, Color(s["col"], 0.22 * fade + 0.5 * bright))
		var trail := 0.34 if s["kind"] == 2 else 0.16
		for k in SPARKS:
			var gleam := fade * (1.0 if t < 1.1 else 0.55 + 0.45 * sin(t * 23.0 + k * 2.4))
			var col: Color = (s["col"] as Color).lerp(s["tip"], 0.75 if k % 3 == 0 else 0.0).lerp(Color.WHITE, bright * 0.7)
			var p := _place(s, k, t)
			draw_line(_place(s, k, maxf(t - trail, 0.0)), p, Color(col, 0.75 * gleam), 2.6 + 1.2 * (k % 2), true)
			draw_circle(p, 2.3 + 0.9 * (k % 2), Color(col.lightened(0.45), gleam))
