class_name Dwarf
extends Node2D
## A worker. Picks the nearest reachable dig designation, walks there through tunnels, digs.

enum { IDLE, WALK, WORK }

const NAMES := ["Grimma", "Torvik", "Baela", "Hodd", "Runa", "Kesk", "Ulla", "Brann", "Sigga", "Dorn"]
const INK := Color(0.11, 0.08, 0.07)

var world: World
var game: Node
var cellp := Vector2i.ZERO
var state := IDLE
var path: Array[Vector2i] = []
var job := -1
var work_t := 0.0
var work_need := 1.0
var speed := 3.4
var anim := 0.0
var facing := 1
var dig_dir := Vector2i(1, 0)
var think := 0.0
var tunic := Color(0.55, 0.22, 0.18)
var beard := Color(0.85, 0.55, 0.25)
var dname := ""
var jit := 0.0


func setup(w: World, g: Node, c: Vector2i, n: int) -> void:
	world = w
	game = g
	cellp = c
	position = _cell_pos(c)
	dname = NAMES[n % NAMES.size()]
	jit = (n % 5 - 2) * 2.2
	position = _cell_pos(c)
	var tunics := [Color(0.55, 0.22, 0.18), Color(0.22, 0.38, 0.55), Color(0.3, 0.45, 0.22), Color(0.5, 0.35, 0.55), Color(0.62, 0.48, 0.2)]
	var beards := [Color(0.85, 0.55, 0.25), Color(0.45, 0.3, 0.2), Color(0.92, 0.9, 0.85), Color(0.7, 0.25, 0.12), Color(0.25, 0.2, 0.18)]
	tunic = tunics[n % tunics.size()]
	beard = beards[(n * 3 + 1) % beards.size()]
	anim = randf() * 10.0
	facing = 1 if n % 2 == 0 else -1


func _cell_pos(c: Vector2i) -> Vector2:
	return Vector2((c.x + 0.5) * World.CELL + jit, (c.y + 1.0) * World.CELL - 1.0)


func _process(dt: float) -> void:
	anim += dt
	match state:
		IDLE:
			think -= dt
			if think <= 0.0:
				think = 0.3 + randf() * 0.3
				_find_job()
		WALK:
			_walk(dt)
		WORK:
			_work(dt)
	queue_redraw()


func _release() -> void:
	if job >= 0 and world.claimed.get(job) == self:
		world.claimed.erase(job)
	job = -1


func _find_job() -> void:
	var best := -1
	var bd := 1 << 30
	var spot := Vector2i(-1, -1)
	for i in world.marked.keys():
		if world.claimed.has(i):
			continue
		if World.PICK_TIER[world.cell[i]] > game.pick_tier:
			continue
		var x: int = i % World.W
		var y: int = i / World.W
		var s := world.job_spot(x, y)
		if s.x < 0:
			continue
		var d := absi(s.x - cellp.x) + absi(s.y - cellp.y) * 2
		if d < bd:
			bd = d
			best = i
			spot = s
	if best < 0:
		return
	var p := world.astar.get_id_path(cellp, spot)
	if p.is_empty() and cellp != spot:
		return
	world.claimed[best] = self
	job = best
	path.clear()
	for k in range(1, p.size()):
		path.append(p[k])
	state = WALK


func _walk(dt: float) -> void:
	if job < 0 or not world.marked.has(job):
		_release()
		path.clear()
		state = IDLE
		return
	if path.is_empty():
		_start_work()
		return
	var target := _cell_pos(path[0])
	var to := target - position
	var step := speed * World.CELL * dt
	if absf(to.y) > 0.5:
		step *= 0.6
	if to.x != 0.0:
		facing = 1 if to.x > 0.0 else -1
	if to.length() <= step:
		position = target
		cellp = path.pop_front()
	else:
		position += to.normalized() * step


func _start_work() -> void:
	var x: int = job % World.W
	var y: int = job / World.W
	dig_dir = Vector2i(x, y) - cellp
	if dig_dir.x != 0:
		facing = dig_dir.x
	work_t = 0.0
	work_need = World.DIG_TIME[world.cell[job]] / game.pick_speed
	state = WORK


