class_name StormView
extends Node2D
## Thunderstorm: dark sky, rain and lightning. The raid decides when it storms and whom it strikes.

const GATHERS := 0.35  ## how dark it is already while the storm is only on its way
const DARKER := 8.0  ## seconds
const SUDDEN := 1.6  ## when the king falls to his knees
const BRIGHTER := 14.0
const LASTS := 0.45  ## of a stroke of lightning
const FADE := 3.2  ## of its light, per second
const CALM_EYES := 400  ## ms by the clock on the wall between two flashes of the whole sky, however fast the game runs
const STEP := 13.0  ## length of one piece of it, in game units

var main: Node
var rain := Node2D.new()
var dark := 0.0
var strong := 0.0  ## of the rain
var flash := 0.0
var last_tick := Time.get_ticks_usec()
var lit_at := -9999  ## when the sky last lit up
var strokes := []  ## each: lines (the first one is the main one), seconds since


func setup(m: Node) -> void:
	main = m
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/rain.gdshader")
	mat.set_shader_parameter("grid", Vector2(World.W, World.H))
	mat.set_shader_parameter("ground", main.world.tex)
	rain.material = mat
	rain.draw.connect(func(): rain.draw_rect(Rect2(0, 0, World.W * World.CELL, World.H * World.CELL).grow(SnowView.BEYOND), Color.WHITE))
	add_child(rain)
	dark = _goal()
	strong = 1.0 if main.raid.storming() else 0.0
	_show()


func _goal() -> float:
	return 1.0 if main.raid.storming() or main.fireworks.left > 0.0 else GATHERS if main.raid.storm_near() else 0.0


func _process(dt: float) -> void:
	# a stroke is over in a moment, also in a pause
	var now := Time.get_ticks_usec()
	var real := minf((now - last_tick) / 1e6, 0.1)
	last_tick = now
	var goal := _goal()
	var pours := 1.0 if main.raid.storming() else 0.0
	if dark == goal and strong == pours and flash == 0.0 and strokes.is_empty():
		return
	dark = move_toward(dark, goal, dt / ((SUDDEN if main.raid.wrath() or main.fireworks.left > 0.0 else DARKER) if goal > dark else BRIGHTER))
	strong = move_toward(strong, pours, dt / (SUDDEN if main.raid.wrath() else 5.0))
	flash = maxf(flash - FADE * real, 0.0)
	for s in strokes:
		s["t"] += real
	strokes = strokes.filter(func(s): return s["t"] < LASTS)
	queue_redraw()
	_show()


func _show() -> void:
	rain.visible = strong > 0.0
	rain.material.set_shader_parameter("strong", strong)
	rain.material.set_shader_parameter("flash", flash)
	for mat: ShaderMaterial in [main.sky_mat, main.tmat, main.firs.material]:
		mat.set_shader_parameter("storm", dark)
		mat.set_shader_parameter("flash", flash)


## Lightning strikes this place, in game units.
func strike(to: Vector2) -> void:
	var now := Time.get_ticks_msec()
	if now - lit_at >= CALM_EYES:
		lit_at = now
		flash = 1.0
	var from := Vector2(to.x + randf_range(-90.0, 90.0), -main.SKY_ABOVE - 60.0)
	var trunk := _crooked(from, to)
	var lines := [trunk]
	for k in randi_range(2, 4):
		var start: int = randi_range(trunk.size() / 4, trunk.size() * 4 / 5)
		var side := -1.0 if randf() < 0.5 else 1.0
		lines.append(_crooked(trunk[start], trunk[start] + Vector2(side * randf_range(30.0, 80.0), randf_range(40.0, 100.0))))
	strokes.append({"lines": lines, "t": 0.0})


## Lightning somewhere behind the clouds.
func glimmer() -> void:
	flash = maxf(flash, 0.45)


static func _crooked(from: Vector2, to: Vector2) -> PackedVector2Array:
	var n := maxi(int(from.distance_to(to) / STEP), 3)
	var across := (to - from).normalized().orthogonal()
	var out := PackedVector2Array()
	var off := 0.0
	for k in n + 1:
		var u := float(k) / n
		off = off * 0.8 + randf_range(-9.0, 9.0)
		out.append(from.lerp(to, u) + across * off * minf(minf(u, 1.0 - u) * 8.0, 1.0))
	return out


func _draw() -> void:
	for s in strokes:
		var a := pow(1.0 - s["t"] / LASTS, 1.4)
		for k in s["lines"].size():
			var line: PackedVector2Array = s["lines"][k]
			var w := 1.0 if k == 0 else 0.5
			draw_polyline(line, Color(0.45, 0.60, 1.0, 0.22 * a), 13.0 * w, true)
			draw_polyline(line, Color(0.70, 0.85, 1.0, 0.65 * a), 5.0 * w, true)
			draw_polyline(line, Color(1.0, 1.0, 0.96, a), 2.0 * w, true)
		var foot: Vector2 = s["lines"][0][-1]
		Art.put_glow(self, foot, 46.0, Color(0.75, 0.88, 1.0, 0.8 * a))