func _work(dt: float) -> void:
	if job < 0 or not world.marked.has(job):
		_release()
		state = IDLE
		return
	work_t += dt
	var x: int = job % World.W
	var y: int = job / World.W
	if fmod(anim, 0.42) < dt:
		game.spawn_chips(Vector2((x + 0.5) * World.CELL, (y + 0.5) * World.CELL), world.cell[job], 3)
	if work_t >= work_need:
		var t := world.cell[job]
		var gain := world.dig(x, y)
		game.add_gain(gain, Vector2((x + 0.5) * World.CELL, (y + 0.5) * World.CELL))
		game.spawn_chips(Vector2((x + 0.5) * World.CELL, (y + 0.5) * World.CELL), t, 10)
		job = -1
		state = IDLE
		think = 0.0


func _poly(pts: Array, fill: Color, line := true) -> void:
	var pv := PackedVector2Array(pts)
	draw_colored_polygon(pv, fill)
	if line:
		pv.append(pts[0])
		draw_polyline(pv, INK, 1.0, true)


func _draw() -> void:
	var walking := state == WALK
	var bob := absf(sin(anim * 12.0)) * 1.2 if walking else sin(anim * 2.0) * 0.3
	var f := float(facing)
	var stp := sin(anim * 12.0) if walking else 0.0
	# shadow
	draw_circle(Vector2(0, 0.5), 4.5, Color(0, 0, 0, 0.18))
	# legs
	draw_line(Vector2(-1.8, -3.5), Vector2(-1.8 + stp * 1.6, 0), INK, 2.2)
	draw_line(Vector2(1.8, -3.5), Vector2(1.8 - stp * 1.6, 0), INK, 2.2)
	var by := -bob
	# body
	_poly([Vector2(-4.5, -3 + by), Vector2(4.5, -3 + by), Vector2(3.6, -9.5 + by), Vector2(-3.6, -9.5 + by)], tunic)
	draw_line(Vector2(-4.2, -4.5 + by), Vector2(4.2, -4.5 + by), Color(0.25, 0.15, 0.08), 1.6)
	# head
	var hc := Vector2(0.8 * f, -12.0 + by)
	draw_circle(hc, 3.1, Color(0.93, 0.74, 0.6))
	draw_arc(hc, 3.1, 0, TAU, 14, INK, 1.0, true)
	# beard
	_poly([hc + Vector2(-2.6 * f, 0.2), hc + Vector2(3.4 * f, 0.4), hc + Vector2(1.6 * f, 6.2), hc + Vector2(-1.2 * f, 4.4)], beard)
	# nose
	draw_circle(hc + Vector2(2.8 * f, 0.0), 1.1, Color(0.85, 0.55, 0.45))
	# helmet with lamp
	var hp := PackedVector2Array()
	for k in 9:
		var a := PI + PI * float(k) / 8.0
		hp.append(hc + Vector2(cos(a) * 3.6, sin(a) * 3.4 - 0.6))
	_poly(Array(hp), Color(0.6, 0.6, 0.62))
	draw_line(hc + Vector2(-4.2, -0.5), hc + Vector2(4.2, -0.5), INK, 1.3)
	var lamp := hc + Vector2(2.6 * f, -2.6)
	draw_circle(lamp, 1.4, Color(1.0, 0.92, 0.5))
	draw_circle(lamp, 4.5, Color(1.0, 0.85, 0.4, 0.12))
	# pickaxe
	var swing := 0.0
	if state == WORK:
		swing = -1.5 + 1.9 * absf(sin(anim * 6.5))
	elif walking:
		swing = -0.4
	else:
		swing = -0.9
	var base_ang := 0.0
	if dig_dir.y < 0 and state == WORK:
		base_ang = -1.2
	elif dig_dir.y > 0 and state == WORK:
		base_ang = 1.0
	var hand := Vector2(3.0 * f, -6.5 + by)
	var ang := (base_ang + swing) * f
	var dirv := Vector2(cos(ang), sin(ang))
	if f < 0:
		dirv = Vector2(-cos(-ang), sin(-ang))
	var tip := hand + dirv * 8.0
	draw_line(hand, tip, Color(0.45, 0.3, 0.16), 1.6)
	var nrm := Vector2(-dirv.y, dirv.x)
	draw_line(tip - nrm * 3.2 - dirv * 0.6, tip + nrm * 3.2 - dirv * 0.6, Color(0.7, 0.72, 0.78), 2.0)
	draw_line(tip - nrm * 3.2 - dirv * 0.6, tip + nrm * 3.2 - dirv * 0.6, INK, 0.6)
	draw_circle(hand, 1.4, Color(0.93, 0.74, 0.6))
